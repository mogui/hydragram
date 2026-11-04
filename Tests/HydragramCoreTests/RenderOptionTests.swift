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

    func testThePlantUMLCatalogHasDirezioneTemaAndAspettoAMano() {
        XCTAssertEqual(Format.plantuml.renderOptions.map(\.title), ["Direzione", "Tema", "Aspetto a mano"])
        XCTAssertEqual(RenderOption.plantumlDirezione.values, [.text("top to bottom"), .text("left to right")])
        XCTAssertEqual(RenderOption.plantumlAspettoAMano.values, [.flag(true), .flag(false)])
    }

    func testPlantUMLOffersTheFortyFourBundledThemesStartingWithNone() {
        let temi = RenderOption.plantumlTema.values
        XCTAssertEqual(temi.count, 44)
        XCTAssertEqual(temi.first, .text("_none_"))
        XCTAssertTrue(temi.contains(.text("sketchy-outline")))
        XCTAssertEqual(temi.last, .text("vibrant"))
    }

    func testTheD2CatalogHasDirezioneMotoreDiLayoutTemaAndAspettoAMano() {
        XCTAssertEqual(Format.d2.renderOptions.map(\.title), ["Direzione", "Motore di layout", "Tema", "Aspetto a mano"])
        XCTAssertEqual(RenderOption.d2Direzione.values, ["down", "right", "up", "left"].map(RenderOptionValue.text))
        XCTAssertEqual(RenderOption.d2MotoreDiLayout.values, ["dagre", "elk", "tala"].map(RenderOptionValue.text))
        XCTAssertEqual(RenderOption.d2AspettoAMano.values, [.flag(true), .flag(false)])
    }

    func testD2OffersTheEighteenLightThemesByName() {
        let temi = RenderOption.d2Tema.values
        XCTAssertEqual(temi.count, 18)
        XCTAssertEqual(temi.first, .text("Neutral Default"))
        XCTAssertEqual(temi.last, .text("C4"))
        XCTAssertFalse(temi.contains(.text("Dark Mauve")))
    }

    func testTheDOTCatalogHasRankdirAndLayout() {
        XCTAssertEqual(Format.dot.renderOptions.map(\.title), ["Direzione", "Motore di layout"])
        XCTAssertEqual(RenderOption.dotDirezione.values, ["TB", "LR", "BT", "RL"].map(RenderOptionValue.text))
        XCTAssertEqual(RenderOption.dotMotoreDiLayout.values,
                       ["dot", "neato", "fdp", "sfdp", "circo", "twopi", "osage", "patchwork"].map(RenderOptionValue.text))
    }

    func testExcalidrawHasTheGrigliaFlag() {
        XCTAssertEqual(Format.excalidraw.renderOptions.map(\.title), ["Griglia"])
        XCTAssertEqual(RenderOption.excalidrawGriglia.id, "griglia")
        XCTAssertEqual(RenderOption.excalidrawGriglia.values, [.flag(true), .flag(false)])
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
        XCTAssertTrue(Command.allCases.contains(.renderOption(.d2Tema, .text("Grape Soda"))))
        XCTAssertEqual(Command.renderOption(.dotDirezione, .text("LR")).title, "Direzione: LR")
    }
}
