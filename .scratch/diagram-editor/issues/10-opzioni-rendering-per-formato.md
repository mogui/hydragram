Type: research
Status: resolved
Assignee: Niko Usai
Blocked by: -
Map: [Diagram Editor](../map.md)

# Opzioni di rendering configurabili per Formato

## Question

Per ciascun Formato della v1 (Excalidraw, PlantUML, Mermaid, D2, Graphviz DOT, Markdown con Anteprima testo e Mappa), quali opzioni di rendering espone il renderer scelto in [Scelta dello stack](07-scelta-stack.md) (direzione del layout, motore di layout, tema, stile, font, spaziature) e quali si possono applicare dall'esterno senza modificare il Sorgente (config dell'API JS/WASM, flag, direttive iniettate prima del render) rispetto a quali esistono solo come sintassi dentro il Sorgente?

## Answer

- PlantUML: l'API TeaVM (`render`/`renderToString`) accetta solo `dark` e `maxSvgSize`; nessun `-theme`/`-config`/`-S` come nella CLI Java. Tema (`!theme`, 44 temi in `themes.js`), direzione (`left to right direction`), motore (`!pragma layout smetana`, ELK assente nella variante MIT), font, spaziature (`nodesep`/`ranksep`) e `handwritten` si applicano dall'esterno solo iniettando righe dopo `@startuml`. Vince l'ultima dichiarazione, quindi le direttive del Sorgente battono quelle iniettate in testa. Le righe iniettate spostano i numeri di riga degli errori.
- Mermaid: `initialize` espone tema (11 temi), `look: handDrawn/neo`, `layout` (`elk` default in 12.x, `dagre`, varianti ELK), font, `themeVariables`, `themeCSS`, spaziature e curve. Precedenza: `initialize` < frontmatter `config:` < `%%{init}%%`. Le chiavi che l'app aggiunge a `secure` vengono tolte dalle direttive del Sorgente, quindi l'app può imporle. La direzione (`flowchart LR`) esiste solo nel Sorgente.
- D2: l'API WASM espone `layout` (`dagre`/`elk`/`tala`), `themeID`/`darkThemeID` (18 temi chiari, 2 scuri), `sketch`, `isometric` (non tipizzato), font `.ttf`, `pad`, `center`, `scale`. Le opzioni esterne vincono su `vars.d2-config`. Restano solo nel Sorgente `direction`, `theme-overrides` e gli stili per oggetto; le spaziature del layout non sono configurabili.
- Graphviz DOT: Viz.js espone `engine` e i default `graphAttributes`/`nodeAttributes`/`edgeAttributes` (`rankdir`, `nodesep`, `ranksep`, `fontname`, `splines`, ...). Vince sempre il Sorgente: gli attributi esterni riempiono solo quelli assenti, e `layout=` nel Sorgente batte `engine`. Niente temi né aspetto disegnato a mano.
- Excalidraw: le prop `theme`, `gridModeEnabled`, `viewModeEnabled`, `zenModeEnabled` vincono su `initialData.appState`. Il dark è un filtro CSS e `theme` non si salva nel file. Roughness, font e colori sono proprietà dei singoli elementi salvate nel file: l'app imposta solo i default dei nuovi elementi (`currentItem*`).
- Markdown, Anteprima testo: renderer non ancora scelto. Markdown non ha direttive di rendering, quindi tema, font e larghezze sono CSS dell'app.
- Markdown, Mappa: `markmap-view` espone colori, spaziature, `lineWidth`, `initialExpandLevel`, zoom/pan e variabili CSS `--markmap-*` (`.markmap-dark` per il tema scuro). Il Sorgente può portare le stesse opzioni nel frontmatter `markmap:` e la libreria non fissa una precedenza, quindi decide l'app. Nessuna opzione di direzione.

Dettagli: [opzioni-rendering-per-formato.md](../research/opzioni-rendering-per-formato.md)
