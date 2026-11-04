import AppKit
import HydragramCore
import WebKit

extension NSColor {
    /// The paper of the app icon, behind the title bar and the Cassetto Opzioni di render.
    static let carta = NSColor(name: "carta") { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0.17, green: 0.16, blue: 0.14, alpha: 1)
            : NSColor(srgbRed: 0.953, green: 0.933, blue: 0.898, alpha: 1)
    }
}

/// Save panel accessory: scale (PNG only), transparent background, Aspetto; for Excalidraw loc("Incorpora scena") and,
/// with elements selected, loc("Solo selezione").
final class ExportAccessory: NSStackView {
    private static let scale = [1, 2, 3]
    private let scalePopUp = NSPopUpButton(frame: .zero, pullsDown: false)
    private let transparent = NSButton(checkboxWithTitle: loc("Sfondo trasparente"), target: nil, action: nil)
    private let aspettoPopUp = NSPopUpButton(frame: .zero, pullsDown: false)
    private let incorporaScena = NSButton(checkboxWithTitle: loc("Incorpora scena"), target: nil, action: nil)
    private let soloSelezioneCheckbox = NSButton(checkboxWithTitle: loc("Solo selezione"), target: nil, action: nil)
    private let tipo: TipoExport
    private let excalidraw: Bool
    private let selezione: Bool
    private let incorporaScenaRicordata: Bool
    /// The proposed file name follows loc("Incorpora scena").
    var onIncorporaScena: (Bool) -> Void = { _ in }

    init(tipo: TipoExport, impostazioni: ImpostazioniTipoExport, aspetto: Aspetto, excalidraw: Bool, selezione: Bool) {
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
            addArrangedSubview(NSTextField(labelWithString: loc("Scala:")))
            addArrangedSubview(scalePopUp)
        }
        transparent.state = impostazioni.sfondoTrasparente ? .on : .off
        addArrangedSubview(transparent)
        aspettoPopUp.addItems(withTitles: [loc("Chiaro"), loc("Scuro")])
        aspettoPopUp.selectItem(at: aspetto == .scuro ? 1 : 0)
        addArrangedSubview(NSTextField(labelWithString: loc("Aspetto:")))
        addArrangedSubview(aspettoPopUp)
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

    var aspetto: Aspetto { aspettoPopUp.indexOfSelectedItem == 1 ? .scuro : .chiaro }
}


/// A label on a rounded tinted background.
final class Badge: NSView {
    init(_ label: NSTextField) {
        super.init(frame: .zero)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
        ])
        setContentHuggingPriority(.required, for: .horizontal)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.cornerRadius = 4
        layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.07).cgColor
    }
}

/// Title pill: Formato, file name, folder and loc("Modificato").
final class TitlePill: NSStackView {
    private let formatLabel = NSTextField(labelWithString: "")
    private let nameLabel = NSTextField(labelWithString: "")
    private let folderLabel = NSTextField(labelWithString: "")
    private let modifiedLabel = NSTextField(labelWithString: loc("Modificato"))
    private let soloAnteprimaLabel = NSTextField(labelWithString: "")

    init() {
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 8
        edgeInsets = NSEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        formatLabel.font = .systemFont(ofSize: 10, weight: .semibold)
        formatLabel.textColor = .secondaryLabelColor
        let formatBadge = Badge(formatLabel)
        nameLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        folderLabel.font = .systemFont(ofSize: 11)
        folderLabel.textColor = .tertiaryLabelColor
        modifiedLabel.font = .systemFont(ofSize: 11, weight: .medium)
        modifiedLabel.textColor = .systemOrange
        modifiedLabel.isHidden = true
        soloAnteprimaLabel.font = .systemFont(ofSize: 12)
        soloAnteprimaLabel.textColor = .secondaryLabelColor
        soloAnteprimaLabel.toolTip = loc("Opzioni di render solo Anteprima attive: l'Anteprima differisce dal file")
        soloAnteprimaLabel.isHidden = true
        for label in [nameLabel, folderLabel] {
            label.lineBreakMode = .byTruncatingMiddle
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        }
        [formatBadge, nameLabel, folderLabel, modifiedLabel, soloAnteprimaLabel].forEach(addArrangedSubview)
        widthAnchor.constraint(greaterThanOrEqualToConstant: 240).isActive = true
        widthAnchor.constraint(lessThanOrEqualToConstant: 520).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(format: Format, fileURL: URL?) {
        formatLabel.stringValue = format.displayName
        nameLabel.stringValue = fileURL?.lastPathComponent ?? loc("Senza titolo")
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
final class BannerView: NSStackView {
    private let message = NSTextField(labelWithString: "")
    private let reloadButton = NSButton(title: loc("Ricarica"), target: nil, action: nil)
    private let keepMineButton = NSButton(title: loc("Mantieni le mie"), target: nil, action: nil)
    private let saveButton = NSButton(title: loc("Salva per ricrearlo ⌘S"), target: nil, action: nil)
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
        message.stringValue = conflitto ? loc("Il file è cambiato su disco.") : loc("File eliminato dal disco. Il contenuto resta in memoria.")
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
final class RenderOptionsDrawer: NSView {
    var onChange: ((RenderOption, RenderOptionValue) -> Void)?
    private var controls: [(option: RenderOption, control: NSControl, note: NSTextField)] = []

    init(format: Format) {
        super.init(frame: .zero)
        wantsLayer = true
        widthAnchor.constraint(equalToConstant: 260).isActive = true

        let title = NSTextField(labelWithString: loc("Opzioni di render"))
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        let badge = NSTextField(labelWithString: format.displayName)
        badge.font = .systemFont(ofSize: 11)
        badge.textColor = .secondaryLabelColor
        let stack = NSStackView(views: [title, badge])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 20, right: 20)
        stack.setCustomSpacing(2, after: title)
        stack.setCustomSpacing(20, after: badge)
        var fullWidth: [NSView] = []

        for option in format.renderOptions {
            let group = NSStackView()
            group.orientation = .vertical
            group.alignment = .leading
            group.spacing = 4
            let control: NSControl
            if option.values.allSatisfy({ if case .flag = $0 { true } else { false } }) {
                control = NSButton(checkboxWithTitle: option.title, target: self, action: #selector(changed(_:)))
            } else {
                let label = NSTextField(labelWithString: option.title)
                label.font = .systemFont(ofSize: 11, weight: .medium)
                label.textColor = .secondaryLabelColor
                group.addArrangedSubview(label)
                let popUp = NSPopUpButton(frame: .zero, pullsDown: false)
                popUp.addItems(withTitles: option.values.map(\.title))
                popUp.target = self
                popUp.action = #selector(changed(_:))
                fullWidth.append(popUp)
                control = popUp
            }
            let note = NSTextField(wrappingLabelWithString: "")
            note.font = .systemFont(ofSize: 11)
            note.textColor = .tertiaryLabelColor
            note.isHidden = true
            fullWidth.append(note)
            group.addArrangedSubview(control)
            group.addArrangedSubview(note)
            stack.addArrangedSubview(group)
            stack.setCustomSpacing(16, after: group)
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
            stack.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor),
        ] + fullWidth.map { $0.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40) })
        setContentHuggingPriority(.defaultLow, for: .vertical)
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.backgroundColor = NSColor.carta.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ state: RenderOptionsState) {
        for (option, control, note) in controls {
            let value = state.values[option.id]
            // NSPopUpButton is an NSButton: test it first.
            if let popUp = control as? NSPopUpButton {
                if let value { popUp.selectItem(withTitle: value.title) }
            } else if let checkbox = control as? NSButton {
                checkbox.state = value == .flag(true) ? .on : .off
            }
            let disabled = state.disabled[option.id]
            control.isEnabled = disabled == nil
            note.stringValue = disabled.map(loc) ?? ""
            note.isHidden = disabled == nil
        }
    }

    @objc private func changed(_ sender: NSControl) {
        guard let entry = controls.first(where: { $0.control === sender }) else { return }
        let value: RenderOptionValue = if let popUp = sender as? NSPopUpButton {
            entry.option.values[popUp.indexOfSelectedItem]
        } else {
            .flag((sender as! NSButton).state == .on)
        }
        onChange?(entry.option, value)
    }
}

/// Banner "Hydragram X.Y.Z disponibile": the app never runs brew, it copies the command.
final class UpdateBannerView: NSStackView {
    private let message = NSTextField(labelWithString: "")
    private let copyButton = NSButton(title: loc("Copia comando"), target: nil, action: nil)
    private let notesButton = NSButton(title: loc("Note di rilascio"), target: nil, action: nil)
    private let ignoreButton = NSButton(title: loc("Ignora questa versione"), target: nil, action: nil)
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
        message.stringValue = loc("Hydragram %@ disponibile", update.version)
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
final class StatusDot: NSStackView {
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
            toolTip = loc("Anteprima aggiornata")
        case .error(let line, let message):
            dot.layer?.backgroundColor = NSColor.systemRed.cgColor
            lineLabel.stringValue = loc("Riga %@", "\(line)")
            lineLabel.textColor = .systemRed
            lineLabel.isHidden = false
            toolTip = loc("Riga %@: %@", "\(line)", message)
        }
    }
}

/// Dropped files open as Documenti; other drags (text) go to the Pagina Documento.
final class DocumentWebView: WKWebView {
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
final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
