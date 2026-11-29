# Diktat: návrh

Datum: 2026-11-29. Stav: schváleno uživatelem 2026-11-29.
Pracovní název „Diktat“ (moje volba, jde změnit).

## Záměr a proč

Lokální diktování pro macOS, primárně v češtině, ve stylu Wispr Flow: podržíš klávesu,
mluvíš, pustíš a text se vloží tam, kde je kurzor.

Proč: hlavní bolest je únik dat. Cloudové diktování posílá hlas a text ven a u cizích
„offline“ aplikací tomu musíš věřit. Tady je kód vlastní, otevřený (MIT, veřejně na GitHubu
jako portfoliový projekt) a hlas ani text nikdy neopustí Mac.

Úspěch: autor ji denně používá místo cloudového diktování, česky to přepisuje dost dobře
na běžné psaní a kdokoli na GitHubu si ověří, že data nikam neodcházejí.

## Cíle (v1)

1. **Diktování:** podržet klávesu, nahrát, přepsat lokálně, vložit do aktivní aplikace.
2. **Historie:** každé diktování se uloží (zvuk + přepis od modelu + čas). V okně Historie
   jde přepis opravit a označit jako „ověřený“. Smazat jednotlivě i vše.
3. **Slovník:** tabulka náhrad „co model napíše → co chci“ (jména, firmy, termíny),
   aplikuje se na každý přepis před vložením.
4. **Export dat k tréninku:** jen ověřené záznamy do složky s WAV + `manifest.jsonl`
   (formát NeMo: `audio_filepath`, `duration`, `text`), použitelné i pro doladění Whisperu.
5. **Nastavení:** mikrofon, ukládání historie zap/vyp, smazat vše.

## Mimo rozsah v1 (možná později)

- Úklid textu lokálním LLM (odstranění „ehm“, přeformulování).
- Samotný trénink / doladění modelu (v1 jen sbírá a exportuje data).
- Akustické zvýhodnění slov (viz Omezení: CTC encoder ve FluidAudio je anglický).
- Druhý engine (Whisper) jako „přesnější režim“.
- Živý náhled při mluvení, Windows/Linux, iOS, App Store.

## Anti-cíle (selhání, i kdyby to fungovalo)

- Jakýkoli zvuk, přepis, slovník nebo historie odejde z Macu.
- Telemetrie, analytika, crash reporting třetích stran, cloudový fallback.
- Síťový provoz kromě jednorázového stažení modelu, který uživatel spustí.

## Omezení

- macOS 14+, Apple Silicon (Neural Engine). Swift + SwiftUI, aplikace v menu baru.
- Licence projektu MIT. Závislost FluidAudio (Apache-2.0). Model Parakeet (CC BY 4.0)
  vyžaduje uvedení autora v README a v aplikaci (O aplikaci).
- Síť: jen stažení modelu z Hugging Face přes FluidAudio (`AsrModels.downloadAndLoad`),
  spuštěné uživatelem při prvním startu. Jinak žádné síťové volání. Aplikace musí fungovat
  s vypnutou sítí, jakmile je model stažený.
- Oprávnění: Mikrofon, Zpřístupnění (globální klávesa + vložení přes simulované ⌘V).
  Aplikace není v App Sandboxu (v sandboxu nejde spolehlivě posílat ⌘V do cizích aplikací).
  Uživatel se k tomu výslovně vyjádřil: „nemusí to být sandbox“.
- Akustické zvýhodnění slov ve FluidAudio používá samostatný CTC encoder Parakeet 110M,
  který je anglický; pro češtinu se na něj nelze spolehnout. Proto je slovník v1 čistě
  textová náhrada.

## Zvažované přístupy

| Přístup | Výhody | Nevýhody |
|---|---|---|
| **FluidAudio + Parakeet (v3 / ultra)** ✅ zvoleno | Neural Engine, ~0,5 s na minutu zvuku, čistý Swift Package, čeština mezi 25 jazyky, prověřené (VoiceInk, Spokenly, Hex) | Parakeet nejde rozumně doladit na Macu (NeMo chce NVIDIA GPU) |
| WhisperKit + Whisper large-v3-turbo | Čeština srovnatelná, existují české fine-tuny, doladitelné přes MLX | Pomalejší, ~1,5 GB, znatelné zpoždění |
| whisper.cpp přes C bridge | Nejvíc modelů | Vlastní Swift obálka nad C, víc práce i křehkosti |
| Fork Handy | Hotové funkce | Na GitHubu „forked from“, kód není autorův; neodpovídá cíli portfolia |

Uživatel vybral FluidAudio. Engine je za malým rozhraním, aby šel později přidat Whisper,
ale v1 má jen jednu implementaci.

## Co uživatel rozhodl

- Jazyk: čeština, občas smíchaná s anglickými technickými výrazy. Proto žádné zamykání
  na češtinu (zkomolilo by angličtinu) a v v1 ani přepínač jazyka; automatická detekce
  Parakeetu, anglické termíny se doladí slovníkem.
- Dlouhodobý cíl: vlastní (doladěný) český model, trénovaný na Google Cloud kreditech.

- Vlastní aplikace, ne fork Handy; veřejně na GitHubu, MIT.
- Priorita je soukromí (data neodcházejí), ne síťový sandbox.
- v1 jen přepis; LLM úklid později.
- Engine: FluidAudio + Parakeet.
- Ukládat data pro budoucí trénink; opravy přepisů v okně Historie.
- Slovník ano.

## Moje volby (může je změnit)

- Pouze macOS, Swift/SwiftUI, menu bar app (autor už ve Swiftu píše).
- Klávesa (rozhodl uživatel): podržení **Control** (levý i pravý; MacBooky mají jen levý).
  Nahrávání začne až po ~0,3 s držení samotného Ctrl; stisk jiné klávesy během držení
  nahrávání zruší a nic se nevloží, aby nekolidovalo s Ctrl+C, Ctrl+A apod.
  Detekce přes `flagsChanged` + `keyDown` (globální monitor, vyžaduje Zpřístupnění).
  V v1 pevně, bez výběru klávesy.
- Vkládání: uložit obsah schránky, vložit text, ⌘V, schránku obnovit. V zabezpečeném
  vstupu (hesla) se nevkládá, jen upozornění.
- Model: jeden pevný model, bez přepínače. Rozhodne se před stavbou aplikace benchmarkem
  FluidAudio (`fleurs-benchmark --languages cs_cz`, ultra vs v3) plus pár vlastních vět
  s anglickými termíny. Vyhraje nižší WER; při shodě ultra (doporučené pro nové projekty).
- Ověřitelnost soukromí: připnutá verze FluidAudio; model se stahuje jen po kliknutí
  (nikdy automaticky při dalším startu); CI krok selže, pokud se síťové API (`URLSession`,
  `Network`, `NSURLConnection`) objeví mimo soubor se stahováním modelu; README popisuje,
  jak to ověřit sám (`nettop`, Little Snitch). Ověřit, že FluidAudio nesahá na síť při
  načtení už staženého modelu (`AsrModels.load` z lokální cesty); jinak blocker vydání.
- Slovník: každý tvar se zadává zvlášť (Stratil, Stratilovi, …), shoda na celé slovo,
  bez ohledu na velikost písmen, nahrazuje se tvar z pravé strany tak, jak je zapsaný.
- Ukládání historie je výchozí zapnuté (bez něj nevzniknou data k tréninku), s jasným
  přepínačem a „Smazat vše“. Data v `~/Library/Application Support/Diktat/`.
- UI česky. README anglicky s krátkou českou sekcí (portfolio).
- Distribuce v1: build ze zdrojáků + zip v GitHub Releases (bez notarizace, dokud není
  Apple Developer účet).

## Výhled: trénink (mimo v1)

- Cesta: doladit Parakeet v3 v NVIDIA NeMo na GCP GPU, nejdřív na veřejných českých datech
  (ParCzech4Speech až ~2 700 h, Common Voice CS ~81 h ověřených), pak na vlastních ověřených
  nahrávkách (rozumné minimum 5–20 h). Model od nuly by chtěl tisíce hodin – nedělat.
- Doladěný model se převede do CoreML pro FluidAudio; samostatný projekt.
- Aplikace sama nic nenahrává. Export je ruční do lokální složky; co s ní uživatel udělá
  (např. nahraje do vlastního GCP), je jeho rozhodnutí. Proto musí být export ve formátu
  NeMo manifestu a obsahovat jen ověřené záznamy.

## Nechávám na builderovi

- Formát indexu historie (JSON, SQLite, SwiftData).
- Struktura modulů a jak testovat čistou logiku (slovník, export manifestu).
- Detaily UI oken Historie, Slovníku a Nastavení.
- Indikace nahrávání (ikona v menu baru / malý overlay).
