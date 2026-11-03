import mermaid from "mermaid";

export type Aspetto = "chiaro" | "scuro";

export type RenderResult = { svg: string } | { error: { line: number; message: string } };

/** Common renderer adapter contract: Sorgente + opzioni + Aspetto -> SVG or an error with its Sorgente line. */
export type Renderer = (sorgente: string, opzioni: Record<string, unknown>, aspetto: Aspetto) => Promise<RenderResult>;

mermaid.initialize({ startOnLoad: false });

let mermaidId = 0;

// Mermaid strips the frontmatter before parsing (same pattern as its own), so parser lines start after it.
const mermaidFrontmatter = /^-{3}\s*[\n\r](.*?)[\n\r]-{3}\s*[\n\r]+/s;

export const renderMermaid: Renderer = async (sorgente) => {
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

// D2 module (worker + WASM) is imported only on the first D2 render.
const renderD2: Renderer = async (...args) => (await import("./d2")).renderD2(...args);

export const renderers: Partial<Record<string, Renderer>> = { mermaid: renderMermaid, d2: renderD2 };
