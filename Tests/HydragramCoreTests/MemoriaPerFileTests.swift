import Foundation
import HydragramCore
import XCTest

final class MemoriaPerFileTests: XCTestCase {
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

extension MemoriaPerFileTests {
    private var note: URL { URL(fileURLWithPath: "/Users/me/notes/readme.md") }

    func testAFileNeverOpenedBeforeHasNoSoloAnteprimaSettings() {
        let soloAnteprima = MemoriaPerFile(store: InMemoryStore()).soloAnteprima(for: note)
        XCTAssertEqual(soloAnteprima.count, 0)
        XCTAssertEqual(soloAnteprima.value(of: .markdownAnteprima), .text("Anteprima testo"))
        XCTAssertEqual(soloAnteprima.value(of: .markdownTema), .text("Sistema"))
    }

    func testAFileReopensWithItsSoloAnteprimaSettingsAndTheirCount() {
        let store = InMemoryStore()
        let memoria = MemoriaPerFile(store: store)
        memoria.setLayout(.anteprima, for: note)
        var soloAnteprima = memoria.soloAnteprima(for: note)
        soloAnteprima.set(.markdownAnteprima, .text("Mappa"))
        soloAnteprima.set(.markdownTema, .text("Serif"))
        memoria.setSoloAnteprima(soloAnteprima, for: note)

        let reopened = MemoriaPerFile(store: store)
        XCTAssertEqual(reopened.soloAnteprima(for: note).value(of: .markdownAnteprima), .text("Mappa"))
        XCTAssertEqual(reopened.soloAnteprima(for: note).value(of: .markdownTema), .text("Serif"))
        XCTAssertEqual(reopened.soloAnteprima(for: note).count, 2)
        XCTAssertEqual(reopened.layout(for: note), .anteprima)
        XCTAssertEqual(reopened.soloAnteprima(for: other).count, 0)
    }

    func testGoingBackToTheDefaultIsNoLongerAnActiveSoloAnteprimaSetting() {
        let store = InMemoryStore()
        var soloAnteprima = MemoriaPerFile(store: store).soloAnteprima(for: note)
        soloAnteprima.set(.markdownTema, .text("GitHub"))
        soloAnteprima.set(.markdownAnteprima, .text("Mappa"))
        soloAnteprima.set(.markdownTema, .text("Sistema"))
        MemoriaPerFile(store: store).setSoloAnteprima(soloAnteprima, for: note)

        let reopened = MemoriaPerFile(store: store).soloAnteprima(for: note)
        XCTAssertEqual(reopened.count, 1)
        XCTAssertEqual(reopened.value(of: .markdownTema), .text("Sistema"))
    }
}
