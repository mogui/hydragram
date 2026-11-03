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
