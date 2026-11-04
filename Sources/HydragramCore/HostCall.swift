import Foundation

/// JavaScript the host evaluates in the Pagina Documento to drive it.
public enum HostCall {
    /// `content` is `nil` for a Documento without Sorgente (not text); `fileURL` is `nil` for a Documento without a file.
    /// The page gets the file's folder, on which relative links and images resolve.
    public static func load(format: Format, content: String?, layout: Layout, fileURL: URL?, aspetto: Aspetto, soloAnteprima: SoloAnteprima = SoloAnteprima(), libreria: [[String: Any]] = [], temaEditor: TemaEditor = .github, aspettoEditor: Aspetto? = nil) -> String {
        struct Args: Encodable {
            let format: String, content: String?, layout: String, folder: String?, aspetto: String, soloAnteprima: SoloAnteprima, temaEditor: String, aspettoEditor: String
            enum CodingKeys: CodingKey { case format, content, layout, folder, aspetto, soloAnteprima, temaEditor, aspettoEditor }
            // Explicit, so that `content` and `folder` arrive as `null` rather than missing.
            func encode(to encoder: any Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(format, forKey: .format)
                try container.encode(content, forKey: .content)
                try container.encode(layout, forKey: .layout)
                try container.encode(folder, forKey: .folder)
                try container.encode(aspetto, forKey: .aspetto)
                try container.encode(soloAnteprima, forKey: .soloAnteprima)
                try container.encode(temaEditor, forKey: .temaEditor)
                try container.encode(aspettoEditor, forKey: .aspettoEditor)
            }
        }
        let folder = fileURL?.deletingLastPathComponent().absoluteString
        let args = Args(format: format.rawValue, content: content, layout: layout.rawValue, folder: folder, aspetto: aspetto.rawValue, soloAnteprima: soloAnteprima, temaEditor: temaEditor.rawValue, aspettoEditor: (aspettoEditor ?? aspetto).rawValue)
        return "window.hydragram.load(Object.assign(\(jsonLiteral(args)), {libreria: \(jsonLiteral(json: libreria))}));"
    }

    /// The folder of the file a Documento without a file was first saved as, on which relative links and images resolve.
    public static func setFolder(fileURL: URL) -> String {
        "window.hydragram.setFolder(\(jsonLiteral(json: [fileURL.deletingLastPathComponent().absoluteString]))[0]);"
    }

    public static func setLayout(_ layout: Layout) -> String {
        "window.hydragram.setLayout(\"\(layout.rawValue)\");"
    }

    /// Applies the global theme of the Sorgente.
    public static func setTemaEditor(_ tema: TemaEditor) -> String {
        "window.hydragram.setTemaEditor(\"\(tema.rawValue)\");"
    }

    /// Light or dark variant of the Sorgente, independent of the Anteprima.
    public static func setAspettoEditor(_ aspetto: Aspetto) -> String {
        "window.hydragram.setAspettoEditor(\"\(aspetto.rawValue)\");"
    }

    /// Redraws the Anteprima in `aspetto`, leaving the Sorgente untouched.
    public static func setAspetto(_ aspetto: Aspetto) -> String {
        "window.hydragram.setAspetto(\"\(aspetto.rawValue)\");"
    }

    /// Writes an Opzione di render in the Sorgente, as a normal edit.
    public static func setRenderOption(_ option: RenderOption, _ value: RenderOptionValue) -> String {
        struct Args: Encodable { let id: String; let value: RenderOptionValue }
        return "window.hydragram.setRenderOption(\(jsonLiteral(Args(id: option.id, value: value))));"
    }

    /// Replaces the Sorgente for a Ricarica, highlighting the 1-based `changedLines`.
    public static func reload(content: String, changedLines: [Int]) -> String {
        struct Args: Encodable { let content: String; let changedLines: [Int] }
        return "window.hydragram.reload(\(jsonLiteral(Args(content: content, changedLines: changedLines))));"
    }

    /// Replaces the Libreria shown by a Documento Excalidraw (changed elsewhere), as v2 library items.
    public static func setLibreria(_ items: [[String: Any]]) -> String {
        "window.hydragram.setLibreria(\(jsonLiteral(json: items)));"
    }

    /// Body for `callAsyncJavaScript`: resolves to the Excalidraw file's new bytes in base64, in the variant it was opened as.
    public static let save = "return await window.hydragram.save();"

    /// Body for `callAsyncJavaScript`: resolves with `{data}` (byte esportati, base64) or `{error: {line, message}}`.
    /// `soloSelezione` exports only the selected Excalidraw elements.
    public static func export(_ tipo: TipoExport, _ impostazioni: ImpostazioniTipoExport, aspetto: Aspetto, soloSelezione: Bool = false) -> String {
        struct Args: Encodable { let tipo: String; let scala: Int; let sfondoTrasparente: Bool; let aspetto: String; let incorporaScena: Bool; let soloSelezione: Bool }
        let args = Args(
            tipo: tipo.rawValue, scala: impostazioni.scala, sfondoTrasparente: impostazioni.sfondoTrasparente, aspetto: aspetto.rawValue,
            incorporaScena: impostazioni.incorporaScena, soloSelezione: soloSelezione
        )
        return "return await window.hydragram.export(\(jsonLiteral(args)));"
    }

    /// Body for `callAsyncJavaScript`: resolves with `{html}`, the Anteprima testo for Copia Anteprima (light, diagrams as PNG 2x).
    public static let copia = "return await window.hydragram.copia();"

    /// Body for `callAsyncJavaScript`: redraws the Anteprima testo in its light variant and resolves when it is ready to print to PDF.
    /// `setAspetto` restores the Aspetto afterwards.
    public static let preparaPdf = "await window.hydragram.preparaPdf();"

    /// JSON object literal safe to embed in a script: JSONEncoder escapes `/`, and U+2028/U+2029 are escaped here.
    private static func jsonLiteral(_ value: some Encodable) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return safe(String(decoding: try! encoder.encode(value), as: UTF8.self))
    }

    /// Same as `jsonLiteral` for JSON objects from `JSONSerialization` (which also escapes `/`).
    private static func jsonLiteral(json value: Any) -> String {
        safe(String(decoding: try! JSONSerialization.data(withJSONObject: value), as: UTF8.self))
    }

    private static func safe(_ json: String) -> String {
        json
            .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
            .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
    }
}
