# Vědomý dluh (v1, 2026-11-29)

Nalezeno při review, vědomě odloženo. Nejdůležitější nahoře.

1. **Poškozený `index.json` při diktování:** `HistoryStore.add` soubor tiše zazálohuje (`index.corrupt-*.json`) a začne nový index. Data se neztratí, ale uživatel nevidí upozornění. Oprava: `add` vrací URL zálohy, `Dictation` ji přidá do `lastNotice`.
2. **AX dotazy bez timeoutu** (`Paster.focusMayBeEditable`): zaseknutá aplikace může na pár sekund zmrazit UI. Oprava: `AXUIElementSetMessagingTimeout(…, 0.2)`.
3. **Zabezpečené pole + historie zapnutá + selhání zápisu historie** ztratí text. Hláška „Historie se neuložila…“ navíc přepíše předchozí upozornění.
4. **⌘V přes virtuální klávesu 9** nefunguje na rozložení Dvorak.
5. **Výběr jiného mikrofonu:** formát po `kAudioOutputUnitProperty_CurrentDevice` neověřen na hardwaru; odpojení za běhu není ošetřené.
6. **Resampling na main actoru** při dokončení; zrušení také resampluje.
7. **Postbuild skript** v `project.yml` má LuxTTS bundle jako `inputFiles`: když ho budoucí FluidAudio přestane dodávat, build hlasitě selže.
8. Drobnosti UI: popisek přehrávání se po dohrání neaktualizuje; neúspěšné smazání zruší výběr; neznámý `micUID` ukáže prázdný výběr; dvojklik na stažení modelu není hlídaný; tlačítko Mikrofon po prvním odmítnutí rovnou otevře Nastavení.
9. Testy: chybí test metaznaků v `from`, hranice 0,3 s, návratu z `poisoned`, selhání kopie při exportu; self-test skriptu a CI jsou v pořádku.
