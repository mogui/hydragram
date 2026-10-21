Type: research
Status: resolved
Blocked by: -
Map: [Diagram Editor](../map.md)

# Altri Formati candidati e loro renderer offline

## Question

Oltre a Excalidraw, PlantUML, Mermaid, D2 e Markdown, quali altri Formati valgono la valutazione per la v1 (draw.io, Graphviz DOT, Structurizr DSL, Nomnoml, WaveDrom, BPMN, Vega-Lite, ...), e per ciascuno: Formato testuale o canvas, esistenza di un renderer/editor embeddabile offline, licenza, diffusione e uso da parte di agent LLM?

## Answer

- draw.io: Formato canvas, `.drawio` XML non compresso (piu' `.drawio.svg`/`.drawio.png`). Il core `jgraph/drawio` e' Apache-2.0 e gira come webapp statica locale in iframe via embed mode (`embed=1&proto=json`, eventi `init`/`load`/`save`/`autosave`/`export`). La doc ufficiale dichiara il supporto solo su embed.diagrams.net, ma vscode-drawio usa una copia offline di default. `drawio-desktop` e' passato a GPL-3.0 il 2026-09-23. Il README del core si definisce "test version" e indica una versione production a pagamento. MCP e plugin ufficiali per agent: XML ~5x piu' token di Mermaid.
- Graphviz DOT: Formato testuale (`.dot`/`.gv`), renderer WASM maturi (`@viz-js/viz` MIT, `@hpcc-js/wasm-graphviz` Apache-2.0). Graphviz stesso e' EPL-2.0.
- Structurizr DSL: Formato testuale (`workspace.dsl`), solo tooling Java (nessun renderer JS/WASM). Esporta in PlantUML/Mermaid.
- LikeC4: alternativa C4 in TypeScript (MIT, `.c4`/`.likec4`), layout via Graphviz WASM, server MCP.
- Nomnoml (MIT) e WaveDrom (MIT, `.json5`): JS puro e leggero, nicchia (UML semplice, timing digitali), nessuna estensione ufficiale per Nomnoml.
- BPMN (bpmn-js): Formato canvas `.bpmn`, Viewer/Modeler JS, licenza MIT con watermark bpmn.io obbligatorio. Il layout richiede il DI (`bpmn-auto-layout` lo genera).
- Vega-Lite: JSON (`.vl.json`), `vega-embed` BSD-3, per grafici di dati e non per diagrammi. Ha benchmark accademici di generazione LLM.
- Altri: Pikchr (0BSD, C + WASM), Svgbob (Apache-2.0, Rust), DBML (parser Apache-2.0), Markmap (MIT, usa `.md`), tldraw (canvas, licenza proprietaria con License Key: vietato in produzione senza).
- Fonti primarie con misure sull'uso da parte di agent LLM esistono solo per draw.io (doc ufficiale) e Vega-Lite (paper). Per gli altri Formati mancano.

Dettagli: [altri-formati-candidati.md](../research/altri-formati-candidati.md)
