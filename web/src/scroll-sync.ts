import type { EditorView } from "@codemirror/view";

/** A Sorgente line paired with the top of its block in the Anteprima testo, both measured in scroll space. */
type Ancora = { line: number; top: number };

/** Blocks of the Anteprima testo carrying the `data-line` of their first Sorgente line (1-based). */
function ancore(anteprima: HTMLElement): Ancora[] {
  const base = anteprima.getBoundingClientRect().top - anteprima.scrollTop;
  return [...anteprima.querySelectorAll<HTMLElement>("[data-line]")].map((el) => ({
    line: Number(el.dataset.line),
    top: el.getBoundingClientRect().top - base,
  }));
}

/** Linear interpolation of `value` between the anchors around it, from the `from` key to the `to` key. */
function interpola(list: Ancora[], value: number, from: keyof Ancora, to: keyof Ancora) {
  let prev: Ancora = { line: 1, top: 0 };
  let next: Ancora | undefined;
  for (const ancora of list) {
    if (ancora[from] <= value) prev = ancora;
    else if (!next || ancora[from] < next[from]) next = ancora;
  }
  if (!next || next[from] === prev[from]) return prev[to];
  return prev[to] + ((value - prev[from]) / (next[from] - prev[from])) * (next[to] - prev[to]);
}

/**
 * Keeps the Sorgente and the Anteprima testo scrolled to the same Markdown line, both ways, while `active()`.
 * Scroll events caused by the sync itself are ignored, so the two never chase each other.
 */
export function syncScroll(editor: () => EditorView | undefined, anteprima: HTMLElement, active: () => boolean) {
  let causato: Element | undefined;

  const scrollTo = (el: Element, top: number) => {
    const before = el.scrollTop;
    el.scrollTop = top;
    if (el.scrollTop !== before) causato = el;
  };

  document.addEventListener(
    "scroll",
    (event) => {
      const view = editor();
      const target = event.target as Element;
      if (target === causato) {
        causato = undefined;
        return;
      }
      if (!view || !active()) return;
      if (target === view.scrollDOM) {
        const block = view.lineBlockAtHeight(view.scrollDOM.scrollTop);
        const line = view.state.doc.lineAt(block.from).number + (view.scrollDOM.scrollTop - block.top) / block.height;
        scrollTo(anteprima, interpola(ancore(anteprima), line, "line", "top"));
      } else if (target === anteprima) {
        const line = Math.max(interpola(ancore(anteprima), anteprima.scrollTop, "top", "line"), 1);
        const { doc } = view.state;
        const whole = Math.min(Math.floor(line), doc.lines);
        const block = view.lineBlockAt(doc.line(whole).from);
        scrollTo(view.scrollDOM, block.top + (line - whole) * block.height);
      }
    },
    true,
  );
}
