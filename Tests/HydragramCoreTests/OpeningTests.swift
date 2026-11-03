import Foundation
import HydragramCore
import XCTest

final class OpeningTests: XCTestCase {
    private func open(_ name: String, _ data: Data = Data("graph TD\nA-->B".utf8)) throws -> OpenedDocument {
        try OpenedDocument(fileURL: URL(fileURLWithPath: "/tmp/\(name)"), data: data)
    }

    func testMermaidFileOpensAsMermaidWithItsSorgente() throws {
        let opened = try open("diagram.mmd")
        XCTAssertEqual(opened.format, .mermaid)
        XCTAssertEqual(opened.sorgente, "graph TD\nA-->B")
    }

    func testMermaidExtensionIsCaseInsensitive() throws {
        XCTAssertEqual(try open("Diagram.MERMAID").format, .mermaid)
    }

    func testLongestCompoundExtensionWins() throws {
        XCTAssertEqual(try open("x.excalidraw.svg").format, .excalidraw)
    }

    func testUnsupportedExtensionIsRefusedWithAClearMessage() {
        XCTAssertThrowsError(try open("notes.txt")) { error in
            XCTAssertEqual(error.localizedDescription, "Hydragram non apre file .txt.")
        }
    }

    func testPlainImagesAreRefused() {
        XCTAssertThrowsError(try open("x.svg"))
        XCTAssertThrowsError(try open("x.png"))
    }

    func testNonUTF8FileOpensWithoutSorgente() throws {
        let opened = try open("template.dot", Data([0xD0, 0xCF, 0x11, 0xE0, 0xFF, 0xFE]))
        XCTAssertEqual(opened.format, .dot)
        XCTAssertNil(opened.sorgente)
    }

    func testLinkedFileOfASupportedFormatOpensAsDocumento() {
        XCTAssertEqual(LinkDestination(fileURL: URL(fileURLWithPath: "/tmp/altro.MMD")), .documento)
        XCTAssertEqual(LinkDestination(fileURL: URL(fileURLWithPath: "/tmp/scena.excalidraw.svg")), .documento)
    }

    func testLinkedExcalidrawLibraryGoesToTheLibreria() {
        XCTAssertEqual(LinkDestination(fileURL: URL(fileURLWithPath: "/tmp/forme.excalidrawlib")), .libreria)
    }

    func testOtherLinkedFilesOpenWithTheDefaultApp() {
        XCTAssertEqual(LinkDestination(fileURL: URL(fileURLWithPath: "/tmp/file.pdf")), .appPredefinita)
        XCTAssertEqual(LinkDestination(fileURL: URL(fileURLWithPath: "/tmp/logo.svg")), .appPredefinita)
    }
}
