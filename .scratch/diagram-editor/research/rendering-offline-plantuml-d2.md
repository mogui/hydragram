# Rendering offline di PlantUML e D2 in un'app macOS

Ticket: `issues/02-rendering-offline-plantuml-d2.md`. Data: 2026-10-21. Versioni esaminate: PlantUML v1.2026.9, `@plantuml/core` 1.2026.9, D2 v0.9.0, `@d2lang/d2` 0.1.34.

Il documento riporta fatti e trade-off. La scelta dello stack resta aperta.

## Metodo delle misure

- Macchina: Apple M3 Pro, macOS 26 (Darwin 25.6.0), arm64.
- Diagrammi piccoli: sequence a 4 messaggi, class diagram a 4 classi e 4 relazioni (con Graphviz `dot` di Homebrew e con `!pragma layout smetana`), D2 a 4 nodi e 4 archi.
- "Cold" = processo nuovo per ogni render (`/usr/bin/time -p`). "Warm" = mediana di 14 render nello stesso processo, dopo il primo.
- PlantUML warm via `-pipe -pipedelimitor` su un processo lungo; JS PlantUML in Chrome headless; d2.js in Node 26.
- I numeri danno l'ordine di grandezza, non sono un benchmark rigoroso. Diagrammi grandi costano di piu'.

## PlantUML

### Fatti di base

- Graphviz serve solo per Usecase, Class, Object, Component, Deployment, State e Activity legacy: "For all other diagrams, GraphViz is not needed nor used." [plantuml.com/graphviz-dot](https://plantuml.com/graphviz-dot)
- Dalla 1.2021.5 il motore Java Smetana (`!pragma layout smetana`) permette di "experimentally use PlantUML without installing Graphviz". [plantuml.com/graphviz-dot](https://plantuml.com/graphviz-dot)
- La versione corrente e' v1.2026.9, distribuita in varianti di licenza GPLv3, GPLv2, LGPLv3, Apache 2.0, BSD-3, EPL 2.0 e MIT. Ditaa e' solo nelle varianti GPL/LGPL, Jcckit e Sudoku solo GPL, ELK solo EPL. Le varianti ridotte "remain fully equipped to generate all UML diagrams". [plantuml.com/download](https://plantuml.com/download)
- Dimensioni degli asset della release v1.2026.9 (da `gh release view`): `plantuml-1.2026.9.jar` (GPL) 30.0 MB, `plantuml-mit-1.2026.9.jar` 17.9 MB, `plantuml-mit-light-1.2026.9.jar` 8.1 MB, `native-plantuml-macos-arm64-1.2026.9.zip` 55.1 MB, `js-plantuml-1.2026.9.zip` 31.8 MB. [github.com/plantuml/plantuml/releases/tag/v1.2026.9](https://github.com/plantuml/plantuml/releases/tag/v1.2026.9)
- La variante "mit-light" toglie la stdlib (`**/*.spm`) e i dati emoji (`net/sourceforge/plantuml/emoji/data/**`). [license-variants/plantuml-mit-light/build.gradle.kts](https://github.com/plantuml/plantuml/blob/master/license-variants/plantuml-mit-light/build.gradle.kts)
- Graphviz e' rilasciato sotto Eclipse Public License 2.0. [graphviz.org/license](https://graphviz.org/license/)

### Opzione A: JVM con JRE minimale (jlink)

- `jlink` "links a set of modules, along with their transitive dependences, to create a custom runtime image". [docs.oracle.com jlink](https://docs.oracle.com/en/java/javase/21/docs/specs/man/jlink.html)
- `jdeps --print-module-deps` sul jar GPL restituisce `java.base,java.desktop,java.logging,java.prefs,java.scripting,jdk.unsupported`; sul jar MIT gli stessi moduli tranne `jdk.unsupported` (misura locale).
- JRE creato con `jlink` (JDK 27, quei 6 moduli, `--strip-debug --no-man-pages --no-header-files --compress=zip-9`): 46 MB su disco, circa 30 MB zippato (misura locale). Da sommare al jar (8-30 MB secondo la variante).
- Latenza (misura locale):
  - cold, processo per render: circa 0.85-1.0 s (JDK completo), con primo avvio assoluto del JRE jlink a 4.8 s;
  - processo lungo via `-pipe`: primo render circa 630-750 ms, poi mediana 2.8 ms (sequence), 4.0-4.8 ms (class con Smetana), 21.7 ms (class con `dot` esterno, che PlantUML lancia come processo a ogni render).
- Graphviz: serve `dot` per i 7 tipi elencati sopra, a meno di Smetana. Il `dot` di Homebrew dipende da circa 45 formule (cairo, pango, glib, librsvg, ...): `brew deps graphviz`. Includerlo nel bundle vuol dire portarsi dietro le sue dylib (misura locale).
- Licenza: scegliendo il jar MIT o Apache si evita il GPL del jar standard.

### Opzione B: GraalVM native-image

- Native Image compila "Java code ahead-of-time to a binary", "Starts in milliseconds" e richiede che il bytecode raggiungibile sia noto a build time ("closed world assumption"). [graalvm.org native-image](https://www.graalvm.org/latest/reference-manual/native-image/)
- PlantUML ha un sottoprogetto ufficiale `plantuml-natif` che produce un binario headless (`-Djava.awt.headless=true`) dallo stesso codice di `plantuml.jar`. Non applica il preprocessing di licenza, quindi il codice e' quello del jar principale (GPL). [plantuml-natif/build.gradle.kts](https://github.com/plantuml/plantuml/blob/master/plantuml-natif/build.gradle.kts), [docs/BUILDING.md](https://github.com/plantuml/plantuml/blob/master/docs/BUILDING.md)
- La CI pubblica binari nativi per Windows, Linux e macOS arm64, costruiti con GraalVM/Liberica NIK 21. Lo smoke test CI e' un solo sequence in ASCII. [.github/workflows/native-image-release.yml](https://github.com/plantuml/plantuml/blob/master/.github/workflows/native-image-release.yml)
- Binario macOS arm64 v1.2026.9: un solo Mach-O da 142 MB (55 MB zippato), linkato solo a framework di sistema (Cocoa, JavaRuntimeSupport, Metal, ...) e a `libc++`/`libz`/`libSystem` (misura locale con `otool -L`).
- Latenza (misura locale): cold circa 0.26-0.34 s per render (primo lancio in assoluto 2-3 s, verifica Gatekeeper). Processo lungo via `-pipe`: primo render circa 340 ms, poi mediana 0.5 ms (sequence), 0.7 ms (class con Smetana), 16 ms (class con `dot` esterno). SVG e PNG funzionano; l'SVG e' identico byte per byte a quello della JVM sugli stessi input.
- Graphviz: stesso discorso della JVM (`dot` esterno oppure Smetana).
- Licenza: il binario ufficiale e' GPL. Per un binario MIT bisognerebbe compilare native-image a partire dalla variante MIT; il repository non ha un task per farlo (nessuna fonte trovata).
- Esiste anche un build sperimentale TeaVM verso C (`src/teavm-c`): binario nativo senza JVM, layout solo Smetana, oggi supporta "mindmap diagrams only". [src/teavm-c/README.md](https://github.com/plantuml/plantuml/blob/master/src/teavm-c/README.md)

### Opzione C: PlantUML in JavaScript/WASM con TeaVM (ufficiale)

- Il repository ufficiale compila `PlantUMLBrowser` con TeaVM in un singolo `plantuml.js`. Accanto vanno `viz-global.js` (Viz.js, Graphviz in WASM), `themes.js`, `emoji.js`, `openiconic.js` e i bundle stdlib `<lib>.min.js`. [src/main/teavm/README.md](https://github.com/plantuml/plantuml/blob/master/src/main/teavm/README.md)
- Pubblicato su npm come `@plantuml/core`, costruito dalla variante MIT: "Versions >= 1.2026.6 are MIT-licensed; earlier versions are GPL-3.0-or-later". Rispetto al GPL manca solo il diagramma Sudoku. [PUBLISHING_NPM.md](https://github.com/plantuml/plantuml/blob/master/PUBLISHING_NPM.md), README del pacchetto `@plantuml/core` 1.2026.9
- Dimensioni: `plantuml.js` 3.4 MB, `viz-global.js` 1.4 MB, `themes.js` 0.3 MB, `emoji.js` 1.9 MB. Il pacchetto npm pesa 7.2 MB scompattato (dal registry npm). I bundle sprite opzionali (IBM, AWS, material, ...) aggiungono circa 95 MB e non sono inclusi; lo zip `js-plantuml` completo scompattato pesa 104 MB. [PUBLISHING_NPM.md](https://github.com/plantuml/plantuml/blob/master/PUBLISHING_NPM.md), misura locale
- Graphviz: non serve un binario. Il layout DOT gira dentro Viz.js (WASM), che va caricato prima del motore: "viz-global.js (the Graphviz layout engine) must be loaded". Viz.js e' MIT, Graphviz al suo interno e' EPL 2.0. README di `@plantuml/core`, [github.com/mdaines/viz-js](https://github.com/mdaines/viz-js), [graphviz.org/license](https://graphviz.org/license/)
- API: `render(lines, targetId)` e `renderToString(lines, onSuccess, onError, options)`, asincrone, con `dark` e `maxSvgSize`. `!include` locali richiedono un callback `PLANTUML_FILE_LOADER`; la stdlib si carica da `PLANTUML_STDLIB_BASE` o `PLANTUML_STDLIB_LOADER`, quindi offline va inclusa nell'app. README di `@plantuml/core`
- Ambiente: richiede un DOM. In Node fallisce con `ReferenceError: window is not defined` (misura locale), quindi va eseguito in una webview (WKWebView) o in un browser.
- Latenza in Chrome headless (misura locale): caricamento del modulo 129 ms, primo render 20-78 ms, poi mediana 7.0 ms (sequence), 7.7 ms (class con Viz.js), 8.2 ms (class con Smetana).
- Esiste anche un build TeaVM in Wasm GC (`plantuml.wasm` e runtime, circa 5 MB in piu'), descritto come "experimental". Richiede Safari 18.2+, Chrome 119+ o Firefox 120+ ed espone la stessa API (`plantuml-wasm.js`). [src/main/teavm/README.md](https://github.com/plantuml/plantuml/blob/master/src/main/teavm/README.md), [PUBLISHING_NPM.md](https://github.com/plantuml/plantuml/blob/master/PUBLISHING_NPM.md). Il pacchetto npm 1.2026.9 scaricato non contiene i file `.wasm` (23 file, misura locale).

### Opzione D: PlantUML con CheerpJ

- `plantuml/plantuml.js` ("PlantUML that runs completely on javascript without needing java/servers", licenza MIT) compila un `plantuml-wasm.jar` con CheerpJ 2.3 (`cheerpjfy.py` in `compile.sh`). L'ultimo push e' del 2023-04-03. [github.com/plantuml/plantuml.js](https://github.com/plantuml/plantuml.js), [compile.sh](https://github.com/plantuml/plantuml.js/blob/main/compile.sh)
- La CheerpJ Community License e' gratuita per progetti personali, FOSS e valutazione, ma copre solo l'uso dal dominio `cjrtnc.leaningtech.com`: "If you wish to self-host CheerpJ, you will need a Commercial License". [cheerpj.com/docs/licensing](https://cheerpj.com/docs/licensing)
- Per un'app offline il runtime va self-hosted, quindi serve una licenza commerciale. Il progetto risulta superato dal build TeaVM ufficiale.

## D2

### Fatti di base

- Licenza MPL-2.0 (`LICENSE.txt` del repository). Ultima release v0.9.0 (2026-09-07). [github.com/terrastruct/d2](https://github.com/terrastruct/d2)
- Motori di layout: dagre (default), ELK, TALA. [d2lang.com/tour/layouts](https://d2lang.com/tour/layouts/)
- Dalla v0.8.2 dagre ed ELK sono implementazioni Go native (`d2lang/dagro`, `d2lang/elk-go`) e non piu' JS incorporato: "Dagre is 7-9x faster", "ELK is 40-53x faster". [changelog v0.8.2](https://github.com/terrastruct/d2/blob/master/ci/release/changelogs/v0.8.2.md), [go.mod](https://github.com/terrastruct/d2/blob/master/go.mod)
- Dalla v0.9.0 "TALA is now open source and bundled with D2, including the JavaScript/WASM package ... No separate plugin installation or license key is required". Il README storico di TALA lo descrive ancora come motore a pagamento con watermark senza licenza; quella descrizione vale per le versioni precedenti alla v0.9.0. [changelog v0.9.0](https://github.com/terrastruct/d2/blob/master/ci/release/changelogs/v0.9.0.md), [github.com/terrastruct/TALA](https://github.com/terrastruct/TALA)
- Nessuna dipendenza da Graphviz: dagre e' "Based on Graphviz's DOT algorithm" ma reimplementato in Go. [d2lang.com/tour/layouts](https://d2lang.com/tour/layouts/), [go.mod](https://github.com/terrastruct/d2/blob/master/go.mod)
- Export: "PNG exports have no external dependencies. D2 renders them directly." Il PDF e' costruito dai PNG, SVG e' il default. [d2lang.com/tour/exports](https://d2lang.com/tour/exports/), [lib/png/png.go](https://github.com/terrastruct/d2/blob/master/lib/png/png.go)

### Opzione E: D2 come binario Go sidecar

- Release macOS v0.9.0: `d2-v0.9.0-macos-arm64.tar.gz` 17.1 MB, `macos-amd64` 18.3 MB. Il binario scompattato (Homebrew v0.9.0) pesa 40 MB. [github.com/terrastruct/d2/releases/tag/v0.9.0](https://github.com/terrastruct/d2/releases/tag/v0.9.0), misura locale
- Latenza cold, processo per render (misura locale): 20 ms dagre, 40 ms PNG, 70 ms ELK, 30 ms TALA. Il primo lancio in assoluto costa circa 110 ms.
- Nessun runtime aggiuntivo: un solo eseguibile.

### Opzione F: D2 in WASM (d2.js ufficiale)

- `@d2lang/d2` (nuovo nome; `@terrastruct/d2` resta come pacchetto di compatibilita') e' "a JavaScript wrapper around D2 ... through WebAssembly", gira in browser e in Node, e usa web worker per chiamare il WASM. API `compile` e `render` verso SVG, opzioni `layout: 'dagre' | 'elk' | 'tala'`, font personalizzabili, `themeID`/`darkThemeID`. [d2js/js/README.md](https://github.com/terrastruct/d2/blob/master/d2js/js/README.md)
- Dimensioni 0.1.34 (misura locale): `d2.wasm` 42 MB (Go WASM con `wasm_exec.js`); bundle browser `dist/browser/index.js` 11.5 MB; pacchetto npm 96 MB scompattato (registry npm), perche' contiene build node-esm, node-cjs e browser.
- Latenza in Node 26 (misura locale): inizializzazione piu' primo render 320-340 ms (dagre/ELK) e 570 ms (TALA); poi mediana 12 ms dagre, 12 ms ELK, 146 ms TALA.
- Licenza MPL-2.0 (pacchetto npm).

## Trade-off a confronto

| Opzione | Peso aggiunto al bundle | Primo render | Render a regime | Graphviz | Licenza |
|---|---|---|---|---|---|
| PlantUML JVM + JRE jlink | ~46 MB JRE + 8-30 MB jar | ~0.6-1 s (JVM) | 3-5 ms (Smetana), ~22 ms (`dot`) con processo lungo | `dot` esterno o Smetana | jar MIT/ASL/... o GPL; JRE GPLv2+CPE |
| PlantUML native-image | 142 MB (binario ufficiale) | ~0.26-0.34 s | <1 ms (Smetana), ~16 ms (`dot`) con processo lungo | `dot` esterno o Smetana | binario ufficiale GPL; MIT solo ricompilando |
| PlantUML TeaVM JS | ~5-7 MB (+ stdlib opzionale fino a ~95 MB) | ~130 ms caricamento + 20-80 ms | ~7-8 ms | No (Viz.js WASM incluso) | MIT (Viz.js MIT, Graphviz EPL 2.0) |
| PlantUML TeaVM Wasm GC | +~5 MB | n.m. | n.m. | No (Viz.js) | MIT; sperimentale, Safari 18.2+ |
| PlantUML CheerpJ | n.m. | n.m. | n.m. | n.m. | runtime self-hosted = licenza commerciale CheerpJ; progetto fermo al 2023 |
| D2 binario Go | 40 MB (17 MB compresso) | ~20-70 ms per processo | stesso (processo per render) | No | MPL-2.0 |
| D2 d2.js WASM | 42 MB `.wasm` (11.5 MB bundle browser) | ~330 ms | ~12 ms (dagre/ELK), ~146 ms (TALA) | No | MPL-2.0 |

n.m. = non misurato.

Il JRE incluso via jlink e' distribuito sotto GPLv2 con Classpath Exception (licenza di OpenJDK; fonte non consultata in questa sessione).

## Implicazioni per l'Anteprima live

- Tutte le opzioni restano sotto i 50 ms a regime su diagrammi piccoli, tranne TALA in WASM (~146 ms) e la prima esecuzione di JVM/native/WASM (centinaia di ms).
- PlantUML su JVM o native-image va tenuto come processo lungo (`-pipe -pipedelimitor`, oppure un server locale) per non pagare l'avvio a ogni battuta. D2 CLI e' abbastanza veloce da lanciarlo a ogni render.
- Con `dot` esterno PlantUML lancia un processo per render (~16-22 ms). Smetana o Viz.js evitano sia questo costo sia il bundling di Graphviz e delle sue dylib.
- Le opzioni JS/WASM richiedono una webview (WKWebView). Il build TeaVM di PlantUML richiede proprio un DOM. Con una webview gia' presente per Excalidraw e Mermaid, i due motori JS si aggiungono senza processi esterni.
- Le opzioni sidecar (binari JVM, native o Go) sono eseguibili extra da firmare nel bundle per la notarizzazione (requisito Apple non verificato in questa sessione su fonte primaria).
