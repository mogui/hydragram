import AppKit

@objc(HydragramDocument)
final class Document: NSDocument {
    var content = ""

    override func makeWindowControllers() {
        addWindowController(DocumentWindowController(document: self))
    }

    override func read(from data: Data, ofType typeName: String) throws {
        let text = String(decoding: data, as: UTF8.self)
        // Documents are read on the main thread (canConcurrentlyReadDocuments is false).
        MainActor.assumeIsolated { content = text }
    }

    override func data(ofType typeName: String) throws -> Data {
        MainActor.assumeIsolated { Data(content.utf8) }
    }
}
