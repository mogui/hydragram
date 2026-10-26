# Diagram Editor

App desktop macOS per aprire ed editare singoli file di diagrammi e testo, senza gestione di progetti o cartelle.

## Language

**Documento**:
Un singolo file aperto nell'app, di un solo Formato.
_Avoid_: progetto, workspace, file (quando si intende il file aperto)

**Formato**:
Il tipo di contenuto di un Documento (es. Excalidraw, Mermaid, D2, Markdown).
_Avoid_: linguaggio, tipo file

**Formato testuale**:
Un Formato il cui sorgente è testo e si edita affiancato a un'Anteprima (PlantUML, Mermaid, D2, Graphviz DOT, Markdown).
_Avoid_: formato code-based

**Formato canvas**:
Un Formato che si edita direttamente sul disegno, senza sorgente testuale visibile (Excalidraw).
_Avoid_: formato grafico, whiteboard

**Anteprima**:
La resa visiva del sorgente di un Documento in Formato testuale, aggiornata mentre si scrive.
_Avoid_: preview, render

**Anteprima testo**:
L'Anteprima di un Documento Markdown resa come testo formattato.
_Avoid_: preview HTML, vista normale

**Mappa**:
L'Anteprima di un Documento Markdown resa come mappa mentale dei suoi titoli, alternativa all'Anteprima testo.
_Avoid_: markmap, mindmap, vista mappa, modalità mappa

**Opzioni di render**:
Le impostazioni di un Documento che cambiano l'aspetto dell'Anteprima (direzione, tema, motore di layout, aspetto a mano): scritte nel Sorgente quando il Formato sa esprimerle, altrimenti applicate solo all'Anteprima.
_Avoid_: impostazioni, config, stile, opzioni di resa

**Sorgente**:
Il testo di un Documento in Formato testuale, così come è scritto nel file.
_Avoid_: codice, editor, buffer

**Layout**:
La disposizione di un Documento in Formato testuale: solo Anteprima, Sorgente e Anteprima affiancate, oppure solo Sorgente.
_Avoid_: modalità viewer, vista

**Modifiche non salvate**:
Lo stato di un Documento il cui contenuto in memoria differisce dal file su disco per modifiche fatte nell'app.
_Avoid_: dirty, bozza

**Ricarica**:
L'aggiornamento di un Documento con il contenuto del file cambiato su disco da un altro processo.
_Avoid_: refresh, sync, live reload

**Conflitto**:
La situazione in cui il file cambia su disco mentre il Documento ha Modifiche non salvate.
_Avoid_: merge, collisione

**File recenti**:
L'elenco dei Documenti aperti di recente: l'unico punto di accesso ai file dentro l'app.
_Avoid_: cronologia, file browser, sidebar

**Palette comandi**:
Il pannello richiamato da tastiera per passare da un File recente all'altro e lanciare comandi: l'interfaccia principale dell'app al posto di menu e chrome.
_Avoid_: launcher, quick open, menu

**Aspetto**:
Il modo chiaro o scuro dell'app, che segue macOS salvo una scelta globale dell'utente, e con cui si rendono anche le Anteprime.
_Avoid_: tema (riservato ai temi dei renderer), dark mode

**Libreria**:
La raccolta globale di elementi Excalidraw riutilizzabili, condivisa da tutti i Documenti Excalidraw e alimentata aprendo file di libreria.
_Avoid_: library, raccolta, stencil

**Annotazione**:
Un livello sovrapposto a un Documento (frecce, evidenziazioni, commenti) salvato separatamente, che non modifica il file sorgente.
_Avoid_: commento, markup
