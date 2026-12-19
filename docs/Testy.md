# Testy hry

Zpět na [[Mozek]] · [[Plán]] · [[Deník]]

Zapiš verzi z Output, zařízení a výsledek každého scénáře do deníku. Ověření starší verze ponech u data, kdy proběhlo. Zkoušky s upraveným zlatem a stavem profilu prováděj na oddělených testovacích datech.

## T1 Stavba

- [ ] V Play na novém profilu se objeví vlastní postava na Meadow. Kamera sleduje chůzi shora. V **Build** jsou vidět místa **+**. Blossom a Frost lze prohlédnout, stavět lze pouze na Meadow.
- [ ] Klepni na dva různé pozemky. Vzniknou dva výběhy zdarma, oba zůstanou po **Back** i po obnovení postavy. Vyzkoušej myš i dotyk. Avatar projde mezi výběhy a dojde k farmě.
- [ ] Přesuň prázdný výběh na **+**. Na původním místě zůstane tráva. Zrušení výběru nic nezmění.

## T2 Vejce

- [ ] Na profilu bez vejce i mazlíčka zkus před prvním nákupem zasadit dva melouny. Ze 100 zlatých zbude 60, druhou platbu server odmítne. Bez výběhu nepůjde koupit vejce.
- [ ] Postav výběh, v **Shop** kup vejce za 50, po 15 sekundách bez passu klikni **Hatch! → Place**. Objeví se právě jeden mazlíček na zvoleném místě. Ověř **Collect** a růst příjmu.
- [ ] Vyzkoušej zrušení volby místa. Vejce musí zůstat připravené. Při křížení nesmí zmizet rodiče ani vzniknout platba bez volného výběhu.

## T3 Souostroví

- [x] Na testovacím profilu s mazlíčkem a 2 500 zlatými nejdřív zkus Frost. Musí zůstat zamčený. Odemkni Blossom, potom Frost. Zůstatky po nákupu mají být 2 000 a 0. Dvojklik nesmí strhnout cenu dvakrát.
  - 19. 12., 0.21.0, Play ve Studiu, zkušební profil, požadavky poslané přímo serveru: Frost napřed → 2 500 beze změny, dvojitý požadavek na Blossom → 2 000, Frost → 0. Tlačítka v Build jsem pro tento krok neklikal.
- [ ] Přejdi po obou mostech s postavou. *(19. 12.: postava došla po středu obou mostů z domovského ostrova až na Frost, výška se cestou nezměnila. Přesun mazlíčka z místa 6 na místo 30 zachoval ID a původní místo zůstalo volným výběhem. Zbývá totéž naklikat v Build.)* V **Build** klikni na obsazený výběh, přepni na jiný ostrov a klikni na **+**. Mazlíček má stejné ID, úroveň i příjem. Původní místo se uvolní.
- [ ] Při plných 36 místech zkus koupit a křížit. Zlato se nesmí odečíst. Ve dvou klientech ověř, že stavba jednoho hráče nezmění pozemky druhého.

## T4 Věž

- [ ] Projdi pět pater a poté zbytek věže bez passů. Ověř prohru, odměny, obsazenou líheň a první vítězství nad bossem.
  - 19. 12., Play ve Studiu, zkušební profil s Dunerake na úrovni 10: patra 1–10 vyhraná (jedna prohra na 9.), odměny 60 až 600, vejce po 3. a 6. patře, po 9. už ne (obě líhně plné). Boss padl na 5. pokus (+1 500), opakovaná výhra dala 375. Zbývá průchod od úrovně 1 vlastním hraním a bez passů.
- [x] Zkontroluj obtížnost. *(19. 12.: boss má násobek životů 1,3, tedy 427 HP. Simulace 20 000 soubojů na druha: Dunerake 67 %, Bloomtail 65 %, Frostnip a Voltail 48 %, na úrovni 9 nejvýš 28 %. První patro má násobek 0,5, aby ho vyhrál každý základní mazlíček na úrovni 1.)* Pro původní hodnoty má Magmaw na konci 658 HP. Výpočet pro úroveň 10, vždy silnější útok hráče, soupeřovy útoky 50/50 a rozptyl 0,9–1,1 dává nejvyšší šanci Dunerake asi 0,046 % na pokus. Pro porovnání vyzkoušej na testovací kopii násobek HP 1,3 místo 2. Výsledek výpočtu ověř hraním.

## T5 Návrat do hry

- [ ] V soukromé testovací hře zaznamenej pozemky, ostrovy, mazlíčky, zlato, vejce, úrodu a patro. Odeber se ze hry, vrať se, srovnej stav a ověř offline příjem. Opakuj s vypnutím celého serveru.
- [ ] Na kopii starého profilu bez pole `pozemky` zkontroluj, že každý mazlíček dostal jeden domov. Profil s vejcem a 40 zlatými si zachová obojí. Profil bez vejce, mazlíčka a příjmu s 20 zlatými dostane rezervu do 50. Další načtení částku nezvýší.

## T6 Passy

- [ ] Ověř zrychlení líhnutí a dvojnásobek úrody s passem i bez něj. Ověř dvě souběžná vejce, poslední volné místo, přesun a návrat do hry. Použij testovací režim bez skutečného utrácení.
  - 19. 12., 0.21.0, Studio Play, účet autora (vlastní všechny tři passy): líhnutí 8 s místo 15, sklizeň 30 místo 15, dvě vejce souběžně, druhé vejce nešlo koupit bez druhého volného výběhu, vejce z druhé líhně se vylíhlo na zvolené místo, po Stop → Play zůstalo vejce v první líhni i oba mazlíčci. Zbývá: hráč bez passu, nákupní okno, poslední volné místo.

## T8 Farmland, úklid a volná kamera

- [x] Nový profil začne se zónami `63, −1, −1`: první zóna je jeho a neuklizená, další dvě jsou na prodej. Rada říká, ať uklidí. Starý profil bez pole `zony` má všechny zóny uklizené.
  - 19. 12., 0.25.0, Play ve Studiu, zkušební profil bez passů: skutečný profil autora se načetl jako `0, 0, 0`, nový jako `63, −1, −1`. Poškozené hodnoty se opravily (zóna s výběhem je vždy uklizená, zóna koupeného ostrova nemůže být zamčená).
- [x] Stavba v neuklizené zóně, přesun do ní, úklid z dálky, úklid nekoupené zóny, koupě zóny mimo pořadí a koupě bez zlata nic nezmění.
  - 19. 12.: všech šest pokusů server odmítl, zlato i zóny zůstaly. Zprávy šly z klienta, úklid přes zkušební příkaz se stejnou kontrolou vzdálenosti jako kliknutí.
- [x] Kliknutí myší na kus nepořádku z blízka ho uklidí a přidá 5 zlatých. Po šestém kusu jde v zóně stavět.
  - 19. 12.: skutečné kliknutí myší uklidilo sud (63 → 59, zlato 100 → 105). Zbylých pět kusů přes zkušební příkaz: zóna 0, zlato 130, potom se na místě 1 postavil výběh.
- [x] V **Build** je u zóny na prodej tlačítko s cenou. Dvojklik strhne cenu jednou.
  - 19. 12.: skutečný dvojklik na „Buy this land · 150 gold“ při 400 zlatých → 250, zóna 2 = 63, tlačítko se změnilo na „Messy land · clear 6 more“. Snímek `docs/Studio-farmland-build.jpg`.
- [x] Odemčení Blossom přidá tři koupené, neuklizené zóny. *(19. 12.: `0, −1, −1, 63, 63, 63`, úklid kusu na Blossom dal +5.)*
- [ ] Kamera při chůzi jde otáčet a přibližovat myší i dotykem. Po zavření **Build** se vrátí do rukou hráče. *(19. 12.: na PC se přepnula na volnou a po Build zpět. Otáčení myší a dotyk nikdo nezkoušel.)*
- [ ] **Dva klienti:** host připluje přes molo, uklidí kus na cizím ostrově, oba dostanou 5 zlatých a nad místem se ukáže „<jméno> helped!“. Host nesmí koupit cizí zónu ani stavět. *(Jen čtení kódu, jeden klient to neumí vyvolat.)*
- [ ] Dotyk: klepnutí na kus nepořádku na telefonu (kolem každého kusu je neviditelný kvádr 8 × 6 × 8, aby se dal trefit).

## T9 Budovy na Farmlandu

- [x] Nový profil nemá líheň ani záhony. Dokud není první zóna uklizená, není na ostrově žádné staveniště. Po úklidu se ukáže místo pro líheň a pro první záhon. Starý profil má líheň i čtyři záhony.
  - 19. 12., 0.26.0, Play ve Studiu, zkušební profil bez passů: skutečný profil autora `lihenStoji true, zahonu 4`, nový `false, 0`. Před úklidem 0 stavenišť, po úklidu 2.
- [x] Bez líhně nejde koupit vejce a bez záhonu nejde sázet. Zlato se nezmění.
  - 19. 12.: `KoupitVejce` i `Zasadit` z klienta nechaly 130 zlatých. Rada říká „Now open Build and build your Hatchery. It is free!“.
- [x] V **Build** jsou na Farmlandu tlačítka **Build Hatchery · Free** a **Farm plot · cena**. Kliknutí postaví budovu, dvojklik nepostaví dva záhony zdarma.
  - 19. 12.: skutečné kliknutí myší postavilo líheň, skutečný dvojklik na záhon postavil jeden (zlato 130 beze změny, druhý stojí 40). Ve světě přibyla líheň a jeden záhon, staveniště se posunulo na další místo. Snímek `docs/Studio-farmland-buildings.jpg`.
- [x] Ceny záhonů 0, 40, 120, 300 strhává server. Hráč bez mazlíčka a bez vejce si musí nechat zlato na první vejce.
  - 19. 12.: druhý záhon při 85 zlatých bez vejce server odmítl (zbylo by 45), po koupi vejce při 35 odmítl pro nedostatek, při 50 s vejcem prošel (zbylo 10). Třetí za 120 při 10 neprošel. Líheň podruhé, neznámá budova a sadba na nepostavený záhon nic nezměnily.
  - Při jednom ze tří automatických běhů neprošla první žádost o záhon zdarma, další prošla. Stejné pořadí kroků se záznamem zpráv na serveru už chybu nezopakovalo. **Příčinu neznám.**
- [x] Okno **Farm** ukazuje u nepostaveného záhonu „Not built yet. Open Build.“ bez tlačítka. *(19. 12.: snímek okna s jedním záhonem a třemi nepostavenými.)*
- [ ] Nový hráč projde bez vysvětlení: úklid, výběh, líheň, vejce, záhon, sadba. Zapiš, kde zaváhal. *(Rady na každý krok jsou v kódu, člověk to nezkoušel.)*
- [ ] Dotyk: tlačítka budov v Build na telefonu (nejmenší šířka 96 px).
- [ ] Profil uložený s jedním záhonem se po návratu načte s jedním záhonem. *(Zkušební profil se neukládá, ověř na odděleném testovacím účtu.)*

## T10 První vejce a hrad

- [x] Nový profil má `startHotov false`. U břehu stojí dva stojany s vejcem a rada říká, ať si hráč jedno vezme. Starý profil stojany nemá.
  - 19. 12., 0.27.0, Play ve Studiu ze sestaveného souboru, čistý profil: dva stojany, skutečná klávesa E u vodního vejce → `nese vodni`, stojany zmizely, zlato 100 beze změny.
- [x] Postava nese vejce oběma rukama i po respawnu a po přenesení jinam.
  - 19. 12.: model `CarriedEgg` a dvě `IKControl` byly na postavě po šesti přenesení i po respawnu. Postava R15. Snímek `docs/Studio-start-carry.jpg`.
- [x] Po úklidu a stavbě hradu stačí dojít k bráně. Vejce se objeví nahoře, střechy změní barvu, krystaly se rozsvěcí a po čase zazáří majáky.
  - 19. 12.: skutečné kliknutí na **Build Hatchery · Free**, chůze k bráně → `lihen vodni`, `startHotov true`, ruce prázdné. Hatch! a Place vylíhly Puddlefina, hrad zůstal prázdný s červenými střechami. Snímek `docs/Studio-castle-ready.jpg`.
- [x] Hráč s vejcem zdarma nemusí držet rezervu 50 zlatých. Při plné líhni vejce v rukou zůstane a položí se samo, jakmile se líheň uvolní.
  - 19. 12., bez passů: dva záhony a dva melouny až na 10 zlatých. S ohnivým vejcem v hradě zůstalo vodní v rukou (rada „The Hatchery is busy…“), po vylíhnutí Cindraka se položilo.
- [x] Hrad nezasahuje do výběhů. *(19. 12.: půdorys 8 × 8 mezi výběhy 2 a 3, snímek `docs/Studio-castle-top.jpg`.)*
- [ ] Dotyk: výzva **Take** na telefonu.
- [ ] Profil uložený s vejcem v náručí ho po návratu má znovu v rukou. *(Soubor bez ukládání, ověř na odděleném testovacím účtu.)*

## T11 Hrad, hnízda a gemy

Od 0.28.0. Hrad stojí od začátku, vejce se líhnou v hnízdech nahoře, vylepšení se platí gemy.

1. **Nový hráč:** hrad stojí uprostřed Farmlandu, i když je první zóna neuklizená. V Build není tlačítko na stavbu líhně. Vlevo nahoře je počet gemů 0.
2. **První vejce:** vezmi vejce ze stojanu a dojdi k hradu z kterékoli strany. Vejce se objeví ve velkém hnízdě na věži, kameny v okraji se postupně rozsvítí, hotové svítí zlatě.
3. **Okno Castle bez gemů:** hnízdo 1 ukazuje vejce, hnízda 2 a 3 jsou **Locked**, obě tlačítka **Upgrade** jsou šedá. Zpráva `Vylepsit` bez gemů nic nezmění.
4. **Vylepšení:** s 15 gemy kup **More nests** (10) a **Faster nests** (5). Na přední věžičce přibude malé hnízdo, další vejce se líhne za 85 % času. Gemy klesnou na 0.
5. **Dvě vejce naráz:** se dvěma volnými domovy kup dvě vejce, každé jde do svého hnízda a každé se líhne zvlášť. Třetí vejce nejde koupit.
6. **Zdroje gemů:** celá uklizená zóna +1, první vylíhnutí nového druhu +1, poprvé poražené patro +1, boss +5. Opakované patro nic.
7. **Starý profil:** hráč s vejcem v `lihen2` bez passu ho po návratu vidí v druhém hnízdě a vylíhne ho. Hráč s passem Extra Nest má dvě hnízda bez gemů.
8. **Robuxy:** po doplnění id developer produktů do `Config.GEMY.BALICKY` se v okně Castle ukážou balíčky s cenou. Nákup připíše gemy jednou, i když Roblox pošle účtenku znovu. Zkoušet jen se souhlasem autora.

## T12 Habitaty a volná stavba

Od 0.29.0. Mazlíčci bydlí v habitatech podle živlu, stavby kromě hradu staví hráč volně.

1. **Nový hráč:** ostrov má nepravidelný břeh, most i člun navazují. Bez úklidu jde v Build postavit první habitat a první záhon, obojí zdarma. Bez mazlíčka jde postavit jen habitat živlu vejce, které hráč má.
2. **Náhled:** po výběru stavby je na ostrově půdorys. Klepnutí ho přesune. Přes nepořádek, u břehu, na cestě k hradu, v nekoupené zóně a přes jinou stavbu je červený a řádek řekne důvod. **Build here** je šedé.
3. **Líhnutí:** Castle → Hatch! ukáže **Place** jen nad habitaty správného živlu s volným místem. Bez takového habitatu nabídka zvýrazní habitat, který je potřeba postavit.
4. **Růst:** habitat má 2 místa (12 × 12), po vylepšení 3 (16 × 16) a 4 (20 × 20). Když se větší na místo nevejde, tlačítko říká **No room to grow here** a server vylepšení odmítne. Po přesunu jde vylepšit.
5. **Karta:** klepnutí na habitat ukáže jméno, hvězdy, počet mazlíčků, výdělek za minutu a pokladnu, která se plní. **Move** ho přesune, tlačítko se jménem mazlíčka ho nabídne do jiného habitatu stejného živlu.
6. **Procházení:** mazlíčci chodí po habitatu, nevycházejí ven a nestojí v sobě. Když hráč přijde k plotu, zastaví se.
7. **Mince:** nad habitatem s plnou pokladnou svítí mince. Kliknutí majitele vybere jen ten habitat. Collect vybere všechny. Host na minci kliknout může, ale nic se nestane.
8. **Vejce a kapacita:** vejce jde koupit jen tehdy, když má volné hnízdo a volné místo v habitatu svého živlu, které nečeká na jiné vejce.
9. **Starý profil:** hráč s pevnými výběhy najde na stejných místech habitaty první úrovně se svými mazlíčky a záhony na starých místech. Zlato, které čekalo, vybere tlačítkem Collect.
10. **Dotyk:** klepnutí prstem na ostrov přesune půdorys, klepnutí na minci ji vybere.

## T7 Před vydáním

- [ ] Nový hráč bez nápovědy od autora postaví domov, vylíhne mazlíčka, sklidí jídlo a najde souboj. Zapiš první místo, kde zaváhal.
- [ ] Ověř název, ikonu, náhledy, anglické texty a server pro osm hráčů. O zveřejnění rozhoduje autor.
