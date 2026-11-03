import AppKit
import UniformTypeIdentifiers
import HydragramCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        _ = DocumentController()
        NSApp.mainMenu = mainMenu()
    }

    /// Built from `MainMenu`, the registry shared with the Palette comandi.
    private func mainMenu() -> NSMenu {
        let menu = NSMenu()
        for section in MainMenu.sections {
            let submenu = NSMenu(title: section.title)
            for entry in section.entries {
                guard entry != .separator else {
                    submenu.addItem(.separator())
                    continue
                }
                let item = submenu.addItem(withTitle: entry.title, action: entry.action, keyEquivalent: entry.shortcut?.key ?? "")
                if let shortcut = entry.shortcut { item.keyEquivalentModifierMask = shortcut.modifierFlags }
            }
            let item = NSMenuItem()
            item.submenu = submenu
            menu.addItem(item)
        }
        // macOS adds the native tab commands to the Window menu.
        NSApp.windowsMenu = menu.items.last?.submenu
        return menu
    }

    /// "Imposta Hydragram come app predefinita...": one checkbox per type; macOS asks for confirmation.
    /// Never asked at launch.
    @objc func setAsDefaultApp(_ sender: Any?) {
        let app = Bundle.main.bundleURL
        // The type the system actually uses for the extension (e.g. Word's for `.dot` when Word is installed).
        let choices = Associazione.types.compactMap { type in
            UTType(filenameExtension: type.extensions[0]).map { (type, $0) }
        }
        let checkboxes = choices.map { type, uti in
            let checkbox = NSButton(checkboxWithTitle: "\(type.name) (\(type.extensions.map { ".\($0)" }.joined(separator: " ")))", target: nil, action: nil)
            let isDefault = NSWorkspace.shared.urlForApplication(toOpen: uti)?.standardizedFileURL == app.standardizedFileURL
            checkbox.state = isDefault ? .on : .off
            checkbox.isEnabled = !isDefault
            return checkbox
        }
        let stack = NSStackView(views: checkboxes)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.layoutSubtreeIfNeeded()
        stack.frame.size = stack.fittingSize

        let alert = NSAlert()
        alert.messageText = "Imposta Hydragram come app predefinita"
        alert.informativeText = "Scegli i tipi di file da aprire con Hydragram al doppio clic."
        alert.accessoryView = stack
        alert.addButton(withTitle: "Imposta")
        alert.addButton(withTitle: "Annulla")
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        let chosen = zip(choices, checkboxes).filter { $1.isEnabled && $1.state == .on }.map { $0.0.1 }
        Task {
            for uti in chosen {
                do {
                    try await NSWorkspace.shared.setDefaultApplication(at: app, toOpen: uti)
                } catch let error as CocoaError where error.code == .userCancelled {
                } catch {
                    NSApp.presentError(error)
                }
            }
        }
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
        case .command(.impostaAppPredefinita): #selector(AppDelegate.setAsDefaultApp(_:))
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
        case .separator: nil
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
