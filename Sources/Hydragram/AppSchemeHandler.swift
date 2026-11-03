import Foundation
import UniformTypeIdentifiers
import WebKit

/// Serves the bundled web dist (`Contents/Resources/web`) on `app://`.
final class AppSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "app"
    private let root = Bundle.main.resourceURL!.appendingPathComponent("web")

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        let fileURL = root.appendingPathComponent(url.path).standardizedFileURL
        guard fileURL.path.hasPrefix(root.standardizedFileURL.path), let data = try? Data(contentsOf: fileURL) else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        // UTType has no MIME type for .wasm; WebAssembly.instantiateStreaming requires application/wasm.
        let mimeType = fileURL.pathExtension == "wasm"
            ? "application/wasm"
            : UTType(filenameExtension: fileURL.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        task.didReceive(URLResponse(url: url, mimeType: mimeType, expectedContentLength: data.count, textEncodingName: nil))
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
