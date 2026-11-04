import { StreamLanguage } from "@codemirror/language";

const keywords =
  /^(graph|flowchart|sequenceDiagram|classDiagram|stateDiagram(-v2)?|erDiagram|journey|gantt|pie|gitGraph|mindmap|timeline|quadrantChart|requirementDiagram|C4Context|sankey-beta|xychart-beta|block-beta|subgraph|end|participant|actor|loop|alt|else|opt|par|and|rect|note|class|classDef|style|linkStyle|click|direction|section|title|TB|TD|BT|RL|LR)\b/;

/** Syntax highlighting for the Mermaid Sorgente. */
export const mermaidLanguage = StreamLanguage.define({
  token(stream) {
    if (stream.eatSpace()) return null;
    if (stream.match(/^%%.*/)) return "comment";
    if (stream.match(/^"[^"]*"?/)) return "string";
    if (stream.match(/^(<?[-=.]+>?|[ox]?--[ox]?|==>|-\.->|\|)/)) return "operator";
    if (stream.match(/^[\[\](){}<>]/)) return "bracket";
    if (stream.match(/^\d+(\.\d+)?\b/)) return "number";
    if (stream.match(keywords)) return "keyword";
    if (stream.match(/^[\w-]+/)) return "variableName";
    stream.next();
    return null;
  },
});
