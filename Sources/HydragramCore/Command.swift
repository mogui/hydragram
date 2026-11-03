/// Command registry: the single list that feeds the Palette comandi and the native menu.
public enum Command: CaseIterable, Sendable {
    case layoutAnteprima, layoutAffiancato, layoutSorgente, layoutSuccessivo
    case salva, ricaricaDaDisco, nuovoDocumento, apri, mostraNelFinder, copiaPercorso, rimuoviDaiFileRecenti
    case controlloAggiornamenti, controllaAggiornamentiOra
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
        case .nuovoDocumento: "Nuovo Documento..."
        case .apri: "Apri..."
        case .mostraNelFinder: "Mostra nel Finder"
        case .copiaPercorso: "Copia percorso del file"
        case .rimuoviDaiFileRecenti: "Rimuovi dai File recenti"
        case .controlloAggiornamenti: "Controlla aggiornamenti: attivo/disattivo"
        case .controllaAggiornamentiOra: "Controlla aggiornamenti ora"
        }
    }
}
