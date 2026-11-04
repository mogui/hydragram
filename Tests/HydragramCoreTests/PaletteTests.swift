import Foundation
import HydragramCore
import XCTest

final class PaletteTests: XCTestCase {
    private let flow = URL(fileURLWithPath: "/Users/me/diagrams/flow.mmd")
    private let notes = URL(fileURLWithPath: "/Users/me/notes/readme.md")
    private let ordini = URL(fileURLWithPath: "/Users/me/shop/ordini.puml")

    func testWithoutAQueryFileRecentiComeFirstThenCommands() {
        let results = Palette.results(query: "", recenti: [notes, flow], current: nil, commands: [.salva, .apri])

        XCTAssertEqual(results, [.file(notes), .file(flow), .command(.salva), .command(.apri)])
    }

    func testTheCurrentDocumentoIsNotAmongTheResults() {
        let current = URL(fileURLWithPath: "/Users/me/diagrams/../diagrams/flow.mmd")
        let results = Palette.results(query: "", recenti: [notes, flow, ordini], current: current, commands: [])

        XCTAssertEqual(results, [.file(notes), .file(ordini)])
    }

    func testTheQueryMatchesFileRecentiByNameOrFolder() {
        let recenti = [notes, flow, ordini]

        XCTAssertEqual(Palette.results(query: "ordini", recenti: recenti, current: nil, commands: []), [.file(ordini)])
        XCTAssertEqual(Palette.results(query: "NOTES", recenti: recenti, current: nil, commands: []), [.file(notes)])
        XCTAssertEqual(Palette.results(query: "fwm", recenti: recenti, current: nil, commands: []), [.file(flow)])
    }

    func testContiguousMatchesRankAboveScatteredOnes() {
        let scattered = URL(fileURLWithPath: "/x/fileo.d2")

        let results = Palette.results(query: "flo", recenti: [scattered, flow], current: nil, commands: [])

        XCTAssertEqual(results, [.file(flow), .file(scattered)])
    }

    func testTheQueryAlsoMatchesCommandsByTitle() {
        let salvataggi = URL(fileURLWithPath: "/Users/me/salvataggi/flow.mmd")

        let results = Palette.results(query: "salva", recenti: [salvataggi, flow], current: nil, commands: [.apri, .salva])

        XCTAssertEqual(results, [.file(salvataggi), .command(.salva)])
    }

    func testAnAngleBracketShowsOnlyCommands() {
        let salvataggi = URL(fileURLWithPath: "/Users/me/salvataggi/flow.mmd")
        let commands: [Command] = [.apri, .salva]

        XCTAssertEqual(Palette.results(query: ">", recenti: [salvataggi], current: nil, commands: commands), [.command(.apri), .command(.salva)])
        XCTAssertEqual(Palette.results(query: "> salva", recenti: [salvataggi], current: nil, commands: commands), [.command(.salva)])
    }
}
