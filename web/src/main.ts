import { isolateHistory } from "@codemirror/commands";
import { defaultHighlightStyle, syntaxHighlighting } from "@codemirror/language";
import { Annotation, StateEffect, StateField } from "@codemirror/state";
import { Decoration, type DecorationSet } from "@codemirror/view";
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
  load({ format, content }) {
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
        righeCambiate,
        EditorView.updateListener.of((update) => {
          if (!update.docChanged) return;
          const text = update.state.doc.toString();
          if (!update.transactions.some((tr) => tr.annotation(ricarica))) {
            postToHost({ type: "contentChanged", content: text });
          }
          renderAnteprima(format, text);
        }),
      ],
    });
    document.body.append(sorgente, ...(format === "mermaid" ? [anteprima] : []));
    renderAnteprima(format, content);
  },
  reload({ content, changedLines }) {
    if (!editor) return;
    // Replace only the differing middle, so the cursor and the scroll position stay where they are.
    const old = editor.state.doc.toString();
    let from = 0;
    while (from < old.length && from < content.length && old[from] === content[from]) from++;
    let end = 0;
    while (end < old.length - from && end < content.length - from && old[old.length - 1 - end] === content[content.length - 1 - end]) end++;
    const scrollTop = editor.scrollDOM.scrollTop;
    editor.dispatch({
      changes: { from, to: old.length - end, insert: content.slice(from, content.length - end) },
      effects: setRigheCambiate.of(changedLines),
      annotations: [ricarica.of(true), isolateHistory.of("full")],
    });
    editor.scrollDOM.scrollTop = scrollTop;
    clearTimeout(righeCambiateTimer);
    righeCambiateTimer = setTimeout(() => editor?.dispatch({ effects: setRigheCambiate.of([]) }), 3000);
  },
};
