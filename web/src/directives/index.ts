import { d2Directives } from "./d2";
import { dotDirectives } from "./dot";
import { markdownDirectives } from "./markdown";
import { mermaidDirectives } from "./mermaid";
import { plantumlDirectives } from "./plantuml";

export type RenderOptionValue = string | boolean;

/** Direttive nel Sorgente of one Formato: pure functions over the Sorgente text. */
export interface Directives {
  /** Current value of each Opzione di render; `disabled` holds the note of options that cannot be changed. */
  read(sorgente: string): { values: Record<string, RenderOptionValue>; disabled: Record<string, string> };
  /** The new Sorgente with the option set, and the 1-based line of the written directive (none when removed); `undefined` when nothing changes. */
  set(sorgente: string, id: string, value: RenderOptionValue): { content: string; line?: number } | undefined;
}

export const directives: Partial<Record<string, Directives>> = {
  mermaid: mermaidDirectives,
  markdown: markdownDirectives,
  plantuml: plantumlDirectives,
  dot: dotDirectives,
  d2: d2Directives,
};
