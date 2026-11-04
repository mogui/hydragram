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

    /// A file pushed out of the 20 most recent loses its Memoria per file.
    public func opened(_ file: URL) {
        let path = file.standardizedFileURL.path
        let all = [path] + paths.filter { $0 != path }
        store.set(Array(all.prefix(20)), forKey: Self.key)
        for dropped in all.dropFirst(20) { MemoriaPerFile(store: store).forget(URL(fileURLWithPath: dropped)) }
    }

    /// Drops the file and its Memoria per file; it comes back only when opened again.
    public func remove(_ file: URL) {
        let path = file.standardizedFileURL.path
        store.set(paths.filter { $0 != path }, forKey: Self.key)
        MemoriaPerFile(store: store).forget(file)
    }

    /// A renamed or moved file keeps its place and its Memoria per file.
    public func moved(from old: URL, to new: URL) {
        let oldPath = old.standardizedFileURL.path, newPath = new.standardizedFileURL.path
        store.set(paths.filter { $0 != newPath }.map { $0 == oldPath ? newPath : $0 }, forKey: Self.key)
        MemoriaPerFile(store: store).move(from: old, to: new)
    }

    private var paths: [String] { store.array(forKey: Self.key) as? [String] ?? [] }
}
