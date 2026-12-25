# Náš styl UI

Zpět na [[Mozek]] · Zkouška: [[Testy#T76 Nové UI (0.46.0)|T76]] · Svět a kamera: [[Řeč ostrovů]] · Mazlíčci: [[Mazlíčci v našem stylu]]

> 25. 12. 2026 autor: „to UI je furt příšerný, nelíbí se mi, jak je to postavený, a celkově tlačítka jsou funny“ a potom „zlepšit všechno“. Platí **návrh 1, čistý**: `builds/ui/Navrh_UI_1.png` (Battle, hlavní obrazovka, tlačítka). Zamítnuté předtím: kostkové, světlé „omalovánka“, zlaté rámy s kytkami, oblá placatá tlačítka. Zdroj je `src/client/Styl.luau`, `Okna.luau` a `Zivly.luau`. Když se poznámka a kód liší, platí kód a poznámku oprav.

**Jedna věta:** klidné tmavě modré plochy v pevné mřížce, barvu přinášejí mazlíčci a obrázky živlů.

## Stavba okna

1. **Co má hráč udělat, je vždy vpravo dole.** Jedno velké zelené tlačítko, nad ním cena nebo odměna. Nic ho nepřekrývá a ono nepřekrývá obrázek.
2. **Seznam nebo výběr vlevo, detail vpravo** (nebo velká scéna nahoře a výběr v řadě pod ní).
3. **Každá věc je v okně jednou.** Stejný mazlíček, cena nebo věta se neopakuje.
4. **Mřížka:** okraj okna 16, mezera mezi bloky 12, mezi kartami 8. Bloky jsou zarovnané na stejné hrany. Žádné prázdné půlky a nic, co visí přes okraj.
5. Nejvýš dvě úrovně ploch: okno `PANEL`, v něm karty `KARTA` nebo zapuštěná plocha `VNITREK`. Rámeček v rámečku ne.
6. Okno má 760 × 400 bodů, titulek a křížek leží nad ním. Širší (do 960) jen když to obsah využije: poslední parametr `Okna.nove`. Obsah nesmí pod křížek (posledních 60 bodů šířky nahoře).
7. Když je okno otevřené, svět pod ním ztmavne a hlavní obrazovka se celá schová. Okno si proto ukazuje vlastní zlato, jídlo nebo gemy, ale jen ty, které se v něm utrácejí.

## Tlačítka

| Velikost | Výška | Písmo | Kde |
|---|---|---|---|
| Hlavní | 56 | 26 | jedno v okně, zelené |
| Běžné | 40 | 19 | nákup, vylepšení, vedlejší akce |
| Malé | 32 | 16 | filtr, záložka, akce v řádku |

- Staví je jen `Styl.tlacitko`. Roh nejvýš 10, vodorovný okraj textu aspoň 12, na tlačítku jedno až dvě slova.
- Zelená `ZELENA` = hlavní akce, kterou hráč **teď může** udělat. Modrá `VYLEPSENI` = vylepšit. Šedomodrá `MODRA` = vše ostatní. Vypnuté `VYPNUTA` a důvod vedle.
- Obrázek na tlačítku jen u ceny (mince, jídlo, gem) a u tlačítek bez textu.
- Tlačítka vedle sebe mají stejnou výšku.

## Barvy

| Ve `Styl` | Barva | Kdy ji použít |
|---|---|---|
| `PANEL`, `VNITREK`, `KARTA` | `161B2E`, `101423`, `252C45` | Okno, zapuštěná plocha, karta |
| `TEXT`, `TLUMENA` | bílá na tmavé, `AEB6D0` | Hlavní a vedlejší text |
| `ZELENA`, `VYLEPSENI`, `MODRA` | `2A9F47`, `2B70DC`, `3B4569` | Tlačítka |
| `VYBER`, `ZLATA` | `FFC83D` | Vybraná věc (okraj 3 body) a mince. Nikde jinde. |
| `ZALOZKA`, `VYBRANA` | `4A5FC4`, `3B4569` | Vybraná záložka, vybraný řádek |
| `DRAHA`, `OKRAJ` | `0C1020`, `343D5E` | Dráha pruhu a štítek; klidná linka |
| `CHYBI`, `CERVENA` | `FF8A84`, `D8323A` | Cena, na kterou hráč nemá; chyba a odznak s počtem |

**Barva obsahu** se bere z pravidel hry: plodina z `Plodiny`, živel z `Druhy.BARVY_ELEMENTU`, vzácnost z `Krizeni.STUPNE`. `Styl.AKCENT` jen jako malý prvek, ne jako barva celé plochy.

## Živly

- Karta mazlíčka má pozadí jeho živlu (`Zivly.karta`), 3D scénka stojí před obrázkem živlu (`Zivly.jeviste`). Žádný rám kolem, vybranou kartu označí jen okraj `VYBER`.
- Cedulky mazlíčků ve světě řídí `client/Jmenovky`: nejvýš čtyři u hráče a nikdy přes sebe. `AlwaysOnTop` u tabule ve světě nekreslí nástroj na snímky ze Studia, ve hře ho ověř snímkem okna Studia.
- 3D jeviště širší než 3 : 1 má zorný úhel kamery nejvýš 10 stupňů a kameru daleko, jinak se kraje natahují. Neon ve `ViewportFrame` je bílý flek, použij SmoothPlastic.
- Text přímo na obrázku živlu patří na tmavý štítek (`Styl.DRAHA`), pak si `Styl` sám pohlídá kontrast. Zásobu na štítku okna piš přes `Styl.zasoba`.

## Hlavní obrazovka

- Tři pevné lišty: měny vlevo nahoře, malá tlačítka vpravo, menu dole. Díly jedné lišty oddělí tenká linka, ne mezera a vlastní krabička.
- Jedna zpráva najednou. Když o věci mluví pruh s tlačítkem, nemluví o ní oznámení ani časovač.

## Text

- Jedno písmo Builder Sans: `Styl.PISMO` a `Styl.PISMO_DROBNE`. Velikosti 26 nadpis, 19 až 20 hlavní, 16 vedlejší, **15 nejméně**.
- **Barvu textu si hlídá podklad.** Piš `Styl.TEXT`, `Styl.citelny` ho přepne sám. Změníš-li podklad později, zavolej `Styl.podkladSeZmenil`.
- Text hráče je anglicky v `shared/Texty.luau`. Krátce a jen to, co z obrázku není vidět.

## Ikony a obrázky

- 64 ikon je v jednom obrázku, polohy jsou v `client/IkonyAtlas.luau`. Modely ikon jsou v `tools/blender/ui_ikony_a.py`, `_b.py`, `_c.py`, hotové obrázky v `art/ui-zivly/ikony`.
- **Nová nebo změněná ikona:** `blender -b --factory-startup -P tools/blender/ui_ikony.py -- Jmeno`, potom `py -3 -I tools/ui_atlas.py nove`. Obrázek `builds/ui/ikony/nahrat/ikony_nove.png` nahrát na Roblox a nové číslo dát do `IkonyAtlas.OBRAZEK`.
- Ikona má **jeden velký znak**. Zkontroluj ji ve 20 px, tak malá je mince u ceny.

## Čemu se vyhnout

- Pilulky a bubliny, silná spodní hrana tlačítka, nálepky přes roh, zlaté rámy, několik obrysů přes sebe.
- Vlastní barva, písmo nebo `UICorner` mimo `Styl`.
- Žluté paprsky, duha a celoobrazovkové efekty (autor je zrušil).
- Význam jen v barvě. Vedle barvy je vždy obrázek, slovo nebo zámek.

## Než okno odevzdáš

1. Za dvě vteřiny je vidět, co se dá teď udělat (jedna zelená).
2. Nedostatek zlata, zámek a maximum vypadají každý jinak.
3. `tools/ui_kontrola.luau` spuštěná v Play u otevřeného okna hlásí **0 problémů** na PC i na simulovaném telefonu.
4. Každé tlačítko má na telefonu plochu aspoň **44 × 44 px** (`prst()` z `client/Okna.luau`) a křížek jde trefit.
