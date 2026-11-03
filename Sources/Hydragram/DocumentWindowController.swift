import AppKit
import HydragramCore
import WebKit

/// Documento window hosting one WKWebView with the Pagina Documento served from `app://`.
final class DocumentWindowController: NSWindowController, WKNavigationDelegate, WKScriptMessageHandler {
    private let webView: WKWebView

    init(document: Document) {
        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(AppSchemeHandler(), forURLScheme: AppSchemeHandler.scheme)
        webView = DocumentWebView(frame: .zero, configuration: configuration)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 640),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.contentView = webView
        window.tabbingMode = .automatic
        window.center()
        super.init(window: window)

        configuration.userContentController.add(WeakMessageHandler(self), name: "hydragram")
        webView.navigationDelegate = self
        // Ricarica runs in the background too: no focus, notification or badge.
        document.session?.onReload = { [weak self] reload in
            self?.webView.evaluateJavaScript(HostCall.reload(content: reload.content, changedLines: reload.changedLines))
            self?.hydragramDocument?.didReload()
        }
        webView.load(URLRequest(url: URL(string: "\(AppSchemeHandler.scheme)://pagina/index.html")!))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private var hydragramDocument: Document? { document as? Document }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let document = hydragramDocument else { return }
        webView.evaluateJavaScript(HostCall.load(format: document.format, content: document.session?.content))
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        switch PageMessage(body: message.body) {
        case .contentChanged(let content):
            guard let document = hydragramDocument, let session = document.session else { return }
            session.userEdited(content)
            document.syncModificheNonSalvate()
        case .renderState, nil:
            break
        }
    }
}

/// Dropped files open as Documenti; other drags (text) go to the Pagina Documento.
private final class DocumentWebView: WKWebView {
    private func fileURLs(_ info: any NSDraggingInfo) -> [URL] {
        info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        fileURLs(sender).isEmpty ? super.draggingEntered(sender) : .copy
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        fileURLs(sender).isEmpty ? super.draggingUpdated(sender) : .copy
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let urls = fileURLs(sender)
        guard !urls.isEmpty else { return super.performDragOperation(sender) }
        (NSDocumentController.shared as? DocumentController)?.open(urls)
        return true
    }
}

/// Breaks the retain cycle between WKUserContentController and the window controller.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
