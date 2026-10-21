# Confronto stack: Swift/SwiftUI + WKWebView, Tauri 2, Electron

Ricerca per il ticket `01-confronto-stack`. Data: 2026-10-21. Solo fatti e trade-off; la scelta spetta a un ticket di grilling successivo.

## Sintesi comparativa

| Criterio | Swift/SwiftUI + WKWebView | Tauri 2 | Electron |
|---|---|---|---|
| Document-based app | Nativa: `DocumentGroup` / `NSDocument` [A1][A2] | Nessuna architettura documento; finestre e stato a mano [T6] | Nessuna architettura documento; primitive `setRepresentedFilename`, `setDocumentEdited` [E1] |
| Tabbing nativo | AppKit `NSWindow.tabbingIdentifier` [A3] | `tabbingIdentifier` in config / `tabbing_identifier()` sul builder [T5] | `tabbingIdentifier`, `addTabbedWindow`, evento `new-window-for-tab` [E1][E2] |
| Handler estensioni | `CFBundleDocumentTypes` / UTI in Info.plist [A1] | `bundle.fileAssociations` -> `CFBundleDocumentTypes`, `UTExportedTypeDeclarations`; evento `RunEvent::Opened` [T2][T7][T8] | electron-builder `fileAssociations` -> `CFBundleDocumentTypes`; evento `open-file` [E3][E4] |
| File watching | `DispatchSource` file-system object, FSEvents; `NSFilePresenter` non vede scritture non coordinate [A4][A5] | `tauri-plugin-fs` `watch`/`watchImmediate`, feature `watch`, crate `notify` [T3][T9] | Node `fs.watch` (kqueue per file, FSEvents per directory su macOS) [E5] |
| Bundle | Nessun motore incluso: WebKit di sistema | Nessun motore incluso; "minimal app < 600KB" [T4] | Chromium + Node inclusi: zip runtime darwin-arm64 v45.0.0 = 120,7 MB [E6] |
| Notarizzazione | Xcode / `notarytool` [A6] | Integrata nel `tauri build` via env `APPLE_*` [T1] | electron-builder con `@electron/notarize`, Hardened Runtime di default [E7][E8] |
| Sidecar | `Process` / helper tool embedded [A7][A8] | `bundle.externalBin` + plugin shell con capability [T10] | `child_process` / `utilityProcess`; binari fuori da ASAR [E9][E10] |
| WASM | Supportato da WebKit (stesso motore di Safari) [T11] | Idem, e' WKWebView [T11] | Chromium |
| Excalidraw | Precedente: ExcalidrawZ (SwiftUI + WKWebView) [X4] | Solo progetti amatoriali trovati [X6] | Precedente maturo: plugin Excalidraw di Obsidian (Electron) [X5] |

## 1. Document-based app e tabbing nativo

### Swift/SwiftUI
- `DocumentGroup` e' "a scene that enables support for opening, creating, and saving documents"; su macOS "this includes document-based menu support, including the ability to open multiple documents" [A1].
- I modelli devono conformarsi a `FileDocument` (value type, undo registrato automaticamente) o `ReferenceFileDocument` (reference type, undo a carico dell'app) [A1][A9].
- Esiste una variante "file viewer" di `DocumentGroup` per tipi solo da visualizzare [A1].
- `NSDocument` (AppKit) "manages its window's edited status and is set up to perform undo and redo operations"; fa parte della triade `NSDocument` / `NSDocumentController` / `NSWindowController` [A2].
- Il tabbing usa `NSWindow.tabbingIdentifier` / `allowsAutomaticWindowTabbing` di AppKit [A3] (riferimenti Apple citati anche nel sorgente di tao [T6]).
- Trade-off: le finestre di documento, il menu File, "Open Recent", lo stato modificato e il titolo con l'icona proxy arrivano dal framework. Il contenuto e' pero' una `WKWebView` dentro la finestra, e il bridge Swift <-> JS si scrive a mano.

### Tauri 2
- `WindowConfig.tabbing_identifier`: "Windows with matching tabbing identifiers will be grouped together. If the tabbing identifier is not set, automatic tabbing will be disabled." Disponibile anche come `WebviewWindowBuilder::tabbing_identifier()` [T5].
- `WebviewWindowBuilder` non ha metodi per il represented filename o lo stato "document edited" [T12]. tao (il windowing di Tauri) espone `set_is_document_edited` e `set_tabbing_identifier` nell'estensione macOS [T6].
- Tauri non offre un modello di documento: apertura, salvataggio, file recenti e gestione delle finestre per Documento sono a carico dell'app.

### Electron
- `BrowserWindow` accetta `tabbingIdentifier`; `win.addTabbedWindow(win)` "Adds a window as a tab on this window"; l'evento `new-window-for-tab` parte quando si clicca il pulsante "+" nativo, che "is only visible if the current BrowserWindow has a tabbingIdentifier", e "You must create a window in this handler in order for macOS tabbing to work as expected" [E1][E2].
- `win.setRepresentedFilename(path)` mostra l'icona del file nella barra del titolo; `win.setDocumentEdited(bool)` gestisce l'indicatore di modifica [E1].
- `app.addRecentDocument(path)` aggiunge alla lista dei documenti recenti gestita dal sistema [E4].
- Come Tauri, nessuna architettura documento: le primitive ci sono, l'orchestrazione e' a carico dell'app.

## 2. Registrazione degli handler per estensioni

- **Swift**: i tipi si dichiarano in Info.plist (`CFBundleDocumentTypes`, UTI esportati o importati); quando l'utente apre un file dal Finder, il sistema cerca l'UTI registrato corrispondente all'estensione [A1].
- **Tauri**: `bundle.fileAssociations` con `ext`, `name` (-> `CFBundleTypeName`), `role` (-> `CFBundleTypeRole`, default `Editor`), `mimeType`, `exportedType` (-> `UTExportedTypeDeclarations`) [T2]. L'apertura arriva come `RunEvent::Opened { urls }` (macOS, iOS, Android) [T7]. Esempio ufficiale: `examples/file-associations` [T8].
- **Electron** (via electron-builder): `fileAssociations` corrisponde a `CFBundleDocumentTypes`, con `ext`, `name`, `role` (`Editor`/`Viewer`/`Shell`/`None`), `isPackage` (`LSTypeIsPackage`), `rank` (`LSHandlerRank`, default `Default`) [E3]. A runtime, evento `open-file` di `app`, con `event.preventDefault()` per gestirlo [E4].
- Tutti e tre scrivono le stesse chiavi Info.plist: il comportamento verso Finder e "Apri con" non cambia. Cambia solo la quantita' di codice glue.

## 3. File watching (ricarica live)

- **Swift**: `DispatchSource.makeFileSystemObjectSource(fileDescriptor:eventMask:queue:)` crea una sorgente per eventi del file system su un file descriptor [A5]. `NSFilePresenter` notifica solo le modifiche fatte tramite `NSFileCoordinator`: "Your presenter objects are not notified about changes made directly using low-level read and write calls to the file" [A4]. Per un agent esterno (es. Claude Code) che scrive con chiamate normali, `NSFilePresenter` da solo non basta e serve un watcher di basso livello (DispatchSource o FSEvents).
- **Tauri**: `tauri-plugin-fs` espone `watch` (con debounce) e `watchImmediate`; richiede la feature Cargo `watch`, il permesso `fs:allow-watch` e uno scope sui path ("Permissions alone do not grant a scope") [T3]. Internamente usa i crate `notify` 8 e `notify-debouncer-full` [T9]. In alternativa si usa `notify` direttamente in Rust.
- **Electron**: `fs.watch` di Node: "On macOS, this uses kqueue(2) for files and FSEvents for directories"; l'API "is not 100% consistent across platforms" [E5].
- Comune a tutti: chi salva in modo atomico (scrive un file temporaneo e lo rinomina) cambia l'inode, quindi conviene osservare la directory padre o rifare il watch dopo un evento di rename. `DispatchSource` espone eventi `rename`/`delete` nella event mask [A5]; Node segnala che i watch dipendono dagli inode [E5].

## 4. Dimensione del bundle e memoria

- **Electron**: include Chromium e Node. Lo zip del runtime `electron-v45.0.0-darwin-arm64.zip` pesa 120.706.020 byte, circa 121 MB compressi [E6]. Il modello multi-processo e' quello di Chromium: "Electron inherits its multi-process architecture from Chromium" [E11]. Ogni finestra ha un renderer process, e la memoria cresce con le finestre per Documento.
- **Tauri**: usa la webview di sistema, "a minimal Tauri app can be less than 600KB in size" [T4]. Su macOS "Tauri uses WebKit on macOS (through WKWebView)", e WebKit si aggiorna con il sistema operativo [T11]. Un Core process gestisce uno o piu' WebView process [T13].
- **Swift + WKWebView**: stesso motore di Tauri (WebKit di sistema), senza runtime Rust; il bundle e' il binario Swift piu' gli asset JS.
- Il peso degli asset dei renderer e' lo stesso nei tre stack, e su Tauri e Swift domina il bundle. Dimensioni dei pacchetti (non del codice effettivamente incluso dopo il bundling):
  - `@excalidraw/excalidraw` 0.18.1: 46,8 MB non compressi su npm [X1].
  - `mermaid` 12.2.0: 122,3 MB non compressi su npm, con piu' distribuzioni [X2].
  - `@terrastruct/d2` 0.1.33 (WASM): 59,8 MB non compressi su npm [X3]; CLI `d2-v0.9.0-macos-arm64.tar.gz` 17,1 MB [P3].
  - PlantUML v1.2026.9: `plantuml-1.2026.9.jar` 30,0 MB (serve una JVM), `native-plantuml-macos-arm64` 55,1 MB (zip), `js-plantuml` 31,8 MB (zip) [P1].
- Nelle fonti primarie consultate non ci sono misure ufficiali di memoria a runtime, ne' per Tauri ne' per Electron. Andrebbero misurate con un prototipo.

## 5. Notarizzazione

- Requisiti Apple, uguali per tutti: firma Developer ID, Hardened Runtime, tutti gli eseguibili firmati, invio con `notarytool` o Xcode 14+ ("the Apple notary service no longer accepts uploads from altool") [A6].
- **Swift**: flusso nativo Xcode (Archive -> Organizer -> Developer ID) o `notarytool` da CLI [A6][A8].
- **Tauri**: `signingIdentity`, `hardenedRuntime` (default `true`), `entitlements` in `bundle.macOS` [T2]. Notarizzazione automatica con `APPLE_API_ISSUER`/`APPLE_API_KEY`/`APPLE_API_KEY_PATH` oppure `APPLE_ID`/`APPLE_PASSWORD`/`APPLE_TEAM_ID`; per la CI `APPLE_CERTIFICATE` (.p12 base64) [T1]. La pagina di firma non tratta la firma dei sidecar [T1].
- **Electron** (electron-builder): `hardenedRuntime` "is a prerequisite for notarization", default `true` per `darwin`; integrazione `@electron/notarize` con credenziali API key, Apple ID o profilo keychain [E7]. `entitlementsInherit` regola gli entitlement dei binari annidati, mentre gli helper Chromium ricevono `allow-jit` [E7]. La documentazione Electron rimanda a `@electron/osx-sign` e `@electron/notarize` [E8].

## 6. Processi esterni (sidecar) e WASM

### Opzioni per i renderer (indipendenti dallo stack)
- **Mermaid** ed **Excalidraw**: JS puro nella webview.
- **D2**: D2.js "enables running D2 directly in browsers and Node environments through WebAssembly"; il pacchetto nuovo e' `@d2lang/d2`, mentre `@terrastruct/d2` resta come compatibilita' [P2]. In alternativa, il binario CLI come sidecar [P3].
- **PlantUML**: tre vie ufficiali nella release v1.2026.9 [P1]:
  - il jar, che richiede una JVM;
  - un binario nativo GraalVM per macOS arm64 (`native-plantuml-macos-arm64`) [P4];
  - un build browser TeaVM (`plantuml.js`, "single engine file") con stdlib e `viz-global.js` affiancati, piu' un build Wasm GC sperimentale [P5].
  - La release v1.2026.9 aggiunge `PLANTUML_FILE_LOADER` per gli `!include` locali nel motore browser [P1].
- Quindi tutti e quattro i Formati testuali e il Formato canvas possono girare dentro la webview senza processi esterni. La fedelta' di PlantUML TeaVM rispetto al jar non e' verificata qui.

### Per stack
- **Swift**: `Process` lancia un sottoprocesso; in un'app sandboxed i figli ereditano la sandbox [A7]. Apple documenta l'embedding di un command-line tool come helper, anche per la distribuzione Developer ID [A8]. Gli asset web si servono con `loadFileURL(_:allowingReadAccessTo:)` [A10] o con un `WKURLSchemeHandler` registrato sulla `WKWebViewConfiguration` per uno schema custom [A11].
- **Tauri**: `bundle.externalBin`; ogni binario serve con suffisso `-$TARGET_TRIPLE`; si lancia da Rust con `app.shell().sidecar("nome")` o da JS con `Command.sidecar("binaries/nome")`. Serve una capability `shell:allow-execute`/`shell:allow-spawn` con `"sidecar": true`, e gli argomenti vanno validati nella capability [T10].
- **Electron**: `child_process` di Node oppure `utilityProcess.fork` [E9]. Dentro un archivio ASAR solo `execFile` puo' eseguire binari, ed estrae in un file temporaneo; i binari vanno quindi lasciati fuori (asar unpack o extraResources) [E10].

## 7. Maturita' dell'integrazione di Excalidraw

- `@excalidraw/excalidraw` e' un componente React ("exported as a component to be directly embedded in your project"), con peer dependency `react`/`react-dom` `^17.0.2 || ^18.2.0 || ^19.0.0` [X1][X7].
- Offline: i font vengono scaricati dalla CDN per default; per il self-hosting si copia la cartella fonts negli asset e si imposta `window.EXCALIDRAW_ASSET_PATH` [X7]. Questo vale per tutti e tre gli stack.
- Utility per l'I/O dei file: `serializeAsJSON`, `loadFromBlob`, piu' export e restore [X8].
- Il browserslist di produzione del pacchetto esclude `safari < 14.1` [X9]: WebKit moderno e' un target dichiarato.
- Il componente richiede comunque una toolchain JS (bundler) in tutti e tre gli stack: in Swift la pagina React e' un progetto web separato caricato nella WKWebView.
- Precedenti:
  - **Swift + WKWebView**: ExcalidrawZ, "Excalidraw app for mac. Powered by pure SwiftUI", 1.512 stelle, attivo a ottobre 2026; usa un fork del core Excalidraw (`chocoford/excalidraw`, branch `ExcalidrawZ-core`) e `WKWebView` [X4].
  - **Electron**: obsidian-excalidraw-plugin, 7.763 stelle, attivo a ottobre 2026, gira nell'app desktop Obsidian "Electron-based" [X5][X10]. Usa un fork (`@zsviczian/excalidraw` 0.18.x) con React 19 [X5].
  - **Tauri**: la ricerca GitHub "excalidraw tauri" restituisce solo progetti con 0 stelle [X6]. Tecnicamente il motore e' lo stesso WKWebView di ExcalidrawZ [T11].
- Entrambi i precedenti maturi usano un fork di Excalidraw invece del pacchetto npm upstream [X4][X5]. Le ragioni non sono documentate nelle fonti consultate.

## Trade-off principali

- **Swift**: UX documento e tabbing nativi gratis e bundle minimo. Il costo e' un bridge Swift <-> JS fatto a mano (message handler, scheme handler) e due toolchain (Xcode + bundler JS).
- **Tauri**: bundle piccolo, stesso WebKit di Swift, sidecar e notarizzazione integrati nella CLI, una sola UI web. Il modello documento e il represented filename restano da costruire, e c'e' un sistema di permessi/capability da configurare.
- **Electron**: ecosistema Node piu' maturo e precedente Excalidraw piu' robusto; Chromium uniforme e indipendente dalla versione di macOS. Il costo e' circa 120 MB di runtime e un processo renderer per finestra; anche qui il modello documento va costruito a mano.

## Fonti

- [A1] Apple, DocumentGroup: https://developer.apple.com/documentation/swiftui/documentgroup
- [A2] Apple, NSDocument: https://developer.apple.com/documentation/appkit/nsdocument
- [A3] Apple, NSWindow.tabbingIdentifier: https://developer.apple.com/documentation/appkit/nswindow/1644704-tabbingidentifier
- [A4] Apple, NSFilePresenter: https://developer.apple.com/documentation/foundation/nsfilepresenter
- [A5] Apple, DispatchSource.makeFileSystemObjectSource: https://developer.apple.com/documentation/dispatch/dispatchsource/makefilesystemobjectsource(filedescriptor:eventmask:queue:)
- [A6] Apple, Notarizing macOS software before distribution: https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution
- [A7] Apple, Process: https://developer.apple.com/documentation/foundation/process
- [A8] Apple, Embedding a helper tool in a sandboxed app: https://developer.apple.com/documentation/xcode/embedding-a-helper-tool-in-a-sandboxed-app
- [A9] Apple, FileDocument: https://developer.apple.com/documentation/swiftui/filedocument
- [A10] Apple, WKWebView.loadFileURL: https://developer.apple.com/documentation/webkit/wkwebview/loadfileurl(_:allowingreadaccessto:)
- [A11] Apple, WKURLSchemeHandler: https://developer.apple.com/documentation/webkit/wkurlschemehandler
- [T1] Tauri, macOS code signing: https://v2.tauri.app/distribute/sign/macos/
- [T2] Tauri, Configuration reference: https://v2.tauri.app/reference/config/
- [T3] Tauri, File System plugin: https://v2.tauri.app/plugin/file-system/
- [T4] Tauri, What is Tauri: https://v2.tauri.app/start/
- [T5] Tauri source, `crates/tauri-utils/src/config.rs` (tabbing_identifier) e `crates/tauri/src/webview/webview_window.rs`: https://github.com/tauri-apps/tauri/tree/dev/crates
- [T6] tao source, `src/platform/macos.rs`: https://github.com/tauri-apps/tao/blob/dev/src/platform/macos.rs
- [T7] Tauri source, `crates/tauri/src/app.rs` (`RunEvent::Opened`): https://github.com/tauri-apps/tauri/blob/dev/crates/tauri/src/app.rs
- [T8] Tauri, esempio file-associations: https://github.com/tauri-apps/tauri/tree/dev/examples/file-associations
- [T9] tauri-plugin-fs Cargo.toml: https://github.com/tauri-apps/plugins-workspace/blob/v2/plugins/fs/Cargo.toml
- [T10] Tauri, Embedding external binaries (sidecar): https://v2.tauri.app/develop/sidecar/
- [T11] Tauri, Webview versions: https://v2.tauri.app/reference/webview-versions/
- [T12] docs.rs, tauri WebviewWindowBuilder: https://docs.rs/tauri/latest/tauri/webview/struct.WebviewWindowBuilder.html
- [T13] Tauri, Process model: https://v2.tauri.app/concept/process-model/
- [E1] Electron, BrowserWindow / BaseWindow API: https://www.electronjs.org/docs/latest/api/browser-window
- [E2] Electron source docs, `docs/api/base-window.md` (`new-window-for-tab`): https://github.com/electron/electron/blob/main/docs/api/base-window.md
- [E3] electron-builder source, `FileAssociation.ts`: https://github.com/electron-userland/electron-builder/blob/master/packages/app-builder-lib/src/options/FileAssociation.ts
- [E4] Electron, app API (`open-file`, `addRecentDocument`): https://www.electronjs.org/docs/latest/api/app
- [E5] Node.js, `fs.watch` Caveats/Availability: https://nodejs.org/api/fs.html#caveats
- [E6] Electron release v45.0.0 (asset sizes via GitHub API): https://github.com/electron/electron/releases/tag/v45.0.0
- [E7] electron-builder source, `macOptions.ts` (hardenedRuntime, notarize, entitlementsInherit): https://github.com/electron-userland/electron-builder/blob/master/packages/app-builder-lib/src/options/macOptions.ts
- [E8] Electron, Code Signing: https://www.electronjs.org/docs/latest/tutorial/code-signing
- [E9] Electron, utilityProcess: https://www.electronjs.org/docs/latest/api/utility-process
- [E10] Electron, ASAR archives: https://www.electronjs.org/docs/latest/tutorial/asar-archives
- [E11] Electron, Process model: https://www.electronjs.org/docs/latest/tutorial/process-model
- [X1] npm `@excalidraw/excalidraw` 0.18.1 (`npm view`): https://www.npmjs.com/package/@excalidraw/excalidraw
- [X2] npm `mermaid` 12.2.0: https://www.npmjs.com/package/mermaid
- [X3] npm `@terrastruct/d2` 0.1.33: https://www.npmjs.com/package/@terrastruct/d2
- [X4] ExcalidrawZ: https://github.com/chocoford/ExcalidrawZ
- [X5] obsidian-excalidraw-plugin: https://github.com/zsviczian/obsidian-excalidraw-plugin
- [X6] Ricerca GitHub "excalidraw tauri" (2026-10-21): https://github.com/search?q=excalidraw+tauri&type=repositories
- [X7] Excalidraw docs, Installation: https://docs.excalidraw.com/docs/@excalidraw/excalidraw/installation
- [X8] Excalidraw docs, Utils: https://docs.excalidraw.com/docs/@excalidraw/excalidraw/api/utils
- [X9] Excalidraw source, `packages/excalidraw/package.json` (browserslist): https://github.com/excalidraw/excalidraw/blob/master/packages/excalidraw/package.json
- [X10] Obsidian API, `obsidian.d.ts` ("Electron-based desktop app"): https://github.com/obsidianmd/obsidian-api/blob/master/obsidian.d.ts
- [P1] PlantUML release v1.2026.9: https://github.com/plantuml/plantuml/releases/tag/v1.2026.9
- [P2] D2.js README: https://github.com/terrastruct/d2/blob/master/d2js/js/README.md
- [P3] D2 release v0.9.0: https://github.com/terrastruct/d2/releases/tag/v0.9.0
- [P4] PlantUML `docs/BUILDING.md` (native image GraalVM): https://github.com/plantuml/plantuml/blob/master/docs/BUILDING.md
- [P5] PlantUML `src/main/teavm/README.md`: https://github.com/plantuml/plantuml/blob/master/src/main/teavm/README.md
