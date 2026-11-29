# Výběr modelu Parakeet pro češtinu

Datum: 2026-11-29
FluidAudio: 0.18.5 (tag `v0.18.5`)
Stroj: Apple M5, macOS 27.2.1

## Postup

Měřeno vlastním CLI FluidAudio (flagy v 0.18.5 odpovídají zadání, nebyla potřeba úprava):

```
git clone --depth 1 --branch v0.18.5 https://github.com/FluidInference/FluidAudio.git <scratchpad>/FluidAudio
swift build -c release --product fluidaudiocli
.build/release/fluidaudiocli fleurs-benchmark --languages cs_cz --samples 100 --model-version v3
.build/release/fluidaudiocli fleurs-benchmark --languages cs_cz --samples 100 --model-version ultra
say -v Zuzana -o mN.aiff "<věta>"
afconvert -f WAVE -d LEI16@16000 -c 1 mN.aiff mN.wav
.build/release/fluidaudiocli transcribe mN.wav --model-version v3      # a ultra
```

## FLEURS cs_cz (100 vzorků, 1239 s audia)

| Model | FLEURS cs WER | CER | RTFx |
|-------|---------------|-----|------|
| v3    | 10,9 % (10,95) | 3,5 % | 178,9 |
| ultra | 9,1 % (9,12)   | 2,9 % | 192,3 |

Rozdíl WER: 1,83 p. b. ve prospěch `ultra`.

## Věty s angličtinou (syntetický hlas Zuzana)

| # | Věta | v3 | ultra |
|---|------|----|-------|
| 1 | Pushni to do mainu a pak udělej deploy na staging. | Puzni to do Marinu a pak udělej deploy na staging. | Puzhni to do Marinu a pak udělej deploy na staging. |
| 2 | Ten pull request má konflikt v souboru package json. | Ten pull request má konflikt v souboru Patzka Gason. | Ten půl request má konflikt v souboru Packa Gason. |
| 3 | Otevři Xcode a spusť unit testy. | Otevři k sode a spusť unit testy. | Otevři k sody a spust unit testy. |
| 4 | Pošli mi link na ten Figma prototyp. | Pošli mi link na ten Figma prototyp. | Pošli mi link na ten Figma prototyp. |
| 5 | Zítra máme stand-up v devět a pak code review. | Zítra máme stand UP 9 a pak kout Revjev. | Zítra máme stand UF 9 a pak koud Revijev. |

Oba modely angličtinu v českých větách komolí podobně. Věta 2 vyšla lépe ve v3 (zachovala „pull request"), ostatní jsou bez zřejmého rozdílu. Syntetický hlas je jen orientační (jedna věta = jeden vzorek, žádná statistika); o volbě rozhoduje FLEURS.

## Rozhodnutí

Pravidlo: nižší FLEURS WER vyhrává; rozdíl ≤ 0,5 p. b. → `ultra`.
`ultra` má nižší WER o 1,83 p. b. (nad prahem) a je i rychlejší (RTFx 192 vs. 179).

**Volba: `.ultra`** (hodnota pro `ModelManager.version` v Task 7).

## Původ a licence modelu `.ultra`

Ověřeno 2026-11-29 z karet modelů na Hugging Face a z FluidAudio `Documentation/ASR/ParakeetUltra.md:3-5`.

| Krok | Repozitář | Licence (karta modelu) |
|------|-----------|------------------------|
| Výchozí model | [nvidia/parakeet-tdt-0.6b-v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) | CC BY 4.0 |
| Post-training (jiné váhy, stejná architektura i tokenizer) | [moondream/parakeet-ultra](https://huggingface.co/moondream/parakeet-ultra) | CC BY 4.0 (`license: cc-by-4.0`, „License is CC-BY-4.0, same as the original.“) |
| Převod do Core ML (int8 encoder) | [FluidInference/parakeet-ultra-coreml](https://huggingface.co/FluidInference/parakeet-ultra-coreml) | CC BY 4.0 (`license: cc-by-4.0`, `base_model: moondream/parakeet-ultra`) |

Ani jeden z obou odvozených repozitářů nemá soubor LICENSE. Licence je uvedená jen v metadatech karty
a v jejím textu. Diktat váhy nemění. Atribuce je v README a v okně O aplikaci.

## Síť a FluidAudio

### 2026-11-29 – statický audit: načtení a přepis bez sítě
- Rozhodnuto: cesta, kterou Diktat používá po stažení modelu, nevolá síť. Vydání není blokované.
- Proč: audit zdrojáků FluidAudio `v0.18.5` (cesty níže jsou relativní k `Sources/FluidAudio/`):
  - `AsrModels.modelsExist(at:version:)` (`ASR/Parakeet/SlidingWindow/TDT/AsrModels.swift:886`) →
    `ModelCache.isCacheComplete` (`Shared/Download/ModelCache.swift:446`): jen kontrola souborů.
    `defaultCacheDirectory(for:)` (`AsrModels.swift:942`) → `MLModelConfigurationUtils.defaultModelsDirectory`
    (`Shared/MLModelConfigurationUtils.swift:37`): jen složení cesty
    `~/Library/Application Support/FluidAudio/Models/parakeet-ultra`.
  - `AsrModels.loadLocal(from:version:)` (`AsrModels.swift:383–431`): `checkPlatformSupport` (:274),
    `defaultConfiguration` (:698), `resolvedEncoderComputeUnits` (:223), `getModelFileNames` (:320),
    `MLModel(contentsOf:)` z lokálních souborů (chybějící soubor → `modelNotFound`, nic se nestahuje),
    `parseVocabulary` (:614, `Data(contentsOf:)` lokálního JSON), `AsrModels.init` (:117). Žádný `ModelHub`.
  - Pro srovnání `AsrModels.load(from:)` (`AsrModels.swift:455`) volá `ModelHub.loadModels` (:479, :518,
    :534, :575), který umí chybějící nebo poškozené bundly stáhnout znovu. Proto ho Diktat nepoužívá
    a `scripts/check-no-network.sh` zakazuje `AsrModels.load(` i `ModelHub`.
  - `AsrManager.init(config:models:)` (`ASR/Parakeet/SlidingWindow/TDT/AsrManager.swift:96`): `AudioConverter`,
    předehřátí `sharedMLArrayCache`, `progressEmitter.ensureSession()`; vše lokální.
    `loadModels(_:)` (:196) jen přiřadí modely a slovník.
  - `transcribe(_:decoderState:language:)` pro `[Float]` (`AsrManager.swift:549`) →
    `transcribeWithState` (`AsrManager+Transcription.swift:5`) → dekodér TDT v `TDT/Decoder/`.
  - `grep -rnE 'ModelHub|HFClient|FileDownloader|AssetDownloader|ModelRegistry|HFTreeLister|DownloadConfig|RetryPolicy|CtcModels|ParakeetLanguageModels|URLSession|URLRequest|NWConnection|import Network|NSURLConnection|AsrModels\.(load|download)|downloadAndLoad|loadWithAutoRecovery|loadFromCache|https?:' ASR/Parakeet/SlidingWindow/TDT`
    najde výskyty jen v `AsrModels.swift` uvnitř `load`/`download`, mimo cestu `loadLocal`. Kód v `TDT/`
    nesahá na `CustomVocabulary/` (jediná síťová část `SlidingWindow/` je `CtcModels.swift`).
  - Ve `Shared/*.swift` (mimo `Shared/Download/`) má `URLSession` jen `AssetDownloader.swift`, který
    používají jen moduly TTS. `AppLogger` (`Shared/AppLogger.swift`) importuje jen `Foundation` a `OSLog`.
  - Telemetrie ani analytika ve FluidAudio nejsou (`grep -rniE 'telemetry|analytics|sentry|posthog|mixpanel|crashlytics'`
    najde jen název složky `analytics` uvnitř bundlů CoreML).
- Zamítnuto: spoléhat jen na dokumentaci FluidAudio. Statický audit je ověřitelný, dokumentace ne.
- Revidovat, když: se změní verze FluidAudio v `App/project.yml`, nebo když Diktat začne volat jiné API
  FluidAudio (např. zvýhodnění slov přes CTC). Pak audit zopakovat a ověřit živě přes `nettop -p Diktat`
  se zapnutou sítí během tří diktování (žádné spojení), a zvlášť s vypnutou Wi-Fi, že diktování
  funguje (zatím neprovedeno, dělá uživatel).
