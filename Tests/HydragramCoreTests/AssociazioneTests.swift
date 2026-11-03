import HydragramCore
import XCTest

final class AssociazioneTests: XCTestCase {
    private let plist = Associazione.infoPlistEntries
    private var documentTypes: [[String: Any]] { plist["CFBundleDocumentTypes"] as! [[String: Any]] }
    private var importedTypes: [[String: Any]] { plist["UTImportedTypeDeclarations"] as! [[String: Any]] }

    /// The UTI the bundle uses for an extension: an imported declaration, or a system type.
    private func uti(_ ext: String) -> String? {
        if ["md", "markdown"].contains(ext) { return "net.daringfireball.markdown" }
        return importedTypes.first { type in
            let tags = type["UTTypeTagSpecification"] as! [String: Any]
            return (tags["public.filename-extension"] as! [String]).contains(ext)
        }?["UTTypeIdentifier"] as? String
    }

    private func documentType(_ ext: String) -> [String: Any]? {
        guard let uti = uti(ext) else { return nil }
        return documentTypes.first { ($0["LSItemContentTypes"] as! [String]).contains(uti) }
    }

    func testDiagramExtensionsTakeTheDoubleClick() {
        for ext in ["excalidraw", "excalidrawlib", "puml", "plantuml", "pu", "mmd", "mermaid", "d2", "gv"] {
            XCTAssertEqual(documentType(ext)?["LSHandlerRank"] as? String, "Default", ext)
        }
    }

    func testMarkdownAndDotAreOnlyInOpenWith() {
        for ext in ["md", "markdown", "dot"] {
            XCTAssertEqual(documentType(ext)?["LSHandlerRank"] as? String, "Alternate", ext)
        }
    }

    func testWordTemplateDotIsInOpenWithToo() {
        let dot = documentTypes.first { ($0["LSItemContentTypes"] as! [String]).contains("com.microsoft.word.dot") }
        XCTAssertEqual(dot?["LSHandlerRank"] as? String, "Alternate")
    }

    func testHydragramIsEditorForEveryType() {
        for type in documentTypes {
            XCTAssertEqual(type["CFBundleTypeRole"] as? String, "Editor")
            XCTAssertEqual(type["NSDocumentClass"] as? String, "HydragramDocument")
        }
    }

    func testImagesAreNotRegistered() {
        for ext in ["svg", "png", "excalidraw.svg", "excalidraw.png"] {
            XCTAssertNil(uti(ext), ext)
        }
    }

    func testFormatsAreImportedNotOwned() {
        XCTAssertNil(plist["UTExportedTypeDeclarations"])
        XCTAssertEqual(uti("mmd"), "io.github.mogui.hydragram.mermaid")
    }

    func testOpenAMinusAStillOpensAnyFileOfAFormato() {
        let data = documentTypes.first { ($0["LSItemContentTypes"] as! [String]) == ["public.data"] }
        XCTAssertEqual(data?["LSHandlerRank"] as? String, "None")
    }

    func testDefaultAppChoicesGroupExtensionsByType() {
        XCTAssertEqual(Associazione.types.map(\.name), [
            "Excalidraw", "Libreria Excalidraw", "PlantUML", "Mermaid", "D2", "Graphviz", "Graphviz/Word template", "Markdown",
        ])
        XCTAssertEqual(Associazione.types.first { $0.name == "PlantUML" }?.extensions, ["puml", "plantuml", "pu"])
    }
}
