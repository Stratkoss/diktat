# Ruční test v1 (před vydáním)

Automaticky ověřeno: `make test` (37), `make check-network` + self-test, `make build-app`, spuštění aplikace, načtení modelu z cache bez síťového spojení. Následující vyžaduje člověka, mikrofon a oprávnění.

## Start a oprávnění
- [ ] `make build-app && make run-app` → ikona v menu baru, onboarding.
- [ ] Povolit Mikrofon a Zpřístupnění; ověřit, že Ctrl funguje **bez restartu** aplikace. Pokud ne, zapsat (monitor se musí restartovat po udělení oprávnění).
- [ ] Bez Zpřístupnění: podržet Ctrl → nenahrává, otevře se onboarding.
- [ ] Model: smazat `~/Library/Application Support/FluidAudio/Models/parakeet-ultra` → „Stáhnout model (~630 MB)“ → stav připraveno. Wi-Fi vypnutá před stažením → chyba + „Stáhnout znovu“, žádný pád.

## Diktování
- [ ] Diktat je v Docku; klik na ikonu otevře hlavní okno (jedno, ne onboarding). Přehled: čísla sedí se Statistikami, karty vedou do správných sekcí, Nastavení otevře ⌘, okno. Ověřování: filtr Neověřené, ⌘↩ = Ověřit a další, chybovost se mění při psaní. Statistiky sedí s ručním výpočtem na 2–3 nahrávkách.
- [ ] TextEdit, Notes, Terminál, Safari: podržet Ctrl, „Dobrý den, tohle je test diktování.“, pustit → vloží se do ~1 s.
- [ ] Při nahrávání je dole uprostřed obrazovky (té s kurzorem myši) kruh, který se zvětšuje podle hlasitosti hlasu (ticho = malý); při přepisu točící se oblouk; nebere fokus, text se vloží do původní aplikace, i na celoobrazovkové aplikaci.
- [ ] Ctrl+C, Ctrl+A v Terminálu → žádná oranžová tečka mikrofonu, nic se nevloží.
- [ ] Ctrl+klik (kontextové menu) a Ctrl+scroll → nenahrává.
- [ ] Ctrl podržet a mlčet → nic se nevloží, nic v historii.
- [ ] Obrázek ve schránce → po diktování je tam zase obrázek.
- [ ] Pole s heslem v Safari → nevloží se, upozornění v menu.
- [ ] Finder (žádné textové pole) → upozornění „Nenašel jsem textové pole – text je ve schránce.“
- [ ] Mikrofon s jinou vzorkovací frekvencí (USB 44,1 kHz, AirPods) vybraný v Nastavení → nespadne, přepis funguje.
- [ ] `ls ~/Library/Application\ Support/Diktat/history/audio` → nový WAV.

## Okna
- [ ] Historie: opravit přepis, Ověřeno, Uložit → po restartu drží. Přehrát zvuk.
- [ ] Exportovat ověřené… → složka s `manifest.jsonl` + `audio/`, hláška „Exportováno N, přeskočeno M (chybí zvuk)“.
- [ ] Slovník „stratil → Stratil“ → projeví se v dalším diktování.
- [ ] Nastavení → Smazat celou historii… → prázdná historie.
- [ ] O aplikaci → odkazy se otevřou v prohlížeči.

## Soukromí (živě)
- [ ] Síť **zapnutá**: `nettop -p Diktat` (nebo Little Snitch) během 3 diktování → žádné spojení.
- [ ] Wi-Fi vypnutá: diktování funguje.
