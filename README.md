# Hydragram

App macOS per aprire, guardare ed editare singoli file di diagrammi e Markdown: Excalidraw, PlantUML, Mermaid, D2, Graphviz DOT e Markdown. Un file, una finestra nativa: niente progetti, niente cartelle.

È pensata anche come viewer accanto a un agent come Claude Code: quando il file cambia su disco, il Documento si ricarica da solo e mette in evidenza le righe cambiate.

## Installazione

```sh
brew install --cask mogui/tap/hydragram
```

Richiede macOS 26 (Tahoe) o successivo. Per aggiornare:

```sh
brew upgrade --cask hydragram
```

L'app controlla ogni giorno l'ultima release su GitHub e mostra un banner quando c'è una nuova versione.

## Formati

| Formato | Estensioni | Editing |
|---|---|---|
| Excalidraw | `.excalidraw`, `.excalidraw.svg`, `.excalidraw.png` | sul canvas di Excalidraw |
| PlantUML | `.puml`, `.plantuml`, `.pu` | Sorgente e Anteprima |
| Mermaid | `.mmd`, `.mermaid` | Sorgente e Anteprima |
| D2 | `.d2` | Sorgente e Anteprima |
| Graphviz DOT | `.gv`, `.dot` | Sorgente e Anteprima |
| Markdown | `.md`, `.markdown` | Sorgente e Anteprima testo o Mappa |

Il Formato si ricava dall'estensione. Tutti i renderer girano offline dentro l'app.

## Funzionalità

- **Apertura**: doppio clic in Finder, "Apri con", drag & drop, `⌘O`, `⌘N` con scelta del Formato e template minimo, `open -a Hydragram FILE` da terminale.
- **Finestre**: una finestra per Documento, raggruppabile nei tab nativi di macOS.
- **Palette comandi** (`⌘K`): File recenti e tutti i comandi, con ricerca fuzzy. `>` o `⌘⇧P` mostrano solo i comandi.
- **Layout** (`⌘\`): solo Anteprima, Affiancato o solo Sorgente, ricordato per file.
- **Sorgente**: syntax highlighting ed errori di parsing in linea. Con il Sorgente invalido l'Anteprima mostra l'ultimo render valido.
- **Anteprima**: aggiornata mentre scrivi, con zoom e pan.
- **Salvataggio e Ricarica**: si salva solo con `⌘S`. Le modifiche esterne si ricaricano da sole e si annullano con `⌘Z`. In caso di Conflitto un banner offre **Ricarica** o **Mantieni le mie**. Rename, spostamenti ed eliminazioni del file vengono seguiti.
- **Opzioni di render** (`⌥⌘O`): direzione, tema, motore di layout, aspetto a mano. Le opzioni che il Formato sa esprimere vengono scritte nel Sorgente.
- **Markdown**: GFM, note, callout GitHub, KaTeX, codice evidenziato, blocchi Mermaid/PlantUML/D2/DOT resi in linea, scroll sincronizzato, temi Sistema/GitHub/Serif. In alternativa, la Mappa dei titoli come mappa mentale.
- **Link**: gli URL web si aprono nel browser predefinito; i link relativi e `file://` con l'app predefinita di macOS.
- **Excalidraw**: canvas upstream, `.excalidraw.svg`/`.png` salvati con la scena reincorporata, Libreria globale alimentata dai file `.excalidrawlib`.
- **Export**: PNG e SVG con scala, sfondo trasparente e tema; PDF A4 e rich text per l'Anteprima testo; `⇧⌘C` copia l'Anteprima negli appunti.
- **Aspetto**: segue chiaro/scuro di macOS, con override globale. Anche le Anteprime hanno la loro resa scura.
- **Lingua**: italiano e inglese, secondo la lingua del Mac.

## Scorciatoie

| Scorciatoia | Azione |
|---|---|
| `⌘K` | Palette comandi |
| `⌘⇧P` | Palette, solo comandi |
| `⌘\` | Cambia Layout |
| `⌥⌘O` | Opzioni di render |
| `⇧⌘C` | Copia Anteprima |
| `⌘N` / `⌘O` / `⌘S` / `⇧⌘S` | Nuovo / Apri / Salva / Salva con nome |

## Sviluppo

Stack: Swift e AppKit (`NSDocument`), una `WKWebView` per Documento con frontend TypeScript + Vite (CodeMirror 6, Excalidraw, renderer in JS/WASM).

```sh
make setup   # dipendenze npm e WebKit di Playwright
make build   # build/Hydragram.app
make test    # test Swift e Playwright
```

Un tag `vX.Y.Z` avvia la GitHub Action che compila l'app, pubblica la release e aggiorna il cask nel tap `mogui/homebrew-tap`.

Vocabolario del dominio: [GLOSSARY.md](GLOSSARY.md). Decisioni di architettura: [docs/adr](docs/adr).
