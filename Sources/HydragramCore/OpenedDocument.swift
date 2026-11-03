import Foundation

/// A file opened as a Documento: its Formato and, for text files, its Sorgente.
public struct OpenedDocument: Sendable {
    public let format: Format
    /// `nil` when the file is not text (binary variants, invalid UTF-8): it is shown without a Sorgente and never rewritten.
    public let sorgente: String?

    public init(fileURL: URL, data: Data) throws {
        guard let format = Format(fileName: fileURL.lastPathComponent) else {
            throw UnsupportedFormat(fileName: fileURL.lastPathComponent)
        }
        self.format = format
        sorgente = String(data: data, encoding: .utf8)
    }
}

public struct UnsupportedFormat: LocalizedError, Equatable {
    public let fileName: String

    public var errorDescription: String? {
        let ext = (fileName as NSString).pathExtension
        return ext.isEmpty ? "Hydragram non apre file senza estensione." : "Hydragram non apre file .\(ext)."
    }
}
