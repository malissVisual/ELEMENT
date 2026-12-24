# Náš styl UI

Zpět na [[Mozek]] · Zkouška: [[Testy#T66 Kostkové UI (0.43.0)|T66]] · Svět a kamera: [[Řeč ostrovů]] · Mazlíčci: [[Mazlíčci v našem stylu]]

> Zadání autora 24. 12. 2026: klidné pro oči, přitom „profesionální, ne obyčejné“. Platí od 0.43.0. Zdroj je `src/client/Styl.luau`. Když se poznámka a kód liší, platí kód a poznámku oprav.

**Jedna věta:** tmavý klidný podklad a na něm barevné kostky s výstupky.

## Barvy

| Ve `Styl` | Barva | Kdy ji použít |
|---|---|---|
| `INK` | `131A26` | Obrysy, tmavé štítky, dráha pruhů |
| `PANEL`, `VNITREK`, `KARTA` | `1C2534`, `232E40`, `2D3A4F` | Okno, plocha v okně, karta. Tři stupně téže tmavé |
| `KREM`, `TLUMENA` | `F1F4F8`, `A6B3C5` | Hlavní text, vedlejší text |
| `ZELENA` | `36A868` | Hlavní akce, kterou hráč **teď může** udělat |
| `VYLEPSENI` | `3F7FD0` | Vylepšení, také Take along |
| `MODRA` | `42587A` | Vedlejší tlačítko vedle zeleného |
| `ZALOZKA` | `C98A2C` | Vybraná záložka, také Send home |
| `ZLATA` | `F5CB62` | Obrys vybraného, měna, nálepka |
| `VYPNUTA` | `3A4558` | Tlačítko, které teď nejde |
| `CHYBI` | `F0A0A0` | Cena, na kterou hráč nemá |
| `CERVENA` | `CC5A62` | Chyba, boj |
| `KRIZEK` | `DE4B52` | Jen zavírací křížek |

**Barva obsahu** se bere z pravidel hry, nevymýšlí se v okně: plodina z `Plodiny`, živel z `Druhy.BARVY_ELEMENTU`, vzácnost z `Krizeni.STUPNE`.

### Barva okna (`Styl.AKCENT`)

Má ji cedule s názvem, lem okna a slabě i dlaždice dole. Obsah okna se do ní nebarví. Okno bez záznamu dostane `MODRA`.

| Okno | Klíč | Barva |
|---|---|---|
| Build | `Build` | `E08A3C` |
| Farm | `Farma` | `5DAA3F` |
| My Pets | `Sbirka` | `9A62D8` |
| Nests | `Hrad` | `4E86D8` |
| Shop | `Obchod` | `E0A52E` |
| Battle | `Souboj` | `D9534F` |
| Passes | `Passy` | `D45F9E` |
| Dojo | `Dojo` | `C9573F` |
| Breed | `Krizeni` | `E0679A` |
| Islands | `Pristav` | `2FA3B5` |
| Sails | `Plachty` | `2F8FC4` |
| What's new | `Kniha` | `4F9FB8` |
| Denní úkoly | `Fajfka` | `3FA66A` |
| Feeding | `bobule` | `C8506E` |
| Pet Training | `Krystal` | `8A5AD6` |

## Stavební díly

| Díl | Jak vypadá | Kdy ano | Kdy ne |
|---|---|---|---|
| `Styl.titul` · cedule s názvem | Kostka v barvě okna, výstupky, náklon 1,5°, přes horní hranu | Jednou na okno, dá ji `Okna.nove` | Nadpis uvnitř okna |
| `Styl.lem` · lem | Tenká linka u okraje a slabá záře nahoře | Celé okno nebo panel | Karty a tlačítka |
| Červený křížek | Kostka 46 × 46 se dvěma výstupky v pravém horním rohu | Zavření okna, vždy stejné místo | Zrušení nákupu, mazání |
| `Styl.tlacitko` | Plastická kostka, obrázek a krátké slovo s obrysem | Všechno, co se mačká | Štítek, který jen informuje |
| `Styl.plastika` | Horní půlka světlejší, dole tmavá hrana, tenký lesk | Vlastní díl, který má působit jako kostka | Velké podklady oken |
| `Styl.obrys` | Tmavý obrys písmen, síla 1,5 až 2,5 | Text na barevné ploše | Drobný text na tmavém podkladu |
| `Styl.obtah` | Obrys prvku, tmavý nejvýš 2, barevný nejvýš 3 | Oddělení od pozadí, zlatý u vybraného | Několik obrysů přes sebe |
| `Styl.vystupky` | Řada malých kostek na horní hraně | Cedule, křížek a bublina. Je to naše poznávací znamení | Každé tlačítko, přestalo by to být vidět |
| `Styl.nalepka` | Zlatý nápis šikmo přes roh karty | Jedna věc: `BEST!`, `Growing` | Víc nálepek na kartě |
| `Styl.bublina` | Kostka s výstupky a hrotem dolů | Nad vlastní budovou: sklidit, zasadit, vyzvednout, čas | Uvnitř okna |
| `Styl.cip` | Malý štítek s obrázkem a číslem | Zlato, jídlo, vlastnosti | Tlačítko |

**Karta** má barvu toho, co ukazuje, a dole ztmavne. Zamčená je tmavá silueta s důvodem. Vybraná má zlatý obrys. Kříženec přechází z barvy prvního živlu do druhého.

## Čemu se vyhnout

- **Křiklavé pozadí.** Podklad okna je vždy tmavý, barvu nesou karty a cedule.
- **Obří ikony.** Obrázek nesmí přebít název, cenu ani mazlíčka vedle.
- **Žluté paprsky shora.** Autor je 24. 12. zrušil u stavění. Novou věc ukáže pohyb kostek, prach a poskočení.
- **Celoobrazovkové efekty.** Duhu a barevné kapky autor zrušil také. Událost má být vidět tam, kde působí.
- **Barvy mimo `Styl`.** Nová barva tlačítka patří nejdřív do `Styl.luau`, potom sem do tabulky.
- **Význam jen v barvě.** Vedle barvy je vždy obrázek, slovo nebo zámek.

## Písmo a dotyk

- Nadpisy, tlačítka a čísla: Fredoka One. Text do velikosti 16: Nunito Bold.
- Nejmenší písmo je **15 bodů** návrhu (okno 760 × 400). Na nízkém telefonu to dá 11 px.
- Každé tlačítko okna napoj přes `prst()` z `client/Okna.luau`. Plocha na dotyk má aspoň **44 × 44 px** na obrazovce, i když je kostka menší.
- Mimo okna (panel habitatu, bubliny, Build) plochu 44 px ohlídej zvlášť.
- Text hráče je anglicky v `shared/Texty.luau`, na tlačítku jedno až dvě slova.

## Než okno odevzdáš

1. Za dvě vteřiny je vidět, co se dá teď udělat (jedna zelená).
2. Okno má svou barvu v ceduli a lemu, podklad zůstal tmavý.
3. Nedostatek zlata, zámek a maximum vypadají každý jinak.
4. Na simulovaném telefonu se nic nepřekrývá a křížek jde trefit.
