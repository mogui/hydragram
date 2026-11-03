import AppKit
import WebKit

/// The PDF of a page, born from the WKWebView print: A4 portrait, written to a file without panels.
@MainActor
enum PDFA4 {
    /// A4 in points: 210 x 297 mm.
    private static let size = NSSize(width: 595.28, height: 841.89)

    static func write(_ webView: WKWebView, to url: URL, in window: NSWindow) async throws {
        let info = NSPrintInfo(dictionary: [.jobSavingURL: url])
        info.jobDisposition = .save
        info.paperSize = size
        info.orientation = .portrait
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        info.isHorizontallyCentered = false
        info.isVerticallyCentered = false
        let operation = webView.printOperation(with: info)
        operation.showsPrintPanel = false
        operation.showsProgressPanel = false
        operation.view?.frame = webView.bounds
        // WKWebView prints asynchronously: only the modal run waits for its pages.
        let success = await withCheckedContinuation { continuation in
            let done = PrintDone { continuation.resume(returning: $0) }
            operation.runModal(for: window, delegate: done, didRun: #selector(PrintDone.printOperationDidRun(_:success:contextInfo:)), contextInfo: nil)
        }
        if !success { throw CocoaError(.fileWriteUnknown) }
    }
}

private final class PrintDone: NSObject {
    private var done: ((Bool) -> Void)?
    /// Retains itself until the print operation reports back.
    private var retained: PrintDone?

    init(_ done: @escaping (Bool) -> Void) {
        self.done = done
        super.init()
        retained = self
    }

    @objc func printOperationDidRun(_ operation: NSPrintOperation, success: Bool, contextInfo: UnsafeMutableRawPointer?) {
        done?(success)
        done = nil
        retained = nil
    }
}
