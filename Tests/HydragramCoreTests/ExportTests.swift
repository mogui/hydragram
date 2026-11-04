import Foundation
import HydragramCore
import JavaScriptCore
import XCTest

final class ExportTests: XCTestCase {
    func testByDefaultAnExportIsAt2xOpaqueAndChiaro() {
        let impostazioni = ImpostazioniExport(store: InMemoryStore())
        XCTAssertEqual(impostazioni[.png], ImpostazioniTipoExport(scala: 2, sfondoTrasparente: false))
        XCTAssertEqual(impostazioni[.svg].sfondoTrasparente, false)
        XCTAssertEqual(impostazioni.aspetto, .chiaro)
    }

    func testScaleAndTransparentBackgroundAreRememberedPerExportType() {
        let store = InMemoryStore()
        ImpostazioniExport(store: store)[.png] = ImpostazioniTipoExport(scala: 3, sfondoTrasparente: true)

        let ricordate = ImpostazioniExport(store: store)
        XCTAssertEqual(ricordate[.png], ImpostazioniTipoExport(scala: 3, sfondoTrasparente: true))
        XCTAssertEqual(ricordate[.svg], ImpostazioniTipoExport(scala: 2, sfondoTrasparente: false))
    }

    func testIncorporaScenaIsRememberedPerExportTypeAndOffByDefault() {
        let store = InMemoryStore()
        XCTAssertFalse(ImpostazioniExport(store: store)[.svg].incorporaScena)
        ImpostazioniExport(store: store)[.svg] = ImpostazioniTipoExport(scala: 1, sfondoTrasparente: false, incorporaScena: true)

        XCTAssertTrue(ImpostazioniExport(store: store)[.svg].incorporaScena)
        XCTAssertFalse(ImpostazioniExport(store: store)[.png].incorporaScena)
    }

    func testTheTemaIsOneGlobalValue() {
        let store = InMemoryStore()
        ImpostazioniExport(store: store).aspetto = .scuro
        XCTAssertEqual(ImpostazioniExport(store: store).aspetto, .scuro)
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

    func testExcalidrawExportsPngAndSvg() {
        XCTAssertEqual(Format.excalidraw.exports(), [.png, .svg])
        XCTAssertEqual(Format.excalidraw.copia(), .immagine)
    }

    func testIncorporaSceneProposesTheExcalidrawImageVariantName() {
        let disegno = URL(fileURLWithPath: "/tmp/disegno.excalidraw")
        XCTAssertEqual(TipoExport.png.nomeProposto(for: disegno), "disegno.png")
        XCTAssertEqual(TipoExport.png.nomeProposto(for: disegno, incorporaScena: true), "disegno.excalidraw.png")
        let immagine = URL(fileURLWithPath: "/tmp/disegno.excalidraw.svg")
        XCTAssertEqual(TipoExport.svg.nomeProposto(for: immagine), "disegno.svg")
        XCTAssertEqual(TipoExport.svg.nomeProposto(for: immagine, incorporaScena: true), "disegno.excalidraw.svg")
        XCTAssertEqual(TipoExport.png.nomeProposto(for: nil, incorporaScena: true), "Senza titolo.excalidraw.png")
    }

    func testExportAsksThePageForTheChosenTypeAndSettings() throws {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { export: async function (a) { return { data: JSON.stringify(a) }; } } };")
        let body = HostCall.export(.png, ImpostazioniTipoExport(scala: 3, sfondoTrasparente: true), aspetto: .scuro)
        context.evaluateScript("(async function () { \(body) })().then(function (r) { window.result = r.data; });")
        XCTAssertNil(context.exception)
        let json = try XCTUnwrap(context.evaluateScript("window.result").toString())
        let args = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        XCTAssertEqual(args["tipo"] as? String, "png")
        XCTAssertEqual(args["scala"] as? Int, 3)
        XCTAssertEqual(args["sfondoTrasparente"] as? Bool, true)
        XCTAssertEqual(args["aspetto"] as? String, "scuro")
        XCTAssertEqual(args["incorporaScena"] as? Bool, false)
        XCTAssertEqual(args["soloSelezione"] as? Bool, false)
    }

    func testAnExcalidrawExportAsksForTheEmbeddedSceneAndOnlyTheSelection() throws {
        let context = JSContext()!
        context.evaluateScript("var window = { hydragram: { export: async function (a) { return { data: JSON.stringify(a) }; } } };")
        let impostazioni = ImpostazioniTipoExport(scala: 1, sfondoTrasparente: false, incorporaScena: true)
        let body = HostCall.export(.svg, impostazioni, aspetto: .chiaro, soloSelezione: true)
        context.evaluateScript("(async function () { \(body) })().then(function (r) { window.result = r.data; });")
        XCTAssertNil(context.exception)
        let json = try XCTUnwrap(context.evaluateScript("window.result").toString())
        let args = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        XCTAssertEqual(args["incorporaScena"] as? Bool, true)
        XCTAssertEqual(args["soloSelezione"] as? Bool, true)
    }
}
