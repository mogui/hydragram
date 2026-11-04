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
        case .layoutAnteprima: loc("Layout: Solo Anteprima")
        case .layoutAffiancato: loc("Layout: Affiancato")
        case .layoutSorgente: loc("Layout: Solo Sorgente")
        case .layoutSuccessivo: loc("Layout: Successivo")
        case .salva: loc("Salva")
        case .salvaConNome: loc("Salva con nome...")
        case .ricaricaDaDisco: loc("Ricarica da disco")
        case .esporta(let tipo): loc("Esporta %@...", tipo.rawValue.uppercased())
        case .copiaAnteprima: loc("Copia Anteprima")
        case .nuovoDocumento: loc("Nuovo Documento...")
        case .apri: loc("Apri...")
        case .mostraNelFinder: loc("Mostra nel Finder")
        case .copiaPercorso: loc("Copia percorso del file")
        case .rimuoviDaiFileRecenti: loc("Rimuovi dai File recenti")
        case .impostaAppPredefinita: loc("Imposta Hydragram come app predefinita...")
        case .controlloAggiornamenti: loc("Controlla aggiornamenti: attivo/disattivo")
        case .controllaAggiornamentiOra: loc("Controlla aggiornamenti ora")
        case .aspettoSistema: loc("Aspetto Anteprima: Sistema")
        case .aspettoChiaro: loc("Aspetto Anteprima: Chiaro")
        case .aspettoScuro: loc("Aspetto Anteprima: Scuro")
        case .aspettoEditor(.anteprima): loc("Aspetto editor: Come l'Anteprima")
        case .aspettoEditor(.chiaro): loc("Aspetto editor: Chiaro")
        case .aspettoEditor(.scuro): loc("Aspetto editor: Scuro")
        case .temaEditor(let tema): loc("Tema editor: %@", tema.displayName)
        case .opzioniDiRender: loc("Opzioni di render")
        case .renderOption(let option, let value): "\(option.title): \(value.title)"
        }
    }
}
