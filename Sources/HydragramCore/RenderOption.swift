/// The value of an Opzione di render, as exchanged with the Pagina Documento.
public enum RenderOptionValue: Hashable, Sendable, Encodable {
    case text(String)
    case flag(Bool)

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .text(let text): try container.encode(text)
        case .flag(let on): try container.encode(on)
        }
    }
}

/// Catalogo delle Opzioni di render of the Registro dei Formati. The Pagina Documento writes them in the Sorgente.
public enum RenderOption: CaseIterable, Sendable {
    case mermaidDirezione, mermaidTema, mermaidAspettoAMano, mermaidMotoreDiLayout
    case plantumlDirezione, plantumlTema, plantumlAspettoAMano
    case d2Direzione, d2MotoreDiLayout, d2Tema, d2AspettoAMano
    case dotDirezione, dotMotoreDiLayout
    case markdownAnteprima, markdownTema, markdownEspansioneMappa
    /// Written in the `appState` of the Excalidraw file.
    case excalidrawGriglia

    public var format: Format {
        switch self {
        case .mermaidDirezione, .mermaidTema, .mermaidAspettoAMano, .mermaidMotoreDiLayout: .mermaid
        case .plantumlDirezione, .plantumlTema, .plantumlAspettoAMano: .plantuml
        case .d2Direzione, .d2MotoreDiLayout, .d2Tema, .d2AspettoAMano: .d2
        case .dotDirezione, .dotMotoreDiLayout: .dot
        case .markdownAnteprima, .markdownTema, .markdownEspansioneMappa: .markdown
        case .excalidrawGriglia: .excalidraw
        }
    }

    /// Solo Anteprima: the Sorgente cannot express it, so it lives in the Memoria per file; its default is the first value.
    public var soloAnteprima: Bool {
        self == .markdownAnteprima || self == .markdownTema
    }

    /// The option id understood by the Pagina Documento.
    public var id: String {
        switch self {
        case .mermaidDirezione, .plantumlDirezione, .d2Direzione, .dotDirezione: "direzione"
        case .mermaidTema, .plantumlTema, .d2Tema: "tema"
        case .mermaidAspettoAMano, .plantumlAspettoAMano, .d2AspettoAMano: "aspettoAMano"
        case .mermaidMotoreDiLayout, .d2MotoreDiLayout, .dotMotoreDiLayout: "motoreDiLayout"
        case .markdownAnteprima: "anteprimaMarkdown"
        case .markdownTema: "temaMarkdown"
        case .markdownEspansioneMappa: "espansioneMappa"
        case .excalidrawGriglia: "griglia"
        }
    }

    public var title: String {
        switch self {
        case .mermaidDirezione, .plantumlDirezione, .d2Direzione, .dotDirezione: loc("Direzione")
        case .mermaidTema, .plantumlTema, .d2Tema: loc("Tema")
        case .mermaidAspettoAMano, .plantumlAspettoAMano, .d2AspettoAMano: loc("Aspetto a mano")
        case .mermaidMotoreDiLayout, .d2MotoreDiLayout, .dotMotoreDiLayout: loc("Motore di layout")
        case .markdownAnteprima: loc("Anteprima")
        case .markdownTema: loc("Tema")
        case .markdownEspansioneMappa: loc("Espansione Mappa")
        case .excalidrawGriglia: loc("Griglia")
        }
    }

    public var values: [RenderOptionValue] {
        switch self {
        case .mermaidDirezione: ["TD", "LR", "BT", "RL"].map(RenderOptionValue.text)
        case .mermaidTema:
            ["default", "base", "dark", "forest", "neutral", "neo", "neo-dark", "redux", "redux-dark", "redux-color", "redux-dark-color"]
                .map(RenderOptionValue.text)
        case .mermaidAspettoAMano, .plantumlAspettoAMano, .d2AspettoAMano, .excalidrawGriglia: [.flag(true), .flag(false)]
        case .mermaidMotoreDiLayout: [.text("elk"), .text("dagre")]
        case .plantumlDirezione: [.text("top to bottom"), .text("left to right")]
        // The themes bundled in @plantuml/core themes.js; `_none_` (no `!theme` line) is the default.
        case .plantumlTema:
            [
                "_none_", "amiga", "aws-orange", "black-knight", "bluegray", "blueprint", "carbon-gray", "cerulean", "cerulean-outline",
                "cloudscape-design", "crt-amber", "crt-green", "cyborg", "cyborg-outline", "hacker", "lightgray", "mars", "materia",
                "materia-outline", "metal", "mimeograph", "minty", "mono", "plain", "reddress-darkblue", "reddress-darkgreen",
                "reddress-darkorange", "reddress-darkred", "reddress-lightblue", "reddress-lightgreen", "reddress-lightorange",
                "reddress-lightred", "sandstone", "silver", "sketchy", "sketchy-outline", "spacelab", "spacelab-white", "sunlust",
                "superhero", "superhero-outline", "toy", "united", "vibrant",
            ].map(RenderOptionValue.text)
        case .d2Direzione: ["down", "right", "up", "left"].map(RenderOptionValue.text)
        case .d2MotoreDiLayout: ["dagre", "elk", "tala"].map(RenderOptionValue.text)
        // The light themes of D2 by name; the Pagina Documento writes their `theme-id`.
        case .d2Tema:
            [
                "Neutral Default", "Neutral Grey", "Flagship Terrastruct", "Cool Classics", "Mixed Berry Blue", "Grape Soda", "Aubergine",
                "Colorblind Clear", "Vanilla Nitro Cola", "Orange Creamsicle", "Shirley Temple", "Earth Tones", "Everglade Green",
                "Buttered Toast", "Terminal", "Terminal Grayscale", "Origami", "C4",
            ].map(RenderOptionValue.text)
        case .dotDirezione: ["TB", "LR", "BT", "RL"].map(RenderOptionValue.text)
        case .dotMotoreDiLayout: ["dot", "neato", "fdp", "sfdp", "circo", "twopi", "osage", "patchwork"].map(RenderOptionValue.text)
        case .markdownAnteprima: [.text("Anteprima testo"), .text("Mappa")]
        case .markdownTema: [.text("Sistema"), .text("GitHub"), .text("Serif")]
        case .markdownEspansioneMappa: ["tutto", "1", "2", "3"].map(RenderOptionValue.text)
        }
    }
}

extension RenderOptionValue {
    /// As shown in menus, the Palette comandi and the cassetto.
    public var title: String {
        switch self {
        case .text(let text): loc(text)
        case .flag(let on): loc(on ? "attivo" : "spento")
        }
    }
}

extension Format {
    /// The Opzioni di render of this Formato, in cassetto order.
    public var renderOptions: [RenderOption] { RenderOption.allCases.filter { $0.format == self } }
}

/// The Opzioni di render the Pagina Documento read from the Sorgente, by option id; `disabled` holds the note of options that cannot be changed.
public struct RenderOptionsState: Equatable, Sendable {
    public var values: [String: RenderOptionValue]
    public var disabled: [String: String]

    public init(values: [String: RenderOptionValue] = [:], disabled: [String: String] = [:]) {
        self.values = values
        self.disabled = disabled
    }
}

/// The Solo Anteprima settings of one Documento that differ from their default, by option id.
public struct SoloAnteprima: Equatable, Sendable, Encodable {
    public private(set) var values: [String: String]

    public init(values: [String: String] = [:]) {
        self.values = values
    }

    /// Active settings, shown as `◐ n` in the pill.
    public var count: Int { values.count }

    public func value(of option: RenderOption) -> RenderOptionValue {
        values[option.id].map(RenderOptionValue.text) ?? option.values[0]
    }

    /// Setting the default removes the entry.
    public mutating func set(_ option: RenderOption, _ value: RenderOptionValue) {
        guard case .text(let text) = value else { return }
        values[option.id] = value == option.values[0] ? nil : text
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(values)
    }
}
