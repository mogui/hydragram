import AppKit
import UniformTypeIdentifiers
import HydragramCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private let controllo = ControlloAggiornamenti(
        currentVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0",
        store: UserDefaults.standard, fetcher: URLSessionFetcher()
    )
    /// A banner that arrived with no Documento window open: shown on the next window that becomes key.
    private var pending: Aggiornamento?
    private var timer: Timer?
    private let preferenzaAspetto = PreferenzaAspetto(store: UserDefaults.standard)
    static let preferenzaTemaEditor = PreferenzaTemaEditor(store: UserDefaults.standard)
    static let preferenzaAspettoEditor = PreferenzaAspettoEditor(store: UserDefaults.standard)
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

    /// Sent by the menu (the item carries the command) and by the Palette comandi (the sender is the command).
    @objc func chooseTemaEditor(_ sender: Any?) {
        guard case .temaEditor(let tema) = sender as? Command ?? (sender as? NSMenuItem)?.representedObject as? Command else { return }
        Self.preferenzaTemaEditor.tema = tema
        NotificationCenter.default.post(name: .temaEditorChanged, object: nil)
    }

    /// Sent by the menu (the item carries the command) and by the Palette comandi (the sender is the command).
    @objc func chooseAspettoEditor(_ sender: Any?) {
        guard case .aspettoEditor(let scelta) = sender as? Command ?? (sender as? NSMenuItem)?.representedObject as? Command else { return }
        Self.preferenzaAspettoEditor.scelta = scelta
        NotificationCenter.default.post(name: .temaEditorChanged, object: nil)
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.representedObject as? Command {
        case .temaEditor(let tema):
            menuItem.state = tema == Self.preferenzaTemaEditor.tema ? .on : .off
            return true
        case .aspettoEditor(let scelta):
            menuItem.state = scelta == Self.preferenzaAspettoEditor.scelta ? .on : .off
            return true
        default:
            break
        }
        let scelta: SceltaAspetto? = switch menuItem.action {
        case #selector(chooseAspettoSistema(_:)): .sistema
        case #selector(chooseAspettoChiaro(_:)): .chiaro
        case #selector(chooseAspettoScuro(_:)): .scuro
        default: nil
        }
        menuItem.state = scelta == preferenzaAspetto.scelta ? .on : .off
        if menuItem.action == #selector(toggleControlloAggiornamenti(_:)) { menuItem.state = controllo.isEnabled ? .on : .off }
        return true
    }

    // MARK: Controllo aggiornamenti

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotificationCenter.default.addObserver(self, selector: #selector(windowDidBecomeKey(_:)), name: NSWindow.didBecomeKeyNotification, object: nil)
        checkAutomatically()
        timer = Timer.scheduledTimer(withTimeInterval: 24 * 60 * 60, repeats: true) { _ in
            MainActor.assumeIsolated { (NSApp.delegate as? AppDelegate)?.checkAutomatically() }
        }
    }

    private func checkAutomatically() {
        Task {
            if let update = await controllo.checkAutomatically() { show(update) }
        }
    }

    @objc func toggleControlloAggiornamenti(_ sender: Any?) {
        controllo.isEnabled.toggle()
    }

    @objc func checkForUpdatesNow(_ sender: Any?) {
        Task {
            switch await controllo.checkNow() {
            case .disponibile(let update): show(update)
            case .aggiornata: HUD.show(loc("Hydragram è aggiornata"), over: NSApp.keyWindow ?? NSApp.mainWindow)
            case .errore: HUD.show(loc("Impossibile controllare gli aggiornamenti"), over: NSApp.keyWindow ?? NSApp.mainWindow)
            }
        }
    }

    /// The banner goes on the front Documento window.
    private func show(_ update: Aggiornamento) {
        guard let front = NSApp.orderedWindows.lazy.compactMap({ $0.windowController as? DocumentWindowController }).first else {
            pending = update
            return
        }
        pending = nil
        front.showUpdate(update) { [controllo] in controllo.ignore(update.version) }
    }

    @objc private func windowDidBecomeKey(_ notification: Notification) {
        if let pending { show(pending) }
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
        alert.messageText = loc("Imposta Hydragram come app predefinita")
        alert.informativeText = loc("Scegli i tipi di file da aprire con Hydragram al doppio clic.")
        alert.accessoryView = stack
        alert.addButton(withTitle: loc("Imposta"))
        alert.addButton(withTitle: loc("Annulla"))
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
        case .command(.salvaConNome): #selector(NSDocument.saveAs(_:))
        case .command(.ricaricaDaDisco): #selector(DocumentWindowController.reloadFromDisk(_:))
        case .command(.esporta): #selector(DocumentWindowController.exportImage(_:))
        case .command(.copiaAnteprima): #selector(DocumentWindowController.copyAnteprima(_:))
        case .command(.nuovoDocumento): #selector(NSDocumentController.newDocument(_:))
        case .command(.apri): #selector(NSDocumentController.openDocument(_:))
        case .command(.mostraNelFinder): #selector(DocumentWindowController.showInFinder(_:))
        case .command(.copiaPercorso): #selector(DocumentWindowController.copyFilePath(_:))
        case .command(.rimuoviDaiFileRecenti): #selector(DocumentWindowController.removeFromFileRecenti(_:))
        case .command(.impostaAppPredefinita): #selector(AppDelegate.setAsDefaultApp(_:))
        case .command(.controlloAggiornamenti): #selector(AppDelegate.toggleControlloAggiornamenti(_:))
        case .command(.controllaAggiornamentiOra): #selector(AppDelegate.checkForUpdatesNow(_:))
        case .command(.aspettoSistema): #selector(AppDelegate.chooseAspettoSistema(_:))
        case .command(.aspettoChiaro): #selector(AppDelegate.chooseAspettoChiaro(_:))
        case .command(.aspettoScuro): #selector(AppDelegate.chooseAspettoScuro(_:))
        case .command(.temaEditor): #selector(AppDelegate.chooseTemaEditor(_:))
        case .command(.aspettoEditor): #selector(AppDelegate.chooseAspettoEditor(_:))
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

/// Transient message at the bottom left of the window (centre of the screen with no window), as in the prototype.
enum HUD {
    static func show(_ text: String, over window: NSWindow?) {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 12)
        label.textColor = .white
        let size = label.fittingSize
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: size.width + 24, height: size.height + 14), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        let background = NSView(frame: panel.contentLayoutRect)
        background.wantsLayer = true
        background.layer?.cornerRadius = 8
        background.layer?.backgroundColor = NSColor(srgbRed: 0.08, green: 0.08, blue: 0.09, alpha: 0.92).cgColor
        label.frame = NSRect(x: 12, y: 7, width: size.width, height: size.height)
        background.addSubview(label)
        panel.contentView = background
        if let window {
            panel.setFrameOrigin(NSPoint(x: window.frame.minX + 14, y: window.frame.minY + 14))
            window.addChildWindow(panel, ordered: .above)
        } else {
            panel.center()
            panel.orderFrontRegardless()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            panel.parent?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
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
    static let temaEditorChanged = Notification.Name("temaEditorChanged")
}

extension NSApplication {
    /// The Aspetto the app shows now: the global override, else macOS.
    var aspetto: Aspetto {
        effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .scuro : .chiaro
    }
}
