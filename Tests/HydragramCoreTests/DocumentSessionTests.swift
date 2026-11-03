import Foundation
import HydragramCore
import XCTest

@MainActor
private final class FakeWatcher: FileWatcher {
    private var onEvent: ((FileEvent) -> Void)?
    func start(onEvent: @escaping @MainActor (FileEvent) -> Void) { self.onEvent = onEvent }
    func fileChanged(_ content: String) { onEvent?(.changed(Data(content.utf8))) }
    func fileChanged(bytes: Data) { onEvent?(.changed(bytes)) }
    func fileDeleted() { onEvent?(.deleted) }
    func fileMoved(to url: URL) { onEvent?(.moved(url)) }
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

    private func session(_ content: String, format: Format = .mermaid) -> DocumentSession {
        let session = DocumentSession(content: content, format: format, clock: clock)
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

    func testFileChangedWithModificheNonSalvateIsAConflittoThatKeepsTheLocalContent() {
        let session = session("v1")
        session.userEdited("mine")
        XCTAssertTrue(session.isModified)

        watcher.fileChanged("theirs")
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(reloads, [])
        XCTAssertEqual(session.content, "mine")
        XCTAssertTrue(session.isModified)
        XCTAssertEqual(session.banner, .conflitto)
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

    private func conflitto() -> DocumentSession {
        let session = session("v1")
        session.userEdited("mine")
        watcher.fileChanged("theirs")
        clock.advance(by: .milliseconds(150))
        return session
    }

    func testRicaricaInAConflittoDiscardsTheLocalContent() {
        let session = conflitto()

        session.reloadFromDisk()

        XCTAssertEqual(session.content, "theirs")
        XCTAssertFalse(session.isModified)
        XCTAssertNil(session.banner)
        XCTAssertEqual(reloads.map(\.content), ["theirs"])
    }

    func testMantieniLeMieKeepsTheLocalContentAndTheNextSaveOverwritesTheFile() {
        let session = conflitto()

        session.keepMine()
        XCTAssertNil(session.banner)
        XCTAssertEqual(session.content, "mine")
        XCTAssertTrue(session.isModified)

        session.saved()
        watcher.fileChanged("mine")
        clock.advance(by: .milliseconds(150))

        XCTAssertFalse(session.isModified)
        XCTAssertNil(session.banner)
        XCTAssertEqual(reloads, [])
    }

    func testSavingInAConflittoKeepsTheLocalContent() {
        let session = conflitto()

        session.saved()

        XCTAssertNil(session.banner)
        XCTAssertEqual(session.content, "mine")
        XCTAssertFalse(session.isModified)
    }

    func testDeletedFileKeepsTheContentAsModificheNonSalvateWithTheFileEliminatoBanner() {
        let session = session("v1")

        watcher.fileDeleted()
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(session.banner, .fileEliminato)
        XCTAssertEqual(session.content, "v1")
        XCTAssertTrue(session.isModified)
        XCTAssertEqual(reloads, [])
    }

    func testSavingADeletedFileRecreatesIt() {
        let session = session("v1")
        watcher.fileDeleted()
        clock.advance(by: .milliseconds(150))

        session.saved()
        watcher.fileChanged("v1")
        clock.advance(by: .milliseconds(150))

        XCTAssertNil(session.banner)
        XCTAssertFalse(session.isModified)
        XCTAssertEqual(reloads, [])
    }

    func testDeletionFollowedByANewFileWithin150msIsAModification() {
        let session = session("v1")

        watcher.fileDeleted()
        clock.advance(by: .milliseconds(50))
        watcher.fileChanged("v2")
        clock.advance(by: .milliseconds(150))

        XCTAssertNil(session.banner)
        XCTAssertEqual(session.content, "v2")
        XCTAssertEqual(reloads.map(\.content), ["v2"])
    }

    func testADeletedFileRecreatedByAnotherProcessWithOtherContentIsAConflitto() {
        let session = session("v1")
        watcher.fileDeleted()
        clock.advance(by: .milliseconds(150))

        watcher.fileChanged("theirs")
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(session.banner, .conflitto)
        XCTAssertEqual(session.content, "v1")
    }

    func testADeletedFileRecreatedWithTheSameContentIsClean() {
        let session = session("v1")
        watcher.fileDeleted()
        clock.advance(by: .milliseconds(150))

        watcher.fileChanged("v1")
        clock.advance(by: .milliseconds(150))

        XCTAssertNil(session.banner)
        XCTAssertFalse(session.isModified)
    }

    func testRenamedFileIsFollowed() {
        let session = session("v1")
        var moves: [URL] = []
        session.onMoved = { moves.append($0) }
        let renamed = URL(fileURLWithPath: "/tmp/renamed.mmd")

        watcher.fileMoved(to: renamed)
        watcher.fileChanged("v2")
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(moves, [renamed])
        XCTAssertNil(session.banner)
        XCTAssertEqual(reloads.map(\.content), ["v2"])
    }

    func testRicaricaDaDiscoDiscardsModificheNonSalvate() {
        let session = session("graph TD\nA-->B")
        session.userEdited("graph TD\nA-->X")

        session.reloadFromDisk()

        XCTAssertEqual(session.content, "graph TD\nA-->B")
        XCTAssertFalse(session.isModified)
        XCTAssertEqual(reloads.map(\.content), ["graph TD\nA-->B"])
        XCTAssertEqual(reloads.map(\.changedLines), [[2]])
    }

    // Excalidraw: the content is the file's bytes in base64, edits are reported by the canvas without content.

    func testExcalidrawImageChangedOnDiskReloadsItsBytes() {
        let session = session("iVBOR/8=", format: .excalidraw)

        watcher.fileChanged(bytes: Data([0x89, 0x50, 0x4E, 0x47, 0x00]))
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(reloads.map(\.content), ["iVBORwA="])
        XCTAssertFalse(session.isModified)
    }

    func testASceneEditIsAModificaNonSalvataUntilSaved() {
        let session = session("e30=", format: .excalidraw)

        session.sceneEdited()
        XCTAssertTrue(session.isModified)

        session.userEdited("eyJhIjoxfQ==")
        session.saved()
        XCTAssertFalse(session.isModified)
    }

    func testASceneEditMakesAChangeOnDiskAConflitto() {
        let session = session("e30=", format: .excalidraw)
        session.sceneEdited()

        watcher.fileChanged("{\"a\":1}")
        clock.advance(by: .milliseconds(150))

        XCTAssertEqual(session.banner, .conflitto)
        XCTAssertEqual(reloads, [])
    }

    func testRicaricaDaDiscoDiscardsASceneEditEvenWithTheSameBytes() {
        let session = session("e30=", format: .excalidraw)
        session.sceneEdited()

        session.reloadFromDisk()

        XCTAssertEqual(reloads.map(\.content), ["e30="])
        XCTAssertFalse(session.isModified)
    }
}
