import HydragramCore
import XCTest

final class RenderOptionTests: XCTestCase {
    func testTheMermaidCatalogHasDirezioneTemaAspettoAManoAndMotoreDiLayout() {
        XCTAssertEqual(Format.mermaid.renderOptions.map(\.title), ["Direzione", "Tema", "Aspetto a mano", "Motore di layout"])
        XCTAssertEqual(RenderOption.mermaidDirezione.values, ["TD", "LR", "BT", "RL"].map(RenderOptionValue.text))
        XCTAssertEqual(RenderOption.mermaidMotoreDiLayout.values, [.text("elk"), .text("dagre")])
        XCTAssertEqual(RenderOption.mermaidAspettoAMano.values, [.flag(true), .flag(false)])
    }

    func testMermaidOffersTheElevenThemesOfMermaid12() {
        XCTAssertEqual(RenderOption.mermaidTema.values, [
            "default", "base", "dark", "forest", "neutral", "neo", "neo-dark", "redux", "redux-dark", "redux-color", "redux-dark-color",
        ].map(RenderOptionValue.text))
    }

    func testFormatiWithoutCatalogHaveNoOpzioniDiRender() {
        XCTAssertEqual(Format.markdown.renderOptions, [])
    }

    func testExcalidrawHasTheGrigliaFlag() {
        XCTAssertEqual(Format.excalidraw.renderOptions.map(\.title), ["Griglia"])
        XCTAssertEqual(RenderOption.excalidrawGriglia.id, "griglia")
        XCTAssertEqual(RenderOption.excalidrawGriglia.values, [.flag(true), .flag(false)])
    }

    func testEveryValueOfEveryOptionIsAPaletteCommand() {
        XCTAssertTrue(Command.allCases.contains(.renderOption(.mermaidDirezione, .text("LR"))))
        XCTAssertTrue(Command.allCases.contains(.renderOption(.mermaidAspettoAMano, .flag(false))))
        XCTAssertEqual(Command.renderOption(.mermaidTema, .text("forest")).title, "Tema: forest")
        XCTAssertEqual(Command.renderOption(.mermaidAspettoAMano, .flag(true)).title, "Aspetto a mano: attivo")
        XCTAssertEqual(Command.renderOption(.mermaidAspettoAMano, .flag(false)).title, "Aspetto a mano: spento")
    }
}
