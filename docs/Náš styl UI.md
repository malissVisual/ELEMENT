# Náš styl UI

Zpět na [[Mozek]] · Zkouška: [[Testy#T66 Kostkové UI (0.43.0)|T66]] · Svět a kamera: [[Řeč ostrovů]] · Mazlíčci: [[Mazlíčci v našem stylu]]

> Zadání autora 24. 12. 2026: klidné pro oči, přitom „profesionální, ne obyčejné“. Platí od 0.43.0, barvy a hlavička od přestavby podle návrhu z Canvy 24. 12. večer. Zdroj je `src/client/Styl.luau`. Když se poznámka a kód liší, platí kód a poznámku oprav.

**Jedna věta:** tmavý klidný podklad a na něm barevné kostky s výstupky.

## Barvy

| Ve `Styl` | Barva | Kdy ji použít |
|---|---|---|
| `INK` | `0F1730` | Obrysy, tmavé štítky, dráha pruhů |
| `PANEL`, `VNITREK`, `KARTA` | `18233F`, `202D50`, `2B3B66` | Okno, plocha v okně, karta. Tři stupně téže námořnické modré |
| `KREM`, `TLUMENA` | `F1F4F8`, `AAB7D4` | Hlavní text, vedlejší text |
| `ZELENA` | `2FB35C` | Hlavní akce, kterou hráč **teď může** udělat |
| `VYLEPSENI` | `2F7BE8` | Vylepšení, také Take along |
| `MODRA` | `3F5B92` | Vedlejší tlačítko vedle zeleného |
| `ZALOZKA` | `C98A2C` | Vybraná záložka, také Send home |
| `ZLATA` | `F5CB62` | Obrys vybraného, měna, nálepka |
| `VYPNUTA` | `414B66` | Tlačítko, které teď nejde |
| `CHYBI` | `F0A0A0` | Cena, na kterou hráč nemá |
| `CERVENA` | `CC5A62` | Chyba, boj |
| `KRIZEK` | `DE4B52` | Jen zavírací křížek |

**Barva obsahu** se bere z pravidel hry, nevymýšlí se v okně: plodina z `Plodiny`, živel z `Druhy.BARVY_ELEMENTU`, vzácnost z `Krizeni.STUPNE`.

### Barva okna (`Styl.AKCENT`)

Má ji hlavička přes celou šířku okna, lem a celá kostka v dolní liště. Obsah okna se do ní nebarví. Okno bez záznamu dostane `MODRA`.

| Okno | Klíč | Barva |
|---|---|---|
| Build | `Build` | `F08A2C` |
| Farm | `Farma` | `4FB03C` |
| My Pets | `Sbirka` | `8E5CE0` |
| Nests | `Hrad` | `2F8FEA` |
| Shop | `Obchod` | `F0AE22` |
| Battle | `Souboj` | `E0444C` |
| Passes | `Passy` | `E058AC` |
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
| `Styl.hlavicka` · pruh s názvem | Kostka v barvě okna přes celou šířku, dvanáct výstupků, obrázek a název vlevo | Jednou na okno, dá ji `Okna.nove`. Přepínače a zůstatky okna patří do pruhu, střed na y 4 | Nadpis uvnitř okna |
| `Styl.titul` · malá cedule | Nakloněná kostka přes horní hranu | Jen lišta Build | Okna |
| `Styl.lem` · lem | Tenká linka u okraje a slabá záře nahoře | Celé okno nebo panel | Karty a tlačítka |
| Červený křížek | Kostka 44 × 42 uvnitř hlavičky vpravo | Zavření okna, vždy stejné místo | Zrušení nákupu, mazání |
| `Styl.tlacitko` | Plastická kostka, obrázek a krátké slovo s obrysem | Všechno, co se mačká | Štítek, který jen informuje |
| `Styl.plastika` | Horní půlka světlejší, dole tmavá hrana, tenký lesk | Vlastní díl, který má působit jako kostka | Velké podklady oken |
| `Styl.obrys` | Tmavý obrys písmen, síla 1,5 až 2,5 | Text na barevné ploše | Drobný text na tmavém podkladu |
| `Styl.obtah` | Obrys prvku, tmavý nejvýš 2, barevný nejvýš 3 | Oddělení od pozadí, zlatý u vybraného | Několik obrysů přes sebe |
| `Styl.vystupky` | Řada malých kostek na horní hraně | Hlavička, kostky dolní lišty, malá cedule a bublina. Je to naše poznávací znamení | Každé tlačítko, přestalo by to být vidět |
| `Styl.nalepka` | Zlatý nápis šikmo přes roh karty | Jedna věc: `BEST!`, `Growing` | Víc nálepek na kartě |
| `Styl.bublina` | Kostka s výstupky a hrotem dolů | Nad vlastní budovou: sklidit, zasadit, vyzvednout, čas | Uvnitř okna |
| Kostka dolní lišty (`HudLista`) | 82 × 80 v plné barvě okna, tři výstupky, obrázek a světlý štítek s tmavým názvem | Hlavní okna dole | Tlačítko v okně |
| Lišta měn (`HudMena`) | Jeden tmavý pruh vlevo nahoře, karta se obarví jen při změně | Zlato, jídlo, gemy | Měny uvnitř okna |
| `Styl.cip` | Malý štítek s obrázkem a číslem | Zlato, jídlo, vlastnosti | Tlačítko |

**Karta** má barvu toho, co ukazuje, a dole ztmavne. Zamčená je tmavá silueta s důvodem. Vybraná má zlatý obrys. Kříženec přechází z barvy prvního živlu do druhého.

## Čemu se vyhnout

- **Křiklavé pozadí.** Podklad okna je vždy tmavý, barvu nesou karty a hlavička.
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
2. Okno má svou barvu v hlavičce a lemu, podklad zůstal tmavý.
3. Nedostatek zlata, zámek a maximum vypadají každý jinak.
4. Na simulovaném telefonu se nic nepřekrývá a křížek jde trefit.
