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
        watcher.start { data in
            if String(decoding: data, as: UTF8.self) == expected { delivered.fulfill() }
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
}
