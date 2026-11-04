import AppKit
import HydragramCore

/// Palette comandi: drops over the title pill, which becomes the search field, with the results below.
final class PalettePanel: NSPanel, NSTextFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    private enum Row {
        case header(String)
        case item(PaletteItem)
    }

    private static let width: CGFloat = 520
    private static let rowHeight: CGFloat = 26
    private static let fieldHeight: CGFloat = 40
    private static let maxVisibleRows = 12

    private let field = NSTextField()
    private let table = NSTableView()
    private var rows: [Row] = []
    private let results: (String) -> [PaletteItem]
    private let choose: (PaletteItem) -> Void

    init(query: String, results: @escaping (String) -> [PaletteItem], choose: @escaping (PaletteItem) -> Void) {
        self.results = results
        self.choose = choose
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: Self.width, height: Self.fieldHeight),
            styleMask: [.borderless], backing: .buffered, defer: true
        )
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true

        let background = NSVisualEffectView()
        background.material = .popover
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 10
        background.layer?.masksToBounds = true
        contentView = background

        field.stringValue = query
        field.placeholderString = loc("Cerca File recenti, oppure > per i comandi")
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 15)
        field.delegate = self

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("palette"))
        table.addTableColumn(column)
        table.headerView = nil
        table.style = .inset
        table.backgroundColor = .clear
        table.rowHeight = Self.rowHeight
        table.intercellSpacing = .zero
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(rowClicked(_:))
        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true

        for view in [field, scroll] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            background.addSubview(view)
        }
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 14),
            field.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -14),
            field.centerYAnchor.constraint(equalTo: background.topAnchor, constant: Self.fieldHeight / 2),
            scroll.topAnchor.constraint(equalTo: background.topAnchor, constant: Self.fieldHeight),
            scroll.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: background.bottomAnchor),
        ])
    }

    override var canBecomeKey: Bool { true }

    /// Shows the Palette over `anchor` (the title pill) of `parent`.
    func show(over anchor: NSView, in parent: NSWindow) {
        let pill = parent.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        setFrame(NSRect(x: pill.midX - Self.width / 2, y: pill.maxY - Self.fieldHeight, width: Self.width, height: Self.fieldHeight), display: false)
        parent.addChildWindow(self, ordered: .above)
        makeKeyAndOrderFront(nil)
        makeFirstResponder(field)
        field.currentEditor()?.selectedRange = NSRange(location: field.stringValue.utf16.count, length: 0)
        reload()
    }

    func dismiss() {
        guard let parent else { return }
        parent.removeChildWindow(self)
        orderOut(nil)
        parent.makeKeyAndOrderFront(nil)
    }

    override func resignKey() {
        super.resignKey()
        dismiss()
    }

    // MARK: Results

    private func reload() {
        let items = results(field.stringValue)
        let files = items.filter { if case .file = $0 { true } else { false } }
        let commands = items.filter { if case .command = $0 { true } else { false } }
        rows = (files.isEmpty ? [] : [.header(loc("File recenti"))] + files.map(Row.item))
            + (commands.isEmpty ? [] : [.header(loc("Comandi"))] + commands.map(Row.item))
        table.reloadData()
        select(rows.firstIndex { if case .item = $0 { true } else { false } })

        let height = Self.fieldHeight + CGFloat(min(rows.count, Self.maxVisibleRows)) * Self.rowHeight + (rows.isEmpty ? 0 : 8)
        setFrame(NSRect(x: frame.minX, y: frame.maxY - height, width: Self.width, height: height), display: true)
    }

    private func select(_ row: Int?) {
        guard let row else { return table.deselectAll(nil) }
        table.selectRowIndexes([row], byExtendingSelection: false)
        table.scrollRowToVisible(row)
    }

    /// Moves the selection by `step`, skipping the group headers.
    private func moveSelection(by step: Int) {
        var row = table.selectedRow + step
        while rows.indices.contains(row) {
            if case .item = rows[row] { return select(row) }
            row += step
        }
    }

    private func chooseRow(_ row: Int) {
        guard rows.indices.contains(row), case .item(let item) = rows[row] else { return }
        dismiss()
        choose(item)
    }

    @objc private func rowClicked(_ sender: Any?) {
        chooseRow(table.clickedRow)
    }

    // MARK: NSTextFieldDelegate

    func controlTextDidChange(_ notification: Notification) {
        reload()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.moveUp(_:)): moveSelection(by: -1)
        case #selector(NSResponder.moveDown(_:)): moveSelection(by: 1)
        case #selector(NSResponder.insertNewline(_:)): chooseRow(table.selectedRow)
        case #selector(NSResponder.cancelOperation(_:)): dismiss()
        default: return false
        }
        return true
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        if case .item = rows[row] { true } else { false }
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 6, bottom: 0, right: 6)
        switch rows[row] {
        case .header(let title):
            let label = NSTextField(labelWithString: title)
            label.font = .systemFont(ofSize: 11, weight: .semibold)
            label.textColor = .secondaryLabelColor
            stack.addArrangedSubview(label)
        case .item(.file(let url)):
            let name = NSTextField(labelWithString: url.lastPathComponent)
            name.font = .boldSystemFont(ofSize: 13)
            let folder = NSTextField(labelWithString: (url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath)
            folder.textColor = .secondaryLabelColor
            folder.lineBreakMode = .byTruncatingMiddle
            folder.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            stack.addArrangedSubview(NSImageView(image: NSWorkspace.shared.icon(forFile: url.path)))
            stack.addArrangedSubview(name)
            stack.addArrangedSubview(folder)
        case .item(.command(let command)):
            let title = NSTextField(labelWithString: command.title)
            title.setContentHuggingPriority(.defaultLow, for: .horizontal)
            stack.addArrangedSubview(title)
            if let shortcut = MenuEntry.command(command).shortcut {
                let keys = NSTextField(labelWithString: shortcut.symbols)
                keys.textColor = .secondaryLabelColor
                stack.addArrangedSubview(keys)
            }
        }
        for case let image as NSImageView in stack.arrangedSubviews {
            image.widthAnchor.constraint(equalToConstant: 16).isActive = true
            image.heightAnchor.constraint(equalToConstant: 16).isActive = true
        }
        return stack
    }
}
