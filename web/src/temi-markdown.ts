import githubDark from "github-markdown-css/github-markdown-dark.css?inline";
import githubLight from "github-markdown-css/github-markdown-light.css?inline";
import hljsDark from "highlight.js/styles/dark.css?inline";
import hljsDefault from "highlight.js/styles/default.css?inline";
import hljsGithubDark from "highlight.js/styles/github-dark.css?inline";
import hljsGithub from "highlight.js/styles/github.css?inline";
import type { Aspetto } from "./bridge";

// One sheet at a time: the light and dark variants style the same selectors.
const sheet = document.createElement("style");
document.head.append(sheet);

/** Applies the Markdown theme (Sistema, GitHub, Serif) in `aspetto` to the Anteprima testo and the Mappa. */
export function applyTemaMarkdown(anteprimaTesto: HTMLElement, mappa: HTMLElement, tema: string, aspetto: Aspetto) {
  const scuro = aspetto === "scuro";
  const github = tema === "GitHub";
  sheet.textContent = github ? (scuro ? githubDark + hljsGithubDark : githubLight + hljsGithub) : scuro ? hljsDark : hljsDefault;
  anteprimaTesto.classList.toggle("markdown-body", github);
  anteprimaTesto.dataset.tema = tema.toLowerCase();
  mappa.classList.toggle("markmap-dark", scuro);
}
