Type: grilling
Status: resolved
Blocked by: 10
Map: [Diagram Editor](../map.md)

# Pannello delle opzioni del Formato nel chrome

## Question

Come cambia il chrome deciso in [Palette comandi e chrome minimo](06-palette-comandi-chrome.md) per ospitare un pannello di opzioni specifiche del Formato (es. direzione di Mermaid e PlantUML, motore di layout di D2, tema, stile comune) che modificano l'Anteprima al volo senza toccare il Sorgente: quali opzioni entrano per ciascun Formato, dove e come appare il pannello, dove si salvano le scelte (per file, globali o scritte nel Sorgente su richiesta) e come convivono con le direttive già presenti nel Sorgente?

## Answer

Prototipo: [opzioni-render.prototype.html](../prototypes/opzioni-render.prototype.html), variante A (`?variant=A`) scelta. Da includere nella spec.

- Opzioni di render in un cassetto laterale a destra che spinge il contenuto; si apre con il pulsante `⚙︎` nella barra del titolo, accanto a Esporta, o con `⌥⌘O`. Ogni opzione è anche un comando della Palette comandi.
- Ciò che il Sorgente sa esprimere si scrive nel Sorgente:
  - direttiva esistente: modificata sul posto, il cassetto mostra il suo valore;
  - direttiva assente: inserita in testa (dopo `@startuml` o `digraph {`), creando il contenitore se serve (frontmatter `config:` di Mermaid, frontmatter `markmap:`, `vars: { d2-config: {...} }`);
  - ritorno al default: la riga e il contenitore rimasto vuoto vengono rimossi; la direzione resta scritta;
  - è una modifica normale: Modifiche non salvate, `⌘Z`, `⌘S`, riga evidenziata; una scrittura dell'agent prima del salvataggio produce un Conflitto.
- Solo Anteprima soltanto ciò che il Sorgente non sa esprimere: tema Markdown e passaggio Anteprima testo/Mappa. Valgono come default del Formato con override per file; quando attive la pillola del titolo mostra `◐ n`.
- Export PNG/SVG e Copia Anteprima negli appunti usano l'Anteprima con le Opzioni di render applicate.
- Catalogo v1:

| Formato | Opzioni | Dove |
|---|---|---|
| Mermaid | direzione, tema, aspetto a mano, motore di layout (`elk`/`dagre`) | intestazione `flowchart`, frontmatter `config:` |
| PlantUML | direzione, tema, aspetto a mano | righe dopo `@startuml` |
| D2 | direzione, motore di layout (`dagre`/`elk`/`tala`), tema, aspetto a mano | `direction:`, `vars.d2-config` |
| Graphviz DOT | direzione (`rankdir`), motore di layout (`layout`) | righe dopo `digraph {` |
| Excalidraw | griglia | `appState` del file |
| Markdown | Anteprima testo/Mappa, tema (Sistema, GitHub con `github-markdown-css`, Serif) | Solo Anteprima |
| Markdown | espansione iniziale della Mappa | frontmatter `markmap:` |

- La modalità scura di PlantUML ed Excalidraw segue l'aspetto chiaro/scuro dell'app.
