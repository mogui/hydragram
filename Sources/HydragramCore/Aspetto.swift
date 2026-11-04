/// The light or dark mode of the app and of the Anteprime. The raw value is the id passed to the Pagina Documento.
public enum Aspetto: String, Sendable {
    case chiaro, scuro
}

/// The global Aspetto choice of the app and of the Anteprime: follow macOS, or force light or dark.
public enum SceltaAspetto: String, CaseIterable, Sendable {
    case sistema, chiaro, scuro
}

/// The persisted global Aspetto override, light by default; macOS resolves `sistema` against its own Aspetto.
public final class PreferenzaAspetto {
    private static let key = "aspetto"
    private let store: KeyValueStore

    public init(store: KeyValueStore) {
        self.store = store
    }

    public var scelta: SceltaAspetto {
        get { store.string(forKey: Self.key).flatMap(SceltaAspetto.init(rawValue:)) ?? .chiaro }
        set { store.set(newValue.rawValue, forKey: Self.key) }
    }
}

/// The light or dark variant of the Sorgente, independent of the Anteprima.
public enum SceltaAspettoEditor: String, CaseIterable, Sendable {
    case anteprima, chiaro, scuro

    /// The variant to show while the Anteprima is in `anteprima`.
    public func risolto(anteprima: Aspetto) -> Aspetto {
        switch self {
        case .anteprima: anteprima
        case .chiaro: .chiaro
        case .scuro: .scuro
        }
    }
}

/// The persisted Aspetto editor, dark by default.
public final class PreferenzaAspettoEditor {
    private static let key = "aspettoEditor"
    private let store: KeyValueStore

    public init(store: KeyValueStore) {
        self.store = store
    }

    public var scelta: SceltaAspettoEditor {
        get { store.string(forKey: Self.key).flatMap(SceltaAspettoEditor.init(rawValue:)) ?? .scuro }
        set { store.set(newValue.rawValue, forKey: Self.key) }
    }
}
