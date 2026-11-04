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
        XCTAssertEqual(opened.content, "graph TD\nA-->B")
    }

    func testExcalidrawContentThatIsNotBase64IsNeverWrittenAsAnEmptyFile() {
        XCTAssertThrowsError(try Format.excalidraw.data(of: "not base64!"))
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
        XCTAssertNil(opened.content)
    }

    func testWordTemplateDotOpensUnreadableAndReadOnly() throws {
        let opened = try open("template.dot", Data([0xD0, 0xCF, 0x11, 0xE0, 0xFF, 0xFE]))
        XCTAssertEqual(opened.openingError, "File illeggibile: non è un file di testo. Aperto in sola lettura, non verrà salvato.")
    }

    func testTextFileHasNoOpeningError() throws {
        XCTAssertNil(try open("diagram.dot", Data("digraph { a -> b }".utf8)).openingError)
    }

    func testBinaryExcalidrawImageIsNotUnreadable() throws {
        XCTAssertNil(try open("scena.excalidraw.png", Data([0x89, 0x50, 0x4E, 0x47, 0xFF])).openingError)
    }

    func testExcalidrawFilesOpenWithTheirBytesInBase64() throws {
        XCTAssertEqual(try open("scena.excalidraw.png", Data([0x89, 0x50, 0x4E, 0x47, 0xFF])).content, "iVBOR/8=")
        XCTAssertEqual(try open("scena.excalidraw", Data("{}".utf8)).content, "e30=")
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
