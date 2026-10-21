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
Un Formato il cui sorgente è testo e si edita affiancato a un'Anteprima (PlantUML, Mermaid, D2, Markdown).
_Avoid_: formato code-based

**Formato canvas**:
Un Formato che si edita direttamente sul disegno, senza sorgente testuale visibile (Excalidraw).
_Avoid_: formato grafico, whiteboard

**Anteprima**:
La resa visiva del sorgente di un Documento in Formato testuale, aggiornata mentre si scrive.
_Avoid_: preview, render

**File recenti**:
L'elenco dei Documenti aperti di recente: l'unico punto di accesso ai file dentro l'app.
_Avoid_: cronologia, file browser, sidebar

**Palette comandi**:
Il pannello richiamato da tastiera per passare da un File recente all'altro e lanciare comandi: l'interfaccia principale dell'app al posto di menu e chrome.
_Avoid_: launcher, quick open, menu

**Annotazione**:
Un livello sovrapposto a un Documento (frecce, evidenziazioni, commenti) salvato separatamente, che non modifica il file sorgente.
_Avoid_: commento, markup
