# Altri Formati candidati e loro renderer offline

Ticket: `issues/03-altri-formati-candidati.md`. Data della ricerca: 2026-10-21.
Esclusi (gia' scelti): Excalidraw, PlantUML, Mermaid, D2, Markdown.
Questo documento non seleziona i Formati: la scelta spetta a un ticket di grilling successivo.

Metrica di diffusione: stelle GitHub lette via `gh api repos/<owner>/<repo>` il 2026-10-21 (indicatore grezzo, non misura d'uso).
Uso da parte di agent LLM: indicato con fonte quando esiste (benchmark, tooling ufficiale per agent); dove manca una fonte primaria e' scritto esplicitamente.

## Tabella comparativa

| Formato | Tipo | Estensioni | Renderer/editor embeddabile offline | Licenza renderer | Diffusione (stelle) | Agent LLM |
|---|---|---|---|---|---|---|
| draw.io | canvas (sorgente XML) | `.drawio`, `.drawio.svg`, `.drawio.png` | webapp statica JS (editor completo) in iframe, postMessage | Apache-2.0 (core); GPL-3.0 (desktop dal 2026-09-23); stencil con restrizioni | 8.9k core, 63.6k desktop | MCP e plugin ufficiali; XML costoso in token |
| Graphviz DOT | testuale | `.dot`, `.gv` | WASM: `@viz-js/viz`, `@hpcc-js/wasm-graphviz`; nativo C | EPL-2.0 (Graphviz); MIT / Apache-2.0 (wrapper) | 4.4k viz-js | nessuna fonte primaria misurata |
| Structurizr DSL | testuale | `workspace.dsl` | solo Java (Structurizr `local`, Docker); nessun renderer JS/WASM | Apache-2.0 | 0.5k | nessuna fonte primaria |
| LikeC4 | testuale | `.c4`, `.likec4`, `.like-c4` | JS/TS + Graphviz WASM | MIT | 5.9k | server MCP pubblicato |
| Nomnoml | testuale | nessuna ufficiale | JS puro (`nomnoml.renderSvg`), unica dipendenza `graphre` | MIT | 2.8k | nessuna fonte primaria |
| WaveDrom | testuale (WaveJSON) | `.json5` (CLI) | JS puro | MIT | 3.5k | nessuna fonte primaria |
| BPMN 2.0 (bpmn-js) | canvas (sorgente XML) | `.bpmn` | JS: Viewer e Modeler nel browser | MIT + clausola watermark bpmn.io obbligatorio | 9.7k | nessuna fonte primaria; XML con DI (coordinate) |
| Vega-Lite | testuale (JSON) | `.vl.json` (convenzione) | JS (`vega-embed`) | BSD-3-Clause | 5.5k | benchmark accademici NL2VIS |
| Pikchr | testuale | nessuna ufficiale | C singolo file; build WASM nel repo Fossil | 0BSD | n/d (Fossil) | nessuna fonte primaria |
| Svgbob | testuale (ASCII art) | nessuna ufficiale | Rust (crate), demo web | Apache-2.0 | 4.2k | nessuna fonte primaria |
| DBML | testuale | `.dbml` | parser JS `@dbml/core`; renderer SVG di terze parti | Apache-2.0 (parser); renderer senza licenza dichiarata | 3.7k | nessuna fonte primaria |
| Markmap | testuale (Markdown) | `.md` | JS (`markmap-lib`, `markmap-view`) | MIT | 13.2k | nessuna fonte primaria |
| tldraw | canvas | `.tldr`, `.tldr.json`, `.tldraw` | SDK React | licenza proprietaria tldraw: vietato in produzione senza License Key | 51.0k | nessuna fonte primaria |

## draw.io (diagrams.net)

- Formato canvas: si edita sul disegno; il file `.drawio` e' "an uncompressed file using the XML format, but with our file extension name"; i formati nativi includono anche `.png` e `.svg` con i dati del diagramma incorporati. [drawio.com/doc/faq/save-file-formats](https://www.drawio.com/doc/faq/save-file-formats)
- Licenza del core `jgraph/drawio`: Apache License 2.0. Icon set, stencil e template hanno un termine aggiuntivo: non usabili in prodotti Atlassian o del marketplace Atlassian; la restrizione non si applica all'output dei diagrammi. Le librerie JS di terze parti sono compatibili con Apache 2.0 (nessuna GPL/AGPL). [jgraph/drawio README](https://github.com/jgraph/drawio/blob/dev/README.md), [LICENSE](https://github.com/jgraph/drawio/blob/dev/LICENSE)
- Il README del core dichiara: "This repository is a test version of draw.io, for evaluating draw.io and trying it out. A paid production version is available for production deployments." Il codice resta Apache-2.0. Il marchio "draw.io" e' registrato e non usabile senza permesso. Il progetto non accetta pull request. [jgraph/drawio README](https://github.com/jgraph/drawio/blob/dev/README.md)
- Build desktop `jgraph/drawio-desktop`: app Electron che incapsula il core come submodule git; licenza cambiata in GPL v3 con il commit "Changes licensing to GPL v3" del 2026-09-23 (prima Apache-2.0 dal 2017). [drawio-desktop README](https://github.com/jgraph/drawio-desktop/blob/dev/README.md), [storia di LICENSE](https://github.com/jgraph/drawio-desktop/commits/dev/LICENSE)
- Il desktop carica il core da file locali (`mainWindow.loadURL` su `${codeDir}/index.html`, export via `file://${codeDir}/export3.html`); e' "designed to be completely isolated from the Internet, apart from the update process"; una CSP vieta JS remoto. [drawio-desktop src/main/electron.js](https://github.com/jgraph/drawio-desktop/blob/dev/src/main/electron.js), [README](https://github.com/jgraph/drawio-desktop/blob/dev/README.md)
- Embed mode: `embed=1` abilita la comunicazione `postMessage`, `proto=json` il protocollo JSON. Flusso: l'editor invia `init`, l'host risponde con `{action: 'load', xml}`; eventi `save`, `exit`, `autosave` (anche con patch differenziali), azione `export` che restituisce data URI `svg`/`png`/`xml`. Accetta anche import Mermaid e CSV via `descriptor`. La pagina dichiara che la modalita' "is only supported on https://embed.diagrams.net". [drawio.com/doc/faq/embed-mode](https://www.drawio.com/doc/faq/embed-mode)
- Nonostante quella dichiarazione di supporto, l'embed su copia locale funziona nella pratica: l'estensione VS Code `hediet/vscode-drawio` (9.5k stelle, GPL-3.0) "Uses an offline version of Draw.io by default". Il walkthrough ufficiale indica che i dati passano "entirely client-side between windows" e che il server puo' essere self-hosted via Docker (`jgraph/docker-drawio`, GPL-3.0). [vscode-drawio README](https://github.com/hediet/vscode-drawio), [drawio.com embedding walkthrough](https://www.drawio.com/docs/tutorials/embedding-walkthrough/)
- Agent LLM: esiste un server MCP ufficiale (`jgraph/drawio-mcp`, Apache-2.0, 5.7k stelle) con plugin per Claude Code, Codex CLI, Copilot che generano file `.drawio`. La documentazione ufficiale misura su Claude: Mermaid ~1.500 token e 10-20 s, draw.io XML ~7.500 token e 35-60 s; XML consigliato per diagrammi a box e connettori fino a ~30 forme, layout calcolato dall'LLM forma per forma. [jgraph/drawio-mcp](https://github.com/jgraph/drawio-mcp), [drawio.com AI prompts](https://www.drawio.com/docs/manual/generate/ai-assistants/prompts/)

## Graphviz DOT

- Formato testuale; estensioni `.dot` e `.gv` entrambe usate nella documentazione ufficiale, senza raccomandazione esplicita. [graphviz.org/faq](https://graphviz.org/faq/)
- Licenza Graphviz: Eclipse Public License 2.0. [graphviz.org/license](https://graphviz.org/license/)
- Renderer WASM: Viz.js (`@viz-js/viz`, MIT, 4.4k stelle) compila Graphviz con Emscripten; include anche `@viz-js/lang-dot` per CodeMirror. [mdaines/viz-js](https://github.com/mdaines/viz-js). Alternativa `@hpcc-js/wasm-graphviz` (Apache-2.0, Graphviz v16.1.0). [hpcc-systems/hpcc-js-wasm](https://github.com/hpcc-systems/hpcc-js-wasm). Il binario WASM incorpora codice Graphviz, quindi si applica anche EPL-2.0.
- Graphviz e' anche dipendenza di layout di altri candidati (LikeC4 usa `@hpcc-js/wasm-graphviz`). [likec4 package.json](https://github.com/likec4/likec4/blob/main/packages/likec4/package.json)
- Agent LLM: nessuna fonte primaria con misure trovata.

## Structurizr DSL

- Formato testuale per il C4 model; file `workspace.dsl` (o `workspace.json`). Esporta in PlantUML, C4-PlantUML, Mermaid, WebSequenceDiagrams, sito statico, PNG/SVG. [docs.structurizr.com/dsl](https://docs.structurizr.com/dsl), [docs.structurizr.com/local](https://docs.structurizr.com/local)
- Renderer: solo tooling Java (`structurizr/structurizr`, Apache-2.0, linguaggio Java); `local` e' "equivalent to the previous Structurizr Lite tooling" (Lite e' archiviato), accesso solo da `localhost`, aggiornamento al refresh del browser. Nessun renderer JS/WASM nel repo (ricerca codice "wasm": 0 risultati). [structurizr/structurizr](https://github.com/structurizr/structurizr), [docs.structurizr.com/local](https://docs.structurizr.com/local)
- Embed offline richiede di includere una JVM oppure di convertire in PlantUML/Mermaid tramite l'export.
- Agent LLM: nessuna fonte primaria.

## LikeC4

- Formato testuale "inspired by C4 Model and Structurizr DSL" con notazione personalizzabile; estensioni `.c4`, `.likec4`, `.like-c4`. [likec4 README](https://github.com/likec4/likec4), [packages/vscode/package.json](https://github.com/likec4/likec4/blob/main/packages/vscode/package.json)
- Toolchain TypeScript (MIT), layout via Graphviz WASM; playground web. [likec4 package.json](https://github.com/likec4/likec4/blob/main/packages/likec4/package.json)
- Agent LLM: il README espone un server MCP (badge MCP Toplist). [likec4 README](https://github.com/likec4/likec4)

## Nomnoml

- Formato testuale per diagrammi UML; libreria JS con `renderSvg(src)`, unica dipendenza `graphre`. Licenza MIT (npm 1.7.0). Nessuna estensione file ufficiale nel README. [skanaar/nomnoml](https://github.com/skanaar/nomnoml)
- Agent LLM: nessuna fonte primaria.

## WaveDrom

- Formato testuale per timing diagram digitali: WaveJSON (applicazione di JSON), sorgenti `.json5` nella CLI; engine JS/HTML5/SVG. MIT (npm 3.7.0). [wavedrom/wavedrom](https://github.com/wavedrom/wavedrom)
- Nicchia HW/IC. Agent LLM: nessuna fonte primaria.

## BPMN 2.0 (bpmn-js)

- "View and edit BPMN 2.0 diagrams in the browser": Viewer e Modeler JS; file XML `.bpmn`. Formato canvas. [bpmn-io/bpmn-js](https://github.com/bpmn-io/bpmn-js)
- Licenza: testo MIT con clausola aggiuntiva: il watermark bpmn.io "MUST NOT be removed or changed" e deve restare "fully visible and not visually overlapped". [bpmn-js LICENSE](https://github.com/bpmn-io/bpmn-js/blob/develop/LICENSE)
- La resa richiede il Diagram Interchange (coordinate); `bpmn-auto-layout` (MIT) genera il DI mancante da XML. Rilevante per file scritti da agent. [bpmn-io/bpmn-auto-layout](https://github.com/bpmn-io/bpmn-auto-layout)
- Agent LLM: nessuna fonte primaria.

## Vega-Lite

- Grammatica JSON di alto livello che genera spec Vega; licenza BSD-3-Clause; embed via `vega-embed` (BSD-3-Clause). Esempi ufficiali con suffisso `.vl.json`. E' un formato per grafici di dati, non diagrammi a box e frecce. [vega/vega-lite](https://github.com/vega/vega-lite), [examples/specs](https://github.com/vega/vega-lite/tree/main/examples/specs)
- Agent LLM: esistono valutazioni accademiche di LLM che generano spec Vega-Lite (es. "Visualization Generation with Large Language Models: An Evaluation", arXiv 2401.11255, su nvBench). [arxiv.org/abs/2401.11255](https://arxiv.org/abs/2401.11255)

## Altri formati notevoli

- Pikchr: linguaggio PIC-like pensato per blocchi fenced in Markdown; singolo file C89 `pikchr.c`; licenza 0BSD. [pikchr.org](https://pikchr.org/home/doc/trunk/homepage.md). Build WASM/JS mantenuta nel repo Fossil (`extsrc/pikchr.wasm`). [fossil-scm.org](https://www3.fossil-scm.org/home/finfo/extsrc/pikchr.wasm)
- Svgbob: ASCII art -> SVG, crate Rust, Apache-2.0, usato da google/comprehensive-rust e asciidoctor. [ivanceras/svgbob](https://github.com/ivanceras/svgbob)
- DBML: linguaggio per schemi database; `holistics/dbml` Apache-2.0 (parser). Renderer SVG `@softwaretechnik/dbml-renderer` senza licenza SPDX dichiarata su GitHub. [holistics/dbml](https://github.com/holistics/dbml), [dbml-renderer](https://github.com/softwaretechnik-berlin/dbml-renderer)
- Markmap: Markdown -> mappa mentale, MIT, 13.2k stelle. Usa `.md` come sorgente, quindi l'estensione si sovrappone al Formato Markdown. [markmap/markmap](https://github.com/markmap/markmap)
- tldraw: canvas alternativo a Excalidraw (`.tldr`); licenza proprietaria che vieta l'uso in "Production Environments" senza License Key e include enforcement tecnico, watermark e possibile invio di dati d'uso. [tldraw LICENSE.md](https://github.com/tldraw/tldraw/blob/main/LICENSE.md), [vscode extension package.json](https://github.com/tldraw/tldraw/blob/main/apps/vscode/extension/package.json)
- Pintora (MIT, 1.3k) e mingrammer/diagrams (MIT, 42.8k, Python: genera tramite Graphviz, richiede un interprete Python) sono altri diagrams-as-code. [hikerpig/pintora](https://github.com/hikerpig/pintora), [mingrammer/diagrams](https://github.com/mingrammer/diagrams)
- Riferimento d'insieme: Kroki (MIT) supporta BlockDiag, BPMN, Bytefield, C4 con PlantUML, D2, DBML, Ditaa, Erd, Excalidraw, GoAT, GraphViz, Mermaid, Nomnoml, Pikchr, PlantUML, Structurizr, Svgbob, Symbolator, TikZ, UMlet, Vega, Vega-Lite, WaveDrom, WireViz. E' un server, non un renderer embeddabile. [kroki.io](https://kroki.io/), [yuzutech/kroki](https://github.com/yuzutech/kroki)

## Implicazioni per la licenza dell'app

L'app e' distribuita come GitHub release notarizzata (map.md).
- Includere il core draw.io (Apache-2.0) e' compatibile con qualsiasi licenza dell'app. Riusare codice di `drawio-desktop` (GPL-3.0 dal 2026-09-23) imporrebbe la GPL.
- bpmn-js impone il watermark visibile.
- tldraw richiede una License Key commerciale o di prova per la distribuzione.
- Graphviz WASM porta obblighi EPL-2.0 sul codice Graphviz incluso.
