# Náš styl UI

Zpět na [[Mozek]] · Zkouška: [[Testy#T73 Vzhled podle živlů (stále 0.44.1)|T73]] · Svět a kamera: [[Řeč ostrovů]] · Mazlíčci: [[Mazlíčci v našem stylu]]

> Přání autora 24. 12. 2026: UI má mít „vibe elements“, být detailní a přehledné. První pokusy zamítl: kostkové („hra z roku 1980“), světlé („omalovánka“) a přeplněné zlatem („rychle sestavené“). Zdroj je `src/client/Styl.luau` a `src/client/Zivly.luau`. Když se poznámka a kód liší, platí kód a poznámku oprav.

**Jedna věta:** detail patří do rámu okna, ikon a mazlíčků. Všechno mezi nimi je klidné, tmavé a čitelné.

## Tři pravidla, která drží přehled

1. **Zlato jen na třech místech:** rám okna, vybraná věc, mince. Karta ani tlačítko zlatý okraj nemají.
2. **Hlavní obrazovka je bez krabic.** Ikona leží na tmavé průhledné podložce (`Styl.podlozka`), pod ní bílý název. Ostrov musí být vidět.
3. **Jedna zpráva najednou.** Když o věci mluví pruh s tlačítkem, nemluví o ní oznámení ani časovač.

## Barvy

| Ve `Styl` | Barva | Kdy ji použít |
|---|---|---|
| `PANEL`, `VNITREK`, `KARTA` | `34163A`, `28102F`, `4A2350` | Okno, plocha v okně, karta |
| `TEXT`, `TLUMENA` | bílá na tmavé, `DCCBE0` | Hlavní a vedlejší text |
| `ZELENA` | `23992B` | Hlavní akce, kterou hráč **teď může** udělat |
| `VYLEPSENI` | `2F7BE8` | Vylepšení |
| `ZALOZKA`, `MODRA` | `7B4FE0`, `6B3F8E` | Vybraná záložka, vedlejší tlačítko |
| `VYBER`, `ZLATA` | `FFD452`, `F2B01E` | Okraj vybraného; mince a nálepka |
| `DRAHA`, `OKRAJ` | `1B0A22`, `68417A` | Dráha pruhu a štítek s číslem; klidný okraj karty |
| `VYPNUTA` | `5E4B63` | Tlačítko, které teď nejde |
| `CHYBI`, `CERVENA`, `KRIZEK` | `FF8A84`, `D8323A`, `D8262E` | Cena, na kterou hráč nemá; chyba; zavření |

**Barva obsahu** se bere z pravidel hry: plodina z `Plodiny`, živel z `Druhy.BARVY_ELEMENTU`, vzácnost z `Krizeni.STUPNE`.

## Živly

- Každé okno má v záhlaví pozadí jednoho živlu podle obrázku v nadpisu (`Zivly.OKNA`): láva Battle, voda Pets, listí Shop a Farm, nebe novinky.
- Pod obsahem je vždy tmavá deska. Text nikdy neleží přímo na pozadí živlu.
- Karta mazlíčka má pozadí jeho živlu (`Zivly.karta`). Stejně karta stavby v Build, tam je obrázek ztmavený, aby byla stavba vidět.
- Scénka s mazlíčkem stojí před obrázkem živlu (`Zivly.jeviste`), hlavní scénka okna má zlatý rám (`Zivly.ramJeviste`). Prázdná obloha nebo jednobarevná plocha vypadá nedodělaně.
- Cedulky mazlíčků ve světě jsou tmavé a řídí je `client/Jmenovky`: nejvýš čtyři u hráče a nikdy přes sebe. Co má mít přednost, dostane značku `Jmenovky.PREDNOST`. `AlwaysOnTop` u tabule zavěšené ve světě se nevykreslilo, nepoužívej ho tam.

## Text

- **Barvu textu si hlídá podklad.** Piš `Styl.TEXT`, `Styl.citelny` ho přepne sám. Změníš-li podklad později, zavolej `Styl.podkladSeZmenil`.
- Velké texty jsou Fredoka, drobné (do 16 bodů) Nunito. Nejmenší je **15 bodů** návrhu.
- Na jeden řádek jedna věta. Dva texty vedle sebe v jednom pruhu jsou na telefonu nečitelné.
- Text hráče je anglicky v `shared/Texty.luau`, na tlačítku jedno až dvě slova.

## Ikony a obrázky

- 64 ikon je v jednom obrázku, polohy jsou v `client/IkonyAtlas.luau`. Modely ikon jsou v `tools/blender/ui_ikony_a.py`, `_b.py`, `_c.py`, hotové obrázky v `art/ui-zivly/ikony`.
- **Nová nebo změněná ikona:** `blender -b --factory-startup -P tools/blender/ui_ikony.py -- Jmeno`, potom `py -3 -I tools/ui_atlas.py nove`. Obrázek `builds/ui/ikony/nahrat/ikony_nove.png` nahrát na Roblox a nové číslo dát do `IkonyAtlas.OBRAZEK`.
- Ikona má **jeden velký znak**. Zkontroluj ji ve 20 px, tak malá je mince u ceny.
- Rám, pozadí a díly tlačítek skládá `tools/ui_dily.py`, čísla jsou v `client/Zivly.luau`.

## Čemu se vyhnout

- Zlatý rámeček kolem každé karty, obrázek pod textem, několik obrysů přes sebe.
- Žluté paprsky, duha a celoobrazovkové efekty (autor je zrušil).
- Význam jen v barvě. Vedle barvy je vždy obrázek, slovo nebo zámek.
- Barva mimo `Styl`. Nová patří nejdřív tam, potom sem do tabulky.

## Než okno odevzdáš

1. Za dvě vteřiny je vidět, co se dá teď udělat (jedna zelená).
2. Nedostatek zlata, zámek a maximum vypadají každý jinak.
3. `tools/ui_kontrola.luau` spuštěná v Play u otevřeného okna hlásí **0 problémů** na PC i na simulovaném telefonu.
4. Každé tlačítko má na telefonu plochu aspoň **44 × 44 px** (`prst()` z `client/Okna.luau`) a křížek jde trefit.
