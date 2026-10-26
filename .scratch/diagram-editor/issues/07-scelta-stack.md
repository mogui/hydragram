Type: grilling
Status: resolved
Blocked by: 01, 02
Map: [Diagram Editor](../map.md)

# Scelta dello stack

## Question

Quale stack si adotta per la v1, alla luce del confronto tra stack e delle opzioni di rendering offline?

## Answer

- Shell: Swift + WKWebView, con base AppKit `NSDocument`/`NSWindowController`; SwiftUI via `NSHostingView` solo per le viste interne.
- Lato nativo: finestra, barra del titolo custom, tabbing, file, watching (FSEvents/DispatchSource), Palette comandi.
- Una WKWebView per Documento: Sorgente in CodeMirror 6 (highlighting con Lezer/`StreamLanguage`, errori con `lint`, decorazioni per le righe cambiate dopo la Ricarica) e Anteprima nella stessa webview; Excalidraw per il Formato canvas.
- Renderer tutti in webview, senza processi esterni: PlantUML build JS TeaVM con Viz.js, D2 WASM `@d2lang/d2`, Mermaid JS.
- Excalidraw: pacchetto npm upstream `@excalidraw/excalidraw`, font self-hosted via `EXCALIDRAW_ASSET_PATH`.
- Frontend: TypeScript + Vite, incluso nel bundle `.app` e servito via `WKURLSchemeHandler` con schema custom (`app://`).
- macOS minimo: 26 (Tahoe).

ADR: [0001-appkit-una-webview-per-documento.md](../../../docs/adr/0001-appkit-una-webview-per-documento.md)
