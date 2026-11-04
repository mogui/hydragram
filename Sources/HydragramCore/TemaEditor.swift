/// Global theme of the Sorgente; each has a light and a dark variant that follows the Aspetto.
/// The raw value is the id passed to the Pagina Documento.
public enum TemaEditor: String, CaseIterable, Sendable {
    case github, one, solarized, nord

    public var displayName: String {
        switch self {
        case .github: "GitHub"
        case .one: "One"
        case .solarized: "Solarized"
        case .nord: "Nord"
        }
    }
}

/// The persisted Tema editor, GitHub by default.
public final class PreferenzaTemaEditor {
    private static let key = "temaEditor"
    private let store: KeyValueStore

    public init(store: KeyValueStore) {
        self.store = store
    }

    public var tema: TemaEditor {
        get { store.string(forKey: Self.key).flatMap(TemaEditor.init(rawValue:)) ?? .github }
        set { store.set(newValue.rawValue, forKey: Self.key) }
    }
}
