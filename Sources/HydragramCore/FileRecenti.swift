import Foundation

/// The Documenti opened recently, most recent first, persisted by standardized path.
public final class FileRecenti {
    private static let key = "fileRecenti"
    private let store: KeyValueStore

    public init(store: KeyValueStore) {
        self.store = store
    }

    public var urls: [URL] {
        paths.map { URL(fileURLWithPath: $0) }
    }

    public func opened(_ file: URL) {
        let path = file.standardizedFileURL.path
        store.set(Array(([path] + paths.filter { $0 != path }).prefix(20)), forKey: Self.key)
    }

    /// Drops the file and its Memoria per file; it comes back only when opened again.
    public func remove(_ file: URL) {
        let path = file.standardizedFileURL.path
        store.set(paths.filter { $0 != path }, forKey: Self.key)
        MemoriaPerFile(store: store).forget(file)
    }

    private var paths: [String] { store.array(forKey: Self.key) as? [String] ?? [] }
}
