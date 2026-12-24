# Druhý počítač

Zpět na [[Mozek]]

Hra se přenáší přes soukromý repozitář na GitHubu. Celá hra se sestaví ze složky `src`, takže soubory `.rbxl` a složku `builds` přenášet netřeba.

## Jednou na druhém počítači

1. Nainstaluj Git, Python 3, Roblox Studio, Rojo 7.7.0 a Claude Code.
2. V terminálu spusť `git clone ADRESA_REPOZITÁŘE SIMULATOR` a přihlas se ke GitHubu.
3. Ve složce `SIMULATOR` spusť Claude Code. Pravidla i stav práce si přečte z `CLAUDE.md` a `docs/STAV.md`.
4. Zkušební hru sestaví `bash tools/sestavit.sh`. Vypíše soubor, který otevřeš ve Studiu.

Blender je potřeba jen na nové modely a obrázky. Exporty modelů (`builds/modely`) se nepřenášejí, znovu je vyrobí skripty v `tools/blender`. Hotové obrázky UI jsou v `art/ui-zivly`.

## Pokaždé

- **Než začneš:** `git pull`
- **Když skončíš:** změny uložit do Gitu a `git push`
- Nepracuj na obou počítačích zároveň bez `git pull`, jinak se změny střetnou.

Povolení nahrávat obrázky na Roblox a paměť Clauda platí jen pro jeden počítač. Na druhém se nastaví znovu.
