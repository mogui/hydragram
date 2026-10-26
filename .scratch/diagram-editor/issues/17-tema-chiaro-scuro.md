Type: grilling
Status: resolved
Assignee: Niko Usai
Blocked by: -
Map: [Diagram Editor](../map.md)

# Tema chiaro/scuro

## Question

Come segue l'app l'aspetto chiaro/scuro di macOS (finestra, Sorgente, Anteprima, cassetto), come si comportano i renderer (modalità scura di PlantUML, tema di Excalidraw, temi Mermaid e D2, tema Markdown) e se esiste un override per Documento o globale?

## Answer

- Aspetto dell'app: finestra, barra del titolo, Sorgente (CodeMirror con temi chiaro/scuro), cassetto e Palette comandi seguono macOS; override globale con il comando "Aspetto: Sistema / Chiaro / Scuro"; nessun override per Documento.
- Anteprima adattiva: in scuro anche i diagrammi si rendono scuri.

| Formato | Scuro |
|---|---|
| PlantUML | `dark: true` dell'API TeaVM, anche con `!theme` nel Sorgente |
| Mermaid | senza tema nel Sorgente: `default` in chiaro, `dark` (con `darkMode`) in scuro; tema nel Sorgente: vince, reso come scritto |
| D2 | chiaro: `theme-id` del Sorgente (default `Neutral default`); scuro: `dark-theme-id` del Sorgente, altrimenti `Dark Mauve` come `darkThemeID`; il cassetto scrive solo `theme-id` |
| Graphviz DOT | filtro CSS `invert(93%) hue-rotate(180deg)`, lo stesso del tema scuro di Excalidraw |
| Excalidraw | prop `theme` dall'app |
| Markdown | temi Sistema, GitHub (`github-markdown-css`), Serif in variante chiara e scura; tema `highlight.js` abbinato; Mappa con `.markmap-dark`; diagrammi in linea con le regole dei Formati |

- Cambio d'aspetto: tutte le Anteprime si ridisegnano subito, senza toccare il file né creare Modifiche non salvate.
- Export e Copia Anteprima: "Tema: Chiaro / Scuro" nel riquadro di export, default Chiaro, ultimo valore ricordato ([Export per Formato](14-export-per-formato.md)). In scuro l'export rende come l'Anteprima scura, con lo sfondo scuro del renderer salvo "sfondo trasparente".
