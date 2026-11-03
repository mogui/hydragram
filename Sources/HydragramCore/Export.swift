import Foundation

/// An export of the Anteprima: an image of a diagram or of the Mappa, or the PDF of the Anteprima testo.
/// The raw value is the id passed to the Pagina Documento and the file extension.
public enum TipoExport: String, CaseIterable, Sendable {
    case png, svg, pdf

    /// The file name proposed in the save panel: the Documento's name without its Formato extension, with the export
    /// extension; `incorporaScena` proposes the Excalidraw image variant (`.excalidraw.png`, `.excalidraw.svg`).
    public func nomeProposto(for fileURL: URL?, incorporaScena: Bool = false) -> String {
        var name = fileURL?.lastPathComponent ?? "Senza titolo"
        if let ext = Format.allCases.flatMap(\.extensions).filter({ name.lowercased().hasSuffix(".\($0)") }).max(by: { $0.count < $1.count }) {
            name.removeLast(ext.count + 1)
        }
        return "\(name).\(incorporaScena ? "excalidraw." : "")\(rawValue)"
    }
}

/// What Copia Anteprima writes on the pasteboard: PNG 2x plus SVG, or HTML plus RTF.
public enum Copia: Sendable {
    case immagine, richText
}

extension Format {
    /// Registro dei Formati: the exports of this Formato, in menu order. Markdown depends on the Anteprima shown (Anteprima testo or Mappa).
    public func exports(_ soloAnteprima: SoloAnteprima = SoloAnteprima()) -> [TipoExport] {
        switch self {
        case .plantuml, .mermaid, .d2, .dot, .excalidraw: [.png, .svg]
        case .markdown: Self.mostraMappa(soloAnteprima) ? [.png, .svg] : [.pdf]
        }
    }

    /// Registro dei Formati: the Copia Anteprima of this Formato.
    public func copia(_ soloAnteprima: SoloAnteprima = SoloAnteprima()) -> Copia {
        self == .markdown && !Self.mostraMappa(soloAnteprima) ? .richText : .immagine
    }

    private static func mostraMappa(_ soloAnteprima: SoloAnteprima) -> Bool {
        soloAnteprima.value(of: .markdownAnteprima) == .text("Mappa")
    }
}

/// The settings of the save panel accessory remembered per export type. `scala` applies to PNG only,
/// `incorporaScena` (the Excalidraw scene embedded in the image) to Excalidraw only.
public struct ImpostazioniTipoExport: Equatable, Sendable {
    public var scala: Int
    public var sfondoTrasparente: Bool
    public var incorporaScena: Bool

    public init(scala: Int, sfondoTrasparente: Bool, incorporaScena: Bool = false) {
        self.scala = scala
        self.sfondoTrasparente = sfondoTrasparente
        self.incorporaScena = incorporaScena
    }
}

/// The last export settings, global: scale and transparent background per type, one tema also used by Copia Anteprima.
public final class ImpostazioniExport {
    private static let temaKey = "exportTema"
    private let store: KeyValueStore

    public init(store: KeyValueStore) {
        self.store = store
    }

    private static func key(_ tipo: TipoExport) -> String { "export.\(tipo.rawValue)" }

    public subscript(tipo: TipoExport) -> ImpostazioniTipoExport {
        get {
            let saved = store.dictionary(forKey: Self.key(tipo))
            return ImpostazioniTipoExport(
                scala: saved?["scala"] as? Int ?? 2, sfondoTrasparente: saved?["sfondoTrasparente"] as? Bool ?? false,
                incorporaScena: saved?["incorporaScena"] as? Bool ?? false
            )
        }
        set {
            let saved: [String: Any] = ["scala": newValue.scala, "sfondoTrasparente": newValue.sfondoTrasparente, "incorporaScena": newValue.incorporaScena]
            store.set(saved, forKey: Self.key(tipo))
        }
    }

    public var tema: Aspetto {
        get { store.string(forKey: Self.temaKey).flatMap(Aspetto.init(rawValue:)) ?? .chiaro }
        set { store.set(newValue.rawValue, forKey: Self.temaKey) }
    }
}
