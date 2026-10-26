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
- [Scelta del nome](issues/09-scelta-nome.md): Hydragram (CLI e cask `hydragram`), bundle id `io.github.mogui.hydragram`; Homebrew, `.app` e `.dev` liberi.
- [Pannello delle opzioni del Formato nel chrome](issues/11-pannello-opzioni-formato.md): cassetto laterale Opzioni di render (`⚙︎`, `⌥⌘O`); ciò che il Sorgente sa esprimere si scrive nel Sorgente in testa, il resto (tema Markdown, Anteprima testo/Mappa) è Solo Anteprima con `◐ n` nella pillola; export con le opzioni applicate.

## Not yet specified

- Varianti di file Excalidraw (`.excalidraw.svg` / `.excalidraw.png` con la scena incorporata, librerie di elementi).
- Dettagli dell'export per Formato (es. PDF per Markdown, export della Mappa).
- Blocchi PlantUML, D2 e Graphviz DOT dentro l'Anteprima Markdown.
- CLI per aprire file da terminale o da un agent.
- Conflitti di associazione con altri handler già registrati per le stesse estensioni (es. `.md`).
- Tema chiaro/scuro dell'app (ne dipende la modalità scura di PlantUML ed Excalidraw) e meccanismo di aggiornamento dell'app.

## Out of scope

- Annotazioni, screenshot annotati, export per agent: feature secondarie dell'idea iniziale, escluse dalla v1.
- Markdown WYSIWYG: l'editing Markdown è sorgente più Anteprima.
- Autocompletamento e LSP per i Formati testuali.
- [Formati inclusi nella v1](issues/08-formati-v1.md) esclude draw.io (secondo Formato canvas pesante, offline non ufficiale), Marp e rese a slide del Markdown (strumento di presentazione), LikeC4, Nomnoml, WaveDrom, Vega-Lite, Pikchr, Svgbob, DBML, BPMN, Structurizr, tldraw (nicchia, licenza o renderer non embeddabile).
- Distribuzione su Mac App Store: la sandbox ostacola File recenti e renderer esterni.
