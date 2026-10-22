Type: grilling
Status: resolved
Blocked by: -
Map: [Diagram Editor](../map.md)

# Modello di salvataggio e ricarica

## Question

Come si salvano i Documenti (`Cmd+S` esplicito o autosave) e come convivono le modifiche locali con la ricarica live da disco: rilevamento dei conflitti, cosa succede con modifiche non salvate, esiste una modalità viewer in cui l'editor è nascosto e il Documento si limita a seguire il file?

## Answer

- Salvataggio solo esplicito con `Cmd+S`, con indicatore nativo di Modifiche non salvate; regola uguale per tutti i Formati, Excalidraw compreso.
- Ricarica senza Modifiche non salvate: silenziosa, conserva scroll, cursore e zoom/pan dell'Anteprima.
- Conflitto: banner non bloccante "Il file è cambiato su disco" con **Ricarica** (scarta le modifiche locali) e **Mantieni le mie**; finché non si sceglie, Sorgente e Anteprima restano sulla versione locale. Dopo "Mantieni le mie", il `Cmd+S` successivo sovrascrive senza ulteriori conferme.
- Nessuna modalità viewer o read-only: il viewer è un Layout (solo Anteprima / affiancato / solo Sorgente), cambiabile da Palette comandi o scorciatoia; l'editing resta sempre possibile.
- Layout ricordato per file nei File recenti; default affiancato.
- Sorgente invalido o scritture a raffica: l'Anteprima mostra l'ultimo render valido con un indicatore d'errore di parsing; Ricarica con debounce di circa 150 ms.
- File rinominato o spostato: il Documento lo segue e aggiorna titolo e File recenti. Un salvataggio atomico (temp + rename) è una modifica, non una cancellazione.
- File cancellato: il Documento resta aperto con il contenuto in memoria e un banner "File eliminato"; `Cmd+S` lo ricrea.
- Chiusura o uscita con Modifiche non salvate: prompt standard macOS "Salvare le modifiche?"; nessun ripristino dei buffer al riavvio.
- La Ricarica è un passo annullabile: `Cmd+Z` torna alla versione precedente, che diventa Modifiche non salvate.
- Dopo una Ricarica, le righe cambiate nella Sorgente si evidenziano per qualche secondo (solo Formati testuali); nessun diff nell'Anteprima né in Excalidraw.
- Finestre in background: Ricarica silenziosa, nessun focus, notifica o badge sul Dock.
