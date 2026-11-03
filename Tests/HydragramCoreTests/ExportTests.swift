import Foundation
import HydragramCore
import JavaScriptCore
import XCTest

final class ExportTests: XCTestCase {
    func testByDefaultAnExportIsAt2xOpaqueAndChiaro() {
        let impostazioni = ImpostazioniExport(store: InMemoryStore())
        XCTAssertEqual(impostazioni[.png], ImpostazioniTipoExport(scala: 2, sfondoTrasparente: false))
        XCTAssertEqual(impostazioni[.svg].sfondoTrasparente, false)
        XCTAssertEqual(impostazioni.tema, .chiaro)
    }

    func testScaleAndTransparentBackgroundAreRememberedPerExportType() {
        let store = InMemoryStore()
        ImpostazioniExport(store: store)[.png] = ImpostazioniTipoExport(scala: 3, sfondoTrasparente: true)

        let ricordate = ImpostazioniExport(store: store)
        XCTAssertEqual(ricordate[.png], ImpostazioniTipoExport(scala: 3, sfondoTrasparente: true))
        XCTAssertEqual(ricordate[.svg], ImpostazioniTipoExport(scala: 2, sfondoTrasparente: false))
    }

    func testTheTemaIsOneGlobalValue() {
        let store = InMemoryStore()
        ImpostazioniExport(store: store).tema = .scuro
        XCTAssertEqual(ImpostazioniExport(store: store).tema, .scuro)
    }

    func testTheProposedNameIsTheFileNameWithTheExportExtension() {
        XCTAssertEqual(TipoExport.png.nomeProposto(for: URL(fileURLWithPath: "/tmp/ordini.puml")), "ordini.png")
        XCTAssertEqual(TipoExport.svg.nomeProposto(for: URL(fileURLWithPath: "/tmp/flusso.v2.mmd")), "flusso.v2.svg")
        XCTAssertEqual(TipoExport.png.nomeProposto(for: nil), "Senza titolo.png")
    }

    func testDiagramFormatsExportPngAndSvg() {
        for format in [Format.plantuml, .mermaid, .d2, .dot] {
            XCTAssertEqual(format.exports(), [.png, .svg], "\(format)")
            XCTAssertEqual(format.copia(), .immagine, "\(format)")
        }
    }

    func testTheMarkdownAnteprimaTestoExportsAPdfAndCopiesAsRichText() {
        XCTAssertEqual(Format.markdown.exports(), [.pdf])
        XCTAssertEqual(Format.markdown.copia(), .richText)
        XCTAssertEqual(TipoExport.pdf.nomeProposto(for: URL(fileURLWithPath: "/tmp/nota.md")), "nota.pdf")
    }

    func testTheMarkdownMappaExportsPngAndSvgAndCopiesAsAnImage() {
        var soloAnteprima = SoloAnteprima()
        soloAnteprima.set(.markdownAnteprima, .text("Mappa"))
        XCTAssertEqual(Format.markdown.exports(soloAnteprima), [.png, .svg])
        XCTAssertEqual(Format.markdown.copia(soloAnteprima), .immagine)
    }

    func testExcalidrawHasNoExportYet() {
        XCTAssertEqual(Format.excalidraw.exports(), [])
        XCTAssertNil(Format.excalidraw.copia())
    }

    func testExportAsksThePageForTheChosenTypeAndSettings() throws {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { export: async function (a) { return { data: JSON.stringify(a) }; } } };")
        let body = HostCall.export(.png, ImpostazioniTipoExport(scala: 3, sfondoTrasparente: true), tema: .scuro)
        context.evaluateScript("(async function () { \(body) })().then(function (r) { window.result = r.data; });")
        XCTAssertNil(context.exception)
        let json = try XCTUnwrap(context.evaluateScript("window.result").toString())
        let args = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        XCTAssertEqual(args["tipo"] as? String, "png")
        XCTAssertEqual(args["scala"] as? Int, 3)
        XCTAssertEqual(args["sfondoTrasparente"] as? Bool, true)
        XCTAssertEqual(args["tema"] as? String, "scuro")
    }
}
