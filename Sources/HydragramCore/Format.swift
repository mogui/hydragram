import Foundation

/// The content type of a Documento. The raw value is the id passed to the Pagina Documento.
public enum Format: String, CaseIterable, Sendable {
    case excalidraw, plantuml, mermaid, d2, dot, markdown

    /// The name shown in the chrome.
    public var displayName: String {
        switch self {
        case .excalidraw: "Excalidraw"
        case .plantuml: "PlantUML"
        case .mermaid: "Mermaid"
        case .d2: "D2"
        case .dot: "Graphviz DOT"
        case .markdown: "Markdown"
        }
    }

    /// Registro dei Formati: file extensions (without the leading dot) per Formato.
    var extensions: [String] {
        switch self {
        case .excalidraw: ["excalidraw", "excalidraw.svg", "excalidraw.png"]
        case .plantuml: ["puml", "plantuml", "pu"]
        case .mermaid: ["mmd", "mermaid"]
        case .d2: ["d2"]
        case .dot: ["gv", "dot"]
        case .markdown: ["md", "markdown"]
        }
    }

    /// The extension given to a new file of this Formato.
    public var primaryExtension: String { extensions[0] }

    /// The extension proposed when saving: the current file's one (an Excalidraw image variant stays one), else the primary.
    public func saveExtension(for fileURL: URL?) -> String {
        guard let fileURL, let match = Self.match(fileName: fileURL.lastPathComponent), match.format == self else { return primaryExtension }
        return match.ext
    }

    /// The Formato of a file name; the longest matching compound extension wins.
    init?(fileName: String) {
        guard let match = Self.match(fileName: fileName) else { return nil }
        self = match.format
    }

    /// The Formato of a file name and the extension that matched it (the longest compound one).
    static func match(fileName: String) -> (format: Format, ext: String)? {
        let name = fileName.lowercased()
        return Format.allCases
            .flatMap { format in format.extensions.map { (format: format, ext: $0) } }
            .filter { name.hasSuffix(".\($0.ext)") }
            .max { $0.ext.count < $1.ext.count }
    }

    /// The content of a file of this Formato as pushed to the Pagina Documento: the Sorgente (`nil` if not UTF-8),
    /// or for Excalidraw the file's bytes in base64.
    public func content(of data: Data) -> String? {
        self == .excalidraw ? data.base64EncodedString() : String(data: data, encoding: .utf8)
    }

    /// The bytes written to the file for `content`; throws when an Excalidraw content is not base64.
    public func data(of content: String) throws -> Data {
        guard self == .excalidraw else { return Data(content.utf8) }
        guard let data = Data(base64Encoded: content) else { throw CocoaError(.fileWriteUnknown) }
        return data
    }
}
