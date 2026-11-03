import { postToHost } from "./bridge";
import "./style.css";

const sorgente = document.createElement("textarea");
sorgente.spellcheck = false;
document.body.append(sorgente);

sorgente.addEventListener("input", () => postToHost({ type: "contentChanged", content: sorgente.value }));

window.hydragram = {
  load({ content }) {
    sorgente.value = content;
    postToHost({ type: "renderState", ok: true });
  },
};
