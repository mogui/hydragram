Type: grilling
Status: resolved
Assignee: Niko Usai
Blocked by: 02, 03
Map: [Diagram Editor](../map.md)

# Formati inclusi nella v1

## Question

Quale elenco definitivo di Formati entra nella v1, con quali estensioni di file, alla luce del rendering offline e dei Formati candidati?

## Answer

| Formato | Tipo | Estensioni |
|---|---|---|
| Excalidraw | canvas | `.excalidraw` |
| PlantUML | testuale | `.puml`, `.plantuml`, `.pu` |
| Mermaid | testuale | `.mmd`, `.mermaid` |
| D2 | testuale | `.d2` |
| Graphviz DOT | testuale | `.dot`, `.gv` |
| Markdown | testuale | `.md`, `.markdown` |

- Il Formato si ricava solo dall'estensione; un'estensione non elencata non si apre.
- Graphviz DOT usa il Viz.js WASM già incluso con PlantUML TeaVM.
- Un Documento Markdown ha due Anteprime: Anteprima testo e Mappa (mappa mentale dei titoli, `markmap-lib` + `markmap-view`, MIT, in webview).
  - Si passa dall'una all'altra con un comando della Palette comandi; la scelta si ricorda per file; all'apertura vale l'Anteprima testo.
  - La Mappa è indipendente dal Layout e si aggiorna con la Ricarica.
- Fuori dalla v1: draw.io, Marp e rese a slide del Markdown, LikeC4, Nomnoml, WaveDrom, Vega-Lite, Pikchr, Svgbob, DBML, BPMN, Structurizr, tldraw.
