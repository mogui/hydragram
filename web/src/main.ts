import { isolateHistory } from "@codemirror/commands";
import { markdown, markdownLanguage } from "@codemirror/lang-markdown";
import { lintGutter, setDiagnostics } from "@codemirror/lint";
import { Annotation, Compartment, type Extension, StateEffect, StateField } from "@codemirror/state";
import { Decoration, type DecorationSet } from "@codemirror/view";
import { EditorView, basicSetup } from "codemirror";
import { type Aspetto, postToHost } from "./bridge";
import { d2Language } from "./d2-language";
import { directives } from "./directives";
import { exportImage } from "./export";
import { dotLanguage } from "./dot-language";
import type { Canvas } from "./excalidraw";
import { mappa } from "./mappa";
import { renderMarkdown } from "./markdown";
import { mermaidLanguage } from "./mermaid-language";
import { plantumlLanguage } from "./plantuml-language";
import { renderers } from "./renderers";
import { syncScroll } from "./scroll-sync";
import { type TemaEditor, temaSorgente } from "./tema-sorgente";
import { applyTemaMarkdown } from "./temi-markdown";
import { zoomPan } from "./zoom-pan";
import "./style.css";

const sorgente = document.createElement("div");
sorgente.className = "sorgente";
const anteprima = document.createElement("div");
anteprima.className = "anteprima";
anteprima.dataset.testid = "anteprima";
const zoomPanAnteprima = zoomPan(anteprima);
const anteprimaTesto = document.createElement("div");
anteprimaTesto.className = "anteprima-testo";
anteprimaTesto.dataset.testid = "anteprima";

const mappaEl = document.createElement("div");
mappaEl.className = "mappa";
mappaEl.dataset.testid = "mappa";
const resaMappa = mappa(mappaEl);

let folder: string | null = null;
/** Solo Anteprima settings of the Documento: never written in the Sorgente, so never a contentChanged. */
let soloAnteprima: Record<string, string> = {};
const soloAnteprimaIds = ["anteprimaMarkdown", "temaMarkdown"];
const anteprimaMarkdown = () => (soloAnteprima.anteprimaMarkdown === "Mappa" ? "mappa" : "testo");

/** Hands a link to the host: relative links resolve against the Documento's folder. */
function openLink(href: string) {
  const url = URL.canParse(href) ? new URL(href) : folder ? new URL(href, folder) : undefined;
  if (!url) return;
  if (url.protocol !== "file:") return postToHost({ type: "openLink", kind: "web", url: url.href });
  url.hash = "";
  postToHost({ type: "openLink", kind: "file", url: url.href });
}

// Links never navigate the page: the host opens them (in-page anchors excepted).
document.addEventListener("click", (event) => {
  const link = (event.target as Element).closest("a");
  const href = link?.getAttribute("href") ?? link?.getAttribute("xlink:href");
  if (!href || href.startsWith("#")) return;
  event.preventDefault();
  openLink(href);
});

syncScroll(() => editor, anteprimaTesto, () => format === "markdown" && document.body.dataset.layout === "affiancato");

const languages: Partial<Record<string, Extension>> = {
  mermaid: mermaidLanguage,
  markdown: markdown({ base: markdownLanguage }),
  plantuml: plantumlLanguage,
  dot: dotLanguage,
  d2: d2Language,
};


let editor: EditorView | undefined;
/** The Excalidraw canvas of a Documento Excalidraw. */
let canvas: Canvas | undefined;
let canvasToken = 0;
/** The Libreria given by the host, for the canvas being mounted. */
let libreria: unknown[] = [];
let format = "";
let aspetto: Aspetto = "chiaro";
let temaEditor: TemaEditor = "github";
/** The Sorgente has its own light or dark variant, independent of the Anteprima. */
let aspettoEditor: Aspetto = "chiaro";
const temaCorrente = () => temaSorgente(aspettoEditor, temaEditor);
/** Light or dark theme of the Sorgente, swapped when the Aspetto changes. */
const tema = new Compartment();
let renderToken = 0;
let righeCambiateTimer: ReturnType<typeof setTimeout> | undefined;

/** Marks the transaction that applies a Ricarica, which the host already knows about. */
const ricarica = Annotation.define<boolean>();
const setRigheCambiate = StateEffect.define<number[]>();
const rigaCambiata = Decoration.line({ attributes: { class: "riga-cambiata", "data-riga-cambiata": "" } });
const righeCambiate = StateField.define<DecorationSet>({
  create: () => Decoration.none,
  update(decorations, tr) {
    for (const effect of tr.effects) {
      if (!effect.is(setRigheCambiate)) continue;
      const lines = effect.value.filter((line) => line >= 1 && line <= tr.state.doc.lines);
      return Decoration.set(lines.map((line) => rigaCambiata.range(tr.state.doc.line(line).from)), true);
    }
    return decorations.map(tr.changes);
  },
  provide: (field) => EditorView.decorations.from(field),
});

/** Replaces only the differing middle of `old`, so the cursor and the scroll position stay where they are. */
function minimalChange(old: string, next: string) {
  let from = 0;
  while (from < old.length && from < next.length && old[from] === next[from]) from++;
  let end = 0;
  while (end < old.length - from && end < next.length - from && old[old.length - 1 - end] === next[next.length - 1 - end]) end++;
  return { from, to: old.length - end, insert: next.slice(from, next.length - end) };
}

/** Highlights the 1-based `lines` for 3 s, as after a Ricarica. */
function highlight(lines: number[]) {
  clearTimeout(righeCambiateTimer);
  righeCambiateTimer = setTimeout(() => editor?.dispatch({ effects: setRigheCambiate.of([]) }), 3000);
  return setRigheCambiate.of(lines);
}

function postRenderOptions(content: string) {
  const formatDirectives = directives[format];
  if (!formatDirectives) return;
  const { values, disabled } = formatDirectives.read(content);
  if (format === "markdown") {
    values.anteprimaMarkdown = soloAnteprima.anteprimaMarkdown ?? "Anteprima testo";
    values.temaMarkdown = soloAnteprima.temaMarkdown ?? "Sistema";
  }
  postToHost({ type: "renderOptions", values, disabled });
}

/** Shows the Solo Anteprima settings of a Markdown Documento on the page. */
function applySoloAnteprima() {
  document.body.dataset.anteprimaMarkdown = anteprimaMarkdown();
  applyTemaMarkdown(anteprimaTesto, mappaEl, soloAnteprima.temaMarkdown ?? "Sistema", aspetto);
}

function markError(error: { line: number; message: string } | undefined) {
  if (!editor) return;
  const { doc } = editor.state;
  const diagnostics = [];
  if (error) {
    const line = doc.line(Math.min(Math.max(error.line, 1), doc.lines));
    diagnostics.push({ from: line.from, to: line.to, severity: "error" as const, message: error.message });
  }
  editor.dispatch(setDiagnostics(editor.state, diagnostics));
}

/** The Sorgente waiting for the render in progress to end: typing during a render renders only the last text. */
let prossimoRender: string | undefined;
let renderInCorso = false;

async function renderWhileTyping(content: string) {
  prossimoRender = content;
  if (renderInCorso) return;
  renderInCorso = true;
  try {
    while (prossimoRender !== undefined) {
      const next = prossimoRender;
      prossimoRender = undefined;
      await renderAnteprima(format, next);
    }
  } finally {
    renderInCorso = false;
  }
}

/** `fit` re-centres the Mappa: only on load and when switching to it, so a Ricarica keeps zoom and pan. */
async function renderAnteprima(format: string, content: string, fit = false) {
  const token = ++renderToken;
  if (format === "markdown") {
    if (anteprimaMarkdown() === "mappa") await resaMappa.render(content, fit);
    else renderMarkdown(anteprimaTesto, content, folder, aspetto);
    if (token !== renderToken) return;
    postToHost({ type: "renderState", ok: true });
    return;
  }
  const renderer = renderers[format];
  if (!renderer) {
    postToHost({ type: "renderState", ok: true });
    return;
  }
  const result = await renderer(content, {}, aspetto);
  if (token !== renderToken) return;
  if ("svg" in result) {
    anteprima.innerHTML = result.svg;
    zoomPanAnteprima.apply();
    delete anteprima.dataset.state;
    markError(undefined);
    postToHost({ type: "renderState", ok: true });
  } else {
    anteprima.dataset.state = "error";
    markError(result.error);
    postToHost({ type: "renderState", ok: false, ...result.error });
  }
}

window.hydragram = {
  load({ format: documentFormat, content, layout, folder: documentFolder, aspetto: documentAspetto, soloAnteprima: settings, libreria: items, temaEditor: documentTemaEditor, aspettoEditor: documentAspettoEditor }) {
    libreria = items ?? [];
    format = documentFormat;
    folder = documentFolder;
    soloAnteprima = { ...settings };
    aspetto = documentAspetto;
    temaEditor = documentTemaEditor ?? "github";
    aspettoEditor = documentAspettoEditor ?? documentAspetto;
    document.body.dataset.layout = layout;
    document.body.dataset.aspetto = aspetto;
    editor?.destroy();
    editor = undefined;
    canvas?.destroy();
    canvas = undefined;
    const token = ++canvasToken;
    document.body.replaceChildren();
    anteprima.replaceChildren();
    anteprimaTesto.replaceChildren();
    resaMappa.reset();
    delete anteprima.dataset.state;
    zoomPanAnteprima.reset();
    renderToken++;
    prossimoRender = undefined;
    if (content === null) {
      postToHost({ type: "renderState", ok: true });
      return;
    }
    if (format === "excalidraw") {
      const container = document.createElement("div");
      container.className = "canvas";
      document.body.append(container);
      import("./excalidraw")
        .then(({ openCanvas }) =>
          openCanvas(container, content, aspetto, libreria, {
            onSceneChanged: () => postToHost({ type: "sceneChanged" }),
            onGriglia: (griglia) => postToHost({ type: "renderOptions", values: { griglia }, disabled: {} }),
            onLibreriaChanged: (items) => {
              libreria = items;
              postToHost({ type: "libreriaChanged", items });
            },
            onSelezione: (elementi) => postToHost({ type: "selezione", elementi }),
            onLink: openLink,
          }),
        )
        .then(
          (opened) => {
            if (token !== canvasToken) return opened.destroy();
            canvas = opened;
            postToHost({ type: "renderState", ok: true });
          },
          () => {
            if (token !== canvasToken) return;
            container.remove();
            postToHost({ type: "openError", message: "Nessuna scena Excalidraw valida nel file." });
          },
        );
      return;
    }
    const language = languages[format];
    editor = new EditorView({
      parent: sorgente,
      doc: content,
      extensions: [
        basicSetup,
        lintGutter(),
        language ?? [],
        tema.of(temaCorrente()),
        righeCambiate,
        EditorView.updateListener.of((update) => {
          if (!update.docChanged) return;
          const text = update.state.doc.toString();
          if (!update.transactions.some((tr) => tr.annotation(ricarica))) {
            postToHost({ type: "contentChanged", content: text });
          }
          renderWhileTyping(text);
          postRenderOptions(text);
        }),
      ],
    });
    const preview = format === "markdown" ? [anteprimaTesto, mappaEl] : renderers[format] ? [anteprima] : [];
    applySoloAnteprima();
    document.body.append(sorgente, ...preview);
    renderAnteprima(format, content, true);
    postRenderOptions(content);
  },
  reload({ content, changedLines }) {
    if (canvas) return void canvas.reload(content);
    if (!editor) return;
    // The snapshot also replaces a scroll still pending from a cursor move.
    editor.dispatch({
      changes: minimalChange(editor.state.doc.toString(), content),
      effects: [highlight(changedLines), editor.scrollSnapshot()],
      annotations: [ricarica.of(true), isolateHistory.of("full")],
    });
  },
  setLayout(layout) {
    document.body.dataset.layout = layout;
  },
  // Redraws only: the Sorgente stays as it is, so no contentChanged.
  setFolder(documentFolder) {
    folder = documentFolder;
    if (editor && format === "markdown") renderAnteprima(format, editor.state.doc.toString());
  },
  // Redraws only: the Sorgente stays as it is, so no contentChanged.
  setAspetto(nuovo) {
    aspetto = nuovo;
    document.body.dataset.aspetto = aspetto;
    canvas?.setAspetto(aspetto);
    if (!editor) return;
    if (format === "markdown") applySoloAnteprima();
    renderAnteprima(format, editor.state.doc.toString());
  },
  setTemaEditor(nuovo) {
    temaEditor = nuovo;
    editor?.dispatch({ effects: tema.reconfigure(temaCorrente()) });
  },
  setAspettoEditor(nuovo) {
    aspettoEditor = nuovo;
    editor?.dispatch({ effects: tema.reconfigure(temaCorrente()) });
  },
  // Renders the current Sorgente again, so zoom and pan of the Anteprima never matter.
  async export(args) {
    if (canvas) return { data: await canvas.export(args) };
    if (editor && format === "markdown" && anteprimaMarkdown() === "mappa") return { data: await exportImage(resaMappa.svg(args.aspetto), args) };
    const renderer = renderers[format];
    if (!editor || !renderer) return { error: { line: 1, message: "Nessuna Anteprima da esportare" } };
    const result = await renderer(editor.state.doc.toString(), {}, args.aspetto);
    if ("error" in result) return result;
    return { data: await exportImage(result.svg, args) };
  },
  async preparaPdf() {
    if (!editor || format !== "markdown") return;
    document.body.dataset.aspetto = "chiaro";
    applyTemaMarkdown(anteprimaTesto, mappaEl, soloAnteprima.temaMarkdown ?? "Sistema", "chiaro");
    await renderMarkdown(anteprimaTesto, editor.state.doc.toString(), folder, "chiaro");
  },
  // Light, without theme CSS: Mail and Docs keep their own styles. Diagram blocks become PNG 2x images, which they can paste.
  async copia() {
    const copy = document.createElement("div");
    await renderMarkdown(copy, editor?.state.doc.toString() ?? "", folder, "chiaro");
    for (const svg of copy.querySelectorAll<SVGSVGElement>(".diagramma > svg")) {
      const args = { tipo: "png", scala: 2, sfondoTrasparente: false, aspetto: "chiaro", incorporaScena: false, soloSelezione: false } as const;
      const png = await exportImage(new XMLSerializer().serializeToString(svg), args);
      const image = new Image();
      image.src = `data:image/png;base64,${png}`;
      await image.decode();
      image.width = image.naturalWidth / 2;
      svg.replaceWith(image);
    }
    return { html: copy.innerHTML };
  },
  // A normal edit: reported as contentChanged, undoable on its own, the written line highlighted.
  setRenderOption({ id, value }) {
    if (canvas && id === "griglia") return canvas.setGriglia(value === true);
    if (!editor) return;
    if (format === "markdown" && soloAnteprimaIds.includes(id)) {
      const before = anteprimaMarkdown();
      soloAnteprima[id] = String(value);
      applySoloAnteprima();
      const content = editor.state.doc.toString();
      if (anteprimaMarkdown() !== before) renderAnteprima(format, content, true);
      postRenderOptions(content);
      return;
    }
    const result = directives[format]?.set(editor.state.doc.toString(), id, value);
    if (!result) return;
    editor.dispatch({
      changes: minimalChange(editor.state.doc.toString(), result.content),
      effects: highlight(result.line ? [result.line] : []),
      annotations: isolateHistory.of("full"),
      userEvent: "input.renderOption",
    });
  },
  setLibreria(items) {
    libreria = items;
    canvas?.setLibreria(items);
  },
  save() {
    if (!canvas) return Promise.reject(new Error("Nessun canvas Excalidraw"));
    return canvas.save();
  },
};
postToHost({ type: "ready" });
