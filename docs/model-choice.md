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
