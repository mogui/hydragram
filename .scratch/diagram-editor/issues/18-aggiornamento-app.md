Type: grilling
Status: resolved
Assignee: Niko Usai
Blocked by: -
Map: [Diagram Editor](../map.md)

# Aggiornamento dell'app

## Question

Come si aggiorna Hydragram distribuito come GitHub release notarizzata: aggiornamento in-app (es. Sparkle con feed delle release), solo `brew upgrade --cask`, o entrambi, e con quale controllo dell'utente?

## Answer

- Aggiornamento solo con `brew upgrade --cask hydragram`: nessun Sparkle né codice di installazione nell'app.
- Tap proprio `mogui/homebrew-tap`: `brew install --cask mogui/tap/hydragram`; il cask dichiara `depends_on macos: ">= :tahoe"`.
- Rilascio: un tag `vX.Y.Z` avvia una GitHub Action che compila, firma con Developer ID, notarizza, applica lo staple, pubblica un `.zip` nella release e aggiorna versione e `sha256` del cask nel tap.
- Controllo della versione: all'avvio e ogni 24 ore con l'app aperta, `GET https://api.github.com/repos/mogui/hydragram/releases/latest` senza autenticazione, confronto di `tag_name` con `CFBundleShortVersionString`; errori di rete e rate limit ignorati in silenzio.
- Nuova versione: banner sotto la barra del titolo della finestra in primo piano, una volta per sessione, "Hydragram X.Y.Z disponibile", con **Copia comando** (`brew upgrade --cask hydragram` negli appunti), **Note di rilascio** (release nel browser), **Ignora questa versione**. L'app non esegue `brew`.
- Comandi della Palette comandi: "Controlla aggiornamenti: attivo/disattivo" (attivo di default) e "Controlla aggiornamenti ora" (banner oppure HUD "Hydragram è aggiornata").
