/** Messages the Pagina Documento posts to the host (`webkit.messageHandlers.hydragram`). */
export type PageMessage =
  | { type: "contentChanged"; content: string }
  | { type: "renderState"; ok: true }
  | { type: "renderState"; ok: false; line: number; message: string };

/** Arguments of the host -> pagina `window.hydragram.load` call. */
export interface LoadArgs {
  format: string;
  content: string | null;
}

declare global {
  interface Window {
    webkit?: { messageHandlers: { hydragram: { postMessage(message: PageMessage): void } } };
    hydragram: { load(args: LoadArgs): void };
  }
}

export function postToHost(message: PageMessage) {
  window.webkit?.messageHandlers.hydragram.postMessage(message);
}
