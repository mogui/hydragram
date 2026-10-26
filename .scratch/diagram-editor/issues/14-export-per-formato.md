Type: grilling
Status: resolved
Assignee: Niko Usai
Blocked by: -
Map: [Diagram Editor](../map.md)

# Export per Formato

## Question

Quali export offre ciascun Formato oltre a PNG, SVG e Copia Anteprima negli appunti (PDF per Markdown, export della Mappa, `.excalidraw.svg`), con quali parametri (scala, sfondo trasparente, margini, tema) e dove si scrive il file esportato?

## Answer

| Formato | Esporta | Copia Anteprima (`⇧⌘C`) |
|---|---|---|
| PlantUML, Mermaid, D2, Graphviz DOT | PNG, SVG | PNG 2x + SVG |
| Excalidraw | PNG, SVG; "Incorpora scena" produce `.excalidraw.png`/`.excalidraw.svg`; "Solo selezione" quando ci sono elementi selezionati | PNG 2x + SVG |
| Markdown, Anteprima testo | PDF impaginato A4, tema Markdown corrente, diagrammi in linea vettoriali | rich text (HTML + RTF) |
| Markdown, Mappa | PNG, SVG della Mappa intera, con i rami espansi o chiusi come a schermo | PNG 2x + SVG |

- Destinazione: pannello di salvataggio nativo, con la cartella del file e il nome con la nuova estensione (`ordini.puml` diventa `ordini.png`); conferma nativa prima di sovrascrivere.
- Parametri in un riquadro accessorio del pannello: PNG con scala 1x/2x/3x (default 2x) e sfondo trasparente; SVG con sfondo trasparente; margine fisso. Gli ultimi valori usati si ricordano per tipo di export, a livello globale.
- Opzioni di render: quelle dell'Anteprima. Tema: "Chiaro / Scuro" nel riquadro, default Chiaro, ultimo valore ricordato e usato anche dalla Copia Anteprima ([Tema chiaro/scuro](17-tema-chiaro-scuro.md)).
- Area: sempre il diagramma intero, indipendente da zoom e pan.
- Anteprima con errore: export e Copia Anteprima disabilitati, con il messaggio "Correggi l'errore alla riga n".
- `⌘P` resta la stampa nativa.
- I comandi Esporta della Palette comandi e del menu `⇪` sono quelli della riga del Formato corrente.
