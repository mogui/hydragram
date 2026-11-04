import Foundation
import HydragramCore
import XCTest

final class FileRecentiTests: XCTestCase {
    private let flow = URL(fileURLWithPath: "/Users/me/diagrams/flow.mmd")
    private let notes = URL(fileURLWithPath: "/Users/me/notes/readme.md")
    private let ordini = URL(fileURLWithPath: "/Users/me/shop/ordini.puml")

    func testOpenedFilesAreListedMostRecentFirstAcrossLaunches() {
        let store = InMemoryStore()
        let recenti = FileRecenti(store: store)
        recenti.opened(flow)
        recenti.opened(notes)
        recenti.opened(ordini)

        XCTAssertEqual(FileRecenti(store: store).urls, [ordini, notes, flow])
    }

    func testReopeningAFileMovesItToTheTopWithoutDuplicates() {
        let recenti = FileRecenti(store: InMemoryStore())
        recenti.opened(flow)
        recenti.opened(notes)
        recenti.opened(URL(fileURLWithPath: "/Users/me/diagrams/../diagrams/./flow.mmd"))

        XCTAssertEqual(recenti.urls, [flow, notes])
    }

    func testOnlyTheTwentyMostRecentFilesAreKept() {
        let recenti = FileRecenti(store: InMemoryStore())
        let files = (1...21).map { URL(fileURLWithPath: "/Users/me/diagrams/\($0).mmd") }
        files.forEach(recenti.opened)

        XCTAssertEqual(recenti.urls.count, 20)
        XCTAssertEqual(recenti.urls.first, files[20])
        XCTAssertFalse(recenti.urls.contains(files[0]))
    }

    func testAFileLeavingTheTwentyMostRecentIsForgottenByTheMemoriaPerFile() {
        let store = InMemoryStore()
        let recenti = FileRecenti(store: store)
        let files = (1...21).map { URL(fileURLWithPath: "/Users/me/diagrams/\($0).mmd") }
        MemoriaPerFile(store: store).setLayout(.sorgente, for: files[0])

        files.forEach(recenti.opened)

        XCTAssertEqual(MemoriaPerFile(store: store).layout(for: files[0]), .affiancato)
    }

    func testRemovingAFileAlsoForgetsWhatWasRememberedForIt() {
        let store = InMemoryStore()
        let recenti = FileRecenti(store: store)
        recenti.opened(flow)
        recenti.opened(notes)
        MemoriaPerFile(store: store).setLayout(.anteprima, for: flow)

        recenti.remove(URL(fileURLWithPath: "/Users/me/diagrams/./flow.mmd"))

        XCTAssertEqual(FileRecenti(store: store).urls, [notes])
        XCTAssertEqual(MemoriaPerFile(store: store).layout(for: flow), .affiancato)
    }

    func testAMovedFileKeepsItsPlaceAndWhatWasRememberedForIt() {
        let store = InMemoryStore()
        let recenti = FileRecenti(store: store)
        recenti.opened(flow)
        recenti.opened(notes)
        MemoriaPerFile(store: store).setLayout(.anteprima, for: flow)
        let moved = URL(fileURLWithPath: "/Users/me/archive/flusso.mmd")

        recenti.moved(from: flow, to: moved)

        XCTAssertEqual(FileRecenti(store: store).urls, [notes, moved])
        XCTAssertEqual(MemoriaPerFile(store: store).layout(for: moved), .anteprima)
        XCTAssertEqual(MemoriaPerFile(store: store).layout(for: flow), .affiancato)
    }
}
