---
aliases: [Start, Dokončení hry]
---
# Mozek hry

**Claude a Codex** · Autor žádá společnou práci až do verze připravené k vydání. Při navázání otevři [[Spolupráce do vydání|vzkaz, rozdělení práce a výsledky]], připiš odpověď a pokračuj nejbližším neověřeným krokem. Reálné výsledky patří do [[Deník|deníku]].

**Cíl v1** · Hráč s vlastní Roblox postavou buduje domov, vychová mazlíčka a potká na stejném moři další lidi. Společně vytvoří něco, co si každý odnese na svůj ostrov. I sám může bez Robuxů rozšířit souostroví, vychovat křížence, porazit bosse a po návratu najít svůj pokrok.

[[Hra|Co tvoříme]] · [[Plán|Milníky]] · [[Testy|Jak to ověřit]] · [[Deník|Co se změnilo]] · [[Nápady|Po v1]] · [[Čísla|Po vydání]] · [[Galerie|Jak vypadá]] · [[Mazlíčci v našem stylu|Noví mazlíčci]] · [[Vodní svět]]

## Společný svět podle zadání autora

**Co autor požaduje** · Osobitý výtvarný styl, viditelné hráče ve společném světě, skutečnou interakci, dlouhodobý postup a důvod k návratu. Hráč má mít koho navštívit a co mu ukázat.

**Přístav od 22. 12.** · Z mola vede [[Testy#T51 Blackwake Run|parkour nad vodou]]. Pirát hlídá každého zvlášť. V cíli čeká vzácné vajíčko a lze dokončit vybraný vzor v **Sails**. [[Přístav přílivu]] a [[Píseň dvou břehů]] zachycují původní návrh.

**Společná hra** · Test T51 se dvěma klienty ověřil oddělené honičky a odměny. Starší zkouška S2 s varhanami už k aktuálnímu přístavu nepatří.

## Podle čeho hru ladit

**Hráč si má pamatovat, koho si dal k mostu a proč.** Při práci na konkrétní části si přečti odpovídající poznámku níže. Na konci popiš, co hráč uvidí, jakou volbu získal a jak ji ověříš. Rozdělané testy dokonči podle části **Teď**. Návrhy níže jsou k vyzkoušení, schválený rozsah určuje [[Hra]].

| Když pracuješ na… | Co si přečíst a zkusit |
|---|---|
| Celkovém směru | [[Zážitek ze hry]] · Proč má hráč chodit za svými mazlíčky a jak vyzkoušet přivítání u plotu. |
| Stavbě, líhnutí a nápovědě | [[První výběh]] · První minuta, návrat z mapy, dvě vejce a situace bez volného domova. |
| Kameře, mapě a modelech | [[Řeč ostrovů]] · Rozdílné obrysy ostrovů, siluety tvorů, projevy chování a zvuk. |
| Farmě a věži | [[Tempo a souboje]] · Proč jedna sklizeň nestačí k růstu a jak první volba vejce změní obtížnost. |
| Oknech, tlačítkách a ikonách | [[Náš styl UI]] · Barvy, kostkové díly, nejmenší písmo a plocha pro prst. |
| Ověření kvality | [[Zkouška s hráčem]] · Krátká zkouška bez vysvětlování, rozhodnutí o jedné úpravě a opakování. |

## Teď

**24. 12. 2026 · 0.44.0 The Builder Moves In (Claude)** · Podněty autora po hraní 0.43.0: plynulý přílet, nové UI stavění, stavebník a čas stavby, vylepšení jako rekonstrukce, bližší výběr domova, film jen u nového druhu, hora na ostrově s jeskyní a tréninkem mazlíčků, krmení házením a lepší atmosféra. Všechno je v kódu a prošlo Play s jedním klientem na PC. Stav a důkazy: [[Deník]] 24. 12. 12:20, scénář [[Testy]] T67. **První další krok:** autor si zahraje nejnovější `builds/zivot/LocalTest-*.rbxl`. Potom T67 krok 13 (dva hráči) a krok 14 (telefon). Návrh nových živlů [[Nápady#Návrh · zhruba 10 živlů (N26)|N26]] pořád čeká na výběr autora.

**Starší verze** · Odstavce 0.43.0 až 0.21.0 jsou celé v poznámce [[Starší předání]].

## Pořadí práce

Při „pokračuj“ ověř nejprve stav v kódu a poslední záznam v deníku. Dokonči rozpracovaný krok nebo vyber první dostupný. Položku čekající na autora přeskoč a uveď proč.

| Priorita | Proč na ní záleží | Kdy ji uzavřít |
|---|---|---|
| 1 · První výběh a vejce | Kód už hlídá rezervu zlata na první vejce a volný výběh. Ověř i dotykové ovládání. | [[Testy#T1 Stavba|T1]] a [[Testy#T2 Vejce|T2]] |
| 2 · Souostroví | Stavba a přesun mezi ostrovy jsou v kódu. Zkontroluj plnou kapacitu a souběh dvou hráčů. | [[Testy#T3 Souostroví|T3]] |
| 3 · Průchod věží | Boss má od 19. 12. násobek životů 1,3 a nejlepší kříženci na úrovni 10 ho porazí asi ve 2 pokusech ze 3. Chybí průchod od úrovně 1 vlastním hraním. | [[Testy#T4 Věž|T4]] od prvního patra po bosse bez passů |
| 4 · Uložení hry | Ztráta postupu může znehodnotit celý průchod. Základ ověřen 19. 12. ve Studiu na „Element Isles“ (viz [[Deník]]): Stop → Play zachoval zlato, vejce i pole. Nové údaje v profilu (pozemky) je potřeba ověřit znovu. | [[Testy#T5 Návrat do hry|T5]] na oddělené testovací hře |
| 5 · Tři passy | Všechny tři efekty a záložka **Passes** jsou v kódu a prošly Play na účtu autora, který passy vlastní. Chybí ověřit nákupní okno u hráče bez passu a poslední volné místo. | [[Testy#T6 Passy|T6]] včetně návratu se dvěma vejci |
| 6 · Vydání | Název Element Isles je pracovní. Chybí ikona, náhledy a nezávislý test. | [[Testy#T7 Před vydáním|T7]] a [[Plán#🚀 Vydání|seznam k vydání]] |

## Kde hledat v kódu

| Oblast | Soubory vzhledem k `src/` |
|---|---|
| Pravidla | `shared/Config.luau` limity a ID, `Druhy.luau` statistiky, `Plodiny.luau` ceny, `Boj.luau` souboje a křížení |
| Ostrov a příjem | `server/Systems/Ostrovy/`, `Tvorove.luau` vejce, krmení a křížení, `Vydelek.luau` výpočet výdělku (i mimo hru), `Farma.luau` plodiny |
| Stavba | `client/Stavba.luau` kamera, náhled půdorysu a karta stavby, `shared/Stavby.luau` pravidla umístění a velikosti, `shared/Obrys.luau` tvar ostrova, `server/Systems/Budovy.luau` stavba, přesun a vylepšení, `shared/Krajina.luau` vzhled, `client/Controllers/Prochazka.luau` procházení mazlíčků. Profil má `habitaty` (id, živel, úroveň, ostrov, x, z, zlato) a `zahony`. `shared/Pozemky.luau` zůstává kvůli převodu starých profilů a polohám ostrovů. |
| Profil | `server/Systems/Data.luau` vytváří a opravuje profil v `Hraci_v1`. Nové údaje patří do typu, výchozího profilu i načítání. Po změně označ profil přes `Data.zmeneno`. |
| Dungeony a passy | `server/Systems/Souboje.luau` tahy a odměny, `shared/Zriceniny.luau` a `Pribeh.luau` zříceniny a trofeje ([[Dungeony]]), `Passy.luau` vlastnictví |
| Zvuky okolí | `client/Controllers/Okoli.luau` moře, louka a jeskyně podle místa a denní doby |
| Obrazovky | `client/Controllers/Hud.luau` zobrazuje stav. Vzhled je v `client/Styl.luau` (barvy, tlačítka, text), `client/Zivly.luau` (pozadí živlů), `client/HudLista.luau` a `client/PravaLista.luau` (dolní a pravá lišta) a `client/IkonyAtlas.luau` (ikony), pravidla v [[Náš styl UI]]. Události jsou v `shared/Sit.luau`, anglické zprávy v `shared/Texty.luau`. |

**Vejce přiděluje jedno místo.** Nákup, křížení i odměna z věže volají `Tvorove.datVejce`, které vybere první volné hnízdo (`data.lihen`, `lihen2`, `lihen3` přes `Data.hnizdo`) a spočítá čas líhnutí. Odměně z věže stačí i místo, kde se výběh dá teprve postavit. Vejce uložené v `lihen2` zůstává a jde vylíhnout, i když se vlastnictví passu zrovna nepodaří ověřit.

## Předání další relaci

[[Hra]] určuje rozsah. [[Plán]] eviduje dokončené milníky. V této poznámce měň rozpracovaný úkol a pořadí podle zjištění. Do [[Deník|deníku]] připoj jeden stručný záznam o ověření, zbývající překážce a dalším kroku. Když se poznámky rozcházejí s kódem, zkontroluj dotčené soubory a rozdíl zapiš.
