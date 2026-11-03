import AppKit
import HydragramCore

@objc(HydragramDocument)
final class Document: NSDocument {
    private(set) var format: Format = .mermaid
    /// `nil` when the file is not text: the Documento has no Sorgente and saving writes back the original bytes.
    private(set) var session: DocumentSession?
    private var originalData = Data()

    override func makeWindowControllers() {
        addWindowController(DocumentWindowController(document: self))
    }

    override func read(from url: URL, ofType typeName: String) throws {
        let data = try Data(contentsOf: url)
        let opened = try OpenedDocument(fileURL: url, data: data)
        // Documents are read on the main thread (canConcurrentlyReadDocuments is false).
        MainActor.assumeIsolated {
            format = opened.format
            session = opened.sorgente.map {
                DocumentSession(content: $0, watcher: DirectoryWatcher(fileURL: url), clock: DispatchClock())
            }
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
                MainActor.assumeIsolated { self.session?.saved() }
            }
            completionHandler(error)
        }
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
