import Foundation

/// What happened to the Documento's file on disk.
public enum FileEvent: Sendable {
    /// The file has new bytes.
    case changed(Data)
    /// The file was renamed or moved to this URL.
    case moved(URL)
    /// The file is gone (moving it to the Trash counts as deleting it).
    case deleted
}

/// Source of events about the Documento's file.
@MainActor
public protocol FileWatcher: AnyObject {
    func start(onEvent: @escaping @MainActor (FileEvent) -> Void)
}

/// The banner under the title bar.
public enum Banner: Sendable {
    /// Conflitto: the file changed on disk while the Documento has Modifiche non salvate.
    case conflitto
    /// The file was deleted: the content survives only in memory until a save recreates it.
    case fileEliminato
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

/// Sessione del Documento: drives saving and Ricarica of a Documento. The content is the Sorgente, or the file's bytes in base64 for Excalidraw.
@MainActor
public final class DocumentSession {
    public private(set) var content: String
    /// Modifiche non salvate: the content differs from the last content known to be on disk, or the canvas was edited.
    public var isModified: Bool { sceneEditedSinceDisk || content != diskContent }
    public private(set) var banner: Banner? {
        didSet { if banner != oldValue { onBannerChange?() } }
    }
    public var onReload: ((Reload) -> Void)?
    public var onBannerChange: (() -> Void)?
    /// The file was renamed or moved: the Documento follows it to the new URL.
    public var onMoved: ((URL) -> Void)?

    /// The content of the file on disk; `nil` once the file is deleted.
    private var diskContent: String?
    /// The Excalidraw canvas changed: its new bytes are only produced when saving.
    private var sceneEditedSinceDisk = false
    private let format: Format
    private var watcher: (any FileWatcher)?
    private let clock: any SessionClock
    private var pendingReload: (any SessionTimer)?

    public init(content: String, format: Format, clock: any SessionClock) {
        self.content = content
        self.format = format
        diskContent = content
        self.clock = clock
    }

    /// Follows the file through `watcher`, replacing the previous one (a Documento without a file has none).
    public func watch(_ watcher: any FileWatcher) {
        self.watcher = watcher
        watcher.start { [weak self] event in
            switch event {
            case .changed(let data):
                guard let self, let content = format.content(of: data) else { return }
                diskChanged(to: content)
            case .deleted:
                self?.diskChanged(to: nil)
            case .moved(let url):
                self?.onMoved?(url)
            }
        }
    }

    public func userEdited(_ content: String) {
        self.content = content
    }

    /// The Excalidraw canvas was edited (a Modifica non salvata until saved).
    public func sceneEdited() {
        sceneEditedSinceDisk = true
    }

    /// Salvataggio riuscito: what is in memory is now on disk; in a Conflitto saving is an implicit Mantieni le mie.
    public func saved() {
        diskContent = content
        sceneEditedSinceDisk = false
        banner = nil
    }

    /// Mantieni le mie: the Conflitto ends with the local content, which the next save writes over the file.
    public func keepMine() {
        banner = nil
    }

    /// Ricarica: replaces the content with the file on disk, discarding Modifiche non salvate (an undoable step in the page).
    public func reloadFromDisk() {
        guard let diskContent else { return }
        banner = nil
        guard isModified else { return }
        sceneEditedSinceDisk = false
        let oldLines = content.components(separatedBy: "\n")
        let newLines = diskContent.components(separatedBy: "\n")
        let changedLines = newLines.difference(from: oldLines).insertions.map { change in
            guard case .insert(let offset, _, _) = change else { return 0 }
            return offset + 1
        }.sorted()
        content = diskContent
        onReload?(Reload(content: content, changedLines: changedLines))
    }

    /// Writes in a burst are coalesced: only the last state of the file within 150 ms counts.
    private func diskChanged(to new: String?) {
        pendingReload?.cancel()
        pendingReload = clock.schedule(after: .milliseconds(150)) { [weak self] in
            guard let self, new != diskContent else { return }
            let wasModified = isModified
            diskContent = new
            if new == nil {
                banner = .fileEliminato
            } else if wasModified {
                banner = isModified ? .conflitto : nil
            } else {
                reloadFromDisk()
            }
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
