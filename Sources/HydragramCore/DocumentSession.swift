import Foundation

/// Source of "file changed on disk" events, delivering the file's new bytes.
@MainActor
public protocol FileWatcher: AnyObject {
    func start(onChange: @escaping @MainActor (Data) -> Void)
}

@MainActor
public protocol SessionClock {
    func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> any SessionTimer
}

public protocol SessionTimer {
    func cancel()
}

/// A Ricarica to push to the Pagina Documento.
public struct Reload: Equatable, Sendable {
    public let content: String
    /// 1-based lines of `content` that changed or were inserted.
    public let changedLines: [Int]
}

/// Sessione del Documento: drives saving and Ricarica of a Documento with a Sorgente.
@MainActor
public final class DocumentSession {
    public private(set) var content: String
    /// Modifiche non salvate: the content differs from the last content known to be on disk.
    public var isModified: Bool { content != diskContent }
    public var onReload: ((Reload) -> Void)?

    private var diskContent: String
    private var watcher: (any FileWatcher)?
    private let clock: any SessionClock
    private var pendingReload: (any SessionTimer)?

    public init(content: String, clock: any SessionClock) {
        self.content = content
        diskContent = content
        self.clock = clock
    }

    /// Follows the file through `watcher`, replacing the previous one (a Documento without a file has none).
    public func watch(_ watcher: any FileWatcher) {
        self.watcher = watcher
        watcher.start { [weak self] data in self?.fileChanged(data) }
    }

    public func userEdited(_ content: String) {
        self.content = content
    }

    /// Salvataggio riuscito: what is in memory is now on disk.
    public func saved() {
        diskContent = content
    }

    private func fileChanged(_ data: Data) {
        guard let new = String(data: data, encoding: .utf8) else { return }
        pendingReload?.cancel()
        pendingReload = clock.schedule(after: .milliseconds(150)) { [weak self] in
            guard let self, !isModified, new != content else { return }
            let oldLines = content.components(separatedBy: "\n")
            let newLines = new.components(separatedBy: "\n")
            let changedLines = newLines.difference(from: oldLines).insertions.map { change in
                guard case .insert(let offset, _, _) = change else { return 0 }
                return offset + 1
            }.sorted()
            diskContent = new
            content = new
            onReload?(Reload(content: new, changedLines: changedLines))
        }
    }
}

/// SessionClock on the main queue.
public struct DispatchClock: SessionClock {
    public init() {}

    public func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> any SessionTimer {
        let item = DispatchWorkItem { MainActor.assumeIsolated { action() } }
        let (seconds, attoseconds) = delay.components
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(seconds) + Double(attoseconds) / 1e18, execute: item)
        return DispatchTimer(item: item)
    }
}

private struct DispatchTimer: SessionTimer {
    let item: DispatchWorkItem
    func cancel() { item.cancel() }
}
