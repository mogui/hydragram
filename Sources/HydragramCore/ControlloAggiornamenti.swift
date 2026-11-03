import Foundation

/// Performs the one network call of the app; `URLSession` in the app, a stub in the tests.
public protocol ReleaseFetcher: Sendable {
    func fetch(_ request: URLRequest) async throws -> (Data, Int)
}

/// The real network call, through `URLSession`.
public struct URLSessionFetcher: ReleaseFetcher {
    public init() {}

    public func fetch(_ request: URLRequest) async throws -> (Data, Int) {
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

/// A release newer than the running app.
public struct Aggiornamento: Equatable, Sendable {
    public let version: String
    public let notesURL: URL

    public init(version: String, notesURL: URL) {
        self.version = version
        self.notesURL = notesURL
    }
}

/// Outcome of "Controlla aggiornamenti ora": a banner, or a HUD.
public enum EsitoControllo: Equatable, Sendable {
    case disponibile(Aggiornamento)
    case aggiornata
    case errore
}

/// Controllo aggiornamenti: compares the latest GitHub release with the running version.
@MainActor
public final class ControlloAggiornamenti {
    private let currentVersion: String
    private let store: KeyValueStore
    private let fetcher: ReleaseFetcher

    public init(currentVersion: String, store: KeyValueStore, fetcher: ReleaseFetcher) {
        self.currentVersion = currentVersion
        self.store = store
        self.fetcher = fetcher
    }

    private static let enabledKey = "controlloAggiornamenti", ignoredKey = "versioneIgnorata"
    private var offeredThisSession = false

    /// "Controlla aggiornamenti: attivo/disattivo", on by default.
    public var isEnabled: Bool {
        get { store.object(forKey: Self.enabledKey) as? Bool ?? true }
        set { store.set(newValue, forKey: Self.enabledKey) }
    }

    /// "Ignora questa versione": that version is never offered again by the automatic check.
    public func ignore(_ version: String) {
        store.set(version, forKey: Self.ignoredKey)
    }

    /// The check at launch and every 24 hours: silent, at most one banner per session.
    public func checkAutomatically() async -> Aggiornamento? {
        guard isEnabled, !offeredThisSession,
              let update = try? await latest(), update.version != store.object(forKey: Self.ignoredKey) as? String
        else { return nil }
        offeredThisSession = true
        return update
    }

    /// "Controlla aggiornamenti ora": runs even with the check disabled and offers ignored versions too.
    public func checkNow() async -> EsitoControllo {
        do {
            return try await latest().map(EsitoControllo.disponibile) ?? .aggiornata
        } catch {
            return .errore
        }
    }

    /// nil when there is nothing newer, including no release at all (404); throws on any other failure.
    private func latest() async throws -> Aggiornamento? {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/mogui/hydragram/releases/latest")!)
        request.setValue("Hydragram/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, status) = try await fetcher.fetch(request)
        if status == 404 { return nil }
        guard status == 200 else { throw URLError(.badServerResponse) }
        let release = try JSONDecoder().decode(Release.self, from: data)
        let version = release.tag_name.hasPrefix("v") ? String(release.tag_name.dropFirst()) : release.tag_name
        guard Self.isNewer(version, than: currentVersion) else { return nil }
        return Aggiornamento(version: version, notesURL: release.html_url)
    }

    /// Numeric by component: 0.10.0 is newer than 0.9.3; missing components count as 0.
    private static func isNewer(_ version: String, than current: String) -> Bool {
        let a = version.split(separator: ".").map { Int($0) ?? 0 }, b = current.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }
}

private struct Release: Decodable {
    let tag_name: String
    let html_url: URL
}
