import Foundation
import HydragramCore
import XCTest

@MainActor
private final class FakeWatcher: FileWatcher {
    private var onChange: ((Data) -> Void)?
    func start(onChange: @escaping @MainActor (Data) -> Void) { self.onChange = onChange }
    func fileChanged(_ content: String) { onChange?(Data(content.utf8)) }
}

@MainActor
private final class FakeClock: SessionClock {
    private var now: Duration = .zero
    private var pending: [(id: Int, due: Duration, action: () -> Void)] = []
    private var nextID = 0

    func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> any SessionTimer {
        nextID += 1
        pending.append((nextID, now + delay, action))
        let id = nextID
        return FakeTimer { [weak self] in self?.pending.removeAll { $0.id == id } }
    }

    func advance(by delay: Duration) {
        now += delay
        let due = pending.filter { $0.due <= now }
        pending.removeAll { $0.due <= now }
        due.forEach { $0.action() }
    }
}

private struct FakeTimer: SessionTimer {
    let onCancel: @MainActor () -> Void
    func cancel() { MainActor.assumeIsolated { onCancel() } }
}

@MainActor
final class DocumentSessionTests: XCTestCase {
    private let watcher = FakeWatcher()
    private let clock = FakeClock()
    private var reloads: [Reload] = []

    private func session(_ content: String) -> DocumentSession {
        let session = DocumentSession(content: content, clock: clock)
        session.watch(watcher)
        session.onReload = { [unowned self] in reloads.append($0) }
        return session
    }

    func testFileChangedOnDiskReloadsSilentlyWithoutModificheNonSalvate() {
        let session = session("graph TD\nA-->B")

        watcher.fileChanged("graph TD\nA-->C")
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(session.content, "graph TD\nA-->C")
        XCTAssertFalse(session.isModified)
        XCTAssertEqual(reloads.map(\.content), ["graph TD\nA-->C"])
    }

    func testBurstOfWritesWithin150msProducesASingleRicaricaWithTheFinalContent() {
        let session = session("v1")

        watcher.fileChanged("v2")
        clock.advance(by: .milliseconds(100))
        watcher.fileChanged("v3")
        clock.advance(by: .milliseconds(100))
        watcher.fileChanged("v4")
        clock.advance(by: .milliseconds(149))
        XCTAssertEqual(reloads, [])

        clock.advance(by: .milliseconds(1))
        XCTAssertEqual(reloads.map(\.content), ["v4"])
        XCTAssertEqual(session.content, "v4")
    }

    func testFileChangedWithModificheNonSalvateKeepsTheLocalContent() {
        let session = session("v1")
        session.userEdited("mine")
        XCTAssertTrue(session.isModified)

        watcher.fileChanged("theirs")
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(reloads, [])
        XCTAssertEqual(session.content, "mine")
        XCTAssertTrue(session.isModified)
    }

    func testUndoOfARicaricaReturnsToThePreviousContentAsModificheNonSalvate() {
        let session = session("before")
        watcher.fileChanged("after")
        clock.advance(by: .milliseconds(150))

        session.userEdited("before")

        XCTAssertEqual(session.content, "before")
        XCTAssertTrue(session.isModified)
    }

    func testSavingClearsModificheNonSalvateAndTheEchoOfTheSaveIsNotARicarica() {
        let session = session("v1")
        session.userEdited("v2")

        session.saved()
        XCTAssertFalse(session.isModified)

        watcher.fileChanged("v2")
        clock.advance(by: .milliseconds(150))
        XCTAssertEqual(reloads, [])
    }

    func testRicaricaReportsTheChangedAndInsertedLinesOfTheNewContent() {
        withExtendedLifetime(session("graph TD\nA-->B\nB-->C\nC-->D\nD-->E")) {
            watcher.fileChanged("graph TD\nA-->B\nB-->X\nX-->Y\nC-->D")
            clock.advance(by: .milliseconds(150))
        }

        XCTAssertEqual(reloads.map(\.changedLines), [[3, 4]])
    }
}
