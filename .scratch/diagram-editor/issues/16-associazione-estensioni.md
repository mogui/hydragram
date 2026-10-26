Type: grilling
Status: resolved
Assignee: Niko Usai
Blocked by: -
Map: [Diagram Editor](../map.md)

# Associazione delle estensioni

## Question

Per quali estensioni Hydragram si propone come app predefinita e per quali solo come alternativa in "Apri con" (es. `.md`, `.json` già gestite da altri), e come reagisce se un'altra app è già l'handler predefinito?

## Answer

Hydragram si registra come Editor (`CFBundleTypeRole`) per tutte le estensioni dei Formati v1, con questo `LSHandlerRank`:

| Estensioni | Rank | Motivo |
|---|---|---|
| `.excalidraw`, `.excalidrawlib` | Default | nessun altro handler nativo diffuso |
| `.puml`, `.plantuml`, `.pu`, `.mmd`, `.mermaid`, `.d2`, `.gv` | Default | nessun altro handler nativo diffuso |
| `.md`, `.markdown` | Alternate | già gestite da editor e IDE; UTI di sistema `net.daringfireball.markdown` |
| `.dot` | Alternate | collide con i template di Microsoft Word |

- Con Alternate Hydragram compare in "Apri con" senza prendere il doppio clic; la scelta esplicita dell'utente in Finder vince sempre sul rank.
- Con un altro handler già predefinito Hydragram non avvisa e non chiede nulla all'avvio. Il comando della Palette comandi "Imposta Hydragram come app predefinita..." mostra le estensioni da spuntare e usa `NSWorkspace.setDefaultApplication`, con la conferma di sistema.
- Un `.dot` che non è Graphviz (template Word) si apre come file illeggibile: banner di errore, nessuna scrittura.
- `.excalidraw.svg`/`.excalidraw.png` restano non registrate ([Varianti di file Excalidraw](13-varianti-excalidraw.md)).
