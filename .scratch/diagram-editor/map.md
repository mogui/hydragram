Label: wayfinder:map

# Hydragram

## Destination

Spec v1 di un editor/viewer macOS personale per singoli Documenti di diagrammi e Markdown, pronta da passare a `/to-spec`.

## Notes

- Dominio: app desktop macOS. Vocabolario in [GLOSSARY.md](../../GLOSSARY.md).
- Skill da consultare in ogni sessione: `grilling`, `domain-modeling`.
- Strumento personale, distribuito come GitHub release notarizzata.
- Rendering tutto offline, incluso nell'app.
- Una finestra nativa per Documento, con il tabbing nativo di macOS.
- Interfaccia guidata dalla Palette comandi da tastiera: pochi menu, chrome del Documento minimo.
- Formato canvas: Excalidraw. Formati testuali: PlantUML, Mermaid, D2, Markdown, con sorgente e Anteprima affiancate, syntax highlighting ed errori di parsing in linea.
- Apertura dei file: handler per le estensioni (Finder, "Apri con"), drag & drop, `Cmd+O`, `Cmd+N` con scelta del Formato e un template minimo.
- Ricarica live quando il file cambia su disco: il caso d'uso principale è l'app aperta come viewer mentre un agent (es. Claude Code) modifica il file.
- Export in PNG/SVG e copia negli appunti.
- L'Anteprima Markdown renderizza i blocchi Mermaid.
- Ricerche: ogni ticket research salva i risultati in `research/<name>.md` accanto alla mappa e li linka dal ticket.
- Prototipi: stanno in `prototypes/` accanto alla mappa, linkati dal ticket, e vanno inclusi nella spec finale.

## Decisions so far

- [Confronto stack: Swift+WKWebView, Tauri, Electron](issues/01-confronto-stack.md): solo Swift ha l'architettura documento nativa; tabbing, file association, watching e notarizzazione sono possibili in tutti e tre; Swift/Tauri usano WebKit di sistema (bundle minimo) contro circa 121 MB di Electron; tutti i renderer possono girare in webview (D2 WASM, PlantUML TeaVM); Excalidraw ha precedenti maturi in Swift+WKWebView ed Electron, non in Tauri.
- [Candidati per il nome dell'app](issues/04-candidati-nome.md): prima shortlist di nomi italiani (oblo, gesso, vetrino, schizzo, diagr), superata dalla scelta del nome.
- [Altri Formati candidati e loro renderer offline](issues/03-altri-formati-candidati.md): draw.io embeddabile offline come webapp Apache-2.0 (desktop ora GPL-3.0), Graphviz DOT/LikeC4/Nomnoml/WaveDrom/Vega-Lite/Pikchr con renderer JS/WASM permissivi, Structurizr solo Java, bpmn-js con watermark obbligatorio, tldraw con licenza proprietaria; selezione al grilling.
- [Rendering offline di PlantUML e D2](issues/02-rendering-offline-plantuml-d2.md): PlantUML gira offline come JS TeaVM ufficiale MIT (~5-7 MB, Graphviz via Viz.js WASM, ~8 ms/render in webview), come native-image GPL (142 MB) o su JVM jlink (~46 MB + jar, avvio ~0.6-1 s, processo lungo); Smetana evita `dot`; CheerpJ offline richiede licenza commerciale; D2 (MPL-2.0, senza Graphviz, TALA incluso dalla v0.9) come binario Go da 40 MB (20-70 ms/render) o WASM da 42 MB (~12 ms/render dopo ~330 ms di init).
- [Modello di salvataggio e ricarica](issues/05-salvataggio-ricarica.md): `Cmd+S` esplicito; Ricarica silenziosa e annullabile con evidenziazione delle righe cambiate; Conflitto via banner Ricarica/Mantieni le mie; viewer come Layout per file, senza modalità read-only; ultimo render valido su errore.
- [Palette comandi e chrome minimo](issues/06-palette-comandi-chrome.md): Palette comandi nella barra del titolo (`⌘K`, `>` per i comandi); titolo con pillola di stato, Layout a tre stati, pulsante Esporta e pallino errori; banner per Conflitto ed eliminazione; nessuna toolbar.
- [Scelta dello stack](issues/07-scelta-stack.md): Swift con AppKit `NSDocument`; una WKWebView per Documento con CodeMirror 6 e Anteprima (o Excalidraw upstream); renderer tutti in webview (PlantUML TeaVM, D2 WASM, Mermaid); frontend TypeScript + Vite via schema custom; macOS 26 minimo.
- [Formati inclusi nella v1](issues/08-formati-v1.md): Excalidraw, PlantUML, Mermaid, D2, Graphviz DOT, Markdown; Formato ricavato solo dall'estensione; Markdown con Anteprima testo o Mappa (Markmap) ricordata per file.
- [Opzioni di rendering configurabili per Formato](issues/10-opzioni-rendering-per-formato.md): Mermaid e D2 configurabili via API con precedenza opposta rispetto al Sorgente; PlantUML TeaVM solo `dark`/`maxSvgSize`, il resto iniettando righe nel Sorgente; DOT con il Sorgente sempre vincente; Excalidraw solo tema, griglia e modalità di vista; direzione quasi ovunque solo nel Sorgente.
- [Scelta del nome](issues/09-scelta-nome.md): Hydragram (cask `hydragram`), bundle id `io.github.mogui.hydragram`; Homebrew, `.app` e `.dev` liberi.
- [Pannello delle opzioni del Formato nel chrome](issues/11-pannello-opzioni-formato.md): cassetto laterale Opzioni di render (`⚙︎`, `⌥⌘O`); ciò che il Sorgente sa esprimere si scrive nel Sorgente in testa, il resto (tema Markdown, Anteprima testo/Mappa) è Solo Anteprima con `◐ n` nella pillola; export con le opzioni applicate.
- [Renderer dell'Anteprima testo Markdown](issues/12-renderer-anteprima-testo.md): `markdown-it` con GFM, note, callout GitHub e KaTeX; `highlight.js`; blocchi Mermaid/PlantUML/D2/DOT resi in linea con errore per blocco; HTML ripulito; scroll sincronizzato; link a Formati aperti come Documento.
- [Varianti di file Excalidraw](issues/13-varianti-excalidraw.md): `.excalidraw.svg`/`.excalidraw.png` aperti come Documento per estensione composta e salvati con la scena reincorporata; registrati solo `.excalidraw` e `.excalidrawlib`; `.excalidrawlib` importato in una Libreria globale.
- [Export per Formato](issues/14-export-per-formato.md): PNG/SVG per i diagrammi con pannello di salvataggio nativo, scala e sfondo trasparente; PDF A4 e rich text per l'Anteprima testo; "Incorpora scena" per Excalidraw; export disabilitato con Anteprima in errore.
- [Associazione delle estensioni](issues/16-associazione-estensioni.md): Hydragram predefinita per le estensioni di Excalidraw, PlantUML, Mermaid, D2 e `.gv`, alternativa per `.md`/`.markdown` e `.dot`; nessun avviso all'avvio, comando "Imposta Hydragram come app predefinita...".
- [Tema chiaro/scuro](issues/17-tema-chiaro-scuro.md): app e Anteprime seguono l'aspetto di macOS con override globale; ogni renderer ha la sua resa scura (PlantUML `dark`, Mermaid `dark` senza tema nel Sorgente, D2 `darkThemeID`, filtro per DOT ed Excalidraw); export con tema Chiaro di default.
- [Aggiornamento dell'app](issues/18-aggiornamento-app.md): aggiornamento solo via `brew upgrade --cask` dal tap `mogui/homebrew-tap`; release firmate e notarizzate da GitHub Action su tag; controllo giornaliero dell'ultima release GitHub con banner e comando da copiare.

## Not yet specified

## Out of scope

- Annotazioni, screenshot annotati, export per agent: feature secondarie dell'idea iniziale, escluse dalla v1.
- Markdown WYSIWYG: l'editing Markdown è sorgente più Anteprima.
- Autocompletamento e LSP per i Formati testuali.
- [Formati inclusi nella v1](issues/08-formati-v1.md) esclude draw.io (secondo Formato canvas pesante, offline non ufficiale), Marp e rese a slide del Markdown (strumento di presentazione), LikeC4, Nomnoml, WaveDrom, Vega-Lite, Pikchr, Svgbob, DBML, BPMN, Structurizr, tldraw (nicchia, licenza o renderer non embeddabile).
- `.excalidraw.md` di Obsidian, escluso da [Varianti di file Excalidraw](issues/13-varianti-excalidraw.md): è un file Markdown con la scena incorporata, si apre come Documento Markdown.
- [CLI hydragram](issues/15-cli-hydragram.md): nessun comando da terminale; `open FILE` e `open -a Hydragram FILE` coprono l'apertura da terminale e da agent.
- Estensione Quick Look e miniature in Finder, escluse da [Associazione delle estensioni](issues/16-associazione-estensioni.md): componente in più oltre all'app.
- Distribuzione su Mac App Store: la sandbox ostacola File recenti e renderer esterni.
