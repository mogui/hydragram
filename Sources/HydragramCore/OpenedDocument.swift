import Foundation

/// A file opened as a Documento: its Formato and, for text files, its Sorgente.
public struct OpenedDocument: Sendable {
    public let format: Format
    /// `nil` when the file is not text (binary variants, invalid UTF-8): it is shown without a Sorgente and never rewritten.
    public let sorgente: String?
    /// The error banner of an unreadable file (e.g. a Word `.dot` template): read-only, never saved.
    public let openingError: String?

    public init(fileURL: URL, data: Data) throws {
        guard let format = Format(fileName: fileURL.lastPathComponent) else {
            throw UnsupportedFormat(fileName: fileURL.lastPathComponent)
        }
        self.format = format
        sorgente = String(data: data, encoding: .utf8)
        openingError = sorgente == nil && format != .excalidraw
            ? "File illeggibile: non è un file di testo. Aperto in sola lettura, non verrà salvato." : nil
    }
}

public struct UnsupportedFormat: LocalizedError, Equatable {
    public let fileName: String

    public var errorDescription: String? {
        let ext = (fileName as NSString).pathExtension
        return ext.isEmpty ? "Hydragram non apre file senza estensione." : "Hydragram non apre file .\(ext)."
    }
}

/// Where a local file linked from a Documento opens.
public enum LinkDestination: Equatable, Sendable {
    /// A file of a Formato: opened as a Documento.
    case documento
    /// An Excalidraw library: its elements go to the Libreria.
    case libreria
    /// Any other file: opened with its default macOS app.
    case appPredefinita

    public init(fileURL: URL) {
        if Format(fileName: fileURL.lastPathComponent) != nil {
            self = .documento
        } else if fileURL.pathExtension.lowercased() == "excalidrawlib" {
            self = .libreria
        } else {
            self = .appPredefinita
        }
    }
}
