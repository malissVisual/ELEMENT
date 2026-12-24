---
stav: prototyp ostrovů 0.21.0
nazev: Element Isles
zanr: stavění na ostrovech a chov vlastních mazlíčků v Robloxu
---

# Hra

Rozpracovaný úkol najdeš v [[Mozek|Mozku]], milníky v [[Plán|plánu]]. Element Isles je pracovní název.

## Jazyk
Hra je **v angličtině**: všechno, co hráč vidí (nápisy, menu, zprávy, název hry).
Texty pro hráče jsou v kódu na jednom místě: `src/shared/Texty.luau`.
Poznámky a dokumenty zůstávají česky.

## Jedna věta
Jako vlastní Roblox postava stavíš na ostrově domov pro mazlíčky, vezmeš jednoho mezi ostatní hráče a z jejich společného dobrodružství si přivezeš něco, co můžeš doma vystavit.

## Společný svět

Autor požaduje vlastní rozpoznatelný vzhled hry, osobní setkávání na jednom světě, smysluplnou spolupráci, opakovatelný postup a důvod vrátit se. Vlastní ostrovy zůstávají domovem. Ostatní uvidí, co sis vybudoval, a s tvým svolením se přijdou podívat. Při hře o samotě se postup nezastaví.

**Rozhodnutí autora 19. 12.: studs styl.** Svět je z plastu s klasickými výstupky Robloxu, tvary světa jsou hranaté.

**Harbor · Blackwake Run (22. 12.)** · Z přístavu vede přes překážky a úzkou lomenou lávku cesta za vzácným vejcem Magmaw. Kapitán Blackwake sleduje hráče z člunu. Dotyk vody během pokusu spustí honičku. Po chycení hráč zemře a vrátí se na molo. Dříve získané věci mu zůstanou. Kdo projde celou trať a chvíli vydrží u truhly s volným hnízdem, získá vejce a přednostně vybraný chybějící vzor plachty. Mimo pokus se dá dál plavat. Původní [[Píseň dvou břehů|hudební minihru]] nahradil parkour, [[Vlajky a návraty|plachty]] zůstaly.

Jak má svět působit při hraní rozpracovává [[Zážitek ze hry]]. Konkrétní návrhy chování a vizuálního stylu najdeš v [[Řeč ostrovů|Řeči ostrovů]].

## Rozhodnutí autora o ostrovech

- **Kamera je volná.** Při chůzi ji hráč otáčí a přibližuje sám výchozím ovládáním Robloxu. V režimu **Build** se pohled oddálí nad vybraný ostrov. Kliknutím nebo dotykem hráč určí, kde vybuduje výběh. Na trati zůstává kamera volná, při pronásledování se krátce zaměří na piráta.
- **Začíná se na Farmlandu plném nepořádku (19. 12.).** Ostrov je rozdělený na zóny po čtyřech místech. Zónu hráč koupí, uklidí kus po kusu (dojde k němu postavou a klikne) a teprve pak v ní staví výběhy. Potom si postaví budovy: nejdřív líheň, bez které nejde koupit vejce, a postupně čtyři záhony farmy (autor návrh potvrdil 19. 12.). Sklad nebo věž jako stavba mohou přijít později.
- **Společná hra při úklidu.** Kdo připluje na návštěvu, může hostiteli uklízet. Za každý kus dostane zlato pomocník i majitel.
- Na začátku je přístupný jediný ostrov. Další mají vlastní vzhled a přidávají jen stavební prostor. Nemění sílu, výdělek za mazlíčka, rychlost ani šance.
- Konkrétní mazlíčky autor vymyslí později. Současných deset druhů, jejich jména a modely slouží k testování.

**Budovy (pracovní hodnoty v `Config.BUDOVY`)** · Staví se v Build po úklidu první zóny. Líheň je zdarma. Záhony stojí 0, 40, 120 a 300 zlatých a staví se popořadě. Hráč bez mazlíčka a bez vejce nemůže za záhon utratit zlato, které potřebuje na první vejce. Hráč, který hrál před budovami, má líheň i všechny čtyři záhony.

**Zóny (pracovní hodnoty v `Config.ZONY`)** · Tři zóny na ostrov, v každé šest kusů nepořádku. Na Farmlandu je první zóna zdarma, druhá stojí 150 a třetí 350 zlatých a kupují se popořadě. Zóny dalších ostrovů jsou v ceně ostrova a jen se uklízejí. Uklizený kus dá 5 zlatých. Hráč, který hrál před zónami, má všechno uklizené.

**Nastavení prototypu** · Na každém ostrově je 12 míst. Výběh pro jednoho mazlíčka je zdarma. Po vylíhnutí prvního mazlíčka můžeš za 500 zlatých otevřít kvetoucí Blossom a potom za 2 000 zasněžený Frost. Ostrovy spojují mosty. Ceny, počty a názvy jsou pracovní návrh.

## Herní smyčka

0. **Úklid** → dojdeš k nepořádku na své zóně a klikáním ho uklidíš. Další zónu koupíš v **Build**.
1. **Build** → vybereš ostrov a postavíš výběh na místě označeném **+** (jen v uklizené zóně).
2. **Shop** → koupíš vejce, počkáš na **Hatch!** a přes **Place** vybereš volný domov. Mazlíček začne vydělávat zlato. Ve stavbě ho můžeš přesunout i s výběhem.
3. **Farma:** sázíš jídlo, roste v čase, sklízíš
4. **Krmení:** jídlo dává XP, tvor dostane level, víc síly, víc zlata
5. **Souboje:** porážíš soupeře, dostaneš zlato a odměny, další soupeř je silnější
6. **Křížení:** dva tvorové dají nový druh
7. **Setkání** · Vezmeš vybraného mazlíčka do společného světa. Druhý hráč ovlivní výsledek a oba si ho můžete vystavit doma.
8. **Návrat** · Na návštěvě objevíš cizí kombinaci a vybereš si vlastní cíl. Výsledek závisí na volbě mazlíčka, chovu a společné hře.

## Elementy
4 základní: **Oheň, Voda, Země, Vzduch**

Výhody (o 50 % víc poškození):
Voda > Oheň > Vzduch > Země > Voda

## Pracovní druhy pro testy
| Druh | Element | Jak získat |
|---|---|---|
| ohnivý | Oheň | vajíčko |
| vodní | Voda | vajíčko |
| zemní | Země | vajíčko |
| vzdušný | Vzduch | vajíčko |
| Pára | Oheň + Voda | křížení |
| Láva | Oheň + Země | křížení |
| Blesk | Oheň + Vzduch | křížení |
| Příroda | Voda + Země | křížení |
| Led | Voda + Vzduch | křížení |
| Písek | Země + Vzduch | křížení |

Kříženec má oba elementy (útok i slabiny po obou rodičích).
Jména a vzhled tvorů vymyslíme sami. **Nic nekopírujeme z Dragon City.**

## Souboje v1
- **Týmy 3 na 3**, bojuje se po jednom, tahově, proti počítači
- Každý tvor má 2 útoky: **základní** a **elementální**
- Souboj ve **věži**: 10 pater a na konci boss, každé patro silnější
- Výhra dává zlato a jednou za čas vajíčko

## Rozsah v1
Kromě ostrovů a herní smyčky počítáme se sbírkou, maximální úrovní 10, ukládáním, tutoriálem a třemi passy (Rychlé líhnutí, 2× jídlo, Druhá líheň). Stav jednotlivých funkcí je v [[Plán|plánu]].

## Co ve v1 NEBUDE
Souboje proti hráčům, obchodování, bonusy podle ostrova, klany, eventy.
Všechno ostatní patří do [[Nápady]].

## Monetizace
- Vajíčka se kupují **jen za herní zlato** (pravidla Robloxu pro loot boxy)
- Za Robuxy jen game passy a zrychlení

## Pravidlo
**v1 je hotová, když jde hrát od začátku do konce a dá se vydat.**
Ne když je dokonalá.

Postup → [[Plán]] · [[Deník]] · Po vydání → [[Čísla]]
