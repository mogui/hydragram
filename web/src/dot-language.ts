import { StreamLanguage } from "@codemirror/language";

const keywords = /^(strict|graph|digraph|subgraph|node|edge)\b/i;

/** Syntax highlighting for the Graphviz DOT Sorgente. */
export const dotLanguage = StreamLanguage.define<{ blockComment: boolean }>({
  startState: () => ({ blockComment: false }),
  token(stream, state) {
    if (state.blockComment) {
      state.blockComment = !stream.match(/^.*?\*\//);
      if (state.blockComment) stream.skipToEnd();
      return "comment";
    }
    if (stream.eatSpace()) return null;
    if (stream.match(/^(\/\/|#).*/)) return "comment";
    if (stream.match("/*")) {
      state.blockComment = true;
      return "comment";
    }
    if (stream.match(/^"(\\.|[^"\\])*"?/)) return "string";
    if (stream.match(/^<[^>]*>?/)) return "string";
    if (stream.match(/^(->|--)/)) return "operator";
    if (stream.match(/^[\[\]{}]/)) return "bracket";
    if (stream.match(/^-?(\d+(\.\d*)?|\.\d+)/)) return "number";
    if (stream.match(keywords)) return "keyword";
    if (stream.match(/^\w+(?=\s*=)/)) return "propertyName";
    if (stream.match(/^\w+/)) return "variableName";
    stream.next();
    return null;
  },
});
