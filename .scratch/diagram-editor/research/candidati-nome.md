# Candidati per il nome dell'app

Ricerca del 2026-10-21 per il ticket `04-candidati-nome`. Classifica indicativa: la scelta finale spetta al ticket di grilling.

## Metodo e fonti primarie

- Homebrew: API ufficiale `https://formulae.brew.sh/api/formula/<nome>.json` e `.../api/cask/<nome>.json` (200 = esiste, 404 = libero). Copre solo homebrew-core e homebrew-cask, non i tap di terze parti.
- Domini `.app` / `.dev`: RDAP del registry Google, `https://pubapi.registry.google/rdap/domain/<nome>.<tld>` (200 = registrato, 404 = non registrato). Disponibilita' indicativa: non verifica prezzi premium o domini riservati.
- GitHub: `gh search repos <nome> --match name --sort stars` (prime 3 per stelle).
- App macOS e marchi: ricerche web, con link alle pagine trovate (App Store, siti dei produttori, Justia per USPTO). Nessuna interrogazione diretta di USPTO TSDR o EUIPO: i marchi sono "evidenti", non verificati legalmente.

## Classifica

| # | Nome | Significato / aggancio | Homebrew | .app | .dev | App omonime | GitHub rilevanti | Marchi evidenti |
|---|------|------------------------|----------|------|------|-------------|------------------|-----------------|
| 1 | oblo | oblo' (it.): finestrella da cui si guarda, metafora del viewer live | libero | registrato | libero | Oblo app di controllo accessi (iOS, compatibile Mac M1) [1] | nessuno esatto (solo `oblog`, `MacOBlox`) | nessuno trovato (solo Obloco/oblo.co, Oberlo) [2] |
| 2 | gesso | gesso: preparazione bianca per dipingere, gessetto da lavagna | libero | registrato | registrato | nessuna app Mac trovata [3] | forumone/gesso, tema Drupal, 72 stelle | GESSO USPTO serial 85715732 (Thomas Milholen), software mobile per artisti; stato non verificato [4] |
| 3 | vetrino | vetrino da microscopio: si guarda attraverso | libero | registrato | libero | nessuna (solo Vetrina, app shopping iPhone) [5] | nessuno rilevante | nessuno trovato |
| 4 | schizzo | schizzo (it.): disegno rapido | libero | libero | libero | nessuna app desktop; "Schizzo" e' il nome italiano di Sony Sketch su Android [6] | nessuno rilevante | nessuno trovato; in inglese richiama "schizo" |
| 5 | diagr | abbreviazione di diagram | libero | libero | libero | nessuna con questo nome; "Diagrams" app Mac molto vicina [7] | solo risultati fuzzy (mingrammer/diagrams ecc.) | nessuno trovato; nome descrittivo, poco distintivo |
| 6 | scrim | tela teatrale che lascia vedere attraverso | libero | registrato | registrato | Scrim - Org Protocol Proxy (Mac App Store); Scrim overlay privacy [8] | nessuno esatto rilevante | nessuno trovato |
| 7 | tavola | tavola (it.): tavola da disegno, tavola illustrata | libero | registrato | registrato | Tavola SaaS per ristoranti; Tavolo app calendario macOS [9] | nessuno rilevante | possibile marchio di Tavola (ristoranti), settore diverso |
| 8 | grafo | grafo (it.): struttura a nodi e archi | libero | registrato | libero | Grafio 4 - Diagram Maker (iOS, Ten Touch) molto simile [10] | package Flutter `grafo` per diagrammi [10] | nessuno trovato |
| 9 | pane | riquadro di finestra | libero | registrato | libero | Pane - window control tool (Mac App Store) [11] | nessuno esatto rilevante | parola generica, ricerca difficile |
| 10 | loupe | lente d'ingrandimento | libero | registrato | registrato | Loupe lente schermo (Mac App Store); smughead/Loupe ispettore UI per Claude Code; Loupe Browser 10x Genomics; strumento Loupe di Anteprima [12]; Loupe image viewer GNOME [13] | latentflip/loupe 3260 stelle, Aeastr/Loupe 643 | nessuno verificato; nome molto affollato |
| 11 | scry | scrutare, divinare | libero | registrato | registrato | Scry app screenshot Mac; Scry: Remote Desktop [14] | nessuno esatto rilevante | nessuno trovato |
| 12 | plotto | gioco su plot | libero | registrato | libero | Plotto AI roleplay (iPhone); Plotto libro 1928 [15] | garykac/plotto 158 stelle | nessuno trovato |
| 13 | velo | velo (it.): strato sottile sovrapposto | libero in core (cask su tap terzo) | registrato | registrato | Velo, client API nativo macOS di Ataiva, installabile con `brew install --cask velo` [16] | - | nessuno verificato |
| 14 | glance | dare un'occhiata | libero in core | registrato | registrato | Glance.md, viewer Markdown Quick Look con Mermaid (maggio 2026); Glance di Samuel Meuli [17] | glanceapp/glance 37601 stelle, nicolargo/glances 33824 | nessuno verificato; collisione diretta di dominio d'uso |

Esclusi dopo il primo controllo Homebrew: `glyph` (formula: convertitore ASCII art), `inko` (formula: linguaggio Inko), `vellum` (cask: Vellum ebook), `sigil` (cask: editor EPUB Sigil). Esclusi per domini `.app`/`.dev` entrambi registrati e nessun vantaggio: quire, facet, kiln, folio, lumo, spyglass, vizo, vedo, bozza, segno, trama, gramma, veduta, lente, pikto, scribo, trazo, lineo, mappa, glimr. Varianti con `.dev` libero non approfondite: lavagna, inkle (inkle e' anche lo studio del linguaggio ink, inkle/ink 4985 stelle), skizo, drafta, diagrm (anche `.app` libero).

## Note per la scelta

- Come comando CLI tutti i primi 5 sono minuscoli, senza accenti, 4-7 lettere. `oblo` perde l'accento di "oblo'".
- I nomi italiani (oblo, gesso, vetrino, schizzo, tavola) sono meno affollati di quelli inglesi (loupe, glance, scry, pane).
- `glance` e `loupe` hanno collisioni dirette con viewer Markdown/immagini per Mac.

## Fonti

1. https://apps.apple.com/pg/app/oblo-app/id6746472729
2. https://www.owler.com/company/oblo ; https://trademark.justia.com/owners/oberlo-uab-3884128
3. https://en.wikipedia.org/wiki/Gesso (ricerca "Gesso app Mac": nessuna app trovata)
4. https://trademarks.justia.com/owners/milholen-thomas-2425274 (pagina 403 al fetch; dato dal risultato di ricerca)
5. https://apps.apple.com/us/app/-/id6749168124
6. https://www.tuttoandroid.net/?p=230128
7. https://club.macstories.net/posts/diagrams
8. https://apps.apple.com/us/app/scrim-org-protocol-proxy/id6744040981?mt=12 ; https://saasbrowser.com/en/saas/1530775/scrim
9. https://www.capterra.ca/software/1099425/Tavola ; https://www.producthunt.com/p/tavolo
10. https://apps.apple.com/jp/app/grafio-4-diagram-maker/id382418196 ; https://pub.dev/packages/grafo
11. https://apps.apple.com/vc/app/pane-window-control-tool/id6463054121
12. https://apps.apple.com/app/id1535217393 ; https://awesome.ecosyste.ms/projects/github.com%2Fsmughead%2FLoupe ; https://support.10xgenomics.com/spatial-gene-expression/software/visualization/6.0/installation ; https://macrumors.com/how-to/use-the-preview-loupe-tool-macos
13. https://alternativeto.net/software/loupe-image-viewer/?p=2
14. https://www.producthunt.com/p/scry/scry ; https://apps.apple.com/app/id6768108037
15. https://apps.apple.com/pl/app/plotto-ai-roleplay-chat/id6740697303 ; https://en.wikipedia.org/wiki/Story_generator
16. https://ataiva.com/products/velo/download/
17. https://www.producthunt.com/p/glance-6/glance-7 ; https://github.com/xlyslr/glance ; https://apps.apple.com/sl/app/glance-quick-look-code-files/id1564688210
