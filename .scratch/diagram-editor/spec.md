Status: ready-for-agent

# Hydragram v1

## Problem Statement

Lavoro ogni giorno con diagrammi testuali (PlantUML, Mermaid, D2, Graphviz DOT), disegni Excalidraw e file Markdown, spesso scritti o modificati da un agent come Claude Code. Per vederli mi servono strumenti diversi: plugin di editor, siti web, CLI che producono immagini, app pesanti. Nessuno di questi apre il singolo file con un doppio clic, mostra l'Anteprima aggiornata mentre l'agent riscrive il file, funziona offline e si comporta come un'app Mac nativa (finestre, tab, "Apri con", File recenti). Non mi serve un gestore di progetti o cartelle: voglio aprire un file, vederlo, ritoccarlo, esportarlo.

## Solution

Hydragram è un'app macOS personale che apre singoli Documenti di sei Formati: Excalidraw (Formato canvas), PlantUML, Mermaid, D2, Graphviz DOT e Markdown (Formati testuali). Ogni Documento ha una finestra nativa, raggruppabile nei tab di macOS. I Formati testuali mostrano Sorgente e Anteprima affiancate, con syntax highlighting ed errori in linea. Il Layout passa tra solo Anteprima, Affiancato e solo Sorgente, così l'app funziona anche da viewer. Quando il file cambia su disco, il Documento si ricarica da solo e mette in evidenza le righe cambiate. L'interfaccia ruota attorno alla Palette comandi nella barra del titolo, con un chrome minimo. Tutti i renderer girano offline dentro l'app. L'export produce PNG, SVG e PDF, oppure copia negli appunti. L'app segue l'Aspetto chiaro/scuro di macOS e si distribuisce come GitHub release notarizzata, installabile e aggiornabile con un cask Homebrew.

## Vocabolario

I termini in maiuscolo hanno questo significato in tutta la spec, nel codice e nell'interfaccia.

| Termine | Significato |
|---|---|
| Documento | Un singolo file aperto nell'app, di un solo Formato. |
| Formato | Il tipo di contenuto di un Documento: Excalidraw, PlantUML, Mermaid, D2, Graphviz DOT, Markdown. |
| Formato testuale | Formato il cui Sorgente è testo, editato accanto all'Anteprima: PlantUML, Mermaid, D2, Graphviz DOT, Markdown. |
| Formato canvas | Formato editato direttamente sul disegno, senza Sorgente visibile: Excalidraw. |
| Sorgente | Il testo di un Documento in Formato testuale, così come è scritto nel file. |
| Anteprima | La resa visiva del Sorgente, aggiornata mentre si scrive. |
| Anteprima testo | L'Anteprima di un Documento Markdown resa come testo formattato. |
| Mappa | L'Anteprima di un Documento Markdown resa come mappa mentale dei titoli, alternativa all'Anteprima testo. |
| Layout | La disposizione di un Documento in Formato testuale: solo Anteprima, Affiancato, solo Sorgente. |
| Opzioni di render | Impostazioni che cambiano l'Anteprima (direzione, tema, motore di layout, aspetto a mano): scritte nel Sorgente quando il Formato sa esprimerle, altrimenti Solo Anteprima. |
| Modifiche non salvate | Stato di un Documento il cui contenuto in memoria differisce dal file per modifiche fatte nell'app. |
| Ricarica | L'aggiornamento di un Documento con il contenuto del file cambiato su disco da un altro processo. |
| Conflitto | Il file cambia su disco mentre il Documento ha Modifiche non salvate. |
| File recenti | L'elenco dei Documenti aperti di recente: l'unico punto di accesso ai file dentro l'app. |
| Palette comandi | Il pannello da tastiera per passare tra File recenti e lanciare comandi: l'interfaccia principale dell'app. |
| Aspetto | Il modo chiaro o scuro dell'app: segue macOS salvo una scelta globale, e vale anche per le Anteprime. |
| Libreria | La raccolta globale di elementi Excalidraw riutilizzabili, condivisa da tutti i Documenti Excalidraw. |

## User Stories

### Apertura e Formati

1. As a utente, I want aprire un file `.puml`, `.plantuml`, `.pu`, `.mmd`, `.mermaid`, `.d2`, `.gv`, `.excalidraw` con un doppio clic in Finder, so that Hydragram sia il viewer predefinito dei miei diagrammi.
2. As a utente, I want trovare Hydragram in "Apri con" per `.md`, `.markdown` e `.dot` senza che prenda il doppio clic, so that i miei editor Markdown e Word restino predefiniti.
3. As a utente, I want aprire un file trascinandolo sull'icona del Dock o su una finestra, so that posso aprirlo da qualsiasi posto.
4. As a utente, I want aprire un file con `Cmd+O`, so that posso cercarlo nel pannello nativo.
5. As a utente, I want creare un Documento con `Cmd+N` scegliendo il Formato e partendo da un template minimo, so that non debba ricordare la sintassi d'inizio.
6. As a agent, I want aprire un file con `open FILE` o `open -a Hydragram FILE`, so that possa mostrare all'utente un diagramma che ho scritto.
7. As a utente, I want che il Formato si ricavi dall'estensione, con l'estensione composta più lunga che vince, so that `x.excalidraw.svg` si apra come Excalidraw.
8. As a utente, I want che un file con estensione non supportata non si apra, con un messaggio chiaro, so that non ottenga Documenti rotti.
9. As a utente, I want che riaprire un file già aperto porti in primo piano la sua finestra, so that non abbia duplicati.
10. As a utente, I want che più Documenti si raggruppino nei tab nativi di macOS secondo le mie preferenze di sistema, so that la finestra resti ordinata.
11. As a utente, I want che un `.dot` non Graphviz (template Word) si apra come file illeggibile con banner d'errore, so that non venga mai sovrascritto per errore.
12. As a utente, I want il comando "Imposta Hydragram come app predefinita..." con le estensioni da spuntare, so that possa renderla predefinita anche per `.md` o `.dot` con la conferma di sistema.
13. As a utente, I want che Hydragram non mi chieda mai all'avvio di diventare l'app predefinita, so that non sia invadente.

### File recenti e Palette comandi

14. As a utente, I want aprire la Palette comandi con `⌘K` dalla pillola del titolo, so that tutto passi dalla tastiera.
15. As a utente, I want vedere nella Palette i File recenti sopra e i comandi sotto, con ricerca fuzzy su nome e cartella, so that salti da un file all'altro in un attimo.
16. As a utente, I want che `>` (o `⌘⇧P`) mostri solo i comandi, so that trovi un'azione senza il rumore dei file.
17. As a utente, I want che il Documento corrente non compaia tra i risultati, so that la lista contenga solo destinazioni utili.
18. As a utente, I want "Rimuovi dai File recenti", "Mostra nel Finder" e "Copia percorso del file", so that gestisca i file senza un file browser.
19. As a utente, I want che ogni comando della Palette esista anche nel menu nativo minimo (App, File, Modifica, Vista, Finestra), so that le scorciatoie standard di macOS funzionino.

### Chrome e Layout

20. As a utente, I want una barra del titolo con semafori, pallino di Modifiche non salvate, pillola (Formato, nome, cartella, "Modificato"), controllo Layout, `⇪` Esporta, `⚙︎` Opzioni di render e pallino di stato dell'Anteprima, so that veda tutto senza toolbar.
21. As a utente, I want passare tra solo Anteprima, Affiancato e solo Sorgente con il controllo Layout o `⌘\`, so that usi l'app sia da editor sia da viewer.
22. As a utente, I want che il Layout si ricordi per file, con Affiancato come default, so that un file che guardo soltanto riapra in solo Anteprima.
23. As a utente, I want che il pallino di stato sia verde o rosso con il numero di riga dell'errore, so that sappia subito se il Sorgente è valido.
24. As a utente di Excalidraw, I want che il controllo Layout non compaia, so that il chrome mostri solo ciò che ha senso per un Formato canvas.

### Sorgente e Anteprima

25. As a utente, I want syntax highlighting per PlantUML, Mermaid, D2, DOT e Markdown, so that il Sorgente sia leggibile.
26. As a utente, I want gli errori di parsing segnati in linea nel Sorgente, so that trovi la riga sbagliata.
27. As a utente, I want che l'Anteprima si aggiorni mentre scrivo, so that veda subito l'effetto.
28. As a utente, I want che con il Sorgente invalido l'Anteprima mostri l'ultimo render valido con l'indicatore d'errore, so that il diagramma non sparisca a ogni battuta.
29. As a utente, I want zoom e pan sull'Anteprima, so that legga diagrammi grandi.

### Salvataggio, Ricarica e Conflitto

30. As a utente, I want salvare solo con `Cmd+S`, con l'indicatore nativo di Modifiche non salvate, so that il file su disco cambi solo quando lo decido.
31. As a utente che guarda un file scritto da un agent, I want che il Documento si ricarichi da solo quando il file cambia e non ho Modifiche non salvate, so that veda sempre l'ultima versione.
32. As a utente, I want che la Ricarica conservi scroll, cursore e zoom/pan dell'Anteprima, so that non perda il punto.
33. As a utente, I want che dopo una Ricarica le righe cambiate del Sorgente si evidenzino per qualche secondo, so that capisca cosa ha cambiato l'agent.
34. As a utente, I want annullare una Ricarica con `Cmd+Z`, so that recuperi la versione precedente come Modifiche non salvate.
35. As a utente, I want che scritture a raffica si accorpino (circa 150 ms), so that l'Anteprima non sfarfalli.
36. As a utente con Modifiche non salvate, I want un banner "Il file è cambiato su disco" con **Ricarica** e **Mantieni le mie** e la pillola ambra, so that scelga io in caso di Conflitto.
37. As a utente, I want che dopo "Mantieni le mie" il `Cmd+S` successivo sovrascriva senza altre conferme, so that il flusso resti rapido.
38. As a utente, I want che un file rinominato o spostato venga seguito dal Documento, con titolo e File recenti aggiornati, so that non perda il collegamento.
39. As a utente, I want che un salvataggio atomico (temp + rename) dell'agent sia visto come una modifica e non come una cancellazione, so that la Ricarica funzioni con ogni editor.
40. As a utente, I want che un file cancellato lasci il Documento aperto con un banner "File eliminato" e che `Cmd+S` lo ricrei, so that non perda il contenuto.
41. As a utente, I want il prompt standard "Salvare le modifiche?" alla chiusura con Modifiche non salvate, so that non perda lavoro.
42. As a utente, I want che le finestre in background si ricarichino in silenzio, senza focus, notifiche o badge, so that l'agent non mi interrompa.

### Opzioni di render

43. As a utente, I want aprire il cassetto Opzioni di render con `⚙︎` o `⌥⌘O`, so that cambi direzione, tema, motore di layout e aspetto a mano senza ricordare la sintassi.
44. As a utente, I want che ogni opzione sia anche un comando della Palette comandi, so that la cambi da tastiera.
45. As a utente, I want che un'opzione esprimibile nel Sorgente venga scritta nel Sorgente (modificando la direttiva esistente o inserendola in testa), so that il file resti l'unica fonte di verità e l'agent la veda.
46. As a utente, I want che riportare un'opzione al default rimuova la riga e il contenitore rimasto vuoto, so that il Sorgente resti pulito.
47. As a utente, I want che una modifica dal cassetto sia una modifica normale (Modifiche non salvate, `⌘Z`, `⌘S`, riga evidenziata), so that non ci siano eccezioni da ricordare.
48. As a utente Markdown, I want scegliere il tema (Sistema, GitHub, Serif) e passare tra Anteprima testo e Mappa come impostazioni Solo Anteprima ricordate per file, so that non tocchi il file per preferenze di lettura.
49. As a utente, I want che la pillola mostri `◐ n` quando ci sono impostazioni Solo Anteprima attive, so that sappia che l'Anteprima differisce dal default.
50. As a utente Mermaid, I want direzione, tema, aspetto a mano e motore di layout (`elk`/`dagre`), so that controlli la resa.
51. As a utente PlantUML, I want direzione, tema e aspetto a mano, so that controlli la resa.
52. As a utente D2, I want direzione, motore di layout (`dagre`/`elk`/`tala`), tema e aspetto a mano, so that controlli la resa.
53. As a utente DOT, I want direzione (`rankdir`) e motore di layout (`layout`), so that controlli la resa.
54. As a utente Excalidraw, I want attivare la griglia, so that allinei gli elementi.
55. As a utente Markdown, I want impostare l'espansione iniziale della Mappa, so that la Mappa si apra al livello giusto.

### Markdown

56. As a utente Markdown, I want un'Anteprima testo con GFM (tabelle, task list, barrato, autolink), note a piè di pagina e callout GitHub, so that i miei file si vedano come su GitHub.
57. As a utente Markdown, I want la matematica `$...$` e `$$...$$` resa con KaTeX, so that legga le formule.
58. As a utente Markdown, I want il frontmatter YAML nascosto nell'Anteprima testo, so that non ingombri la lettura.
59. As a utente Markdown, I want i blocchi di codice evidenziati con un tema abbinato al tema Markdown, so that il codice sia leggibile.
60. As a utente Markdown, I want i blocchi ` ```mermaid `, ` ```plantuml `, ` ```d2 `, ` ```dot ` resi come diagrammi in linea, con l'errore al posto del blocco sbagliato, so that un documento con diagrammi si legga tutto.
61. As a utente Markdown, I want che l'HTML grezzo sia permesso ma ripulito come su GitHub, so that i file non possano eseguire script.
62. As a utente Markdown, I want lo scroll sincronizzato tra Sorgente e Anteprima testo nel Layout Affiancato, so that non mi perda in un file lungo.
63. As a utente Markdown, I want immagini relative caricate dalla cartella del file e link a file di un Formato supportato aperti come Documento, so that navighi tra documenti collegati.
64. As a utente Markdown, I want i link web nel browser predefinito e gli altri file con l'app predefinita di macOS, so that ogni link vada al posto giusto.
65. As a utente Markdown, I want una Mappa (mappa mentale dei titoli) aggiornata con la Ricarica, so that veda la struttura di un documento.

### Excalidraw

66. As a utente Excalidraw, I want editare il disegno direttamente sul canvas di Excalidraw upstream, so that abbia lo strumento che conosco.
67. As a utente Excalidraw, I want aprire `.excalidraw.svg` e `.excalidraw.png` con la scena incorporata, so that editi le immagini prodotte da Excalidraw.
68. As a utente Excalidraw, I want che `Cmd+S` su un `.excalidraw.svg`/`.png` rigeneri l'immagine con la scena reincorporata e le impostazioni di export del file, so that non perda mai la scena.
69. As a utente Excalidraw, I want una Libreria globale persistita e condivisa da tutti i Documenti Excalidraw, so that riusi i miei elementi.
70. As a utente Excalidraw, I want aprire un `.excalidrawlib` (doppio clic, drag & drop, `Cmd+O`) e confermare l'aggiunta alla Libreria, so that importi librerie scaricate.
71. As a utente Excalidraw, I want che un `.excalidraw.svg`/`.png` senza scena valida si apra con il banner d'errore, so that capisca perché non è editabile.

### Export

72. As a utente, I want esportare PNG o SVG dei diagrammi dal pannello di salvataggio nativo, con la cartella del file e il nome già proposti, so that esporti in due tasti.
73. As a utente, I want scegliere scala 1x/2x/3x, sfondo trasparente e tema Chiaro/Scuro nel riquadro del pannello, ricordati per tipo di export, so that ottenga l'immagine adatta a slide o documenti.
74. As a utente, I want che l'export copra sempre l'intero diagramma con le Opzioni di render applicate, indipendentemente da zoom e pan, so that il risultato sia prevedibile.
75. As a utente, I want copiare l'Anteprima negli appunti con `⇧⌘C` come PNG 2x più SVG, so that la incolli in Keynote o Figma.
76. As a utente Markdown, I want esportare l'Anteprima testo come PDF A4 con il tema corrente e i diagrammi vettoriali, so that condivida un documento stampabile.
77. As a utente Markdown, I want copiare l'Anteprima testo come rich text, so that la incolli in Mail o Docs.
78. As a utente Markdown, I want esportare la Mappa intera come PNG o SVG, con i rami espansi o chiusi come a schermo, so that la usi in una presentazione.
79. As a utente Excalidraw, I want "Incorpora scena" per produrre `.excalidraw.png`/`.excalidraw.svg` e "Solo selezione" quando ho elementi selezionati, so that esporti file riapribili o solo una parte.
80. As a utente, I want che export e Copia Anteprima siano disabilitati quando l'Anteprima ha un errore, con "Correggi l'errore alla riga n", so that non esporti una versione vecchia.
81. As a utente, I want che il pulsante `⇪` mostri le stesse voci di export della Palette comandi per il Formato corrente, so that ci sia un'unica lista.

### Aspetto

82. As a utente, I want che finestra, Sorgente, cassetto e Palette comandi seguano l'Aspetto di macOS, so that l'app sia coerente col sistema.
83. As a utente, I want il comando "Aspetto: Sistema / Chiaro / Scuro" come override globale, so that scelga un Aspetto diverso da quello del sistema.
84. As a utente in Aspetto scuro, I want che anche le Anteprime dei diagrammi diventino scure con la resa scura di ciascun renderer, so that non abbaglino.
85. As a utente che ha scritto un tema Mermaid nel Sorgente, I want che quel tema vinca anche in Aspetto scuro, so that il diagramma resti come l'ho scritto.
86. As a utente, I want che un cambio d'Aspetto ridisegni subito le Anteprime senza toccare il file, so that non nascano Modifiche non salvate.

### Installazione e aggiornamento

87. As a utente, I want installare con `brew install --cask mogui/tap/hydragram`, so that l'installazione sia un comando.
88. As a utente, I want che l'app firmata e notarizzata si apra senza avvisi di Gatekeeper, so that non debba aggirare la sicurezza.
89. As a utente, I want che all'avvio e ogni 24 ore l'app controlli l'ultima release GitHub e mostri il banner "Hydragram X.Y.Z disponibile", so that sappia quando aggiornare.
90. As a utente, I want **Copia comando**, **Note di rilascio** e **Ignora questa versione** sul banner di aggiornamento, so that aggiorni con `brew upgrade --cask hydragram` quando voglio.
91. As a utente, I want disattivare il controllo e lanciarlo a mano con "Controlla aggiornamenti ora", so that controlli io il traffico di rete.
92. As a manutentore, I want che un tag `vX.Y.Z` compili, firmi, notarizzi, pubblichi la release e aggiorni il cask nel tap, so that rilasciare sia un solo gesto.

## Implementation Decisions

### Architettura

AppKit dà l'architettura documento nativa e il controllo della barra del titolo; una sola webview per Documento evita di sincronizzare editor e Anteprima a ogni battuta; renderer tutti nella webview danno un unico modello di rendering, nessun binario extra da firmare e gli stessi renderer per i blocchi del Markdown.


- Shell Swift + AppKit su `NSDocument`/`NSWindowController`, SwiftUI via `NSHostingView` solo per viste interne. macOS minimo 26 (Tahoe).
- Una WKWebView per Documento: Sorgente in CodeMirror 6 e Anteprima nella stessa pagina, oppure Excalidraw upstream (`@excalidraw/excalidraw`) per il Formato canvas.
- Renderer tutti nella webview, senza processi esterni: PlantUML build JS TeaVM `@plantuml/core` (MIT) con Viz.js, Graphviz DOT con lo stesso Viz.js, D2 WASM `@d2lang/d2` caricato solo quando serve, Mermaid JS, Markdown con `markdown-it`, Mappa con `markmap-lib` + `markmap-view`.
- Frontend TypeScript + Vite incluso nel bundle e servito via `WKURLSchemeHandler` con schema custom `app://`; font Excalidraw self-hosted via `EXCALIDRAW_ASSET_PATH`.
- Nessuna sandbox App Store. L'unica chiamata di rete è il controllo della versione.

### Moduli nativi

- **Registro dei Formati**: mappa estensione -> Formato con la regola dell'estensione composta più lunga, template di `Cmd+N`, voci di export per Formato, catalogo delle Opzioni di render. È la fonte unica per `CFBundleDocumentTypes`, per la Palette e per il menu `⇪`.
- **Sessione del Documento** (seam di test): modello Swift puro, senza AppKit. Riceve eventi (modifica dall'utente, file cambiato su disco con il nuovo contenuto, file spostato, file eliminato, salvataggio riuscito, scelta Ricarica / Mantieni le mie, undo di una Ricarica) e produce lo stato (pulito, Modifiche non salvate, Conflitto, eliminato), il contenuto da spingere alla pagina, il banner da mostrare e le righe cambiate da evidenziare. Watcher del file e orologio (debounce di circa 150 ms) entrano come dipendenze sostituibili.
- **Watcher**: DispatchSource/FSEvents sulla directory del file, così il salvataggio atomico (temp + rename) è una modifica e un rename viene seguito. `NSFilePresenter` non basta, perché non vede le scritture non coordinate.
- **Finestra e chrome**: barra del titolo custom (pillola/Palette comandi, controllo Layout a tre stati assente per Excalidraw, `⇪`, `⚙︎`, pallino di stato), banner sotto la barra (Conflitto, File eliminato, errore di apertura, aggiornamento), cassetto Opzioni di render a destra che spinge il contenuto.
- **Palette comandi e registro comandi**: un unico registro alimenta Palette, menu nativo e `⇪`. Comandi v1:
  - Layout (Solo Anteprima, Affiancato, Solo Sorgente, Successivo) e Salva;
  - Esporta per Formato e Copia Anteprima (`⇧⌘C`);
  - Nuovo Documento, Apri, Mostra nel Finder, Copia percorso del file, Ricarica da disco, Rimuovi dai File recenti;
  - Opzioni di render e Anteprima testo/Mappa;
  - Aspetto, Imposta Hydragram come app predefinita..., Controlla aggiornamenti attivo/disattivo e ora.

  Scorciatoie: `⌘K`, `⌘⇧P`, `⌘\`, `⌥⌘O`, `⇧⌘C`; `⌘P` resta alla stampa nativa.
- **Memoria per file**: per ogni voce dei File recenti si ricordano Layout, Anteprima testo/Mappa e override Solo Anteprima (tema Markdown).
- **Ponte host-pagina**: `WKScriptMessageHandler` più chiamate JS. È il contratto del secondo seam (vedi sotto).
- **Export**: `NSSavePanel` con riquadro accessorio (scala per PNG, sfondo trasparente, tema Chiaro/Scuro; ultimi valori ricordati per tipo di export); conferma nativa prima di sovrascrivere. I byte PNG/SVG arrivano dalla pagina. Il PDF A4 dell'Anteprima testo nasce dalla stampa di WKWebView. La Copia scrive sul pasteboard PNG 2x più SVG per i diagrammi, e HTML più RTF per l'Anteprima testo.
- **Libreria Excalidraw**: archivio globale persistito dall'app. Aprire un `.excalidrawlib` chiede conferma e ne aggiunge gli elementi alla Libreria, senza creare un Documento.
- **Aspetto**: segue `NSApp.effectiveAppearance`, con override globale persistito. A ogni cambio si spinge l'Aspetto a tutte le pagine.
- **Associazione delle estensioni**: Editor per tutte le estensioni; `LSHandlerRank` Default per `.excalidraw`, `.excalidrawlib`, `.puml`, `.plantuml`, `.pu`, `.mmd`, `.mermaid`, `.d2`, `.gv`; Alternate per `.md`, `.markdown` (UTI di sistema `net.daringfireball.markdown`) e `.dot`. `.svg`/`.png` non si registrano. "Imposta come predefinita" usa `NSWorkspace.setDefaultApplication`.
- **Controllo aggiornamenti**: all'avvio e ogni 24 ore `GET https://api.github.com/repos/mogui/hydragram/releases/latest` senza autenticazione; confronto di `tag_name` con `CFBundleShortVersionString`; errori di rete e rate limit ignorati in silenzio; banner una volta per sessione sulla finestra in primo piano; "Ignora questa versione" persistito.

### Moduli del frontend

- **Pagina Documento** (seam di test): una pagina per Documento che espone il contratto con l'host.
  - Host -> pagina: carica (Formato, contenuto, Layout, Opzioni Solo Anteprima, Aspetto); sostituisci il contenuto per una Ricarica, con le righe da evidenziare; imposta Layout; imposta un'Opzione di render; imposta l'Aspetto; richiedi un export (tipo, scala, sfondo trasparente, tema, solo selezione, incorpora scena); richiedi la Copia.
  - Pagina -> host: contenuto modificato; stato del render (ok, oppure errore con riga e messaggio); byte esportati; richiesta di aprire un link (Documento, web, altro file); stato della selezione Excalidraw.
- **Adattatori dei renderer**: interfaccia comune "Sorgente + opzioni + Aspetto -> SVG oppure errore con riga", riusata dall'Anteprima dei Formati e dai blocchi in linea del Markdown.
- **Direttive nel Sorgente**: funzioni pure per Formato che leggono il valore corrente di un'opzione dal Sorgente e producono il nuovo Sorgente quando un'opzione cambia.
  - Una direttiva esistente si modifica sul posto.
  - Una direttiva assente si inserisce in testa (dopo `@startuml` o `digraph {`), creando il contenitore se manca: frontmatter `config:` di Mermaid, frontmatter `markmap:`, `vars: { d2-config: {...} }`.
  - Il ritorno al default rimuove la riga e il contenitore rimasto vuoto; la direzione resta scritta.

  Catalogo:

| Formato | Opzioni | Dove |
|---|---|---|
| Mermaid | direzione, tema, aspetto a mano, motore di layout (`elk`/`dagre`) | intestazione `flowchart`, frontmatter `config:` |
| PlantUML | direzione, tema, aspetto a mano | righe dopo `@startuml` |
| D2 | direzione, motore di layout (`dagre`/`elk`/`tala`), tema, aspetto a mano | `direction:`, `vars.d2-config` |
| Graphviz DOT | direzione (`rankdir`), motore di layout (`layout`) | righe dopo `digraph {` |
| Excalidraw | griglia | `appState` del file |
| Markdown | Anteprima testo/Mappa, tema (Sistema, GitHub con `github-markdown-css`, Serif) | Solo Anteprima |
| Markdown | espansione iniziale della Mappa | frontmatter `markmap:` |

- **Precedenze dei renderer**:
  - PlantUML: l'API TeaVM accetta solo `dark` e `maxSvgSize`, e nel Sorgente vince l'ultima dichiarazione.
  - Mermaid: vale `initialize` < frontmatter `config:` < `%%{init}%%`.
  - D2: le opzioni API vincono su `vars.d2-config`.
  - DOT: vince sempre il Sorgente.
  - Excalidraw: le prop vincono su `appState`, e il tema non si salva nel file.
- **Editor del Sorgente**: CodeMirror 6 con linguaggi Lezer/`StreamLanguage`, `lint` per gli errori, decorazioni per le righe cambiate dopo la Ricarica e scroll sincronizzato con l'Anteprima testo tramite le righe dei token `markdown-it`.
- **Markdown**:
  - `markdown-it` con GFM, note a piè di pagina, callout GitHub e KaTeX; frontmatter nascosto;
  - `highlight.js` con un tema abbinato al tema Markdown;
  - blocchi diagramma resi in linea, con l'errore per singolo blocco;
  - HTML ripulito (es. DOMPurify);
  - immagini relative risolte sulla cartella del file;
  - Mappa con `markmap-view`, indipendente dal Layout.
- **Excalidraw**: `loadFromBlob` per `.excalidraw`, `.excalidraw.svg` e `.excalidraw.png`. Il salvataggio riscrive la stessa variante: per le varianti immagine con `exportEmbedScene` e le impostazioni di export dell'`appState` incorporato, indipendenti dall'Aspetto dell'app.
- **Aspetto scuro dei renderer**:

| Formato | Scuro |
|---|---|
| PlantUML | `dark: true`, anche con `!theme` nel Sorgente |
| Mermaid | senza tema nel Sorgente: `default` in chiaro, `dark` con `darkMode` in scuro; tema nel Sorgente: vince |
| D2 | chiaro: `theme-id` del Sorgente (default `Neutral default`); scuro: `dark-theme-id` del Sorgente, altrimenti `Dark Mauve` come `darkThemeID`; il cassetto scrive solo `theme-id` |
| Graphviz DOT | filtro CSS `invert(93%) hue-rotate(180deg)` |
| Excalidraw | prop `theme` |
| Markdown | varianti chiaro/scuro dei tre temi, tema `highlight.js` abbinato, `.markmap-dark`, blocchi in linea con le regole dei Formati |

### Distribuzione

- Nome visualizzato `Hydragram`, bundle id `io.github.mogui.hydragram`, repo e cask `hydragram`.
- Tap `mogui/homebrew-tap`; il cask dichiara `depends_on macos: ">= :tahoe"`.
- GitHub Action su tag `vX.Y.Z`: compila, firma con Developer ID e Hardened Runtime, notarizza con `notarytool`, applica lo staple, pubblica un `.zip` nella release, aggiorna versione e `sha256` del cask nel tap.

## Testing Decisions

- Un buon test esercita solo il comportamento esterno attraverso uno dei due seam: niente test su componenti interni, struttura DOM incidentale o chiamate a librerie.
- **Seam 1, contratto della Pagina Documento**: test con Playwright su WebKit headless, che caricano la pagina buildata e la guidano solo con i messaggi host -> pagina, osservando i messaggi pagina -> host e l'output reso.
  - Ogni Formato: un Sorgente valido produce un SVG; un Sorgente invalido produce un errore con la riga giusta e l'Anteprima mantiene l'ultimo render valido.
  - Opzioni di render: impostare, cambiare e riportare al default ogni opzione del catalogo produce il Sorgente atteso (direttiva modificata sul posto, inserita in testa, contenitore creato e rimosso) e un messaggio "contenuto modificato".
  - Ricarica: sostituire il contenuto evidenzia le righe cambiate e conserva scroll e cursore.
  - Markdown: GFM, callout, KaTeX, frontmatter nascosto, blocchi diagramma in linea con errore per blocco, HTML ripulito (nessuno `<script>` né gestore di eventi sopravvive), link instradati all'host con il tipo giusto.
  - Excalidraw: `.excalidraw.svg`/`.png` caricati e risalvati mantengono la scena; un file senza scena produce l'errore.
  - Aspetto: in scuro ogni renderer applica la sua regola; per Mermaid, un tema scritto nel Sorgente vince.
  - Export: i byte PNG/SVG sono validi, rispettano scala, sfondo trasparente e tema, coprono l'intero diagramma e vengono rifiutati quando c'è un errore.
- **Seam 2, Sessione del Documento**: test XCTest sul modello Swift puro, con watcher e orologio finti.
  - Ricarica silenziosa senza Modifiche non salvate; debounce delle scritture a raffica; undo della Ricarica.
  - Conflitto: banner, Ricarica (scarta), Mantieni le mie, poi `Cmd+S` che sovrascrive senza conferme.
  - Rename e salvataggio atomico seguiti come modifica; file eliminato con banner e ricreazione al salvataggio.
- Anche il registro dei Formati (estensione composta più lunga, estensioni rifiutate) si verifica attraverso la Sessione o l'apertura, non con test dedicati.
- Prior art: il repo non contiene ancora codice né test; questi due seam sono i primi.

## Out of Scope

- Annotazioni, screenshot annotati, export per agent.
- Markdown WYSIWYG: l'editing Markdown è Sorgente più Anteprima.
- Autocompletamento e LSP per i Formati testuali.
- Formati: draw.io, Marp e rese a slide del Markdown, LikeC4, Nomnoml, WaveDrom, Vega-Lite, Pikchr, Svgbob, DBML, BPMN, Structurizr, tldraw.
- `.excalidraw.md` di Obsidian, che si apre come Documento Markdown.
- Comando da terminale `hydragram`: l'apertura passa da `open FILE` e `open -a Hydragram FILE`.
- Estensione Quick Look e miniature in Finder.
- Distribuzione su Mac App Store.
- Aggiornamento in-app (Sparkle): si aggiorna con `brew upgrade --cask hydragram`.
- Override dell'Aspetto per singolo Documento.
- Lettura da stdin, server MCP, sottocomandi di render headless.

## Further Notes

- Prototipi da usare come riferimento visivo e di comportamento:
  - [palette-comandi.prototype.html](prototypes/palette-comandi.prototype.html), variante B (`?variant=B`): Palette comandi nella barra del titolo e chrome.
  - [opzioni-render.prototype.html](prototypes/opzioni-render.prototype.html), variante A (`?variant=A`): cassetto Opzioni di render.
- Dimensioni attese degli asset: PlantUML TeaVM più Viz.js circa 5-7 MB, D2 WASM circa 42 MB (init circa 330 ms, poi circa 12 ms per render), da caricare in modo lazy.
