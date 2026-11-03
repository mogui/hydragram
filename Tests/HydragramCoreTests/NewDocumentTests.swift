import Foundation
import HydragramCore
import XCTest

final class NewDocumentTests: XCTestCase {
    private let templates = Templates(
        directory: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/templates")
    )

    func testNewDocumentOffersMermaidMarkdownAndExcalidraw() {
        XCTAssertEqual(Set(templates.formats), [.mermaid, .plantuml, .dot, .markdown, .excalidraw, .d2])
    }

    func testEveryOfferedTemplateReopensAsTheSameFormatoAndSorgente() throws {
        for format in templates.formats {
            let untitled = try templates.untitled(format)
            let sorgente = try XCTUnwrap(untitled.sorgente, "\(format)")
            XCTAssertFalse(sorgente.isEmpty, "\(format)")
            let reopened = try OpenedDocument(
                fileURL: URL(fileURLWithPath: "/tmp/Senza titolo.\(format.primaryExtension)"),
                data: Data(sorgente.utf8)
            )
            XCTAssertEqual(reopened.format, format)
            XCTAssertEqual(reopened.sorgente, sorgente)
        }
    }
}
