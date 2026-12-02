import { base64Of, bytesOf } from "./base64";
import {
  CaptureUpdateAction,
  Excalidraw,
  exportToBlob,
  exportToSvg,
  getSceneVersion,
  loadFromBlob,
  serializeAsJSON,
} from "@excalidraw/excalidraw";
import "@excalidraw/excalidraw/index.css";
import type { AppState, ExcalidrawImperativeAPI, LibraryItems } from "@excalidraw/excalidraw/types";
import { createElement } from "react";
import { createRoot } from "react-dom/client";
import type { Aspetto, ExportArgs } from "./bridge";

// Fonts are served from the bundle (`dist/fonts`, copied by vite.config.ts), never from the CDN.
(window as { EXCALIDRAW_ASSET_PATH?: string }).EXCALIDRAW_ASSET_PATH = new URL("./", location.href).href;

/** The file variant, recognised from its bytes; saving rewrites the same one. */
type Variant = "json" | "svg" | "png";

const MIME: Record<Variant, string> = { json: "application/json", svg: "image/svg+xml", png: "image/png" };

export interface Canvas {
  /** The file's new bytes in base64, in the variant it was opened as. */
  save(): Promise<string>;
  /** Byte esportati in base64: the whole scene or only the selection, never zoom or scroll. */
  export(args: ExportArgs): Promise<string>;
  /** Ricarica: replaces the scene, keeping zoom and scroll, as one undoable step. */
  reload(content: string): Promise<void>;
  setAspetto(aspetto: Aspetto): void;
  setGriglia(on: boolean): void;
  /** Replaces the Libreria (changed in another Documento), without reporting it back. */
  setLibreria(items: unknown[]): void;
  destroy(): void;
}

interface Callbacks {
  /** The scene changed (elements or a saved option): not on selection, zoom or scroll. */
  onSceneChanged(): void;
  onGriglia(on: boolean): void;
  /** The user changed the Libreria: the whole Libreria, as v2 library items. */
  onLibreriaChanged(items: unknown[]): void;
  /** How many elements are selected, on every change of that number. */
  onSelezione(elementi: number): void;
  /** A link of an element was clicked. */
  onLink(href: string): void;
}

const theme = (aspetto: Aspetto) => (aspetto === "scuro" ? "dark" : "light");

async function image(variant: "svg" | "png", { elements, appState, files }: Parameters<typeof exportToSvg>[0]) {
  if (variant === "svg") return base64Of(new TextEncoder().encode((await exportToSvg({ elements, appState, files })).outerHTML));
  const png = await exportToBlob({ elements, appState, files, mimeType: MIME.png });
  return base64Of(new Uint8Array(await png.arrayBuffer()));
}

function variantOf(bytes: Uint8Array): Variant {
  if (bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47) return "png";
  return new TextDecoder().decode(bytes.subarray(0, 64)).trimStart().startsWith("<") ? "svg" : "json";
}

/** Throws when the file holds no valid scene. */
async function scene(content: string) {
  const bytes = bytesOf(content);
  const variant = variantOf(bytes);
  const data = await loadFromBlob(new Blob([bytes], { type: MIME[variant] }), null, null);
  return { variant, ...data };
}

/** Mounts the Excalidraw canvas on the file's scene; rejects when the file holds no valid scene. */
export async function openCanvas(
  container: HTMLElement,
  content: string,
  aspetto: Aspetto,
  libreria: unknown[],
  callbacks: Callbacks,
): Promise<Canvas> {
  let draw = () => {};
  const { variant, elements, appState, files } = await scene(content);
  // Image variants are rewritten with the export settings embedded in the file, whatever the app's Aspetto.
  const exportSettings: Partial<AppState> = {
    exportBackground: appState.exportBackground,
    exportScale: appState.exportScale,
    exportWithDarkMode: appState.exportWithDarkMode,
    exportEmbedScene: true,
  };

  // Excalidraw leaves the key repeats of Space unhandled while panning: WebKit hands them to AppKit, which beeps.
  const space = (event: KeyboardEvent) => {
    if (event.key === " " && !(event.target as Element).closest?.("input, textarea, [contenteditable]")) event.preventDefault();
  };
  document.addEventListener("keydown", space, true);
  const root = createRoot(container);
  let current = aspetto;
  let sceneVersion = getSceneVersion(elements);
  let griglia = appState.gridModeEnabled;
  /** Set while the Libreria given by the host applies: Excalidraw normalises its items, that echo is not a user change. */
  let applyingLibreria = 0;
  let selezione = 0;
  /** Set while a Ricarica applies: its own onChange is not a modification. */
  let reloading = false;
  const api = await new Promise<ExcalidrawImperativeAPI>((resolve) => {
    draw = () =>
      root.render(
        createElement(Excalidraw, {
          initialData: { elements, appState: { ...appState, theme: theme(current) }, files },
          excalidrawAPI: resolve,
          theme: theme(current),
          // The language of the Mac, as the app: Italian, otherwise English.
          langCode: navigator.language.startsWith("it") ? "it-IT" : "en",
          UIOptions: { canvasActions: { loadScene: false, saveToActiveFile: false, export: false, saveAsImage: false } },
          onLinkOpen: (element, event) => {
            // Links to an element of the scene stay in the canvas.
            if (URL.canParse(element.link!) && new URL(element.link!).searchParams.has("element")) return;
            event.preventDefault();
            callbacks.onLink(element.link!);
          },
          onLibraryChange: (items) => {
            if (!applyingLibreria) callbacks.onLibreriaChanged(JSON.parse(JSON.stringify(items)));
          },
          onChange: (sceneElements, state) => {
            const version = getSceneVersion(sceneElements);
            const changed = version !== sceneVersion || state.gridModeEnabled !== griglia;
            if (state.gridModeEnabled !== griglia) callbacks.onGriglia(state.gridModeEnabled);
            const selected = Object.values(state.selectedElementIds).filter(Boolean).length;
            if (selected !== selezione) callbacks.onSelezione((selezione = selected));
            sceneVersion = version;
            griglia = state.gridModeEnabled;
            if (changed && !reloading) callbacks.onSceneChanged();
          },
        }),
      );
    draw();
  });
  callbacks.onGriglia(appState.gridModeEnabled);
  const setLibreria = async (items: unknown[]) => {
    applyingLibreria++;
    await api.updateLibrary({ libraryItems: items as LibraryItems, merge: false }).catch(() => undefined);
    setTimeout(() => applyingLibreria--);
  };
  await setLibreria(libreria);

  return {
    async save() {
      const elements = api.getSceneElements();
      const files = api.getFiles();
      const current = { ...api.getAppState(), ...exportSettings };
      if (variant === "json") return base64Of(new TextEncoder().encode(serializeAsJSON(elements, current, files, "local")));
      return image(variant, { elements, appState: current, files });
    },
    export({ tipo, scala, sfondoTrasparente, aspetto, incorporaScena, soloSelezione }) {
      const state = api.getAppState();
      // Text bound to a selected shape or arrow is not in the selection, but belongs to it (as upstream's includeBoundTextElement).
      const selected = (id: string | null) => !!id && state.selectedElementIds[id];
      const elements = api
        .getSceneElements()
        .filter((element) => !soloSelezione || selected(element.id) || ("containerId" in element && selected(element.containerId)));
      const appState = {
        ...state,
        exportScale: scala,
        exportBackground: !sfondoTrasparente,
        exportWithDarkMode: aspetto === "scuro",
        exportEmbedScene: incorporaScena,
      };
      return image(tipo, { elements, appState, files: api.getFiles() });
    },
    async reload(content) {
      const next = await scene(content).catch(() => undefined);
      if (!next) return;
      api.addFiles(Object.values(next.files));
      reloading = true;
      api.updateScene({
        elements: next.elements,
        appState: { gridModeEnabled: next.appState.gridModeEnabled, viewBackgroundColor: next.appState.viewBackgroundColor },
        captureUpdate: CaptureUpdateAction.IMMEDIATELY,
      });
      sceneVersion = getSceneVersion(api.getSceneElementsIncludingDeleted());
      griglia = api.getAppState().gridModeEnabled;
      setTimeout(() => (reloading = false));
    },
    setAspetto(nuovo) {
      current = nuovo;
      draw();
    },
    setGriglia(on) {
      api.updateScene({ appState: { gridModeEnabled: on }, captureUpdate: CaptureUpdateAction.IMMEDIATELY });
    },
    setLibreria: (items) => void setLibreria(items),
    destroy() {
      document.removeEventListener("keydown", space, true);
      root.unmount();
    },
  };
}
