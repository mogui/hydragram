/// Render outcome of the Anteprima as reported by the Pagina Documento.
public enum RenderState: Equatable, Sendable {
    case ok
    case error(line: Int, message: String)
}

/// A message the Pagina Documento posts to the host through `webkit.messageHandlers.hydragram`.
public enum PageMessage: Equatable, Sendable {
    case contentChanged(String)
    case renderState(RenderState)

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
        default:
            return nil
        }
    }
}
