import AppKit
import HydragramCore

@objc(HydragramDocument)
final class Document: NSDocument {
    private(set) var format: Format = .mermaid
    /// `nil` when the file is not text: the Documento has no Sorgente and saving writes back the original bytes.
    var content: String?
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
            content = opened.sorgente
            originalData = data
        }
    }

    override func data(ofType typeName: String) throws -> Data {
        MainActor.assumeIsolated { content.map { Data($0.utf8) } ?? originalData }
    }
}
