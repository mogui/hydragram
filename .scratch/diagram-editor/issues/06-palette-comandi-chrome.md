Type: prototype
Status: resolved
Blocked by: -
Map: [Diagram Editor](../map.md)

# Palette comandi e chrome minimo

## Question

Come appare e si comporta la Palette comandi (keybinding, ricerca fuzzy nei File recenti, elenco dei comandi, azioni sul Documento corrente) e quanto chrome resta nella finestra di un Documento (toggle sorgente/Anteprima, indicatori di errore e stato di salvataggio)?

## Answer

Prototipo: [palette-comandi.prototype.html](../prototypes/palette-comandi.prototype.html), variante B (`?variant=B`) scelta. Da includere nella spec.

- Palette comandi nella barra del titolo: la pillola del titolo diventa il campo di ricerca, con un menu a tendina sotto.
- Scorciatoie: `⌘K` apre la Palette comandi; `⌘⇧P` la apre già filtrata sui comandi (`>` precompilato); `⌘\` passa al Layout successivo; `⌘P` resta alla stampa nativa.
- Contenuto: un unico elenco, File recenti sopra e Comandi sotto; `>` mostra solo i comandi; ricerca fuzzy su nome e cartella; il Documento corrente è escluso dai risultati.
- Barra del titolo, nell'ordine: semafori con il pallino di Modifiche non salvate; pillola con Formato, nome, cartella e "Modificato", ambra in caso di Conflitto; controllo Layout a tre stati (assente per Excalidraw); pulsante Esporta `⇪`; pallino di stato dell'Anteprima (verde, oppure rosso con il numero di riga dell'errore).
- Esporta: icona presente per tutti i Formati, apre un menu contestuale con le stesse voci di export della Palette comandi, da un'unica lista. I formati di export per ciascun Formato restano in "Dettagli dell'export per Formato".
- Conflitto e file eliminato: banner con le azioni sotto la barra del titolo, oltre alla pillola ambra.
- Nessuna toolbar né barra di stato in basso.
- Comandi v1: Layout (Solo Anteprima, Affiancato, Solo Sorgente, Successivo), Salva, Esporta PNG, Esporta SVG, Copia Anteprima negli appunti (`⇧⌘C`), Nuovo Documento, Apri, Mostra nel Finder, Copia percorso del file, Ricarica da disco, Rimuovi dai File recenti.
- Menu nativo macOS standard e minimo (App, File, Modifica, Vista, Finestra), con gli stessi comandi della Palette comandi.
- Barra del titolo estesa da [Pannello delle opzioni del Formato nel chrome](11-pannello-opzioni-formato.md): pulsante `⚙︎` per il cassetto Opzioni di render accanto a Esporta, indicatore `◐ n` nella pillola.
