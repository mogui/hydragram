import AppKit
import HydragramCore

@objc(HydragramDocument)
final class Document: NSDocument {
    private(set) var format: Format = .mermaid
    /// `nil` for an unreadable file (a Formato testuale that is not UTF-8).
    private(set) var session: DocumentSession?
    private var originalData = Data()
    /// Set for an unreadable file: the error banner is shown and the file is never saved.
    private(set) var openingError: String?

    /// A Documento without a file, started from a template.
    convenience init(untitled opened: OpenedDocument) {
        self.init()
        fileType = "public.data"
        format = opened.format
        session = opened.content.map { DocumentSession(content: $0, format: opened.format, clock: DispatchClock()) }
    }

    override func defaultDraftName() -> String { loc("Senza titolo") }

    override func fileNameExtension(forType typeName: String, saveOperation: NSDocument.SaveOperationType) -> String? {
        MainActor.assumeIsolated { format.saveExtension(for: fileURL) }
    }

    override func makeWindowControllers() {
        addWindowController(DocumentWindowController(document: self))
    }

    override func read(from url: URL, ofType typeName: String) throws {
        let data = try Data(contentsOf: url)
        let opened = try OpenedDocument(fileURL: url, data: data)
        // Documents are read on the main thread (canConcurrentlyReadDocuments is false).
        MainActor.assumeIsolated {
            format = opened.format
            session = opened.content.map { DocumentSession(content: $0, format: opened.format, clock: DispatchClock()) }
            session?.watch(DirectoryWatcher(fileURL: url))
            originalData = data
            openingError = opened.openingError
        }
    }

    /// The page cannot open the file (an Excalidraw file without a valid scene): read-only, never saved.
    func cannotOpen(_ error: String) {
        openingError = error
    }

    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        let saves = [#selector(save(_:)), #selector(saveAs(_:)), #selector(saveTo(_:)), #selector(duplicate(_:))]
        if openingError != nil, let action = item.action, saves.contains(action) { return false }
        return super.validateUserInterfaceItem(item)
    }

    override func data(ofType typeName: String) throws -> Data {
        if MainActor.assumeIsolated({ openingError != nil }) { throw CocoaError(.fileWriteNoPermission) }
        return try MainActor.assumeIsolated { try session.map { try format.data(of: $0.content) } ?? originalData }
    }

    override func save(
        to url: URL, ofType typeName: String, for saveOperation: NSDocument.SaveOperationType,
        completionHandler: @escaping (Error?) -> Void
    ) {
        // The Excalidraw canvas produces the file's new bytes only on request.
        if format == .excalidraw, openingError == nil, let controller = windowControllers.first as? DocumentWindowController {
            controller.sceneContent { result in
                switch result {
                case .success(let content):
                    self.session?.userEdited(content)
                    self.saveContent(to: url, ofType: typeName, for: saveOperation, completionHandler: completionHandler)
                case .failure(let error):
                    completionHandler(error)
                }
            }
            return
        }
        saveContent(to: url, ofType: typeName, for: saveOperation, completionHandler: completionHandler)
    }

    private func saveContent(
        to url: URL, ofType typeName: String, for saveOperation: NSDocument.SaveOperationType,
        completionHandler: @escaping (Error?) -> Void
    ) {
        super.save(to: url, ofType: typeName, for: saveOperation) { error in
            if error == nil, saveOperation != .autosaveElsewhereOperation, saveOperation != .saveToOperation {
                MainActor.assumeIsolated {
                    self.session?.saved()
                    if saveOperation == .saveAsOperation {
                        self.session?.watch(DirectoryWatcher(fileURL: url))
                        (self.windowControllers.first as? DocumentWindowController)?.didSaveAs(url)
                    }
                }
            }
            completionHandler(error)
        }
    }

    override func printOperation(withSettings printSettings: [NSPrintInfo.AttributeKey: Any]) throws -> NSPrintOperation {
        guard let controller = windowControllers.first as? DocumentWindowController else {
            return try super.printOperation(withSettings: printSettings)
        }
        return controller.printOperation(printInfo: printInfo)
    }

    /// Mirrors the Sessione's Modifiche non salvate in the native indicator.
    func syncModificheNonSalvate() {
        guard let session else { return }
        updateChangeCount(session.isModified ? .changeDone : .changeCleared)
    }

    /// Always the date on disk: the Sessione decides about external changes (Ricarica, Conflitto, Mantieni le mie),
    /// so `Cmd+S` never shows NSDocument's "changed by another application" alert.
    override var fileModificationDate: Date? {
        get { fileURL.flatMap { try? FileManager.default.attributesOfItem(atPath: $0.path)[.modificationDate] as? Date } }
        set {}
    }

    /// The DirectoryWatcher follows renames and moves (a move to the Trash is a deletion), coordinated or not.
    override func presentedItemDidMove(to newURL: URL) {}

    /// A deleted file leaves the Documento open with the File eliminato banner.
    override func accommodatePresentedItemDeletion(completionHandler: @escaping ((any Error)?) -> Void) {
        completionHandler(nil)
    }

    /// The file was renamed or moved: follow it, with title and File recenti.
    func didMove(to url: URL) {
        if let old = fileURL { DocumentController.fileRecenti.moved(from: old, to: url) }
        fileURL = url
    }
}
