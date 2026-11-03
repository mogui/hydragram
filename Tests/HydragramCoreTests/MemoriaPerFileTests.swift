import Foundation
import HydragramCore
import XCTest

final class MemoriaPerFileTests: XCTestCase {
    private final class InMemoryStore: KeyValueStore {
        var values: [String: Any] = [:]
        func dictionary(forKey key: String) -> [String: Any]? { values[key] as? [String: Any] }
        func set(_ value: Any?, forKey key: String) { values[key] = value }
    }

    private let diagram = URL(fileURLWithPath: "/Users/me/diagrams/flow.mmd")
    private let other = URL(fileURLWithPath: "/Users/me/diagrams/other.mmd")

    func testAFileNeverOpenedBeforeOpensAffiancato() {
        XCTAssertEqual(MemoriaPerFile(store: InMemoryStore()).layout(for: diagram), .affiancato)
    }

    func testAFileReopensInTheLastLayoutChosenForIt() {
        let store = InMemoryStore()
        MemoriaPerFile(store: store).setLayout(.anteprima, for: diagram)

        let reopened = MemoriaPerFile(store: store)
        XCTAssertEqual(reopened.layout(for: diagram), .anteprima)
        XCTAssertEqual(reopened.layout(for: other), .affiancato)
    }

    func testTheSameFileReachedThroughADifferentPathSharesItsLayout() {
        let store = InMemoryStore()
        MemoriaPerFile(store: store).setLayout(.sorgente, for: diagram)

        let samePath = URL(fileURLWithPath: "/Users/me/diagrams/../diagrams/./flow.mmd")
        XCTAssertEqual(MemoriaPerFile(store: store).layout(for: samePath), .sorgente)
    }

    func testChoosingAnotherLayoutReplacesTheRememberedOne() {
        let store = InMemoryStore()
        let memoria = MemoriaPerFile(store: store)
        memoria.setLayout(.anteprima, for: diagram)
        memoria.setLayout(.sorgente, for: diagram)
        memoria.setLayout(.anteprima, for: other)

        XCTAssertEqual(MemoriaPerFile(store: store).layout(for: diagram), .sorgente)
    }
}
