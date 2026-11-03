import markdownItKatex from "@vscode/markdown-it-katex";
import DOMPurify from "dompurify";
import hljs from "highlight.js/lib/common";
import "katex/dist/katex.min.css";
import MarkdownIt from "markdown-it";
import footnote from "markdown-it-footnote";
import frontMatter from "markdown-it-front-matter";
import githubAlerts from "markdown-it-github-alerts";
import taskLists from "markdown-it-task-lists";
import type { Aspetto } from "./bridge";
import { type RenderResult, renderers } from "./renderers";

// CommonJS module with `exports.default`: the bundler hands over the whole `exports` object.
const katex = (markdownItKatex as unknown as { default?: typeof markdownItKatex }).default ?? markdownItKatex;

const md = new MarkdownIt({
  html: true,
  linkify: true,
  highlight: (code, lang) => (hljs.getLanguage(lang) ? hljs.highlight(code, { language: lang }).value : ""),
})
  .use(taskLists)
  .use(footnote)
  .use(githubAlerts)
  .use(katex)
  // The frontmatter is hidden: the plugin consumes it and renders nothing.
  .use(frontMatter, () => {});

/** A diagram block of the Sorgente; `line` is the 1-based Sorgente line of its first content line. */
type Diagramma = { format: string; sorgente: string; line: number };

// Every block carries its first Sorgente line (1-based), for the scroll sync with the Sorgente.
md.core.ruler.push("data-line", (state) => {
  for (const token of state.tokens) {
    if (token.block && token.map && token.nesting >= 0) token.attrSet("data-line", String(token.map[0] + 1));
  }
});

// Diagram blocks become placeholders, filled after sanitization by the renderer adapters.
const fence = md.renderer.rules.fence!;
md.renderer.rules.fence = (tokens, idx, options, env: { diagrammi: Diagramma[] }, self) => {
  const token = tokens[idx];
  const format = token.info.trim().split(/\s+/)[0];
  if (!renderers[format]) return fence(tokens, idx, options, env, self);
  env.diagrammi.push({ format, sorgente: token.content, line: token.map![0] + 2 });
  return `<div class="diagramma" data-diagramma="${env.diagrammi.length - 1}" data-line="${token.map![0] + 1}"></div>\n`;
};

let folder: string | null = null;

// Runs in DOMPurify's inert document, so no image is fetched before its src is rewritten.
// Local images are served by the host on app://file/<path>; anything else is never fetched (no network).
DOMPurify.addHook("afterSanitizeAttributes", (node) => {
  if (node.nodeName !== "IMG") return;
  const img = node as HTMLImageElement;
  const src = img.getAttribute("src") ?? "";
  if (src.startsWith("data:")) return;
  const url = URL.canParse(src) ? new URL(src) : folder ? new URL(src, folder) : undefined;
  img.removeAttribute("src");
  if (url?.protocol === "file:") img.setAttribute("src", `app://file${url.pathname}`);
  else img.setAttribute("data-non-caricata", "");
});

// Per container: the Anteprima testo and the off-screen copies of Copia Anteprima never cancel each other.
const renderTokens = new WeakMap<HTMLElement, number>();
// Results of the previous render per container, reused so unchanged blocks don't flicker at every keystroke.
const caches = new WeakMap<HTMLElement, Map<string, Promise<RenderResult>>>();

/** Renders a Markdown Sorgente into the Anteprima testo: sanitized HTML, then each diagram block in place. */
/** `documentFolder` is the `file://` URL of the Documento's folder that relative images resolve on; diagram blocks render in `aspetto`. */
/** Resolves when every diagram block is in place. */
export function renderMarkdown(container: HTMLElement, sorgente: string, documentFolder: string | null, aspetto: Aspetto) {
  const token = (renderTokens.get(container) ?? 0) + 1;
  renderTokens.set(container, token);
  const cache = caches.get(container) ?? new Map<string, Promise<RenderResult>>();
  folder = documentFolder;
  const env = { diagrammi: [] as Diagramma[] };
  const html = md.render(sorgente, env);
  container.innerHTML = DOMPurify.sanitize(html, { USE_PROFILES: { html: true, mathMl: true, svg: true } });
  for (const img of container.querySelectorAll("img[data-non-caricata]")) img.replaceWith(img.getAttribute("alt") ?? "");
  const next = new Map<string, Promise<RenderResult>>();
  const placed: Promise<void>[] = [];
  for (const el of container.querySelectorAll<HTMLElement>("[data-diagramma]")) {
    const diagramma = env.diagrammi[Number(el.dataset.diagramma)];
    if (!diagramma) continue;
    const key = `${diagramma.format}\n${aspetto}\n${diagramma.sorgente}`;
    const result = next.get(key) ?? cache.get(key) ?? renderers[diagramma.format]!(diagramma.sorgente, {}, aspetto);
    next.set(key, result);
    placed.push(result.then((result) => {
      if (token !== renderTokens.get(container)) return;
      if ("svg" in result) {
        el.innerHTML = result.svg;
      } else {
        el.classList.add("diagramma-errore");
        // Clamped to the block, like the Sorgente diagnostics: an error at EOF points at the last line.
        const righe = diagramma.sorgente.replace(/\n$/, "").split("\n").length;
        const riga = diagramma.line + Math.min(Math.max(result.error.line, 1), righe) - 1;
        el.textContent = `Riga ${riga}: ${result.error.message}`;
      }
    }));
  }
  caches.set(container, next);
  return Promise.all(placed).then(() => {});
}
