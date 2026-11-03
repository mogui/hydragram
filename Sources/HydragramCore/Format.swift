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

    /// The Formato of a file name; the longest matching compound extension wins.
    init?(fileName: String) {
        let name = fileName.lowercased()
        let match = Format.allCases
            .flatMap { format in format.extensions.map { (format, $0) } }
            .filter { name.hasSuffix(".\($0.1)") }
            .max { $0.1.count < $1.1.count }
        guard let match else { return nil }
        self = match.0
    }
}
