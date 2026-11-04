/// Command registry: the single list that feeds the Palette comandi and the native menu.
public enum Command: Hashable, CaseIterable, Sendable {
    case layoutAnteprima, layoutAffiancato, layoutSorgente, layoutSuccessivo
    case salva, ricaricaDaDisco, nuovoDocumento, apri, mostraNelFinder, copiaPercorso, rimuoviDaiFileRecenti
    case impostaAppPredefinita
    case controlloAggiornamenti, controllaAggiornamentiOra
    case aspettoSistema, aspettoChiaro, aspettoScuro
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
        .salva, .ricaricaDaDisco, .esporta(.png), .esporta(.svg), .esporta(.pdf), .copiaAnteprima, .nuovoDocumento, .apri, .mostraNelFinder, .copiaPercorso, .rimuoviDaiFileRecenti,
        .opzioniDiRender, .aspettoSistema, .aspettoChiaro, .aspettoScuro,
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
        case .aspettoSistema: "Aspetto: Sistema"
        case .aspettoChiaro: "Aspetto: Chiaro"
        case .aspettoScuro: "Aspetto: Scuro"
        case .opzioniDiRender: "Opzioni di render"
        case .renderOption(let option, let value): "\(option.title): \(value.title)"
        }
    }
}
