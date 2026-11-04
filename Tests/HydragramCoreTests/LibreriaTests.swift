import Foundation
import HydragramCore
import XCTest

@MainActor
final class LibreriaTests: XCTestCase {
    private var file: URL!

    override func setUp() async throws {
        file = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("libreria.excalidrawlib")
    }

    private func item(_ id: String) -> [String: Any] {
        ["id": id, "status": "unpublished", "created": 1, "elements": [["id": "el-\(id)", "type": "rectangle"]]]
    }

    private func libraryFile(_ items: [[String: Any]]) -> Data {
        try! JSONSerialization.data(withJSONObject: ["type": "excalidrawlib", "version": 2, "source": "test", "libraryItems": items])
    }

    private func ids(_ libreria: Libreria) -> [String] {
        libreria.items.compactMap { $0["id"] as? String }
    }

    func testItemsAddedFromALibraryFileAreKeptForTheNextLaunch() throws {
        let libreria = Libreria(fileURL: file)
        let nuovi = try libreria.newItems(in: libraryFile([item("a"), item("b")]))
        libreria.add(nuovi)

        XCTAssertEqual(ids(Libreria(fileURL: file)), ["a", "b"])
    }

    func testItemsAlreadyInTheLibreriaAreNotNew() throws {
        let libreria = Libreria(fileURL: file)
        libreria.add(try libreria.newItems(in: libraryFile([item("a")])))

        let nuovi = try libreria.newItems(in: libraryFile([item("a"), item("b"), item("b")]))

        XCTAssertEqual(nuovi.compactMap { $0["id"] as? String }, ["b"])
    }

    func testVersion1LibraryFileGivesOneItemPerGroupOfElements() throws {
        let v1 = try JSONSerialization.data(withJSONObject: [
            "type": "excalidrawlib", "version": 1,
            "library": [[["id": "r", "type": "rectangle"]], [["id": "e", "type": "ellipse"], ["id": "t", "type": "text"]]],
        ])
        let libreria = Libreria(fileURL: file)
        libreria.add(try libreria.newItems(in: v1))

        let reopened = Libreria(fileURL: file).items
        XCTAssertEqual(reopened.map { ($0["elements"] as? [[String: Any]])?.compactMap { $0["id"] as? String } }, [["r"], ["e", "t"]])
        XCTAssertEqual(Set(reopened.compactMap { $0["id"] as? String }).count, 2)
        XCTAssertEqual(reopened.map { $0["status"] as? String }, ["unpublished", "unpublished"])
    }

    func testReopeningTheSameVersion1LibraryFileAddsNothing() throws {
        let v1 = try JSONSerialization.data(withJSONObject: [
            "type": "excalidrawlib", "version": 1,
            "library": [[["id": "r", "type": "rectangle", "x": 1.5]], [["id": "e", "type": "ellipse"]]],
        ])
        let libreria = Libreria(fileURL: file)
        libreria.add(try libreria.newItems(in: v1))

        XCTAssertEqual(try Libreria(fileURL: file).newItems(in: v1).count, 0)
    }

    func testItemWithTheSameElementsUnderANewIdIsNotNew() throws {
        let libreria = Libreria(fileURL: file)
        libreria.add(try libreria.newItems(in: libraryFile([item("a")])))
        var copia = item("a")
        copia["id"] = "a-copia"

        XCTAssertEqual(try libreria.newItems(in: libraryFile([copia])).count, 0)
    }

    func testChangeMadeInOneDocumentoReachesTheOthersAndIsKept() {
        let libreria = Libreria(fileURL: file)
        let finestraA = NSObject(), finestraB = NSObject()
        var receivedByA: [[String]] = [], receivedByB: [[String]] = []
        libreria.observe(finestraA) { receivedByA.append($0.compactMap { $0["id"] as? String }) }
        libreria.observe(finestraB) { receivedByB.append($0.compactMap { $0["id"] as? String }) }

        libreria.replace(with: [item("a"), item("b")], from: finestraA)

        XCTAssertEqual(receivedByA, [])
        XCTAssertEqual(receivedByB, [["a", "b"]])
        XCTAssertEqual(ids(Libreria(fileURL: file)), ["a", "b"])
    }

    func testUnchangedLibreriaFromADocumentoIsNotPushedAgain() {
        let libreria = Libreria(fileURL: file)
        libreria.add([item("a")])
        let finestraA = NSObject(), finestraB = NSObject()
        var pushes = 0
        libreria.observe(finestraB) { _ in pushes += 1 }

        libreria.replace(with: [item("a")], from: finestraA)

        XCTAssertEqual(pushes, 0)
    }

    func testImportedItemsReachEveryOpenDocumento() throws {
        let libreria = Libreria(fileURL: file)
        let finestraA = NSObject(), finestraB = NSObject()
        var pushes = 0
        libreria.observe(finestraA) { _ in pushes += 1 }
        libreria.observe(finestraB) { _ in pushes += 1 }

        libreria.add(try libreria.newItems(in: libraryFile([item("a")])))

        XCTAssertEqual(pushes, 2)
    }

    func testFileWithoutLibraryItemsIsRefusedWithAClearMessage() {
        let libreria = Libreria(fileURL: file)
        for data in [Data("not json".utf8), Data(#"{"type":"excalidraw","elements":[]}"#.utf8), libraryFile([])] {
            XCTAssertThrowsError(try libreria.newItems(in: data)) { error in
                XCTAssertEqual(error.localizedDescription, "Nessun elemento di libreria valido nel file.")
            }
        }
    }
}
