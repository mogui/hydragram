import Foundation

/// Render outcome of the Anteprima as reported by the Pagina Documento.
public enum RenderState: Equatable, Sendable {
    case ok
    case error(line: Int, message: String)
}

/// A link clicked in the Pagina Documento.
public enum LinkRequest: Equatable, Sendable {
    /// Any non-file URL, opened by the default macOS handler (browser, mail...).
    case web(URL)
    /// A local file or folder, opened by its default macOS app (Finder for a folder).
    case file(URL)
}

/// A message the Pagina Documento posts to the host through `webkit.messageHandlers.hydragram`.
public enum PageMessage: Equatable, Sendable {
    /// `window.hydragram` is defined: the host may send `load`.
    case ready
    case contentChanged(String)
    case renderState(RenderState)
    case openLink(LinkRequest)
    case renderOptions(RenderOptionsState)
    /// The Excalidraw scene changed (not on selection, zoom or scroll).
    case sceneChanged
    /// The file cannot be opened (an Excalidraw file without a valid scene): shown in the error banner.
    case openError(String)
    /// The Libreria as edited in a Documento Excalidraw: its v2 library items, as JSON.
    case libreriaChanged(Data)
    /// How many Excalidraw elements are selected: "Solo selezione" is offered only when there are some.
    case selezioneExcalidraw(Int)

    public init?(body: Any) {
        guard let dict = body as? [String: Any], let type = dict["type"] as? String else { return nil }
        switch type {
        case "ready":
            self = .ready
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
        case "renderOptions":
            guard let values = dict["values"] as? [String: Any], let disabled = dict["disabled"] as? [String: String] else { return nil }
            self = .renderOptions(RenderOptionsState(values: values.compactMapValues(RenderOptionValue.init(json:)), disabled: disabled))
        case "sceneChanged":
            self = .sceneChanged
        case "openError":
            guard let message = dict["message"] as? String else { return nil }
            self = .openError(message)
        case "libreriaChanged":
            guard let items = dict["items"] as? [Any], let json = try? JSONSerialization.data(withJSONObject: items) else { return nil }
            self = .libreriaChanged(json)
        case "selezione":
            guard let elementi = dict["elementi"] as? Int else { return nil }
            self = .selezioneExcalidraw(elementi)
        default:
            return nil
        }
    }
}

extension RenderOptionValue {
    /// WebKit delivers JS booleans as `NSNumber`, so check for a string first.
    init?(json: Any) {
        if let text = json as? String {
            self = .text(text)
        } else if let number = json as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() {
            self = .flag(number.boolValue)
        } else {
            return nil
        }
    }
}
