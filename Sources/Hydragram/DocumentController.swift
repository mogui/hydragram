import AppKit
import HydragramCore

/// Opens Documenti and creates new ones from the Formato templates (`Cmd+N`).
final class DocumentController: NSDocumentController {
    static let fileRecenti = FileRecenti(store: UserDefaults.standard)
    private let templates = Templates(directory: Bundle.main.resourceURL!.appendingPathComponent("templates"))

    override func newDocument(_ sender: Any?) {
        let formats = templates.formats
        let picker = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 220, height: 26))
        picker.addItems(withTitles: formats.map(\.displayName))

        let alert = NSAlert()
        alert.messageText = "Nuovo Documento"
        alert.informativeText = "Scegli il Formato."
        alert.accessoryView = picker
        alert.addButton(withTitle: "Crea")
        alert.addButton(withTitle: "Annulla")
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
    override func openDocument(
        withContentsOf url: URL, display displayDocument: Bool,
        completionHandler: @escaping (NSDocument?, Bool, (any Error)?) -> Void
    ) {
        super.openDocument(withContentsOf: url, display: displayDocument) { document, alreadyOpen, error in
            if document != nil { Self.fileRecenti.opened(url) }
            completionHandler(document, alreadyOpen, error)
        }
    }

    /// Opens dropped files; an already open file brings its window forward.
    func open(_ urls: [URL]) {
        for url in urls {
            openDocument(withContentsOf: url, display: true) { _, _, error in
                if let error { NSApp.presentError(error) }
            }
        }
    }
}

private extension Format {
    var displayName: String {
        switch self {
        case .excalidraw: "Excalidraw"
        case .plantuml: "PlantUML"
        case .mermaid: "Mermaid"
        case .d2: "D2"
        case .dot: "Graphviz DOT"
        case .markdown: "Markdown"
        }
    }
}
