import Foundation

/// The global Libreria shared by every Documento Excalidraw, persisted as a v2 `.excalidrawlib` file.
/// Items are Excalidraw library items (`{id, status, elements, created, name?}`), kept as JSON objects.
@MainActor
public final class Libreria {
    public typealias Item = [String: Any]

    private let fileURL: URL
    public private(set) var items: [Item]
    private var observers: [(owner: Weak, onChange: ([Item]) -> Void)] = []

    public init(fileURL: URL) {
        self.fileURL = fileURL
        items = (try? Data(contentsOf: fileURL)).flatMap { try? Self.items(in: $0) } ?? []
    }

    /// The items of a `.excalidrawlib` file not already in the Libreria (same id or same elements).
    public func newItems(in data: Data) throws -> [Item] {
        let file = try Self.items(in: data)
        guard !file.isEmpty else { throw InvalidLibraryFile() }
        var known = Set(items.compactMap { $0["id"] as? String })
        var knownElements = items.compactMap { $0["elements"] as? NSArray }
        return file.filter { item in
            let elements = item["elements"] as! NSArray
            guard known.insert(item["id"] as! String).inserted, !knownElements.contains(elements) else { return false }
            knownElements.append(elements)
            return true
        }
    }

    public func add(_ nuovi: [Item]) {
        items += nuovi
        changed(from: nil)
    }

    /// `onChange` gets the whole Libreria whenever it changes, except for changes `owner` made itself.
    public func observe(_ owner: AnyObject, onChange: @escaping ([Item]) -> Void) {
        observers.removeAll { $0.owner.object == nil || $0.owner.object === owner }
        observers.append((Weak(object: owner), onChange))
    }

    /// The Libreria as edited in the Documento `source` (the items the page reports).
    public func replace(with nuovi: [Item], from source: AnyObject) {
        guard !(nuovi as NSArray).isEqual(to: items) else { return }
        items = nuovi
        changed(from: source)
    }

    private func changed(from source: AnyObject?) {
        save()
        for observer in observers where observer.owner.object != nil && observer.owner.object !== source {
            observer.onChange(items)
        }
    }

    private func save() {
        let library: [String: Any] = ["type": "excalidrawlib", "version": 2, "source": "hydragram", "libraryItems": items]
        try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONSerialization.data(withJSONObject: library).write(to: fileURL, options: .atomic)
    }

    /// v2 `libraryItems`, or v1 `library` (one item per group of elements, with a new id).
    private static func items(in data: Data) throws -> [Item] {
        guard let library = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { throw InvalidLibraryFile() }
        if let groups = library["library"] as? [[Any]] {
            let created = Int(Date().timeIntervalSince1970 * 1000)
            return groups.map { ["id": UUID().uuidString, "status": "unpublished", "created": created, "elements": $0] }
        }
        return (library["libraryItems"] as? [Item] ?? []).filter { $0["id"] is String && $0["elements"] is [Any] }
    }
}

private struct Weak {
    weak var object: AnyObject?
}

public struct InvalidLibraryFile: LocalizedError {
    public var errorDescription: String? { loc("Nessun elemento di libreria valido nel file.") }
}
