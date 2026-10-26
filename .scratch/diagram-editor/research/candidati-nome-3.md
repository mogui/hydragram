# Candidati per il nome dell'app - terzo giro

Ricerca del 2026-10-26, seguito di `candidati-nome.md` e `candidati-nome-2.md`. Solo nomi non italiani, reali o inventati, con tono giocoso/fantasy che richiama i formati supportati. Due temi:

- **Mare e leggenda**: PlantUML (pianta), Mermaid (mare, sirena), Excalidraw (gioco di parole su Excalibur: leggenda arturiana, Dama del Lago).
- **Polpo**: i tentacoli come i 6 formati della v1 (Excalidraw, PlantUML, Mermaid, D2, Graphviz DOT, Markdown); l'inchiostro del polpo come inchiostro da disegno.

Classifica indicativa unica per aderenza al tema e assenza di collisioni: la scelta finale spetta al ticket di grilling.

## Metodo e fonti primarie

- Homebrew: API ufficiale `https://formulae.brew.sh/api/formula/<nome>.json` e `.../api/cask/<nome>.json` (200 = esiste, 404 = libero). Copre solo homebrew-core e homebrew-cask, non i tap di terze parti.
- Domini `.app` / `.dev`: RDAP del registry Google, `https://pubapi.registry.google/rdap/domain/<nome>.<tld>` (200 = registrato, 404 = non registrato). Le risposte 429 (rate limit) sono state ripetute fino a un 200/404. Disponibilità indicativa: non verifica prezzi premium o domini riservati.
- GitHub: `gh search repos <nome> --match name --sort stars` (prime 3 per stelle).
- App macOS e marchi: ricerche web per tutti i candidati, con link alle pagine trovate (App Store, siti dei produttori, Justia per USPTO). Nessuna interrogazione diretta di USPTO TSDR o EUIPO: i marchi sono "evidenti", non verificati legalmente.

## Classifica

| # | Nome | Tema | Significato | Aggancio ai formati | Homebrew | .app | .dev | App omonime | GitHub rilevanti | Marchi evidenti |
|---|------|------|-------------|---------------------|----------|------|------|-------------|------------------|-----------------|
| 1 | kelpblade | mare e leggenda | inventato: kelp (alga gigante) + blade (lama); in botanica le "foglie" del kelp si chiamano blade | tutti e tre: pianta marina (PlantUML + Mermaid) e spada (Excalidraw/Excalibur) | libero | libero | libero | nessuna; il più vicino è il gioco iOS Sea Blade [1] | nessuno | nessuno trovato; 9 lettere, lungo come comando CLI |
| 2 | hexapus | polpo | "polpo a sei tentacoli": nome dato a Henry, polpo con 6 braccia di un acquario inglese; anche genere di granchi | 6 tentacoli = 6 formati della v1 | libero | libero | libero | nessuna [2] | TahaSabir0/FLARE26-Hexapus 4 stelle (imaging medico); bentappin/hexapus 1 | nessuno trovato; vicini HEXAPULSE, HEXACUS [3] |
| 3 | merlily | mare e leggenda | inventato: mer (mare, mermaid) + lily (giglio d'acqua); suona come Merlin | tutti e tre: sirena (Mermaid), pianta (PlantUML), Merlino (leggenda arturiana, Excalidraw) | libero | libero | libero | nessuna; solo app di saloni "Lily" e il sintetizzatore vocale Merli [4] | Merlily/Merlily 0 stelle (profilo GitHub) | nessuno trovato |
| 4 | hexink | polpo | inventato: hex (sei) + ink (inchiostro) | 6 formati + inchiostro del polpo/da disegno | libero | libero | libero | nessuna [5] | nessuno esatto (solo repo da 0 stelle con prefisso `hexin`) | nessuno trovato |
| 5 | merwort | mare e leggenda | inventato: mer (mare, sirena) + wort (pianta, erba, come in mugwort) | Mermaid + PlantUML; suono medievale/erbario vicino al tono arturiano | libero | libero | libero | nessuna; solo voci di dizionario su piante -wort [6] | nessuno | nessuno trovato |
| 6 | octoink | polpo | inventato: octo(pus) + ink | tentacoli = formati + inchiostro | libero | libero | libero | nessuna [5] | mavishay/OctoInk 0 stelle, app Electron che incapsula agenti AI; Chompworks/OctoInky 1 | nessuno per OCTOINK; OCTO registrato USPTO in classe 9 [7] |
| 7 | nimue | mare e leggenda | Dama del Lago: consegna Excalibur ad Artù, spirito delle acque | Excalidraw (Excalibur) + Mermaid (acqua); nessuna pianta | libero | registrato | registrato | nessuna app Mac trovata (solo NIM Studio, Classic Nim) [8] | CFSworks/nimue 245 stelle, script di jailbreak per TV Sony Bravia; pragmagic/nimue4 101 (Nim per Unreal Engine 4) | nessuno per NIMUE; vicini NIMBUS, NIMWAY [9] |
| 8 | lakeblade | mare e leggenda | inventato: lake (Dama del Lago) + blade (Excalibur) | Excalidraw + acqua (Mermaid); nessuna pianta | libero | libero | libero | nessuna; il più vicino è il gioco iOS Sea Blade [1] | nessuno | nessuno trovato |
| 9 | inkarm | polpo | inventato: ink + arm (braccio del polpo) | tentacoli = formati + inchiostro | libero | libero | libero | nessuna [5] | digitalzany/inkarms 4 stelle, agente AI locale "con otto braccia" (stesso tema, vicino all'ambito agenti AI) | nessuno trovato |
| 10 | mermaplant | mare e leggenda | inventato: mermaid + plant | Mermaid + PlantUML in modo esplicito; nessun Excalidraw | libero | libero | libero | nessuna; solo app di cura piante (Plantaid, PlantMate) [10] | nessuno | nessuno trovato; 10 lettere, suono poco fluido |
| 11 | lilymaid | mare e leggenda | inventato: lily (ninfea) + maid (mermaid, Dama del Lago) | PlantUML + Mermaid + Dama del Lago | libero | libero | libero | nessuna; solo LilyKids e Lily (musica) [1] | lilmairhees/lilymaidumpling 0 (nome diverso) | nessuno trovato |
| 12 | tidewort | mare e leggenda | inventato: tide (marea) + wort (pianta) | Mermaid + PlantUML | libero | libero | libero | nessuna [6] | nessuno | nessuno trovato |
| 13 | excalimer | mare e leggenda | inventato: Excali(bur/draw) + mer (mare, mermaid) | Excalidraw + Mermaid; nessuna pianta | libero | libero | libero | nessuna [4] | nessuno | nessuno trovato; vicino al marchio Excalidraw |
| 14 | mermoss | mare e leggenda | inventato: mer (mare, sirena) + moss (muschio) | Mermaid + PlantUML | libero | libero | libero | nessuna [6] | nessuno | nessuno trovato; si legge anche "mer-moss" o "merm-oss" |
| 15 | inkfish | polpo | nome popolare inglese dei cefalopodi che spruzzano inchiostro | inchiostro da disegno; mare (Mermaid) | libero | registrato | libero | Inkfish, gioco di disegno per iPad di Disco Games [11] | bsycorp/inkfish 16 (proxy); adsr/inkfish 4 (sequencer MIDI) | nessuno trovato [3] |
| 16 | dulse | mare e leggenda | alga rossa commestibile (Palmaria palmata) | pianta marina: PlantUML + Mermaid | libero | libero | registrato | nessuna app; solo pagine sull'alga [12] | atl/dulse 1 stella (parser XML Python) | nessuno trovato; significato poco noto |
| 17 | polypen | polpo | inventato: polypus (latino per polpo) / poly (molti) + pen | molti formati + penna/inchiostro | libero | registrato | libero | nessuna [5] | sipenhd/polypen 0; salling-sdalabs/polypen 0 | nessuno trovato |
| 18 | kelpie | mare e leggenda | spirito d'acqua scozzese che cambia forma (cavallo) | acqua (Mermaid) + mutaforma come il multi-formato; richiama kelp (pianta) | libero | registrato | registrato | nessuna app Mac trovata [13] | friedpies/kelpie-pocket-synth 68; dhotson/kelpie 61 (web server PHP); AndRossi/Kelpie 47 | nessuno trovato [14]; troppo vicino a `kelp` (vedi esclusi) |
| 19 | tako | polpo | polpo in giapponese | tentacoli = formati | libero | registrato | registrato | Note Tako (note, iCloud) e TAKO (iPhone, community educativa) [15] | mikeal/tako 314 stelle (framework web); in cima takoyaki 1247 e takopi 1054 (nomi diversi) | nessuno per TAKO; TAKKO in domanda per software classe 9 [16] |
| 20 | inkpot | polpo | calamaio; richiama la sacca d'inchiostro del polpo | inchiostro da disegno | libero | registrato | registrato | nessuna app Mac (solo Inkdrop, Inkflow, Inklet) [17] | The-Chinese-Room/Inkpot 286 stelle (plugin Unreal per Ink); ciaranm/inkpot 152 (tema colori Vim) | nessuno per INKPOT; vicini INKFINDER, INKLINER [18] |
| 21 | undine | mare e leggenda | spirito elementale dell'acqua (Paracelso, Fouqué) | acqua (Mermaid); vicino alla Dama del Lago | libero | registrato | registrato | nessuna app Mac; solo libri e un gioco omonimo [19] | igmagollo/undine 6; MrThearMan/undine 5 (GraphQL per Django) | nessuno trovato [14] |
| 22 | cephalo | polpo | abbreviazione di cephalopod | tentacoli = formati | libero | registrato | registrato | Cephalo - Headache Diary (iPhone) [20] | solo nomi più lunghi: tapioki/cephalopoda 239 (tastiere); evgenyneu/Cephalopod 114 (Swift, audio) | nessuno trovato [3] |
| 23 | plantmaid | mare e leggenda | inventato: plant + (mer)maid | PlantUML + Mermaid | libero | registrato | libero | nessuna; solo app di cura piante [10] | nessuno | nessuno trovato; si legge come "domestica delle piante" |
| 24 | seagrass | mare e leggenda | fanerogama marina (Posidonia, Zostera) | pianta marina: PlantUML + Mermaid | libero | registrato | registrato | SeagrassSpotter, app iPhone di citizen science [21] | solo dataset e progetti di ricerca (12, 10, 8 stelle) | SEAGRASS registrato USPTO con classe primaria 9 [22] |
| 25 | nori | mare e leggenda | alga essiccata giapponese | pianta marina: PlantUML + Mermaid | libero | registrato | registrato | varie app Nori: Nori - Scan your food (iPhone), Nori family organizer, Nori Photo Strips Creator per macOS [23] | nessuno esatto in cima (mit-pdos/noria 5245, nome diverso) | NORI per ferri da stiro; NORIA per app mobili [24] |

Esclusi per collisione diretta, tema mare e leggenda: `kelp` (crhuber/kelp 226 stelle, package manager CLI `kelp` per macOS alternativo a Homebrew; stellar-deprecated/kelp 1123; marchi KELP USPTO attivi con classi 9/42 [25]), `selkie` (marchio SELKIE USPTO per software di utility di sistema, Tugboat Enterprises; selkies-project/selkies 2402 stelle; app SealSkin dello stesso progetto [26]), `avalon` (AvaloniaUI/Avalonia 31721 stelle; RubyLouvre/avalon 5769; più marchi AVALON USPTO, tra cui uno per software di Create Avalon Corp. [27]), `lagoon` (uselagoon/lagoon 605 stelle, piattaforma di delivery per sviluppatori con CLI `lagoon` in uselagoon/lagoon-cli; app Mac Leadoon di Lagoon Technologies [28]). Tutti e quattro hanno anche `.app` e `.dev` registrati.

Esclusi per collisione diretta, tema polpo: `octodraw` (Octodraw, modellatore 3D desktop per Linux, Windows, Mac e Android, su Snapcraft; `.app` e `.dev` liberi [29]), `tentacle` (Tentacle Sync Studio e Tentacle Setup, app macOS per timecode, con cask Homebrew `tentacle-sync-studio` [30]), `octavia` (openstack/octavia 197 stelle, load balancer; marchi OCTAVIA USPTO in classe 9, uno per load balancing cloud e uno con logo a polpo per software medico [31]), `sepia` (Nanako0129/sepia 3500 stelle, skill di scrittura per agenti AI; marchi software di Technologies Sepia Inc. [32]), `inkling` (marchio INKLING registrato per software di Inkling Systems; nuova domanda INKLING di Thinking Machines Lab per software di agenti AI; inkling/Subliminal 753 [33]), `kraken` (Kraken Desktop per macOS dell'exchange omonimo; GitKraken; uber/kraken 6773 stelle [34]), `octo` (OctoLaunch e OctoApp su Mac; ovity/octotree 23295 stelle; marchio OCTO USPTO in classe 9 [7][35]), `pulpo` (marchio PULPO registrato per software di Pulpomatic, S.L. [36]). Tutti tranne `octodraw` hanno anche `.app` e `.dev` registrati.

## Note per la scelta

- Solo `kelpblade` e `merlily` richiamano tutti e tre i formati del tema mare e leggenda; `hexapus` e `hexink` sono gli unici legati al numero esatto di formati (6).
- Hanno Homebrew, `.app` e `.dev` tutti liberi e nessun omonimo rilevante: kelpblade, hexapus, merlily, hexink, merwort, octoink, lakeblade, inkarm, mermaplant, lilymaid, tidewort, excalimer, mermoss.
- `hexapus` richiede di spiegare il "6": il legame con i formati è il più preciso, ma vale solo finché i formati sono sei.
- `nimue` è il richiamo più diretto alla leggenda arturiana, ma ha `.app` e `.dev` registrati e un repo GitHub omonimo da 245 stelle.
- I più corti come comando CLI: `tako`, `nori`, `dulse`, `nimue`, `hexink`, `inkarm` (4-6 lettere); poi `hexapus`, `merwort`, `merlily`, `octoink` (7).

## Fonti

1. https://apps.apple.com/app/id1611283671 ; https://apps.apple.com/app/id1546600386 ; https://alternativeto.net/software/lily/about
2. https://en.wikipedia.org/wiki/Hexapus ; https://www.foxnews.com/story/six-legged-octopus-discovered-at-english-aquarium (ricerca "Hexapus app": nessuna app trovata)
3. https://trademarks.justia.com/978/84/hexapulse-97884696.html (ricerca "HEXAPUS OR INKFISH OR CEPHALO trademark": nessun marchio trovato)
4. https://en.wikipedia.org/wiki/Merli_(software) ; https://apps.apple.com/us/app/id1639076030
5. https://alternativeto.net/software/inks-and-pens/about (ricerca "Hexink OR Octoink OR Inkarm OR Polypen app": nessuna app trovata)
6. https://www.merriam-webster.com/dictionary/mudwort (ricerca "Tidewort OR Merwort OR Mermoss app": nessuna app trovata)
7. https://trademarks.justia.com/883/71/octo-88371478.html
8. https://nim-studio.readthedocs.io/en/latest/installation.html ; https://apps.apple.com/app/id501414326
9. https://trademark.justia.com/875/90/nimway-87590584.html ; https://trademarks.justia.com/973/78/nimbus-97378841.html
10. https://apps.apple.com/app/id6451447492 ; https://apps.apple.com/cn/app/id6463711666
11. https://apps.apple.com/tz/app/inkfish/id1598104658
12. https://en.wikipedia.org/wiki/Palmaria_palmata (ricerca "Dulse app software": nessuna app trovata)
13. https://alternativeto.net/software/kelp/?p=2 (ricerca "Kelpie app macOS": nessuna app trovata)
14. https://trademarks.justia.com/979/30/kelp-97930370.html (ricerca "Kelpie OR Undine software trademark": nessun marchio trovato)
15. https://apps.apple.com/mx/app/note-tako/id6749778343 ; https://apps.apple.com/py/app/tako/id1069755032
16. https://trademark.justia.com/901/26/takko-90126896.html
17. https://forum.inkdrop.app/t/support-on-mac-store/2681 ; https://www.engadget.com/2010-01-12-inklet-turns-your-trackpad-into-a-wacom-style-tablet.html
18. https://trademarks.justia.com/owners/aha-software-corporation-624455
19. https://www.moddb.com/games/undine ; https://www.overdrive.com/media/218239/undine
20. https://apps.apple.com/app/id6749801188
21. https://mwm.ai/apps/seagrassspotter/1122588337 ; https://cardiff.ac.uk/news/view/1201433-seagrassspotter
22. https://trademarks.justia.com/878/89/seagrass-87889926.html
23. https://apps.apple.com/us/app/-/id6747323080 ; https://heynori.com/download ; https://www.waerfa.com/nori-photo-strips-creator
24. https://trademark.justia.com/category/trademark/2018/july/16/10.html ; https://trademark.justia.com/owners/noria-technologies-llc-3551722
25. https://github.com/crhuber/kelp ; https://trademarks.justia.com/979/30/kelp-97930370.html ; https://trademarks.justia.com/995/13/kelp-99513882.html
26. https://trademark.justia.com/owners/tugboat-enterprises-ltd-1360025 ; https://apps.apple.com/ph/app/sealskin/id6758210210 ; https://github.com/selkies-project/selkies
27. https://trademarks.justia.com/owners/create-avalon-corp-5221956 ; https://avaloniaui.net/avalonia/macos
28. https://github.com/uselagoon/lagoon ; https://github.com/uselagoon/lagoon-cli ; https://apps.apple.com/gb/app/leadoon/id6444059211
29. https://snapcraft.io/install/octodraw/ubuntu
30. https://formulae.brew.sh/cask/tentacle-sync-studio ; https://apps.apple.com/app/id1035157175
31. https://trademark.justia.com/863/19/octavia-86319369.html ; https://trademark.justia.com/878/67/octavia-87867496.html ; https://github.com/openstack/octavia
32. https://github.com/Nanako0129/sepia ; https://trademark.justia.com/owners/technologies-sepia-inc-635397
33. https://gleanmark.com/trademark/uspto-85049393 ; https://www.trademarkelite.com/trademark/trademark-detail/99900428/INKLING
34. https://support.kraken.com/ca/articles/how-to-install-kraken-desktop ; https://github.com/uber/kraken
35. https://apps.apple.com/app/id6466787276 ; https://apps.apple.com/py/app/octoapp-for-octoprint-klipper/id1658133862 ; https://github.com/ovity/octotree
36. https://trademarks.justia.com/792/77/pulpo-79277795.html ; https://gleanmark.com/trademark/uspto-79277795
