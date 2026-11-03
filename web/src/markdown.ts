import markdownItKatex from "@vscode/markdown-it-katex";
import DOMPurify from "dompurify";
import hljs from "highlight.js/lib/common";
import "highlight.js/styles/default.css";
import "katex/dist/katex.min.css";
import MarkdownIt from "markdown-it";
import footnote from "markdown-it-footnote";
import frontMatter from "markdown-it-front-matter";
import githubAlerts from "markdown-it-github-alerts";
import taskLists from "markdown-it-task-lists";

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

/** Renders a Markdown Sorgente as the sanitized HTML of the Anteprima testo. */
export function renderMarkdown(sorgente: string): string {
  return DOMPurify.sanitize(md.render(sorgente), { USE_PROFILES: { html: true, mathMl: true, svg: true } });
}
