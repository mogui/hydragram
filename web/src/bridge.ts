/** Messages the Pagina Documento posts to the host (`webkit.messageHandlers.hydragram`). */
export type PageMessage =
  | { type: "contentChanged"; content: string }
  | { type: "renderState"; ok: true }
  | { type: "renderState"; ok: false; line: number; message: string }
  /** A link clicked in the Anteprima testo: `web` for any non-file URL, `file` (a `file://` URL) for local links. */
  | { type: "openLink"; kind: "web" | "file"; url: string };

/** Layout of a Documento in Formato testuale: solo Anteprima, Affiancato, solo Sorgente. */
export type Layout = "anteprima" | "affiancato" | "sorgente";

/** Arguments of the host -> pagina `window.hydragram.load` call. */
export interface LoadArgs {
  format: string;
  content: string | null;
  layout: Layout;
  /** `file://` URL of the Documento's folder, ending in `/`; `null` for a Documento without a file. */
  folder: string | null;
  aspetto: Aspetto;
}

/** Light or dark mode of the app, in which the Anteprima is drawn. */
export type Aspetto = "chiaro" | "scuro";

/** Arguments of the host -> pagina `window.hydragram.reload` call (Ricarica). */
export interface ReloadArgs {
  content: string;
  /** 1-based lines of `content` to highlight. */
  changedLines: number[];
}

declare global {
  interface Window {
    webkit?: { messageHandlers: { hydragram: { postMessage(message: PageMessage): void } } };
    hydragram: { load(args: LoadArgs): void; reload(args: ReloadArgs): void; setLayout(layout: Layout): void; setAspetto(aspetto: Aspetto): void };
  }
}

export function postToHost(message: PageMessage) {
  window.webkit?.messageHandlers.hydragram.postMessage(message);
}
