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
    /// Written in the `appState` of the Excalidraw file.
    case excalidrawGriglia

    public var format: Format {
        switch self {
        case .mermaidDirezione, .mermaidTema, .mermaidAspettoAMano, .mermaidMotoreDiLayout: .mermaid
        case .excalidrawGriglia: .excalidraw
        }
    }

    /// The option id understood by the Pagina Documento.
    public var id: String {
        switch self {
        case .mermaidDirezione: "direzione"
        case .mermaidTema: "tema"
        case .mermaidAspettoAMano: "aspettoAMano"
        case .mermaidMotoreDiLayout: "motoreDiLayout"
        case .excalidrawGriglia: "griglia"
        }
    }

    public var title: String {
        switch self {
        case .mermaidDirezione: "Direzione"
        case .mermaidTema: "Tema"
        case .mermaidAspettoAMano: "Aspetto a mano"
        case .mermaidMotoreDiLayout: "Motore di layout"
        case .excalidrawGriglia: "Griglia"
        }
    }

    public var values: [RenderOptionValue] {
        switch self {
        case .mermaidDirezione: ["TD", "LR", "BT", "RL"].map(RenderOptionValue.text)
        case .mermaidTema:
            ["default", "base", "dark", "forest", "neutral", "neo", "neo-dark", "redux", "redux-dark", "redux-color", "redux-dark-color"]
                .map(RenderOptionValue.text)
        case .mermaidAspettoAMano, .excalidrawGriglia: [.flag(true), .flag(false)]
        case .mermaidMotoreDiLayout: [.text("elk"), .text("dagre")]
        }
    }
}

extension RenderOptionValue {
    /// As shown in menus, the Palette comandi and the cassetto.
    public var title: String {
        switch self {
        case .text(let text): text
        case .flag(let on): on ? "attivo" : "spento"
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
