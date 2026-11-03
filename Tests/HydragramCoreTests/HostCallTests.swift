import HydragramCore
import JavaScriptCore
import XCTest

final class HostCallTests: XCTestCase {
    /// Runs a host call against a stub page and returns the argument `window.hydragram.load` received.
    private func loadArgument(of script: String) -> [String: Any]? {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { load: function (a) { window.received = a; } } };")
        context.evaluateScript(script)
        XCTAssertNil(context.exception, "\(context.exception!)")
        return context.evaluateScript("window.received").toDictionary() as? [String: Any]
    }

    func testLoadDeliversFormatAndContentToThePage() {
        let arg = loadArgument(of: HostCall.load(format: .mermaid, content: "graph TD\nA-->B"))
        XCTAssertEqual(arg?["format"] as? String, "mermaid")
        XCTAssertEqual(arg?["content"] as? String, "graph TD\nA-->B")
    }

    func testLoadDeliversContentWithSpecialCharactersUnchanged() {
        let content = "a \"quoted\" 'single' \\ back\nnew\rline \u{2028} \u{2029} </script> ${x} `tick`"
        let script = HostCall.load(format: .markdown, content: content)
        XCTAssertEqual(loadArgument(of: script)?["content"] as? String, content)
        XCTAssertFalse(script.contains("</script>"))
        XCTAssertFalse(script.contains("\u{2028}"))
        XCTAssertFalse(script.contains("\u{2029}"))
    }

    func testLoadWithoutSorgenteDeliversNullContent() {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { load: function (a) { window.received = a; } } };")
        context.evaluateScript(HostCall.load(format: .excalidraw, content: nil))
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
}
