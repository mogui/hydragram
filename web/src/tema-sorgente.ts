import { HighlightStyle, syntaxHighlighting } from "@codemirror/language";
import type { Extension } from "@codemirror/state";
import { EditorView } from "@codemirror/view";
import { tags as t } from "@lezer/highlight";
import type { Aspetto } from "./bridge";

/** Global theme of the Sorgente, chosen in the app; each has a light and a dark variant that follows the Aspetto. */
export type TemaEditor = "github" | "one" | "solarized" | "nord";

interface Palette {
  bg: string; fg: string; gutter: string; gutterActive: string; activeLine: string; selection: string; cursor: string;
  keyword: string; string: string; comment: string; number: string; type: string; property: string; operator: string; heading: string; link: string;
}

const palette: Record<TemaEditor, Record<Aspetto, Palette>> = {
  github: {
    chiaro: {
      bg: "#ffffff", fg: "#24292f", gutter: "#b4b8bf", gutterActive: "#57606a", activeLine: "#f5f7fa", selection: "#cfe3ff", cursor: "#0969da",
      keyword: "#cf222e", string: "#0a3069", comment: "#6e7781", number: "#0550ae", type: "#8250df", property: "#953800", operator: "#57606a", heading: "#0550ae", link: "#0969da",
    },
    scuro: {
      bg: "#22272e", fg: "#adbac7", gutter: "#545d68", gutterActive: "#adbac7", activeLine: "#2d333b", selection: "#2e4c77", cursor: "#539bf5",
      keyword: "#f47067", string: "#96d0ff", comment: "#768390", number: "#6cb6ff", type: "#dcbdfb", property: "#f69d50", operator: "#768390", heading: "#6cb6ff", link: "#539bf5",
    },
  },
  one: {
    chiaro: {
      bg: "#fafafa", fg: "#383a42", gutter: "#b0b2b8", gutterActive: "#383a42", activeLine: "#f0f0f1", selection: "#e2e4e9", cursor: "#526fff",
      keyword: "#a626a4", string: "#50a14f", comment: "#a0a1a7", number: "#986801", type: "#c18401", property: "#e45649", operator: "#0184bc", heading: "#e45649", link: "#4078f2",
    },
    scuro: {
      bg: "#282c34", fg: "#abb2bf", gutter: "#4b5263", gutterActive: "#abb2bf", activeLine: "#2c313a", selection: "#3e4451", cursor: "#528bff",
      keyword: "#c678dd", string: "#98c379", comment: "#7f848e", number: "#d19a66", type: "#e5c07b", property: "#e06c75", operator: "#56b6c2", heading: "#e06c75", link: "#61afef",
    },
  },
  solarized: {
    chiaro: {
      bg: "#fdf6e3", fg: "#657b83", gutter: "#b9b49f", gutterActive: "#586e75", activeLine: "#eee8d5", selection: "#e4ddc8", cursor: "#268bd2",
      keyword: "#859900", string: "#2aa198", comment: "#93a1a1", number: "#d33682", type: "#b58900", property: "#268bd2", operator: "#6c71c4", heading: "#cb4b16", link: "#268bd2",
    },
    scuro: {
      bg: "#002b36", fg: "#839496", gutter: "#3c5a62", gutterActive: "#93a1a1", activeLine: "#073642", selection: "#0d4a5a", cursor: "#268bd2",
      keyword: "#859900", string: "#2aa198", comment: "#586e75", number: "#d33682", type: "#b58900", property: "#268bd2", operator: "#6c71c4", heading: "#cb4b16", link: "#268bd2",
    },
  },
  nord: {
    chiaro: {
      bg: "#eceff4", fg: "#2e3440", gutter: "#a3abbb", gutterActive: "#4c566a", activeLine: "#e3e7ee", selection: "#d8dee9", cursor: "#5e81ac",
      keyword: "#5e81ac", string: "#55803a", comment: "#8a93a5", number: "#9a5a92", type: "#3b7b80", property: "#3f7f9a", operator: "#5e81ac", heading: "#5e81ac", link: "#5e81ac",
    },
    scuro: {
      bg: "#2e3440", fg: "#d8dee9", gutter: "#4c566a", gutterActive: "#d8dee9", activeLine: "#3b4252", selection: "#434c5e", cursor: "#88c0d0",
      keyword: "#81a1c1", string: "#a3be8c", comment: "#616e88", number: "#b48ead", type: "#8fbcbb", property: "#88c0d0", operator: "#81a1c1", heading: "#88c0d0", link: "#88c0d0",
    },
  },
};

const crea = (p: Palette, dark: boolean): Extension => [
  EditorView.theme(
    {
      "&": { height: "100%", fontSize: "13px", color: p.fg, backgroundColor: p.bg },
      ".cm-scroller": { fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace", lineHeight: "1.65" },
      ".cm-content": { padding: "14px 0", caretColor: p.cursor },
      ".cm-line": { padding: "0 20px 0 6px" },
      ".cm-cursor, .cm-dropCursor": { borderLeftColor: p.cursor },
      "&.cm-focused > .cm-scroller > .cm-selectionLayer .cm-selectionBackground, .cm-selectionBackground, .cm-content ::selection": { backgroundColor: p.selection },
      ".cm-gutters": { backgroundColor: "transparent", border: "none", color: p.gutter },
      ".cm-lineNumbers .cm-gutterElement": { padding: "0 6px 0 14px", minWidth: "20px" },
      ".cm-activeLine": { backgroundColor: p.activeLine },
      ".cm-activeLineGutter": { backgroundColor: "transparent", color: p.gutterActive },
      ".cm-foldGutter .cm-gutterElement": { color: p.gutter },
      ".cm-matchingBracket, &.cm-focused .cm-matchingBracket": { backgroundColor: p.selection, outline: "none" },
      ".cm-tooltip": { backgroundColor: p.bg, color: p.fg, border: `1px solid ${p.selection}` },
    },
    { dark },
  ),
  syntaxHighlighting(
    HighlightStyle.define([
      { tag: [t.keyword, t.operatorKeyword, t.modifier], color: p.keyword },
      { tag: [t.string, t.special(t.string), t.regexp], color: p.string },
      { tag: [t.comment, t.meta], color: p.comment, fontStyle: "italic" },
      { tag: [t.number, t.bool, t.atom, t.constant(t.name)], color: p.number },
      { tag: [t.typeName, t.className, t.definition(t.name), t.labelName], color: p.type },
      { tag: [t.propertyName, t.attributeName, t.variableName], color: p.property },
      { tag: [t.operator, t.punctuation, t.bracket, t.separator], color: p.operator },
      { tag: t.heading, color: p.heading, fontWeight: "600" },
      { tag: t.strong, fontWeight: "600" },
      { tag: t.emphasis, fontStyle: "italic" },
      { tag: t.strikethrough, textDecoration: "line-through" },
      { tag: [t.link, t.url], color: p.link, textDecoration: "underline" },
      { tag: t.invalid, color: p.keyword, textDecoration: "underline wavy" },
    ]),
  ),
];

const temi = Object.fromEntries(
  Object.entries(palette).map(([id, variants]) => [id, { chiaro: crea(variants.chiaro, false), scuro: crea(variants.scuro, true) }]),
) as Record<TemaEditor, Record<Aspetto, Extension>>;

/** The Sorgente theme for `tema` in `aspetto`; an unknown id falls back to GitHub. */
export const temaSorgente = (aspetto: Aspetto, tema: TemaEditor = "github"): Extension => (temi[tema] ?? temi.github)[aspetto];
