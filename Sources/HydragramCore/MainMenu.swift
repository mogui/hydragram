/// One item of the native menu: a Palette command or a standard macOS action.
public enum MenuEntry: Equatable, Sendable {
    case command(Command)
    case palette, paletteCommands
    case quit, close, print
    case undo, redo, cut, copy, paste, selectAll
    case minimize
    case separator
    indirect case submenu(String, [MenuEntry])

    /// This entry and, for a submenu, every entry inside it.
    public var flattened: [MenuEntry] {
        guard case .submenu(_, let entries) = self else { return [self] }
        return [self] + entries.flatMap(\.flattened)
    }
}

public struct MenuSection: Sendable {
    public let title: String
    public let entries: [MenuEntry]
}

/// The minimal native menu: App, File, Modifica, Vista, Finestra.
public enum MainMenu {
    public static let sections: [MenuSection] = [
        MenuSection(title: "Hydragram", entries: [
            .command(.impostaAppPredefinita), .command(.controlloAggiornamenti), .command(.controllaAggiornamentiOra), .separator, .quit,
        ]),
        MenuSection(title: loc("File"), entries: [
            .command(.nuovoDocumento), .command(.apri), .close, .command(.salva), .command(.salvaConNome), .command(.ricaricaDaDisco), .separator,
            .command(.esporta(.png)), .command(.esporta(.svg)), .command(.esporta(.pdf)), .command(.copiaAnteprima), .separator,
            .command(.mostraNelFinder), .command(.copiaPercorso), .command(.rimuoviDaiFileRecenti), .separator,
            .print,
        ]),
        MenuSection(title: loc("Modifica"), entries: [.undo, .redo, .separator, .cut, .copy, .paste, .selectAll]),
        MenuSection(title: loc("Vista"), entries: [
            .palette, .paletteCommands, .separator,
            .command(.layoutAnteprima), .command(.layoutAffiancato), .command(.layoutSorgente), .command(.layoutSuccessivo),
            .separator,
            .command(.aspettoSistema), .command(.aspettoChiaro), .command(.aspettoScuro),
            .submenu(loc("Editor"), TemaEditor.allCases.map { .command(.temaEditor($0)) } + [.separator]
                + SceltaAspettoEditor.allCases.map { .command(.aspettoEditor($0)) }),
            .separator,
            .submenu(loc("Opzioni di render"), [.command(.opzioniDiRender), .separator] + Format.allCases.filter { !$0.renderOptions.isEmpty }.map { format in
                .submenu(format.displayName, format.renderOptions.map { option in
                    .submenu(option.title, option.values.map { .command(.renderOption(option, $0)) })
                })
            }),
        ]),
        MenuSection(title: loc("Finestra"), entries: [.minimize]),
    ]
}

/// A key equivalent: a lowercase key plus modifiers.
public struct Shortcut: Hashable, Sendable {
    public struct Modifiers: OptionSet, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let command = Modifiers(rawValue: 1)
        public static let shift = Modifiers(rawValue: 2)
        public static let option = Modifiers(rawValue: 4)
    }

    public let key: String
    public let modifiers: Modifiers

    public init(_ key: String, _ modifiers: Modifiers = .command) {
        self.key = key
        self.modifiers = modifiers
    }
}

extension MenuEntry {
    public var title: String {
        switch self {
        case .command(let command): command.title
        case .palette: loc("Palette comandi")
        case .paletteCommands: loc("Comandi")
        case .quit: loc("Esci da Hydragram")
        case .close: loc("Chiudi")
        case .print: loc("Stampa...")
        case .undo: loc("Annulla")
        case .redo: loc("Ripeti")
        case .cut: loc("Taglia")
        case .copy: loc("Copia")
        case .paste: loc("Incolla")
        case .selectAll: loc("Seleziona tutto")
        case .minimize: loc("Riduci a icona")
        case .separator: ""
        case .submenu(let title, _): title
        }
    }

    public var shortcut: Shortcut? {
        switch self {
        case .command(.layoutSuccessivo): Shortcut("\\")
        case .command(.salva): Shortcut("s")
        case .command(.salvaConNome): Shortcut("s", [.command, .shift])
        case .command(.nuovoDocumento): Shortcut("n")
        case .command(.apri): Shortcut("o")
        case .command(.opzioniDiRender): Shortcut("o", [.command, .option])
        case .command(.copiaAnteprima): Shortcut("c", [.command, .shift])
        case .command: nil
        case .palette: Shortcut("k")
        case .paletteCommands: Shortcut("p", [.command, .shift])
        case .quit: Shortcut("q")
        case .close: Shortcut("w")
        case .print: Shortcut("p")
        case .undo: Shortcut("z")
        case .redo: Shortcut("z", [.command, .shift])
        case .cut: Shortcut("x")
        case .copy: Shortcut("c")
        case .paste: Shortcut("v")
        case .selectAll: Shortcut("a")
        case .minimize: Shortcut("m")
        case .separator, .submenu: nil
        }
    }
}
