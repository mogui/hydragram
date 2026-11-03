import type { Directives, RenderOptionValue } from "./index";

const header = /^(\s*(?:flowchart|graph))(?:[ \t]+(TD|TB|LR|RL|BT))?(?=[\s;]|$)/;
const initDirective = /^\s*%%\{\s*(?:init|initialize)\s*:\s*(.*)\}%%\s*$/;

/** Opzioni di render kept in the Mermaid config (`config:` frontmatter or `%%{init}%%`): option id -> config key. */
const configOptions: Record<string, { key: string; default: string; toConfig?: (value: RenderOptionValue) => string; fromConfig?: (value: string) => RenderOptionValue }> = {
  tema: { key: "theme", default: "default" },
  aspettoAMano: {
    key: "look",
    default: "classic",
    toConfig: (value) => (value ? "handDrawn" : "classic"),
    fromConfig: (value) => value === "handDrawn",
  },
  motoreDiLayout: { key: "layout", default: "elk" },
};

const indent = (line: string) => line.length - line.trimStart().length;
const unquote = (value: string) => value.trim().replace(/^(["'])(.*)\1$/, "$2");
const escapeRegExp = (text: string) => text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

/** Line positions of the directives in a Mermaid Sorgente. */
function structure(lines: string[]) {
  let frontmatter: { start: number; end: number } | undefined;
  if (lines[0]?.trim() === "---") {
    const end = lines.findIndex((line, k) => k > 0 && line.trim() === "---");
    if (end > 0) frontmatter = { start: 0, end };
  }
  let config: { line: number; end: number; childIndent: number } | undefined;
  if (frontmatter) {
    const line = lines.findIndex((text, k) => k > frontmatter!.start && k < frontmatter!.end && /^config:\s*$/.test(text));
    if (line > 0) {
      let end = line + 1;
      while (end < frontmatter.end && (lines[end].trim() === "" || indent(lines[end]) > 0)) end++;
      const firstChild = lines.slice(line + 1, end).find((text) => text.trim() !== "");
      config = { line, end, childIndent: firstChild ? indent(firstChild) : 2 };
    }
  }
  let i = frontmatter ? frontmatter.end + 1 : 0;
  let init: number | undefined;
  while (i < lines.length && (lines[i].trim() === "" || lines[i].trim().startsWith("%%"))) {
    if (init === undefined && initDirective.test(lines[i])) init = i;
    i++;
  }
  return { frontmatter, config, init, header: i };
}

/** The `%%{init}%%` object, `null` when it cannot be parsed. */
function parseInit(line: string): Record<string, unknown> | null {
  const body = line.match(initDirective)![1];
  try {
    return JSON.parse(body.replace(/'/g, '"'));
  } catch {
    return null;
  }
}

function configLine(lines: string[], config: { line: number; end: number; childIndent: number }, key: string) {
  const pattern = new RegExp(`^ {${config.childIndent}}${key}:`);
  for (let k = config.line + 1; k < config.end; k++) if (pattern.test(lines[k])) return k;
  return undefined;
}

/** `"key": "value"` inside `%%{init}%%`, with either quote style. */
const initPair = (key: string) => `(["']?)${escapeRegExp(key)}\\1\\s*:\\s*(["'])[^"']*\\2`;

function setConfig(lines: string[], key: string, value: string, isDefault: boolean) {
  const s = structure(lines);
  if (s.init !== undefined) {
    const init = parseInit(lines[s.init]);
    if (init && key in init) {
      if (!isDefault) {
        lines[s.init] = lines[s.init].replace(new RegExp(initPair(key)), (_, q1, q2) => `${q1}${key}${q1}: ${q2}${value}${q2}`);
        return s.init + 1;
      }
      const pair = initPair(key);
      const line = lines[s.init];
      lines[s.init] = [new RegExp(`\\s*${pair}\\s*,`), new RegExp(`\\s*,\\s*${pair}`), new RegExp(`\\s*${pair}`)].reduce(
        (text, pattern) => (text === line ? line.replace(pattern, "") : text),
        line,
      );
      const rest = parseInit(lines[s.init]);
      if (rest && Object.keys(rest).length === 0) lines.splice(s.init, 1);
      return undefined;
    }
  }
  const existing = s.config && configLine(lines, s.config, key);
  if (s.config && existing !== undefined) {
    if (!isDefault) {
      lines[existing] = `${" ".repeat(s.config.childIndent)}${key}: ${value}`;
      return existing + 1;
    }
    lines.splice(existing, 1);
    const children = lines.slice(s.config.line + 1, s.config.end - 1).filter((text) => text.trim() !== "");
    if (children.length > 0) return undefined;
    lines.splice(s.config.line, s.config.end - 1 - s.config.line);
    const fm = structure(lines).frontmatter!;
    if (lines.slice(fm.start + 1, fm.end).every((text) => text.trim() === "")) lines.splice(fm.start, fm.end - fm.start + 1);
    return undefined;
  }
  if (isDefault) return undefined;
  const directive = `${" ".repeat(s.config?.childIndent ?? 2)}${key}: ${value}`;
  if (s.config) {
    lines.splice(s.config.line + 1, 0, directive);
    return s.config.line + 2;
  }
  if (s.frontmatter) {
    lines.splice(s.frontmatter.start + 1, 0, "config:", directive);
    return s.frontmatter.start + 3;
  }
  lines.splice(0, 0, "---", "config:", directive, "---");
  return 3;
}

export const mermaidDirectives: Directives = {
  read(sorgente) {
    const lines = sorgente.split("\n");
    const s = structure(lines);
    const values: Record<string, RenderOptionValue> = {};
    const disabled: Record<string, string> = {};
    const match = lines[s.header]?.match(header);
    if (match) values.direzione = match[2] === "TB" || !match[2] ? "TD" : match[2];
    else disabled.direzione = "Solo per i flowchart";
    const init = s.init === undefined ? undefined : parseInit(lines[s.init]);
    for (const [id, option] of Object.entries(configOptions)) {
      let value = option.default;
      const k = s.config && configLine(lines, s.config, option.key);
      if (k !== undefined) value = unquote(lines[k].slice(lines[k].indexOf(":") + 1));
      if (init === null && new RegExp(`["']?${option.key}["']?\\s*:`).test(lines[s.init!])) {
        disabled[id] = "impostato da %%{init}%%";
      } else if (init && typeof init[option.key] === "string") {
        value = init[option.key] as string;
      }
      values[id] = option.fromConfig ? option.fromConfig(value) : value;
    }
    return { values, disabled };
  },

  set(sorgente, id, value) {
    const lines = sorgente.split("\n");
    if (id === "direzione") {
      const i = structure(lines).header;
      if (!header.test(lines[i] ?? "")) return undefined;
      lines[i] = lines[i].replace(header, `$1 ${value}`);
    } else {
      const option = configOptions[id];
      if (!option || id in this.read(sorgente).disabled) return undefined;
      const configValue = option.toConfig ? option.toConfig(value) : String(value);
      const line = setConfig(lines, option.key, configValue, configValue === option.default);
      const content = lines.join("\n");
      return content === sorgente ? undefined : { content, line };
    }
    const content = lines.join("\n");
    return content === sorgente ? undefined : { content, line: structure(lines).header + 1 };
  },
};
