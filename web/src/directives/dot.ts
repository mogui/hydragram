import type { Directives, RenderOptionValue } from "./index";

/** Graph attributes of the Opzioni di render: option id -> attribute; `removable` = removed when set to the default. */
const attributes: Record<string, { name: string; default: string; removable: boolean }> = {
  direzione: { name: "rankdir", default: "TB", removable: false },
  motoreDiLayout: { name: "layout", default: "dot", removable: true },
};

const header = /^[ \t]*(?:strict[ \t]+)?(?:di)?graph\b[^{\n]*\{/im;

interface Declaration {
  start: number;
  end: number;
  value: string;
  /** Offset of the value inside the match. */
  valueAt: number;
  /** Offsets of `[` and `]` when the declaration is inside an attribute list. */
  list?: { open: number; close: number };
}

/** Declarations of `name` at the top level of the first graph (subgraphs and comments excluded); the last one wins. */
function declarations(text: string, name: string): Declaration[] {
  const head = text.match(header);
  if (!head) return [];
  const found: Declaration[] = [];
  const pattern = new RegExp(`(?<![\\w."])${name}\\s*=\\s*("?)([A-Za-z]+)\\1`, "y");
  let depth = 1;
  let open: number | undefined;
  let inString = false;
  for (let i = head.index! + head[0].length; i < text.length && depth > 0; i++) {
    const c = text[i];
    if (inString) {
      if (c === "\\") i++;
      else if (c === '"') inString = false;
      continue;
    }
    if (c === "/" && text[i + 1] === "*") {
      i = text.indexOf("*/", i + 2);
      if (i < 0) break;
      i++;
      continue;
    }
    if ((c === "/" && text[i + 1] === "/") || (c === "#" && /^[ \t]*$/.test(text.slice(text.lastIndexOf("\n", i - 1) + 1, i)))) {
      i = text.indexOf("\n", i);
      if (i < 0) break;
      continue;
    }
    if (depth === 1 && c === name[0]) {
      pattern.lastIndex = i;
      const match = pattern.exec(text);
      if (match) {
        const close = open === undefined ? undefined : text.indexOf("]", i);
        found.push({
          start: i,
          end: i + match[0].length,
          value: match[2],
          valueAt: match[0].length - match[1].length - match[2].length,
          list: open === undefined ? undefined : { open, close: close! },
        });
        i += match[0].length - 1;
        continue;
      }
    }
    if (c === '"') inString = true;
    else if (c === "{") depth++;
    else if (c === "}") depth--;
    else if (c === "[") open = i;
    else if (c === "]") open = undefined;
  }
  return found;
}

/** `text` without [start, end), and without its line when nothing else is left on it. */
function cut(text: string, start: number, end: number) {
  const lineStart = text.lastIndexOf("\n", start - 1) + 1;
  const newline = text.indexOf("\n", end);
  const lineEnd = newline < 0 ? text.length : newline;
  const rest = text.slice(lineStart, start) + text.slice(end, lineEnd);
  if (rest.trim() === "") return text.slice(0, lineStart) + text.slice(newline < 0 ? lineEnd : lineEnd + 1);
  return text.slice(0, start) + text.slice(end);
}

function remove(text: string, declaration: Declaration) {
  const { start, end, list } = declaration;
  if (!list) return cut(text, start, end + (text.slice(end).match(/^[ \t]*;/)?.[0].length ?? 0));
  const after = text.slice(end, list.close).match(/^\s*[,;]\s*/)?.[0];
  const before = text.slice(list.open + 1, start).match(/\s*[,;]\s*$/)?.[0];
  const withoutAttribute = after ? text.slice(0, start) + text.slice(end + after.length) : text.slice(0, start - (before?.length ?? 0)) + text.slice(end);
  const open = list.open;
  const close = withoutAttribute.indexOf("]", open);
  if (withoutAttribute.slice(open + 1, close).trim() !== "") return withoutAttribute;
  const keyword = withoutAttribute.slice(0, open).match(/graph\s*$/)?.[0].length ?? 0;
  return cut(withoutAttribute, open - keyword, close + 1 + (withoutAttribute.slice(close + 1).match(/^[ \t]*;/)?.[0].length ?? 0));
}

/** Inserts `line` (without indentation) as the first statement of the first graph; returns the text and the 1-based line. */
function insert(text: string, statement: string) {
  const head = text.match(header)!;
  let lineEnd = head.index! + head[0].length;
  let indent: string;
  const rest = text.slice(lineEnd, text.indexOf("\n", lineEnd) < 0 ? text.length : text.indexOf("\n", lineEnd));
  if (rest.trim() !== "") {
    // A graph on one line: its statements move to the next line.
    indent = "  ";
    text = `${text.slice(0, lineEnd)}\n${indent}${text.slice(lineEnd).trimStart()}`;
  } else {
    lineEnd += rest.length;
    const next = text.slice(lineEnd + 1).split("\n").find((line) => line.trim() !== "");
    indent = next && !next.trim().startsWith("}") ? next.match(/^\s*/)![0] : "  ";
  }
  const line = text.slice(0, lineEnd).split("\n").length + 1;
  return { content: `${text.slice(0, lineEnd)}\n${indent}${statement}${text.slice(lineEnd)}`, line };
}

const lineOf = (text: string, offset: number) => text.slice(0, offset).split("\n").length;

export const dotDirectives: Directives = {
  read(sorgente) {
    const values: Record<string, RenderOptionValue> = {};
    for (const [id, attribute] of Object.entries(attributes)) {
      values[id] = declarations(sorgente, attribute.name).at(-1)?.value ?? attribute.default;
    }
    return { values, disabled: {} };
  },

  set(sorgente, id, value) {
    const attribute = attributes[id];
    if (!attribute || !header.test(sorgente)) return undefined;
    const found = declarations(sorgente, attribute.name);
    let result: { content: string; line?: number };
    if (attribute.removable && value === attribute.default) {
      result = { content: found.reverse().reduce(remove, sorgente) };
    } else if (found.length > 0) {
      const last = found.at(-1)!;
      const at = last.start + last.valueAt;
      result = { content: sorgente.slice(0, at) + value + sorgente.slice(at + last.value.length), line: lineOf(sorgente, at) };
    } else {
      result = insert(sorgente, `${attribute.name}=${value}`);
    }
    return result.content === sorgente ? undefined : result;
  },
};
