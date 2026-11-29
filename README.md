# Diktat

Local push-to-talk dictation for macOS, Czech first. Hold Control, speak, let go: the text
is pasted where your cursor is. Speech recognition runs on your Mac's Neural Engine
(Parakeet Ultra, a post-trained NVIDIA Parakeet v3, via [FluidAudio](https://github.com/FluidInference/FluidAudio)).
Your voice and your text never leave the Mac.

## Why

Cloud dictation sends your voice and text to someone else's servers, and "offline" apps ask
you to take their word for it. Diktat is small, open source and checkable: the only network
traffic it ever makes is the one-time model download that you start yourself. Once the model
is on disk, Diktat works with networking turned off. See [Verify it yourself](#verify-it-yourself).

## Features

- **Dictation**: hold **Control** (left or right) for about 0.3 s, speak, release. Pressing any
  other key while holding Control cancels the recording, so Ctrl+C, Ctrl+A and friends keep
  working. The text is pasted with a simulated ⌘V and your clipboard is restored afterwards.
  In secure input fields (passwords) nothing is pasted; the text stays in the history
  (or on the clipboard when history is off). When no text field is focused, or Accessibility
  is missing, the text is left on the clipboard instead.
- **Clipboard**: pasting puts the text on the clipboard for a moment. Diktat marks it
  current-host-only and transient (the [nspasteboard.org](http://nspasteboard.org) types), so
  Universal Clipboard and clipboard managers that respect those markers should skip it.
- **Dock window**: Diktat sits in the Dock and the menu bar. Clicking the Dock icon opens
  the main window with a sidebar:
  - **Overview** ("Přehled"): total dictations, minutes spoken and words dictated (with today's
    numbers), your speaking rate, shortcuts to everything else and the latest dictations.
  - **Verification** ("Ověřování"): every dictation is saved with its audio and the model's
    transcript. Play it back, correct the text, then "Ověřit a další" (⌘↩) marks it verified
    and moves to the next unverified one. Delete one or all recordings.
  - **Vocabulary** ("Slovník") and **Statistics** ("Statistiky"): dictations, verified audio for training, and the model's
    word error rate (WER). WER compares the model's raw transcript with your corrected text,
    word by word, ignoring case and punctuation, over verified recordings only. Charts per day.
- **Vocabulary**: a "model writes → I want" replacement table for names, companies and terms.
  Whole-word, case-insensitive, applied to every transcript before it is pasted. Enter each
  word form separately (Stratil, Stratilovi, …).
- **Training data export**: exports only verified recordings as a dataset for fine-tuning
  (see [Export for training](#export-for-training)).
- **Settings**: microphone, history on/off, delete everything.

The UI is in Czech. English technical terms inside Czech sentences are sometimes mangled
by the model; the vocabulary is the fix for the ones you use often. Model choice and
benchmarks: [docs/model-choice.md](docs/model-choice.md).

## Requirements

- macOS 14 or newer on Apple Silicon
- Xcode (tested with Xcode 27.2; the Makefile expects it at `/Applications/Xcode.app`)
- [Homebrew](https://brew.sh) for XcodeGen
- About 630 MB of disk space for the model

## Install from source

```sh
git clone https://github.com/Stratkoss/diktat.git
cd diktat
brew install xcodegen
make build-app
make run-app
```

`make test` runs the unit tests of the core logic, `make help` lists all targets.
`make dmg` builds a Release app and packs it into `build/Diktat-<version>.dmg` with a
drag-to-Applications window (system tools only; Finder sets the window layout, so macOS may ask
once to let your terminal control Finder).

`make build-app` signs with your "Apple Development" certificate when the keychain has one,
otherwise ad-hoc. The app is not notarized. If you get a zip from GitHub Releases instead,
open it the first time with right-click → Open.

## First run

Diktat lives in the menu bar. On first start it opens a setup window:

1. **Model**: click "Stáhnout model (~630 MB)". This is the only time Diktat uses the
   network. It never downloads on its own, not even on later launches.
2. **Microphone**: click "Povolit" and allow access.
3. **Accessibility**: needed for the global Control key and for pasting. Open System Settings →
   Privacy & Security → Accessibility and enable Diktat.

After granting Accessibility, quit and reopen Diktat once so the Control key monitor starts.

An ad-hoc signed build gets a new identity on every rebuild, so macOS silently denies the old
Accessibility grant (the switch in System Settings still looks on). Sign with a development
certificate, or reset the grant: `tccutil reset Accessibility com.stratkoss.diktat`.

## Verify it yourself

You should not have to trust this README. Four ways to check:

1. **Static check.** The script fails if any of these networking APIs appear in the app's
   sources: `URLSession`, `URLRequest`, `NWConnection`, `import Network`, `NSURLConnection`,
   and FluidAudio's `downloadAndLoad`, `loadWithAutoRecovery`, `AsrModels.load(` and `ModelHub`.
   It also fails if it cannot read a source file. Only
   `App/Diktat/Sources/ModelManager.swift` may call `AsrModels.download`, and only from the
   setup button. CI runs it on every push to `main` and on pull requests.

   ```sh
   scripts/check-no-network.sh            # or: make check-network
   scripts/check-no-network.sh --self-test
   ```

2. **The library.** FluidAudio is pinned to an exact version (`App/project.yml`). The path
   Diktat uses after the download (`AsrModels.loadLocal` → `AsrManager.transcribe`) was
   audited for network calls; findings with file and line numbers are in
   [docs/model-choice.md](docs/model-choice.md#síť-a-fluidaudio).

3. **Live.** With the network **on**, start Diktat and watch its connections while you
   dictate a few times. Nothing should appear:

   ```sh
   nettop -p Diktat
   ```

   A firewall such as [Little Snitch](https://www.obdev.at/products/littlesnitch/) or
   LuLu shows the same: no connection attempts except the model download you started.
   Separately, turn Wi-Fi off and check that dictation still works.

4. **Your data.** Everything Diktat stores is in plain files you can inspect or delete:

   | What | Where |
   |------|-------|
   | History (`index.json`) and audio (`audio/*.wav`) | `~/Library/Application Support/Diktat/history/` |
   | Vocabulary | `~/Library/Application Support/Diktat/vocabulary.json` |
   | Model (managed by FluidAudio) | `~/Library/Application Support/FluidAudio/Models/parakeet-ultra/` |

## Export for training

History → "Exportovat ověřené…" writes only verified recordings to a new folder, in the
[NVIDIA NeMo](https://docs.nvidia.com/nemo-framework/) manifest format (easy to convert for
Whisper fine-tuning):

```
export/
  manifest.jsonl
  audio/<uuid>.wav      16 kHz mono 16-bit PCM
```

One JSON object per line, `text` is your corrected transcript:

```json
{"audio_filepath":"audio/3F2C….wav","duration":4.2,"text":"Pošli mi link na ten Figma prototyp."}
```

Diktat itself uploads nothing. What you do with the folder is up to you.

## Attribution

- Speech model: Parakeet Ultra, a chain of three works, each licensed
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/):
  1. NVIDIA Parakeet TDT 0.6B v3
     ([nvidia/parakeet-tdt-0.6b-v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3)), CC BY 4.0.
  2. Post-trained by moondream (changed weights, same architecture and tokenizer)
     ([moondream/parakeet-ultra](https://huggingface.co/moondream/parakeet-ultra)), CC BY 4.0.
  3. Converted to Core ML by FluidInference (int8 encoder)
     ([FluidInference/parakeet-ultra-coreml](https://huggingface.co/FluidInference/parakeet-ultra-coreml)), CC BY 4.0.

  Diktat uses these weights unmodified.
- [FluidAudio](https://github.com/FluidInference/FluidAudio), Apache-2.0. The app bundle ships
  FluidAudio's LICENSE and the third-party notices of the code it links in `Contents/Resources/ThirdPartyLicenses/`.

## License

[MIT](LICENSE)

## Česky

Diktat je lokální diktování pro macOS, primárně česky. Podržíš Control, mluvíš, pustíš
a text se vloží tam, kde je kurzor. Přepis běží na Neural Engine tvého Macu (Parakeet Ultra přes
FluidAudio) a hlas ani text Mac nikdy neopustí. Síť se použije jen jednou, na stažení modelu,
které spustíš sám. Každé diktování se uloží do historie, kde jde přepis opravit a označit
jako ověřený. Ověřené záznamy jdou exportovat jako dataset pro doladění modelu (manifest NeMo).
Slovník opravuje jména a termíny. Že aplikace nic neposílá, si ověříš sám:
`scripts/check-no-network.sh`, `nettop -p Diktat` při diktování se zapnutou sítí (žádná
spojení), vypnutá Wi-Fi (diktování dál funguje) a data v `~/Library/Application Support/Diktat/`.
Text se při vkládání na chvíli objeví ve schránce, označený jen pro tento Mac a jako přechodný,
takže ho Universal Clipboard a správci schránky, kteří tyto značky respektují, přeskočí. Instalace: `brew install xcodegen`, `make build-app`,
`make run-app`.
