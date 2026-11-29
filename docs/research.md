# Rešerše: lokální, bezplatná alternativa Wispr Flow (MIT), primárně čeština

Datum: 2026-11-29. Data o repozitářích ověřena přes GitHub API.

## Kandidáti

| Projekt | Licence | ★ | Platformy | Lokální modely | Pozn. |
|---|---|---|---|---|---|
| [cjpais/Handy](https://github.com/cjpais/Handy) | **MIT** | 40.7k | mac/win/linux (Tauri+Rust) | Whisper (Small–Large, Turbo), Parakeet V3, vlastní GGML | LLM post-processing, slovník, hook pro úpravu textu, CLI, UI i v češtině |
| [OpenWhispr](https://github.com/OpenWhispr/openwhispr) | MIT | 12.4k | mac/win/linux (Electron) | whisper.cpp, Parakeet (sherpa-onnx) | od 2026 i placená cloud vrstva (freemium) |
| [zachlatta/freeflow](https://github.com/zachlatta/freeflow) | MIT | 3.2k | jen mac | přes OpenAI-kompatibilní API | lokálně jen s vlastním serverem |
| [VoiceInk](https://github.com/Beingpax/VoiceInk) | GPL-3.0 | 7.2k | jen mac | whisper.cpp | ne MIT |
| Buzz | MIT | – | – | Whisper | přepis souborů, ne diktování do kurzoru |

## Čeština

- Parakeet TDT 0.6B v3: 25 evropských jazyků vč. češtiny, FLEURS cs WER ~11 %, licence CC BY 4.0 (HF).
- Whisper large-v3 / turbo: čeština funguje; jde i nasadit český fine-tune (GGML) – Handy ho načte jako custom model.

## Závěr

Handy splňuje vše: MIT, offline, zdarma, cross-platform, česká UI i modely, aktivně vyvíjený.
Doporučení: nepsat od nuly. Buď Handy jen používat, nebo ho forknout a přidat česká vylepšení
(výchozí čeština, český fine-tune Whisperu, lokální LLM úklid textu přes Ollamu s českým promptem).
