import { Transformer } from "markmap-lib";
import { Markmap, deriveOptions } from "markmap-view";
import type { Aspetto } from "./bridge";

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
    /** The whole Mappa as on screen (folded branches stay folded), without zoom and pan, in `aspetto`. */
    svg(aspetto: Aspetto) {
      const live = container.querySelector("svg")!;
      const content = live.querySelector<SVGGElement>(":scope > g")!;
      // Whole pixels, so the PNG has no half-covered edge.
      const box = content.getBBox();
      const [x, y] = [Math.floor(box.x), Math.floor(box.y)];
      const [width, height] = [Math.ceil(box.x + box.width) - x, Math.ceil(box.y + box.height) - y];
      const clone = live.cloneNode(true) as SVGSVGElement;
      clone.querySelector(":scope > g")!.removeAttribute("transform");
      clone.setAttribute("viewBox", `${x} ${y} ${width} ${height}`);
      clone.setAttribute("xmlns", "http://www.w3.org/2000/svg");
      // markmap's dark variables apply under `.markmap-dark`, an ancestor the standalone SVG lacks.
      const style = clone.querySelector("style");
      if (aspetto === "scuro" && style) style.textContent = style.textContent!.replace(".markmap-dark .markmap{", ".markmap{");
      return new XMLSerializer().serializeToString(clone);
    },
    reset() {
      markmap?.destroy();
      markmap = undefined;
      container.replaceChildren();
    },
  };
}
