import Foundation

/// Minimal templates for `Cmd+N`: one `template.<primaryExtension>` file per Formato in `directory`.
public struct Templates: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    /// The Formati `Cmd+N` offers: those with a template file.
    public var formats: [Format] {
        Format.allCases.filter { FileManager.default.fileExists(atPath: file(for: $0).path) }
    }

    /// A Documento without a file, starting from the Formato's template.
    public func untitled(_ format: Format) throws -> OpenedDocument {
        let url = file(for: format)
        return try OpenedDocument(fileURL: url, data: Data(contentsOf: url))
    }

    private func file(for format: Format) -> URL {
        directory.appendingPathComponent("template.\(format.primaryExtension)")
    }
}
