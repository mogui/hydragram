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
            let sorgente = try XCTUnwrap(untitled.content, "\(format)")
            XCTAssertFalse(sorgente.isEmpty, "\(format)")
            let reopened = try OpenedDocument(
                fileURL: URL(fileURLWithPath: "/tmp/Senza titolo.\(format.primaryExtension)"),
                data: try format.data(of: sorgente)
            )
            XCTAssertEqual(reopened.format, format)
            XCTAssertEqual(reopened.content, sorgente)
        }
    }
}

final class SaveExtensionTests: XCTestCase {
    func testSaveAsKeepsTheExtensionOfTheCurrentFile() {
        XCTAssertEqual(Format.excalidraw.saveExtension(for: URL(fileURLWithPath: "/tmp/schizzo.excalidraw.svg")), "excalidraw.svg")
        XCTAssertEqual(Format.mermaid.saveExtension(for: URL(fileURLWithPath: "/tmp/flusso.mermaid")), "mermaid")
    }

    func testADocumentoWithoutAFileGetsThePrimaryExtension() {
        XCTAssertEqual(Format.excalidraw.saveExtension(for: nil), "excalidraw")
        XCTAssertEqual(Format.markdown.saveExtension(for: URL(fileURLWithPath: "/tmp/note.txt")), "md")
    }
}
