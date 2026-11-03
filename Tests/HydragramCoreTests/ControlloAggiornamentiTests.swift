import Foundation
import HydragramCore
import XCTest

/// GitHub releases API stub: answers every request with the same status and body.
private final class StubFetcher: ReleaseFetcher, @unchecked Sendable {
    var status = 200
    var body = Data()
    var failure: Error?
    private(set) var requests: [URLRequest] = []

    func fetch(_ request: URLRequest) async throws -> (Data, Int) {
        requests.append(request)
        if let failure { throw failure }
        return (body, status)
    }

    func release(_ tag: String) {
        status = 200
        body = Data(#"{"tag_name":"\#(tag)","html_url":"https://github.com/mogui/hydragram/releases/tag/\#(tag)"}"#.utf8)
    }
}

@MainActor
final class ControlloAggiornamentiTests: XCTestCase {
    private let fetcher = StubFetcher()
    private let store = InMemoryStore()

    private func controllo(version: String = "1.2.0") -> ControlloAggiornamenti {
        ControlloAggiornamenti(currentVersion: version, store: store, fetcher: fetcher)
    }

    func testANewerReleaseIsOfferedWithItsReleaseNotes() async {
        fetcher.release("v1.3.0")

        let update = await controllo().checkAutomatically()

        XCTAssertEqual(update, Aggiornamento(version: "1.3.0", notesURL: URL(string: "https://github.com/mogui/hydragram/releases/tag/v1.3.0")!))
    }

    func testVersionsCompareNumericallyByComponent() async {
        fetcher.release("v0.10.0")

        let update = await controllo(version: "0.9.3").checkAutomatically()

        XCTAssertEqual(update?.version, "0.10.0")
    }

    func testTheSameOrAnOlderReleaseOffersNothing() async {
        for tag in ["v1.2.0", "v1.1.9", "v0.20.0"] {
            fetcher.release(tag)
            let update = await controllo().checkAutomatically()
            XCTAssertNil(update, tag)
        }
    }

    func testNetworkErrorsRateLimitsAndMissingReleasesAreIgnoredSilently() async {
        fetcher.failure = URLError(.notConnectedToInternet)
        let offline = await controllo().checkAutomatically()
        XCTAssertNil(offline)

        fetcher.failure = nil
        for (status, body) in [(404, #"{"message":"Not Found"}"#), (403, #"{"message":"API rate limit exceeded"}"#), (200, "<html>")] {
            fetcher.status = status
            fetcher.body = Data(body.utf8)
            let update = await controllo().checkAutomatically()
            XCTAssertNil(update, "\(status)")
        }
    }

    func testTheRequestIsUnauthenticatedAndIdentifiesTheApp() async {
        fetcher.release("v1.3.0")

        _ = await controllo().checkAutomatically()

        let request = fetcher.requests.first
        XCTAssertEqual(request?.url, URL(string: "https://api.github.com/repos/mogui/hydragram/releases/latest"))
        XCTAssertEqual(request?.httpMethod, "GET")
        XCTAssertEqual(request?.value(forHTTPHeaderField: "User-Agent"), "Hydragram/1.2.0")
        XCTAssertEqual(request?.value(forHTTPHeaderField: "Accept"), "application/vnd.github+json")
        XCTAssertNil(request?.value(forHTTPHeaderField: "Authorization"))
    }

    func testTheBannerIsOfferedOncePerSession() async {
        fetcher.release("v1.3.0")
        let controllo = controllo()

        let first = await controllo.checkAutomatically()
        let second = await controllo.checkAutomatically()

        XCTAssertNotNil(first)
        XCTAssertNil(second)
    }

    func testAnIgnoredVersionIsNotOfferedAgainAcrossLaunches() async {
        fetcher.release("v1.3.0")
        controllo().ignore("1.3.0")

        let ignored = await controllo().checkAutomatically()
        fetcher.release("v1.4.0")
        let next = await controllo().checkAutomatically()

        XCTAssertNil(ignored)
        XCTAssertEqual(next?.version, "1.4.0")
    }

    func testADisabledCheckMakesNoRequestAcrossLaunches() async {
        fetcher.release("v1.3.0")
        XCTAssertTrue(controllo().isEnabled)
        controllo().isEnabled = false

        let update = await controllo().checkAutomatically()

        XCTAssertNil(update)
        XCTAssertTrue(fetcher.requests.isEmpty)
    }

    func testCheckingNowOffersEvenAnIgnoredOrAlreadyOfferedVersionWithTheCheckDisabled() async {
        fetcher.release("v1.3.0")
        let controllo = controllo()
        _ = await controllo.checkAutomatically()
        controllo.ignore("1.3.0")
        controllo.isEnabled = false

        let result = await controllo.checkNow()

        XCTAssertEqual(result, .disponibile(Aggiornamento(version: "1.3.0", notesURL: URL(string: "https://github.com/mogui/hydragram/releases/tag/v1.3.0")!)))
    }

    func testCheckingNowReportsAnUpToDateAppOrAFailedCheck() async {
        fetcher.release("v1.2.0")
        let upToDate = await controllo().checkNow()
        fetcher.status = 404
        let noRelease = await controllo().checkNow()
        fetcher.failure = URLError(.timedOut)
        let offline = await controllo().checkNow()
        fetcher.failure = nil
        fetcher.status = 403
        let rateLimited = await controllo().checkNow()

        XCTAssertEqual(upToDate, .aggiornata)
        XCTAssertEqual(noRelease, .aggiornata)
        XCTAssertEqual(offline, .errore)
        XCTAssertEqual(rateLimited, .errore)
    }
}
