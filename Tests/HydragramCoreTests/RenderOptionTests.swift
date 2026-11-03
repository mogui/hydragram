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
        XCTAssertEqual(Format.excalidraw.renderOptions, [])
    }

    func testMarkdownHasAnteprimaAndTemaSoloAnteprimaAndTheMappaExpansionInTheSorgente() {
        XCTAssertEqual(Format.markdown.renderOptions.map(\.title), ["Anteprima", "Tema", "Espansione Mappa"])
        XCTAssertEqual(Format.markdown.renderOptions.map(\.soloAnteprima), [true, true, false])
        XCTAssertEqual(RenderOption.markdownAnteprima.values, ["Anteprima testo", "Mappa"].map(RenderOptionValue.text))
        XCTAssertEqual(RenderOption.markdownTema.values, ["Sistema", "GitHub", "Serif"].map(RenderOptionValue.text))
        XCTAssertEqual(RenderOption.markdownEspansioneMappa.values, ["tutto", "1", "2", "3"].map(RenderOptionValue.text))
        XCTAssertFalse(RenderOption.mermaidTema.soloAnteprima)
    }

    func testEveryValueOfEveryOptionIsAPaletteCommand() {
        XCTAssertTrue(Command.allCases.contains(.renderOption(.mermaidDirezione, .text("LR"))))
        XCTAssertTrue(Command.allCases.contains(.renderOption(.mermaidAspettoAMano, .flag(false))))
        XCTAssertEqual(Command.renderOption(.mermaidTema, .text("forest")).title, "Tema: forest")
        XCTAssertEqual(Command.renderOption(.mermaidAspettoAMano, .flag(true)).title, "Aspetto a mano: attivo")
        XCTAssertEqual(Command.renderOption(.mermaidAspettoAMano, .flag(false)).title, "Aspetto a mano: spento")
    }
}
