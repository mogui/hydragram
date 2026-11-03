import Foundation

/// JavaScript the host evaluates in the Pagina Documento to drive it.
public enum HostCall {
    /// `content` is `nil` for a Documento without Sorgente (not text).
    public static func load(format: Format, content: String?) -> String {
        "window.hydragram.load(\(jsonLiteral(["format": format.rawValue, "content": content])));"
    }

    /// JSON object literal safe to embed in a script: JSONEncoder escapes `/`, and U+2028/U+2029 are escaped here.
    private static func jsonLiteral(_ value: [String: String?]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let json = String(decoding: try! encoder.encode(value), as: UTF8.self)
        return json
            .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
            .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
    }
}
