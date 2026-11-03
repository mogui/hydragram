/// The disposition of a Documento in Formato testuale. The raw value is the id passed to the Pagina Documento.
public enum Layout: String, CaseIterable, Sendable {
    case anteprima, affiancato, sorgente

    /// The Layout `⌘\` switches to.
    public var next: Layout {
        switch self {
        case .affiancato: .anteprima
        case .anteprima: .sorgente
        case .sorgente: .affiancato
        }
    }
}
