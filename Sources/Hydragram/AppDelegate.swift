import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        _ = DocumentController()
        NSApp.mainMenu = mainMenu()
    }

    private func mainMenu() -> NSMenu {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        appItem.submenu = NSMenu(title: "Hydragram")
        appItem.submenu?.addItem(withTitle: "Esci da Hydragram", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(appItem)

        let fileItem = NSMenuItem()
        fileItem.submenu = NSMenu(title: "File")
        fileItem.submenu?.addItem(withTitle: "Nuovo...", action: #selector(NSDocumentController.newDocument(_:)), keyEquivalent: "n")
        fileItem.submenu?.addItem(withTitle: "Apri...", action: #selector(NSDocumentController.openDocument(_:)), keyEquivalent: "o")
        fileItem.submenu?.addItem(withTitle: "Chiudi", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileItem.submenu?.addItem(withTitle: "Salva", action: #selector(NSDocument.save(_:)), keyEquivalent: "s")
        menu.addItem(fileItem)

        let editItem = NSMenuItem()
        editItem.submenu = NSMenu(title: "Modifica")
        editItem.submenu?.addItem(withTitle: "Annulla", action: Selector(("undo:")), keyEquivalent: "z")
        editItem.submenu?.addItem(withTitle: "Ripeti", action: Selector(("redo:")), keyEquivalent: "Z")
        editItem.submenu?.addItem(.separator())
        editItem.submenu?.addItem(withTitle: "Taglia", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editItem.submenu?.addItem(withTitle: "Copia", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editItem.submenu?.addItem(withTitle: "Incolla", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editItem.submenu?.addItem(withTitle: "Seleziona tutto", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        menu.addItem(editItem)

        // Layout commands; #8 replaces this with the command registry.
        let viewItem = NSMenuItem()
        viewItem.submenu = NSMenu(title: "Vista")
        viewItem.submenu?.addItem(withTitle: "Solo Anteprima", action: #selector(DocumentWindowController.showLayoutAnteprima(_:)), keyEquivalent: "")
        viewItem.submenu?.addItem(withTitle: "Affiancato", action: #selector(DocumentWindowController.showLayoutAffiancato(_:)), keyEquivalent: "")
        viewItem.submenu?.addItem(withTitle: "Solo Sorgente", action: #selector(DocumentWindowController.showLayoutSorgente(_:)), keyEquivalent: "")
        viewItem.submenu?.addItem(withTitle: "Layout successivo", action: #selector(DocumentWindowController.showNextLayout(_:)), keyEquivalent: "\\")
        menu.addItem(viewItem)

        // macOS adds the native tab commands to the Window menu.
        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Finestra")
        windowMenu.addItem(withTitle: "Riduci a icona", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowItem.submenu = windowMenu
        menu.addItem(windowItem)
        NSApp.windowsMenu = windowMenu
        return menu
    }
}
