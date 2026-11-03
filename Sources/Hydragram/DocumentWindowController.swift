import AppKit
import UniformTypeIdentifiers
import HydragramCore
import WebKit

/// Documento window hosting one WKWebView with the Pagina Documento served from `app://`.
/// The title bar is the chrome: pill, Layout control, `⇪`, `⚙︎` and the Anteprima status dot.
final class DocumentWindowController: NSWindowController, WKNavigationDelegate, WKScriptMessageHandler, NSToolbarDelegate, NSMenuItemValidation, NSMenuDelegate {
    private static let memoria = MemoriaPerFile(store: UserDefaults.standard)
    private static let impostazioniExport = ImpostazioniExport(store: UserDefaults.standard)
    /// Segment order of the Layout control, as in the prototype.
    private static let segments: [Layout] = [.sorgente, .affiancato, .anteprima]

    private let webView: WKWebView
    private let pill = TitlePill()
    private let layoutControl = NSSegmentedControl()
    private let status = StatusDot()
    private var renderState: RenderState?
    /// Selected Excalidraw elements, as posted by the page: "Solo selezione" is offered only when there are some.
    private var elementiSelezionati = 0
    private weak var exportItem: NSToolbarItem?
    private let renderOptionsDrawer: RenderOptionsDrawer
    private var renderOptions = RenderOptionsState()
    private let banner = BannerView()
    private let updateBanner = UpdateBannerView()
    private var layout: Layout = .affiancato
    /// Kept in the Memoria per file; a Documento without a file keeps them while its window is open.
    private var soloAnteprima = SoloAnteprima()
    private var palette: PalettePanel?
    /// Excalidraw and Documenti without Sorgente have no Layout.
    private let hasLayout: Bool
    /// The Formato has Opzioni di render in the catalog and the Documento has a Sorgente to write them in.
    private let hasRenderOptions: Bool

    init(document: Document) {
        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(AppSchemeHandler(), forURLScheme: AppSchemeHandler.scheme)
        // Theme backgrounds (code blocks, Serif paper) belong in the PDF of the Anteprima testo.
        configuration.preferences.shouldPrintBackgrounds = true
        webView = DocumentWebView(frame: .zero, configuration: configuration)
        hasLayout = document.format != .excalidraw && document.session != nil
        hasRenderOptions = !document.format.renderOptions.isEmpty && document.session != nil
        renderOptionsDrawer = RenderOptionsDrawer(format: document.format)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 640),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.titleVisibility = .hidden
        window.toolbarStyle = .unified
        // Banners sit under the title bar; the cassetto sits right of the Pagina Documento and pushes it when shown.
        let documento = NSStackView(views: [webView, renderOptionsDrawer])
        documento.orientation = .horizontal
        documento.spacing = 0
        documento.distribution = .fill
        webView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        renderOptionsDrawer.isHidden = true
        let content = NSStackView(views: [updateBanner, banner, documento])
        content.orientation = .vertical
        content.spacing = 0
        content.alignment = .width
        banner.isHidden = true
        updateBanner.isHidden = true
        window.contentView = content
        window.tabbingMode = .automatic
        window.center()
        super.init(window: window)

        if let url = document.fileURL {
            layout = Self.memoria.layout(for: url)
            soloAnteprima = Self.memoria.soloAnteprima(for: url)
        }
        setUpChrome(for: document)
        renderOptionsDrawer.onChange = { [weak self] option, value in self?.write(option, value) }

        configuration.userContentController.add(WeakMessageHandler(self), name: "hydragram")
        webView.navigationDelegate = self
        // Ricarica runs in the background too: no focus, notification or badge.
        document.session?.onReload = { [weak self] reload in
            self?.webView.evaluateJavaScript(HostCall.reload(content: reload.content, changedLines: reload.changedLines))
            self?.hydragramDocument?.syncModificheNonSalvate()
        }
        NotificationCenter.default.addObserver(self, selector: #selector(aspettoChanged), name: .aspettoChanged, object: nil)
        if document.format == .excalidraw {
            DocumentController.libreria.observe(self) { [weak self] items in
                self?.webView.evaluateJavaScript(HostCall.setLibreria(items))
            }
        }
        document.session?.onBannerChange = { [weak self] in self?.showBanner() }
        document.session?.onMoved = { [weak self] url in
            guard let self, let document = hydragramDocument else { return }
            document.didMove(to: url)
            pill.show(format: document.format, fileURL: url)
        }
        banner.onReload = { [weak self] in self?.reloadFromDisk(nil) }
        banner.onKeepMine = { [weak self] in self?.hydragramDocument?.session?.keepMine() }
        banner.onSave = { [weak self] in self?.hydragramDocument?.save(nil) }
        if let error = document.openingError { banner.showOpeningError(error) }
        webView.load(URLRequest(url: URL(string: "\(AppSchemeHandler.scheme)://pagina/index.html")!))
    }

    @objc private func aspettoChanged() {
        webView.evaluateJavaScript(HostCall.setAspetto(NSApp.aspetto))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private var hydragramDocument: Document? { document as? Document }

    // MARK: Chrome

    private func setUpChrome(for document: Document) {
        pill.show(format: document.format, fileURL: document.fileURL)
        pill.onClick = { [weak self] in self?.showPalette(nil) }
        pill.showSoloAnteprima(soloAnteprima.count)

        layoutControl.segmentCount = Self.segments.count
        layoutControl.trackingMode = .selectOne
        let symbols: [Layout: (String, String)] = [
            .sorgente: ("doc.plaintext", "Solo Sorgente"),
            .affiancato: ("rectangle.split.2x1", "Affiancato"),
            .anteprima: ("eye", "Solo Anteprima"),
        ]
        for (index, layout) in Self.segments.enumerated() {
            let (symbol, label) = symbols[layout]!
            layoutControl.setImage(NSImage(systemSymbolName: symbol, accessibilityDescription: label), forSegment: index)
            layoutControl.setToolTip(label, forSegment: index)
        }
        layoutControl.target = self
        layoutControl.action = #selector(layoutControlChanged(_:))
        layoutControl.selectedSegment = Self.segments.firstIndex(of: layout)!

        let toolbar = NSToolbar(identifier: "documento")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = false
        toolbar.centeredItemIdentifiers = [.pill]
        window?.toolbar = toolbar
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [.flexibleSpace, .pill, .flexibleSpace] + (hasLayout ? [.layout] : []) + [.export, .renderOptions, .status]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier identifier: NSToolbarItem.Identifier, willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: identifier)
        switch identifier {
        case .pill:
            item.view = pill
        case .layout:
            item.view = layoutControl
            item.label = "Layout"
        case .export:
            // The same export entries as the Palette comandi, built each time it opens.
            let menuItem = NSMenuToolbarItem(itemIdentifier: identifier)
            menuItem.image = NSImage(systemSymbolName: "square.and.arrow.up", accessibilityDescription: "Esporta")
            menuItem.showsIndicator = false
            menuItem.menu = NSMenu()
            menuItem.menu.delegate = self
            menuItem.isEnabled = hydragramDocument.map { !$0.format.exports().isEmpty && $0.session != nil } ?? false
            menuItem.autovalidates = false
            exportItem = menuItem
            updateExportToolTip()
            return menuItem
        case .renderOptions:
            item.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: "Opzioni di render")
            item.toolTip = "Opzioni di render (⌥⌘O)"
            item.target = self
            item.action = #selector(toggleRenderOptions(_:))
            item.isEnabled = hasRenderOptions
            item.autovalidates = false
        case .status:
            item.view = status
            item.isBordered = false
        default:
            return nil
        }
        return item
    }

    override func setDocumentEdited(_ dirtyFlag: Bool) {
        super.setDocumentEdited(dirtyFlag)
        pill.showModified(dirtyFlag)
    }

    // MARK: Conflitto e File eliminato

    private func showBanner() {
        let current = hydragramDocument?.session?.banner
        banner.show(current)
        pill.showConflitto(current == .conflitto)
        hydragramDocument?.syncModificheNonSalvate()
    }

    /// Ricarica: discards Modifiche non salvate; Cmd+Z in the Sorgente brings them back.
    @objc func reloadFromDisk(_ sender: Any?) {
        hydragramDocument?.session?.reloadFromDisk()
    }

    // MARK: Excalidraw

    /// The bytes of the Excalidraw file in base64, in the variant it was opened as, produced by the canvas.
    func sceneContent(_ completion: @escaping @MainActor (Result<String, any Error>) -> Void) {
        webView.callAsyncJavaScript(HostCall.save, arguments: [:], in: nil, in: .page) { result in
            MainActor.assumeIsolated {
                completion(result.flatMap { value in
                    guard let content = value as? String else { return .failure(CocoaError(.fileWriteUnknown)) }
                    return .success(content)
                })
            }
        }
    }

    // MARK: Controllo aggiornamenti

    func showUpdate(_ update: Aggiornamento, onIgnore: @escaping () -> Void) {
        updateBanner.show(update, onIgnore: onIgnore)
    }

    // MARK: Layout

    private func apply(_ newLayout: Layout) {
        guard hasLayout else { return }
        layout = newLayout
        layoutControl.selectedSegment = Self.segments.firstIndex(of: newLayout)!
        if let url = hydragramDocument?.fileURL { Self.memoria.setLayout(newLayout, for: url) }
        webView.evaluateJavaScript(HostCall.setLayout(newLayout))
    }

    @objc private func layoutControlChanged(_ sender: NSSegmentedControl) {
        apply(Self.segments[sender.selectedSegment])
    }

    @objc func showLayoutAnteprima(_ sender: Any?) { apply(.anteprima) }
    @objc func showLayoutAffiancato(_ sender: Any?) { apply(.affiancato) }
    @objc func showLayoutSorgente(_ sender: Any?) { apply(.sorgente) }
    @objc func showNextLayout(_ sender: Any?) { apply(layout.next) }

    // MARK: Opzioni di render

    @objc func toggleRenderOptions(_ sender: Any?) {
        guard hasRenderOptions else { return }
        renderOptionsDrawer.isHidden.toggle()
    }

    /// Sent by the menu (the item carries the command) and by the Palette comandi (the sender is the command).
    @objc func setRenderOption(_ sender: Any?) {
        let command = sender as? Command ?? (sender as? NSMenuItem)?.representedObject as? Command
        guard case .renderOption(let option, let value) = command, isAvailable(.renderOption(option, value)) else { return }
        write(option, value)
    }

    /// Solo Anteprima settings are remembered here; the page redraws without touching the Sorgente. The rest is written in the Sorgente by the page.
    private func write(_ option: RenderOption, _ value: RenderOptionValue) {
        if option.soloAnteprima {
            soloAnteprima.set(option, value)
            if let url = hydragramDocument?.fileURL { Self.memoria.setSoloAnteprima(soloAnteprima, for: url) }
            pill.showSoloAnteprima(soloAnteprima.count)
        }
        webView.evaluateJavaScript(HostCall.setRenderOption(option, value))
    }

    // MARK: Export

    private var exportCommands: [Command] {
        Command.allCases.filter {
            switch $0 {
            case .esporta(let tipo): hydragramDocument?.format.exports(soloAnteprima).contains(tipo) == true
            case .copiaAnteprima: hydragramDocument?.format.exports(soloAnteprima).isEmpty == false
            default: false
            }
        }
    }

    /// "Correggi l'errore alla riga n" while the Anteprima has an error.
    private var exportBlock: String? {
        guard case .error(let line, _) = renderState else { return nil }
        return "Correggi l'errore alla riga \(line)"
    }

    private func updateExportToolTip() {
        exportItem?.toolTip = exportBlock ?? "Esporta"
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if let exportBlock {
            menu.addItem(withTitle: exportBlock, action: nil, keyEquivalent: "").isEnabled = false
            menu.addItem(.separator())
        }
        for command in exportCommands {
            let entry = MenuEntry.command(command)
            let item = menu.addItem(withTitle: command.title, action: entry.action, keyEquivalent: entry.shortcut?.key ?? "")
            if let shortcut = entry.shortcut { item.keyEquivalentModifierMask = shortcut.modifierFlags }
            item.representedObject = command
            item.target = self
        }
    }

    /// Sent by the menus (the item carries the command) and by the Palette comandi (the sender is the command).
    @objc func exportImage(_ sender: Any?) {
        let command = sender as? Command ?? (sender as? NSMenuItem)?.representedObject as? Command
        guard case .esporta(let tipo) = command, isAvailable(.esporta(tipo)), let window, let document = hydragramDocument else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: tipo.rawValue)!]
        if let folder = document.fileURL?.deletingLastPathComponent() { panel.directoryURL = folder }
        if tipo == .pdf {
            panel.nameFieldStringValue = tipo.nomeProposto(for: document.fileURL)
            panel.beginSheetModal(for: window) { [weak self] response in
                guard response == .OK, let url = panel.url else { return }
                Task { @MainActor in await self?.exportPDF(to: url) }
            }
            return
        }
        let accessory = ExportAccessory(
            tipo: tipo, impostazioni: Self.impostazioniExport[tipo], tema: Self.impostazioniExport.tema,
            excalidraw: document.format == .excalidraw, selezione: elementiSelezionati > 0
        )
        panel.accessoryView = accessory
        panel.nameFieldStringValue = tipo.nomeProposto(for: document.fileURL, incorporaScena: document.format == .excalidraw && accessory.impostazioni.incorporaScena)
        accessory.onIncorporaScena = { [weak panel] incorpora in
            panel?.nameFieldStringValue = tipo.nomeProposto(for: document.fileURL, incorporaScena: incorpora)
        }
        // NSSavePanel asks before overwriting an existing file.
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            Self.impostazioniExport[tipo] = accessory.impostazioni
            Self.impostazioniExport.tema = accessory.tema
            Task { @MainActor in
                guard let self else { return }
                do {
                    try await self.exportedData(tipo, accessory.impostazioni, tema: accessory.tema, soloSelezione: accessory.soloSelezione)
                        .write(to: url, options: .atomic)
                } catch {
                    self.presentError(error)
                }
            }
        }
    }

    /// The Anteprima testo in the light variant of the current Markdown theme, diagrams as vectors.
    private func exportPDF(to url: URL) async {
        guard let window else { return }
        do {
            _ = try await webView.callAsyncJavaScript(HostCall.preparaPdf, contentWorld: .page)
            try await PDFA4.write(webView, to: url, in: window)
        } catch {
            presentError(error)
        }
        _ = try? await webView.evaluateJavaScript(HostCall.setAspetto(NSApp.aspetto))
    }

    /// PNG 2x plus SVG in the tema of the last export, or HTML plus RTF for the Anteprima testo.
    @objc func copyAnteprima(_ sender: Any?) {
        guard isAvailable(.copiaAnteprima) else { return }
        if hydragramDocument?.format.copia(soloAnteprima) == .richText {
            Task { @MainActor in
                do {
                    try await copyRichText()
                } catch {
                    presentError(error)
                }
            }
            return
        }
        let tema = Self.impostazioniExport.tema
        Task { @MainActor in
            do {
                let png = try await exportedData(.png, ImpostazioniTipoExport(scala: 2, sfondoTrasparente: false), tema: tema)
                let svg = try await exportedData(.svg, ImpostazioniTipoExport(scala: 1, sfondoTrasparente: false), tema: tema)
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setData(png, forType: .png)
                pasteboard.setData(svg, forType: NSPasteboard.PasteboardType(UTType.svg.identifier))
            } catch {
                presentError(error)
            }
        }
    }

    private func copyRichText() async throws {
        let result = try await webView.callAsyncJavaScript(HostCall.copia, contentWorld: .page) as? [String: Any]
        guard let html = result?["html"] as? String else { throw CocoaError(.fileWriteUnknown) }
        let page = "<html><head><meta charset=\"utf-8\"></head><body>\(html)</body></html>"
        let attributed = try NSAttributedString(
            data: Data(page.utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue],
            documentAttributes: nil
        )
        let rtf = try attributed.data(from: NSRange(location: 0, length: attributed.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(html, forType: .html)
        pasteboard.setData(rtf, forType: .rtf)
    }

    /// Byte esportati by the Pagina Documento, which renders the whole diagram again.
    private func exportedData(_ tipo: TipoExport, _ impostazioni: ImpostazioniTipoExport, tema: Aspetto, soloSelezione: Bool = false) async throws -> Data {
        let call = HostCall.export(tipo, impostazioni, tema: tema, soloSelezione: soloSelezione)
        let result = try await webView.callAsyncJavaScript(call, contentWorld: .page) as? [String: Any]
        if let base64 = result?["data"] as? String, let data = Data(base64Encoded: base64) { return data }
        let line = (result?["error"] as? [String: Any])?["line"] as? Int ?? 1
        throw ExportError(message: "Correggi l'errore alla riga \(line)")
    }

    // MARK: Palette comandi

    @objc func showPalette(_ sender: Any?) { openPalette(query: "") }
    @objc func showPaletteCommands(_ sender: Any?) { openPalette(query: ">") }

    private func openPalette(query: String) {
        guard let window else { return }
        palette?.dismiss()
        let panel = PalettePanel(query: query, results: { [weak self] in self?.paletteResults($0) ?? [] }) { [weak self] in
            self?.choose($0)
        }
        panel.show(over: pill, in: window)
        palette = panel
    }

    private func paletteResults(_ query: String) -> [PaletteItem] {
        Palette.results(
            query: query, recenti: DocumentController.fileRecenti.urls,
            current: hydragramDocument?.fileURL, commands: Command.allCases.filter(isAvailable)
        )
    }

    /// Commands run through the responder chain, exactly as their menu item does.
    private func choose(_ item: PaletteItem) {
        switch item {
        case .file(let url):
            (NSDocumentController.shared as? DocumentController)?.open([url])
        case .command(let command):
            guard let action = MenuEntry.command(command).action else { return }
            NSApp.sendAction(action, to: nil, from: command)
        }
    }

    /// Commands that make no sense for this Documento: hidden in the Palette, disabled in the menu.
    private func isAvailable(_ command: Command) -> Bool {
        switch command {
        case .layoutAnteprima, .layoutAffiancato, .layoutSorgente, .layoutSuccessivo: hasLayout
        case .mostraNelFinder, .copiaPercorso, .rimuoviDaiFileRecenti: hydragramDocument?.fileURL != nil
        case .ricaricaDaDisco:
            hydragramDocument?.fileURL != nil && hydragramDocument?.session.map { $0.banner != .fileEliminato } == true
        case .salva: hydragramDocument?.openingError == nil
        case .nuovoDocumento, .apri, .aspettoSistema, .aspettoChiaro, .aspettoScuro, .controlloAggiornamenti, .controllaAggiornamentiOra,
            .impostaAppPredefinita: true
        case .opzioniDiRender: hasRenderOptions
        case .esporta, .copiaAnteprima: hydragramDocument?.session != nil && exportCommands.contains(command) && exportBlock == nil
        case .renderOption(let option, _):
            hasRenderOptions && option.format == hydragramDocument?.format && renderOptions.disabled[option.id] == nil
        }
    }

    // MARK: File

    @objc func showInFinder(_ sender: Any?) {
        guard let url = hydragramDocument?.fileURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc func copyFilePath(_ sender: Any?) {
        guard let url = hydragramDocument?.fileURL else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.path, forType: .string)
    }

    @objc func removeFromFileRecenti(_ sender: Any?) {
        guard let url = hydragramDocument?.fileURL else { return }
        DocumentController.fileRecenti.remove(url)
    }

    func printOperation(printInfo: NSPrintInfo) -> NSPrintOperation {
        let operation = webView.printOperation(with: printInfo)
        operation.view?.frame = webView.bounds
        return operation
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(showPalette(_:)), #selector(showPaletteCommands(_:)): return true
        case #selector(reloadFromDisk(_:)): return isAvailable(.ricaricaDaDisco)
        case #selector(showInFinder(_:)): return isAvailable(.mostraNelFinder)
        case #selector(copyFilePath(_:)): return isAvailable(.copiaPercorso)
        case #selector(removeFromFileRecenti(_:)): return isAvailable(.rimuoviDaiFileRecenti)
        case #selector(exportImage(_:)), #selector(copyAnteprima(_:)):
            guard let command = menuItem.representedObject as? Command else { return false }
            return isAvailable(command)
        case #selector(toggleRenderOptions(_:)):
            menuItem.state = renderOptionsDrawer.isHidden ? .off : .on
            return isAvailable(.opzioniDiRender)
        case #selector(setRenderOption(_:)):
            guard case .renderOption(let option, let value) = menuItem.representedObject as? Command else { return false }
            menuItem.state = renderOptions.values[option.id] == value ? .on : .off
            return isAvailable(.renderOption(option, value))
        default: break
        }
        let itemLayout: Layout? = switch menuItem.action {
        case #selector(showLayoutAnteprima(_:)): .anteprima
        case #selector(showLayoutAffiancato(_:)): .affiancato
        case #selector(showLayoutSorgente(_:)): .sorgente
        default: nil
        }
        menuItem.state = hasLayout && itemLayout == layout ? .on : .off
        return hasLayout
    }

    // MARK: Pagina Documento

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let document = hydragramDocument else { return }
        webView.evaluateJavaScript(HostCall.load(format: document.format, content: document.session?.content, layout: layout, fileURL: document.fileURL, aspetto: NSApp.aspetto, soloAnteprima: soloAnteprima,
            libreria: document.format == .excalidraw ? DocumentController.libreria.items : []))
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        switch PageMessage(body: message.body) {
        case .contentChanged(let content):
            guard let document = hydragramDocument, let session = document.session else { return }
            session.userEdited(content)
            document.syncModificheNonSalvate()
        case .sceneChanged:
            guard let document = hydragramDocument else { return }
            document.session?.sceneEdited()
            document.syncModificheNonSalvate()
        case .libreriaChanged(let json):
            guard let items = try? JSONSerialization.jsonObject(with: json) as? [Libreria.Item] else { return }
            DocumentController.libreria.replace(with: items, from: self)
        case .selezioneExcalidraw(let elementi):
            elementiSelezionati = elementi
        case .openError(let error):
            hydragramDocument?.cannotOpen(error)
            banner.showOpeningError(error)
        case .renderState(let state):
            status.show(state)
            renderState = state
            updateExportToolTip()
        case .renderOptions(let state):
            renderOptions = state
            renderOptionsDrawer.show(state)
        case .openLink(.web(let url)):
            NSWorkspace.shared.open(url)
        case .openLink(.file(let url)):
            switch LinkDestination(fileURL: url) {
            case .documento:
                NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, error in
                    if let error { NSApp.presentError(error) }
                }
            case .libreria:
                (NSDocumentController.shared as? DocumentController)?.importLibreria(url)
            case .appPredefinita:
                NSWorkspace.shared.open(url)
            }
        case nil:
            break
        }
    }
}

private struct ExportError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// Save panel accessory: scale (PNG only), transparent background, tema; for Excalidraw "Incorpora scena" and,
/// with elements selected, "Solo selezione".
private final class ExportAccessory: NSStackView {
    private static let scale = [1, 2, 3]
    private let scalePopUp = NSPopUpButton(frame: .zero, pullsDown: false)
    private let transparent = NSButton(checkboxWithTitle: "Sfondo trasparente", target: nil, action: nil)
    private let temaPopUp = NSPopUpButton(frame: .zero, pullsDown: false)
    private let incorporaScena = NSButton(checkboxWithTitle: "Incorpora scena", target: nil, action: nil)
    private let soloSelezioneCheckbox = NSButton(checkboxWithTitle: "Solo selezione", target: nil, action: nil)
    private let tipo: TipoExport
    private let excalidraw: Bool
    private let selezione: Bool
    private let incorporaScenaRicordata: Bool
    /// The proposed file name follows "Incorpora scena".
    var onIncorporaScena: (Bool) -> Void = { _ in }

    init(tipo: TipoExport, impostazioni: ImpostazioniTipoExport, tema: Aspetto, excalidraw: Bool, selezione: Bool) {
        self.tipo = tipo
        self.excalidraw = excalidraw
        self.selezione = selezione
        incorporaScenaRicordata = impostazioni.incorporaScena
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 16
        edgeInsets = NSEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
        if tipo == .png {
            scalePopUp.addItems(withTitles: Self.scale.map { "\($0)x" })
            scalePopUp.selectItem(at: Self.scale.firstIndex(of: impostazioni.scala) ?? 1)
            addArrangedSubview(NSTextField(labelWithString: "Scala:"))
            addArrangedSubview(scalePopUp)
        }
        transparent.state = impostazioni.sfondoTrasparente ? .on : .off
        addArrangedSubview(transparent)
        temaPopUp.addItems(withTitles: ["Chiaro", "Scuro"])
        temaPopUp.selectItem(at: tema == .scuro ? 1 : 0)
        addArrangedSubview(NSTextField(labelWithString: "Tema:"))
        addArrangedSubview(temaPopUp)
        guard excalidraw else { return }
        incorporaScena.state = impostazioni.incorporaScena ? .on : .off
        incorporaScena.target = self
        incorporaScena.action = #selector(incorporaScenaChanged(_:))
        addArrangedSubview(incorporaScena)
        if selezione { addArrangedSubview(soloSelezioneCheckbox) }
    }

    @objc private func incorporaScenaChanged(_ sender: NSButton) {
        onIncorporaScena(sender.state == .on)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    var impostazioni: ImpostazioniTipoExport {
        ImpostazioniTipoExport(
            scala: tipo == .png ? Self.scale[max(scalePopUp.indexOfSelectedItem, 0)] : 1, sfondoTrasparente: transparent.state == .on,
            // Other Formati keep the remembered value: the page ignores it outside Excalidraw.
            incorporaScena: excalidraw ? incorporaScena.state == .on : incorporaScenaRicordata
        )
    }

    var soloSelezione: Bool { selezione && soloSelezioneCheckbox.state == .on }

    var tema: Aspetto { temaPopUp.indexOfSelectedItem == 1 ? .scuro : .chiaro }
}

private extension NSToolbarItem.Identifier {
    static let pill = Self("pill")
    static let layout = Self("layout")
    static let export = Self("export")
    static let renderOptions = Self("renderOptions")
    static let status = Self("status")
}

/// Title pill: Formato, file name, folder and "Modificato".
private final class TitlePill: NSStackView {
    private let formatLabel = NSTextField(labelWithString: "")
    private let nameLabel = NSTextField(labelWithString: "")
    private let folderLabel = NSTextField(labelWithString: "")
    private let modifiedLabel = NSTextField(labelWithString: "Modificato")
    private let soloAnteprimaLabel = NSTextField(labelWithString: "")

    init() {
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 8
        edgeInsets = NSEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        formatLabel.font = .systemFont(ofSize: 11, weight: .medium)
        formatLabel.textColor = .secondaryLabelColor
        nameLabel.font = .boldSystemFont(ofSize: 13)
        folderLabel.font = .systemFont(ofSize: 12)
        folderLabel.textColor = .secondaryLabelColor
        modifiedLabel.font = .systemFont(ofSize: 12)
        modifiedLabel.textColor = .secondaryLabelColor
        modifiedLabel.isHidden = true
        soloAnteprimaLabel.font = .systemFont(ofSize: 12)
        soloAnteprimaLabel.textColor = .secondaryLabelColor
        soloAnteprimaLabel.toolTip = "Opzioni di render solo Anteprima attive: l'Anteprima differisce dal file"
        soloAnteprimaLabel.isHidden = true
        for label in [nameLabel, folderLabel] {
            label.lineBreakMode = .byTruncatingMiddle
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        }
        [formatLabel, nameLabel, folderLabel, modifiedLabel, soloAnteprimaLabel].forEach(addArrangedSubview)
        widthAnchor.constraint(greaterThanOrEqualToConstant: 240).isActive = true
        widthAnchor.constraint(lessThanOrEqualToConstant: 520).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(format: Format, fileURL: URL?) {
        formatLabel.stringValue = format.displayName
        nameLabel.stringValue = fileURL?.lastPathComponent ?? "Senza titolo"
        folderLabel.stringValue = fileURL.map { ($0.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath } ?? ""
    }

    var onClick: (() -> Void)?

    override var mouseDownCanMoveWindow: Bool { false }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }

    func showModified(_ modified: Bool) {
        modifiedLabel.isHidden = !modified
    }

    /// `◐ n` while n Solo Anteprima settings are active.
    func showSoloAnteprima(_ count: Int) {
        soloAnteprimaLabel.stringValue = "◐ \(count)"
        soloAnteprimaLabel.isHidden = count == 0
    }

    /// Amber in a Conflitto.
    func showConflitto(_ conflitto: Bool) {
        wantsLayer = true
        layer?.cornerRadius = 6
        layer?.backgroundColor = conflitto ? NSColor.systemOrange.withAlphaComponent(0.35).cgColor : nil
    }
}

/// Banner under the title bar: Conflitto, File eliminato or errore di apertura, with its actions.
private final class BannerView: NSStackView {
    private let message = NSTextField(labelWithString: "")
    private let reloadButton = NSButton(title: "Ricarica", target: nil, action: nil)
    private let keepMineButton = NSButton(title: "Mantieni le mie", target: nil, action: nil)
    private let saveButton = NSButton(title: "Salva per ricrearlo ⌘S", target: nil, action: nil)
    var onReload: (() -> Void)?
    var onKeepMine: (() -> Void)?
    var onSave: (() -> Void)?

    init() {
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 10
        edgeInsets = NSEdgeInsets(top: 7, left: 14, bottom: 7, right: 14)
        wantsLayer = true
        message.font = .systemFont(ofSize: 12.5)
        let spacer = NSView()
        spacer.setContentHuggingPriority(.init(1), for: .horizontal)
        for button in [reloadButton, keepMineButton, saveButton] {
            button.bezelStyle = .rounded
            button.controlSize = .small
            button.target = self
            button.action = #selector(clicked(_:))
        }
        [message, spacer, reloadButton, keepMineButton, saveButton].forEach(addArrangedSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ banner: Banner?) {
        isHidden = banner == nil
        let conflitto = banner == .conflitto
        message.stringValue = conflitto ? "Il file è cambiato su disco." : "File eliminato dal disco. Il contenuto resta in memoria."
        reloadButton.isHidden = !conflitto
        keepMineButton.isHidden = !conflitto
        saveButton.isHidden = conflitto
        // Colours of the prototype: amber for the Conflitto, red for File eliminato.
        layer?.backgroundColor = (conflitto ? NSColor(srgbRed: 0.29, green: 0.23, blue: 0.11, alpha: 1) : NSColor(srgbRed: 0.29, green: 0.13, blue: 0.14, alpha: 1)).cgColor
        message.textColor = conflitto ? NSColor(srgbRed: 0.95, green: 0.85, blue: 0.64, alpha: 1) : NSColor(srgbRed: 0.96, green: 0.76, blue: 0.76, alpha: 1)
    }

    /// Errore di apertura: red, without actions.
    func showOpeningError(_ text: String) {
        show(.fileEliminato)
        message.stringValue = text
        saveButton.isHidden = true
    }

    @objc private func clicked(_ sender: NSButton) {
        switch sender {
        case reloadButton: onReload?()
        case keepMineButton: onKeepMine?()
        default: onSave?()
        }
    }
}

/// Cassetto Opzioni di render: one control per option of the catalog, showing the value read from the Sorgente.
private final class RenderOptionsDrawer: NSVisualEffectView {
    var onChange: ((RenderOption, RenderOptionValue) -> Void)?
    private var controls: [(option: RenderOption, control: NSControl, note: NSTextField)] = []

    init(format: Format) {
        super.init(frame: .zero)
        material = .sidebar
        blendingMode = .withinWindow
        widthAnchor.constraint(equalToConstant: 240).isActive = true

        let title = NSTextField(labelWithString: "Opzioni di render")
        title.font = .boldSystemFont(ofSize: 13)
        let badge = NSTextField(labelWithString: format.displayName)
        badge.font = .systemFont(ofSize: 11, weight: .medium)
        badge.textColor = .secondaryLabelColor
        let stack = NSStackView(views: [badge, title])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        stack.setCustomSpacing(16, after: title)

        for option in format.renderOptions {
            let control: NSControl
            if option.values.allSatisfy({ if case .flag = $0 { true } else { false } }) {
                control = NSButton(checkboxWithTitle: option.title, target: self, action: #selector(changed(_:)))
            } else {
                let label = NSTextField(labelWithString: option.title)
                label.font = .systemFont(ofSize: 12, weight: .medium)
                stack.addArrangedSubview(label)
                let popUp = NSPopUpButton(frame: .zero, pullsDown: false)
                popUp.addItems(withTitles: option.values.map(\.title))
                popUp.target = self
                popUp.action = #selector(changed(_:))
                control = popUp
            }
            let note = NSTextField(labelWithString: "")
            note.font = .systemFont(ofSize: 11)
            note.textColor = .secondaryLabelColor
            note.isHidden = true
            stack.addArrangedSubview(control)
            stack.addArrangedSubview(note)
            stack.setCustomSpacing(14, after: note)
            controls.append((option, control, note))
        }

        let separator = NSBox()
        separator.boxType = .separator
        for view in [stack, separator] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        NSLayoutConstraint.activate([
            separator.leadingAnchor.constraint(equalTo: leadingAnchor),
            separator.topAnchor.constraint(equalTo: topAnchor),
            separator.bottomAnchor.constraint(equalTo: bottomAnchor),
            separator.widthAnchor.constraint(equalToConstant: 1),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ state: RenderOptionsState) {
        for (option, control, note) in controls {
            let value = state.values[option.id]
            if let checkbox = control as? NSButton {
                checkbox.state = value == .flag(true) ? .on : .off
            } else if let popUp = control as? NSPopUpButton, let value {
                popUp.selectItem(withTitle: value.title)
            }
            let disabled = state.disabled[option.id]
            control.isEnabled = disabled == nil
            note.stringValue = disabled ?? ""
            note.isHidden = disabled == nil
        }
    }

    @objc private func changed(_ sender: NSControl) {
        guard let entry = controls.first(where: { $0.control === sender }) else { return }
        let value: RenderOptionValue = if let checkbox = sender as? NSButton {
            .flag(checkbox.state == .on)
        } else {
            entry.option.values[(sender as! NSPopUpButton).indexOfSelectedItem]
        }
        onChange?(entry.option, value)
    }
}

/// Banner "Hydragram X.Y.Z disponibile": the app never runs brew, it copies the command.
private final class UpdateBannerView: NSStackView {
    private let message = NSTextField(labelWithString: "")
    private let copyButton = NSButton(title: "Copia comando", target: nil, action: nil)
    private let notesButton = NSButton(title: "Note di rilascio", target: nil, action: nil)
    private let ignoreButton = NSButton(title: "Ignora questa versione", target: nil, action: nil)
    private let closeButton = NSButton(title: "", target: nil, action: nil)
    private var update: Aggiornamento?
    private var onIgnore: (() -> Void)?

    init() {
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 10
        edgeInsets = NSEdgeInsets(top: 7, left: 14, bottom: 7, right: 14)
        wantsLayer = true
        layer?.backgroundColor = NSColor(srgbRed: 0.12, green: 0.2, blue: 0.32, alpha: 1).cgColor
        message.font = .systemFont(ofSize: 12.5)
        message.textColor = NSColor(srgbRed: 0.78, green: 0.87, blue: 0.98, alpha: 1)
        let spacer = NSView()
        spacer.setContentHuggingPriority(.init(1), for: .horizontal)
        closeButton.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Chiudi")
        closeButton.isBordered = false
        for button in [copyButton, notesButton, ignoreButton] {
            button.bezelStyle = .rounded
            button.controlSize = .small
        }
        for button in [copyButton, notesButton, ignoreButton, closeButton] {
            button.target = self
            button.action = #selector(clicked(_:))
        }
        [message, spacer, copyButton, notesButton, ignoreButton, closeButton].forEach(addArrangedSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ update: Aggiornamento, onIgnore: @escaping () -> Void) {
        self.update = update
        self.onIgnore = onIgnore
        message.stringValue = "Hydragram \(update.version) disponibile"
        isHidden = false
    }

    @objc private func clicked(_ sender: NSButton) {
        switch sender {
        case copyButton:
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString("brew upgrade --cask hydragram", forType: .string)
        case notesButton:
            if let url = update?.notesURL { NSWorkspace.shared.open(url) }
        case ignoreButton:
            onIgnore?()
            isHidden = true
        default:
            isHidden = true
        }
    }
}

/// Anteprima status: green dot, or red dot with the error line and the message as tooltip.
private final class StatusDot: NSStackView {
    private let dot = NSView()
    private let lineLabel = NSTextField(labelWithString: "")

    init() {
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 6
        dot.wantsLayer = true
        dot.layer?.cornerRadius = 4
        dot.widthAnchor.constraint(equalToConstant: 8).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 8).isActive = true
        lineLabel.font = .systemFont(ofSize: 12)
        lineLabel.isHidden = true
        [dot, lineLabel].forEach(addArrangedSubview)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ state: RenderState) {
        isHidden = false
        switch state {
        case .ok:
            dot.layer?.backgroundColor = NSColor.systemGreen.cgColor
            lineLabel.isHidden = true
            toolTip = "Anteprima aggiornata"
        case .error(let line, let message):
            dot.layer?.backgroundColor = NSColor.systemRed.cgColor
            lineLabel.stringValue = "Riga \(line)"
            lineLabel.isHidden = false
            toolTip = "Riga \(line): \(message)"
        }
    }
}

/// Dropped files open as Documenti; other drags (text) go to the Pagina Documento.
private final class DocumentWebView: WKWebView {
    private func fileURLs(_ info: any NSDraggingInfo) -> [URL] {
        info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        fileURLs(sender).isEmpty ? super.draggingEntered(sender) : .copy
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        fileURLs(sender).isEmpty ? super.draggingUpdated(sender) : .copy
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let urls = fileURLs(sender)
        guard !urls.isEmpty else { return super.performDragOperation(sender) }
        (NSDocumentController.shared as? DocumentController)?.open(urls)
        return true
    }
}

/// Breaks the retain cycle between WKUserContentController and the window controller.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
