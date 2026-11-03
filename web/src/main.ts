import { defaultHighlightStyle, syntaxHighlighting } from "@codemirror/language";
import { markdown, markdownLanguage } from "@codemirror/lang-markdown";
import { lintGutter, setDiagnostics } from "@codemirror/lint";
import { EditorView, basicSetup } from "codemirror";
import { postToHost } from "./bridge";
import { renderMarkdown } from "./markdown";
import { mermaidLanguage } from "./mermaid-language";
import { renderers } from "./renderers";
import { zoomPan } from "./zoom-pan";
import "./style.css";

const sorgente = document.createElement("div");
sorgente.className = "sorgente";
const anteprima = document.createElement("div");
anteprima.className = "anteprima";
anteprima.dataset.testid = "anteprima";
const vista = zoomPan(anteprima);
const anteprimaTesto = document.createElement("div");
anteprimaTesto.className = "anteprima-testo";
anteprimaTesto.dataset.testid = "anteprima";

let editor: EditorView | undefined;
let renderToken = 0;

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

async function renderAnteprima(format: string, content: string) {
  const token = ++renderToken;
  if (format === "markdown") {
    anteprimaTesto.innerHTML = renderMarkdown(content);
    postToHost({ type: "renderState", ok: true });
    return;
  }
  const renderer = renderers[format];
  if (!renderer) {
    postToHost({ type: "renderState", ok: true });
    return;
  }
  const result = await renderer(content, {}, "chiaro");
  if (token !== renderToken) return;
  if ("svg" in result) {
    anteprima.innerHTML = result.svg;
    vista.apply();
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
  load({ format, content }) {
    editor?.destroy();
    editor = undefined;
    document.body.replaceChildren();
    anteprima.replaceChildren();
    anteprimaTesto.replaceChildren();
    delete anteprima.dataset.state;
    vista.reset();
    renderToken++;
    if (content === null) {
      postToHost({ type: "renderState", ok: true });
      return;
    }
    editor = new EditorView({
      parent: sorgente,
      doc: content,
      extensions: [
        basicSetup,
        lintGutter(),
        format === "mermaid" ? [mermaidLanguage, syntaxHighlighting(defaultHighlightStyle)] : [],
        format === "markdown" ? [markdown({ base: markdownLanguage }), syntaxHighlighting(defaultHighlightStyle)] : [],
        EditorView.updateListener.of((update) => {
          if (!update.docChanged) return;
          const text = update.state.doc.toString();
          postToHost({ type: "contentChanged", content: text });
          renderAnteprima(format, text);
        }),
      ],
    });
    const preview = format === "markdown" ? [anteprimaTesto] : renderers[format] ? [anteprima] : [];
    document.body.append(sorgente, ...preview);
    renderAnteprima(format, content);
  },
};
