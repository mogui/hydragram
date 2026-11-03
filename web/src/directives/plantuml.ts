import type { Directives, RenderOptionValue } from "./index";

/** One PlantUML directive line: how to recognise it, read its value and write it. */
interface LineDirective {
  pattern: RegExp;
  default: RenderOptionValue;
  /** Removed when set to the default; the direction stays written. */
  removable: boolean;
  read(match: RegExpMatchArray): RenderOptionValue;
  write(value: RenderOptionValue, indent: string): string;
}

const lineDirectives: Record<string, LineDirective> = {
  direzione: {
    pattern: /^(\s*)(left to right|top to bottom) direction\s*$/i,
    default: "top to bottom",
    removable: false,
    read: (match) => match[2].toLowerCase(),
    write: (value, indent) => `${indent}${value} direction`,
  },
  tema: {
    pattern: /^(\s*)!theme\s+(\S+)/,
    default: "_none_",
    removable: true,
    read: (match) => match[2],
    write: (value, indent) => `${indent}!theme ${value}`,
  },
  aspettoAMano: {
    pattern: /^(\s*)skinparam\s+handwritten\s+(true|false)\s*$/i,
    default: false,
    removable: true,
    read: (match) => match[2].toLowerCase() === "true",
    write: (_, indent) => `${indent}skinparam handwritten true`,
  },
};

/** Lines of the first diagram: after `@startuml` (or from the top without it) up to `@enduml`. */
function body(lines: string[]) {
  const start = lines.findIndex((line) => /^\s*@startuml\b/i.test(line)) + 1;
  const end = lines.findIndex((line, k) => k >= start && /^\s*@enduml\b/i.test(line));
  return { start, end: end < 0 ? lines.length : end };
}

/** Indices of the lines declaring `directive`; the last one wins. */
function occurrences(lines: string[], directive: LineDirective) {
  const { start, end } = body(lines);
  const found: number[] = [];
  for (let k = start; k < end; k++) if (directive.pattern.test(lines[k])) found.push(k);
  return found;
}

export const plantumlDirectives: Directives = {
  read(sorgente) {
    const lines = sorgente.split("\n");
    const values: Record<string, RenderOptionValue> = {};
    for (const [id, directive] of Object.entries(lineDirectives)) {
      const last = occurrences(lines, directive).at(-1);
      values[id] = last === undefined ? directive.default : directive.read(lines[last].match(directive.pattern)!);
    }
    return { values, disabled: {} };
  },

  set(sorgente, id, value) {
    const directive = lineDirectives[id];
    if (!directive) return undefined;
    const lines = sorgente.split("\n");
    const found = occurrences(lines, directive);
    let line: number | undefined;
    if (directive.removable && value === directive.default) {
      for (const k of found.reverse()) lines.splice(k, 1);
    } else if (found.length > 0) {
      const last = found.at(-1)!;
      lines[last] = directive.write(value, lines[last].match(directive.pattern)![1]);
      line = last + 1;
    } else {
      const { start } = body(lines);
      lines.splice(start, 0, directive.write(value, ""));
      line = start + 1;
    }
    const content = lines.join("\n");
    return content === sorgente ? undefined : { content, line };
  },
};
