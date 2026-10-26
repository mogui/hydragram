# AppKit con una WKWebView per Documento, renderer tutti in webview

L'app è una shell AppKit basata su `NSDocument`, che gestisce finestra, barra del titolo custom, tabbing, file, watching e Palette comandi. Ogni Documento ha una sola WKWebView che contiene il Sorgente in CodeMirror 6 e l'Anteprima, oppure Excalidraw per il Formato canvas. Tutti i renderer girano nella webview, senza processi esterni: PlantUML come build JS TeaVM con Viz.js, D2 in WASM, Mermaid in JS. Le ragioni sono tre. Solo AppKit offre l'architettura documento nativa e il controllo della titlebar richiesto dal chrome. Una sola webview per Documento evita di sincronizzare editor nativo e Anteprima a ogni battuta. Renderer tutti in webview significano un unico modello di rendering, nessun binario extra da firmare e gli stessi renderer riusabili nell'Anteprima Markdown.

## Considered Options

- Tauri: WebKit di sistema e bundle minimo, ma l'architettura documento andrebbe riscritta a mano e mancano precedenti maturi con Excalidraw.
- Electron: circa 121 MB di runtime e nessuna architettura documento.
- SwiftUI `DocumentGroup`: poco controllo su finestra e titlebar.
- Editor nativo (NSTextView, tree-sitter): mancano grammatiche per PlantUML e D2, e servirebbe sincronizzare due mondi.
- Sidecar (D2 come binario Go, PlantUML su JVM o native-image): da 40 a 142 MB in più, gestione dei processi, licenza GPL per il native-image.
