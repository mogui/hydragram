/// Command registry: the single list that feeds the Palette comandi and the native menu.
public enum Command: Hashable, CaseIterable, Sendable {
    case layoutAnteprima, layoutAffiancato, layoutSorgente, layoutSuccessivo
    case salva, salvaConNome, ricaricaDaDisco, nuovoDocumento, apri, mostraNelFinder, copiaPercorso, rimuoviDaiFileRecenti
    case impostaAppPredefinita
    case controlloAggiornamenti, controllaAggiornamentiOra
    case aspettoSistema, aspettoChiaro, aspettoScuro
    /// Chooses the global theme of the Sorgente.
    case temaEditor(TemaEditor)
    /// Chooses the light or dark variant of the Sorgente.
    case aspettoEditor(SceltaAspettoEditor)
    /// Exports the diagram through the save panel.
    case esporta(TipoExport)
    /// Copies the Anteprima to the pasteboard as PNG 2x plus SVG.
    case copiaAnteprima
    /// Opens or closes the cassetto Opzioni di render.
    case opzioniDiRender
    /// Sets one value of an Opzione di render.
    case renderOption(RenderOption, RenderOptionValue)

    public static let allCases: [Command] = [
        .layoutAnteprima, .layoutAffiancato, .layoutSorgente, .layoutSuccessivo,
        .salva, .salvaConNome, .ricaricaDaDisco, .esporta(.png), .esporta(.svg), .esporta(.pdf), .copiaAnteprima, .nuovoDocumento, .apri, .mostraNelFinder, .copiaPercorso, .rimuoviDaiFileRecenti,
        .opzioniDiRender, .aspettoSistema, .aspettoChiaro, .aspettoScuro,
    ] + TemaEditor.allCases.map { Command.temaEditor($0) } + SceltaAspettoEditor.allCases.map { Command.aspettoEditor($0) } + [
        .controlloAggiornamenti, .controllaAggiornamentiOra, .impostaAppPredefinita,
    ] + RenderOption.allCases.flatMap { option in option.values.map { Command.renderOption(option, $0) } }
}

extension Command {
    /// The name shown in the Palette comandi and in the menu.
    public var title: String {
        switch self {
        case .layoutAnteprima: "Layout: Solo Anteprima"
        case .layoutAffiancato: "Layout: Affiancato"
        case .layoutSorgente: "Layout: Solo Sorgente"
        case .layoutSuccessivo: "Layout: Successivo"
        case .salva: "Salva"
        case .salvaConNome: "Salva con nome..."
        case .ricaricaDaDisco: "Ricarica da disco"
        case .esporta(let tipo): "Esporta \(tipo.rawValue.uppercased())..."
        case .copiaAnteprima: "Copia Anteprima"
        case .nuovoDocumento: "Nuovo Documento..."
        case .apri: "Apri..."
        case .mostraNelFinder: "Mostra nel Finder"
        case .copiaPercorso: "Copia percorso del file"
        case .rimuoviDaiFileRecenti: "Rimuovi dai File recenti"
        case .impostaAppPredefinita: "Imposta Hydragram come app predefinita..."
        case .controlloAggiornamenti: "Controlla aggiornamenti: attivo/disattivo"
        case .controllaAggiornamentiOra: "Controlla aggiornamenti ora"
        case .aspettoSistema: "Aspetto Anteprima: Sistema"
        case .aspettoChiaro: "Aspetto Anteprima: Chiaro"
        case .aspettoScuro: "Aspetto Anteprima: Scuro"
        case .aspettoEditor(.anteprima): "Aspetto editor: Come l'Anteprima"
        case .aspettoEditor(.chiaro): "Aspetto editor: Chiaro"
        case .aspettoEditor(.scuro): "Aspetto editor: Scuro"
        case .temaEditor(let tema): "Tema editor: \(tema.displayName)"
        case .opzioniDiRender: "Opzioni di render"
        case .renderOption(let option, let value): "\(option.title): \(value.title)"
        }
    }
}
