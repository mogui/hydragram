/// The light or dark mode of the app and of the Anteprime. The raw value is the id passed to the Pagina Documento.
public enum Aspetto: String, Sendable {
    case chiaro, scuro
}

/// The global Aspetto choice: follow macOS, or force light or dark.
public enum SceltaAspetto: String, CaseIterable, Sendable {
    case sistema, chiaro, scuro
}

/// The persisted global Aspetto override; macOS resolves `sistema` against its own Aspetto.
public final class PreferenzaAspetto {
    private static let key = "aspetto"
    private let store: KeyValueStore

    public init(store: KeyValueStore) {
        self.store = store
    }

    public var scelta: SceltaAspetto {
        get { store.string(forKey: Self.key).flatMap(SceltaAspetto.init(rawValue:)) ?? .sistema }
        set { store.set(newValue.rawValue, forKey: Self.key) }
    }
}
