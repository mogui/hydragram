// Imported with import() only when a D2 Documento needs it; fetches the 40 MB WASM on first import.
// `d2.wasm` and `wasm_exec.js` come from the package's node build (its browser build inlines the WASM
// in an 11 MB JS bundle). The WASM runs on the main thread: in a WebKit worker it overflows the stack.
import "../node_modules/@d2lang/d2/dist/node-esm/wasm_exec.js";
import wasmUrl from "../node_modules/@d2lang/d2/dist/node-esm/d2.wasm?url";
import type { Renderer } from "./renderers";

type D2Wasm = { compile(json: string): string; render(json: string): string };

const ready: Promise<D2Wasm> = (async () => {
  const go = new (globalThis as any).Go();
  const { instance } = await WebAssembly.instantiateStreaming(fetch(wasmUrl), go.importObject);
  go.run(instance);
  return (globalThis as any).d2;
})();

function call(json: string): any {
  const response: { data?: any; error?: { message: string } } = JSON.parse(json);
  if (response.error) throw new Error(response.error.message);
  return response.data;
}

// d2 errors are a JSON list of `{errmsg: "index:LINE:COL: message"}`; only the first one is reported.
function firstError(message: string) {
  try {
    const errmsg: string = JSON.parse(message)[0].errmsg;
    const match = errmsg.match(/^index:(\d+):\d+: (.*)$/s);
    return match ? { line: Number(match[1]), message: match[2] } : { line: 1, message: errmsg };
  } catch {
    return { line: 1, message };
  }
}

/** D2 theme 200: Dark Mauve, the dark theme when the Sorgente sets no `dark-theme-id`. */
const darkMauve = 200;

// One theme per Aspetto, never both: no `prefers-color-scheme` media query in the SVG.
export const renderD2: Renderer = async (sorgente, _opzioni, aspetto) => {
  const d2 = await ready;
  try {
    const compiled = call(await d2.compile(JSON.stringify({ fs: { index: sorgente }, options: {} })));
    const { darkThemeID, ...renderOptions } = compiled.renderOptions;
    if (aspetto === "scuro") renderOptions.themeID = darkThemeID ?? darkMauve;
    const base64 = call(await d2.render(JSON.stringify({ diagram: compiled.diagram, options: { ...renderOptions, noXMLTag: true } })));
    return { svg: new TextDecoder().decode(Uint8Array.from(atob(base64), (c) => c.charCodeAt(0))) };
  } catch (error) {
    return { error: firstError(String((error as Error).message ?? error)) };
  }
};
