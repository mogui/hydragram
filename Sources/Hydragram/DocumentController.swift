import AppKit
import HydragramCore

/// Opens Documenti and creates new ones from the Formato templates (`Cmd+N`).
final class DocumentController: NSDocumentController {
    static let fileRecenti = FileRecenti(store: UserDefaults.standard)
    @MainActor static let libreria = Libreria(fileURL: URL.applicationSupportDirectory.appendingPathComponent("Hydragram/libreria.excalidrawlib"))
    private let templates = Templates(directory: Bundle.main.resourceURL!.appendingPathComponent("templates"))

    override func newDocument(_ sender: Any?) {
        let formats = templates.formats
        let picker = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 220, height: 26))
        picker.addItems(withTitles: formats.map(\.displayName))

        let alert = NSAlert()
        alert.messageText = loc("Nuovo Documento")
        alert.informativeText = loc("Scegli il Formato.")
        alert.accessoryView = picker
        alert.addButton(withTitle: loc("Crea"))
        alert.addButton(withTitle: loc("Annulla"))
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        do {
            let document = Document(untitled: try templates.untitled(formats[picker.indexOfSelectedItem]))
            addDocument(document)
            document.makeWindowControllers()
            document.showWindows()
        } catch {
            presentError(error)
        }
    }

    /// Every way of opening a file (Finder, Cmd+O, drop, Palette comandi) puts it at the top of the File recenti.
    /// A `.excalidrawlib` creates no Documento: its elements go to the Libreria.
    override func openDocument(
        withContentsOf url: URL, display displayDocument: Bool,
        completionHandler: @escaping (NSDocument?, Bool, (any Error)?) -> Void
    ) {
        if LinkDestination(fileURL: url) == .libreria {
            importLibreria(url)
            return completionHandler(nil, false, CocoaError(.userCancelled))
        }
        super.openDocument(withContentsOf: url, display: displayDocument) { document, alreadyOpen, error in
            if document != nil { Self.fileRecenti.opened(url) }
            completionHandler(document, alreadyOpen, error)
        }
    }

    /// Asks to add the elements of a `.excalidrawlib` not yet in the Libreria.
    func importLibreria(_ url: URL) {
        let window = NSApp.keyWindow ?? NSApp.mainWindow
        let nuovi: [Libreria.Item]
        do {
            nuovi = try Self.libreria.newItems(in: Data(contentsOf: url))
        } catch {
            NSApp.presentError(error)
            return
        }
        guard !nuovi.isEmpty else {
            let message = loc("Nessun nuovo elemento: già tutti nella Libreria")
            if window != nil { return HUD.show(message, over: window) }
            let alert = NSAlert()
            alert.messageText = message
            alert.runModal()
            return
        }
        let alert = NSAlert()
        alert.messageText = loc("Aggiungere %@ alla Libreria?", Self.elementi(nuovi.count))
        alert.informativeText = loc("Da %@. La Libreria è condivisa da tutti i Documenti Excalidraw.", url.lastPathComponent)
        alert.addButton(withTitle: loc("Aggiungi"))
        alert.addButton(withTitle: loc("Annulla"))
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        Self.libreria.add(nuovi)
        if window != nil {
            HUD.show(nuovi.count == 1 ? loc("1 elemento aggiunto alla Libreria") : loc("%@ elementi aggiunti alla Libreria", "\(nuovi.count)"), over: window)
        }
    }

    private static func elementi(_ count: Int) -> String { count == 1 ? loc("1 elemento") : loc("%@ elementi", "\(count)") }

    /// Opens dropped files; an already open file brings its window forward.
    func open(_ urls: [URL]) {
        for url in urls {
            openDocument(withContentsOf: url, display: true) { _, _, error in
                if let error { NSApp.presentError(error) }
            }
        }
    }
}
