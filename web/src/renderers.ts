import mermaid from "mermaid";
import type { Aspetto } from "./bridge";

export type RenderResult = { svg: string } | { error: { line: number; message: string } };

/** Common renderer adapter contract: Sorgente + opzioni + Aspetto -> SVG or an error with its Sorgente line. */
export type Renderer = (sorgente: string, opzioni: Record<string, unknown>, aspetto: Aspetto) => Promise<RenderResult>;

mermaid.initialize({ startOnLoad: false });

let mermaidId = 0;

// Mermaid strips the frontmatter before parsing (same pattern as its own), so parser lines start after it.
const mermaidFrontmatter = /^-{3}\s*[\n\r](.*?)[\n\r]-{3}\s*[\n\r]+/s;

// The Aspetto goes through `initialize`, so a theme in the Sorgente (frontmatter or `%%{init}%%`) wins.
export const renderMermaid: Renderer = async (sorgente, _opzioni, aspetto) => {
  const scuro = aspetto === "scuro";
  mermaid.initialize({ startOnLoad: false, theme: scuro ? "dark" : "default", darkMode: scuro });
  try {
    const { svg } = await mermaid.render(`mermaid-${++mermaidId}`, sorgente);
    return { svg };
  } catch (error) {
    const parserLine = (error as any)?.hash?.line;
    const frontmatterLines = sorgente.match(mermaidFrontmatter)?.[0].split("\n").length ?? 1;
    const line = typeof parserLine === "number" ? parserLine + frontmatterLines : 1;
    return { error: { line, message: String((error as Error)?.message ?? error) } };
  }
};

// One Viz.js (Graphviz WASM) instance, shared by DOT and PlantUML, loaded on first use.
let viz: ReturnType<typeof import("@viz-js/viz").instance> | undefined;
const vizInstance = () => (viz ??= import("@viz-js/viz").then((m) => m.instance()));

let plantuml: Promise<typeof import("@plantuml/core")> | undefined;
const loadPlantuml = () =>
  (plantuml ??= (async () => {
    (globalThis as any).PLANTUML_VIZ = { instance: vizInstance };
    await Promise.all([
      import("@plantuml/core/themes.js"),
      import("@plantuml/core/emoji.js"),
      import("@plantuml/core/openiconic.js"),
    ]);
    return import("@plantuml/core");
  })());

// In scuro the bundled themes switch on `$PUML_MODE`, not on the `dark` option: the line is added after
// `@startuml` for the render only, and error lines past it are mapped back to the Sorgente.
export const renderPlantuml: Renderer = async (sorgente, _opzioni, aspetto) => {
  const { renderToString } = await loadPlantuml();
  const scuro = aspetto === "scuro";
  const lines = sorgente.split(/\r\n|\r|\n/);
  const start = lines.findIndex((line) => /^\s*@start/.test(line)) + 1;
  if (scuro) lines.splice(start, 0, '!$PUML_MODE = "dark"');
  const svg = await new Promise<string>((resolve, reject) => renderToString(lines, resolve, reject, { dark: scuro })).catch(
    (error) => ({ error: { line: 1, message: String(error) } }),
  );
  if (typeof svg !== "string") return svg;
  const result = plantumlError(svg) ?? { svg };
  if (scuro && "error" in result && result.error.line > start) result.error.line--;
  return result;
};

// TeaVM PlantUML reports syntax errors as a successful SVG that echoes the Sorgente under "[From textarea (line N) ]".
function plantumlError(svg: string): RenderResult | undefined {
  const texts = [...new DOMParser().parseFromString(svg, "image/svg+xml").querySelectorAll("text")]
    .map((text) => text.textContent?.trim() ?? "")
    .filter(Boolean);
  const marker = texts.findIndex((text) => /^\[From .* \(line \d+\) \]$/.test(text));
  if (marker < 0) return undefined;
  const line = Number(texts[marker].match(/\(line (\d+)\)/)![1]);
  const message = texts.at(-1)!;
  const included = message.match(/^cannot include (.+)$/)?.[1];
  if (!included) return { error: { line, message } };
  return {
    error: {
      line,
      message: included.startsWith("<")
        ? `Libreria standard PlantUML non inclusa: ${included}`
        : `Inclusione di file non supportata: ${included}`,
    },
  };
}

// DOT has no dark rendering: in scuro the SVG carries an inverting filter on its root.
export const renderDot: Renderer = async (sorgente, _opzioni, aspetto) => {
  const result = (await vizInstance()).render(sorgente, { format: "svg" });
  if (result.status === "success") {
    const svg = result.output!;
    return { svg: aspetto === "scuro" ? svg.replace("<svg", '<svg style="filter: invert(93%) hue-rotate(180deg)"') : svg };
  }
  const message = result.errors.find((error) => error.level === "error")?.message ?? "Errore Graphviz";
  return { error: { line: Number(message.match(/in line (\d+)/)?.[1] ?? 1), message } };
};

// D2 module (worker + WASM) is imported only on the first D2 render.
const renderD2: Renderer = async (...args) => (await import("./d2")).renderD2(...args);

export const renderers: Partial<Record<string, Renderer>> = {
  mermaid: renderMermaid,
  plantuml: renderPlantuml,
  dot: renderDot,
  d2: renderD2,
};
