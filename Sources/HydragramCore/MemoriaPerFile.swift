import Foundation

/// Persistent key-value storage behind the Memoria per file; `UserDefaults` in the app.
public protocol KeyValueStore: AnyObject {
    func dictionary(forKey key: String) -> [String: Any]?
    func array(forKey key: String) -> [Any]?
    func object(forKey key: String) -> Any?
    func string(forKey key: String) -> String?
    func set(_ value: Any?, forKey key: String)
}

extension UserDefaults: KeyValueStore {}

/// What the app remembers for each file, keyed by its standardized path (the File recenti entry).
public final class MemoriaPerFile {
    private static let key = "memoriaPerFile"
    private let store: KeyValueStore

    public init(store: KeyValueStore) {
        self.store = store
    }

    public func layout(for file: URL) -> Layout {
        (entry(for: file)["layout"] as? String).flatMap(Layout.init(rawValue:)) ?? .affiancato
    }

    public func setLayout(_ layout: Layout, for file: URL) {
        var entries = store.dictionary(forKey: Self.key) ?? [:]
        var entry = entry(for: file)
        entry["layout"] = layout.rawValue
        entries[Self.path(of: file)] = entry
        store.set(entries, forKey: Self.key)
    }

    public func soloAnteprima(for file: URL) -> SoloAnteprima {
        SoloAnteprima(values: entry(for: file)["soloAnteprima"] as? [String: String] ?? [:])
    }

    public func setSoloAnteprima(_ soloAnteprima: SoloAnteprima, for file: URL) {
        var entries = store.dictionary(forKey: Self.key) ?? [:]
        var entry = entry(for: file)
        entry["soloAnteprima"] = soloAnteprima.values
        entries[Self.path(of: file)] = entry
        store.set(entries, forKey: Self.key)
    }

    func forget(_ file: URL) {
        var entries = store.dictionary(forKey: Self.key) ?? [:]
        entries[Self.path(of: file)] = nil
        store.set(entries, forKey: Self.key)
    }

    func move(from old: URL, to new: URL) {
        var entries = store.dictionary(forKey: Self.key) ?? [:]
        entries[Self.path(of: new)] = entries.removeValue(forKey: Self.path(of: old))
        store.set(entries, forKey: Self.key)
    }

    private func entry(for file: URL) -> [String: Any] {
        store.dictionary(forKey: Self.key)?[Self.path(of: file)] as? [String: Any] ?? [:]
    }

    private static func path(of file: URL) -> String { file.standardizedFileURL.path }
}
