import { defaultHighlightStyle, syntaxHighlighting } from "@codemirror/language";
import { EditorView, basicSetup } from "codemirror";
import mermaid from "mermaid";
import { postToHost } from "./bridge";
import { mermaidLanguage } from "./mermaid-language";
import "./style.css";

mermaid.initialize({ startOnLoad: false });

const sorgente = document.createElement("div");
sorgente.className = "sorgente";
const anteprima = document.createElement("div");
anteprima.className = "anteprima";
anteprima.dataset.testid = "anteprima";

let editor: EditorView | undefined;
let renderToken = 0;

async function renderAnteprima(format: string, content: string) {
  if (format !== "mermaid") {
    postToHost({ type: "renderState", ok: true });
    return;
  }
  const token = ++renderToken;
  try {
    const { svg } = await mermaid.render(`anteprima-${token}`, content);
    if (token !== renderToken) return;
    anteprima.innerHTML = svg;
    postToHost({ type: "renderState", ok: true });
  } catch (error) {
    if (token !== renderToken) return;
    // Best-effort line: Mermaid's parser errors carry a 0-based `hash.line`.
    const line = ((error as any)?.hash?.line ?? 0) + 1;
    postToHost({ type: "renderState", ok: false, line, message: String((error as Error)?.message ?? error) });
  }
}

window.hydragram = {
  load({ format, content, layout }) {
    document.body.dataset.layout = layout;
    editor?.destroy();
    editor = undefined;
    document.body.replaceChildren();
    if (content === null) {
      postToHost({ type: "renderState", ok: true });
      return;
    }
    editor = new EditorView({
      parent: sorgente,
      doc: content,
      extensions: [
        basicSetup,
        format === "mermaid" ? [mermaidLanguage, syntaxHighlighting(defaultHighlightStyle)] : [],
        EditorView.updateListener.of((update) => {
          if (!update.docChanged) return;
          const text = update.state.doc.toString();
          postToHost({ type: "contentChanged", content: text });
          renderAnteprima(format, text);
        }),
      ],
    });
    document.body.append(sorgente, ...(format === "mermaid" ? [anteprima] : []));
    renderAnteprima(format, content);
  },
  setLayout(layout) {
    document.body.dataset.layout = layout;
  },
};
