import { HighlightStyle, syntaxHighlighting } from "@codemirror/language";
import type { Extension } from "@codemirror/state";
import { oneDark } from "@codemirror/theme-one-dark";
import { EditorView } from "@codemirror/view";
import { tags as t } from "@lezer/highlight";
import type { Aspetto } from "./bridge";

const struttura = (dark: boolean) =>
  EditorView.theme(
    {
      "&": { height: "100%", fontSize: "13px" },
      ".cm-scroller": { fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace", lineHeight: "1.65" },
      ".cm-content": { padding: "14px 0" },
      ".cm-line": { padding: "0 20px 0 6px" },
      ".cm-gutters": { backgroundColor: "transparent", border: "none", color: dark ? "#5c6370" : "#b4b8bf" },
      ".cm-lineNumbers .cm-gutterElement": { padding: "0 6px 0 14px", minWidth: "20px" },
      ".cm-activeLine": { backgroundColor: dark ? "#2c313a" : "#f5f7fa" },
      ".cm-activeLineGutter": { backgroundColor: "transparent", color: dark ? "#abb2bf" : "#57606a" },
      ".cm-foldGutter .cm-gutterElement": { color: dark ? "#4b5263" : "#c8ccd2" },
    },
    { dark },
  );

const chiaro = HighlightStyle.define([
  { tag: [t.keyword, t.operatorKeyword, t.modifier], color: "#cf222e" },
  { tag: [t.string, t.special(t.string), t.regexp], color: "#0a3069" },
  { tag: [t.comment, t.meta], color: "#6e7781", fontStyle: "italic" },
  { tag: [t.number, t.bool, t.atom, t.constant(t.name)], color: "#0550ae" },
  { tag: [t.typeName, t.className, t.definition(t.name), t.labelName], color: "#8250df" },
  { tag: [t.propertyName, t.attributeName, t.variableName], color: "#953800" },
  { tag: [t.operator, t.punctuation, t.bracket, t.separator], color: "#57606a" },
  { tag: t.heading, color: "#0550ae", fontWeight: "600" },
  { tag: t.strong, fontWeight: "600" },
  { tag: t.emphasis, fontStyle: "italic" },
  { tag: t.strikethrough, textDecoration: "line-through" },
  { tag: [t.link, t.url], color: "#0969da", textDecoration: "underline" },
  { tag: t.monospace, color: "#24292f" },
  { tag: t.invalid, color: "#cf222e", textDecoration: "underline wavy" },
]);

/** Light or dark theme of the Sorgente. */
export const temaSorgente = (aspetto: Aspetto): Extension =>
  aspetto === "scuro" ? [oneDark, struttura(true)] : [syntaxHighlighting(chiaro), struttura(false)];
