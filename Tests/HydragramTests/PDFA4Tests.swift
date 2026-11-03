import AppKit
import CoreGraphics
@testable import Hydragram
import WebKit
import XCTest

@MainActor
final class PDFA4Tests: XCTestCase {
    func testAPrintedPdfHasA4PagesAndPaginatesLongContent() async throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        let webView = WKWebView(frame: window.contentLayoutRect)
        window.contentView = webView
        let loaded = expectation(description: "loaded")
        let delegate = NavigationDone { loaded.fulfill() }
        webView.navigationDelegate = delegate
        let paragraphs = (1...200).map { "<p>Paragrafo \($0)</p>" }.joined()
        webView.loadHTMLString("<html><body>\(paragraphs)</body></html>", baseURL: nil)
        await fulfillment(of: [loaded], timeout: 10)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        try await PDFA4.write(webView, to: url, in: window)

        let pdf = try XCTUnwrap(CGPDFDocument(url as CFURL))
        XCTAssertGreaterThan(pdf.numberOfPages, 1)
        let box = try XCTUnwrap(pdf.page(at: 1)).getBoxRect(.mediaBox)
        // A4 in points: 210 x 297 mm.
        XCTAssertEqual(box.width, 595, accuracy: 1)
        XCTAssertEqual(box.height, 842, accuracy: 1)
    }
}

private final class NavigationDone: NSObject, WKNavigationDelegate {
    let done: () -> Void
    init(_ done: @escaping () -> Void) { self.done = done }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { done() }
}
