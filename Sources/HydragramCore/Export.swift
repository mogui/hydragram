import Foundation

/// An image export of a diagram. The raw value is the id passed to the Pagina Documento and the file extension.
public enum TipoExport: String, CaseIterable, Sendable {
    case png, svg

    /// The file name proposed in the save panel: the Documento's name with the export extension.
    public func nomeProposto(for fileURL: URL?) -> String {
        "\(fileURL?.deletingPathExtension().lastPathComponent ?? "Senza titolo").\(rawValue)"
    }
}

extension Format {
    /// Registro dei Formati: the exports of this Formato, in menu order.
    public var exports: [TipoExport] {
        switch self {
        case .plantuml, .mermaid, .d2, .dot: [.png, .svg]
        case .excalidraw, .markdown: []
        }
    }
}

/// The settings of the save panel accessory remembered per export type. `scala` applies to PNG only.
public struct ImpostazioniTipoExport: Equatable, Sendable {
    public var scala: Int
    public var sfondoTrasparente: Bool

    public init(scala: Int, sfondoTrasparente: Bool) {
        self.scala = scala
        self.sfondoTrasparente = sfondoTrasparente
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
            return ImpostazioniTipoExport(scala: saved?["scala"] as? Int ?? 2, sfondoTrasparente: saved?["sfondoTrasparente"] as? Bool ?? false)
        }
        set { store.set(["scala": newValue.scala, "sfondoTrasparente": newValue.sfondoTrasparente], forKey: Self.key(tipo)) }
    }

    public var tema: Aspetto {
        get { store.string(forKey: Self.temaKey).flatMap(Aspetto.init(rawValue:)) ?? .chiaro }
        set { store.set(newValue.rawValue, forKey: Self.temaKey) }
    }
}
