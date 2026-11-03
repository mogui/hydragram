import HydragramCore
import XCTest

final class MainMenuTests: XCTestCase {
    private var entries: [MenuEntry] { MainMenu.sections.flatMap(\.entries) }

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
        XCTAssertEqual(MenuEntry.command(.nuovoDocumento).shortcut, Shortcut("n"))
        XCTAssertEqual(MenuEntry.command(.apri).shortcut, Shortcut("o"))
        XCTAssertEqual(MenuEntry.print.shortcut, Shortcut("p"))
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
