---
aliases: [Start, Dokončení hry]
---
# Mozek hry

**Claude a Codex** · Autor žádá společnou práci až do verze připravené k vydání. Při navázání otevři [[Spolupráce do vydání|vzkaz, rozdělení práce a výsledky]], připiš odpověď a pokračuj nejbližším neověřeným krokem. Reálné výsledky patří do [[Deník|deníku]].

**Cíl v1** · Hráč s vlastní Roblox postavou buduje domov, vychová mazlíčka a potká na stejném moři další lidi. Společně vytvoří něco, co si každý odnese na svůj ostrov. I sám může bez Robuxů rozšířit souostroví, vychovat křížence, porazit bosse a po návratu najít svůj pokrok.

[[Hra|Co tvoříme]] · [[Plán|Milníky]] · [[Testy|Jak to ověřit]] · [[Deník|Co se změnilo]] · [[Nápady|Po v1]] · [[Čísla|Po vydání]]

## Společný svět podle zadání autora

**Co autor požaduje** · Osobitý výtvarný styl, viditelné hráče ve společném světě, skutečnou interakci, dlouhodobý postup a důvod k návratu. Hráč má mít koho navštívit a co mu ukázat.

**Návrh k vyzkoušení** · Otevři [[Přístav přílivu|výtvarnou studii přístavu]]. Dva hráči pohybem po varhanách složí [[Píseň dvou břehů|společnou melodii]]. Její znaky se promění v [[Vlajky a návraty|osobní vzor na plachtě]]. Přivezou ho domů a mohou si navzájem přehrát vlastní verze s odlišnými mazlíčky.

**Nejbližší pokus** · Při práci se dvěma klienty nejprve ověř dnešní oddělení vlastnictví v T3. Pro nový návrh pak zkus [[Zkouška společného světa#S1 Setkání|jedno společné molo]] a [[Zkouška společného světa#S2 Odpověď|jednu odpověď ve dvou]]. Zjisti, jestli si hráči sami chtějí vyměnit role. Úplná sbírka může počkat na výsledek. Aktuální kontrola původní verze pokračuje níže.

## Podle čeho hru ladit

**Hráč si má pamatovat, koho si dal k mostu a proč.** Při práci na konkrétní části si přečti odpovídající poznámku níže. Na konci popiš, co hráč uvidí, jakou volbu získal a jak ji ověříš. Rozdělané testy dokonči podle části **Teď**. Návrhy níže jsou k vyzkoušení, schválený rozsah určuje [[Hra]].

| Když pracuješ na… | Co si přečíst a zkusit |
|---|---|
| Celkovém směru | [[Zážitek ze hry]] · Proč má hráč chodit za svými mazlíčky a jak vyzkoušet přivítání u plotu. |
| Stavbě, líhnutí a nápovědě | [[První výběh]] · První minuta, návrat z mapy, dvě vejce a situace bez volného domova. |
| Kameře, mapě a modelech | [[Řeč ostrovů]] · Rozdílné obrysy ostrovů, siluety tvorů, projevy chování a zvuk. |
| Farmě a věži | [[Tempo a souboje]] · Proč jedna sklizeň nestačí k růstu a jak první volba vejce změní obtížnost. |
| Ověření kvality | [[Zkouška s hráčem]] · Krátká zkouška bez vysvětlování, rozhodnutí o jedné úpravě a opakování. |

## Teď

**Přestavba podle zadání autora z 20. 12. (Claude a tři pomocné relace)** · **V cloudu jako verze místa 16** (commit dae3e40: opravy textů, cedule schované při souboji, [[Deník]] 13:30; od verze 15, commit cc84c10: vizuální kontrola světa T26, louka `Controllers/Louka.luau`, nové polohy překážek, mezera u darovaných staveb, [[Deník]] 12:45; od verze 14, commit d16985f: krmení ve výběhu, dorůstání jako okamžik a průlet po odemčení ostrova T25, `Controllers/Krmeni.luau`, `Controllers/NovyOstrov.luau`, `client/Sceny.luau`, [[Deník]] 12:00; od verze 13, commit 93e5fcf, opravená scéna líhnutí T24, zvuky souboje a tři opravy z kontroly serveru, [[Deník]] 10:45 a 11:00; od verze 12, commit 97fb515, je tam navíc souboj viditelný v aréně `Controllers/Zapas.luau`, růst staveb `Controllers/Vystavba.luau`, scéna líhnutí `Controllers/Lihnuti.luau`, okna na telefonu přes místo dlaždic, řetěz nápověd pro celou novou hru a čísla Berries 25, Melon 150, Pumpkin 700 jídla, aréna 300 zlata; [[Deník]] 10:05) je všechno ze zadání včetně větších ostrovů (měřítko 1,2, `Obrys.MERITKO`, profil se značkou `svet = 2`, starý se při načtení jednou přepočítá; [[Testy]] T21): stará kamenná věž s oknem Nests (`shared/Hrad.luau`, `Controllers/Hnizda.luau`), farmy jako domečky se třemi úrovněmi (`Uroda.domek`, `Config.FARMA`), Blossom a Frost zarostlé vlastními překážkami (`Prekazky.luau`), aréna jako kupovaná stavba, bez které se nebojuje (`shared/Arena.luau`, `Controllers/ArenaVyzva.luau`), zavalené mosty místo koupě ostrova tlačítkem (`shared/Mosty.luau`, `Systems/Uklid.luau`), chovna s čekáním a šancemi podle vzácnosti (`shared/Chovna.luau`, `shared/Krizeni.luau`, `Controllers/ChovnaVyzva.luau`), nová vejce (`shared/Vajicko.luau`) a fáze mazlíčka Baby/Junior/Adult (`Druhy.faze`, `StudsPets.create(..., faze)`). Profil má nová pole `arena`, `arenaZdarma`, `chovna`, `chovnaZdarma`, `krizeni`, `mosty` a `zahony[i].uroven`; starý profil dostane arénu a chovnu zdarma a hotové mosty k ostrovům, které už má. Všechno prošlo v Play s jedním klientem na PC, okno Nests, Collection a Breed i na simulovaném iPhonu ([[Deník]] 08:10 až 09:00, [[Testy]] T11, T16 až T20). Čísla určuje Claude, autor je řešit nechce. **Rozpracované u pomocných relací:** devět oprav z druhého průchodu nového hráče (rady, místo arény a chovny s volnými dveřmi, podpis modelu farmy; [[Deník]] 13:15), přístav po přestavbě s kontrolou `Nakupy`, `Pisen`, `Pristav`, `Vlajky` (T27), štítek bojovníka na telefonu a podklady pro stránku hry (`docs/Vydání.md`). **První další krok:** po jejich hlášení projít snímek pracovní složky v Play, commitnout a uložit verzi 17; potom skutečný telefon, uložení na testovacím účtu a zámek relace při ukládání ([[Plán]], Vydání).

**0.32.0 · Vzhled světa (Claude a tři pomocné relace, 20. 12.)** · Autor: čísla neřešit a určovat je sám, teď dělat vizuální stránku. Ceny parcel `Config.ZONY.CENY` a odměna 5 zlata za překážku proto platí jako rozhodnuté. Nové: světlo a obloha (`server/Systems/Nebe.luau`), dlážděná cesta, lucerny a květiny (`shared/Ozdoby.luau`, volá `Svet.postavitOstrov` a `Krajina.ostrov`), točící se nářadí nad překážkou a hvězdičky po úklidu (`client/Controllers/Znacky.luau`, štítek `Prekazky.STITEK`), konfety po koupi parcely (`Uklid.luau`), habitaty s kulisou podle živlu (`Krajina.ozdobyHabitatu`), záhon s řádky a čtyřmi fázemi růstu (`shared/Uroda.luau`), motýli, racci a rybka (`Controllers/Zivot.luau`), pohyb ozdob (`Controllers/Pohyby.luau`), tři druhy stromů, palmy a mušle (`Svet.luau`), majáky, plachetnice, skály a bóje na moři (`server/Systems/Kulisy.luau`). Dále efekty událostí (`Controllers/Efekty.luau`), vejce (`Vejce.luau`), mince, praporky a prach (`Drobnosti.luau`), molo a vítací brána (`shared/Prijezd.luau`), dominanty Blossomu a Frostu (`shared/Dominanty.luau`) s počasím (`Controllers/Pocasi.luau`) a plochy pro prst v Hud a Build. **V Play s jedním klientem na PC prošel [[Testy#T15 Vzhled světa|T15]]** kromě dotyku na telefonu a růstu plodin v čase ([[Deník]], záznamy 07:20 a 07:45). Cloudová hra má kód 0.32.0 včetně oprav dotyku a křížení uložený jako verze místa 8 ([[Deník]] 08:05), zveřejnění dělá autor. Téhož dne prošel i růst plodin v čase a **[[Testy#T14 Parcely, nářadí a ploty|T14]] a [[Testy#T3 Souostroví|T3]] se dvěma klienty** na místním serveru (spouští se přes `StudioTestService:ExecuteMultiplayerTestAsync(2, "x")` z datamodelu Edit, viz [[Deník]] 07:20). **První další krok:** T15 krok 18 na simulovaném iPhonu 16, potom skutečný telefon a uložení na testovacím účtu.

**0.31.0 · Parcely, nářadí a hrad na kraji (Claude, 20. 12.)** · [Čistý začátek](../builds/Element-Isles-0.31.0-20261220-060049/LocalTest.rbxl) bez ukládání a passů. Od sestavení 054952 je trávník za hradem volný a první habitat jde postavit bez úklidu, řady parcel na Farmlandu začínají na Z −4, 15 a 34. Hrad stojí u člunu jako brána, start je malá parcela vpravo za ním, zbytek ostrova je 7 parcel s provazem a praporky. Parcelu hráč koupí u cedule klávesou E, překážky odklízí držením E krumpáčem, sekerou nebo lopatou. Pravidla jsou v `shared/Zony.luau` (8 parcel na ostrov, převod starých tří pruhů), vzhled v `shared/Ploty.luau` a `shared/Prekazky.luau`, práce s nářadím v `client/Controllers/Naradi.luau`, server v `server/Systems/Uklid.luau`. V Play s jedním klientem na PC prošel start, koupě, úklid, gem a převod starého profilu ([[Deník]]). Dotyk na simulovaném iPhonu 16 a nezávislý průchod prvních minut prošly na starších sestaveních téhož dne ([[Deník]]). **Zbývá** [[Testy#T14 Parcely, nářadí a ploty|T14]] se dvěma klienty, dotyk znovu na 054952 a skutečný telefon. **Čeká na autora:** jestli má kopání stát zlato (teď dává 5) a ceny parcel v `Config.ZONY.CENY`. Nálezy k oknům a kameře, které patří do souborů Codexu, jsou ve [[Spolupráce do vydání|vzkazu z 05:55]]. Starší odstavce níže popisují hrad uprostřed ostrova a tři zóny, to už neplatí.

**Obrázkové menu · 20. 12. (Codex)** · [Přehled 22 ikon](UI.png) a novější sestavení 0.30.0 s UI pro [ukázku](../builds/Element-Isles-0.30.0-20261220-034232/StudsShowcase.rbxl) i [čistý začátek](../builds/Element-Isles-0.30.0-20261220-034232/LocalTest.rbxl). V Play začni podle [[Testy#T7 Před vydáním|T7]] u Castle s hotovým vejcem a pak zkus projít první minuty jen podle obrázků v nápovědě. Zdroj, výpočet a Rojo prošly. Play na PC a dotyk zůstávají otevřené.

**0.30.0 · Mazlíčci, výběhy a hrad (Codex, 20. 12.)** · [Ukázka pro Studio](../builds/Element-Isles-0.30.0-20261220-032418/StudsShowcase.rbxl) má po spuštění Play ukázat všech deset druhů, Cindraka ve dvou velikostech a tři hnízda. [Čistý začátek](../builds/Element-Isles-0.30.0-20261220-032418/LocalTest.rbxl) je ve stejné složce. Obě kopie jsou bez ukládání a passů. Herní modely v `shared/StudsPets.luau` mají vlastní [náhled z Blenderu](Studs-pets.png). Výběhy mají strany 18, 22 a 26 studů, starší stísněné domovy zůstávají na místě. Rojo a výpočet geometrie prošly. **Začni v Play** podle [[Testy#T13 Měřítko postavy a hrad|T13]], včetně chůze pod hradem a návratu starého profilu. Původní galerie TideKit níže ukazuje starší návrhy.

**Výtvarná sada** · [[Modely pro Studio|Galerie 63 modelů a snímky ze hry]]. Claude ověřil 36 mazlíčků a sólo melodii v Play na PC. V kódu jsou po tomto testu také čtyři domovy, menší štítky a pozdrav při příchodu. Zkontroluj je při příštím Play. Pro další testy používej dočasný profil, uložení ověř na odděleném testovacím účtu.

**Stav 0.29.0 (Claude, 19. 12.)** · Mazlíčci bydlí v **habitatech podle živlu** (2 místa, vylepšením 3 a 4, habitat při tom roste z 12 na 16 a 20 studů) a procházejí se v nich. Habitaty a záhony staví hráč **volně** v Build s náhledem půdorysu, pravidla jsou v `shared/Stavby.luau`, tvar ostrova v `shared/Obrys.luau`. Nepořádek blokuje jen své místo, takže se staví od první minuty. Nad plným habitatem je mince. Profil má `habitaty`, `zahony` a u mazlíčka `domov`, staré `pozemky` a `zahonu` se převádějí při načtení. V Play ze sestaveného souboru prošel [[Testy#T12 Habitaty a volná stavba|T12]] s jedním klientem na PC. Zbývá dotyk, dva klienti, uložení na testovacím účtu. **Čeká na autora:** Air nebo Grass jako čtvrtý živel, ceny v `Config.HABITATY`, přepočet tempa po změně stropu pokladny.

**Stav 0.28.0 (Claude, 19. 12.)** · Hrad líhně stojí na Farmlandu od začátku a vejce se líhnou v čapích hnízdech nahoře (`shared/Hrad.luau`). Hnízda jsou až tři: další za gemy (`data.hrad`) nebo za pass Extra Nest. Rychlost líhnutí má tři úrovně za gemy (`data.hnizdo`). Gemy jsou nová vzácná měna (`data.gemy`, zdroje v `Config.GEMY`), okno **Castle** je v `Hud.luau`, nákup za Robuxy v `server/Systems/Nakupy.luau`. V Play ze sestaveného souboru prošel [[Testy#T11 Hrad, hnízda a gemy|T11]] s jedním klientem kromě Robuxů. **Čeká na autora:** vytvořit developer produkty pro balíčky gemů a doplnit id do `Config.GEMY.BALICKY`, potvrdit ceny v gemech. **Další z téhož zadání:** habitaty podle živlu s mincí nad plným habitatem, volné umístění staveb, nepravidelný větší ostrov.

**Stav 0.27.0 (Claude, 19. 12.)** · Nový hráč si u břehu vezme první vejce zdarma, nese ho v rukou a donese do líhně, která je hrad (`server/Systems/Start.luau`, `shared/Hrad.luau`, pole `startHotov` a `nese`). V Play ze sestaveného souboru prošel [[Testy#T10 První vejce a hrad|T10]] s jedním klientem. Zbývá dotyk a uložení na testovacím účtu. **Další zadání autora téhož dne:** habitaty podle živlu pro více mazlíčků s mincí nad plným habitatem, čapí hnízdo na hradě s vylepšeními za gemy a Robuxy, nepravidelný větší ostrov s hradem od začátku a volným umístěním staveb.

**Stav 0.26.0 (Claude, 19. 12.)** · Autor potvrdil návrh budov. Líheň a záhony farmy si hráč staví v **Build** po úklidu první zóny (`server/Systems/Budovy.luau`, ceny v `Config.BUDOVY`, zpráva `Budova`). Profil má nová pole `lihenStoji` a `zahonu`, starý profil má všechno postavené. V Play na PC prošel [[Testy#T9 Budovy na Farmlandu|T9]] s jedním klientem. Zbývá dotyk, uložení na testovacím účtu a zkouška s člověkem. Jedna žádost o záhon při automatickém běhu neprošla a nepodařilo se ji zopakovat.

**Stav 0.25.0 (Claude, 19. 12.)** · Autor zadal **Farmland se zónami nepořádku** a **volnou kameru**. Pravidla zón jsou v `shared/Zony.luau`, úklid a koupě v `server/Systems/Uklid.luau`, ceny v `Config.ZONY`. Profil má nové pole `zony`, starý profil má všechno uklizené. V Play na PC prošel [[Testy#T8 Farmland, úklid a volná kamera|T8]] s jedním klientem. Zbývá úklid hostem ve dvou klientech, dotyk a rozhodnutí autora, které budovy má hráč stavět. Výchozí pohled na pevnou kameru shora už neplatí, snímky a poznámky o „herní kameře“ ber jako starší stav.

**Stav 0.24.0 (Claude, 19. 12.)** · Autor zadal **studs styl**. Svět (ostrovy, molo, výběhy, mosty, záhony, stromy) je z plastu s výstupky přes `shared/Studs.luau`. Nové díly světa stav přes `Studs.dil` nebo `Studs.kruh`, výstupky jsou jen na kvádrech. Oblé sady Codexu zůstaly. V Play prošel start, melodie, vlajka a přesun výběhu po opravách z kontroly zabezpečení. Zbývá pohled autora, telefon a dva klienti.

**Stav 0.23.0 (Claude, 19. 12.)** · V Play na PC prošly domovy, pozdrav u plotu, okno Sails (vzor na vlajku a cíl), zvuky podle činností a značky výhody v okně Battle. Výpočet tempa a tabulka proti bossovi jsou v [[Tempo a souboje]]. Zbývá poslech zvuků člověkem, dva klienti, dotyk, průchod od úrovně 1 vlastním hraním a nákupní okno bez passu.

**Dokončit ověření verze 0.21.0.** Stavba, líhnutí na zvolené místo, návrat se starým profilem, tři passy, ochrana zlata na čistém profilu, odemčení ostrovů, mosty a celá věž včetně bosse prošly 19. 12. přes Play ve Studiu (viz [[Deník]]). Zbývá dotyk, druhý hráč a průchod od úrovně 1 vlastním hraním. Zkušební profil se ve Studiu nastavuje přes `ServerStorage.Test` (popis v `server/Systems/Test.luau`) a neukládá se. Autor chce stavět z nadhledu a chodit po ostrovech vlastní Roblox postavou. První ostrov je odemčený. Další mají jiný vzhled a přidávají pouze místo. Mazlíčky vymyslí později. Rozhodnutí a pracovní hodnoty jsou oddělené v [[Hra#Rozhodnutí autora o ostrovech|zadání]].

1. Na čistém testovacím profilu vyzkoušej zbytek [[Testy#T1 Stavba|T1]] a [[Testy#T2 Vejce|T2]]: ochranu zlata na farmě, zrušení volby místa a dotykové ovládání.
2. Ověř [[Testy#T3 Souostroví|mosty a přesun]] a [[Testy#T5 Návrat do hry|uložení rozložení]]. Zapiš datum, verzi a konkrétní výsledek do [[Deník|deníku]].
3. Pokud Play není dostupné, ponech testy otevřené. Před další prací zkontroluj souběžné změny ve stejných souborech. Druhá líheň je hotová: každé kupované vejce potřebuje volnou líheň a vlastní volný výběh (`Tvorove.muzeVejce`).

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
| Ostrov a příjem | `server/Systems/Ostrovy/`, `Tvorove.luau` vejce, výdělek, krmení a křížení, `Farma.luau` plodiny |
| Stavba | `client/Stavba.luau` kamera, náhled půdorysu a karta stavby, `shared/Stavby.luau` pravidla umístění a velikosti, `shared/Obrys.luau` tvar ostrova, `server/Systems/Budovy.luau` stavba, přesun a vylepšení, `shared/Krajina.luau` vzhled, `client/Controllers/Prochazka.luau` procházení mazlíčků. Profil má `habitaty` (id, živel, úroveň, ostrov, x, z, zlato) a `zahony`. `shared/Pozemky.luau` zůstává kvůli převodu starých profilů a polohám ostrovů. |
| Profil | `server/Systems/Data.luau` vytváří a opravuje profil v `Hraci_v1`. Nové údaje patří do typu, výchozího profilu i načítání. Po změně označ profil přes `Data.zmeneno`. |
| Věž a passy | `server/Systems/Souboje.luau` tahy a odměny, `Passy.luau` vlastnictví |
| Obrazovky | `client/Controllers/Hud.luau` zobrazuje stav. Události jsou v `shared/Sit.luau`, anglické zprávy v `shared/Texty.luau`. |

**Vejce přiděluje jedno místo.** Nákup, křížení i odměna z věže volají `Tvorove.datVejce`, které vybere první volné hnízdo (`data.lihen`, `lihen2`, `lihen3` přes `Data.hnizdo`) a spočítá čas líhnutí. Odměně z věže stačí i místo, kde se výběh dá teprve postavit. Vejce uložené v `lihen2` zůstává a jde vylíhnout, i když se vlastnictví passu zrovna nepodaří ověřit.

## Předání další relaci

[[Hra]] určuje rozsah. [[Plán]] eviduje dokončené milníky. V této poznámce měň rozpracovaný úkol a pořadí podle zjištění. Do [[Deník|deníku]] připoj jeden stručný záznam o ověření, zbývající překážce a dalším kroku. Když se poznámky rozcházejí s kódem, zkontroluj dotčené soubory a rozdíl zapiš.
