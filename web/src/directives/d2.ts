import type { Directives, RenderOptionValue } from "./index";

/** The light themes of D2 by name (the catalog of the Registro dei Formati) and their `theme-id`. */
const themes: Record<string, number> = {
  "Neutral Default": 0,
  "Neutral Grey": 1,
  "Flagship Terrastruct": 3,
  "Cool Classics": 4,
  "Mixed Berry Blue": 5,
  "Grape Soda": 6,
  Aubergine: 7,
  "Colorblind Clear": 8,
  "Vanilla Nitro Cola": 100,
  "Orange Creamsicle": 101,
  "Shirley Temple": 102,
  "Earth Tones": 103,
  "Everglade Green": 104,
  "Buttered Toast": 105,
  Terminal: 300,
  "Terminal Grayscale": 301,
  Origami: 302,
  C4: 303,
};

/** Opzioni di render kept in `vars.d2-config`: option id -> config key. */
const configOptions: Record<string, { key: string; default: RenderOptionValue; toConfig(value: RenderOptionValue): string; fromConfig(value: string): RenderOptionValue }> = {
  motoreDiLayout: { key: "layout-engine", default: "dagre", toConfig: String, fromConfig: (value) => value },
  tema: {
    key: "theme-id",
    default: "Neutral Default",
    toConfig: (value) => String(themes[value as string]),
    fromConfig: (value) => Object.keys(themes).find((name) => String(themes[name]) === value) ?? value,
  },
  aspettoAMano: { key: "sketch", default: false, toConfig: String, fromConfig: (value) => value === "true" },
};

const direction = /^direction\s*:\s*([\w-]+)/;
const indent = (line: string) => line.length - line.trimStart().length;

/** Brace balance of a line, quoted strings and comments excluded. */
function balance(line: string) {
  let count = 0;
  for (const c of line.replace(/"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#.*$/g, "")) {
    if (c === "{") count++;
    else if (c === "}") count--;
  }
  return count;
}

/** Index of the line closing the block opened on line `open`. */
function blockEnd(lines: string[], open: number) {
  let depth = 0;
  for (let k = open; k < lines.length; k++) {
    depth += balance(lines[k]);
    if (depth <= 0) return k;
  }
  return undefined;
}

/** Entries of a `{ ... }` body, split on `;` and newlines outside nested braces. */
function entries(body: string) {
  const result: string[] = [];
  let depth = 0;
  let current = "";
  for (const c of body) {
    if (c === "{") depth++;
    if (c === "}") depth--;
    if (depth === 0 && (c === ";" || c === "\n")) {
      result.push(current);
      current = "";
    } else current += c;
  }
  return [...result, current].map((entry) => entry.trim()).filter((entry) => entry !== "");
}

/** A one-line `key: { a; b: { c } }` rewritten in block form. */
function toBlock(entry: string, pad: string): string[] {
  const open = entry.indexOf("{");
  const body = entry.slice(open + 1, entry.lastIndexOf("}"));
  const children = entries(body).flatMap((child) => (/^[^:]+:\s*\{/.test(child) ? toBlock(child, `${pad}  `) : [`${pad}  ${child}`]));
  return [`${pad}${entry.slice(0, open).trim()} {`, ...children, `${pad}}`];
}

/** Index of the last top-level line matching `pattern`. */
function topLevel(lines: string[], pattern: RegExp) {
  let depth = 0;
  let found: number | undefined;
  for (let k = 0; k < lines.length; k++) {
    if (depth === 0 && pattern.test(lines[k])) found = k;
    depth += balance(lines[k]);
  }
  return found;
}

const isOneLine = (line: string) => balance(line) === 0 && line.includes("}");

/** Line positions of `direction`, the top-level `vars` and its `d2-config`, one-line forms rewritten in block form. */
function structure(lines: string[]) {
  const vars = topLevel(lines, /^vars\s*:\s*\{/);
  if (vars === undefined) return { direction: topLevel(lines, direction) };
  if (isOneLine(lines[vars])) lines.splice(vars, 1, ...toBlock(lines[vars], ""));
  const varsEnd = blockEnd(lines, vars);
  if (varsEnd === undefined) return { direction: topLevel(lines, direction), unreadable: true };
  let config: number | undefined;
  for (let k = vars + 1, d = 0; k < varsEnd; d += balance(lines[k]), k++) {
    if (d === 0 && /^\s*d2-config\s*:\s*\{/.test(lines[k])) config = k;
  }
  if (config !== undefined && isOneLine(lines[config])) lines.splice(config, 1, ...toBlock(lines[config], " ".repeat(indent(lines[config]))));
  return {
    direction: topLevel(lines, direction),
    vars: { line: vars, end: blockEnd(lines, vars)! },
    config: config === undefined ? undefined : { line: config, end: blockEnd(lines, config)! },
  };
}

function keyLine(lines: string[], config: { line: number; end: number }, key: string) {
  const pattern = new RegExp(`^\\s*${key}\\s*:`);
  for (let k = config.line + 1; k < config.end; k++) if (pattern.test(lines[k])) return k;
  return undefined;
}

const keyValue = (line: string) => line.slice(line.indexOf(":") + 1).trim().replace(/;$/, "").trim().replace(/^(["'])(.*)\1$/, "$2");
const childPad = (lines: string[], block: { line: number; end: number }) => {
  const first = lines.slice(block.line + 1, block.end).find((line) => line.trim() !== "");
  return " ".repeat(first ? indent(first) : indent(lines[block.line]) + 2);
};
const isEmpty = (lines: string[], block: { line: number; end: number }) => lines.slice(block.line + 1, block.end).every((line) => line.trim() === "");

export const d2Directives: Directives = {
  read(sorgente) {
    const lines = sorgente.split("\n");
    const s = structure(lines);
    const values: Record<string, RenderOptionValue> = {};
    const disabled: Record<string, string> = {};
    values.direzione = s.direction === undefined ? "down" : lines[s.direction].match(direction)![1];
    for (const [id, option] of Object.entries(configOptions)) {
      if (s.unreadable) disabled[id] = "vars non leggibile";
      const k = s.config && keyLine(lines, s.config, option.key);
      values[id] = k === undefined ? option.default : option.fromConfig(keyValue(lines[k]));
    }
    return { values, disabled };
  },

  set(sorgente, id, value) {
    const lines = sorgente.split("\n");
    const s = structure(lines);
    let line: number | undefined;
    if (id === "direzione") {
      if (s.direction !== undefined) {
        lines[s.direction] = lines[s.direction].replace(/^(direction\s*:\s*)[\w-]+/, `$1${value}`);
        line = s.direction + 1;
      } else {
        lines.splice(0, 0, `direction: ${value}`);
        line = 1;
      }
    } else {
      const option = configOptions[id];
      if (!option || s.unreadable) return undefined;
      const k = s.config && keyLine(lines, s.config, option.key);
      if (value === option.default) {
        if (k === undefined) return undefined;
        lines.splice(k, 1);
        const config = { line: s.config!.line, end: s.config!.end - 1 };
        if (isEmpty(lines, config)) {
          lines.splice(config.line, config.end - config.line + 1);
          const vars = { line: s.vars!.line, end: s.vars!.end - 1 - (config.end - config.line + 1) };
          if (isEmpty(lines, vars)) lines.splice(vars.line, vars.end - vars.line + 1);
        }
      } else {
        const directive = `${option.key}: ${option.toConfig(value)}`;
        if (k !== undefined) {
          lines[k] = `${" ".repeat(indent(lines[k]))}${directive}`;
          line = k + 1;
        } else if (s.config) {
          lines.splice(s.config.line + 1, 0, `${childPad(lines, s.config)}${directive}`);
          line = s.config.line + 2;
        } else if (s.vars) {
          const pad = childPad(lines, s.vars);
          lines.splice(s.vars.line + 1, 0, `${pad}d2-config: {`, `${pad}  ${directive}`, `${pad}}`);
          line = s.vars.line + 3;
        } else {
          lines.splice(0, 0, "vars: {", "  d2-config: {", `    ${directive}`, "  }", "}");
          line = 3;
        }
      }
    }
    const content = lines.join("\n");
    return content === sorgente ? undefined : { content, line };
  },
};
