import Foundation

/// Watches a file through its directory, so an atomic save (temp + rename) is seen as a modification.
/// The directory source sees renames into place; the file source sees in-place writes and is re-armed on every event,
/// because after a rename it points at the replaced inode.
/// A rename or move of the file itself is followed through the file descriptor; a move into the Trash is a deletion.
@MainActor
public final class DirectoryWatcher: FileWatcher {
    private var fileURL: URL
    private var directorySource: (any DispatchSourceFileSystemObject)?
    private var fileSource: (any DispatchSourceFileSystemObject)?
    private var lastData: Data?
    private var onEvent: ((FileEvent) -> Void)?

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func start(onEvent: @escaping @MainActor (FileEvent) -> Void) {
        self.onEvent = onEvent
        lastData = try? Data(contentsOf: fileURL)
        directorySource = source(for: fileURL.deletingLastPathComponent(), events: .write)
        armFileSource()
    }

    private func source(for url: URL, events: DispatchSource.FileSystemEvent) -> (any DispatchSourceFileSystemObject)? {
        let descriptor = open(url.path, O_EVTONLY)
        guard descriptor >= 0 else { return nil }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: events, queue: .main)
        source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.changed() } }
        source.setCancelHandler { close(descriptor) }
        source.resume()
        return source
    }

    private func armFileSource() {
        fileSource?.cancel()
        fileSource = source(for: fileURL, events: [.write, .extend, .delete, .rename])
    }

    private func changed() {
        if !FileManager.default.fileExists(atPath: fileURL.path), let path = watchedFilePath, FileManager.default.fileExists(atPath: path) {
            if !path.split(separator: "/").contains(where: { $0 == ".Trash" || $0 == ".Trashes" }) {
                fileURL = URL(fileURLWithPath: path)
                directorySource?.cancel()
                directorySource = source(for: fileURL.deletingLastPathComponent(), events: .write)
                onEvent?(.moved(fileURL))
            }
        }
        armFileSource()
        guard let data = try? Data(contentsOf: fileURL) else {
            if lastData != nil {
                lastData = nil
                onEvent?(.deleted)
            }
            return
        }
        guard data != lastData else { return }
        lastData = data
        onEvent?(.changed(data))
    }

    /// Where the watched inode is now: it moves with the file on a rename.
    private var watchedFilePath: String? {
        guard let descriptor = fileSource.map({ Int32($0.handle) }) else { return nil }
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        guard fcntl(descriptor, F_GETPATH, &buffer) != -1 else { return nil }
        return String(decoding: buffer.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self)
    }

    isolated deinit {
        directorySource?.cancel()
        fileSource?.cancel()
    }
}
