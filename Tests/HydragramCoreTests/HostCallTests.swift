import HydragramCore
import JavaScriptCore
import XCTest

final class HostCallTests: XCTestCase {
    /// Runs a host call against a stub page and returns the argument `window.hydragram.load` received.
    private func loadArgument(of script: String) -> [String: Any]? {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { load: function (a) { window.received = a; }, setLayout: function (l) { window.received = { layout: l }; }, setAspetto: function (a) { window.received = { aspetto: a }; } } };")
        context.evaluateScript(script)
        XCTAssertNil(context.exception, "\(context.exception!)")
        return context.evaluateScript("window.received").toDictionary() as? [String: Any]
    }

    func testLoadDeliversFormatAndContentToThePage() {
        let arg = loadArgument(of: HostCall.load(format: .mermaid, content: "graph TD\nA-->B", layout: .affiancato, fileURL: nil, aspetto: .chiaro))
        XCTAssertEqual(arg?["format"] as? String, "mermaid")
        XCTAssertEqual(arg?["content"] as? String, "graph TD\nA-->B")
    }

    func testLoadDeliversTheTemaEditor() {
        XCTAssertEqual(loadArgument(of: HostCall.load(format: .mermaid, content: "", layout: .affiancato, fileURL: nil, aspetto: .chiaro))?["temaEditor"] as? String, "github")
        let script = HostCall.load(format: .mermaid, content: "", layout: .affiancato, fileURL: nil, aspetto: .chiaro, temaEditor: .solarized)
        XCTAssertEqual(loadArgument(of: script)?["temaEditor"] as? String, "solarized")
    }

    func testLoadDeliversTheAspettoEditorOrTheAnteprimaOne() {
        XCTAssertEqual(loadArgument(of: HostCall.load(format: .mermaid, content: "", layout: .affiancato, fileURL: nil, aspetto: .chiaro))?["aspettoEditor"] as? String, "chiaro")
        let script = HostCall.load(format: .mermaid, content: "", layout: .affiancato, fileURL: nil, aspetto: .chiaro, aspettoEditor: .scuro)
        XCTAssertEqual(loadArgument(of: script)?["aspettoEditor"] as? String, "scuro")
    }

    func testSetTemaEditorDeliversTheTheme() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { setTemaEditor: function (t) { window.received = t; } } };")
        context.evaluateScript(HostCall.setTemaEditor(.one))
        XCTAssertEqual(context.evaluateScript("window.received").toString(), "one")
    }

    func testLoadDeliversContentWithSpecialCharactersUnchanged() {
        let content = "a \"quoted\" 'single' \\ back\nnew\rline \u{2028} \u{2029} </script> ${x} `tick`"
        let script = HostCall.load(format: .markdown, content: content, layout: .affiancato, fileURL: nil, aspetto: .chiaro)
        XCTAssertEqual(loadArgument(of: script)?["content"] as? String, content)
        XCTAssertFalse(script.contains("</script>"))
        XCTAssertFalse(script.contains("\u{2028}"))
        XCTAssertFalse(script.contains("\u{2029}"))
    }

    func testLoadWithoutSorgenteDeliversNullContent() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { load: function (a) { window.received = a; } } };")
        context.evaluateScript(HostCall.load(format: .excalidraw, content: nil, layout: .affiancato, fileURL: nil, aspetto: .chiaro))
        XCTAssertEqual(context.evaluateScript("window.received.format").toString(), "excalidraw")
        XCTAssertTrue(context.evaluateScript("window.received.content === null").toBool())
    }

    func testReloadDeliversContentAndChangedLinesToThePage() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { reload: function (a) { window.received = a; } } };")
        context.evaluateScript(HostCall.reload(content: "graph TD\nA-->C </script>", changedLines: [2, 3]))
        XCTAssertNil(context.exception)
        XCTAssertEqual(context.evaluateScript("window.received.content").toString(), "graph TD\nA-->C </script>")
        XCTAssertEqual(context.evaluateScript("window.received.changedLines").toArray() as? [Int], [2, 3])
    }

    func testLoadDeliversTheLayout() {
        let arg = loadArgument(of: HostCall.load(format: .mermaid, content: "graph TD", layout: .anteprima, fileURL: nil, aspetto: .chiaro))
        XCTAssertEqual(arg?["layout"] as? String, "anteprima")
    }

    func testSetLayoutDeliversTheLayoutToThePage() {
        XCTAssertEqual(loadArgument(of: HostCall.setLayout(.sorgente))?["layout"] as? String, "sorgente")
    }

    func testSetFolderDeliversTheFolderOfTheFileSavedAs() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { setFolder: function (f) { window.received = f; } } };")
        context.evaluateScript(HostCall.setFolder(fileURL: URL(fileURLWithPath: "/tmp/my docs/note.md")))
        XCTAssertNil(context.exception)
        XCTAssertEqual(context.evaluateScript("window.received").toString(), "file:///tmp/my%20docs/")
    }

    func testLoadDeliversTheDocumentFolderForRelativeLinksAndImages() {
        let arg = loadArgument(of: HostCall.load(format: .markdown, content: "", layout: .affiancato, fileURL: URL(fileURLWithPath: "/tmp/my docs/note.md"), aspetto: .chiaro))
        XCTAssertEqual(arg?["folder"] as? String, "file:///tmp/my%20docs/")
    }

    func testLoadOfADocumentWithoutFileDeliversNoFolder() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { load: function (a) { window.received = a; } } };")
        context.evaluateScript(HostCall.load(format: .markdown, content: "", layout: .affiancato, fileURL: nil, aspetto: .chiaro))
        XCTAssertTrue(context.evaluateScript("window.received.folder === null").toBool())
    }

    func testLoadDeliversTheAspetto() {
        let arg = loadArgument(of: HostCall.load(format: .mermaid, content: "graph TD", layout: .affiancato, fileURL: nil, aspetto: .scuro))
        XCTAssertEqual(arg?["aspetto"] as? String, "scuro")
    }

    func testSetAspettoDeliversTheAspettoToThePage() {
        XCTAssertEqual(loadArgument(of: HostCall.setAspetto(.chiaro))?["aspetto"] as? String, "chiaro")
    }
}

extension HostCallTests {
    func testSetRenderOptionDeliversTheOptionAndItsValueToThePage() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { setRenderOption: function (a) { window.received = a; } } };")
        context.evaluateScript(HostCall.setRenderOption(.mermaidTema, .text("neo-dark")))
        XCTAssertNil(context.exception)
        XCTAssertEqual(context.evaluateScript("window.received.id").toString(), "tema")
        XCTAssertEqual(context.evaluateScript("window.received.value").toString(), "neo-dark")

        context.evaluateScript(HostCall.setRenderOption(.mermaidAspettoAMano, .flag(true)))
        XCTAssertTrue(context.evaluateScript("window.received.value === true").toBool())
    }
}

extension HostCallTests {
    func testLoadDeliversTheSoloAnteprimaSettingsOfTheFile() {
        var soloAnteprima = SoloAnteprima()
        soloAnteprima.set(.markdownAnteprima, .text("Mappa"))
        let arg = loadArgument(of: HostCall.load(format: .markdown, content: "# A", layout: .affiancato, fileURL: nil, aspetto: .chiaro, soloAnteprima: soloAnteprima))
        XCTAssertEqual(arg?["soloAnteprima"] as? [String: String], ["anteprimaMarkdown": "Mappa"])
    }
}

extension HostCallTests {
    private var item: [String: Any] { ["id": "a", "status": "unpublished", "created": 1, "elements": [["id": "r", "type": "text", "text": "</script> \u{2028}"]]] }

    func testLoadDeliversTheLibreria() {
        let arg = loadArgument(of: HostCall.load(format: .excalidraw, content: "e30=", layout: .affiancato, fileURL: nil, aspetto: .chiaro, libreria: [item]))
        let libreria = arg?["libreria"] as? [[String: Any]]
        XCTAssertEqual(libreria?.first?["id"] as? String, "a")
        XCTAssertEqual(((libreria?.first?["elements"] as? [[String: Any]])?.first?["text"]) as? String, "</script> \u{2028}")
    }

    func testSetLibreriaDeliversTheItemsToThePage() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { setLibreria: function (a) { window.received = a; } } };")
        let script = HostCall.setLibreria([item])
        context.evaluateScript(script)
        XCTAssertNil(context.exception)
        XCTAssertEqual(context.evaluateScript("window.received[0].elements[0].text").toString(), "</script> \u{2028}")
        XCTAssertFalse(script.contains("</script>"))
        XCTAssertFalse(script.contains("\u{2028}"))
    }
}
