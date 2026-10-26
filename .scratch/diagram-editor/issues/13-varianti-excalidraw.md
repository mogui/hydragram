Type: grilling
Status: resolved
Assignee: Niko Usai
Blocked by: -
Map: [Diagram Editor](../map.md)

# Varianti di file Excalidraw

## Question

Quali varianti di file Excalidraw apre la v1 oltre a `.excalidraw` (`.excalidraw.svg` e `.excalidraw.png` con la scena incorporata, librerie `.excalidrawlib`), con quali estensioni registrate, e come si salvano senza perdere la scena incorporata?

## Answer

- Varianti aperte come Documento Excalidraw: `.excalidraw`, `.excalidraw.svg`, `.excalidraw.png` (immagini con la scena incorporata, lette con `loadFromBlob` di Excalidraw upstream).
- Il Formato si ricava dall'estensione composta più lunga: `x.excalidraw.svg` è Excalidraw; `.svg` e `.png` semplici non si aprono. Un `.excalidraw.svg`/`.excalidraw.png` senza scena valida si apre con il banner di errore.
- Estensioni registrate presso macOS: `.excalidraw` e `.excalidrawlib`. Launch Services riconosce solo l'ultima estensione, quindi `.svg`/`.png` restano non registrate; le varianti immagine si aprono con `Cmd+O`, drag & drop, `open -a Hydragram` e File recenti.
- `Cmd+S` riscrive il file nella stessa variante: immagine rigenerata con la scena reincorporata (`exportEmbedScene`) e con le impostazioni di export dell'`appState` incorporato (sfondo, scala, modalità scura), indipendenti dall'aspetto dell'app.
- `Cmd+N` crea solo `.excalidraw`; le varianti immagine nascono dall'export ([Export per Formato](14-export-per-formato.md)).
- Libreria Excalidraw globale: persistita da Hydragram, condivisa da tutti i Documenti Excalidraw. Aprire un `.excalidrawlib` (doppio clic, drag & drop, `Cmd+O`) chiede conferma e ne aggiunge gli elementi alla Libreria; non crea un Documento.
- Fuori dalla v1: `.excalidraw.md` di Obsidian, che si apre come Documento Markdown.
