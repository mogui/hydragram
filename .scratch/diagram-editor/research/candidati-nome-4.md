# Candidati per il nome dell'app - quarto giro

Ricerca del 2026-10-26, seguito di `candidati-nome.md`, `candidati-nome-2.md` e `candidati-nome-3.md`. Criterio: un'analogia fantasy o mitologica che esprime molteplicità (i 6 formati della v1: PlantUML, Mermaid, D2, Graphviz DOT, Excalidraw, Markdown), seguita da "draw" oppure "gram" (diagram). Esempio di riferimento: `hydragram`. L'app è soprattutto un visualizzatore live dei file modificati da un agente AI, con un comando CLI.

Classifica indicativa unica per forza dell'analogia, aderenza al ruolo di visualizzatore e assenza di collisioni: la scelta finale spetta al ticket di grilling. I nomi `chimeragram`, `chimeradraw`, `legiongram`, `proteodraw`, `argusdraw`, `cerberogram` sono aggiunti in questa ricerca.

## Metodo e fonti primarie

- Homebrew: API ufficiale `https://formulae.brew.sh/api/formula/<nome>.json` e `.../api/cask/<nome>.json` (200 = esiste, 404 = libero). Copre solo homebrew-core e homebrew-cask, non i tap di terze parti.
- Domini `.app` / `.dev`: RDAP del registry Google, `https://pubapi.registry.google/rdap/domain/<nome>.<tld>` (200 = registrato, 404 = non registrato). Le risposte 429 (rate limit) sono state ripetute fino a un 200/404. Disponibilità indicativa: non verifica prezzi premium o domini riservati.
- GitHub: `gh search repos <nome> --match name --sort stars` (prime 3 per stelle).
- App macOS e marchi: ricerche web per tutti i candidati, con link alle pagine trovate (App Store, siti dei produttori, Justia per USPTO). Nessuna interrogazione diretta di USPTO TSDR o EUIPO: i marchi sono "evidenti", non verificati legalmente.

## Classifica

| # | Nome | Analogia | Molteplicità e aggancio al prodotto | Homebrew | .app | .dev | App omonime | GitHub rilevanti | Marchi evidenti |
|---|------|----------|--------------------------------------|----------|------|------|-------------|------------------|-----------------|
| 1 | hydragram | Idra di Lerna: serpente a molte teste che ricrescono | una testa per formato; un solo corpo (l'app) che guarda in molte direzioni | libero | libero | libero | nessuna; solo app di idratazione (Hydrate, Hydrify) e HyDRA dell'esercito USA per Android [1] | izyankk/hydragram 1 stella (senza descrizione) | nessuno per HYDRAGRAM; più marchi HYDRA USPTO in classe 9, uno attivo del 2025 per SDK di videogiochi [2] |
| 2 | argusgram | Argo Panoptes: gigante dai cento occhi, guardiano che non dorme mai | molti occhi = molti formati; "guardiano sempre sveglio" = visualizzatore live dei file dell'agente | libero | libero | libero | nessuna [3] | nessuno | nessuno trovato [3] |
| 3 | hecatogram | Ecatonchiri: giganti dalle cento mani e cinquanta teste | cento mani = molti formati, disegnati in parallelo | libero | libero | libero | nessuna [3] | nessuno | nessuno trovato; si confonde con "hectogram" (ettogrammo, 100 g) |
| 4 | chimeragram | Chimera: mostro composto da leone, capra e serpente | un corpo fatto di parti diverse = un'app fatta di formati diversi | libero | libero | libero | nessuna; solo Heos Chimera (editor web di collage) e Chimera Painter (prototipo Google) [4] | nessuno | nessuno trovato [4]; "chimera" significa anche "illusione" |
| 5 | hydradraw | Idra di Lerna | come `hydragram`, con "draw" | libero | libero | libero | nessuna; il più vicino è HyDraw, tool Java accademico per disegnare grafi (ZIB) [5] | nessuno | nessuno per HYDRADRAW; marchi HYDRA in classe 9 [2] |
| 6 | medusagram | Medusa: Gorgone con chioma di serpenti; anche la medusa con i tentacoli | molti serpenti/tentacoli = molti formati; lo sguardo come visualizzazione | libero | libero | libero | nessuna; solo Medusapp, app di citizen science sulle meduse [3] | nessuno | nessuno trovato; lo sguardo di Medusa pietrifica (connotazione negativa) |
| 7 | legiongram | Legione: "Il mio nome è Legione, perché siamo in molti" (Vangelo di Marco), ripreso dal fantasy | il nome stesso dice "siamo molti" | libero | libero | libero | nessuna [4] | nessuno | nessuno trovato; origine biblica e demoniaca più che fantasy |
| 8 | argusdraw | Argo Panoptes | come `argusgram`, con "draw" | libero | libero | libero | nessuna [3] | nessuno | nessuno trovato |
| 9 | chimeradraw | Chimera | come `chimeragram`, con "draw" | libero | libero | libero | nessuna [4] | nessuno | nessuno trovato |
| 10 | cerberogram | Cerbero: cane a tre teste guardiano dell'Ade | teste multiple e ruolo di guardiano (visualizzatore); tre teste per sei formati | libero | libero | libero | nessuna; solo Cerberus, vecchia utility Windows per webcam [6] | nessuno | nessuno trovato |
| 11 | polypgram | polypus: polpo in latino e greco ("molti piedi"); il polipo marino | molti piedi = molti formati; richiama il tema polpo del terzo giro | libero | libero | libero | nessuna; solo Poligram ATS e Polygram (app iPhone 2017, nome diverso) [7] | nessuno | nessuno trovato; "polyp" in inglese è anche il polipo medico |
| 12 | proteodraw | Proteo: dio marino che cambia forma a volontà | una sola entità che assume molte forme = un'app che rende molti formati | libero | libero | libero | nessuna; il più vicino è ProtDraw, programma Perl per diagrammi di proteine [5] | nessuno | nessuno trovato; "proteo-" si legge come "proteina" |
| 13 | swarmgram | sciame (swarm), immagine fantasy/sci-fi di molti individui come uno | molti elementi coordinati | libero | libero | libero | nessuna [7] | swarmgram/lewsearch-predictions 0 (organizzazione omonima) | nessuno trovato; analogia poco fantasy |
| 14 | myriagram | myrias: diecimila, una miriade | moltitudine | libero | libero | libero | nessuna [7] | organizzazione Myriagram (go-nebulas 1, ERC20 0, progetti blockchain) | nessuno trovato; "myriagram" è un'unità di massa (10 kg) dismessa [8] |
| 15 | multigram | nessuna analogia fantasy: multi + gram | molti diagrammi, in modo letterale | libero | libero | libero | nessuna app Mac; PyMultigram (gestione di più client Telegram) [9] | multiformats/multigram 29 (protocollo di rete); cdn0x12/Multigram 10 (build di Telegram); multiformats/go-multigram 6 | nessuno per MULTIGRAM; vicino MUSIGRAM per software audio [10] |
| 16 | prismgram | prisma: divide la luce in molti colori | una sorgente, molte rese; analogia ottica più che fantasy | libero | registrato | libero | nessuna; solo app Prisma e PRISM Live Studio [11] | Svat1r/PrismGram 0 (client Telegram Desktop); paranoiacXD/prismGram 0; VastSea0/prismgram 0 | nessuno per PRISMGRAM [12] |
| 17 | hexagram | esagramma: stella a sei punte; i 64 esagrammi dell'I Ching | sei punte = sei formati | libero | registrato | registrato | nessuna app "Hexagram"; molte app I Ching per Mac e iPad (I Ching, Yijing) [13] | wuyr/HexagramDecoder 89; qntm/hexagram-encode 61; urschrei/hexagrams 12 | nessuno trovato; parola comune, difficile da distinguere |

Esclusi per collisione diretta: `kaleidraw` (KaleiDraw, app iPhone di disegno a caleidoscopio di Marco Frisan e Giovanni Dal Negro; repo nebinbiju1/kaleidraw e theiliad/kaleidraw, app di disegno a caleidoscopio [14]), `kaleidogram` (marchio USPTO KALEIDOGRAM di C. Bennett Scopes, Inc. per caleidoscopi; Kaleidogram con (R) è un prodotto olografico di Dai Nippon Printing; nell'ambito Mac c'è anche Kaleidoscope, app di diff con cask `ksdiff` [15]), `polygram` (marchio POLYGRAM di Universal International Music B.V., l'etichetta discografica PolyGram; domanda POLYGRAM per software di Clipo, Inc. abbandonata nel 2021; app Polygrams - Tangram Puzzles; `.app` e `.dev` registrati [16]). `kaleidraw` e `kaleidogram` hanno Homebrew, `.app` e `.dev` liberi.

## Note per la scelta

- Analogie più forti (creatura unica con parti multiple): `hydragram`, `argusgram`, `hecatogram`, `chimeragram`, `medusagram`, `cerberogram`.
- `argusgram` e `argusdraw` sono gli unici in cui l'analogia copre anche il ruolo di visualizzatore live (gli occhi che guardano sempre i file).
- `chimeragram` è l'unico in cui le parti sono di natura diversa, come i formati.
- Hanno Homebrew, `.app` e `.dev` tutti liberi e nessun omonimo rilevante: hydragram, argusgram, hecatogram, chimeragram, hydradraw, medusagram, legiongram, argusdraw, chimeradraw, cerberogram, polypgram, proteodraw.
- Più corti come comando CLI: `hydradraw`, `argusdraw`, `hydragram`, `argusgram`, `polypgram`, `multigram`, `prismgram`, `swarmgram`, `myriagram` (9 lettere), `hexagram` (8). Gli altri arrivano a 10-11 lettere.

## Fonti

1. https://www.gpsworld.com/tag/hydra ; https://apps.apple.com/us/app/id6472684650 ; https://read.cv/niklaspeterson/hydrify (ricerca "Hydragram app": nessuna app trovata)
2. https://trademark.justia.com/991/11/hydra-99111942.html ; https://trademarks.justia.com/991/11/hydra-99111936.html ; https://trademarks.justia.com/788/34/hydra-78834627.html
3. https://web.ua.es/es/marlabdenia/medusapp.html (ricerca "Argusgram OR Argusdraw OR Hecatogram OR Medusagram app": nessuna app trovata)
4. https://heosphorus.itch.io/heos-chimera ; https://thenextweb.com/neural/2020/11/18/googles-new-ai-tool-turns-your-terrible-drawings-into-hideous-monsters/ (ricerca "Chimeragram OR Chimeradraw OR Legiongram OR Cerberogram app": nessuna app trovata)
5. https://hydraw.zib.de/ ; https://www.onworks.net/software/linux/app-protdraw (ricerca "Hydradraw OR Proteodraw app": nessuna app trovata)
6. https://discmaster.textfiles.com/file/20648/Exame%20Informatica%20142.iso/Programas/Cerberus/CerberusSetup.exe/data/help/about.htm?html=true
7. https://apps.apple.com/de/app/poligram-ats/id1542739344 ; https://www.reasonwhy.es/actualidad/social-media/reconocimiento-facial-para-crear-emojis-la-nueva-tendencia-2017-08-30 (ricerca "Myriagram OR Swarmgram OR Polypgram app": nessuna app trovata)
8. https://en.wikipedia.org/wiki/Myriagram
9. https://pypi.tcis.de/data/web/json/PyMultigram ; https://github.com/multiformats/multigram ; https://github.com/cdn0x12/Multigram (ricerca "Multigram app Mac": nessuna app trovata)
10. https://trademarks.justia.com/owners/musigram-corp-2561867
11. https://en.wikipedia.org/wiki/Prisma_Labs ; https://apps.apple.com/app/id1319056339 ; https://github.com/Svat1r/PrismGram
12. Ricerca "Hydragram OR Kaleidogram OR Prismgram trademark": nessun marchio per HYDRAGRAM o PRISMGRAM
13. https://apps.apple.com/app/id6760003188 ; https://codeberg.org/jkaindl/Yijing ; https://rosettacheck.com/apps/g4bngbaj
14. https://www.macitynet.it/?p=4632 ; https://github.com/nebinbiju1/kaleidraw ; https://github.com/theiliad/kaleidraw
15. https://trademarks.justia.com/owners/c-bennett-scopes-inc-261137 ; https://history.siggraph.org/?p=142310 ; https://formulae.brew.sh/cask/ksdiff ; https://www.macworld.com/article/205751/kaleidoscope-2.html
16. https://trademarks.justia.com/owners/universal-international-music-b-v-3168321 ; https://ised-isde.canada.ca/cipo/trademark-search/1822572 ; https://trademark.justia.com/873/72/polygram-87372619.html ; https://apps.apple.com/app/id1403036309
