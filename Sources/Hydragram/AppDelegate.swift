import AppKit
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

    func applicationWillFinishLaunching(_ notification: Notification) {
        _ = DocumentController()
        NSApp.mainMenu = mainMenu()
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
            case .aggiornata: HUD.show("Hydragram è aggiornata", over: NSApp.keyWindow ?? NSApp.mainWindow)
            case .errore: HUD.show("Impossibile controllare gli aggiornamenti", over: NSApp.keyWindow ?? NSApp.mainWindow)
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

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(toggleControlloAggiornamenti(_:)) { menuItem.state = controllo.isEnabled ? .on : .off }
        return true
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
        case .command(.controlloAggiornamenti): #selector(AppDelegate.toggleControlloAggiornamenti(_:))
        case .command(.controllaAggiornamentiOra): #selector(AppDelegate.checkForUpdatesNow(_:))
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

/// Transient message at the bottom left of the window (centre of the screen with no window), as in the prototype.
private enum HUD {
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
