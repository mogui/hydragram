import AppKit
import HydragramCore

@objc(HydragramDocument)
final class Document: NSDocument {
    private(set) var format: Format = .mermaid
    /// `nil` when the file is not text: the Documento has no Sorgente and saving writes back the original bytes.
    private(set) var session: DocumentSession?
    private var originalData = Data()

    /// A Documento without a file, started from a template.
    convenience init(untitled opened: OpenedDocument) {
        self.init()
        fileType = "public.data"
        format = opened.format
        session = opened.sorgente.map { DocumentSession(content: $0, clock: DispatchClock()) }
    }

    override func defaultDraftName() -> String { "Senza titolo" }

    override func fileNameExtension(forType typeName: String, saveOperation: NSDocument.SaveOperationType) -> String? {
        MainActor.assumeIsolated { format.primaryExtension }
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
            session = opened.sorgente.map { DocumentSession(content: $0, clock: DispatchClock()) }
            session?.watch(DirectoryWatcher(fileURL: url))
            originalData = data
        }
    }

    override func data(ofType typeName: String) throws -> Data {
        MainActor.assumeIsolated { session.map { Data($0.content.utf8) } ?? originalData }
    }

    override func save(
        to url: URL, ofType typeName: String, for saveOperation: NSDocument.SaveOperationType,
        completionHandler: @escaping (Error?) -> Void
    ) {
        super.save(to: url, ofType: typeName, for: saveOperation) { error in
            if error == nil, saveOperation != .autosaveElsewhereOperation, saveOperation != .saveToOperation {
                MainActor.assumeIsolated {
                    self.session?.saved()
                    if saveOperation == .saveAsOperation { self.session?.watch(DirectoryWatcher(fileURL: url)) }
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

    /// After a Ricarica the file on disk is what the Documento shows: record its date, or saving would warn about an external change.
    func didReload() {
        fileModificationDate = fileURL.flatMap { try? FileManager.default.attributesOfItem(atPath: $0.path)[.modificationDate] as? Date }
        syncModificheNonSalvate()
    }
}
