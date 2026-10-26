# Candidati per il nome dell'app - secondo giro

Ricerca del 2026-10-26, seguito di `candidati-nome.md`. Solo nomi non italiani, reali o inventati, che evocano anche indirettamente diagrammi o architettura (software o edilizia: piante, disegno tecnico, nodi e archi). Classifica indicativa per aderenza al significato e assenza di collisioni: la scelta finale spetta al ticket di grilling.

## Metodo e fonti primarie

- Homebrew: API ufficiale `https://formulae.brew.sh/api/formula/<nome>.json` e `.../api/cask/<nome>.json` (200 = esiste, 404 = libero). Copre solo homebrew-core e homebrew-cask, non i tap di terze parti.
- Domini `.app` / `.dev`: RDAP del registry Google, `https://pubapi.registry.google/rdap/domain/<nome>.<tld>` (200 = registrato, 404 = non registrato). Le risposte 429 (rate limit) sono state ripetute fino a un 200/404. Disponibilità indicativa: non verifica prezzi premium o domini riservati.
- GitHub: `gh search repos <nome> --match name --sort stars` (prime 3 per stelle).
- App macOS e marchi: ricerche web, con link alle pagine trovate (App Store, siti dei produttori, Justia per USPTO). Nessuna interrogazione diretta di USPTO TSDR o EUIPO: i marchi sono "evidenti", non verificati legalmente.

## Classifica

| # | Nome | Significato / aggancio | Homebrew | .app | .dev | App omonime | GitHub rilevanti | Marchi evidenti |
|---|------|------------------------|----------|------|------|-------------|------------------|-----------------|
| 1 | isoplan | inventato: iso(metrico) + plan, pianta/vista tecnica | libero | libero | libero | nessuna; il più vicino è ISOPlanner, app Microsoft 365 per compliance ISO [1] | nessuno esatto (solo `isoplants`, `isoplane` da 1 stella) | nessuno trovato |
| 2 | limn | to limn (ingl.): disegnare, delineare, ritrarre | libero | registrato | registrato | nessuna app Mac trovata (solo Limnos AR, Limitless) [2] | christolliday/limn 404 stelle, libreria GUI sperimentale; progval/Limnoria 675 (bot IRC, nome diverso) | nessuno per LIMN; LIMNO registrato USPTO in classe 42 (LIMNO Co.) [3] |
| 3 | cyano | da cyanotype, il processo di stampa dei blueprint | libero (esiste la formula `cyan`, nome diverso) | registrato | libero | nessuna app Cyano; filtro web Cyanotype Effect e app Canva AI Cyanotype Print [4] | ticki/cyano 76 stelle, transpiler Rust->JS WIP; google/cyanobyte 84 (nome diverso) | nessuno trovato |
| 4 | ichno | da ichnography: pianta orizzontale di un edificio | libero | libero | registrato | nessuna app; IchnoGIS (software per icnofossili) e rivista Ichnos [5] | nessuno esatto (solo `drag-ichnography` 24, `ichnos` 8) | nessuno trovato; significato poco noto |
| 5 | tracery | traforo delle finestre gotiche, disegno geometrico; richiama "trace" | libero | registrato | registrato | nessuna app Mac; plugin aescripts Tracery per After Effects (tracking) [6] | galaxykate/tracery 2225 stelle, generatore di testo a grammatica | nessuno trovato |
| 6 | axo | abbreviazione di axonometric (vista assonometrica) | libero | registrato | registrato | nessuna app di diagrammi trovata [7] | nessuno esatto (solo fuzzy: axolotl, axonhub) | nessuno per AXO; vicini AXON (più registrazioni) e AXOS [8] |
| 7 | lintel | architrave (architettura edilizia) | libero | registrato | registrato | nessuna app Mac trovata [9] | dukebw/lintel 261 stelle, decoder video Python; shakibbinkabir/lintel 14, toolkit Windows per agenti AI | nessuno trovato; come comando CLI si confonde con `lint` |
| 8 | skemo | inventato: da schema/skema | libero | registrato | registrato | nessuna (solo Skimo, Skymemo) [10] | mseefelder/skemo 3 stelle, modellazione da sketch | nessuno trovato |
| 9 | edgewise | nodi e archi (edge), "di taglio" | libero | registrato | registrato | nessuna app Mac trovata [11] | agritheory/edgewise 20 (ORM EdgeDB); testedminds/edgewise 7 (libreria grafi Clojure) | nessuno trovato; 8 lettere, lungo da digitare |
| 10 | corbel | mensola architettonica | libero | registrato | registrato | nessuna app trovata | Corbell-AI/Corbell 630 stelle, generazione spec da code graph (nome quasi identico, dominio vicino) | nessun marchio CORBEL software; owner Sungard Corbel e Corbel & Company con marchi di altro nome [12] |
| 11 | trestle | cavalletto / ponte a traliccio | libero | registrato | registrato | non cercate | TrestleAdmin/trestle 1994 stelle (admin Rails); oscal-compass/compliance-trestle 287 | non cercati |
| 12 | lattice | reticolo, grafo regolare | libero | registrato | registrato | non cercate | solo progetti NLP (LatticeLSTM 1832); jeffhajewski/latticedb 742 (knowledge graph) | non cercati; parola generica molto usata |
| 13 | ortho | proiezione ortogonale, disegno tecnico | libero | registrato | registrato | non cercate | davidemms/OrthoFinder 877; oscarpilote/Ortho4XP 570 (nomi diversi) | non cercati |
| 14 | drafta | inventato: draft + a | libero | registrato | libero | non cercate | nessuno esatto (solo fuzzy: draftail) | non cercati |
| 15 | elevo | inventato: da elevation (prospetto) | libero | registrato | registrato | non cercate | nessuno esatto (solo ELEvoHI 5) | non cercati |
| 16 | diagrama | diagramma in spagnolo/portoghese | libero | registrato | libero | Todo Diagrama IA (iOS) [13] | nessuno esatto (solo `diagramatics` 153) | non cercati; poco distintivo |

Esclusi per collisione diretta: `keystone` (formula Homebrew: assembler Keystone [14]), `dgrm` (Dgrm.net, editor di flowchart, AlexeyBoyko/DgrmJS 1131 stelle [15]), `diagrm` (Diagrm, tool web di diagrammi per system design; `.app` e `.dev` liberi [16]), `axon` (Axon, utility macOS per agenti AI su Accessibility API; AxonIQ/AxonFramework 3626 stelle; numerosi marchi AXON [7][8]), `vertx` (Eclipse Vert.x, 14682 stelle), `truss` (basetenlabs/truss 1225 stelle, CLI `truss` per servire modelli ML; varie app iOS/Mac "Truss" [17]), `nodal` (Nodal, software musicale per macOS basato su grafo di nodi e archi; keithwhor/nodal 4475 stelle [18]), `plano` (katanemo/plano 7099 stelle, proxy AI). Esclusi per domini `.app`/`.dev` entrambi registrati e nessun vantaggio: blueprnt, schemr (anche benweier/Schemr, selettore schemi Sublime Text, 134 stelle), graphe, archd.

Esclusi perché evocano solo finestra/luce e non diagrammi o architettura (controllati con lo stesso metodo): `lumen` (cask Homebrew: Lumen, luminosità automatica; jnsahaj/lumen 2898 stelle, viewer di git diff), `easel` (CreateJS/EaselJS 8169, ZJU-REAL/Easel 4109), `inkwell` (TheDan64/inkwell 3034; 4worlds4w-svg/inkwell, editor Markdown), `vane` (ItzCrazyKns/Vane 37759), oriel, transom, mullion, fenestra, optic, sightline, diorama, plinth, atelier (tutti con `.app` e `.dev` registrati), `nib` (unico con `.app` e `.dev` liberi; stylus/nib 1880 stelle, e "nib" è anche il formato dei file Interface Builder di macOS). Scartati per lo stesso motivo anche pictor, vitrine, limner, depict, ocular, eyelet (tutti con `.app` e `.dev` registrati).

## Note per la scelta

- Solo `isoplan` ha Homebrew, `.app` e `.dev` tutti liberi e nessun omonimo rilevante.
- `limn`, `axo` e `ichno` sono i più corti come comando CLI (3-5 lettere); `axo` ha i marchi AXON/AXOS vicini.
- `cyano` e `ichno` hanno il legame più diretto con il disegno architettonico (blueprint, pianta), ma il significato non è immediato.
- `tracery` è il nome più evocativo, ma il nome è già associato a una libreria JS popolare.

## Fonti

1. https://www.capterra.co.uk/software/1048916/isoplanner
2. https://apps.apple.com/py/app/limnos-ar/id6474610465 ; https://help.limitless.ai/en/articles/9096513-how-do-i-download-install-the-mac-app
3. https://gleanmark.com/trademark/uspto-79360083
4. https://effect.app/effects/cyanotype ; https://www.canva.com/apps/AAHAAMlsN9I/ai-cyanotype-print
5. https://air.unimi.it/handle/2434/324912 ; https://informahealthcare.com/gich20
6. https://filecr.com/macos/aescripts-tracery-for-mac/ ; https://en.wikipedia.org/wiki/Tracery
7. https://awesome.ecosyste.ms/projects/github.com%2Fbleugreen%2Faxon
8. https://trademarks.justia.com/866/16/axon-86616254.html ; https://trademarks.justia.com/981/01/axon-98101579.html ; https://gleanmark.com/search?q=AXOS
9. https://apps.apple.com/us/app/trussone/id1661230482 (ricerca "Lintel app macOS": nessuna app trovata)
10. https://www.etcentric.org/tag/skimo ; https://apps.apple.com/us/app/id1160534455
11. https://en.wikipedia.org/wiki/Nodal_(software) (ricerca "Edgewise app Mac": nessuna app trovata)
12. https://trademark.justia.com/owners/sungard-corbel-llc-492502 ; https://trademark.justia.com/owners/corbel-company-591655
13. https://apps.apple.com/us/app/%EB%AA%A8%EB%93%A0-%EB%8B%A4%EC%9D%B4%EC%96%B4%EA%B7%B8%EB%9E%A8-ai/id6738431606?l=pt-BR
14. https://formulae.brew.sh/api/formula/keystone.json
15. https://appsource.microsoft.com/en-us/product/web-apps/boykotech.flowchart-editor-dgrm ; https://bestofjs.org/projects/dgrmjs
16. https://www.producthunt.com/p/diagrm ; https://parse.gl/brands/diagrm-io
17. https://apps.apple.com/us/app/trussone/id1661230482 ; https://apps.apple.com/us/app/cosmic-truss/id516922759
18. https://en.wikipedia.org/wiki/Nodal_(software)
