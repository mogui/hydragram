import { StreamLanguage } from "@codemirror/language";

const keywords =
  /^(shape|label|style|direction|near|icon|width|height|link|tooltip|constraint|class|classes|vars|layers|scenarios|steps|grid-rows|grid-columns|grid-gap|vertical-gap|horizontal-gap|source-arrowhead|target-arrowhead|top|left|filled|opacity|fill|fill-pattern|stroke|stroke-width|stroke-dash|border-radius|shadow|3d|multiple|double-border|font|font-size|font-color|animated|bold|italic|underline|text-transform|imports|import|null|true|false|up|down|right)\b/;

/** Syntax highlighting for the D2 Sorgente. */
export const d2Language = StreamLanguage.define<{ blockString: string | null }>({
  startState: () => ({ blockString: null }),
  token(stream, state) {
    if (state.blockString) {
      if (stream.skipTo(state.blockString)) {
        stream.match(state.blockString);
        state.blockString = null;
      } else stream.skipToEnd();
      return "string";
    }
    if (stream.eatSpace()) return null;
    if (stream.match(/^#.*/)) return "comment";
    const block = stream.match(/^\|+`*/) as RegExpMatchArray | null;
    if (block) {
      stream.match(/^\w*/);
      state.blockString = block[0].split("").reverse().join("");
      return "string";
    }
    if (stream.match(/^"(\\.|[^"\\])*"?/) || stream.match(/^'(\\.|[^'\\])*'?/)) return "string";
    if (stream.match(/^(<->|<-|->|--)/)) return "operator";
    if (stream.match(/^[{}\[\]()]/)) return "bracket";
    if (stream.match(/^[:;.]/)) return "punctuation";
    if (stream.match(/^\$\{[^}]*\}?/)) return "variableName.special";
    if (stream.match(/^-?\d+(\.\d+)?\b/)) return "number";
    if (stream.match(keywords)) return "keyword";
    if (stream.match(/^[^\s:;.{}\[\]()#"'<>-]+/) || stream.match(/^-/)) return "variableName";
    stream.next();
    return null;
  },
});
