# Opzioni di rendering configurabili per Formato

Ticket: `issues/10-opzioni-rendering-per-formato.md`. Data della ricerca: 2026-10-26.
Renderer da [Scelta dello stack](../issues/07-scelta-stack.md) e [Formati inclusi nella v1](../issues/08-formati-v1.md).

Versioni lette (pacchetti npm scaricati con `npm pack` il 2026-10-26, sorgenti su GitHub agli SHA indicati):

| Formato | Pacchetto | Versione | Sorgente letto |
|---|---|---|---|
| PlantUML | `@plantuml/core` | 1.2026.9 | `plantuml/plantuml` @ `c42be2dc` |
| Mermaid | `mermaid` | 12.2.0 | `mermaid-js/mermaid` @ `f61bea59` (develop) |
| D2 | `@d2lang/d2` | 0.1.34 | `terrastruct/d2` @ `6a7b4837` |
| Graphviz DOT | `@viz-js/viz` | 3.31.0 (Graphviz 16.1.0) | `mdaines/viz-js` @ `v3` |
| Excalidraw | `@excalidraw/excalidraw` | 0.18.1 | bundle `dist/prod`, tipi `dist/types` |
| Markdown (Mappa) | `markmap-lib`, `markmap-view` | 0.18.12 | bundle `dist`, tipi `dist` |

Legenda della colonna "Dall'esterno":

- **API**: opzione passata al renderer via JS/WASM, il Sorgente resta intatto.
- **Iniezione**: righe aggiunte al testo passato al renderer (in memoria), il file su disco non cambia.
- **CSS**: regole applicate dall'app all'SVG/HTML prodotto.
- **No**: esiste solo come sintassi nel Sorgente.

## PlantUML (`@plantuml/core`, build TeaVM)

API verificata sul sorgente Java (`PlantUMLBrowser.java`) e sul README del pacchetto: `render(lines, targetId, options)` e `renderToString(lines, onSuccess, onError, options)`. L'oggetto `options` legge solo due campi: `dark` (`opts.dark === true`) e `maxSvgSize` (default 8192, `0` disattiva). [PlantUMLBrowser.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/teavm/js/browser/PlantUMLBrowser.java), README di `@plantuml/core` 1.2026.9

- Nessun equivalente delle opzioni CLI Java (`-theme`, `-config`, `-S`): `PSystemBuilderJs.createDiagram(lines)` parte da `Defines.createEmpty()` e dalle sole righe ricevute. [PSystemBuilderJs.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/teavm/js/PSystemBuilderJs.java)
- Tutto il resto (tema, direzione, font, spaziature, motore di layout) si applica dall'esterno solo per iniezione di righe dopo la riga `@startuml`.
- Precedenza: il preprocessore esegue le righe in ordine. `!theme` inserisce il corpo del tema nel punto in cui compare (`TContext.executeTheme` esegue le righe del tema inline) e `SkinParam.setParam` fa `params.put`, quindi vince l'ultima dichiarazione. Righe iniettate in testa perdono contro le direttive del Sorgente e sovrascrivono solo ciò che il Sorgente non imposta. [TContext.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/tim/TContext.java), [SkinParam.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/skin/SkinParam.java)
- Le righe iniettate spostano i numeri di riga degli errori: vanno compensati prima di mostrarli nel Sorgente.

| Opzione | Valori | Dall'esterno | Precedenza con il Sorgente | Fonte |
|---|---|---|---|---|
| Modalità scura | `dark: true/false` | Sì, API (`ColorMapper.TEAVM_DARK`) | Indipendente dal Sorgente: rimappa i colori in output | [PlantUMLBrowser.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/teavm/js/browser/PlantUMLBrowser.java) |
| Dimensione massima SVG | pixel, default 8192, `0` = nessun limite | Sì, API (`maxSvgSize`) | Nessuna sintassi equivalente | idem |
| Tema | 44 temi in `themes.js` (incluso `_none_`) (`amiga`, `blueprint`, `cerulean`, `sketchy`, `materia`, `mono`, `plain`, ...) o `!theme X from DIR` via `PLANTUML_FILE_LOADER` | Iniezione di `!theme X` | Vince l'ultima dichiarazione: `!theme`/skinparam del Sorgente sovrascrivono quelli iniettati | `themes.js` del pacchetto, [plantuml.com/theme](https://plantuml.com/theme) |
| Direzione | `left to right direction`, `top to bottom direction` | Iniezione | Vince l'ultima; vale solo per i diagrammi con layout Graphviz/Smetana (classi, use case, componenti, stati, ...), non per sequence | [CommandRankDir.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/command/CommandRankDir.java) |
| Motore di layout | Viz.js (default), Smetana con `!pragma layout smetana` | Iniezione del pragma; Smetana è anche il fallback automatico se Viz.js non è caricato | Vince l'ultimo pragma. ELK assente: il pacchetto npm è la variante MIT, ELK è solo nella variante EPL | [GraphVizEngineJs.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/teavm/js/GraphVizEngineJs.java), [plantuml.com/download](https://plantuml.com/download) |
| Aspetto disegnato a mano | `skinparam handwritten true`, tema `sketchy`/`sketchy-outline` | Iniezione | Vince l'ultima | `SkinParam.isHandwritten()` in [SkinParam.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/skin/SkinParam.java) |
| Font | `skinparam defaultFontName`, `defaultFontSize`, o `<style>` | Iniezione | Vince l'ultima | [plantuml.com/skinparam](https://plantuml.com/skinparam) |
| Spaziature | `skinparam nodesep`, `skinparam ranksep` (pixel) | Iniezione | Vince l'ultima; solo layout Graphviz/Smetana | `getNodesep()`/`getRanksep()` in [SkinParam.java](https://github.com/plantuml/plantuml/blob/c42be2dc2be541fe50bd34200ebcf701efd558bf/src/main/java/net/sourceforge/plantuml/skin/SkinParam.java) |
| Altri stili | `skinparam linetype ortho/polyline`, `shadowing`, `monochrome`, colori; `<style>` (skinparam è deprecato a favore di `<style>`) | Iniezione | Vince l'ultima | idem, [plantuml.com/skinparam](https://plantuml.com/skinparam) |

## Mermaid (`mermaid` 12.2.0)

- Opzioni dall'esterno: `mermaid.initialize(config)` imposta la site config; ogni `render()` riparte da essa (`configApi.reset()`) e poi applica la config del Sorgente come directive (`configApi.addDirective`). [mermaidAPI.ts](https://github.com/mermaid-js/mermaid/blob/f61bea59f3e091cd7a7958aa79dfb96a0102e997/packages/mermaid/src/mermaidAPI.ts)
- Precedenza: `initialize` < frontmatter `config:` < `%%{init: ...}%%`. Il preprocessore unisce `cleanAndMerge(frontmatter.config, initDirective)` (vince la direttiva `%%{init}%%`) e `updateCurrentConfig` applica le directive sopra la site config. [preprocess.ts](https://github.com/mermaid-js/mermaid/blob/f61bea59f3e091cd7a7958aa79dfb96a0102e997/packages/mermaid/src/preprocess.ts), [config.ts](https://github.com/mermaid-js/mermaid/blob/f61bea59f3e091cd7a7958aa79dfb96a0102e997/packages/mermaid/src/config.ts), [mermaid.js.org/config/directives](https://mermaid.js.org/config/directives.html)
- Eccezione: le chiavi elencate in `secure` si cambiano solo con `initialize`. `sanitize()` cancella dalle directive (frontmatter compreso) le chiavi in `siteConfig.secure`, ricorsivamente a ogni livello di annidamento. Default: `secure`, `securityLevel`, `startOnLoad`, `maxTextSize`, `suppressErrorRendering`, `maxEdges`. L'app può aggiungere ad esempio `theme`, `look`, `layout` a `secure` per imporre questi valori sopra il Sorgente. [config.ts](https://github.com/mermaid-js/mermaid/blob/f61bea59f3e091cd7a7958aa79dfb96a0102e997/packages/mermaid/src/config.ts), `config.type.d.ts` del pacchetto

| Opzione | Valori | Dall'esterno | Precedenza con il Sorgente | Fonte |
|---|---|---|---|---|
| Tema | `default`, `base`, `dark`, `forest`, `neutral`, `neo`, `neo-dark`, `redux`, `redux-dark`, `redux-color`, `redux-dark-color`, `null` | Sì, API (`theme`) | Frontmatter/`%%{init}%%` vincono, salvo `theme` in `secure` | `config.type.d.ts`, [mermaid.js.org/config/theming](https://mermaid.js.org/config/theming.html) |
| Variabili del tema | `themeVariables` (colori, `fontFamily`, `fontSize`, ...); effetto pieno con `theme: base` | Sì, API | Le `themeVariables` del Sorgente si fondono sopra quelle di `initialize` | [config.ts](https://github.com/mermaid-js/mermaid/blob/f61bea59f3e091cd7a7958aa79dfb96a0102e997/packages/mermaid/src/config.ts) |
| CSS aggiuntivo | `themeCSS` (stringa) | Sì, API; anche CSS dell'app sull'SVG | Il Sorgente può ridefinirlo; `sanitize` scarta valori con `<`, `>` o `url(data:` | idem |
| Aspetto disegnato a mano | `look: classic / handDrawn / neo`, `handDrawnSeed` | Sì, API | Directive vincono, salvo `look` in `secure`. Il look vale per i diagrammi supportati (flowchart, state, ...) | `config.type.d.ts` |
| Motore di layout | `layout`: `elk` (default in 12.x, incluso), `elk.layered`, `elk.stress`, `elk.force`, `elk.mrtree`, ..., `dagre`, `swimlane`, `cose-bilkent` | Sì, API | Directive vincono, salvo `layout` in `secure`; fallback finale `dagre` | [render.ts](https://github.com/mermaid-js/mermaid/blob/f61bea59f3e091cd7a7958aa79dfb96a0102e997/packages/mermaid/src/rendering-util/render.ts), `config.type.d.ts` |
| Direzione | `flowchart TD/TB/BT/LR/RL`, `direction` nei subgraph e in altri diagrammi | No: fa parte dell'intestazione del diagramma nel Sorgente. Eccezione: `er.layoutDirection` in config | Solo sintassi; cambiarla dall'esterno richiede di riscrivere l'intestazione nel testo passato al renderer | `config.type.d.ts` (`ErDiagramConfig.layoutDirection`), [mermaid.js.org/syntax/flowchart](https://mermaid.js.org/syntax/flowchart.html) |
| Font | `fontFamily`, `altFontFamily`, `themeVariables.fontFamily/fontSize` | Sì, API | Directive vincono | `config.type.d.ts` |
| Spaziature | `flowchart.nodeSpacing`, `rankSpacing`, `padding`, `diagramPadding`, `wrappingWidth`, `minNodeWidth`; chiavi analoghe per gli altri diagrammi | Sì, API | Directive vincono | `config.type.d.ts` |
| Curve degli archi | `flowchart.curve`: `basis`, `linear`, `step`, `rounded`, ... | Sì, API | Directive vincono | idem |
| Modalità scura | `darkMode` (influenza il calcolo dei colori del tema) | Sì, API | Directive vincono | idem |
| Etichette HTML | `htmlLabels` | Sì, API | Directive vincono | idem |

## D2 (`@d2lang/d2` 0.1.34, WASM)

- API: `compile(input, options)` e `render(diagram, options)`. `compile` restituisce `renderOptions` "merged with configuration set in diagram". README di `@d2lang/d2`, `index.d.ts` del pacchetto
- Precedenza: le opzioni passate dall'esterno vincono su `vars.d2-config` del Sorgente. `applyConfigs` copia un campo della config del Sorgente solo se l'opzione esterna è `nil`. La doc dice lo stesso per la CLI: "Flags and environment variables take precedence." [d2lib/d2.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2lib/d2.go), [d2js/d2wasm/functions.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2js/d2wasm/functions.go), [d2lang.com/tour/vars](https://d2lang.com/tour/vars/)
- Campi di `vars.d2-config` letti dal compilatore: `sketch`, `isometric`, `theme-id`, `dark-theme-id`, `pad`, `layout-engine`, `center`, `theme-overrides`, `dark-theme-overrides`, `data`. [d2compiler/compile.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2compiler/compile.go)

| Opzione | Valori | Dall'esterno | Precedenza con il Sorgente | Fonte |
|---|---|---|---|---|
| Motore di layout | `dagre` (default), `elk`, `tala` | Sì, API (`layout` in `compile`) | API vince su `layout-engine` | [functions.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2js/d2wasm/functions.go), [d2.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2lib/d2.go) |
| Tema | `themeID`: 18 temi chiari (`Neutral default` 0, `Neutral Grey`, `Cool classics`, `Mixed berry blue`, `Grape soda`, `Terminal`, `Origami`, `C4`, ...) e 2 scuri (`Dark Mauve`, `Dark Flagship Terrastruct`) | Sì, API (`themeID`) | API vince su `theme-id` | [d2themescatalog/catalog.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2themes/d2themescatalog/catalog.go) |
| Tema scuro | `darkThemeID` | Sì, API | API vince su `dark-theme-id` | README di `@d2lang/d2` |
| Override dei colori del tema | `theme-overrides`, `dark-theme-overrides` (`N1`..., `B1`..., `AA2`...) | No: l'API WASM non accetta il campo in ingresso; compare solo nell'output di `compile` | Solo Sorgente | [functions.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2js/d2wasm/functions.go), [d2target.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2target/d2target.go) |
| Aspetto disegnato a mano | `sketch: true` (attiva anche il font HandDrawn se non c'è un font custom) | Sì, API | API vince su `sketch` | [d2.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2lib/d2.go) (`applyDefaults`) |
| Isometrico | `isometric: true` | Sì, accettato dal codice WASM ma assente da `index.d.ts` 0.1.34 | API vince | [functions.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2js/d2wasm/functions.go) |
| Font | `fontRegular`, `fontItalic`, `fontBold`, `fontSemibold` (byte `.ttf`); default Source Sans Pro | Sì, API (solo in `compile`) | Nel Sorgente esiste solo `style.font` per oggetto (es. `mono`) | `index.d.ts`, [compile.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2compiler/compile.go) |
| Padding, centratura, scala | `pad` (default 100), `center`, `scale` | Sì, API | API vince su `pad`/`center`; `scale` non ha equivalente nel Sorgente | `index.d.ts` |
| Direzione | `direction: up/down/left/right` | No | Solo sintassi nel Sorgente | [d2lang.com/tour/layouts](https://d2lang.com/tour/layouts/) |
| Spaziature del layout | parametri dagre/ELK | No: `LayoutResolver` del WASM usa `DefaultLayout` senza opzioni | Non configurabili dall'API WASM | [functions.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2js/d2wasm/functions.go) |
| Stili per oggetto | `style.fill`, `stroke`, `font-size`, `shadow`, ... | No | Solo Sorgente | [compile.go](https://github.com/terrastruct/d2/blob/6a7b4837838a3907604a1d9eec57ee98b6f3cd01/d2compiler/compile.go) |

## Graphviz DOT (`@viz-js/viz` 3.31.0)

- API: `viz.render(src, options)` / `renderSVGElement(src, options)` con `engine`, `format`, `yInvert`, `reduce`, `graphAttributes`, `nodeAttributes`, `edgeAttributes`, `images`. `graphAttributes`/`nodeAttributes`/`edgeAttributes` corrispondono a `-G`/`-N`/`-E` della CLI. `types/index.d.ts` del pacchetto
- Precedenza: il Sorgente vince sempre. `viz.c` applica gli attributi esterni con `add_attribute`, che scrive il valore solo "if there is none with that name" (valore assente o vuoto) su grafo, sottografi, nodi e archi. [viz.c](https://github.com/mdaines/viz-js/blob/v3/packages/viz/backend/viz.c), [wrapper.js](https://github.com/mdaines/viz-js/blob/v3/packages/viz/src/wrapper.js)
- Motore: `engine` è passato a `gvLayout`, ma l'attributo `layout` nel Sorgente "takes precedence over the -K flag". [graphviz.org/docs/attrs/layout](https://graphviz.org/docs/attrs/layout/)

| Opzione | Valori | Dall'esterno | Precedenza con il Sorgente | Fonte |
|---|---|---|---|---|
| Motore di layout | `dot` (default), `neato`, `fdp`, `sfdp`, `circo`, `twopi`, `osage`, `patchwork` | Sì, API (`engine`) | `layout=...` nel Sorgente vince | `lib/metadata.js` del pacchetto, [graphviz.org/docs/attrs/layout](https://graphviz.org/docs/attrs/layout/) |
| Direzione | `rankdir`: `TB`, `LR`, `BT`, `RL` (solo `dot`) | Sì, API come default (`graphAttributes.rankdir`) | `rankdir` nel Sorgente vince | [viz.c](https://github.com/mdaines/viz-js/blob/v3/packages/viz/backend/viz.c) |
| Spaziature | `nodesep`, `ranksep`, `pad`, `margin` | Sì, API come default | Il Sorgente vince | idem |
| Font | `fontname`, `fontsize` su grafo, nodi e archi | Sì, API come default | Il Sorgente vince (anche i default `node [fontname=...]`) | idem |
| Stile archi | `splines`: `ortho`, `polyline`, `curved`, `spline`, ... | Sì, API come default | Il Sorgente vince | idem |
| Colori, forme, sfondo | `bgcolor`, `color`, `fillcolor`, `shape`, `style` | Sì, API come default; CSS dell'app sull'SVG | Il Sorgente vince sugli attributi; il CSS dell'app agisce sull'SVG finale | idem |
| Tema | nessun concetto di tema | No | n/a | n/a |
| Aspetto disegnato a mano | non esiste in Graphviz | No | n/a | n/a |

## Excalidraw (`@excalidraw/excalidraw` 0.18.1)

Formato canvas: niente Sorgente testuale. Gli stili sono proprietà di ogni elemento salvate nel file. Il resto è stato della UI, impostabile dall'host.

- Props che, se passate, vincono su `initialData.appState` e bloccano il toggle dell'utente: `theme`, `viewModeEnabled`, `zenModeEnabled`, `gridModeEnabled`, `name`. [docs.excalidraw.com: props](https://docs.excalidraw.com/docs/@excalidraw/excalidraw/api/props)
- Dell'`appState` finiscono nel file salvato solo `gridSize`, `gridStep`, `gridModeEnabled`, `viewBackgroundColor` (`export: true` nella configurazione `APP_STATE_STORAGE_CONF` del bundle). `theme` e `currentItem*` non vengono salvati. Bundle `dist/prod` del pacchetto

| Opzione | Valori | Dall'esterno | Precedenza con il file | Fonte |
|---|---|---|---|---|
| Tema | `light`, `dark` | Sì, prop `theme` | Non salvato nel file. Il dark è un filtro CSS `invert(93%) hue-rotate(180deg)` sul canvas: i colori degli elementi restano quelli del file | props doc, bundle `dist/prod` |
| Griglia | `gridModeEnabled`, `gridSize`, `gridStep` | Sì, prop `gridModeEnabled`; `initialData.appState` | La prop vince sul valore salvato nel file | idem |
| Sfondo | `viewBackgroundColor` | Sì, `initialData.appState` o `updateScene` | Salvato nel file: impostarlo dall'host lo sovrascrive al salvataggio | bundle `dist/prod` |
| Aspetto disegnato a mano | `roughness` per elemento: 0 architect, 1 artist, 2 cartoonist | Solo default per i nuovi elementi (`appState.currentItemRoughness`) | Gli elementi esistenti tengono il proprio valore salvato | bundle `dist/prod` |
| Font | `fontFamily` per elemento: Virgil 1, Helvetica 2, Cascadia 3, Excalifont 5, Nunito 6, Lilita One 7, Comic Shanns 8, Liberation Sans 9 | Solo default per i nuovi elementi (`currentItemFontFamily`) | Gli elementi esistenti tengono il proprio font | idem |
| Stile di tratto e riempimento | `strokeColor`, `backgroundColor`, `fillStyle`, `strokeWidth`, `strokeStyle`, `roundness`, `opacity` | Solo default per i nuovi elementi (`currentItem*`) | Gli elementi esistenti tengono i propri valori | idem |
| Modalità vista e zen | `viewModeEnabled`, `zenModeEnabled` | Sì, prop | Non salvati nel file | props doc |
| Layout, direzione, spaziature | non esistono (posizioni assolute per elemento) | n/a | n/a | n/a |

## Markdown: Anteprima testo

- Il renderer dell'Anteprima testo non è ancora scelto ([Formati inclusi nella v1](../issues/08-formati-v1.md) fissa solo la Mappa). Markdown (CommonMark) non ha direttive di rendering nel Sorgente.
- Tema, font, larghezza della colonna, interlinea e colori sono CSS dell'app sull'HTML prodotto: tutto applicabile dall'esterno, senza conflitti con il Sorgente.
- Unica sintassi di stile nel Sorgente: HTML inline (`<span style>`), se il renderer scelto lo permette.

## Markdown: Mappa (`markmap-lib` + `markmap-view` 0.18.12)

- API: `Markmap.create(svg, options, root)` / `setOptions(options)` con `IMarkmapOptions`. Il Sorgente può portare opzioni nel frontmatter YAML sotto la chiave `markmap`: `Transformer.transform()` le restituisce in `frontmatter.markmap` (`IMarkmapJSONOptions`) e `deriveOptions()` le converte. `types.d.ts` di `markmap-view` e `markmap-lib`, [markmap.js.org/docs/json-options](https://markmap.js.org/docs/json-options)
- Precedenza: non c'è una regola nella libreria. È l'app a fondere le opzioni proprie e quelle del frontmatter prima di passarle a `Markmap.create`/`setOptions`, quindi decide lei chi vince.
- La libreria non ha un'opzione di direzione: l'albero si sviluppa sempre in orizzontale (nessuna occorrenza di "direction" nel bundle di `markmap-view`).

| Opzione | Valori | Dall'esterno | Precedenza con il Sorgente | Fonte |
|---|---|---|---|---|
| Colori dei rami | `color` (funzione o lista), `colorFreezeLevel` | Sì, API | Frontmatter `markmap.color`: decide l'app | `types.d.ts` di `markmap-view` |
| Spaziature | `spacingHorizontal`, `spacingVertical`, `paddingX`, `nodeMinHeight`, `maxWidth` | Sì, API | Anche nel frontmatter: decide l'app | idem |
| Spessore linee | `lineWidth` | Sì, API | Anche nel frontmatter: decide l'app | idem |
| Espansione iniziale | `initialExpandLevel` | Sì, API | Anche nel frontmatter; per nodo anche commenti `<!-- markmap: fold -->` nel Sorgente | idem, [markmap.js.org/docs/magic-comments](https://markmap.js.org/docs/magic-comments) |
| Animazione, zoom, pan, adattamento | `duration`, `zoom`, `pan`, `scrollForPan`, `autoFit`, `fitRatio`, `maxInitialScale` | Sì, API | `zoom`/`pan`/`duration`/`fitRatio`/`maxInitialScale` anche nel frontmatter: decide l'app | idem |
| Font, colori del testo, tema scuro | variabili CSS `--markmap-font`, `--markmap-text-color`, `--markmap-a-color`, `--markmap-code-bg`, ...; classe `.markmap-dark` | Sì, CSS (anche opzione `style`) | `extraCss` nel frontmatter può aggiungere CSS: decide l'app se caricarlo | bundle `markmap-view` |
| Direzione | non esiste | No | n/a | bundle `markmap-view` |

## Riepilogo

| Formato | Applicabile via API | Solo via iniezione | Solo nel Sorgente | Chi vince in caso di conflitto |
|---|---|---|---|---|
| PlantUML | `dark`, `maxSvgSize` | tema, direzione, pragma di layout, skinparam (font, spaziature, handwritten), `<style>` | - | Sorgente (vince l'ultima riga) |
| Mermaid | tema, look, layout, font, spaziature, curve, darkMode, themeCSS | - | direzione (intestazione) | Sorgente, salvo chiavi messe in `secure` dall'app |
| D2 | layout, tema chiaro/scuro, sketch, isometric, font, pad, center, scale | - | direzione, theme-overrides, stili per oggetto, spaziature del layout | App |
| Graphviz DOT | engine, attributi di default (rankdir, nodesep, ranksep, fontname, splines, ...) | - | - | Sorgente |
| Excalidraw | tema, griglia, modalità vista/zen, default dei nuovi elementi | - | stili degli elementi esistenti (nel file) | App per tema/griglia; file per gli elementi |
| Markdown, Anteprima testo | tutto via CSS | - | - | App |
| Markdown, Mappa | colori, spaziature, espansione, zoom, CSS | - | fold per nodo (commenti magici) | Decide l'app (fusione con il frontmatter) |
