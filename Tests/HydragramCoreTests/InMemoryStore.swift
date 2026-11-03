import HydragramCore

final class InMemoryStore: KeyValueStore {
    var values: [String: Any] = [:]
    func dictionary(forKey key: String) -> [String: Any]? { values[key] as? [String: Any] }
    func array(forKey key: String) -> [Any]? { values[key] as? [Any] }
    func set(_ value: Any?, forKey key: String) { values[key] = value }
}
