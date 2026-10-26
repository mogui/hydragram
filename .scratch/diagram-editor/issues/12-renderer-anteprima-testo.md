Type: grilling
Status: resolved
Assignee: Niko Usai
Blocked by: -
Map: [Diagram Editor](../map.md)

# Renderer dell'Anteprima testo Markdown

## Question

Quale libreria rende l'Anteprima testo di un Documento Markdown nella webview (dialetto supportato, GFM, frontmatter, syntax highlighting dei blocchi di codice, blocchi Mermaid), alla luce di [Scelta dello stack](07-scelta-stack.md) e di [Opzioni di rendering configurabili per Formato](10-opzioni-rendering-per-formato.md)?

## Answer

- Libreria: `markdown-it` (MIT), lo stesso parser usato da `markmap-lib` per la Mappa. I token portano le righe del Sorgente.
- Dialetto: CommonMark + GFM (tabelle, task list, barrato, autolink), note a piè di pagina, callout GitHub (`> [!NOTE]`).
- Matematica: `$...$` e `$$...$$` con KaTeX (già incluso da `markmap-lib`).
- Frontmatter YAML nascosto nell'Anteprima testo.
- Blocchi di codice evidenziati con `highlight.js` (già incluso da `markmap-lib`), tema abbinato al tema Markdown: GitHub chiaro/scuro per GitHub, neutro per Sistema e Serif.
- Blocchi ` ```mermaid `, ` ```plantuml `, ` ```d2 `, ` ```dot ` resi con gli stessi renderer dei Formati, con i default o le direttive del blocco; un blocco con errore mostra il messaggio con la riga al proprio posto, il resto della pagina si rende. D2 WASM si carica solo se la pagina contiene un blocco D2.
- HTML grezzo permesso, ripulito come su GitHub (niente `<script>`, gestori di eventi, `iframe`; es. DOMPurify).
- Scroll sincronizzato tra Sorgente e Anteprima testo nel Layout Affiancato, tramite le righe dei token.
- Immagini relative caricate dalla cartella del file; link a file di un Formato supportato aperti come Documento in una nuova finestra o tab; link web nel browser predefinito; link ad altri file aperti con l'app predefinita di macOS.
