import type { Directives } from "./index";

const key = "initialExpandLevel";
const indent = (line: string) => line.length - line.trimStart().length;

/** Line positions of the frontmatter and of its `markmap:` block. */
function structure(lines: string[]) {
  if (lines[0]?.trim() !== "---") return {};
  const end = lines.findIndex((line, k) => k > 0 && line.trim() === "---");
  if (end < 0) return {};
  const frontmatter = { start: 0, end };
  const line = lines.findIndex((text, k) => k > 0 && k < end && /^markmap:\s*$/.test(text));
  if (line < 0) return { frontmatter };
  let blockEnd = line + 1;
  while (blockEnd < end && (lines[blockEnd].trim() === "" || indent(lines[blockEnd]) > 0)) blockEnd++;
  const firstChild = lines.slice(line + 1, blockEnd).find((text) => text.trim() !== "");
  const childIndent = firstChild ? indent(firstChild) : 2;
  let expansion: number | undefined;
  for (let k = line + 1; k < blockEnd; k++) if (new RegExp(`^ {${childIndent}}${key}:`).test(lines[k])) expansion = k;
  return { frontmatter, markmap: { line, end: blockEnd, childIndent }, expansion };
}

/** Markdown: the initial expansion of the Mappa, in the frontmatter `markmap:`. */
export const markdownDirectives: Directives = {
  read(sorgente) {
    const lines = sorgente.split("\n");
    const { expansion } = structure(lines);
    const value = expansion === undefined ? "tutto" : lines[expansion].slice(lines[expansion].indexOf(":") + 1).trim();
    return { values: { espansioneMappa: value === "-1" ? "tutto" : value }, disabled: {} };
  },

  set(sorgente, id, value) {
    if (id !== "espansioneMappa") return undefined;
    const lines = sorgente.split("\n");
    const s = structure(lines);
    const isDefault = value === "tutto";
    let line: number | undefined;
    if (s.markmap && s.expansion !== undefined) {
      if (!isDefault) {
        lines[s.expansion] = `${" ".repeat(s.markmap.childIndent)}${key}: ${value}`;
        line = s.expansion + 1;
      } else {
        lines.splice(s.expansion, 1);
        // An emptied markmap: goes, and so does an emptied frontmatter.
        if (lines.slice(s.markmap.line + 1, s.markmap.end - 1).every((text) => text.trim() === "")) {
          lines.splice(s.markmap.line, s.markmap.end - 1 - s.markmap.line);
          const fm = structure(lines).frontmatter!;
          if (lines.slice(fm.start + 1, fm.end).every((text) => text.trim() === "")) lines.splice(fm.start, fm.end - fm.start + 1);
        }
      }
    } else if (!isDefault) {
      const directive = `${" ".repeat(s.markmap?.childIndent ?? 2)}${key}: ${value}`;
      if (s.markmap) {
        lines.splice(s.markmap.line + 1, 0, directive);
        line = s.markmap.line + 2;
      } else if (s.frontmatter) {
        lines.splice(s.frontmatter.start + 1, 0, "markmap:", directive);
        line = s.frontmatter.start + 3;
      } else {
        lines.splice(0, 0, "---", "markmap:", directive, "---");
        line = 3;
      }
    }
    const content = lines.join("\n");
    return content === sorgente ? undefined : { content, line };
  },
};
