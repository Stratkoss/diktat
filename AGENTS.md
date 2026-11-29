# Diktat

## Co to je
Lokální diktování pro macOS, primárně česky: podržíš Control, mluvíš, pustíš a text se vloží do aktivní aplikace. Přepis běží v Macu (FluidAudio 0.18.5 + Parakeet Ultra, CoreML). Hlas ani text neopouští Mac; jediné síťové volání je stažení modelu po kliknutí. Veřejné portfolio repo `Stratkoss/diktat`, MIT.

## Příkazy
- `make test`: testy balíčku `DiktatCore` (Swift Testing)
- `make check-network`: selže, když se síťové API objeví mimo `ModelManager.swift`
- `bash scripts/check-no-network.sh --self-test`: test samotného skriptu
- `make build-app` / `make run-app`: XcodeGen + Debug build aplikace; podepisuje certifikátem „Apple Development“, když je v klíčence (stabilní povolení Zpřístupnění), jinak ad-hoc
- `make dmg`: Release build + `build/Diktat-<verze>.dmg` (`scripts/make-dmg.sh`, pozadí `scripts/dmg/background.swift`, jen systémové nástroje)
- Ikona: `App/Diktat/Resources/AppIcon.icon` (Icon Composer, SVG vrstvy v `Assets/`)

## Struktura repa
- `Sources/DiktatCore/`: čistá logika (slovník, WAV, JSON soubory, historie, export, automat klávesy)
- `Tests/DiktatCoreTests/`: testy core
- `App/project.yml`, `App/Diktat/Sources/`: menu-bar aplikace (SwiftUI, AppKit)
- `scripts/check-no-network.sh`, `.github/workflows/ci.yml`: kontrola soukromí v CI
- `docs/`: návrh, plán, výběr modelu, dluh, backlog, ruční checklist

## Architektura
Systémové věci (klávesa, mikrofon, FluidAudio, schránka, okna) jsou v aplikaci, rozhodovací logika v `DiktatCore`. Tok: `HotkeyMonitor` → `HotkeyGate` → `Dictation` (`Recorder` → `AsrManager.transcribe(language: .czech)` → `finalText` + slovník → `Paster`) → `HistoryStore`. Hlavní okno (Dock): `MainView` s postranním panelem (`MainNavigation.section`): `OverviewView` (dashboard), `HistoryView` (ověřování, `HSplitView`, ne vnořený `NavigationSplitView`), `StatsView` (WER z `Stats.swift`), `VocabularyView`. Nastavení je `Settings` scéna (⌘,). Data v `~/Library/Application Support/Diktat/`.

## Pravidla pro každou změnu
- Žádné síťové API (`URLSession`, `URLRequest`, `NWConnection`, `import Network`, `AsrModels.load(`, `ModelHub`, `downloadAndLoad`, …). Model se při startu načítá jen `AsrModels.loadLocal`. Zakázaná slova nepsat ani do komentářů (skript je hledá textově).
- Diktovaný text do schránky jen přes `Paster.putOnClipboard` (current-host-only + transient).
- Nikdy neztratit text, opravy ani slovník: poškozený JSON se zálohuje, ne přepíše.
- Každá nahrávka nese `model` (kdo vytvořil `rawText`). Při změně modelu změnit `ModelManager.version` i `modelName` zároveň, jinak se smíchají statistiky. Staré záznamy bez pole se čtou jako `parakeet-ultra`.
- `HistoryStore` volat jen z main actoru (read-modify-write).
- UI texty česky, Swift 6 language mode.

## Workflow a ověření
Před commitem `make test && make check-network`; u změn aplikace i `make build-app`. Chování s klávesou, mikrofonem a schránkou ověřuje člověk podle `docs/manual-checklist.md`.

## Stav
- Hotovo (2026-11-29): v1 v `main`: diktování, historie s opravami, slovník, export NeMo, onboarding, kontrola sítě v CI, README.
- Otevřené: ruční test podle checklistu, vydání (zip, bez notarizace). Dluh v `docs/KNOWN_DEBT.md`.

## Kde číst dál
| Téma | Soubor |
|---|---|
| Rešerše alternativ | `docs/research.md` |
| Návrh a rozhodnutí | `docs/superpowers/specs/2026-11-29-diktat-design.md` |
| Plán v1 | `docs/superpowers/plans/2026-11-29-diktat-v1.md` |
| Výběr modelu, licence, audit sítě FluidAudio | `docs/model-choice.md` |
| Vědomý dluh | `docs/KNOWN_DEBT.md` |
| Požadavky na později | `docs/BACKLOG.md` |
| Ruční test | `docs/manual-checklist.md` |

## Jak zapisovat novou práci
Technická rozhodnutí do `docs/<OBLAST>.md` ve formátu `### RRRR-MM-DD – název` (Rozhodnuto / Proč / Zamítnuto / Revidovat, když). Dluh do `KNOWN_DEBT.md`, nápady do `BACKLOG.md`.
