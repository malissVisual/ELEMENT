# Druhý počítač (Mac)

Zpět na [[Mozek]]

Hra se přenáší přes soukromý repozitář `github.com/malissVisual/element-isles`. Celá se sestaví ze složky `src`, takže soubory `.rbxl` a složku `builds` přenášet netřeba.

## Jednou na Macu

1. Nainstaluj Roblox Studio a Claude Code.
2. Otevři Terminál a napiš `xcode-select --install`. Nainstaluje Git a Python.
3. Rojo spravuje [Rokit](https://github.com/rojo-rbx/rokit). Nainstaluj ho podle návodu na té stránce.
4. Stáhni hru a připrav Rojo:

```
git clone https://github.com/malissVisual/element-isles.git SIMULATOR
cd SIMULATOR
rokit install
```

5. Git se při stahování zeptá na přihlášení ke GitHubu. Místo hesla chce přístupový token. Pohodlnější je [GitHub Desktop](https://desktop.github.com): přihlásíš se v prohlížeči a dáš Clone.
6. Ve složce `SIMULATOR` spusť `claude`. Pravidla i stav práce si přečte z `CLAUDE.md` a `docs/STAV.md`.
7. Zkušební hru sestaví `bash tools/sestavit.sh`. Vypíše soubor, který otevřeš ve Studiu.

Na Macu se místo `py -3 -I` píše `python3 -I`. Blender je potřeba jen na nové modely a obrázky. Exporty modelů (`builds/modely`) se nepřenášejí, znovu je vyrobí skripty v `tools/blender`. Hotové obrázky UI jsou v `art/ui-zivly`.

## Pokaždé

- **Než začneš:** `git pull`
- **Když skončíš:** uložit změny do Gitu a `git push`. Stačí říct Claudovi „ulož a pošli na GitHub“.
- Nepracuj na obou počítačích zároveň bez `git pull`, jinak se změny střetnou.

Povolení nahrávat obrázky na Roblox a paměť Clauda platí jen pro jeden počítač. Na Macu se nastaví znovu.
