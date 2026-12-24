# Náš styl UI

Zpět na [[Mozek]] · Zkouška: [[Testy#T72 Svěží UI (stále 0.44.1)|T72]] · Svět a kamera: [[Řeč ostrovů]] · Mazlíčci: [[Mazlíčci v našem stylu]]

> Přání autora 24. 12. 2026 večer: „teď je to jako hra z roku 1980, chci prostě lepší, svěžejší, aby to nebyl slop.“ Nahrazuje kostkové tmavé UI. Zdroj je `src/client/Styl.luau`. Když se poznámka a kód liší, platí kód a poznámku oprav.

**Jedna věta:** světlá čistá okna, kulatá tlačítka, ostré obrázky a text, který přečteš na první pohled. Kostky patří do světa, ne do oken.

## Barvy

| Ve `Styl` | Barva | Kdy ji použít |
|---|---|---|
| `PANEL` | `FBFAF6` | Okno, dolní lišta, měny |
| `VNITREK`, `KARTA` | `F1F0F7`, `FFFFFF` | Plocha v okně, karta |
| `TEXT`, `TLUMENA` | `23284A`, `666C8A` | Hlavní a vedlejší text |
| `ZELENA` | `1FA552` | Hlavní akce, kterou hráč **teď může** udělat |
| `VYLEPSENI` | `2F7BE8` | Vylepšení, také Take along |
| `VYBER`, `ZALOZKA` | `7B4FE0` | Okraj vybraného, vybraná záložka |
| `MODRA`, `KRIZEK` | `E9E8F3`, `F1F0F7` | Vedlejší tlačítko, zavření okna |
| `ZLATA` | `F2B01E` | Měna, nálepka |
| `DRAHA`, `OKRAJ` | `E1E1EC`, `E3E3ED` | Dráha pruhu a štítek s číslem, klidný okraj karty |
| `VYPNUTA` | `D5D6E2` | Tlačítko, které teď nejde |
| `CHYBI`, `CERVENA` | `D23B44`, `E0444C` | Cena, na kterou hráč nemá. Chyba a zrušení |
| `INK` | `23284A` | Jen stín, clona a obrys písmen nad světem |

**Barva obsahu** se bere z pravidel hry: plodina z `Plodiny`, živel z `Druhy.BARVY_ELEMENTU`, vzácnost z `Krizeni.STUPNE`. Na kartě je vždy jen jako světlý nádech (`Styl.pastel` nebo `KARTA:Lerp(barva, 0,1 až 0,35)`).

## Text

- **Barvu textu si hlídá podklad.** Piš `Styl.TEXT` a `Styl.citelny` ho na syté barvě nebo nad světem sám přepne na bílý. `Styl.text`, `volnyText`, `tlacitko` a `obrys` to volají za tebe. Ruční bílou nepiš.
- Písmo je všude Nunito, silné. Nejmenší je **15 bodů** návrhu, v nabídce stavění 19.
- Na telefonu okno text v řadách samo zvětší (`Styl.dorovnat`), aby řádek měl asi 15 px.
- Text hráče je anglicky v `shared/Texty.luau`, na tlačítku jedno až dvě slova.

## Stavební díly

| Díl | Jak vypadá | Kdy ano | Kdy ne |
|---|---|---|---|
| `Styl.hlavicka` | Velká ikona a název přímo na ploše okna | Jednou na okno, dá ji `Okna.nove` | Barevný pruh |
| `Styl.tlacitko` | Jedna barva, oblé rohy, měkký stín, obrázek a slovo | Všechno, co se mačká | Štítek, který jen informuje |
| `Styl.stin` | Měkký stín | Okno, lišta, plovoucí tlačítko | Karta v okně |
| `Styl.obtah` | Vlasová linka, u vybraného silná fialová | Karta | Několik obrysů přes sebe |
| `Styl.nalepka` | Zlatý nápis šikmo přes roh | Jedna věc: `BEST!`, `NEW!` | Víc nálepek na kartě |
| `Styl.cip` | Štítek s obrázkem a číslem | Zlato, jídlo, vlastnosti | Tlačítko |
| `Styl.bublina` | Bílá bublina s hrotem | Nad vlastní budovou | Uvnitř okna |
| `HudLista` | Jedna bílá lišta dole, ikona a název | Hlavní okna | Tlačítko v okně |
| `HudMena` | Tři bílé štítky vlevo nahoře | Zlato, jídlo, gemy | Měny uvnitř okna |

## Ikony

Všech 64 ikon je v jednom obrázku. Kreslí ho `tools/ui_atlas.py` do `builds/ui/ikony/ui-atlas-1.png`, polohy jsou v `client/IkonyAtlas.luau`. Nová ikona: přidej ji do skriptu, spusť ho, obrázek se souhlasem autora nahraj a nové ID dej do `IkonyAtlas.OBRAZEK`.

## Čemu se vyhnout

- Tmavé panely, výstupky, černé obrysy a kostičkované ikony v oknech.
- Sytá barva na velké ploše. Patří na tlačítko a na malý štítek.
- Žluté paprsky, duha a celoobrazovkové efekty (autor je zrušil).
- Význam jen v barvě. Vedle barvy je vždy obrázek, slovo nebo zámek.
- Barva mimo `Styl`. Nová patří nejdřív tam, potom sem do tabulky.

## Než okno odevzdáš

1. Za dvě vteřiny je vidět, co se dá teď udělat (jedna zelená).
2. Nedostatek zlata, zámek a maximum vypadají každý jinak.
3. `tools/ui_kontrola.luau` spuštěná v Play u otevřeného okna hlásí **0 problémů** na PC i na simulovaném telefonu.
4. Každé tlačítko má na telefonu plochu aspoň **44 × 44 px** (`prst()` z `client/Okna.luau`) a křížek jde trefit.
