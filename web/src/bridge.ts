import type { TemaEditor } from "./tema-sorgente";
/** Messages the Pagina Documento posts to the host (`webkit.messageHandlers.hydragram`). */
export type PageMessage =
  /** `window.hydragram` is defined: the host may call `load`. */
  | { type: "ready" }
  | { type: "contentChanged"; content: string }
  | { type: "renderState"; ok: true }
  | { type: "renderState"; ok: false; line: number; message: string }
  /** A link clicked in the Anteprima testo: `web` for any non-file URL, `file` (a `file://` URL) for local links.
   *  The host tells a Documento (a supported Formato) from a Libreria file and from other files (`LinkDestination`). */
  | { type: "openLink"; kind: "web" | "file"; url: string }
  /** Current Opzioni di render read from the Sorgente; `disabled` maps an option to the note shown instead of its control. */
  | { type: "renderOptions"; values: Record<string, string | boolean>; disabled: Record<string, string> }
  /** The Excalidraw scene changed (not on selection, zoom or scroll). */
  | { type: "sceneChanged" }
  /** The file cannot be opened (an Excalidraw file without a valid scene). */
  | { type: "openError"; message: string }
  /** The user changed the Libreria in a Documento Excalidraw: the whole Libreria, as v2 library items. */
  | { type: "libreriaChanged"; items: unknown[] }
  /** Stato della selezione Excalidraw: how many elements are selected. */
  | { type: "selezione"; elementi: number };

/** Layout of a Documento in Formato testuale: solo Anteprima, Affiancato, solo Sorgente. */
export type Layout = "anteprima" | "affiancato" | "sorgente";

/** Arguments of the host -> pagina `window.hydragram.load` call. */
export interface LoadArgs {
  format: string;
  /** The Sorgente; for Excalidraw the file's bytes in base64. */
  content: string | null;
  layout: Layout;
  /** `file://` URL of the Documento's folder, ending in `/`; `null` for a Documento without a file. */
  folder: string | null;
  aspetto: Aspetto;
  /** Solo Anteprima settings of the file that differ from their default, by option id (Markdown `anteprimaMarkdown`, `temaMarkdown`). */
  soloAnteprima: Record<string, string>;
  /** Excalidraw: the global Libreria, as v2 library items (`[]` for other Formati). */
  libreria: unknown[];
  /** Global theme of the Sorgente; missing means GitHub. */
  temaEditor?: TemaEditor;
  /** Light or dark variant of the Sorgente, independent of the Anteprima; missing means `aspetto`. */
  aspettoEditor?: Aspetto;
}

/** Light or dark mode of the app, in which the Anteprima is drawn. */
export type Aspetto = "chiaro" | "scuro";

/** Arguments of the host -> pagina `window.hydragram.reload` call (Ricarica). */
export interface ReloadArgs {
  content: string;
  /** 1-based lines of `content` to highlight. */
  changedLines: number[];
}

/** Arguments of the host -> pagina `window.hydragram.setRenderOption` call. */
export interface RenderOptionArgs {
  id: string;
  value: string | boolean;
}

/** Arguments of the host -> pagina `window.hydragram.export` call. */
export interface ExportArgs {
  tipo: "png" | "svg";
  /** PNG only: 1, 2 or 3. */
  scala: number;
  sfondoTrasparente: boolean;
  aspetto: Aspetto;
  /** Excalidraw only: the scene embedded in the image (`.excalidraw.png`/`.excalidraw.svg`). */
  incorporaScena: boolean;
  /** Excalidraw only: only the selected elements. */
  soloSelezione: boolean;
}

/** Byte esportati, base64-encoded, or the render error that rejects the export. */
export type ExportResult = { data: string } | { error: { line: number; message: string } };

declare global {
  interface Window {
    webkit?: { messageHandlers: { hydragram: { postMessage(message: PageMessage): void } } };
    hydragram: {
      load(args: LoadArgs): void;
      reload(args: ReloadArgs): void;
      setLayout(layout: Layout): void;
      /** The folder of the file a Documento without a file was saved as (`file://` URL ending in `/`). */
      setFolder(folder: string): void;
      setRenderOption(args: RenderOptionArgs): void;
      setAspetto(aspetto: Aspetto): void;
      /** Applies the global theme of the Sorgente. */
      setTemaEditor(tema: TemaEditor): void;
      /** Light or dark variant of the Sorgente, independent of the Anteprima. */
      setAspettoEditor(aspetto: Aspetto): void;
      export(args: ExportArgs): Promise<ExportResult>;
      /** Copia Anteprima of the Anteprima testo: its HTML, from which the host also derives the RTF. */
      copia(): Promise<{ html: string }>;
      /** Redraws the Anteprima testo in its light variant before the print to PDF; `setAspetto` restores it. */
      preparaPdf(): Promise<void>;
      /** Excalidraw: the file's new bytes in base64, written by Cmd+S. */
      save(): Promise<string>;
      /** Excalidraw: the Libreria changed in another Documento. */
      setLibreria(items: unknown[]): void;
    };
  }
}

export function postToHost(message: PageMessage) {
  window.webkit?.messageHandlers.hydragram.postMessage(message);
}
