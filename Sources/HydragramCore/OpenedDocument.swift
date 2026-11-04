import Foundation

/// A file opened as a Documento: its Formato and its content.
public struct OpenedDocument: Sendable {
    public let format: Format
    /// The Sorgente of a Formato testuale, or the file's bytes in base64 for Excalidraw; `nil` for a text file that is not UTF-8.
    public let content: String?
    /// The error banner of an unreadable file (e.g. a Word `.dot` template): read-only, never saved.
    public let openingError: String?

    public init(fileURL: URL, data: Data) throws {
        guard let format = Format(fileName: fileURL.lastPathComponent) else {
            throw UnsupportedFormat(fileName: fileURL.lastPathComponent)
        }
        self.format = format
        content = format.content(of: data)
        openingError = content == nil
            ? loc("File illeggibile: non è un file di testo. Aperto in sola lettura, non verrà salvato.") : nil
    }
}

public struct UnsupportedFormat: LocalizedError, Equatable {
    public let fileName: String

    public var errorDescription: String? {
        let ext = (fileName as NSString).pathExtension
        return ext.isEmpty ? loc("Hydragram non apre file senza estensione.") : loc("Hydragram non apre file .%@.", ext)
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
