import { StreamLanguage } from "@codemirror/language";

const keywords =
  /^(@start\w+|@end\w+|participant|actor|boundary|control|entity|database|collections|queue|class|interface|abstract|enum|annotation|package|namespace|component|node|folder|frame|cloud|rectangle|usecase|state|object|map|json|start|stop|end|if|then|else|elseif|endif|while|endwhile|repeat|fork|again|note|over|of|left|right|top|bottom|as|alt|opt|loop|par|group|break|critical|activate|deactivate|return|title|header|footer|legend|skinparam|hide|show|autonumber|newpage|direction|to)\b/;

/** Syntax highlighting for the PlantUML Sorgente. */
export const plantumlLanguage = StreamLanguage.define({
  token(stream) {
    if (stream.eatSpace()) return null;
    if (stream.match(/^'.*/)) return "comment";
    if (stream.match(/^![\w]+/)) return "meta";
    if (stream.match(/^"[^"]*"?/)) return "string";
    if (stream.match(/^#[\w]+/)) return "atom";
    if (stream.match(/^[-.<>|*o#x\\/]*-+[-.<>|*o#x\\/]*|^\.\.+>?/)) return "operator";
    if (stream.match(/^[\[\](){}]/)) return "bracket";
    if (stream.match(/^\d+(\.\d+)?\b/)) return "number";
    if (stream.match(keywords)) return "keyword";
    if (stream.match(/^[\w$]+/)) return "variableName";
    stream.next();
    return null;
  },
});
