# Náš styl UI

Zpět na [[Mozek]] · Zkouška: [[Testy#T77 Pevná tlačítka a hranatí mazlíčci (0.47.0)|T77]] · Svět a kamera: [[Řeč ostrovů]] · Mazlíčci: [[Mazlíčci v našem stylu]]

> 25. 12. 2026 autor schválil návrh **pevných 3D tlačítek** (`art/navrh-ui`): „prostě jako 3D tlačítka“, méně efektů, „brutálně to vylaď, ať je to smooth, interaktivní, rychlé a clicky sound“. Platí od 0.47.0. Zamítnuté předtím: kostkové, světlé „omalovánka“, zlaté rámy s kytkami, tmavé ploché UI z 0.46.0. Když se poznámka a kód liší, platí kód a poznámku oprav.

**Jedna věta:** plné syté barvy, seříznuté rohy, tmavý obrys a tlustá spodní hrana, na kterou jde zmáčknout.

## Dva základy, jeden vzhled

- **`client/Desky.luau`** pro nová okna podle návrhu (Build, My Pets, Battle, hlavní obrazovka). Kreslí se na plátno 1600 × 900, `Desky.meritko` ho srovná na obrazovku.
- **`client/Styl.luau` + `Okna.luau`** pro všechna ostatní okna a panely. `Styl.deska(prvek, rez, hrana)` udělá stejnou desku z jakéhokoli prvku. Barvu dál nastavuj na prvku samém (`BackgroundColor3`), vrstvy si ji převezmou.
- Pohyb tlačítek je v `Pruzina`, cvaknutí v `Controllers/Zvuky`. Tlačítko se po stisku zamáčkne na spodní hranu a odpruží.

## Stavba okna

1. **Co má hráč udělat, je jedno velké tlačítko dole.** Nad ním nebo na něm je cena.
2. **Seznam nebo výběr na jedné straně, detail na druhé.** Každá věc je v okně jednou.
3. Nadpis je vlastní deska, která přečnívá přes levý horní roh. Křížek je červený čtverec v pravém horním rohu.
4. Obrázek (stavba, mazlíček, vejce) smí přečnívat přes okraj své desky. Nesmí zakrýt text ani tlačítko.
5. Když je okno otevřené, svět ztmavne a hlavní obrazovka zmizí. Okno proto ukazuje vlastní zlato, jídlo nebo gemy, ale jen ty, které se v něm utrácejí.

## Jeden obrys (25. 12., přání autora)

- **Obrys je všude stejný:** tmavý, 2 body návrhu ve `Styl`, 4 jednotky plátna v `Desky`. Rohy jsou seříznuté, křížek je všude písmeno X na červené desce.
- **3D scéna nebo portrét** dostane rám přes `Styl.vyrez`. **Štítek ve světě** přes `Styl.hrany`, má rovné rohy.
- **Pruhy** jsou hranaté, dráha je `DRAHA` s obrysem.
- **Co se rozplývá, nesmí mít desku** (`Styl.zaoblit`). Deska si průhlednost převezme a další zápis `BackgroundTransparency = 1` se k ní nedostane, takže zůstane vidět. Skrýt desku jde hodnotou `0.99`.
- **Text nedávej přímo na prvek s deskou.** Deska by ho zakryla. Udělej rám s deskou a text dej dovnitř.
- **Neporovnávej `label.Text` s popisem.** Tučné písmo se samo přepíše na velká písmena a rovnost nikdy nenastane. Kvůli tomu nešlo klikat ve Farmě.
- **Klávesy se na tlačítkách neukazují.** Klávesa je jen u výzvy ve světě, vedle ní stojí samotná akce („Dig“). Druhý text smí být jen cena nebo počet.
- **Budovy a výběhy na obrázcích mají hranaté výstupky** jako svět, ne kulaté kolíky (`tools/blender/stavby`).

## Barvy

| Kde | Barva | Kdy |
|---|---|---|
| `PANEL`, `KARTA`, `VNITREK` | `1B5B9E`, `2A72BA`, `123F75` | Okno, karta, zapuštěná plocha |
| `ZLATA` | `FFB71F` | Hlavní akce v nových oknech, vylepšit, vybraná záložka, mince |
| `ZELENA` | `4FA634` | Potvrdit, naučit, postavit |
| `MODRA`, `CERVENA`, `VYPNUTA` | `2596E8`, `E23A35`, `5C5670` | Vedlejší tlačítko, křížek a odznak, zamčené |
| `VYBER` | bílá | Jen obrys vybrané karty, **nikdy podklad pod textem** |
| `Desky.ZIVLY` | oheň, voda, země, vzduch | Celé okno Build a karty mazlíčků podle živlu |

Karta mazlíčka a 3D scéna mají plnou barvu živlu a tmavší podlahu (`Zivly.karta`, `Zivly.jeviste`). Žádné obrázky lávy a vody.

## Hlavní obrazovka

- Vlevo nahoře měny a úkol, vpravo přístav a malá tlačítka, dole sedm barevných tlačítek. Pets a Battle jsou větší.
- Jedna zpráva najednou. Když o věci mluví pruh s tlačítkem, nemluví o ní oznámení ani časovač.

## Text

- Nadpisy, čísla a tlačítka: Luckiest Guy s tmavým obrysem, velkými písmeny. Věty a drobnosti: Titillium Web tučně, bez obrysu.
- **Barvu textu si hlídá podklad** (`Styl.citelny`). Průhledný prvek nad deskou potřebuje atribut `Podklad`, jinak dostane text zbytečný obrys.
- Text hráče je anglicky v `shared/Texty.luau`, krátce a jen to, co z obrázku není vidět.

## Ikony a obrázky

- 64 ikon v jednom obrázku, polohy v `client/IkonyAtlas.luau`, modely v `tools/blender/pevni/ikony*.py`, hotové obrázky v `art/ui-bloky`. Obrázky pro okna jsou v `client/ObrazkyOken.luau`.
- Úvodní obrázek je `art/ui-zivly/uvod_pety.png` (nahoře jméno, pod ním 2 × 2 mazlíčci).
- Ikona má **jeden velký znak**. Zkontroluj ji ve 20 px.
- 3D jeviště širší než 3 : 1 má zorný úhel kamery nejvýš 10 stupňů. Neon ve `ViewportFrame` je bílý flek, použij SmoothPlastic.

## Čemu se vyhnout

- Přechody, záře, zlaté rámy, oblé pilulky, paprsky a celoobrazovkové efekty.
- Vlastní barva, písmo nebo `UICorner` mimo `Styl` a `Desky`.
- Význam jen v barvě. Vedle barvy je vždy obrázek, slovo nebo zámek.

## Než okno odevzdáš

1. Za dvě vteřiny je vidět, co se dá teď udělat (jedno velké tlačítko).
2. Nedostatek zlata, zámek a maximum vypadají každý jinak.
3. `tools/ui_kontrola.luau` spuštěná v Play u otevřeného okna hlásí **0 problémů** na PC i na simulovaném telefonu.
4. Každé tlačítko má na telefonu plochu aspoň **44 × 44 px** (`prst()` z `client/Okna.luau`) a křížek jde trefit.
