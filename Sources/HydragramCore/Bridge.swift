import Foundation

/// Render outcome of the Anteprima as reported by the Pagina Documento.
public enum RenderState: Equatable, Sendable {
    case ok
    case error(line: Int, message: String)
}

/// A link clicked in the Anteprima testo.
public enum LinkRequest: Equatable, Sendable {
    /// Any non-file URL, opened by the default macOS handler (browser, mail...).
    case web(URL)
    /// A local file, routed by `LinkDestination`.
    case file(URL)
}

/// A message the Pagina Documento posts to the host through `webkit.messageHandlers.hydragram`.
public enum PageMessage: Equatable, Sendable {
    case contentChanged(String)
    case renderState(RenderState)
    case openLink(LinkRequest)

    public init?(body: Any) {
        guard let dict = body as? [String: Any], let type = dict["type"] as? String else { return nil }
        switch type {
        case "contentChanged":
            guard let content = dict["content"] as? String else { return nil }
            self = .contentChanged(content)
        case "renderState":
            if dict["ok"] as? Bool == true {
                self = .renderState(.ok)
            } else if let line = dict["line"] as? Int, let message = dict["message"] as? String {
                self = .renderState(.error(line: line, message: message))
            } else {
                return nil
            }
        case "openLink":
            guard let string = dict["url"] as? String, let url = URL(string: string) else { return nil }
            switch dict["kind"] as? String {
            case "web": self = .openLink(.web(url))
            case "file" where url.isFileURL: self = .openLink(.file(url))
            default: return nil
            }
        default:
            return nil
        }
    }
}
