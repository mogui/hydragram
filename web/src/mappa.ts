import { Transformer } from "markmap-lib";
import { Markmap, deriveOptions } from "markmap-view";

const transformer = new Transformer();

/** The Mappa of a Markdown Documento, drawn by markmap in `container`. */
export function mappa(container: HTMLElement) {
  let markmap: Markmap | undefined;
  return {
    /** Redraws the headings of `sorgente`; zoom and pan stay unless `fit`. */
    async render(sorgente: string, fit: boolean) {
      if (!markmap) {
        const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
        container.append(svg);
        markmap = Markmap.create(svg, { duration: 0 });
      }
      const { root, frontmatter } = transformer.transform(sorgente);
      // The initial expansion of the frontmatter `markmap:`, all expanded when absent.
      markmap.setOptions({ initialExpandLevel: -1, ...deriveOptions(frontmatter?.markmap) });
      await markmap.setData(root);
      if (fit) await markmap.fit();
    },
    reset() {
      markmap?.destroy();
      markmap = undefined;
      container.replaceChildren();
    },
  };
}
