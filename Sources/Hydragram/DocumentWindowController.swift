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
        // The title bar shows the window background: the paper of the app icon.
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .carta
        // Banners sit under the title bar; the cassetto sits right of the Pagina Documento and pushes it when shown.
        let documento = NSStackView(views: [webView, renderOptionsDrawer])
        documento.orientation = .horizontal
        documento.spacing = 0
        documento.distribution = .fill
        // Without it the cassetto, which has no height of its own, collapses and its controls fall outside it.
        documento.alignment = .height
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
        NotificationCenter.default.addObserver(self, selector: #selector(temaEditorChanged), name: .temaEditorChanged, object: nil)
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
            webView.evaluateJavaScript(HostCall.setFolder(fileURL: url))
        }
        banner.onReload = { [weak self] in self?.reloadFromDisk(nil) }
        banner.onKeepMine = { [weak self] in self?.hydragramDocument?.session?.keepMine() }
        banner.onSave = { [weak self] in self?.hydragramDocument?.save(nil) }
        if let error = document.openingError { banner.showOpeningError(error) }
        webView.load(URLRequest(url: URL(string: "\(AppSchemeHandler.scheme)://pagina/index.html")!))
    }

    /// The variant of the Sorgente: the Aspetto editor, or the Anteprima's when it follows it.
    private var aspettoEditor: Aspetto { AppDelegate.preferenzaAspettoEditor.scelta.risolto(anteprima: NSApp.aspetto) }

    @objc private func temaEditorChanged() {
        webView.evaluateJavaScript(HostCall.setTemaEditor(AppDelegate.preferenzaTemaEditor.tema))
        webView.evaluateJavaScript(HostCall.setAspettoEditor(aspettoEditor))
    }

    @objc private func aspettoChanged() {
        webView.evaluateJavaScript(HostCall.setAspetto(NSApp.aspetto))
        webView.evaluateJavaScript(HostCall.setAspettoEditor(aspettoEditor))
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
            .sorgente: ("doc.plaintext", loc("Solo Sorgente")),
            .affiancato: ("rectangle.split.2x1", loc("Affiancato")),
            .anteprima: ("eye", loc("Solo Anteprima")),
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
            item.label = loc("Layout")
        case .export:
            // The same export entries as the Palette comandi, built each time it opens.
            let menuItem = NSMenuToolbarItem(itemIdentifier: identifier)
            menuItem.image = NSImage(systemSymbolName: "square.and.arrow.up", accessibilityDescription: loc("Esporta"))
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
            item.toolTip = loc("Opzioni di render (⌥⌘O)")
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

    /// A Documento without a file got one with its first save.
    func didSaveAs(_ url: URL) {
        guard let document = hydragramDocument else { return }
        pill.show(format: document.format, fileURL: url)
        webView.evaluateJavaScript(HostCall.setFolder(fileURL: url))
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
        return ExportError.correggi(line).message
    }

    private func updateExportToolTip() {
        exportItem?.toolTip = exportBlock ?? loc("Esporta")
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
            tipo: tipo, impostazioni: Self.impostazioniExport[tipo], aspetto: Self.impostazioniExport.aspetto,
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
            Self.impostazioniExport.aspetto = accessory.aspetto
            Task { @MainActor in
                guard let self else { return }
                do {
                    try await self.exportedData(tipo, accessory.impostazioni, aspetto: accessory.aspetto, soloSelezione: accessory.soloSelezione)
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

    /// PNG 2x plus SVG in the Aspetto of the last export, or HTML plus RTF for the Anteprima testo.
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
        let aspetto = Self.impostazioniExport.aspetto
        Task { @MainActor in
            do {
                let png = try await exportedData(.png, ImpostazioniTipoExport(scala: 2, sfondoTrasparente: false), aspetto: aspetto)
                let svg = try await exportedData(.svg, ImpostazioniTipoExport(scala: 1, sfondoTrasparente: false), aspetto: aspetto)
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
    private func exportedData(_ tipo: TipoExport, _ impostazioni: ImpostazioniTipoExport, aspetto: Aspetto, soloSelezione: Bool = false) async throws -> Data {
        let call = HostCall.export(tipo, impostazioni, aspetto: aspetto, soloSelezione: soloSelezione)
        let result = try await webView.callAsyncJavaScript(call, contentWorld: .page) as? [String: Any]
        if let base64 = result?["data"] as? String, let data = Data(base64Encoded: base64) { return data }
        let line = (result?["error"] as? [String: Any])?["line"] as? Int ?? 1
        throw ExportError.correggi(line)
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
        case .salva, .salvaConNome: hydragramDocument?.openingError == nil
        case .nuovoDocumento, .apri, .aspettoSistema, .aspettoChiaro, .aspettoScuro, .controlloAggiornamenti, .controllaAggiornamentiOra,
            .impostaAppPredefinita, .temaEditor, .aspettoEditor: true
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
        // Every menu item of a Command carries it (the Palette items carry none and are always available).
        guard let command = menuItem.representedObject as? Command else { return true }
        switch command {
        case .opzioniDiRender: menuItem.state = renderOptionsDrawer.isHidden ? .off : .on
        case .renderOption(let option, let value): menuItem.state = renderOptions.values[option.id] == value ? .on : .off
        case .layoutAnteprima: menuItem.state = hasLayout && layout == .anteprima ? .on : .off
        case .layoutAffiancato: menuItem.state = hasLayout && layout == .affiancato ? .on : .off
        case .layoutSorgente: menuItem.state = hasLayout && layout == .sorgente ? .on : .off
        default: break
        }
        return isAvailable(command)
    }

    // MARK: Pagina Documento

    /// Sent on the page's `ready`: `didFinish` can come before the page module has defined `window.hydragram`.
    private func loadDocument() {
        guard let document = hydragramDocument else { return }
        webView.evaluateJavaScript(HostCall.load(format: document.format, content: document.session?.content, layout: layout, fileURL: document.fileURL, aspetto: NSApp.aspetto, soloAnteprima: soloAnteprima,
            libreria: document.format == .excalidraw ? DocumentController.libreria.items : [], temaEditor: AppDelegate.preferenzaTemaEditor.tema, aspettoEditor: aspettoEditor))
    }

    /// Excalidraw leaves the Space repeats unhandled while panning with the pointer down: without this they reach the end of the responder chain, which beeps.
    override func keyDown(with event: NSEvent) {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option])
        if hydragramDocument?.format == .excalidraw, event.charactersIgnoringModifiers == " ", modifiers.isEmpty { return }
        super.keyDown(with: event)
    }

    /// WebKit killed the page (memory): load it again, and `ready` sends the Sessione's content back.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        switch PageMessage(body: message.body) {
        case .ready:
            loadDocument()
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
            hydragramDocument?.cannotOpen(loc(error))
            banner.showOpeningError(loc(error))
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
            NSWorkspace.shared.open(url)
        case nil:
            break
        }
    }
}

private struct ExportError: LocalizedError {
    let message: String
    var errorDescription: String? { message }

    static func correggi(_ line: Int) -> Self { Self(message: loc("Correggi l'errore alla riga %@", "\(line)")) }
}

private extension NSToolbarItem.Identifier {
    static let pill = Self("pill")
    static let layout = Self("layout")
    static let export = Self("export")
    static let renderOptions = Self("renderOptions")
    static let status = Self("status")
}
