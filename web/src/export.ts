import type { ExportArgs } from "./bridge";

/** Fixed margin around the diagram, in SVG user units (px). */
const margine = 16;

const base64 = (bytes: Uint8Array) => btoa(Array.from(bytes, (byte) => String.fromCharCode(byte)).join(""));

// invert(93%) then hue-rotate(180deg), as matrices of the Filter Effects spec on sRGB channels 0-1: the dark DOT rule of the Anteprima.
const invert = (c: number) => 0.93 - 0.86 * c;
const hueRotate180 = [
  [-0.574, 1.43, 0.144],
  [0.426, 0.43, 0.144],
  [0.426, 1.43, -0.856],
];

/** A colour as `#rrggbb` after the dark filter; `none`, `transparent` and unparsable values stay as they are. */
function darkColour(value: string) {
  const context = document.createElement("canvas").getContext("2d")!;
  context.fillStyle = "#010203";
  context.fillStyle = value;
  const normalized = context.fillStyle;
  const match = normalized.match(/^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i);
  if (!match || (normalized === "#010203" && value.toLowerCase() !== "#010203")) return value;
  const rgb = match.slice(1).map((hex) => invert(parseInt(hex, 16) / 255));
  return `#${hueRotate180
    .map((row) => Math.round(Math.min(1, Math.max(0, row[0] * rgb[0] + row[1] * rgb[1] + row[2] * rgb[2])) * 255).toString(16).padStart(2, "0"))
    .join("")}`;
}

/** Writes the CSS filter of a dark DOT Anteprima into the colours, so viewers and rasterization that ignore CSS filters match it. */
function bakeDarkFilter(root: Element) {
  if (!/invert\(/.test(root.getAttribute("style") ?? "")) return;
  // Unfilled text is black by default.
  if (!root.hasAttribute("fill")) root.setAttribute("fill", "black");
  for (const element of [root, ...root.querySelectorAll("[fill], [stroke]")]) {
    for (const name of ["fill", "stroke"]) {
      const value = element.getAttribute(name);
      if (value && value !== "none" && value !== "transparent") element.setAttribute(name, darkColour(value));
    }
  }
}

/** The whole diagram with the margin, at its natural size: the viewBox wins over any width/height/style of the renderer. */
function standalone(svg: string) {
  const root = new DOMParser().parseFromString(svg, "image/svg+xml").documentElement as unknown as SVGSVGElement;
  bakeDarkFilter(root);
  const box = root.getAttribute("viewBox")?.trim().split(/[\s,]+/).map(Number);
  const [x, y, width, height] = box?.length === 4 ? box : [0, 0, parseFloat(root.getAttribute("width")!), parseFloat(root.getAttribute("height")!)];
  const size = { x: x - margine, y: y - margine, width: width + 2 * margine, height: height + 2 * margine };
  root.setAttribute("viewBox", `${size.x} ${size.y} ${size.width} ${size.height}`);
  root.setAttribute("width", String(size.width));
  root.setAttribute("height", String(size.height));
  root.removeAttribute("style");
  return { root, size };
}

// A data: URL, not a blob: URL: WebKit taints the canvas when a blob SVG holds a foreignObject (Mermaid labels).
async function rasterize(svg: string, width: number, height: number, scala: number) {
  const image = new Image();
  image.src = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`;
  await image.decode();
  const canvas = document.createElement("canvas");
  canvas.width = Math.round(width * scala);
  canvas.height = Math.round(height * scala);
  canvas.getContext("2d")!.drawImage(image, 0, 0, canvas.width, canvas.height);
  const blob = await new Promise<Blob>((resolve, reject) => canvas.toBlob((b) => (b ? resolve(b) : reject(new Error("PNG non generato"))), "image/png"));
  return new Uint8Array(await blob.arrayBuffer());
}

const svgNs = "http://www.w3.org/2000/svg";

/** Background of the Anteprima per tema, used when the renderer draws none. */
const sfondoAnteprima = { chiaro: "#ffffff", scuro: "#282c34" };

/** The renderer's own full-size background shape: Graphviz's graph polygon, D2's first rect. */
const rendererBackground = (root: Element) => root.querySelector(":scope > g.graph > polygon:first-of-type, :scope > svg.d2-svg > rect:first-of-type");

/** Opaque: one rect under the whole image, in the renderer's background colour if it has one. Transparent: no background at all. */
function background(root: Element, size: { x: number; y: number; width: number; height: number }, { sfondoTrasparente, tema }: ExportArgs) {
  const own = rendererBackground(root);
  const fill = own?.getAttribute("fill");
  if (sfondoTrasparente) {
    own?.remove();
    return;
  }
  const rect = document.createElementNS(svgNs, "rect");
  for (const [name, value] of Object.entries({ ...size, fill: fill && fill !== "none" ? fill : sfondoAnteprima[tema] })) rect.setAttribute(name, String(value));
  root.prepend(rect);
}

/** Turns a renderer SVG into the exported file, base64-encoded. */
export async function exportImage(svg: string, args: ExportArgs): Promise<string> {
  const { tipo, scala } = args;
  const { root, size } = standalone(svg);
  background(root, size, args);
  const text = new XMLSerializer().serializeToString(root);
  if (tipo === "svg") return base64(new TextEncoder().encode(text));
  return base64(await rasterize(text, size.width, size.height, scala));
}
