import Foundation

/// Watches a file through its directory, so an atomic save (temp + rename) is seen as a modification.
/// The directory source sees renames into place; the file source sees in-place writes and is re-armed on every event,
/// because after a rename it points at the replaced inode.
@MainActor
public final class DirectoryWatcher: FileWatcher {
    private let fileURL: URL
    private var directorySource: (any DispatchSourceFileSystemObject)?
    private var fileSource: (any DispatchSourceFileSystemObject)?
    private var lastData: Data?
    private var onChange: ((Data) -> Void)?

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func start(onChange: @escaping @MainActor (Data) -> Void) {
        self.onChange = onChange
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
        armFileSource()
        guard let data = try? Data(contentsOf: fileURL), data != lastData else { return }
        lastData = data
        onChange?(data)
    }

    isolated deinit {
        directorySource?.cancel()
        fileSource?.cancel()
    }
}
