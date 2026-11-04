import HydragramCore
import XCTest

final class AspettoTests: XCTestCase {
    func testByDefaultTheAnteprimaIsLight() {
        XCTAssertEqual(PreferenzaAspetto(store: InMemoryStore()).scelta, .chiaro)
    }

    func testTheGlobalChoiceIsRemembered() {
        let store = InMemoryStore()
        PreferenzaAspetto(store: store).scelta = .scuro
        XCTAssertEqual(PreferenzaAspetto(store: store).scelta, .scuro)
    }

    func testChoosingSistemaAgainFollowsTheSystem() {
        let store = InMemoryStore()
        let preferenza = PreferenzaAspetto(store: store)
        preferenza.scelta = .chiaro
        preferenza.scelta = .sistema
        XCTAssertEqual(PreferenzaAspetto(store: store).scelta, .sistema)
    }
}

final class TemaEditorTests: XCTestCase {
    func testByDefaultTheTemaEditorIsGitHub() {
        XCTAssertEqual(PreferenzaTemaEditor(store: InMemoryStore()).tema, .github)
    }

    func testTheTemaEditorIsRemembered() {
        let store = InMemoryStore()
        PreferenzaTemaEditor(store: store).tema = .nord
        XCTAssertEqual(PreferenzaTemaEditor(store: store).tema, .nord)
    }

    func testEveryTemaEditorIsAPaletteCommandInTheVistaMenu() {
        let vista = MainMenu.sections.first { $0.title == "Vista" }!.entries.flatMap(\.flattened)
        for tema in TemaEditor.allCases {
            XCTAssertTrue(Command.allCases.contains(.temaEditor(tema)))
            XCTAssertTrue(vista.contains(.command(.temaEditor(tema))), tema.displayName)
        }
        XCTAssertEqual(Command.temaEditor(.solarized).title, "Tema editor: Solarized")
    }
}

final class AspettoEditorTests: XCTestCase {
    func testByDefaultTheEditorIsDark() {
        XCTAssertEqual(PreferenzaAspettoEditor(store: InMemoryStore()).scelta, .scuro)
    }

    func testTheAspettoEditorIsRemembered() {
        let store = InMemoryStore()
        PreferenzaAspettoEditor(store: store).scelta = .anteprima
        XCTAssertEqual(PreferenzaAspettoEditor(store: store).scelta, .anteprima)
    }

    func testTheEditorIsIndependentOfTheAnteprimaUnlessItFollowsIt() {
        XCTAssertEqual(SceltaAspettoEditor.scuro.risolto(anteprima: .chiaro), .scuro)
        XCTAssertEqual(SceltaAspettoEditor.chiaro.risolto(anteprima: .scuro), .chiaro)
        XCTAssertEqual(SceltaAspettoEditor.anteprima.risolto(anteprima: .scuro), .scuro)
    }

    func testEveryAspettoEditorIsAPaletteCommandInTheVistaMenu() {
        let vista = MainMenu.sections.first { $0.title == "Vista" }!.entries.flatMap(\.flattened)
        for scelta in SceltaAspettoEditor.allCases {
            XCTAssertTrue(Command.allCases.contains(.aspettoEditor(scelta)))
            XCTAssertTrue(vista.contains(.command(.aspettoEditor(scelta))))
        }
    }
}
