import HydragramCore
import XCTest

final class BridgeTests: XCTestCase {
    func testPageReportsEditedContent() {
        XCTAssertEqual(
            PageMessage(body: ["type": "contentChanged", "content": "graph TD\nA-->B"]),
            .contentChanged("graph TD\nA-->B")
        )
    }
}

extension BridgeTests {
    func testPageReportsReady() {
        XCTAssertEqual(PageMessage(body: ["type": "ready"]), .ready)
    }

    func testPageReportsSuccessfulRender() {
        XCTAssertEqual(PageMessage(body: ["type": "renderState", "ok": true]), .renderState(.ok))
    }

    func testPageReportsRenderErrorWithLineAndMessage() {
        XCTAssertEqual(
            PageMessage(body: ["type": "renderState", "ok": false, "line": 3, "message": "Parse error"]),
            .renderState(.error(line: 3, message: "Parse error"))
        )
    }

    func testUnknownMessagesAreIgnored() {
        XCTAssertNil(PageMessage(body: ["type": "somethingElse"]))
        XCTAssertNil(PageMessage(body: "not a dictionary"))
    }
}

extension BridgeTests {
    func testPageAsksToOpenAWebLink() {
        XCTAssertEqual(
            PageMessage(body: ["type": "openLink", "kind": "web", "url": "https://example.com/pagina"]),
            .openLink(.web(URL(string: "https://example.com/pagina")!))
        )
    }

    func testPageAsksToOpenALocalFile() {
        XCTAssertEqual(
            PageMessage(body: ["type": "openLink", "kind": "file", "url": "file:///tmp/docs/file%20uno.pdf"]),
            .openLink(.file(URL(fileURLWithPath: "/tmp/docs/file uno.pdf")))
        )
    }

    func testLocalLinkThatIsNotAFileURLIsIgnored() {
        XCTAssertNil(PageMessage(body: ["type": "openLink", "kind": "file", "url": "https://example.com"]))
    }
}

extension BridgeTests {
    func testPageReportsTheOpzioniDiRenderOfTheSorgente() {
        let body: [String: Any] = [
            "type": "renderOptions",
            "values": ["direzione": "LR", "aspettoAMano": NSNumber(value: true)],
            "disabled": ["tema": "impostato da %%{init}%%"],
        ]
        XCTAssertEqual(
            PageMessage(body: body),
            .renderOptions(RenderOptionsState(values: ["direzione": .text("LR"), "aspettoAMano": .flag(true)], disabled: ["tema": "impostato da %%{init}%%"]))
        )
    }
}

extension BridgeTests {
    func testCanvasReportsASceneEdit() {
        XCTAssertEqual(PageMessage(body: ["type": "sceneChanged"]), .sceneChanged)
    }

    func testPageReportsAFileItCannotOpen() {
        XCTAssertEqual(
            PageMessage(body: ["type": "openError", "message": "Nessuna scena Excalidraw valida nel file."]),
            .openError("Nessuna scena Excalidraw valida nel file.")
        )
    }

    func testCanvasReportsHowManyElementsAreSelected() {
        XCTAssertEqual(PageMessage(body: ["type": "selezione", "elementi": 2]), .selezioneExcalidraw(2))
        XCTAssertEqual(PageMessage(body: ["type": "selezione", "elementi": 0]), .selezioneExcalidraw(0))
    }
}

extension BridgeTests {
    func testPageReportsTheLibreriaEditedInTheDocumento() throws {
        let items: [[String: Any]] = [["id": "a", "status": "unpublished", "created": 1, "elements": []]]
        guard case .libreriaChanged(let json) = PageMessage(body: ["type": "libreriaChanged", "items": items]) else { return XCTFail() }
        let decoded = try JSONSerialization.jsonObject(with: json) as? [[String: Any]]
        XCTAssertEqual(decoded?.first?["id"] as? String, "a")
    }
}
