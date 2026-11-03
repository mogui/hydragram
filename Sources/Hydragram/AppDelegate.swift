import AppKit
import HydragramCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private let preferenzaAspetto = PreferenzaAspetto(store: UserDefaults.standard)
    private var appearanceObservation: NSKeyValueObservation?

    func applicationWillFinishLaunching(_ notification: Notification) {
        _ = DocumentController()
        NSApp.mainMenu = mainMenu()
        NSApp.appearance = preferenzaAspetto.scelta.appearance
        // System changes and the global override alike: every Pagina Documento redraws.
        appearanceObservation = NSApp.observe(\.effectiveAppearance) { _, _ in
            NotificationCenter.default.post(name: .aspettoChanged, object: nil)
        }
    }

    // MARK: Aspetto

    @objc func chooseAspettoSistema(_ sender: Any?) { choose(.sistema) }
    @objc func chooseAspettoChiaro(_ sender: Any?) { choose(.chiaro) }
    @objc func chooseAspettoScuro(_ sender: Any?) { choose(.scuro) }

    private func choose(_ scelta: SceltaAspetto) {
        preferenzaAspetto.scelta = scelta
        NSApp.appearance = scelta.appearance
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        let scelta: SceltaAspetto? = switch menuItem.action {
        case #selector(chooseAspettoSistema(_:)): .sistema
        case #selector(chooseAspettoChiaro(_:)): .chiaro
        case #selector(chooseAspettoScuro(_:)): .scuro
        default: nil
        }
        menuItem.state = scelta == preferenzaAspetto.scelta ? .on : .off
        return true
    }

    /// Built from `MainMenu`, the registry shared with the Palette comandi.
    private func mainMenu() -> NSMenu {
        let menu = NSMenu()
        for section in MainMenu.sections {
            let item = NSMenuItem()
            item.submenu = submenu(section.title, section.entries)
            menu.addItem(item)
        }
        // macOS adds the native tab commands to the Window menu.
        NSApp.windowsMenu = menu.items.last?.submenu
        return menu
    }

    private func submenu(_ title: String, _ entries: [MenuEntry]) -> NSMenu {
        let menu = NSMenu(title: title)
        for entry in entries {
            switch entry {
            case .separator:
                menu.addItem(.separator())
            case .submenu(let title, let entries):
                menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu(title, entries)
            default:
                let item = menu.addItem(withTitle: entry.title, action: entry.action, keyEquivalent: entry.shortcut?.key ?? "")
                if let shortcut = entry.shortcut { item.keyEquivalentModifierMask = shortcut.modifierFlags }
                // Commands sharing one action (Opzioni di render) are told apart by the command they carry.
                if case .command(let command) = entry { item.representedObject = command }
            }
        }
        return menu
    }
}

extension MenuEntry {
    /// The action sent through the responder chain, by the menu and by the Palette comandi alike.
    var action: Selector? {
        switch self {
        case .command(.layoutAnteprima): #selector(DocumentWindowController.showLayoutAnteprima(_:))
        case .command(.layoutAffiancato): #selector(DocumentWindowController.showLayoutAffiancato(_:))
        case .command(.layoutSorgente): #selector(DocumentWindowController.showLayoutSorgente(_:))
        case .command(.layoutSuccessivo): #selector(DocumentWindowController.showNextLayout(_:))
        case .command(.salva): #selector(NSDocument.save(_:))
        case .command(.ricaricaDaDisco): #selector(DocumentWindowController.reloadFromDisk(_:))
        case .command(.nuovoDocumento): #selector(NSDocumentController.newDocument(_:))
        case .command(.apri): #selector(NSDocumentController.openDocument(_:))
        case .command(.mostraNelFinder): #selector(DocumentWindowController.showInFinder(_:))
        case .command(.copiaPercorso): #selector(DocumentWindowController.copyFilePath(_:))
        case .command(.rimuoviDaiFileRecenti): #selector(DocumentWindowController.removeFromFileRecenti(_:))
        case .command(.aspettoSistema): #selector(AppDelegate.chooseAspettoSistema(_:))
        case .command(.aspettoChiaro): #selector(AppDelegate.chooseAspettoChiaro(_:))
        case .command(.aspettoScuro): #selector(AppDelegate.chooseAspettoScuro(_:))
        case .command(.opzioniDiRender): #selector(DocumentWindowController.toggleRenderOptions(_:))
        case .command(.renderOption): #selector(DocumentWindowController.setRenderOption(_:))
        case .palette: #selector(DocumentWindowController.showPalette(_:))
        case .paletteCommands: #selector(DocumentWindowController.showPaletteCommands(_:))
        case .quit: #selector(NSApplication.terminate(_:))
        case .close: #selector(NSWindow.performClose(_:))
        case .print: #selector(NSDocument.printDocument(_:))
        case .undo: Selector(("undo:"))
        case .redo: Selector(("redo:"))
        case .cut: #selector(NSText.cut(_:))
        case .copy: #selector(NSText.copy(_:))
        case .paste: #selector(NSText.paste(_:))
        case .selectAll: #selector(NSText.selectAll(_:))
        case .minimize: #selector(NSWindow.performMiniaturize(_:))
        case .separator, .submenu: nil
        }
    }
}

extension Shortcut {
    var modifierFlags: NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers.contains(.command) { flags.insert(.command) }
        if modifiers.contains(.shift) { flags.insert(.shift) }
        if modifiers.contains(.option) { flags.insert(.option) }
        return flags
    }

    /// As shown next to a command in the Palette comandi, e.g. `⇧⌘P`.
    var symbols: String {
        (modifiers.contains(.option) ? "⌥" : "") + (modifiers.contains(.shift) ? "⇧" : "") + (modifiers.contains(.command) ? "⌘" : "")
            + key.uppercased()
    }
}

extension SceltaAspetto {
    /// `nil` follows macOS.
    var appearance: NSAppearance? {
        switch self {
        case .sistema: nil
        case .chiaro: NSAppearance(named: .aqua)
        case .scuro: NSAppearance(named: .darkAqua)
        }
    }
}

extension Notification.Name {
    static let aspettoChanged = Notification.Name("aspettoChanged")
}

extension NSApplication {
    /// The Aspetto the app shows now: the global override, else macOS.
    var aspetto: Aspetto {
        effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .scuro : .chiaro
    }
}
