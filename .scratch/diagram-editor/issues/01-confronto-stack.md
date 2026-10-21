Type: research
Status: resolved
Blocked by: -
Map: [Diagram Editor](../map.md)

# Confronto stack: Swift+WKWebView, Tauri, Electron

## Question

Per un'app macOS personale che ospita renderer JS (Excalidraw, Mermaid) più PlantUML e D2 offline, come si confrontano Swift/SwiftUI con WKWebView, Tauri ed Electron su: supporto document-based app e tabbing nativo delle finestre, registrazione degli handler per estensioni, file watching, dimensione del bundle e memoria, notarizzazione, embedding di processi esterni o WASM, maturità dell'integrazione di Excalidraw?

## Answer

- Document-based: solo Swift ha un'architettura documento nativa (`DocumentGroup`/`NSDocument`: menu File, stato modificato, undo). Tauri ed Electron offrono solo primitive di finestra; Electron ha `setRepresentedFilename`/`setDocumentEdited`, Tauri non le espone nel builder.
- Tabbing nativo disponibile in tutti e tre: `NSWindow.tabbingIdentifier` (Swift), `tabbingIdentifier` in config/builder (Tauri), `tabbingIdentifier` + `new-window-for-tab` (Electron).
- Handler per estensioni: tutti e tre generano `CFBundleDocumentTypes`/UTI in Info.plist (Tauri `bundle.fileAssociations` + `RunEvent::Opened`; electron-builder `fileAssociations` + `open-file`).
- File watching: `NSFilePresenter` non vede le scritture non coordinate di un agent esterno, quindi servono DispatchSource/FSEvents. Tauri: plugin fs `watch` (crate `notify`). Electron: `fs.watch` (kqueue/FSEvents). Il salvataggio atomico (rename) richiede di osservare la directory o rifare il watch in tutti e tre.
- Bundle: Swift e Tauri usano il WebKit di sistema (Tauri minimo < 600KB); il runtime Electron v45 darwin-arm64 pesa circa 121 MB zippato. Gli asset dei renderer sono uguali per tutti. Non esistono misure ufficiali di memoria.
- Notarizzazione: requisiti Apple identici (Developer ID, Hardened Runtime, `notarytool`). Tauri ed electron-builder la automatizzano con env `APPLE_*`; Swift usa Xcode/notarytool.
- Renderer offline senza processi esterni: D2 ha un build WASM ufficiale (`@d2lang/d2`), PlantUML pubblica un build browser TeaVM (`plantuml.js`) oltre al jar e a un binario nativo GraalVM macOS arm64. Sidecar possibili ovunque (Swift `Process`, Tauri `externalBin` con capability, Electron `child_process` fuori da ASAR).
- Excalidraw: componente React (peer React 17-19) con font da self-hostare via `EXCALIDRAW_ASSET_PATH`. Precedenti maturi: ExcalidrawZ (SwiftUI + WKWebView, circa 1.5k stelle) e il plugin Obsidian (Electron, circa 7.8k stelle), entrambi su fork di Excalidraw. Per Tauri si trovano solo progetti amatoriali, ma gira sullo stesso WKWebView di ExcalidrawZ.

Dettagli: [confronto-stack.md](../research/confronto-stack.md)
