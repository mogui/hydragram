import HydragramCore
import XCTest

final class MainMenuTests: XCTestCase {
    private var entries: [MenuEntry] { MainMenu.sections.flatMap(\.entries).flatMap(\.flattened) }

    func testTheMenuIsTheMinimalNativeOne() {
        XCTAssertEqual(MainMenu.sections.map(\.title), ["Hydragram", "File", "Modifica", "Vista", "Finestra"])
    }

    func testEveryPaletteCommandIsInTheMenu() {
        for command in Command.allCases {
            XCTAssertTrue(entries.contains(.command(command)), "\(command.title) manca dal menu")
        }
    }

    func testShortcutsFollowTheSpec() {
        XCTAssertEqual(MenuEntry.palette.shortcut, Shortcut("k"))
        XCTAssertEqual(MenuEntry.paletteCommands.shortcut, Shortcut("p", [.command, .shift]))
        XCTAssertEqual(MenuEntry.command(.layoutSuccessivo).shortcut, Shortcut("\\"))
        XCTAssertEqual(MenuEntry.command(.salva).shortcut, Shortcut("s"))
        XCTAssertEqual(MenuEntry.command(.salvaConNome).shortcut, Shortcut("s", [.command, .shift]))
        XCTAssertEqual(MenuEntry.command(.nuovoDocumento).shortcut, Shortcut("n"))
        XCTAssertEqual(MenuEntry.command(.apri).shortcut, Shortcut("o"))
        XCTAssertEqual(MenuEntry.print.shortcut, Shortcut("p"))
        XCTAssertEqual(MenuEntry.command(.opzioniDiRender).shortcut, Shortcut("o", [.command, .option]))
        XCTAssertEqual(MenuEntry.command(.copiaAnteprima).shortcut, Shortcut("c", [.command, .shift]))
    }

    func testTheExportCommandsAreInTheFileMenu() {
        let file = MainMenu.sections.first { $0.title == "File" }!
        for command in [Command.esporta(.png), .esporta(.svg), .esporta(.pdf), .copiaAnteprima] {
            XCTAssertTrue(file.entries.contains(.command(command)), command.title)
        }
        XCTAssertEqual(Command.esporta(.png).title, "Esporta PNG...")
        XCTAssertEqual(Command.esporta(.svg).title, "Esporta SVG...")
        XCTAssertEqual(Command.esporta(.pdf).title, "Esporta PDF...")
        XCTAssertEqual(Command.copiaAnteprima.title, "Copia Anteprima")
    }

    func testTheOpzioniDiRenderAreASubmenuOfVista() {
        let vista = MainMenu.sections.first { $0.title == "Vista" }!
        guard case .submenu("Opzioni di render", let items) = vista.entries.last else { return XCTFail("manca il sottomenu") }
        XCTAssertEqual(items.first, .command(.opzioniDiRender))
        guard case .submenu("Mermaid", let mermaid) = items.first(where: { if case .submenu("Mermaid", _) = $0 { true } else { false } })
        else { return XCTFail("manca il sottomenu Mermaid") }
        XCTAssertTrue(mermaid.contains(.submenu("Tema", RenderOption.mermaidTema.values.map { .command(.renderOption(.mermaidTema, $0)) })))
        let formati = items.compactMap { if case .submenu(let title, _) = $0 { title } else { nil } }
        XCTAssertEqual(formati, ["Excalidraw", "PlantUML", "Mermaid", "D2", "Graphviz DOT", "Markdown"])
    }

    func testSetAsDefaultAppIsInTheAppMenuWithoutShortcut() {
        XCTAssertEqual(Command.impostaAppPredefinita.title, "Imposta Hydragram come app predefinita...")
        XCTAssertTrue(MainMenu.sections[0].entries.contains(.command(.impostaAppPredefinita)))
        XCTAssertNil(MenuEntry.command(.impostaAppPredefinita).shortcut)
    }

    func testShortcutsAreUniqueAndCommandPStaysWithPrint() {
        let shortcuts = entries.compactMap(\.shortcut)
        XCTAssertEqual(Set(shortcuts).count, shortcuts.count)
        XCTAssertEqual(entries.filter { $0.shortcut == Shortcut("p") }, [.print])
    }
}
