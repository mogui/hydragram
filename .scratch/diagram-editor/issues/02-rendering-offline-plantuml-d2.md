Type: research
Status: resolved
Blocked by: -
Map: [Diagram Editor](../map.md)

# Rendering offline di PlantUML e D2

## Question

Quali opzioni esistono per renderizzare PlantUML e D2 completamente offline dentro un'app macOS (JRE incluso nel bundle, build WASM/TeaVM/CheerpJ di PlantUML, D2 come binario Go o WASM), con quali costi in dimensione, latenza di rendering e licenza?

## Answer

- PlantUML ha bisogno di Graphviz solo per Usecase, Class, Object, Component, Deployment, State e Activity legacy. Il motore Java Smetana (`!pragma layout smetana`) li gestisce senza `dot`; il build JS ufficiale usa Viz.js (Graphviz in WASM).
- PlantUML in JS ufficiale (TeaVM, npm `@plantuml/core`, MIT dalla 1.2026.6): circa 5-7 MB (`plantuml.js` 3.4 MB + `viz-global.js` 1.4 MB), richiede un DOM (quindi WKWebView). In Chrome: caricamento 129 ms, poi circa 7-8 ms per render. Esiste anche un build Wasm GC sperimentale (+5 MB, Safari 18.2+).
- PlantUML native-image (binario ufficiale macOS arm64, GPL): 142 MB, circa 0.3 s per render a processo nuovo, sotto 1 ms a regime con processo lungo `-pipe` (circa 16 ms con `dot` esterno).
- PlantUML su JVM con JRE jlink (6 moduli, `java.desktop` incluso): JRE 46 MB + jar 8-30 MB (MIT/ASL/.../GPL), avvio circa 0.6-1 s, 3-5 ms a regime con processo lungo.
- PlantUML via CheerpJ (`plantuml/plantuml.js`, fermo al 2023): per self-hosting/offline serve una licenza commerciale CheerpJ.
- D2 (MPL-2.0) non dipende da Graphviz: dagre ed ELK sono in Go nativo dalla v0.8.2. Dalla v0.9.0 TALA e' open source e incluso, anche in WASM. Il PNG e' generato senza dipendenze esterne.
- D2 come binario Go: 40 MB (17 MB compresso), 20-70 ms per render a processo nuovo, quindi lanciabile a ogni aggiornamento dell'Anteprima.
- D2 in WASM (`@d2lang/d2`): `d2.wasm` 42 MB (bundle browser 11.5 MB), init circa 330 ms, poi circa 12 ms per render (dagre/ELK) e circa 146 ms con TALA.
- Misure locali su M3 Pro con diagrammi piccoli: indicano l'ordine di grandezza, non sono un benchmark.

Dettagli: [rendering-offline-plantuml-d2.md](../research/rendering-offline-plantuml-d2.md)
