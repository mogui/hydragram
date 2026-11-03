import Foundation
import HydragramCore
import XCTest

@MainActor
final class DirectoryWatcherTests: XCTestCase {
    private var file: URL!

    override func setUp() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        file = dir.appendingPathComponent("diagram.mmd")
        try Data("graph TD\nA-->B".utf8).write(to: file)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
    }

    /// Starts a watcher on `file` and fulfils the expectation when it delivers `expected`.
    private func watch(expecting expected: String) -> (DirectoryWatcher, XCTestExpectation) {
        let delivered = expectation(description: "watcher delivers \(expected)")
        let watcher = DirectoryWatcher(fileURL: file)
        watcher.start { event in
            if case .changed(let data) = event, String(decoding: data, as: UTF8.self) == expected { delivered.fulfill() }
        }
        return (watcher, delivered)
    }

    func testAtomicSaveIsSeenAsAModification() async throws {
        let (watcher, delivered) = watch(expecting: "graph TD\nA-->C")

        try Data("graph TD\nA-->C".utf8).write(to: file, options: .atomic)

        await fulfillment(of: [delivered], timeout: 2)
        withExtendedLifetime(watcher) {}
    }

    func testInPlaceWriteIsSeenAsAModification() async throws {
        let (watcher, delivered) = watch(expecting: "graph TD\nA-->D")

        let handle = try FileHandle(forWritingTo: file)
        try handle.truncate(atOffset: 0)
        try handle.write(contentsOf: Data("graph TD\nA-->D".utf8))
        try handle.close()

        await fulfillment(of: [delivered], timeout: 2)
        withExtendedLifetime(watcher) {}
    }

    /// Starts a watcher on `file` and collects its events.
    private func watchEvents(until done: @escaping ([FileEvent]) -> Bool) -> (DirectoryWatcher, XCTestExpectation) {
        let finished = expectation(description: "watcher delivers the expected events")
        var events: [FileEvent] = []
        let watcher = DirectoryWatcher(fileURL: file)
        watcher.start { event in
            events.append(event)
            if done(events) { finished.fulfill() }
        }
        return (watcher, finished)
    }

    func testRenamedFileIsReportedAsMovedAndFollowedAtTheNewPath() async throws {
        let renamed = file.deletingLastPathComponent().appendingPathComponent("renamed.mmd")
        let (watcher, finished) = watchEvents { events in
            events.contains { if case .moved(let url) = $0 { url.standardizedFileURL.resolvingSymlinksInPath() == renamed.resolvingSymlinksInPath() } else { false } }
                && events.contains { if case .changed(let data) = $0 { data == Data("after rename".utf8) } else { false } }
        }

        try FileManager.default.moveItem(at: file, to: renamed)
        try await Task.sleep(for: .milliseconds(100))
        try Data("after rename".utf8).write(to: renamed, options: .atomic)

        await fulfillment(of: [finished], timeout: 2)
        withExtendedLifetime(watcher) {}
    }

    func testDeletedFileIsReported() async throws {
        let (watcher, finished) = watchEvents { $0.contains { if case .deleted = $0 { true } else { false } } }

        try FileManager.default.removeItem(at: file)

        await fulfillment(of: [finished], timeout: 2)
        withExtendedLifetime(watcher) {}
    }

    func testFileMovedToTheTrashIsReportedAsDeleted() async throws {
        let trash = file.deletingLastPathComponent().appendingPathComponent(".Trash")
        try FileManager.default.createDirectory(at: trash, withIntermediateDirectories: true)
        let (watcher, finished) = watchEvents { $0.contains { if case .deleted = $0 { true } else { false } } }

        try FileManager.default.moveItem(at: file, to: trash.appendingPathComponent("diagram.mmd"))

        await fulfillment(of: [finished], timeout: 2)
        withExtendedLifetime(watcher) {}
    }
}
