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

> Od 0.44.1 platí kroky s gemy (1, 3, 4) až po otevření jeskyně. Do té doby gemy nejsou vidět a druhé hnízdo stojí 500 zlata, viz [[#T68 Castle by the Sea (0.44.1)|T68]], část Gemy až s jeskyní.

1. **Nový hráč:** hrad stojí uprostřed Farmlandu, i když je první zóna neuklizená. V Build není tlačítko na stavbu líhně. Vlevo nahoře je počet gemů 0.
2. **První vejce:** vezmi vejce ze stojanu a dojdi k hradu z kterékoli strany. Vejce se objeví ve velkém hnízdě na věži, kameny v okraji se postupně rozsvítí, hotové svítí zlatě.
3. **Okno Nests bez gemů** (od 20. 12., dřív Castle): vlevo jsou tři karty hnízd s obrázkem. Velká karta **Nest 1** ukazuje vejce na hnízdě z větví na kamenné římse, jméno druhu, pruh se zbývajícím časem a šedé **Hatch!**. Malé karty **Nest 2** (**Locked**, `Unlock · 10 gems`) a **Nest 3** (**Unlock Nest 2 first**, `Unlock · 30 gems`) ukazují holou římsu se zámkem v rohu. Vpravo zůstala jen karta **Faster nests** a rada ke gemům. Všechna tlačítka jsou šedá a klepnutí na ně ani na pruh kolem nich neodešle zprávu `Vylepsit`.
4. **Vylepšení:** se 45 gemy klepni na **Unlock** u Nest 3 (nic, nejdřív Nest 2), potom u Nest 2 (−10) a u Nest 3 (−30) a na **Upgrade** u Faster nests (−5). Po každé koupi má karta prázdnou misku z větví, text **Empty. Buy an egg!** a zelené **Shop**, které otevře okno Shop. Na boční vížce věže přibude hnízdo, další vejce se líhne za 85 % času. Gemy klesnou na 0.
5. **Dvě vejce naráz:** se dvěma volnými domovy kup dvě vejce, každé jde do svého hnízda a každé se líhne zvlášť. Třetí vejce nejde koupit.
6. **Zdroje gemů:** celá uklizená zóna +1, první vylíhnutí nového druhu +1, poprvé poražené patro +1, boss +5. Opakované patro nic.
7. **Starý profil:** hráč s vejcem v `lihen2` bez passu ho po návratu vidí v druhém hnízdě a vylíhne ho. Hráč s passem Extra Nest má dvě hnízda bez gemů.
8. **Robuxy:** po doplnění id developer produktů do `Config.GEMY.BALICKY` se v okně Nests ukážou balíčky s cenou. Nákup připíše gemy jednou, i když Roblox pošle účtenku znovu. Zkoušet jen se souhlasem autora.
9. **Karty hnízd s vejci** (od 20. 12.): se třemi hnízdy a třemi různými vejci ukazuje každá karta vejce svého druhu (barva podle živlu) a jeho jméno. Vejce se v obrázku pomalu kolébá, posledních 10 s rychleji a s poskokem, hotové poskakuje, karta má zlatý okraj, pruh je plný s nápisem **Ready!** a **Hatch!** je zelené. **Hatch!** na kartě 2 otevře výběr habitatu a po potvrzení zmizí vejce z hnízda 2 (zpráva `Vylihnout` s hnízdem 2), ostatní hnízda zůstanou. Prázdné hlavní hnízdo píše **Empty nest · buy an egg in the Shop**. Karty a pravý sloupec se nepřekrývají na PC ani na telefonu.
10. **Výzva u věže** (od 20. 12.): před průjezdem vlastní věže se do 10 studů ukáže výzva **Nests / Hatchery**. Klávesa E nebo klepnutí otevře okno Nests. Nový hráč před prvním vejcem a hráč s vejcem v náručí ji nevidí. U věží na cizích ostrovech výzva není. Po koupi hnízda nebo po vylíhnutí (věž se staví znovu) je výzva zpět do půl sekundy.

## T12 Habitaty a volná stavba

Od 0.29.0. Mazlíčci bydlí v habitatech podle živlu, stavby kromě hradu staví hráč volně.

1. **Nový hráč:** ostrov má nepravidelný břeh, most i člun navazují. Bez úklidu jde v Build postavit první habitat a první záhon, obojí zdarma. Bez mazlíčka jde postavit jen habitat živlu vejce, které hráč má.
2. **Náhled:** po výběru stavby kamera sjede k místu a stavba stojí jako průhledný náhled na zelené desce (od 20. 12., [[#T30 Pokládání staveb zblízka a otáčení|T30]]). Klepnutí nebo tažení po ostrově ho přesune. Přes nepořádek, u břehu, na cestě k hradu, v nekoupené zóně, přes jinou stavbu a přes ruinu je deska červená, štítek u tlačítek řekne důvod a kulaté tlačítko ✓ (`IslandBuilder.Place`) je šedé.
3. **Líhnutí:** Castle → Hatch! ukáže **Place** jen nad habitaty správného živlu s volným místem. Bez takového habitatu nabídka zvýrazní habitat, který je potřeba postavit.
4. **Růst** · Od 0.30.0 má habitat 2 místa (18 × 18), po vylepšení 3 (22 × 22) a 4 (26 × 26). Verze 0.29.0 měla strany 12, 16 a 20. Když se větší na místo nevejde, tlačítko říká **No room to grow here** a server vylepšení odmítne. Po přesunu jde vylepšit.
5. **Karta:** klepnutí na habitat ukáže jméno, hvězdy, počet mazlíčků, výdělek za minutu a pokladnu, která se plní. **Move** ho přesune, tlačítko se jménem mazlíčka ho nabídne do jiného habitatu stejného živlu.
6. **Procházení:** mazlíčci chodí po habitatu, nevycházejí ven a nestojí v sobě. Když hráč přijde k plotu, zastaví se.
7. **Mince:** nad habitatem s plnou pokladnou svítí mince. Kliknutí majitele vybere jen ten habitat. Collect vybere všechny. Host na minci kliknout může, ale nic se nestane.
8. **Vejce a kapacita:** vejce jde koupit jen tehdy, když má volné hnízdo a volné místo v habitatu svého živlu, které nečeká na jiné vejce.
9. **Starý profil:** hráč s pevnými výběhy najde na stejných místech habitaty první úrovně se svými mazlíčky a záhony na starých místech. Zlato, které čekalo, vybere tlačítkem Collect.
10. **Dotyk:** klepnutí nebo tažení prstem po ostrově přesune náhled, klepnutí na minci ji vybere.

## T13 Měřítko postavy a hrad

- [ ] V `StudsShowcase.rbxl` spusť Play. Z místa příchodu je vidět průjezd i koruna hradu. Obejdi čtyři výběhy, najdi všech deset druhů. Ve Fire porovnej s postavou Cindraka na úrovních 1 a 10. Při odstěhování souseda se zbylí mazlíčci nezvětší.
- [ ] Sleduj zblízka mrkání, natočení hlavy, střídání tlapek, křídla a ocas. Přijdi zezadu, počkej po pozdravu, odejdi a vrať se. Zkontroluj návrat na podlahu, celé oči, čitelné štítky a plynulost na telefonu. Při oddálení se jemné pohyby zastaví.
- [ ] Na čistém profilu v `LocalTest.rbxl` prohlédni nový hrad. U stojanů zůstane vejce v ruce, při příchodu k bráně se přesune do hnízda. Projdi středem k mostu. Ověř krystaly, majáky, líhnutí ze všech tří hnízd a výhled na zadní část ostrova v Build.
- [ ] Zkus postavit u hradu a přes jeho zeď. Server musí překrytí odmítnout. Pro stavbu a obě vylepšení bez úklidu zkus střed výběhu na Farmlandu v místních souřadnicích X −20, Z −32. V testu používej dostatek zlata.
- [ ] Přes dočasný profil zkus dva sousední původní výběhy, výběh pod boční věží a volný samostatný výběh. Ověř, že mají stejná místa, obyvatele i zlato, že zvětšení nic nepřekryje a že přesun na volné místo použije nový rozměr. Skutečné uložení a návrat ověř na oddělené testovací hře.

## T7 Před vydáním

- [ ] V ukázce s mazlíčky otevři Castle podle žlutého vykřičníku. Porovnej vejce v Castle a Shop, zkus Hatch! a volbu domova. Po vylíhnutí posledního hotového vejce musí vykřičník zmizet. Stejně ověř Farm po sklizni.
- [ ] Na PC a dotykem projdi Collection a Battle až na konec a zpět. Jména a obrázky musí patřit stejnému druhu i po krmení. Zkus klepnout přímo na obrázek v Build a obrázek plodiny ve Farm. Po změně rozměrů ověř dostupnost zavření okna, spodní lišty a měn.

- [ ] Nový hráč bez nápovědy od autora postaví domov, vylíhne mazlíčka, sklidí jídlo a najde souboj. Zapiš první místo, kde zaváhal.
- [ ] Ověř název, ikonu, náhledy, anglické texty a server pro osm hráčů. O zveřejnění rozhoduje autor.

## T14 Parcely, nářadí a ploty

Od 0.31.0, zadání autora z 20. 12. Hrad stojí na kraji ostrova u člunu (`Config.HRAD.Z = −34`), start je malá parcela vpravo za ním a zbytek Farmlandu se kupuje po parcelách. Překážky hráč odklízí nářadím. Ceny jsou v `Config.ZONY.CENY` (při psaní 0, 50, 100, 150, 200, 250, 350, 450). Používej čistý dočasný profil, pro kroky 9 až 11 dva klienty.

1. **Příchod:** hráč se objeví u člunu, 53 studů od středu ostrova, čelem k bráně hradu. Před ním stojí dva stojany s vejci, za nimi průjezd. Vezmi vejce a projdi bránou, vejce se přesune do hnízda. Za hradem pokračuje cesta středem ostrova až k mostu.
2. **Startovní parcela:** parcela 1 leží vpravo od hradu a za ním, patří hráči od začátku a leží na ní šest překážek: čtyři hned vedle hradu a dvě u břehu. Trávník za hradem je volný. V Build jde bez úklidu hned postavit první habitat (kolem X 13 až 31, Z −19 až −13) i záhon vedle něj. Přes překážku stavět nejde a řádek pod náhledem to řekne (`Junk is in the way…`).
3. **Parcely na prodej:** ostatních sedm parcel ohraničuje provaz na kolících, v rozích stojí vyšší kůl s červeným praporkem. Provaz chůzi nebrání. Na překážkách v nekoupené parcele není výzva.
*(Od 25. 12. parcely cedule nemají. Kde se níž píše o ceduli parcely, je na stejném místě jen výzva **Buy land** s cenou, zamčené parcely nemají nic.)*

4. **Cedule:** jen další parcela v pořadí má u cesty ceduli `Land for sale · <cena> gold` a výzvu **Buy land**. Ostatní mají menší nápis `Locked plot · <cena> gold`, čitelný jen zblízka, a výzvu nemají.
5. **Koupě:** dojdi k ceduli, podrž E (na dotyku tlačítko výzvy). Zlato klesne o cenu, provaz a cedule zmizí, na překážkách se objeví výzvy a cedule s výzvou se přesune na další parcelu. Pořadí: 2 vlevo od hradu, pak 3 a 4, 5 a 6, 7 a 8, vždy nejdřív vpravo.
6. **Málo zlata:** se zlatem pod cenou podrž E u cedule. Zlato ani parcela se nezmění. Zpráva `Zona` s číslem parcely mimo pořadí nebo cizí parcely také nic nezmění.
7. **Úklid nářadím:** přijdi k překážce do 8 studů a drž E 2,2 s. Výzva říká **Mine** u kamenů, **Chop** u stromů, pařezů a klád, **Dig** u plevele, hlíny a bedny. Postava vytáhne krumpáč, sekeru nebo lopatu, otočí se k překážce a pracuje, při úderu odlétají kousky a ozve se zvuk. Po dodržení překážka zmizí, nad místem je `+5 gold` a zlato stoupne o 5. Po puštění nářadí zmizí a postava se zase volně otáčí.
8. **Krátké držení a odchod:** pusť E dřív. Překážka zůstane, zlato se nezmění, nářadí zmizí. Totéž, když během držení odejdeš z dosahu nebo postavu resetuješ. Hned potom jde začít znovu.
9. **Gem:** po odklizení posledního kusu parcely je nad místem `Plot cleared!…`. Za každou třetí zcela uklizenou parcelu přibude jeden gem (třetí, šestá…), za první a druhou ne.
10. **Host pomáhá:** druhý hráč připluje na návštěvu a odklidí překážku na koupené parcele majitele. Oba dostanou +5 zlata, nad místem je `<jméno> helped! +5 gold each`. Když majitel a host drží každý jinou překážku ve stejné parcele, dokončení jedné druhému práci nepřeruší. Když drží stejnou, zlato dostanou jen jednou.
11. **Host nekupuje a nestaví:** host u cedule výzvu **Buy land** nevidí. Koupit, stavět, přesouvat ani vybírat minci na cizím ostrově nemůže.
12. **Plot kolem ostrovů:** Farmland obíhá bílý plot kousek od břehu s brankou a lucernami u člunu a u mostu. Blossom má růžový, Frost ledový, plot se objeví s koupí ostrova. Plot kolem ostrova chůzi zastaví (postava nespadne omylem do moře) a jde přeskočit, takže se hráč z pláže dostane zpět. Brankami se prochází volně. Kameře ani klikání na mince plot nebrání.
13. **Ohrádka záhonu:** každý záhon má nízkou ohrádku s mezerou vpředu. Sázení a sklizeň fungují jako dřív, po přesunu záhonu se ohrádka přesune s ním.
14. **Starý profil se třemi pruhy:** dočasný profil se `zony = {0, 12, −1}` se načte jako osm parcel `{0, 0, 0, 0, 12, 12, −1, −1}`. Parcely 1 až 4 jsou uklizené, 5 a 6 mají každá dvě překážky s výzvou, 7 je na prodej, 8 zamčená. Dva a tři ostrovy (délky 6 a 9) dají 16 a 24 parcel.
15. **Stavby starého profilu:** habitaty a záhony mimo hrad stojí na stejných místech, patří jim koupená parcela a pod nimi neleží překážka. Záhony profilu z doby před volnou stavbou leží za hradem na X 19, 28, 10, 19 a Z −22, −22, −22, −31. Stavba, která by po přestěhování hradu stála v jeho rezervě (14 × 6 studů od středu hradu plus půl strany stavby), se při načtení posune na nejbližší místo, kde stát smí. Zkus dočasný profil ve tvaru verze 0.29 se záhonem na X 12, Z −34 a s habitatem na X 16, Z −34: oba stojí mimo hrad a průjezd, nepřekrývají se s jinou stavbou, záhon má dál svou plodinu a mazlíčci svůj habitat i zlato v pokladně. Druhé načtení téhož profilu dá stejná místa. Když volné místo v okolí 45 studů není, stavba zůstane a hrad jí nechá průchod pod křídlem.
16. **Dotyk:** výzvy u cedule a u překážky jdou podržet prstem, nápisy nad cedulemi se nepřekrývají a tlačítko výzvy nezakrývá spodní nabídku.

## T15 Vzhled světa

Od 0.32.0, zadání autora z 20. 12.: hra potřebuje vizuální stránku. Všechno v tomto scénáři je jen na pohled, pravidla ani čísla se nemění. Dívej se na PC i na telefonu, s výchozí kamerou i v Build.

1. **Světlo a obloha:** odpolední slunce vrhá měkké stíny, na obloze jsou mraky, vzdálené ostrovy blednou do oparu. Barvy plastu jsou sytější než dřív, obraz není přepálený ani zašedlý. V Build shora je ostrov ostrý a čitelný.
2. **Záře:** svítí jen lucerny, krystaly a další neonové díly, ne tráva nebo písek.
3. **Cesta:** od člunu k bráně hradu a za hradem dál k mostu vede dlážděná cesta ve dvou odstínech. Postava po ní chodí bez drhnutí, u mostu cesta neproblikává s prkny. Na Blossomu je cesta narůžovělá, na Frostu ledová.
4. **Lucerny a květiny:** podél cesty stojí lucerny (tři na Farmlandu, dvě na dalších ostrovech), nezakrývají cedule parcel a postava jimi projde. U plotu kolem ostrova rostou květiny v barvách ostrova, u branek ne. Květiny ani lucerny nebrání stavbě ani klikání na mince.
5. **Nářadí nad překážkou:** nad každou překážkou na koupené parcele se do 60 studů od postavy točí a pohupuje krumpáč, sekera nebo lopata podle toho, čím se odklízí. Místo koštěte žádný jiný znak není. Na nekoupené parcele se netočí nic. Nejvýš 16 značek najednou.
6. **Hvězdičky:** po odklizení překážky vyletí z místa žluté hvězdičky a značka zmizí. Vidí to i hráč, který stojí vedle a neuklízel.
7. **Konfety:** po koupi parcely vyletí nad jejím středem barevné konfety, asi na dvě sekundy.
8. **Habitaty podle živlu:** Fire, Water, Earth a Air jsou na první pohled jiné, vyšší úroveň vypadá bohatěji. Mazlíčci se uvnitř procházejí bez překážek, mince a tlačítka jdou trefit.
9. **Farma:** prázdný záhon má zoranou hlínu, plodina má vlastní model a roste ve fázích, zralá je poznat zdálky. Sázení a sklizeň fungují jako dřív.
10. **Život:** kolem květin poletují motýli, nad ostrovem krouží racci, u břehu občas vyskočí rybka. Nic z toho nepřekáží chůzi ani klikání.
11. **Plynulost:** na ostrově se třemi neuklizenými ostrovy se obraz netrhá, počet dílů ve světě zapiš do deníku.
12. **Pohyb ozdob:** do 70 studů od postavy se točí větrník Air habitatu, ohýnky Fire poskakují, krystaly pulzují, vodotrysk Water mění výšku, obláčky nad plotem se vznášejí, květy u plotu se kývají a lucerny jemně mění jas. Po vylepšení habitatu (staví se znovu) se nic nezasekne v posunuté poloze. Dál od postavy ozdoby stojí.
13. **Stromy a pláž:** na ostrově se střídají tři druhy stromů (listnatý se světlým trsem, jehličnan, kvetoucí), na pláži stojí dvě palmy a v písku leží hvězdice a mušle. Nic z toho nestojí v cestě, na parcele ani u člunu, postava ozdobami na pláži projde.
14. **Kulisy na moři:** z ostrova i z mola v přístavu jsou vidět majáky se světlem, dvě plachetnice, skály a dvojice bójí u trasy člunu. Nic neleží na ostrově, mostě ani v cestě člunu. V konzoli je řádek `[Kulisy] Postaveno 149 dilu na mori`.
15. **Konzole:** po startu Play a po průchodu kroků 1 až 14 není v konzoli chyba skriptu ani varování typů z nových souborů (`Nebe`, `Ozdoby`, `Uroda`, `Kulisy`, `Znacky`, `Zivot`, `Pohyby`, `Efekty`).
16. **Efekty událostí:** po výběru zlata z habitatu (mincí i tlačítkem Collect) vyletí nad habitatem zlaté jiskry a vystoupá číslo `+N` se stejnou částkou, jaká přibyla nahoře v liště. Po usazení nového mazlíčka vyletí u něj barevné jiskry, po povýšení sloupek hvězdiček a nápis `Lv N`. Po stavbě nebo vylepšení habitatu vyletí jiskry po jeho obvodu. Při prvním načtení profilu se nespustí nic.
17. **Příjezd a hrad:** za místem, kde se hráč objeví, vede přes pláž dřevěné molo s lucernou a u jeho hlavy je přivázaná loďka; člun hráče jím není zakrytý. Nad brankou v plotu stojí vítací brána (dva sloupy, trám, stříška, praporky; visící prkno bylo odstraněno, zakrývalo jmenovky vajec) a v úvodním pohledu kamery nezakrývá postavu, jmenovky vajec ani bránu hradu. Postava přejde z cesty na molo bez zakopnutí. Na hradě vlají praporky na věžích, u průjezdu svítí dvě pochodně a pod klenbou visí látka v barvě hradu; průjezdem s vejcem v rukou se projde bez zadrhnutí.
18. **Plochy pro prst (telefon 733 × 391):** křížek okna, Hatch!, Breed, Feed, Upgrade, Collect a Harbor reagují i na dotyk těsně vedle viditelného tlačítka (atribut `DotykX` aspoň 40; `DotykY` aspoň 40 u samostatných tlačítek, v řádcích seznamů a hnízd nejvýš o 3 px přes rámeček řádku, ať nezasahuje do sousedního). Jeden dotyk spustí akci jednou. V okně Castle se třemi hnízdy dotyk na Hatch! vylíhne vejce z toho řádku, na který prst míří. Na PC tlačítka žádné děti `Dotyk1` až `Dotyk4` nemají.
19. **Překážky podle biomu:** zkušební profil s `zony` o 24 hodnotách 63. Každý ostrov má vlastní sadu dvanácti překážek, nářadí a počet kusů zůstávají stejné (`Prekazky.druh`, T14 platí beze změny).
    - **Farmland:** původní kameny, stromy, plevel a hlína (Boulders, Old Tree, Weeds, Mossy Rock, Pine, Dirt Mound, Crystal Rock, Stump, Brambles, Stone Slabs, Fallen Log, Buried Crate).
    - **Blossom:** Mossy Boulders, Wild Cherry, Creek, Ivy Lantern, Cherry Log, Petal Pile, Rose Quartz, Blossom Stump, Rosehip Thorns, Old Ruins, Vine Trellis, Lily Creek. Lucerna a růženín svítí.
    - **Frost:** Ice Boulders, Frozen Pine, Snowdrift, Icicle Rock, Snowy Stump, Snowball Heap, Frost Crystal, Frosted Log, Frozen Creek, Ice Sheets, Frozen Bush, Frozen Brook.
    - **Potoky:** kope se lopatou (`Dig`). Na Blossomu v parcelách 11, 12 a 13 a na Frostu v parcelách 20, 21 a 22 leží dva kusy potoka, koryta jsou natočená k sobě a hladina se uprostřed potká v jeden tok. V ostatních parcelách je jeden krátký úsek s rákosím. Po vykopání jednoho kusu zbylý končí v půli cesty. Přes potok se dá přejít.
    - **Zarostlé okolí:** pod každým kusem je plocha divokého porostu (na Frostu sněhu) a kolem něj trsy trávy, kapradí, kvítky, kamínky nebo sněhové jazyky. Dvě plochy přes sebe neproblikávají. Okolí zmizí spolu s kusem, po úklidu celé parcely zůstane čistá louka. Postavu zastaví jen tělo překážky, okolím projde.
    - **Čísla:** kus má nejvýš 14 dílů. Text výzvy je `Mine`, `Chop` nebo `Dig` a jméno z ostrova, na kterém kus leží. Úklid dá 5 zlata a značka nářadí nad kusem odpovídá výzvě.

## T16 Farmy s úrovněmi

Zadání autora z 20. 12.: farma je domeček, který hráč postaví a vylepšuje, a každá úroveň odemkne další plodinu. Ceny určil Zed: úroveň 2 za 150 zlata, úroveň 3 za 600 (`Config.FARMA.VYLEPSENI`), stavba dalších farem beze změny. Zkušební profil: `zahony = { { o = 1, x = 12, z = 16, uroven = 1 } }`, stav farmy je na `Obsah.Farma.Dum_i` (atribut `Uroven`) a `Uroda_i` (atribut `Stav`).

1. **Stavba:** v Build je v nabídce Farm House s cenou další farmy. Po umístění stojí na půdorysu 8 × 8 vzadu dřevěná kůlna a před ní pole se třemi řádky, cedulkou a brankou směrem ke člunu. Nová farma má úroveň 1 (`Dum_i.Uroven = 1`, 7 dílů).
2. **Tři vzhledy:** úroveň 1 je nízká kůlna s rovnou slaměnou střechou, bednou a nářadím (7 dílů), úroveň 2 červenohnědá stodola se sedlovou střechou a sudem (11 dílů), úroveň 3 statek s taškovou střechou, komínem, silem a korouhví (18 dílů). Jsou od sebe poznat z výchozí kamery i shora v Build, střecha shora nezakrývá plodiny ani cedulku. Postava domkem neprojde, polem ano.
3. **Karta v Build:** po klepnutí na farmu karta ukáže Farm House, hvězdičky podle úrovně a řádek `Level 1 · Next level unlocks Melon`. Tlačítko Upgrade má cenu a `Unlocks Melon`, po vylepšení `600 gold` a `Unlocks Pumpkin`, na úrovni 3 `Max level` a nereaguje. Karta úrovně 3 říká `All crops unlocked`.
4. **Zlato:** první vylepšení odečte 150, druhé 600. Bez zlata, nad úroveň 3 a s neplatným pořadím farmy (text, 0, 1,5, 9) server neudělá nic. Hráč bez mazlíčka a bez vejce nevylepší, pokud by mu zbylo méně než cena nejlevnějšího vejce.
5. **Odemčení plodin:** na farmě úrovně 1 jde zasadit jen Berries, na úrovni 2 i Melon, na úrovni 3 i Pumpkin. Zprávu `Zasadit` se zamčenou plodinou server odmítne (pole zůstane prázdné, zlato se nezmění).
6. **Okno Farm:** nad každým polem je `Farm Lv N`. Když je vybraná plodina pro pole zamčená, pole ukáže zámek a šedé tlačítko `Farm Lv 2` místo Plant, které nereaguje ani na pruhu pro prst na telefonu. Plodina, kterou neumí žádná farma hráče, má ve výběru nahoře zámek a `Needs Farm Lv 2`.
7. **Rostoucí plodina:** zasaď plodinu a farmu vylepši. Domek se změní hned, čas dozrání (`farma[i].hotovo`) i fáze rostlin zůstanou.
8. **Starý profil:** profil se záhony bez pole `uroven` má po načtení všechny farmy na úrovni 3 a jeho rostoucí plodiny běží dál se stejným časem. Hodnota mimo rozsah se ořízne na 1 až 3.
9. **Souběh:** přesun farmy v Build zachová úroveň i plodinu. Kolize při stavbě (`Stavby.ZAHON` = 8) se nezměnily, na místo vedle farmy jde stavět stejně jako dřív.
10. **Konzole:** po krocích 1 až 9 není v konzoli chyba skriptu.
11. **Telefon (simulovaný iPhone 16, 733 × 391):** v okně Farm má každá plodina nahoře tlačítko aspoň 121 × 40 px se dvěma řádky (`Berries · 10 gold` / `20s · +25 food`; čísla jsou z `Plodiny.SEZNAM`, od 20. 12. dává Berries 25, Melon 150 a Pumpkin 700 jídla), Plant má plochu pro prst aspoň 40 px a žádné dva cíle se nepřekrývají (ani pruh křížku okna s řadou plodin). Klepnutí na zamčenou plodinu a potom na šedé `Farm Lv 3` i na jeho okraj nepošle na server nic. V Build má karta farmy tlačítko Upgrade široké přes 200 px se dvěma čitelnými řádky (`Upgrade · 600 gold` / `Unlocks Pumpkin`) a jedno klepnutí vylepší jednou.
12. **Stavba, přestavba a přesun domku (`Controllers/Vystavba.luau`, jen na klientu):** po `Farm House` v Build domek, plot a řádky záhonu během asi 0,8 s vyrostou odspodu nahoru s malým překmitem, u země se zvedne prach, na konci vyletí hvězdičky a zní zvuk stavby. Upgrade v kartě přestaví jen domek (díly naskakují rychleji) a zní `vylepseni`. Po Move farma z výšky 1,6 studu dosedne s prachem a zní `dosed`. Nejpozději 0,85 s po stavbě a 0,45 s po přesunu je každý díl přesně tam, kde ho má server (stejný otisk polohy, velikosti a průhlednosti dílů na klientu i serveru), žádný není skrytý ani zmenšený. Totéž platí pro habitat (stavba, Upgrade, Move). Při načtení ostrova se nic nehraje: složka `Obsah` nemá atribut `Efektu`.

## T17 Aréna

Zadání autora z 20. 12.: „na útočení vytvoř budovu aréna, kterou si musím koupit a postavit." Cena 300 zlata (`Config.BUDOVY.ARENA`, do 20. 12. to bylo 400; všechny texty berou cenu z `Config`), půdorys 22 × 22 (`Stavby.ARENA`), jedna na hráče. Profil má `arena` (nil nebo `{ o, x, z }`) a `arenaZdarma` (aréna v zásobě, postaví se za 0). Zkušební profil bez arény: `arena = false, arenaZdarma = false`; starý profil se napodobí hodnotou `arenaZdarma = "stary"` (cokoli jiného než true/false). Model je `Obsah.Arena` s atributem `Misto`.

**Od 20. 12. odpoledne (nápad autora N8) se aréna nekupuje:** stojí na Farmlandu jako ruina a hráč ji objeví postupem, viz [[#T33 Ruiny arény a chovny|T33]]. Cena 300 zlata v `Config.BUDOVY.ARENA` zůstala v kódu nepoužitá. V Build ji postaví jen starý profil se zásobou (`arenaZdarma = true`), zdarma. Kroky níže jsou podle toho upravené; pokládání popisuje [[#T30 Pokládání staveb zblízka a otáčení|T30]].

1. **Bez arény se nebojuje:** hráč s mazlíčkem a bez arény otevře Battle. Místo seznamu je jedna karta s obrázkem arény, nadpisem `The Arena is still hidden` a větou o ruině, bez tlačítka (`docs/T33-4-okno-battle-bez-areny-pc.jpg`). Jen se zásobou zdarma je tam `Your Arena is waiting · Free to build` a tlačítko Build Arena. Zpráva `SoubojStart` z klienta nic nespustí.
2. **Nápověda:** rada nahoře vede k aréně až Juniora (úroveň 4, žádné poražené patro): ke koupi parcel směrem k ruině a k úklidu svítících kusů na ní ([[#T33 Ruiny arény a chovny|T33]] krok 3). Se zásobou zdarma `Your pet is ready to fight. Open Build and place your free Arena!` s obrázkem Build. S arénou `Your pet is ready to fight! Open Battle and beat Tower Floor 1.`
3. **Z karty do Build (jen zásoba zdarma):** Build Arena zavře okno a otevře Build s náhledem arény 22 × 22 na prvním volném místě. Cestou myši přes pruh s radou ke kulatým tlačítkům náhled neujede. Tlačítko ✓ arénu postaví a zlato nevezme.
4. **Nabídka staveb:** v řadě staveb je dlaždice Arena (řada má od 20. 12. čtyři dlaždice, viz T20 krok 13). Do objevení ukazuje `Not found yet` a nereaguje, s arénou `Built` a nereaguje, se zásobou zdarma `Free`. Požadavek `Postavit` na arénu bez zásoby server odmítne a zlato nevezme.
5. **Jedna na hráče:** druhou arénu server odmítne. Aréna nejde postavit přes habitat, farmu, hrad, cestu, břeh, nekoupenou parcelu ani ležící překážku, a ostatní stavby nejdou postavit přes ni.
6. **Karta a přesun:** klepnutí na arénu v Build ukáže kartu Arena bez hvězdiček a bez Upgrade, nápověda říká `Move your Arena, or walk to its gate to battle.` Move ji přesune zdarma na platné místo, model se postaví na novém místě a na starém zmizí. Zbourat nejde.
7. **Výzva u brány:** na vlastním ostrově se do 10 studů od brány arény ukáže výzva `Battle` (E, na telefonu klepnutí), která otevře okno Battle. Host na cizím ostrově výzvu nemá.
8. **Souboj s arénou:** okno Battle ukazuje patro a seznam mazlíčků jako dřív, souboj proběhne, odměna a gem se připíšou.
9. **Starý profil:** profil uložený před arénou s mazlíčkem nebo s vyhraným patrem má po načtení arénu postavenou zdarma na platném místě (nejblíž středu levé strany Farmlandu, jinak jinde na jeho zemi). Když se nikam nevejde, má `arenaZdarma = true`: karta v Battle říká `Your Arena is waiting · Free to build`, tlačítko v Build `Arena · Free` a stavba nic nestojí. Starý profil bez mazlíčka a bez vyhraného patra arénu nedostane a má místo ní ruinu jako nový hráč. Zásoba starého profilu se při prvním načtení po N8 postaví sama na pevné místo ruiny, když je ta parcela jeho ([[#T33 Ruiny arény a chovny|T33]] kroky 9 až 11).
10. **Uložení:** po Stop a Play na testovacím účtu stojí aréna na stejném místě a nestaví se podruhé.
11. **Konzole:** po krocích 1 až 9 není v konzoli chyba skriptu.
12. **Telefon (simulovaný iPhone 16):** karta `The Arena is still hidden` se vejde do okna; se zásobou zdarma má tlačítko Build Arena plochu aspoň 134 × 40 px a klepnutí (i na jeho spodní okraj) otevře umisťování. Klepnutí na trávník přesune náhled, tlačítko ✓ postaví jednou. Klepnutí na zhasnuté ✓ nebo na pruh s radou náhled neposune a na server nepošle nic. Move na kartě, tažení na nové místo a ✓ arénu přesune. Výzva Battle u brány jde spustit klepnutím (tlačítko výzvy 139 × 72 px). V Build není vidět joystick ani tlačítko skoku, po Back se vrátí.
13. **Aréna vyroste:** po objevení ruiny (nebo po stavbě ze zásoby) se 74 viditelných dílů vynoří odspodu nahoru, plameny `ArenaFlame` se objeví až s posledními díly, hra při tom drží 60 snímků za sekundu a před vykreslením není ani jeden snímek s hotovou arénou bez efektu. Po Move aréna jen dosedne. Zrušená a znovu postavená aréna roste znovu. Host na ostrově vidí totéž co majitel; hráč, který přijde později, vidí arénu hned hotovou. Karta v okně Battle a dlaždice Arena v řadě staveb mají obrázek brány se zkříženými meči (`docs/T17-ikona-arena-pc.jpg`, `docs/T17-ikona-arena-iphone16.jpg`).

## T18 Zastavěné mosty

Zadání autora z 20. 12.: mosty mezi ostrovy jsou zastavěné a hráč se přes ně musí prouklízet a prokupovat. Pravidla jsou v `shared/Mosty.luau`, ceny v `Config.MOSTY`, stavba a úklid v `server/Systems/Uklid.luau` (stejná mechanika jako parcely), profil má pole `mosty` (jedno číslo na úsek: −1 nekoupený, 0 uklizený, jinak bity ležících kusů). Zkušební profil: `ServerStorage.Test:Invoke("profil", { zony = …, mosty = …, zlato = …, tvorove = … })`.

1. **Nový hráč:** most na Blossom stojí od začátku a leží na něm tři úseky po třech překážkách v růžovém stylu Blossomu. Za mostem je vidět Blossom jako neprůchozí náhled. Bez mazlíčka říká první cedule `Blocked bridge · 100 gold / Hatch your first pet first` a výzvu ke koupi nemá.
2. **Neprojde se:** postava se u prvního úseku zastaví. Na most se nedá dostat ani z pláže vedle mostu, ani z vody, ani skokem přes zábradlí.
3. **Koupě úseku:** s mazlíčkem má první cedule nápis `Buy it and clear the way to Blossom` a výzvu `Buy bridge part · 100 gold` (E, na telefonu klepnutí). Koupě strhne 100 zlata, vyletí konfety a tři překážky dostanou výzvy Mine / Chop / Dig a točící se nářadí. S 99 zlata se nekoupí nic.
4. **Pořadí:** druhý a třetí úsek mají menší nápis `Clear the part before it first` a výzvu ke koupi nemají, dokud není předchozí úsek uklizený.
5. **Úklid:** každý kus se odklízí držením E 2,2 s jako na parcele a dá +5 zlata. Z dálky (přes 8 studů) ani krátkým držením se neuklidí nic. Po třetím kusu se ukáže `Bridge part cleared!`, úsek zmizí i se zábranou a další cedule nabídne koupi.
6. **Odemčení:** po uklizení třetího úseku vyletí konfety, ukáže se `Blossom unlocked!`, náhled se změní ve skutečný ostrov s plotem a osmi parcelami (profil má 16 čísel v `zony`) a hráč na něj po mostě dojde. Na mostě k Frostu se objeví čtyři úseky v ledovém stylu a Frost jako náhled.
7. **Most na Frost:** čtyři úseky za 300, 400, 550 a 750 zlata, po čtvrtém `Frost unlocked!`. Celkem most na Blossom stojí 500 a most na Frost 2000 zlata (stejně jako dřív koupě ostrova), úklid vrátí 5 zlata za kus.
8. **Build a nápověda:** v Build u zamčeného dalšího ostrova je místo tlačítka koupě tmavý štítek `Clear the bridge: 0/3` a rada `Walk to the bridge to Blossom…`; koupit ostrov tlačítkem nejde. Horní nápověda po první výhře ve věži říká `The bridge to Blossom is blocked…`, když má hráč zlato na další úsek nebo má úsek koupený a neuklizený.
9. **Staré profily:** profil se třemi ostrovy bez pole `mosty` má oba mosty čisté a nic neplatí. Profil se dvěma ostrovy má most na Blossom čistý a most na Frost zavalený. Profil s jedním ostrovem má zavalený most na Blossom. Profil, kde je most celý uklizený a ostrov chybí, ostrov při načtení dostane. Nesmyslné hodnoty v poli se načtou jako nekoupený úsek.
10. **Host (dva klienti):** host na cizím ostrově výzvu ke koupi úseku nevidí a koupit ho nemůže; koupený úsek může pomoct uklidit a oba dostanou +5 zlata.
11. **Sníh na Frostu (k T15 kroku 19):** plocha pod překážkou na Frostu je modřejší a tmavší než zem a má nízký ledově modrý lem.
12. **Výkon a konzole:** u obou mostů zůstává plynulost stejná jako jinde a v konzoli není chyba skriptu.
13. **Telefon (simulovaný iPhone 16):** výzva `Buy bridge part · 100 gold` u cedule má tlačítko 209 × 72 px. Krátké klepnutí nekoupí nic, podržení prstu aspoň 0,6 s úsek koupí jednou. Kus na mostě se odklidí držením prstu 2,2 s (tlačítko výzvy 157 × 72 px), kratší držení neudělá nic a postava se při držení nehne.
14. **Zvuky a obrázek mostu:** koupě úseku zahraje `most`, každý uklizený kus závalu `sklizen` a poslední kus, který odemkne ostrov, `ostrov`. Rada o mostu v horní liště i dlaždice v Build mají vlastní obrázky: lávka s provazem nad vodou, brána s meči a domek se srdcem (`docs/T18-ikona-most-rada-pc.jpg`, `docs/T18-ikona-most-rada-iphone16.jpg`, `docs/T18-ikony-rada-staveb-pc.jpg`, `docs/T18-ikony-rada-staveb-iphone16.jpg`).

## T19 Růst mazlíčka

Zadání autora z 20. 12.: „z vajíčka lýhneš mazlíčky, kteří pak jsou jako baby level, pak junior level a pak dospělý level, ale ty je musíš vykrmit a to krmení farmíš". Fáze se počítá z úrovně a do profilu se nic nového neukládá: Baby 1 až 3, Junior 4 až 6, Adult 7 až 10 (`Config.TVOROVE.FAZE`, `Druhy.faze`). Podoby jsou v `shared/StudsPets.luau` (`StudsPets.create(id, podlaha, krok, faze)`), velikost v `Tvorove.luau` (`MERITKA_VZHLEDU`, uvnitř fáze 3 % na úroveň). Zkušební profil: `ServerStorage.Test:Invoke("profil", { jidlo = 2000, tvorove = { { id = 1, druh = "ohnivy", level = 3, xp = 170, domov = 1 }, … } })`. Model mazlíčka `Tvor_<id>` má atributy `Level`, `Faze` a `Polomer`.

1. **Tři podoby:** u všech deseti druhů je mládě zřetelně nejmenší (vysoké 1,1 až 1,6 studu, po kolena postavy), má velkou hlavu a oči a chybí mu ozdoby (hřeben, plameny, blesky, kly, květy). Junior je dnešní model (2,0 až 2,5 studu, po pás). Dospělý je vysoký 2,7 až 3,6 studu (k hrudi) a má něco navíc: rohy, hřbetní ostny, větší křídla, druhý ocas, kly nebo květ.
2. **Štítek:** nad mazlíčkem je `Baby Cindrake · Lv 2`, `Junior … · Lv 5` nebo `Adult … · Lv 9`.
3. **Collection:** každý řádek má portrét podle fáze, jméno s fází, pruh do další fáze (u dospělého plný a zlatý), text `2 levels to Junior`, `1 level to Adult` nebo `Fully grown` a tlačítko Feed na stejném místě jako dřív. Nic se nepřekrývá a všechny texty se vejdou.
4. **Růst:** nakrmení z úrovně 3 na 4 a ze 6 na 7 vymění model za další fázi. Nový model se během 0,75 s nafoukne z menší velikosti s malým překmitem, vyletí dvě vlny částic, zazní hlubší zvuk a nad mazlíčkem se na 3 s ukáže `Cindrake grew into a Junior!` nebo `… grew into an Adult!`. Krmení uvnitř fáze ukáže jen běžné povýšení.
5. **Chůze a pozdrav:** mláďata, junioři i dospělí se ve výběhu procházejí, hýbou tlapami a nejbližší při příchodu hráče vyskočí a otočí se. Čtyři dospělí ve výběhu úrovně 3 se drží uvnitř plotu a jejich středy jsou od sebe aspoň 3 study. Mazlíčci nejsou pevní, postava jimi projde.
6. **Křížení:** v okně Breed má mládě šedé tlačítko `Grows up at Lv 4`, které nereaguje a na telefonu nemá pruhy pro prst. Junior a dospělý mají Pick. Žádost o křížení s mládětem poslaná přímo server odmítne a zlato se nezmění, dva junioři nebo dospělí projdou (−200 zlata).
7. **Nápověda:** po vylíhnutí bez farmy říká horní rada `Your baby is hungry! Open Build and add a farm house to grow food.`, s farmou a bez jídla `Feed your baby with food from the farm. Plant Berries in the Farm!`, s jídlem `You have food! Open Collection and feed your baby so it grows up.`
8. **Telefon:** na simulovaném iPhonu 16 má Feed v Collection i Pick v Breed pruhy pro prst nad a pod tlačítkem, klepnutí do pruhu udělá totéž co tlačítko a texty se vejdou.
9. **Starý profil:** profil s mazlíčky na úrovních 1, 5 a 10 ukáže mládě, juniora a dospělého bez jakékoli úpravy uložených dat.
10. **Souboje:** síla v boji se fází nemění, seznam v okně Battle ukazuje portréty juniora.
11. **Výkon a konzole:** se 12 mazlíčky ve třech výbězích zůstává 60 snímků za sekundu a v konzoli není chyba skriptu.
12. **Okna na telefonu (simulovaný iPhone 16):** otevřené okno (Shop, Farm, Collection, Battle, Passes, Nests, Breed) schová dolní dlaždice a zabere jejich místo: má 501 × 278 px (měřítko 0,70 místo 0,56), končí nad spodním okrajem a nepřekrývá horní pruh ani Harbor. Křížek okno zavře a dlaždice se vrátí; tlačítka uvnitř okna, která vedou do jiného okna (Breed v Collection, Shop v Nests), přepnou obsah a dlaždice zůstanou schované. Řádek v Collection je vysoký 68, Feed má plochu pro prst aspoň 97 × 40 px a klepnutí pošle jednu zprávu `Nakrmit`. S myší (PC 634 × 420) dlaždice zůstávají vidět a z okna se dá kliknout rovnou na jinou dlaždici; Feed tam má 85 × 40 px. Žádné dva cíle se nepřekrývají a žádný text nepřetéká.

## T20 Chovna a křížení

Zadání autora z 20. 12.: „budovu na breedovani postavit nějakou pěknou, kde dáš mazlíčky a musíš počkat" a „podle toho, jestli ti padne vzácnější kombinace elementů, tak podle toho trvá breedování a líhnutí vajec". Chovna stojí 300 zlata (`Config.BUDOVY.CHOVNA`), půdorys 20 × 20 (`Stavby.CHOVNA`), jedna na hráče. Křížení stojí 200 (`Boj.CENA_KRIZENI`), čekání podle vzácnosti výsledku 20, 60, 150 a 300 s (`Shared.Krizeni`). Profil má `chovna`, `chovnaZdarma` a `krizeni = { a, b, druh, konec, cas }`. Zkušební profil bez chovny: `chovna = false, chovnaZdarma = false, krizeni = false`; starý profil se napodobí hodnotou `chovnaZdarma = "stary"`; hotové vejce se napodobí `krizeni.konec` v minulosti. Model je `Obsah.BreedingDen` s atributy `Misto`, `Stav` a `Vejce`.

**Od 20. 12. odpoledne (nápad autora N8) se chovna nekupuje:** stojí na Farmlandu jako ruina a hráč ji objeví postupem, viz [[#T33 Ruiny arény a chovny|T33]]. Cena 300 zlata v `Config.BUDOVY.CHOVNA` zůstala v kódu nepoužitá. V Build ji postaví jen starý profil se zásobou (`chovnaZdarma = true`), zdarma. Kroky níže jsou podle toho upravené; pokládání popisuje [[#T30 Pokládání staveb zblízka a otáčení|T30]].

1. **Bez chovny se nekříží:** hráč se dvěma juniory otevře Collection. Místo výběru rodičů je tam věta o chovně a tlačítko Breed, které otevře okno Breed s kartou `The Breeding Den is still hidden` a větou o ruině, bez tlačítka (`docs/T33-6-okno-breed-bez-chovny-iphone16.jpg`). Jen se zásobou zdarma karta nabízí stavbu tlačítkem Build Den. Zpráva `Krizit` z klienta nic nezmění.
2. **Z karty do Build (jen zásoba zdarma):** Build Den zavře okno a otevře Build s náhledem chovny 20 × 20, tlačítko ✓ ji postaví a zlato nevezme. V řadě staveb je dlaždice Breeding Den (do objevení `Not found yet`, s chovnou `Built`, ze zásoby `Free`). Bez zásoby a přes arénu nebo habitat server stavbu odmítne. Aréna nejde přesunout přes chovnu.
3. **Karta a přesun:** klepnutí na chovnu v Build ukáže kartu Breeding Den bez hvězdiček a bez Upgrade. Move ji přesune zdarma, i když v ní právě běží křížení (rodiče i čas zůstanou).
4. **Výzva u chovny:** na vlastním ostrově je do 10 studů od dvorku výzva `Breed` (E, na telefonu klepnutí), která otevře okno Breed.
5. **Výběr a šance:** v okně jsou nahoře dva rámečky s otazníkem a pod nimi mazlíčci se živly a vzácností. Mládě má místo Pick šedé `Grows up at Lv 4`. Po výběru dvou se v rámečcích objeví jejich portréty a místo textu šance na druhy v barvě vzácnosti (Common šedá, Uncommon zelená, Rare modrá, Epic fialová), součet 100 %. Druh, který by neměl kde bydlet, v šancích není; když se nevejde žádný (plná hnízda), jsou tam všechny.
6. **Start:** Breed (200) odečte 200 zlata, okno ukáže `Breeding… 59s` s pruhem a portréty rodičů a neprozradí druh. V chovně stojí podoby rodičů na kamenech a nad hnízdem stoupají srdce, rodiče zůstávají ve svých habitatech. Druhé křížení ani předčasné vyzvednutí server nepovolí. Bez zlata je tlačítko šedé s textem `Not enough gold to breed.`
7. **Hotovo:** po čase leží v hnízdě chovny svítící vejce, dlaždice Collection má vykřičník, tlačítko v Collection i výzva u chovny se jmenují `Collect egg` a okno ukáže `Your egg is ready!` s obrázkem vejce, druhem a vzácností.
8. **Vyzvednutí:** Collect egg (tlačítko nebo výzva) pošle vejce do volného hnízda věže, líhne se běžný čas druhu a chovna je zase prázdná. Když jsou hnízda plná, okno říká `All castle nests are busy…`, když chybí místo v habitatu, `No free habitat spot…`; tlačítko je šedé, výzva otevře okno a vejce v chovně počká.
9. **Starý profil:** profil uložený před chovnou se dvěma a více mazlíčky má po načtení chovnu zdarma na platném místě, které se nepřekrývá s darovanou arénou (i na ostrově plném překážek, ty pod ní zmizí). S jedním mazlíčkem nedostane nic. Když se nikam nevejde nebo uložené místo neplatí, má `chovnaZdarma = true` a postaví ji za 0. Od N8 se zásoba při načtení postaví sama na pevné místo ruiny, když je ta parcela jeho; starý profil bez nároku na chovnu má ruinu jako nový hráč ([[#T33 Ruiny arény a chovny|T33]] kroky 9 až 11).
10. **Návrat:** uložené běžící křížení po návratu pokračuje, čas běží i bez hráče. Záznam s neznámým druhem se zahodí, konec posunutý do daleké budoucnosti se zkrátí na délku čekání.
11. **Konzole:** po krocích 1 až 10 není v konzoli chyba skriptu.
12. **Host (dva klienti):** host u cizí chovny výzvu `Breed` ani `Collect egg` nemá (stojí přímo u dvorku). Zprávy `VyzvednoutVejce` a `Krizit` poslané hostem z cizího ostrova stav majitele nezmění: hotové vejce v chovně zůstane a majitel si ho potom vyzvedne sám.
13. **Řada staveb (PC 634 × 420 i simulovaný iPhone 16):** hlavní řada v Build má čtyři dlaždice s obrázkem, názvem a cenou: Habitat, Farm House, Arena a Breeding Den. Každá je aspoň 109 × 40 px, všechny mají stejně velké písmo a text se do nich vejde. Habitat rozbalí výběr živlu (šipka zpět a Fire, Water, Earth, Air s cenou), rada říká `Pick an element for the new habitat.` Při líhnutí a stěhování je výběr živlu vidět rovnou a bez šipky. Arena a Breeding Den mají místo ceny `Not found yet`, `Built` nebo `Free`. Po umístění (✓) nebo zrušení (✕, `IslandBuilder.Cancel`) se řada vrátí do hlavní podoby.
14. **Telefon (simulovaný iPhone 16):** karta `The Breeding Den is still hidden` i okno Breed se vejdou bez přetékajícího textu. Řádek mazlíčka má Pick s plochou pro prst aspoň 74 × 40 px, Breed a Collect egg aspoň 85 × 40 px, žádné dva cíle se nepřekrývají. Klepnutí na šedý Breed a na šedé `Grows up at Lv 4` nepošle nic, dva Pick ukážou šance, Breed pošle jednu zprávu a ukáže pruh čekání. Výzvy `Breed` a `Collect egg` u chovny jdou spustit klepnutím (tlačítko 170 až 178 × 72 px), Collect egg v okně i u chovny pošle vejce do hnízda jednou. Karta chovny v Build má popis na jednom řádku.
15. **Karta stavby na malé obrazovce (simulovaný iPhone 16 i PC 634 × 420):** klepnutí na habitat, farmu, arénu nebo chovnu v Build ukáže kartu na jednom řádku přes šířku nabídky (název, hvězdičky, popis a u habitatu pokladna) a pod ní jen radu a tlačítka Move, Upgrade, mazlíčky a Done; řada ostrovů se po dobu výběru schová. Karta s nabídkou zakrývá na iPhonu spodních 110 px (dřív 188) a celý ostrov je nad ní vidět. Stavba, jejíž štítek by ležel pod kartou, se sama odsune nad ni: kamera k ní plynule dojede a po Done se vrátí. Move vrátí plnou nabídku s řadou ostrovů. V okně bez zmenšení (měřítko nabídky 1) zůstává původní karta 430 × 84 nad nabídkou.
16. **Chovna vyroste a ozve se:** po objevení ruiny (nebo po stavbě ze zásoby) se 95 viditelných dílů chovny vynoří odspodu nahoru při 60 snímcích za sekundu, srdce `Heart` a obsah `State` se objeví nakonec a dál se hýbou jako dřív; po Move chovna dosedne. Začátek křížení zahraje `krizeni`, hotové vejce `vejceHotovo`, vyzvednutí `vejceVyzvednuto`. Karta v okně Breed a dlaždice Den mají obrázek domku se srdcem (`docs/T20-ikona-chovna-pc.jpg`, `docs/T20-ikona-chovna-iphone16.jpg`).

## T21 Větší ostrovy

Zadání autora z 20. 12.: „o trochu větší ten Farmland a celkově islandy, ať věci nejsou scvrknuté, ale nepřeháněl bych to." Ostrovy jsou 1,2× větší (svět 2). Stavby, mazlíčci, věž, cesta a postava zůstávají stejně velké. Velikost je v `shared/Obrys.luau` (`DOMOV`, `DALSI`, `MERITKO`, `SVET`) a ve vzdálenostech `Config.OSTROVY`, parcely v `shared/Zony.luau`, konce mostů v `Mosty.kraj`. Starý profil poznáš podle chybějícího pole `svet`; ve zkušebním profilu ho nastavíš přes `svet = 0`. Snímky: před a po, nový hráč, start, Blossom, Frost, Build se starým profilem.

1. **Rozměry:** tráva domovského ostrova sahá 59 až 86 studů od středu (dřív 49 až 72), Blossom a Frost mají poloměr trávy 62 (dřív 52). Středy sousedních domovských ostrovů jsou 254 studů od sebe, dva ostrovy s pláží zaberou nejvýš 196. Mosty mají délku 48 a 46 studů jako dřív (úseky 62 až 110 a 220 až 266).
2. **Start nového hráče:** postava se objeví 64 studů od středu u mola, stojany s vejci jsou 7 studů před ní a věž 19 studů za ní (jako dřív). Vejce jde vzít, donést branou a položit do hnízda. Za věží je volný trávník asi 37 × 52 studů a první habitat tam jde postavit bez úklidu.
3. **Parcely:** osm parcel na ostrov, každá má šest překážek. Všechny překážky leží na trávě (paprsek dolů pod každým kusem), žádná na pláži, ve vodě ani ve vzduchu. Totéž na Blossomu a Frostu.
4. **Stavba u břehu:** habitat jde postavit až k novému okraji (například na 63, 26, kde dřív byla pláž), o pět studů dál server stavbu odmítne. Stavba ve vodě neprojde. Pod všemi rohy postavené stavby je tráva.
5. **Okraj ostrova:** postava se u okraje trávy zastaví o plot. Uvnitř obrysu není v trávě díra a kolem celé trávy je pláž.
6. **Mosty:** prkna dosedají na trávu obou ostrovů, postava přejde Farmland → Blossom → Frost bez schodu a bez propadnutí. Úsek jde koupit u cedule a uklidit, po třetím úseku se odemkne Blossom.
7. **Dominanty a ozdoby:** třešeň na Blossomu a jezírko na Frostu stojí u vzdáleného břehu vedle mostu, žádný díl nevisí nad vodou. Lucerny stojí mezi cedulemi parcel a cesta končí u prken mostu.
8. **Moře:** žádná kulisa (majáky, lodě, skály, bóje) ani přístav nezasahuje do ostrova; nejmenší odstup od břehu je asi 59 studů.
9. **Build:** v okně Build je vidět celý ostrov nad nabídkou.
10. **Starý profil (svět 1):** po načtení má každá stavba souřadnice × 1,2 zaokrouhlené na celé study (habitat 22, −10 → 26, −12), profil má `svet = 2` a počet habitatů, farem, mazlíčků i rostoucí plodina zůstávají. Aréna i chovna se přepočítají také. Při druhém načtení se už nic nemění.
11. **Starý profil s kolizí:** stavba, která by po přepočtu stála ve věži, na cestě, za břehem, ve vodě nebo přes jinou stavbu, se posune na nejbližší volné místo. Po načtení platí všechny stavby podle `Stavby.lze`, žádné dvě se nepřekrývají a žádná nezmizela.
12. **Profil ze světa 2:** souřadnice zůstávají přesně, jak byly uloženy.
13. **Výkon a konzole:** počet dílů světa a snímky za vteřinu se proti dřívějšku zásadně nezměnily (viz deník) a v konzoli není chyba skriptu.
14. **Dva klienti po zvětšení:** mezi plážemi sousedních domovských ostrovů je nejméně 104 studů vody a mezi nimi žádná pevná zem. Pěšky se postava k sousedovi nedostane (zastaví ji plot). Doplavat se dá, hráč je tam pak ve stejném postavení jako po návštěvě přes molo (`NaOstrove` ukazuje cizí ostrov, nic nemění, může pomoct s úklidem). Oba klienti vidí stejný počet dílů kulis, stejné parcely, mosty a náhled Blossomu u obou ostrovů a u cizích mazlíčků stejnou fázi a velikost.

## T22 První hodina nového hráče

Průchod celou novou hrou za sebou na čistém profilu, jen skutečnými výzvami a klepnutími (bez `Test:Invoke("profil")`). Čas se smí zkrátit jen u růstu plodin a líhnutí; kdo zkracuje, připíše pokladnám habitatů zlato za přeskočené vteřiny, jinak hráči zlato chybí jinak než ve hře. U každého kroku platí: nahoře je právě jedna rada, jde hned udělat a její obrázek ukazuje na správné okno. Řetěz rad je v `Hud.luau` (`radaSMazlickem`), texty v `Texty.luau` (`RADA_*`, `rada*`, `CIL_*`).

1. **Start (100 zlata):** `Welcome to Farmland! Walk up to an egg…` s obrázkem hnízda. E u stojanu vezme vejce, rada řekne `Carry your egg into the Hatchery castle!`, po vstupu do brány věže `Open Build and place a Fire Habitat for your pet. The first one is free!` (živel podle vejce, u Earth a Air se členem `an`). Výzva `E · Nests` u věže se ukáže už ve vstupu brány (asi 6 studů před dveřmi), u startu a u člunu ne.
2. **První habitat a líhnutí:** Build → Habitat → živel → ✓ (kulaté tlačítko `IslandBuilder.Place`, dřív dlaždice Build here) → Back. Hráč bez mazlíčka má ve výběru živlu aktivní jen živel svého vejce (`Fire` / `Free`), ostatní dlaždice jsou tmavé s textem `No egg yet` a nápověda nad nimi říká `Your egg needs a Fire Habitat. The first one is free!` *(staré snímky smazány 24. 12.)* Po 15 s rada `Your egg is ready! Open Nests, press Hatch! and pick a habitat.` a dlaždice Nests má vykřičník. Hatch! → Place na habitatu. Zlato pořád 100.
3. **Hladové mládě:** `Your baby is hungry! Open Build and add a farm house to grow food.` První Farm House je zdarma. Potom `Feed your baby with food from the farm. Plant Berries in the Farm!`, po zasazení (10 zlata) `Your crops are growing…`, po 20 s `Your crops are ready…`, s 20 a více jídla `You have food! Open Collection and feed your baby so it grows up.`
4. **Krmení do Juniora:** po prvním krmení (Lv 2) rada dál vede farmou (sklizeň, krmení, sázení). Rada o aréně se před Lv 4 neobjeví. Do Lv 4 je potřeba 280 jídla, tedy 12 sklizní Berries po 25 jídla (120 zlata za sazenice).
5. **Aréna (od N8 ruina, [[#T33 Ruiny arény a chovny|T33]]):** s Juniorem rada vede k ruině na třetí parcele vpravo: `Your pet is ready to fight. Old ruins wait further on your island. Buy the next plot (50 gold) to get closer!`, u parcely s ruinou `Your pet is ready to fight. Something old stands on the next plot. Buy the land (100 gold) and clear around it!`, po koupi `Clear the glowing junk on the old ruins to wake the Arena!` a tři kusy na ruině svítí. Bez zlata na parcelu říká rada cíl `more land` a cenu. Aréna se neplatí; po odklizení posledního kusu vyroste a má volný čtverec 6 × 6 studů před dveřmi. Potom `Your pet is ready to fight! Open Battle and beat Tower Floor 1.` Do 20. 12. odpoledne se aréna kupovala v Build za 300 zlata a rada na ni šetřila.
6. **První souboj:** Battle → Fight → Element Blast. Výhra dá 60 zlata a 1 gem, ve výsledku je `+1 gem` (u dvou a více `+2 gems`). Po dobu pohledu do arény nejsou vidět nápisy cedulí parcel a mostu (`Locked plot · 100 gold`), po návratu kamery k postavě jsou zpět; druhý hráč je vidí pořád. *(starý snímek smazán 24. 12.)*
7. **První úsek mostu:** bez 100 zlata `Next goal: the first bridge part for 100 gold…`, se zlatem `The bridge to Blossom is blocked. Walk there, buy the next part at its sign and clear it!`. Po koupi u cedule (držet E) `Your bridge part is paid. Walk to the bridge to Blossom and clear it with your tools!`, dokud neleží žádná ze tří překážek.
8. **Druhý mazlíček jiného živlu:** rada vede nejdřív k habitatu druhého živlu (`Two different pets can make a new kind. Open Build and add a Water Habitat (60 gold)!`), potom do obchodu (`Your Water Habitat is waiting. Open the Shop and buy a Water egg!`). Když se habitat na zem hráče nevejde, rada říká `No room for a Water Habitat yet. Clear the glowing junk on your land with your tools!` a překážky, které je potřeba odklidit, žlutě svítí (krok 18). V obchodě má vejce, které nemá kde bydlet, šedé tlačítko a pod jménem žlutě `Needs a free spot in an Earth Habitat`. *(starý snímek smazán 24. 12.)* Navržené místo nového habitatu ani farmy neleží ve čtverci před dveřmi arény nebo chovny.
9. **Druhé mládě:** dokud má hráč mládě, rada vede farmou a krmením, i když má zlato na další úsek mostu.
10. **Chovna (od N8 ruina, [[#T33 Ruiny arény a chovny|T33]]):** se dvěma Juniory rada vede k ruině na třetí parcele vlevo: `Your pets are grown up. Old ruins wait further on your island. Buy the next plot (… gold) to get closer!`, u parcely s ruinou `Your pets are grown up. Something old stands on the next plot. Buy the land (250 gold) and clear around it!`, po koupi `Clear the glowing junk on the old ruins to wake the Breeding Den!`. Chovna se neplatí. U jiných staveb (výběh, farma) platí dál: když je vlastní země plná, `Your land is full. Walk to a "Buy land" sign, buy the next parcel (50 gold) and clear it!`; okno Build při stavbě bez volného místa píše `No room on your land. Clear junk with your tools or buy more land first.` a tlačítko ✓ je šedé; když po koupi parcely úklid potřeba není, věta končí `…and buy the next parcel (50 gold)!`. U dveří má přednost výzva budovy (`Breed`) před výzvou nářadí (`Dig`): do 6 studů vždy, dál v dosahu výzvy budovy tehdy, když jsou dveře blíž než překážka.
11. **První křížení:** bez 200 zlata `Next goal: breeding for 200 gold…` nebo `Your pets earned enough for breeding. Tap Collect (top left)!`, se zlatem `Two of your pets are grown up. Walk to your Breeding Den and breed them!`. E u chovny → Pick, Pick → Breed (200).
12. **Rodiče v chovně:** podoby rodičů na kamenech mají fázi skutečných rodičů (dospělý je vyšší než junior a má víc dílů). Když rodič během čekání doroste, podoba se vymění.
13. **Vyzvednutí:** po čekání rada `Your new egg is ready! Walk to your Breeding Den and collect it.` Vejce v hnízdě chovny poskakuje a třese se jako hotové vejce na věži. E → Collect egg, vejce je v hnízdě věže a rada po vylíhnutí zase míří na Nests.
14. **Čas (měřeno před N8, s arénou a chovnou za 300 zlata; s ruinami zatím neměřeno):** hráč, který jde podle rad, má Juniora asi v 7. až 8. minutě, arénu v 9., první výhru v 10., první úsek mostu uklizený ve 12., druhého Juniora v 19. a vejce z chovny kolem 23. minuty (průchod v reálném čase na sestavení 093825, deník 20. 12. 12:45). Na zlato čeká jednou: asi 50 s před arénou, to je první cíl na šetření.
15. **Konzole:** po celém průchodu není v konzoli chyba skriptu.
16. **Délky textů na telefonu** (simulovaný iPhone 16, 733 × 391): rada je pruh 359 × 37 px pod horní řadou (zlato, jídlo, gemy, Harbor končí na y 37, rada začíná na y 45) a žádný text řetězu v něm nepřeteče: všech 50 textů se vejde nejvýš na dva řádky v plné velikosti písma, `TextFits` je u všech pravda. Během scény líhnutí a průletu nad novým ostrovem rada mizí, aby nezakryla štítek `New!` nad mládětem; po scéně je zpět. Štítek líhnutí (`New!`, jméno, vzácnost), karta `Cindrake grew into a Junior!` s řádkem `Baby → Junior`, titulek `Blossom` / `New island unlocked!` a `Tap to skip` mají `TextFits` pravda a neleží přes horní řadu ani Harbor. *(staré snímky smazány 24. 12.)*
17. **Druhý průchod bez zkracování** (20. 12., sestavení 121539, PC, deník 13:15): celá cesta až po odemčení Blossomu trvá 26 minut skutečného času a nikde se nečeká na zlato. Známá místa, kde rada nevede nejkratší cestou: během líhnutí druhého vejce pošle do přístavu nebo k dalšímu úseku mostu; před druhým výběhem chce uklidit celou startovní parcelu a neříká proč; chovna se po koupi parcely vejde hned, ale jen s překážkou před dveřmi. *(staré snímky smazány 24. 12.)*
18. **Opravy po druhém průchodu** (20. 12., sestavení 130127, deník 14:00; odrážky s arénou a chovnou popisují stav před N8, kdy se stavěly v Build). Stavy se nastavují přes `ServerStorage.Test` (před každým `profil`, `false`, jinak zůstane staré vejce v hnízdě):
    - **Svítící překážky:** Junior, aréna, uklizený první úsek mostu, startovní parcela plná (`zony[1] = 63`), výběh na (14, −14), farma na (8, −28), aréna na (34, −16). Rada `No room for a Water Habitat yet. Clear the glowing junk on your land with your tools!` a žlutě svítí právě `Zone_1/Junk_1` a `Junk_3` (vidět i skrz strom). Ostatní čtyři kusy nesvítí a můžou zůstat ležet. Po odklizení těch dvou (`zony[1] = 58`) svícení zmizí a rada je `Two different pets can make a new kind…`. *(starý snímek smazán 24. 12.)*
    - **Líhnoucí se vejce:** jeden Junior, vodní výběh, vejce v hnízdě se líhne, 339 zlata. Rada `Your egg is hatching. Plant some Berries in the Farm meanwhile!`, po zasazení `Your crops are growing…`, potom `Your egg is ready!…`. Přístav ani další úsek mostu se neobjeví.
    - **Chovna a dveře:** dva Junioři, parcela 2 nekoupená: `Your land is full. Walk to a "Buy land" sign, buy the next parcel (50 gold) and clear it!`. Po koupi (`zony[2] = 63`): `No room for a Breeding Den yet. Clear the glowing junk…`, svítí jen `Zone_2/Junk_4`. Po jeho odklizení `Your pets are grown up. Open Build and add a Breeding Den (300 gold)!`, náhled v Build stojí na (−14, −16) a před dveřmi nic neleží. *(starý snímek smazán 24. 12.)*
    - **Parcela bez úklidu:** uklizená startovní parcela zastavěná druhou farmou na (24, −38), jeden Junior: `Your land is full. Walk to a "Buy land" sign and buy the next parcel (50 gold)!` (bez „and clear it“, výběh se na novou parcelu vejde hned).
    - **První souboj před farmou:** Junior, aréna, `patro = 0`, zralá úroda a 50 jídla: rada je `Your pet is ready to fight! Open Battle and beat Tower Floor 1.` Po výhře následuje sklizeň a krmení.
    - **Kříženec:** hotové vejce Vapurr, volno v ohnivém i vodním výběhu: okno Build píše `Pick a Fire or Water habitat with a free spot for your pet.` a Place je na obou. S plnými výběhy rada `No free Fire or Water habitat. Build one or upgrade one first.` *(starý snímek smazán 24. 12.)*
    - **Výzvy u arény:** dveře arény (34, −27), plevel na (34, −42). Na (34, −38) je zapnutá jen `Dig` (aréna je mimo dosah), na (34, −35) jen `Battle` (dveře 7,2, plevel 7,3), po odchodu na (34, −44) je `Dig` zase zapnutá.
    - **Rada přes svět:** pruh rady má plný podklad, cedule parcel pod ním neprosvítají.
    - **Farma se nepřestavuje:** při krmení ve složce `Obsah` nepřibude nový model `Farma` ani jediný díl. Při sklizni a zasazení se vymění jen `Cedule_1` (2 díly) a rostliny v `Uroda_1`. Po stavbě druhé farmy vznikne model jednou a nový domek vyroste od země (výška dílu 2,2 → 3,0 → 2,9 během 0,5 s), starý stojí.
    - **Telefon** (simulovaný iPhone 16): všechny nové texty se vejdou na dva řádky (`TextFits` pravda, nejdelší má 91 znaků), svítící kusy jsou vidět. *(staré snímky smazány 24. 12.)*

## T23 Souboj v aréně

Souboj je vidět přímo v aréně: `Systems/Souboje` staví podoby (`Arena.obsadit`, model `Fight` v modelu `Arena`, štítek `ArenaFight`) a každý tah zapíše do atributů, `Controllers/Zapas` z nich dělá pohyb, čísla a pruhy životů u majitele i hosta. Výsledek počítá jen server. Zkušební profil: `ServerStorage.Test:Invoke("profil", { arena = { o = 1, x = 30, z = 15 }, patro = 0, habitaty = …, tvorove = … })`.

1. **Výběr:** Battle → řádky seznamu jsou vysoké 68 a tlačítko Fight 124 × 58. Na simulovaném iPhonu 16 má Fight 86 × 40 px.
2. **Začátek:** Fight → okno se zmenší na pruh u dolního okraje (životy obou, poslední tah, Strike a Element Blast přes celou výšku pruhu, křížek) a kamera se podívá do arény od brány. Vlevo stojí mazlíček hráče ve své fázi a velikosti, vpravo soupeř z věže, dívají se na sebe. Nad oběma je jméno s úrovní a pruh životů. Skutečný mazlíček zůstává ve výběhu.
3. **Velikosti:** mládě, junior a dospělý mají v aréně stejný krok jako ve výběhu (`Tvorove.krokVzhledu`: 0,120 · 0,165 · 0,212 pro úrovně 1, 5 a 9). Soupeř je o 2,5 % za patro větší. Každý stojí nosem 1,5 studu od středu, takže malí jsou blíž u sebe. Kamera couvne podle velikosti a pruhy životů zůstanou pod zlatem a tlačítkem Harbor.
4. **Tah:** Strike nebo Element Blast → mazlíček skočí k soupeři a vrátí se, soupeř se otřese a bíle blikne, vyletí číslo poškození a pruh životů klesne. Potom totéž udělá soupeř. Číslo je stejné jako ve zprávě serveru (`dal`, `dostal`): živlový útok má barvu živlu útočníka, silný zásah je větší a má vykřičník, slabý je menší a šedý.
5. **Výhra:** soupeř se rozpadne na kostičky ve svých barvách, nad arénou hvězdy a konfety, mazlíček poskakuje. V pruhu je výsledek větším písmem a asi po vteřině Continue.
6. **Prohra:** mazlíček se zmenší a zmizí v obláčku, soupeř si poskočí. V pruhu je `Defeated...` s jednou radou.
7. **Boss:** na 11. patře má soupeř zlatý nápis `Tower Boss`, zlatou korunku s rubínem a měřítko 1,3. Vejde se do záběru i s pruhem životů.
8. **Konec:** Continue, křížek okna nebo jiná záložka pošle `SoubojKonec`: podoby zmizí v obláčku prachu, okno má zase 720 × 400 uprostřed, kamera se vrátí k postavě. Křížek uprostřed souboje souboj ukončí. Útok po konci nic nezmění.
9. **Přesun arény při souboji** (`Presunout("arena", 1, o, x, z)`): podoby se hned postaví v nové aréně se stejnými životy a kamera se přesune. Po dobojování zůstane poražený schovaný i po přesunu.
10. **Plameny:** když hráč stojí u arény a běží souboj, ohně na předních pilířích hoří asi dvakrát výš (`Controllers/Pohyby`).
11. **Host** (dva klienti, `Cestovat("navsteva", -1)`): vidí podoby, pruhy životů, stejná čísla poškození i konec. Jeho kamera a okna se nemění. Po Continue majitele a po odchodu majitele ze hry nezůstane v aréně ani ve Workspace žádný `Fight`, `FightEffect` ani `FightCube`.
12. **Telefon** (simulovaný iPhone 16, 733 × 391): pruh je u dolního okraje bez dlaždic, Strike a Element Blast mají 100 × 81 px, Continue 203 × 53 px, křížek s pruhy pro prst 40 × 40 px. Celý souboj jde odehrát klepáním.
13. **Výkon a konzole:** podoby přidají 60 až 95 dílů jen po dobu souboje, snímků za 3 s je se soubojem stejně jako bez něj. V konzoli není chyba z `Zapas`, `Souboje`, `Arena` ani `Hud`.

## T24 Líhnutí

Vylíhnutí je krátká scéna u věže. Server po `Tvorove.vylihnout` pošle všem zprávu `Lihnuti` (majitel, ostrov, hnízdo, druh, habitat, id mazlíčka, `novy`) a `Controllers/Lihnuti` ji přehraje jen z dílů na klientovi ve složce `Workspace.HatchScene`. O druhu, habitatu i tom, jestli je druh nový, rozhoduje server; scéna nic nemění. Zkušební profil: `ServerStorage.Test:Invoke("profil", { hrad = 2, habitaty = …, tvorove = {}, objevene = {}, lihen = { druh = "ohnivy", konec = os.time() - 1, cas = 10 }, lihen2 = …, lihen3 = … })`. Zpomalení jen ve Studiu: `workspace:SetAttribute("HatchSceneSpeed", 0.2)` (0 scénu zastaví).

1. **Cesta hráče:** Nests → `Hatch!` → otevře se Build s tlačítkem `Place` nad vhodným habitatem → Place. Build se zavře, Hud je zpět a scéna začne. *(staré snímky smazány 24. 12.)*
2. **Praskliny (0 až 0,9 s):** kamera přejede před věž na vejce, vejce se kývá, třikrát poskočí a pokaždé přibudou svítící praskliny (12, 20 a 28 dílů `Crack`) se zvukem `prasklina` v časech asi 0,25 · 0,5 · 0,75 s. Vejce je celé pod nápovědou. *(starý snímek smazán 24. 12.)*
3. **Výbuch (0,9 s):** skořápka se rozletí do stran (žádný díl neletí do kamery) a do 0,7 s zmizí, bílý záblesk, hvězdy v barvách živlů a zlaté, zvuk `lihnuti` jednou. *(starý snímek smazán 24. 12.)*
4. **Mládě a jméno (0,9 až 1,9 s):** z hnízda vyskočí mládě (fáze Baby, dvakrát větší než ve výběhu), stojí nad okrajem hnízda a poskakuje. Nad ním je jméno druhu a vzácnost v její barvě (Common, Uncommon, Rare, Epic). U druhu, který hráč ještě neměl, je nahoře zlaté `New!`; u známého druhu chybí. Celý sloupec od `New!` po nohy je mezi nápovědou a dlaždicemi. *(staré snímky smazány 24. 12.)*
5. **Let domů (1,9 až 2,55 s):** mládě obloukem doletí do zvoleného habitatu a zmenší se na skutečnou velikost, kamera se za ním otáčí. Skutečný mazlíček je do dopadu schovaný (`LocalTransparencyModifier = 1`), po dopadu se objeví s hvězdami. *(starý snímek smazán 24. 12.)*
6. **Konec (2,75 s):** `Workspace.HatchScene` i `PlayerGui.HatchScene` zmizí, kamera je `Custom`, cíl `Humanoid`, zorné pole 70. Do dvou vteřin dohoří i hvězdy (`HatchEffect`), ve Workspace nezůstane nic navíc a žádný díl mazlíčků není schovaný.
7. **Boční hnízda:** z hnízda 2 a 3 kamera zabírá vejce z vnější strany věže, zbytek je stejný.
8. **Všechny druhy:** Cindrake, Puddlefin, Mossback, Zephyrl a kříženec (Vapurr, Bloomtail, Magmaw, Dunerake, Voltail nebo Frostnip) mají vejce, hvězdy a štítek ve svých barvách.
9. **Přeskočení:** klik nebo klepnutí kamkoli během scény (`Click to skip` / `Tap to skip` nad dlaždicemi) ji hned ukončí: mazlíček stojí v habitatu, kamera je zpět, zvuk `lihnuti` zazní nejvýš jednou.
10. **Dvě líhnutí těsně po sobě** (druhé do 0,6 s): první scéna hned skončí a její mazlíček je vidět, druhá se přehraje celá. Ve Workspace není nikdy víc než jedna složka `HatchScene`.
11. **Host** (dva klienti, `Cestovat("navsteva", -1)`, host stojí u věže): vidí praskliny, výbuch, mládě se štítkem i let, slyší zvuky do 90 studů. Jeho kamera zůstává `Custom`, nemá vrstvu pro přeskočení a po scéně u něj nic nezůstane. Dál než 260 studů od věže se scéna nehraje. *(starý snímek smazán 24. 12.)*
12. **Telefon** (simulovaný iPhone 16, 733 × 391): Nests → `Hatch!` → `Place` jde klepnutím, štítek s `New!` je pod nápovědou a mládě nad nápisem `Tap to skip`, klepnutí scénu přeskočí, po scéně je zpět dotykové ovládání. *(staré snímky smazány 24. 12.)*
13. **Výkon a konzole:** scéna má ve vrcholu 100 až 112 dílů, snímků za 3 s je se scénou stejně jako bez ní. V konzoli není chyba z `Lihnuti`, `Vajicko`, `Hrad` ani `Tvorove`.
14. **Zvuky souboje** (T23, `Controllers/Zapas` přes `Zvuky.hrat`): každý zásah hraje `uder`, zásah s násobkem nad 1 `uderSilny`, pod 1 `uderSlaby`; po rozpadu soupeře `vyhra`, při porážce `prohra`, na začátku souboje s bossem `boss`. Host je slyší do 70 studů od arény.

## T25 Krmení, dorůstání a nový ostrov

Tři okamžiky, které dřív proběhly skoro bez povšimnutí. Server po `Tvorove.nakrmit` pošle všem zprávu `Krmeni` (majitel, ostrov, habitat, mazlíček, druh, úroveň před a po, `mera`) a po odklizení posledního kusu mostu zprávu `Odemceno` (majitel, ostrov, číslo, povrch). `Controllers/Krmeni` a `Controllers/NovyOstrov` je přehrají jen z dílů na klientovi (`Workspace.PetCare`, `Workspace.IslandScene`); o jídle, úrovni, fázi i ostrově rozhoduje server. Společné kousky scén (kamera zpět, přeskočení, částice) jsou v `client/Sceny.luau` a používá je i `Lihnuti` (po úpravě znovu projdi T24 kroky 1 až 3). Zkušební profil: tři habitaty úrovně 3, Cindrake `level = 3, xp = 120` (jedno krmení → Junior), Mossback `level = 6, xp = 600` (jedno krmení → Adult), Magmaw `level = 2, xp = 40` (jedno krmení → Lv 3 ve stejné fázi), `jidlo = 9000`, `mosty = { 0, 0, 1, -1, -1, -1, -1 }`; poslední kus mostu odklidí `Test:Invoke("uklid", { most = 3, kus = 1 })`, hráč musí stát u něj. Pro Frost potom `mosty = { 0, 0, 0, 0, 0, 0, 1 }` a `{ most = 7, kus = 1 }`. Zpomalení jen ve Studiu: `workspace:SetAttribute("PetCareSpeed", 0.2)` a `IslandSceneSpeed` (0 scénu zastaví).

1. **Krmení ve světě:** Collection → `Feed` (nebo zpráva `Nakrmit`). Před mazlíčka spadne bobule (dopad 0,26 s), mazlíček k ní poskočí, sní ji (zmizí do 0,76 s), poskočí radostí a vyletí růžové srdíčko. Zvuk `krmeni` jednou. Okno Collection zůstává otevřené. *(starý snímek smazán 24. 12.)*
2. **Nová úroveň ve stejné fázi:** k srdíčku přibude zlatý štítek `Lv 3` nad hlavou (asi 1,3 s) se šesti zlatými jiskrami a zvukem `level`. Karta na HUD se neukáže. *(starý snímek smazán 24. 12.)*
3. **Dorůstání (Baby → Junior, Junior → Adult):** mazlíček zůstane ve staré podobě, rozzáří se (0,32 s), smrskne se a v čase asi 1,6 s vyskočí v nové podobě a velikosti s kruhem hvězd v barvách živlu, zvukem `rust` a štítkem `Grew up!` + název fáze nad hlavou (2 s). Nová podoba není vidět dřív než při výskoku a žádný díl mazlíčka nezůstane stranou (měřeno: 0 dílů dál než 8 studů od těla po celou dobu). *(staré snímky smazány 24. 12.)*
4. **Karta na HUD (jen majitel):** `GrowCard` s obrázkem staré a nové fáze, větou `<jméno> grew into a Junior!` a řádkem `Baby → Junior`, 2,6 s. Je pod nápovědou; při otevřeném okně je nad oknem a nezakrývá jeho titulek. *(starý snímek smazán 24. 12.)*
5. **Čtyři krmení těsně po sobě přes hranici fáze** (odstup 0,12 s): nejvýš jedna bobule najednou, tři srdíčka, jedna karta, zvuky `krmeni` a `rust` po jednom. Po 4,5 s není ve Workspace `PetCare` ani `CareEffect`, v PlayerGui není `GrowCard`, mazlíček nemá atributy `Rezie`, `Roste` ani `RosteOd`.
6. **Sousedé a výběh:** při změně úrovně server vymění jen model krmeného mazlíčka (`Habitat_<id>` i ostatní `Tvor_<id>` zůstávají stejné instance, podpis výběhu neobsahuje úroveň). Soused při krmení nezmizí ani neposkočí. Vylíhnutí nového mazlíčka výběh dál přestaví celý (T24).
7. **Odemčení ostrova (majitel doma):** po odklizení posledního kusu mostu kamera vyletí nad most (0,55 s), doletí k dominantě nového ostrova (2,05 s), v čase 1,25 s nad ní vyskočí nápis se jménem ostrova a `New island unlocked!`, u konce mostu vystřelí konfety, kamera se vrátí k hráči (3,25 s): `Custom`, cíl `Humanoid`, zorné pole 70. Nápis svítí 3,6 s, složka `IslandScene` zmizí do 5 s a nezůstane žádná kotva `IslandEffect`. Nápis je celý pod nápovědou. *(staré snímky smazány 24. 12.)*
8. **Přeskočení:** klik nebo klepnutí kamkoli během průletu (`Click to skip` / `Tap to skip`) hned vrátí kameru; nápis a konfety doběhnou ve světě.
9. **Kdy průlet není:** hráč staví (Build), je mimo svůj ostrov, nebo už běží jiná scéna s kamerou. Nápis a konfety se ukážou i tak.
10. **Host** (dva klienti, `Cestovat("navsteva", -1)`): vidí bobuli, srdíčka, záři, výskok i štítky `Lv` a `Grew up!`, do 70 studů slyší `krmeni`, `level` a `rust`. Nemá kartu. Při odemčení vidí nápis a konfety, jeho kamera zůstává `Custom` a nemá vrstvu pro přeskočení. Po efektech u něj nic nezůstane. *(staré snímky smazány 24. 12.)*
11. **Telefon** (simulovaný iPhone 16, 733 × 391): `Feed` jde klepnutím, karta je pod nápovědou, při otevřeném okně Collection u jeho horního okraje vedle titulku. Při průletu je nápis ostrova uprostřed mezi nápovědou a dlaždicemi, `Tap to skip` pod ním nad dlaždicemi, klepnutí průlet ukončí a dotykové ovládání je zpět. *(staré snímky smazány 24. 12.)*
12. **Výkon a konzole:** krmení přidá nejvýš 7 dílů, dorůstání nejvýš asi 40 (kopie staré podoby) na 1,6 s; snímků za sekundu je s efektem stejně jako bez něj. V konzoli není chyba z `Krmeni`, `NovyOstrov`, `Sceny`, `Prochazka`, `Lihnuti`, `Tvorove` ani `Uklid`.

## T26 Vzhled světa a louka

Zkušební profil přes `ServerStorage.Test`, PC a simulovaný iPhone 16. Výsledky z 20. 12. jsou v [[Deník|deníku]] (12:25).

1. **Nový hráč:** překážky parcel nestojí v kmeni, v koruně ani v obvodovém plotě; cedule parcel a výzvy se nekryjí. Na volném trávníku za věží je pár trsů a kvítek.
2. **Všechno zarostlé** (`zony` samé 63, mosty 0): na Blossomu a Frostu drží překážky odstup od stromů, cedule úseku mostu nestojí v závalu.
3. **Všechno uklizené a prázdné:** Farmland má odstíny trávy, trsy a kvítka, Blossom okvětí a keříky, Frost ledové plotny a závěje. Složka `workspace.Meadow` má nejvýš 150 + 110 + 106 dílů. *(staré snímky smazány 24. 12.)*
4. **Stavba na louce:** postav výběh, farmu, arénu nebo chovnu na místo s trsy; do sekundy pod stavbou nic nezbyde. Po přesunu stavby se drobnosti na starém místě vrátí.
5. **Dominanty:** sněhulák na Frostu má ruce u těla, koruna třešně na Blossomu při pohybu kamery nebliká. *(starý snímek smazán 24. 12.)*
6. **Darovaná aréna a chovna** (starý profil s `arena = false`, `arenaZdarma = 0`): obě stojí aspoň 2 study od výběhů, farem, věže a cesty a mají volno před dveřmi. Velmi starý profil s pevnými pozemky: aréna (−22, 32), chovna (22, 5). Profil se třemi výběhy a čtyřmi farmami vlevo: aréna (17, 0), chovna (40, 0). *(starý snímek smazán 24. 12.)*
7. **Chůze:** od mola bránou věže, ke dveřím arény a chovny, přes oba mosty až na konec Frostu bez uvíznutí.
8. **Výkon:** snímků za sekundu je s loukou stejně jako bez ní (schovej `workspace.Meadow` u klienta a porovnej).
9. **Otevřené:** skutečný telefon a pohled hosta ve dvou klientech.

## T27 Přístav po přestavbě

> Historický scénář pro původní hudební hru. Od 22. 12. nahrazuje hru na deskách [[#T51 Blackwake Run|T51]]. U plachet, návštěv, ostatních scén a cesty domů dál ověřuj příslušné kroky níže.

Zkušební profil: dva mazlíčci úrovně 10 ve dvou výbězích, aréna, chovna, hotové vejce v hnízdě. Moduly `server/Systems/Pristav.luau`, `Pisen.luau`, `Vlajky.luau`, `shared/Nabrezi.luau`, `client/Controllers/Pisen.luau`.

1. **Cesta tam:** tlačítko **Harbor** vpravo nahoře. Postava stojí na svém výstupu čelem k varhanám, kamera je volná a stojí za ní (PC i telefon), tlačítko se změní na **Home**, pod ním je **Sails**, nahoře panel „Play a song with your steps.“ *(starý snímek smazán 24. 12.)*
2. **Vzhled:** kolem mola 16 kůlů, na každém druhém lucerna, mezi nimi šňůra praporků; za varhanami kamenná hradba a dvě věže s praporci; pod deskami tmavé pódium; vodní kolo má podpěru a nedotýká se lemu; u okrajů bedny a sudy. Při pohledu z boku okraj mola nebliká. `Harbor.Decor` má 156 dílů a 8 světel. *(staré snímky smazány 24. 12.)*
3. **Sólo melodie:** **Play**, kamera se zvedne nad desky. Šlápni na dvě různé desky, vodní kolo je zopakuje a přidá třetí (tři tahy po 1,1 s), pak všechny tři zopakuj. Panel napíše „Song complete! New sail pattern!“, tlačítko ukáže **Sails 1/36**, na člunu u mola je vlajka. Kroky se počítají z polohy postavy, server při nich nedostane žádnou zprávu. *(staré snímky smazány 24. 12.)*
4. **Okno Sails:** klepnutí na vlastněnou melodii ji vyvěsí (`Plachta("vzor", …)`, nejvýš jednou za sekundu), klepnutí na chybějící z ní udělá cíl (`Plachta("cil", …)`). Na telefonu se okno vejde a tlačítka mají plochu pro prst: Sails 99 × 42 px, Play 89 × 41, výzva u člunu 219 × 41, křížek 42 × 33. *(staré snímky smazány 24. 12.)*
5. **Scény z přístavu:** vylíhni vejce přes okno Nests: kamera zůstane u postavy, zazní zvuk. Nakrm mazlíčka v Collection: kamera se nehne. Nech doběhnout křížení: doma je u chovny vejce, žádná scéna. Spusť souboj v okně Battle: kamera ukáže arénu doma, panel melodie zmizí, po souboji se kamera vrátí za postavu. *(starý snímek smazán 24. 12.)*
6. **Návrat:** **Home**. Postava stojí u mola čelem do ostrova, kamera volná za ní. U mola vlaje vlajka se vzorem a výzva „Listen to …'s song“. Fungují výzvy Nests, Arena, Breeding Den a úsek mostu, Build se otevře a **Back** vrátí volnou kameru, `workspace.Meadow` existuje. *(starý snímek smazán 24. 12.)*
7. **Dva klienti** (`StudioTestService:ExecuteMultiplayerTestAsync(2, "x")` z datamodelu Edit): oba v přístavu vidí postavu i člun druhého. První dá **Play**, druhý **Join**. Vedoucí šlápne na dvě desky, druhý je obě zopakuje a přidá třetí (jinou než druhou), vedoucí zopakuje všechny tři. Oba mají melodii a vlajku. Kroky mimo pořadí se nepočítají. **Again** prohodí role. Když první změní vzor, druhý vidí na jeho člunu novou plachtu. Návštěva z mola přenese hosta na ostrov hostitele, hostitel ho tam vidí; mimo molo se návštěva neprovede. V místním testu mají hráči záporná id: výzva u vlastního člunu má psát **Sail home**, u cizího **Visit Player2's island**.
8. **Odmítnutí:** vzor melodie, kterou hráč nemá, neexistující klíč, číslo, NaN, tabulka, text dlouhý 140 000 znaků, cíl už vlastněné melodie, neznámý příkaz, návštěva s NaN, textem, nekonečnem nebo neexistujícím id a `Cestovat` bez argumentu nic nezmění. 60 změn vzoru naráz provede jednu, 3620 za 3 s dvě, ze 40 cest naráz projdou nejvýš čtyři.
9. **Otevřené:** skutečný telefon, zvuky poslechem, tři a více hráčů (přednost po dohraném kole), plné molo osmi člunů.

## T28 Plný server

Cíl: osm hráčů s plnými ostrovy nezpomalí klienta ani server a zpráva `Stav` nezasekne snímek. Jak měřit: jedno Studio, běžný Play. Měřicí kopie hry vzniká mimo repozitář nástrojem z [[Deník|deníku]] 20. 12. (obalí smyčky `RunService` a posluchače zpráv měřením času, zdroj hry nemění).

1. **Profil:** přes `ServerStorage.Test` nastav plný profil: 24 uklizených parcel, hotové mosty, 6 habitatů úrovně 3 po čtyřech mazlíčcích na třech ostrovech, 4 farmy úrovně 3 s úrodou, aréna, chovna s křížením, tři vejce ve věži. `Workspace` má na serveru asi 8 900 instancí.
2. **Osm ostrovů:** skriptem na serveru zkopíruj složky `Obsah` a `Islands` z `Ostrov_1` do `Ostrov_2` až `Ostrov_8` (posunuté o rozdíl pivotů, atributy typu `CFrame` také) a nastav jim `VlastnikId`. `Workspace` má asi 32 600 instancí a 29 700 dílů. Konzole bez chyb. Klientské smyčky cizí ostrovy vidí jako skutečné; zátěž serveru za osm skutečných hráčů se tím neměří.
3. **Klient v klidu, 30 s:** 60 snímků za sekundu, nejdelší snímek do 25 ms, smyčky skriptů dohromady do 1 ms na snímek (PC z měření: 0,73 ms).
4. **Chůze, 30 s:** středem ostrova, po mostě na Blossom a zpět (cesta z = 1 ve světě od x 345 do 536). 60 snímků za sekundu, nejdelší snímek do 25 ms.
5. **Souboj s bossem a líhnutí, 30 s:** průměr 60 snímků za sekundu, nejdelší snímek do 40 ms.
6. **Přístav:** **Harbor**, 15 s pohled z mola na všechny ostrovy: 60 snímků za sekundu.
7. **Zpráva `Stav`:** server pošle pětkrát obnovu (`Test:Invoke("passy", true)`) se zavřenými okny. Posluchač v `Hud.luau` trvá pod 1 ms a snímek po zprávě není delší než ostatní (do 20 ms na PC). Zopakuj s jedním mazlíčkem.
8. **Okna po opravě:** otevři Collection: 24 řádků. Se zprávou beze změny a se změnou zlata se seznam nepřekreslí, po změně úrovně mazlíčka ukáže novou úroveň. Battle má 24 tlačítek Fight a správného soupeře.
9. **Server:** 30 s v klidu drží 60 kroků za sekundu, `HeartbeatTimeMs` pod 1 ms, odeslaná data v klidu pod 1 kB/s na klienta. Obnova ostrova beze změny nepřidá ani neubere žádnou instanci.
10. **Simulovaný iPhone 16:** kroky 3 a 4. Simulace běží na procesoru a grafice PC, skutečný výkon telefonu neukáže.
11. **Otevřené:** skutečný telefon, osm skutečných klientů (zátěž serveru a sítě), `StreamingEnabled` v cloudovém místě.

## T34 Hnízda s vejci na skalkách v moři

Nápad autora N7. Pravidla `shared/Skalky.luau`, stavba a vydání vejce `server/Systems/Skalky.luau`, odpočet u hráče `client/Controllers/Skalky.luau`.

1. Po startu je ve `workspace.EggRocks` 20 skalek (v každé mezeře mezi ostrovy dvě, v poslední čtyři), žádná nepřekrývá ostrov, most, kulisu ani trasu člunu. Z břehu domovského ostrova jsou vidět nápisy dvou nejbližších mezer se všemi čtyřmi živly.
2. Nový hráč před prvním vejcem vidí u hnízda `Hatch your first egg first` a výzva je vypnutá.
3. Hráč s prvním vejcem za sebou doplave ke skalce: nápis `Swim over and take an egg!`, výzva `Take egg`. Po vzetí má vejce v náruči, hnízdo je prázdné, nápis odpočítává `New egg in 7:59` a stejně odpočítávají všechny skalky téhož živlu. Ostatní živly píšou `Carry your egg home first`.
4. Hráč donese vejce do brány věže: vejce leží v hnízdě věže a líhne se. Když jsou hnízda věže plná, nese ho dál.
5. Server vejce nevydá hráči, který už vejce nese, stojí dál než 18 studů, čeká na obnovu živlu nebo nemá první vejce. Jiný hráč má vlastní čekání a totéž hnízdo vidí plné.
6. Asi v jednom případě z dvanácti leží v hnízdě vejce křížence s tím živlem a nad hnízdem se ukáže `Lucky find!`.
7. Na skalku se dá vyplavat po šikmém nájezdu bez skoku; vejce jde vzít i z vody u břehu. Na vzdušném útesu stačí vylézt na spodní stupeň.
8. Starý profil bez pole `skalky` má všechna hnízda plná. Nesmyslné hodnoty v profilu se zahodí, čekání delší než hodina se zkrátí na hodinu.
9. Simulovaný iPhone 16 a skutečný telefon: výzva jde stisknout prstem při plavání.

## T32 Ikony sběru nad budovami, Collect All a výloha farmy

Zadání autora z 20. 12. (N1 a N5a): nad budovou se ukáže ikona, jakmile jde něco sebrat, a po kliknutí přiletí obrázky k počítadlu. Hromadný sběr tlačítkem `Collect` je pass `Collect All` (`Config.PASSY.SBER_VSEHO`, dokud je ID 0, platí všem). Klik na farmu otevře výlohu s plodinami podle úrovně farmy. Soubory: `Controllers/Sber.luau`, `Controllers/Vyloha.luau`, `Systems/Farma.luau`, `Systems/Tvorove.luau` (mince), `Systems/Passy.luau`. Zkušební profil: 6 výběhů úrovně 2 se dvěma mazlíčky a zlatem 0, 100, 500, 3 000, 6 000 a 12 000, 4 farmy úrovní 1, 2, 3, 1, aréna, chovna s hotovým křížením (`krizeni.konec` v minulosti) a vejce ve věži (`lihen.konec` v minulosti). Snímky foť z okna Studia: nástroj pro snímky vynechává popisky „vždy navrchu" (štítek s časem) a obrysy.

1. **Ikony:** nad zralou farmou poskakuje kostičková plodina s bílým obrysem, nad prázdnou farmou pytlík se sazenicí, nad rostoucí štítek s plodinou a časem (jen na pohled: zeď ho zakryje a klepnout se na něj nedá, výlohu otevře klik na farmu). Nad chovnou s hotovým křížením a před branou věže s vejcem k líhnutí se vznáší vejce. Aréna ikonu nemá.
2. **Sklizeň:** klik na ikonu, na domek, hlínu nebo rostliny farmy, klepnutí prstem i `E` u záhonu sklidí. Obrázky plodiny přiletí obloukem k počítadlu `Food`, počítadlo poskočí a pod ním se ukáže štítek `+N`. Jídlo připisuje server (`Sklidit`), ikona zmizí hned a vrátí se, kdyby server sklizeň odmítl.
3. **Sousední farmy:** z dálky se plochy pro prst překrývají. Platí ikona nejblíž místu kliknutí.
4. **Mince:** výběh má minci až po dvou minutách výdělku (nejméně 10 zlata), dvě mince od 40 % pokladny, tři při plné. Klik na minci vybere jen ten výběh, mince přiletí k `Gold` se štítkem `+N`.
5. **Collect bez passu** (sestavení s nenulovým ID a `Test:Invoke("passy", false)`): tlačítko je fialové se zámkem a otevře záložku `Passes` s kartou `Collect All`. Zpráva `Vybrat` bez čísla výběhu na serveru nic nevybere.
6. **Collect s passem** (`passy`, true) nebo s ID 0: jedno klepnutí vybere zlato ze všech výběhů a sklidí všechny zralé farmy, obrázky přiletí k oběma počítadlům.
7. **Výloha:** klik na prázdnou farmu otevře panel `Farm N · Level X` se scénou skleníku (domek té úrovně, pult, tři plodiny). Pod každou plodinou je karta s cenou, časem a jídlem. Co úroveň farmy neumí, je šedé se zámkem a `Farm Lv 2` nebo `Farm Lv 3`. Jedno klepnutí na kartu zasadí a panel se zavře. Na rostoucí farmě panel ukáže zbývající čas a pruh. Zavře se křížkem, klepnutím vedle, odchodem, otevřením okna a stavbou.
8. **Okno Farm:** za kartami je skleník podle nejvyšší úrovně farmy. `Plant <plodina> xN · cena` osází všechny prázdné farmy, které plodinu umějí a na které zlato stačí. `Harvest all (N)` sklidí všechny zralé farmy a je zdarma.
9. **Blíž vyhrává:** u dveří arény otočených k farmě (postava 4 study ode dveří, 5 studů od záhonu) otevře `E` okno `Battle`. U záhonu dál než 6 studů ode dveří je výzva dveří arény i chovny vypnutá a `E` sklidí farmu. Totéž platí u dveří věže a chovny, u branky výběhu a u překážky.
10. **Host:** na cizím ostrově vidí zralé plodiny a mince bez obrysu, bez ploch pro prst a bez výzvy `E`. Klik na cizí minci nic nevybere (server porovná hráče s majitelem).
11. **Telefon:** na simulovaném iPhonu 16 mají ikony plochu aspoň 44 px, výloha leží mezi horní řadou počítadel a dlaždicemi, její křížek, karty a `Harvest` mají aspoň 44 px. V okně Farm mají hromadná tlačítka aspoň 44 px.
12. **Starý profil:** farmy bez úrovně a výběhy s původním půdorysem ukážou ikony i mince stejně. Otočená farma nebo výběh (`r`) má ikonu a minci nad sebou.
13. **Dva klienti a skutečný telefon:** host na ostrově druhého hráče a klepnutí rukou.

## T31 Panel výběhu, okno My Pets a kniha sbírky

Nápady autora N5b a N5d z 20. 12. ([[Nápady]]). Klientské soubory `Controllers/VybehPanel.luau`, `Controllers/Mazlicci.luau`, `Controllers/Kniha.luau`, hod jídla v `Controllers/Krmeni.luau`. O dávce, jídle a úrovni rozhoduje dál server (`Tvorove.nakrmit`), čísla se neměnila.

1. **Otevření panelu:** klik myší nebo klepnutí kamkoli do vlastního výběhu otevře u kraje obrazovky panel `<živel> Habitat`. Stojí na opačné straně, než je výběh, a domek výběhu dostane bílý obrys. Totéž udělá `E` u branky (výzva `Pets`). Panel se neotevře, když je otevřené okno, stavba, výloha farmy nebo běží scéna s vlastní kamerou. Na cizím ostrově výzva ani klik nejsou.
2. **Řádek mazlíčka:** portrét, jméno s fází (`Junior Vapurr`), `Lv 5`, pruh s čísly `120 / 500 XP` a tlačítko `Feed (100)`, kde číslo je dávka jídla (`20 × úroveň`, nejvýš tolik, kolik hráč má). Mazlíček na úrovni 10 má zlatý pruh `MAX LEVEL` a místo tlačítka nápis. Hlavička ukazuje zásobu jídla, patička `Pets 3/4` a `Upgrade`, které panel zavře a otevře kartu výběhu v Build (u nejvyšší úrovně `Max level`).
3. **Hod:** po `Feed` vyletí bobule z pravé ruky postavy obloukem do výběhu, mazlíček se k ní otočí, dojde, sní ji (zvuk, drobky, srdce) a zůstane stát tam, kde dojedl. Pruh v panelu se posune, při nové úrovni začne od nuly.
4. **Držení:** držené tlačítko krmí znovu každých 0,5 s, dokud hráč nepustí nebo nedojde jídlo. Další bobule dopadají vedle první, najednou jsou ve vzduchu nejvýš tři. Bez jídla je tlačítko šedé a patička na chvíli řekne, že jídlo roste na farmě.
5. **Hranice fáze z panelu:** Baby na úrovni 3 těsně před 4 a Junior na úrovni 6 těsně před 7. Jedno `Feed` spustí dorůstání (`Grew up!`, karta `<jméno> grew into a Junior!` nebo `an Adult!`), řádek v panelu změní jméno fáze a dávku.
6. **Mince:** klik na minci nad plným výběhem vybere zlato jako dřív, i když je panel otevřený. Panel se sám zavře, když hráč odejde dál než 55 studů, otevře okno nebo stavbu.
7. **Okno My Pets:** dlaždice `Pets` (dřív Collection) otevře okno `My Pets`. Nahoře počet mazlíčků a jídlo, tlačítko `Breed` (s hotovým vejcem `Collect`) a tlačítko `Book 7/10`. Karta má portrét, `Junior Vapurr · Lv 5`, pruh s čísly, kolik úrovní chybí do další fáze, domov, terčík a `Feed`. Terčík okno zavře, otočí postavu i kameru k mazlíčkovi, ukáže nad ním na 5 s šipku a do 45 studů otevře jeho panel. Na dotykovém zařízení se výchozí kamera do půl sekundy vrací, proto tam kamera mazlíčka 3,5 s sleduje místo postavy a po kroku nebo po uplynutí doby se vrátí. Seznam s 24 mazlíčky drží jen 5 karet a při posunu je přepisuje.
8. **Kniha:** `Book` otevře dvoustranu knihy. Objevený druh je barevně s dospělou podobou, vzácností, živly, `You have N`, způsobem získání a čísly. Neobjevený je tmavá silueta `???` s `Not discovered yet`, vzácnost, živly a způsob získání zůstávají: u základních druhů `Shop or the sea nests`, u kříženců `Breed a Fire pet with an Air pet at the Breeding Den`. Šipky listují po dvou stranách (5 dvoustran), `< My Pets` vrací na seznam. Počítadlo zkus s 0, 4 a 10 objevenými.
9. **Nový objev:** po vylíhnutí druhu, který hráč ještě neměl, má dlaždice `Pets` 20 s odznak, tlačítko knihy žlutě pulzuje se štítkem `NEW!`, kniha se otevře na jeho straně a strana má razítko `NEW!`. Po prohlédnutí zvýraznění zmizí. První stav po připojení nic nezvýrazní.
10. **Rady:** rady o krmení říkají `Tap a habitat or open Pets`. Hráč s vejcem v náruči, který už má mazlíčky, čte `Carry your egg to the tower!`, s plnými hnízdy `All tower nests are busy…`. Hráč s aspoň jedním Juniorem, prázdnými hnízdy a vejcem čekajícím na některé skalce čte `Egg nests wait on the rocks in the sea…` vždy, když jiná rada není, a 15 s z každých 45 s, když rada jen říká čekat (zlato, úroda, šetření). Nový hráč bez Juniora ji nevidí.
11. **Telefon:** na simulovaném iPhonu 16 má `Feed` v panelu aspoň 86 × 44 px a křížek 44 × 44 px, panel se čtyřmi mazlíčky se vejde nad dolní okraj (posune se výš přes horní řadu) a nápisy na tlačítkách zůstávají na jednom řádku. V okně My Pets a v knize mají terčík, `Feed`, `Book`, `Breed` a šipky plochu pro prst 40 px jako ostatní okna (`prst` v `Hud.luau`). Kniha se vejde do okna.
12. **Výkon:** s 24 mazlíčky a otevřeným oknem My Pets nesmí snímek po zprávě `Stav` na PC přesáhnout 20 ms; totéž s 1 mazlíčkem.
13. **Starý profil a host:** profil bez `objevene` otevře knihu s 0 objevenými. Na cizím ostrově host vidí hod jídla majitele, panel ani výzvu nemá.
14. **Skutečný telefon a dva klienti:** klepnutí rukou a pohled hosta na krmení.

## T35 Příběh se strážci

Od 0.45.0 platí místo kroků 1, 3, 5 a 6 [[#T75 Tři dungeony a král (0.45.0)|T75]].

Nápad autora N6. Etapy a strážci jsou v `shared/Boj.luau` (`Boj.etapa`, `Boj.nazev`), souboj v `server/Systems/Souboje.luau`, trofeje v `server/Systems/Pribeh.luau`. Postup je v profilu jako `patro` (číslo poslední vyhrané etapy, 0 až 13) se značkou `pribeh = 1`.

1. Okno Battle píše u další etapy kapitolu a zkoušku (`Farmland 2/4 · Trial 2`), u čtvrté, osmé a dvanácté etapy jméno strážce (`Old Thornback · Guardian of Farmland`), u třinácté `The Ember King · The Old Tower`.
2. Po stisku Fight stojí v pruhu souboje jedna věta příběhu. Strážce má v aréně korunku, je větší a nad hlavou má své jméno místo druhu a úrovně.
3. První výhra nad strážcem: krátká věta (`Old Thornback bows!`) s odměnou, 3 gemy (král 5), vejce druhu strážce do volného hnízda. Zkouška dává 1 gem a zlato 60 × číslo etapy. Opakovaná výhra dává čtvrtinu zlata a nic dalšího.
4. Na zadní zdi arény stojí čtyři podstavce. Po výhře nad strážcem na jeden přibude zlatý pohár s kamenem v barvě strážce a jeho jménem; po přesunu arény se trofeje přesunou s ní. Návštěva je vidí.
5. Starý profil z doby věže (bez `pribeh`): patra 1 až 3 zůstanou, 4 → 5, 5 → 6, 6 → 7, 7 → 8, 8 → 9, 9 → 10, 10 → 11, boss (11) → 13. Profil se značkou se nepřepočítává.
6. Síla strážců podle simulace (`Boj.luau`, komentář): na Old Thornbacka stačí ohnivý na úrovni 4 nebo jakýkoli vzdušný, vodní nestačí; Lady Petalwing chce křížence na úrovni 7; Frostjaw křížence na úrovni 10; král je stejný jako dřívější boss.
7. Telefon: název etapy a věty v pruhu souboje se vejdou (`TextFits`), jméno strážce nepřekrývá horní řadu.

## T29 Vnitřek výběhů podle živlu

Zadání z 20. 12.: mazlíčci nemají stát na hladkém talíři. `shared/Vybehy.luau` přidává do `Krajina.habitat` vzor na podlahu, drobnosti u bočních plotů a na úrovni 3 dominantu v zadním pruhu: Fire popraskanou kůru se žhavými spárami a sopku, Water mělké jezírko s lekníny a vodopád, Earth mech, pěšinu, kořeny, houby a obří muchomůrku, Air dlážděnou větrnou růžici, větrníky a horkovzdušný balón. Výška podlahy, půdorys a pravidla stavby se nemění.

1. **Galerie v Edit:** z příkazové řádky Studia postav `Krajina.habitat` pro 4 živly × 3 úrovně s novým i původním půdorysem (`puvodni = true`). Žádná varianta nehlásí chybu, každý živel má jiný vzor a dominanta stojí vedle kulisy u zadního plotu.
2. **Počty dílů:** model `Home.Inside` má na úrovni 1 nejvýš 40 dílů a na úrovni 3 nejvýš 80. Žádný díl v něm nekoliduje a nezachytí dotyk ani klik (`CanCollide`, `CanTouch`, `CanQuery` vypnuté).
3. **Play, šest výběhů úrovně 3 se čtyřmi mazlíčky:** mazlíčci chodí po vzoru a jsou vidět, cedulka se živlem a obsazeností je čitelná, hra drží 60 snímků za sekundu.
4. **Mince a ikony:** mince nad plným výběhem je vidět zepředu i zezadu přes dominantu a klik na ni vybere zlato. Panel výběhu se otevře brankou jako dřív.
5. **Pohyb:** lekníny, větrníky, plamen sopky a dým se hýbou (jména dílů zná `Controllers/Pohyby`), zbytek stojí.
6. **Náhled stavby:** v Build má náhled výběhu stejný vnitřek jako postavený výběh.
7. **Telefon:** na simulovaném iPhonu 16 a skutečném telefonu je vzor čitelný a hra plynulá.

## T30 Pokládání staveb zblízka a otáčení

Nápad autora N4. Pravidla otočení jsou v `shared/Stavby.luau` (`Stavby.otoceni`, `Stavby.smerDveri`, `Stavby.svet(..., r)`), pokládání v `client/Stavba.luau`, server v `server/Systems/Budovy.luau`. Profil má u habitatu, farmy, arény a chovny pole `r` (0 až 3 čtvrtotáčky), starý profil bez něj se načte jako 0.

1. **Výběr stavby:** v Build po volbě stavby (u výběhu po volbě živlu) kamera sjede k místu, celé menu se smrskne na pruh `Drag it where you want it. Green fits, red does not.` a stavba stojí na místě jako průhledný náhled celého modelu na zelené desce.
2. **Tažení:** náhled jde táhnout myší i prstem. Na volném místě je deska zelená a štítek píše stavbu a cenu (`Earth Habitat · 150 gold`, u přesunu `Move here`). Na obsazeném místě, u břehu, na cestě, na cizí parcele nebo přes nepořádek je deska červená, štítek píše důvod a tlačítko ✓ je šedé. Náhled nejde vytáhnout za břeh.
3. **Kraj obrazovky:** držení taženého náhledu u kraje obrazovky posouvá kameru po ostrově. Na telefonu se kraj měří od bezpečné plochy, ne od výřezu. Po puštění se kamera vystředí na náhled.
4. **Kolečko a dva prsty:** kolečko myši a štípnutí dvěma prsty přibližují a oddalují.
5. **Otáčení:** kulaté tlačítko ↻ a klávesa R otočí náhled o čtvrt otáčky. Dveře arény a chovny, branka výběhu a vchod farmy míří tam, kam ukazuje náhled.
6. **Potvrzení:** ✓ postaví nebo přesune stavbu na místo náhledu se stejným otočením, kamera se vrátí na přehled ostrova. ✕ pokládání zruší a nic se nezmění. Tlačítka ✕ ↻ ✓ mají na telefonu aspoň 44 px a nepřekrývají se se štítkem ani s pruhem dole.
7. **Server:** `Postavit` a `Presunout` s otočením mimo 0 až 3 nebo s necelým číslem server odmítne. Přesun bez otočení nechá stavbě to, které měla. Čtyři druhy staveb ve čtyřech otočeních se postaví na místo, které hlásí `Stavby.svet`.
8. **Otočená aréna:** výzva `Battle` je u dveří otočené arény, zápasníci i kamera souboje stojí uvnitř arény, na PC i na nízké obrazovce telefonu jsou oba zápasníci a jejich životy nad panelem souboje.
9. **Otočená chovna:** rodiče při křížení stojí na polštářích otočené chovny, hotové vejce leží v jejím hnízdě.
10. **Starý profil:** profil bez `r` se načte se stavbami na stejných místech jako dřív.
11. **Příznak pro ostatní okna:** dokud hráč pokládá, má `PlayerGui.IslandBuilder` atribut `Placing = true` (`Stavba.poklada()`), po potvrzení, zrušení i zavření Build `false`.
12. **Skutečný telefon a dva klienti:** štípnutí rukou a pohled hosta na otočenou stavbu.

## T33 Ruiny arény a chovny

**Od 0.43.0 budova po odklizení posledního kusu nevyroste hned.** Zůstane rozbitá se čtyřmi hromádkami a hráč ji dostaví kladivem ([[#T66 Kostkové UI (0.43.0)|T66]], krok 21). Kde níž stojí, že po posledním kusu aréna nebo chovna vyroste, čekej to až po čtvrtém úderu.

Nápad autora N8. Aréna a chovna se nekupují: stojí na Farmlandu od začátku jako zarostlé ruiny a hráč je objeví postupem. Pevná místa jsou v `Stavby.RUINY` (aréna na třetí parcele vpravo, chovna na třetí parcele vlevo), vzhled v `shared/Ruiny.luau`, objevení v `Stavby.objevit` a `Budovy.objevit`, scéna v `client/Controllers/Objev.luau`. Profil má pole `ruiny`, `arena` a `chovna` jsou do objevení prázdné.

1. **Nový hráč:** od věže je vidět zarostlá ruina s nápisem `Old ruins`, druhá stojí dál vlevo. V profilu je `ruiny.arena = {1, 29, 6, r 1}` a `ruiny.chovna = {1, -28, 30, r 3}`, aréna ani chovna nejsou.
2. **Cedule parcely:** cedule parcely, na které ruina stojí, píše `Plot with old ruins · 100 gold` (chovna 250).
3. **Rada k aréně:** s mazlíčkem připraveným k boji rada vede ke koupi další parcely (`Old ruins wait further on your island. Buy the next plot…`), u parcely s ruinou `Something old stands on the next plot…` a po koupi `Clear the glowing junk on the old ruins to wake the Arena!`. Tři kusy nepořádku, které na ruině leží, svítí.
4. **Objevení arény:** po odklizení posledního ze tří kusů ruina zmizí, na jejím místě vyroste aréna, nad ní je nápis `Arena discovered!` s řádkem `It is yours now. Move it in Build whenever you like.`, majitel doma vidí asi třísekundový průlet kamery, který jde přeskočit klepnutím. Zlato se nestrhne, hráč dostane jen 5 zlata za každý kus.
5. **Objevení chovny:** totéž na třetí parcele vlevo po koupi parcel 4 až 6 a odklizení tří kusů; rada se ozve, až jsou dva mazlíčci dospělí.
6. **Okna bez stavby:** okno Battle bez arény píše `The Arena is still hidden` a tlačítko pro stavbu nemá; okno Breed bez chovny píše `The Breeding Den is still hidden`.
7. **Build:** dlaždice Arena a Breeding Den jsou do objevení neaktivní s textem `Not found yet`, po objevení `Built`. Náhled jiné stavby přes ruinu nebo před jejími dveřmi je červený s důvodem `Old ruins stand here. Clear around them first.` a server takovou stavbu odmítne. Požadavek `Postavit` na arénu nebo chovnu bez zásoby server odmítne a zlato nevezme.
8. **Přesun po objevení:** objevenou arénu i chovnu jde v Build přesunout a otočit jako každou jinou stavbu.
9. **Starý profil se stavbami:** profil bez pole `ruiny`, který arénu a chovnu má, je má dál na stejném místě a žádnou ruinu nevidí.
10. **Starý profil se zásobou zdarma:** profil bez `ruiny` s `arenaZdarma` nebo `chovnaZdarma` dostane stavbu rovnou na pevném místě, pokud je parcela jeho (nepořádek pod ní se odklidí). Jinak zásoba zůstane a dlaždice v Build ji postaví zdarma jako dřív.
11. **Zastavěné pevné místo:** když na pevném místě stojí hráčův výběh nebo farma, ruina se postaví na nejbližší volné místo. Je-li to místo už odkryté, stavba se objeví hned při načtení.
12. **Uložený nový profil:** profil s polem `ruiny` se načte s ruinami na uložených místech; neplatné místo se nahradí nejbližším volným.
13. **Telefon:** na simulovaném iPhonu 16 je nápis objevení pod nápovědou, stavba pod ním a `Tap to skip` nad dlaždicemi menu.
14. **Dva klienti:** host vidí ruinu i probuzenou stavbu, průlet kamery vidí jen majitel.

## T37 Pruh příběhu v okně Battle, plochy pro prst a rady o sběru

Zkušební profil vždy s `pribeh = 1` (bez značky se `patro` při načtení přepočítá jako stará věž) a s arénou. Pruh kreslí `Controllers/CestaPribehu.luau`, čísla a texty etap jsou v `shared/Boj.luau`.

1. **Pruh, `patro` 0:** otevři Battle. Nad kartami bojovníků je řada 13 značek spojených čarou: 9 malých teček (zkoušky), 3 medailony strážců a větší medailon krále s korunkou. První tečka pulzuje v barvě Farmlandu, ostatní jsou šedé, strážci jsou tmavé siluety se zámkem. Pod pruhem je žlutě `Farmland 1/4 · Trial 1`, vpravo druh, úroveň, živel a HP soupeře a na druhém řádku věta `A grumpy Mossback blocks the garden path.`
2. **`patro` 3:** tři tečky jsou zlaté s fajfkou, zlatá čára vede ke třetí, medailon Old Thornbacka je barevný, bez zámku a pulzuje. Řádek říká `Old Thornback · Guardian of Farmland` a jeho větu.
3. **`patro` 4, 8, 12:** poražení strážci mají zlatý obrys, barevný portrét a fajfku; další etapa pulzuje. **`patro` 13:** všechno je zlaté, nepulzuje nic, řádek ukazuje krále a větu `Every guardian bows to you. Challenge the Ember King again any time!`
4. **Efekt po výhře:** s `patro` 3 poraz Old Thornbacka a stiskni `Continue`. Po návratu na výběr medailon poskočí, rozběhne se od něj bílý prstenec a rozletí se osm zlatých jisker; pulzovat začne první tečka Blossomu. Po obyčejné zkoušce tečka jen poskočí. Při prvním otevření okna po vstupu do hry se neděje nic.
5. **Místo:** pod řádkem etapy jsou vidět dvě celé karty bojovníků s tlačítkem `Fight` a kus třetí; pruh se neposouvá a nic nepřekrývá. Bez arény (ruina neobjevená) pruh ani řádek vidět nejsou.
6. **Telefon:** na simulovaném iPhonu 16 (733 × 391) totéž: 13 značek se vejde do šířky okna, texty pod pruhem nejsou menší než ostatní texty okna a `Fight` má plochu pro prst aspoň 40 px.
7. **Plochy pro prst v My Pets:** na simulovaném iPhonu 16 mají `Feed`, terčík, `Breed`, `Book`, `Back` a šipky knihy atributy `DotykX` a `DotykY` aspoň 44. Plocha křížku okna končí nad hlavičkou a plocha hlavičky nad první kartou (naměřeno 87, 89 až 133 a 134). Klepnutí těsně pod křížek okna okno zavře, klepnutí na horní okraj `Book` otevře knihu.
8. **Panel výběhu na telefonu:** otevři panel výběhu se čtyřmi mazlíčky. Tlačítko `Harbor` zůstává celé vidět a jde stisknout. Rada nahoře zmizí, dokud ji panel překrývá, a po zavření panelu se vrátí. Panel na levé straně na PC začíná až pod `Collect` a příjmem za minutu.
9. **Rady o sázení:** s mazlíčkem, prázdnou farmou a zlatem na Berries říká rada `Tap the seed bag above your farm and plant Berries!` (dřív posílala do okna Farm).
10. **Rady o sběru bez passu Collect All** (v kopii místa nastav `Config.PASSY.SBER_VSEHO` na nenulové číslo a `passy` na false): bez zlata v peněžence a s mincí nad výběhem říká rada `Tap the coins above your habitats…`, ne `Tap Collect (top left)`. Když mince ještě nestojí, říká `Coins will pop up above their habitats soon!`. S passem nebo s `SBER_VSEHO = 0` zůstává `Tap Collect (top left)`.

## T38 Rozcestí a mosty, které se staví samy

Nápad autora N2: „Až odemknu celý Farmland, vyberu si, na který ostrov půjdu. Most si zaplatím jako v tycoonu a on se staví.“ Na konci cesty přes Farmland stojí dřevěná plošina s rozcestníkem (`Krajina.rozcesti`, střed `Pozemky.ROZCESTI`). Blossom a Frost leží šikmo za ní (`Config.OSTROVY[i].x, z`, rám ostrova `Pozemky.stred`) a ke každému vede vlastní most (`Mosty.osa`). Úsek mostu se platí u cedule a hned stojí: v profilu je `mosty[usek]` −1 (nestojí) nebo 0 (stojí). Prkna skládá jen klient (`Controllers/MostStavba.luau`), server o nich nerozhoduje. Zatím platí pořadí Blossom, potom Frost; volba pořadí přijde s vlastnictvím ostrovů jako množinou. Zkušební koupě bez chůze: `ServerStorage.Test:Invoke("uklid", { most = 1 })`. Zpomalení skládání jen ve Studiu: `workspace:SetAttribute("BridgeBuildSpeed", 0.12)`.

1. **Nový hráč:** z konce cesty je vidět plošina s rozcestníkem (růžové rameno `Blossom`, modré `Frost`), oba ostrovy jako náhledy a mezi nimi a plošinou řady kůlů ve vodě. U ústí každého mostu stojí cedule u vnějšího zábradlí, nápisy se nepřekrývají. Bez mazlíčka říká cedule `Bridge part · 100 gold / Hatch your first pet first`.
2. **Farmland není celý koupený:** s mazlíčkem a aspoň jednou nekoupenou parcelou říká cedule Blossomu `Bridge to Blossom / Unlock all of Farmland first · 1 plot to go` (číslo podle zbývajících parcel), výzva ke koupi chybí a ploška na zemi je šedá. Rada nahoře o mostě mlčí, okno Build u zamčeného Blossomu říká totéž co cedule. Zkušební koupě vrátí `usek mostu se nepodarilo postavit` a zlato se nezmění.
3. **Celý Farmland koupený:** cedule říká `Bridge to Blossom · 100 gold / Pay and watch it build itself`, ploška svítí zeleně. Cedule Frostu říká `Bridge to Frost / Reach Blossom first`. *(Od množiny ostrovů 20. 12. říká cedule Frostu `Bridge to Frost · 300 gold` a oba mosty jdou stavět zároveň, viz T39 krok 3.)*
4. **Koupě:** podrž E u cedule. Zlato klesne o cenu, nad úsekem vyletí konfety a nápis `Bridge part built!`, prkna přiletí shora jedno po druhém od plošiny k ostrovu (asi 2 s), potom vyrostou sloupky, zábradlí a světla. Po úseku se dá hned jít. Další cedule stojí na konci postaveného úseku s cenou dalšího (150, potom 250).
5. **Zábrana:** za koncem postaveného úseku a před nepostaveným mostem hráč neprojde (neviditelná stěna), do vody nespadne.
6. **Pořadí a opakování na serveru:** třetí úsek před druhým, úsek Frostu před Blossomem a stejný úsek podruhé se nekoupí; zlato se nezmění.
7. **Odemčení:** po třetím úseku naskočí `Blossom · New island unlocked!` s průletem kamery po mostě na ostrov (jde přeskočit klepnutím). Profil má 16 parcel (`zony`), Blossom má plot s brankou u mostu, překážky a cedule parcel. Cedule Frostu teď nabízí první úsek za 300.
8. **Chůze:** z plošiny po mostě až na Blossom bez skoku a bez schodu na obou koncích (výška postavy se nemění o víc než 0,3).
9. **Stavba na Blossomu:** v Build vyber Blossom. Ostrov je vidět celý, most je dole. Náhled výběhu sleduje kurzor po mřížce ostrova a po potvrzení stojí výběh tam, kde byl náhled.
10. **Frost:** čtyři úseky (300, 400, 550, 750), potom `Frost · New island unlocked!`, profil má 24 parcel a hráč dojde po mostě až na led.
11. **Starý profil s Blossomem** (`zony` 16 čísel, `mosty` třeba `{0,0,0,5,-1,-1,-1}`): most na Blossom stojí celý, úsek 4 koupený ve starých zavalených mostech stojí taky, nic se neplatí znovu.
12. **Starý profil s rozestavěným mostem** (`zony` 8, `mosty` `{0,3,-1,…}`): stojí první dva úseky, cedule nabízí třetí. Profil se všemi třemi úseky a bez ostrova dostane Blossom při načtení.
13. **Poškozený profil** (`zony` 8, `mosty` `{-1,-1,-1,0,0,0,0}`): most na Frost nestojí, nic se neodemkne. *(Od množiny ostrovů je celý zaplacený most na Frost platný stav a hráč Frost dostane, viz T39 krok 11.)*
14. **Host:** vidí stejné mosty a skládání prken, koupit úsek nemůže.
15. **Telefon:** cedule a výzva jdou přečíst a stisknout prstem.

## T39 Ostrovy v libovolném pořadí (Frost před Blossomem)

Pole `zony` má vždy 24 čísel (3 ostrovy × 8 parcel), parcely ostrova, který hráč nemá, mají −2. Profil má značku `ostrovy = 1`; profil bez ní měl ostrovy popořadě a převede se při načtení jednou. Úseky mostů: 1 až 3 Blossom (100, 150, 250), 4 až 7 Frost (300, 400, 550, 750). Zkušební profil: `ServerStorage.Test:Invoke("profil", {...})`, úsek mostu `Invoke("uklid", { most = n })`. Starý profil bez značky se zkouší s `ostrovy = false`.

1. **Nový profil:** `zony` = 63, sedm × −1 a šestnáct × −2, `mosty` sedm × −1, `ostrovy` 1. Na ostrově je 8 parcel Farmlandu, náhledy `Preview_2` a `Preview_3`, u obou mostů cedule „Hatch your first pet first“.
2. **Mazlíček a Farmland bez dvou parcel:** obě cedule říkají „Bridge to Blossom / Frost · Unlock all of Farmland first · 2 plots to go“. Úsek 4 nejde koupit, zlato se nezmění.
3. **Celý Farmland:** cedule „Bridge to Blossom · 100 gold“ a „Bridge to Frost · 300 gold“ zároveň (nahrazuje „Reach Blossom first“ z T38 kroku 3). Úsek 5 před úsekem 4 nejde.
4. **Frost první:** úseky 4, 5, 6 a 7 (zlato −300, −400, −550, −750). Po čtvrtém je `zony` = Farmland, osm × −2, osm × 63; na Frostu 8 parcel s nepořádkem, plot `Fence_3`, krajina Frost, průlet kamery a nápis „Frost · New island unlocked!“. Blossom zůstává náhled s cedulí. Úsek 7 podruhé nejde.
5. **Oba mosty rozestavěné:** úsek 1 (Blossom) jde koupit, i když most na Frost už má úseky; cedule Blossomu pak nabízí úsek 2.
6. **Stavba:** `Postavit("habitat", "Voda", 3, x, z, r)` na volném místě Frostu projde (−60 zlata), totéž s ostrovem 2 server odmítne (zlato beze změny, důvod `misto`).
7. **Okno Build:** karty „Farmland · N habitats“, „Blossom · Locked“ (tmavá), „Frost · 0 habitats“ (zelená). Blossom: náhled ostrova, „Bridge parts built: 0/3“ a rada o rozcestí. Frost: nabídka staveb. Otevření Build u postavy vybere nejbližší ostrov, který hráč má.
8. **Rady v Hud** (tři dospělí mazlíčci, `patro = 2`, zlato 5000): nic nepostaveno → „…bridge to Blossom“ (nejlevnější); rozestavěný jen Frost → „…bridge to Frost“; Frost hotový → Blossom; Blossom hotový → Frost; rozestavěné oba → ten, kde zbývá zaplatit míň; všechny ostrovy → rada k mostu zmizí.
9. **Potom Blossom:** úseky 1 až 3, `zony` bez −2, `Preview_2` zmizí, `Fence_2` a krajina Blossom přibudou.
10. **Staré profily bez značky:** délka 3 (pruhy) a 8 → jen Farmland a šestnáct × −2; délka 16 → Farmland a Blossom, most na Blossom stojí celý, Frost −2; délka 24 → všechny tři, oba mosty stojí. Po načtení má každý značku `ostrovy = 1` a 24 čísel.
11. **Celý zaplacený most bez ostrova:** `mosty = {0,0,0,-1,-1,-1,-1}` a `zony` 8 → hráč dostane Blossom; `mosty = {-1,-1,-1,0,0,0,0}` → dostane Frost bez Blossomu. (Nahrazuje T38 krok 13: zaplacený most na Frost je teď platný stav.)
12. **Poškozený profil se značkou:** −2 jen v půlce Blossomu → Blossom hráč má, poškozené parcely jsou 63; samé nesmysly a −2 na Frostu → Frost nemá; −2 na Farmlandu → parcela zdarma 63, placená −1, Farmland má vždy.
13. **Stavba na ostrově, který hráč nemá:** profil s výběhem `o = 2` a bez Blossomu se načte bez toho výběhu, jeho mazlíček má `domov = 0`.
14. **Zkušební profil s méně ostrovy za sebou:** po profilu se všemi ostrovy a potom jen s Frostem zmizí krajina a parcely Blossomu a vrátí se `Preview_2`.
15. **Host:** výzvy „Buy land“ a „Build bridge part“ má na cizím ostrově vypnuté hned po příchodu (štítek `OwnerPrompt`, atribut `Majitel`), majitel je má zapnuté.
16. **Dva klienti:** host vidí Frost bez Blossomu stejně jako majitel (krajina, náhled, mosty) a na Frostu může pomáhat s úklidem.
17. **Okno Build u ostrova, který hráč nemá:** rada je na dvou řádcích uvnitř panelu a hned pod ní jsou karty ostrovů a Back (žádný prázdný pruh po tlačítkách staveb). Na PC má panel výšku 104 místo 156, na 733 × 391 je písmo rady aspoň 11 px a karty ostrovů aspoň 40 px vysoké. Po kliknutí na vlastní ostrov se panel vrátí na plnou výšku se stavbami.

## T40 Slovo tower, štítek s dalším milníkem a rada k mostu

Štítek kreslí `Controllers/Milnik.luau` (rámeček `Hud.Plocha.Goal`, atributy `Stage`, `Done`, `Total` a počitadlo poskočení `Bumped`), umisťuje a schovává ho `postavitZlato` v `Hud.luau`. Zkušební profil vždy s `pribeh = 1`.

1. **Slova:** v textech pro hráče není `castle` ani `hatchery`. Okno Breed s hotovým vejcem říká `Collect it to send it to a free tower nest.`, s plnými hnízdy `All tower nests are busy. Hatch an egg, then collect this one.`; okno Passes u Extra Nest `One more tower nest: hatch two eggs at once.` (na telefonu se vejde do karty celý); okno Shop s prázdnými hnízdy `The tower nests are empty. Buy an egg!`; výzva u věže má druhý řádek `Tower`; v Build při pokusu zastavět cestu `Keep the path to the tower and the bridge free.`; vejce z příběhu `Free … egg in a tower nest!`. Název okna `Nests` a pass `Extra Nest` zůstávají.
2. **Štítek, parcely:** s profilem `zony = {0,0,0,0,0,-1,-1,-1}` je vlevo pod `+N gold/min` jeden řádek se zámkem `Farmland 5/8 plots` a pod ním tenký pruh vyplněný z pěti osmin. Bez příjmu (žádný mazlíček ve výběhu, `Collect` není vidět) stojí štítek na místě `Collect`.
3. **Postup:** kup u cedule další parcelu. Text se změní na `Farmland 6/8 plots`, štítek krátce poskočí a pruh zeleně doroste (`Bumped` se zvýší o 1). Při prvním stavu po vstupu do hry se neděje nic.
4. **Most:** po osmé parcele štítek poskočí a říká `Bridge to Blossom 0/3` s obrázkem mostu a prázdným pruhem; po každém úseku `1/3`, `2/3`. Po třetím úseku `Bridge to Frost 0/4`.
5. **Všechny ostrovy:** po posledním úseku mostu na Frost `All islands unlocked` s plným pruhem; asi po 10 sekundách štítek zmizí a po novém vstupu do hry se ukáže zase jen na 10 sekund.
6. **Nepřekáží:** štítek nepřekrývá `Collect`, příjem, radu nahoře ani dlaždice dole. Panel výběhu na levé straně na PC začíná až pod ním; když ho panel přesto překryje (telefon), štítek zmizí a po zavření panelu se vrátí. Klepnutí na štítek nic nedělá a projde do světa.
7. **Schování:** při souboji (okno Battle jako pruh dole), v Build, při scéně líhnutí nebo nového ostrova, v přístavu a na cizím ostrově štítek není vidět. Na malé obrazovce zmizí s `Collect`, když je otevřené okno.
8. **Telefon:** na simulovaném iPhonu 16 (733 × 391) je štítek celý pod příjmem, text se vejde (`TextFits`, řádek vysoký 13 px) a nedotýká se rady ani dlaždic (naměřeno: štítek x 10 až 146, y 98 až 121; rada x 194 až 554; dlaždice od y 277).
9. **Rada k mostu bez první výhry:** dospělý mazlíček, `patro = 0`, všech 8 parcel (aréna tím pádem stojí), `mosty` samé −1, zlato 500. Rada říká `Walk to the signpost at the far end of Farmland and pay for the next part of the bridge to Blossom!` (před N2 mlčela do první výhry a posílala jen do Battle). Se zlatem 30 posílá do prvního souboje (`Your pet is ready to fight!…`); s `patro = 2` a zlatem 30 říká, na co šetřit (`Next goal: the first bridge part for 100 gold…`, střídá se s radou o skalkách). Po koupi prvního úseku a bez výhry posílá zase do souboje.
10. **Rada neposílá k ceduli, která odmítne:** stejný profil se 7 parcelami: rada o mostě mlčí (cedule říká `Unlock all of Farmland first · 1 plot to go`, model `Bridge_1` má `Kupovat = false`). Bez mazlíčka rada o mostě také mlčí.
11. **U rozcestí:** se zlatem na úsek dojdi k ceduli mostu (do 34 studů od svítící plošky, tedy i z místa, kde hráč právě koupil předchozí úsek). Rada říká `You are at the bridge sign! Pay for the next part and the bridge to Blossom builds itself.` a nezmění se, ani když je na věži hotové vejce, zralá úroda nebo plný výběh. O pár kroků dál se vrátí běžná rada.
12. **Po první výhře:** pořadí zůstává jako dřív (první úsek, druhý mazlíček, chovna, další úseky, pozvánka do přístavu jen s `patro > 0`).

## T41 Zámek relace při ukládání

Riziko z kontroly kódu: hráč odejde ze serveru A, jehož odchodové uložení se ještě opakuje, a hned se připojí na server B. B načte starší profil a později jím přepíše až dvě minuty postupu. Od 20. 12. má uložený profil pole `zamek = { s = id relace, t = čas }` (`shared/Zamek.luau` pravidla, `server/Systems/Data.luau` zápis přes `UpdateAsync`). Id relace je id serveru a pořadové číslo načtení, takže i návrat na tentýž server je nová relace. Zámek platí `Zamek.PLATI` = 180 s od poslední obnovy, průběžné uložení ho obnovuje každých 120 s i u nezměněného profilu.

Ve Studiu se cizí zámek při načtení nehlídá (zkouška na vlastním profilu nemá čekat). Pro zkoušku zámku nastav před Play v Edit `workspace:SetAttribute("HlidatZamek", true)`. Zkoušej jen s jiným názvem úložiště než `Hraci_v1` (dočasná úprava `JMENO_ULOZISTE` ve zkušební kopii, místo neukládat), cizí server se předstírá zápisem pole `zamek` přes `UpdateAsync` z příkazového řádku.

1. **Nový hráč:** po načtení je v úložišti jen `{ prazdny = true, zamek }`, hráč má výchozí profil. První průběžné uložení zapíše celý profil, `prazdny` zmizí, zámek zůstává náš.
2. **Průběžné uložení** obnovuje čas zámku, i když se profil nezměnil.
3. **Odchod (Stop):** uloží se poslední stav a pole `zamek` z uložené hodnoty zmizí.
4. **Živý cizí zámek při načtení** (mladší než 180 s, `HlidatZamek`): hráč po 20 s čekání dostane `Your progress is still saving on another server. Please rejoin in a minute.`, uložená hodnota i cizí zámek zůstanou beze změny.
5. **Prošlý cizí zámek** (starší než 180 s): profil se načte hned, zámek je náš.
6. **Převzetí za běhu:** jiná relace zapíše svůj zámek a změní profil. Nejbližší uložení tady nic nepřepíše, hráč dostane `Your island was opened on another server.`, v úložišti zůstane stav druhé relace.
7. **Opožděný zápis po puštění:** jiná relace profil změní a zámek smaže. Uložení tady zase nic nepřepíše a hráč je vyhozen stejnou hláškou.
8. **Starý profil bez pole `zamek`** se načte beze změny dat.
9. **Návrat na tentýž server** během odchodového uložení: nová relace čeká, až stará dopíše; opožděné puštění staré relace nový zámek nesmaže (zatím jen výpočet).
10. **Dva skutečné servery** na testovací hře: přeskok mezi servery hned po změně profilu nevrátí postup (otevřené, jde jen na zveřejněné testovací hře).
11. **Čistý začátek bez ukládání** (`LocalTest.rbxl`) se sestaví a běží bez úložiště.

## T36 Terasy na Farmlandu a rozcestí na vrcholu

**Co hráč uvidí:** Farmland už není placka. Za věží stoupá ve dvou terasách (4 a 8 studů nad trávou, hrany na Z 18 a 41) ke kamennému vrcholu s rozcestím (11,1 studu), ze kterého klesají oba mosty. Nahoru vede cesta se schody, stavět jde na každé rovině zvlášť. Výšku země určuje jediné místo, `Obrys.vyska(ostrov, x, z)`; skálu a schody staví `shared/Terasy.luau`, vrchol je plošina rozcestí z N2 (`Pozemky.ROZCESTI`, `POLOMER_PLOSINY` a `VYSKA_ROZCESTI` se berou z `Obrys.VRCHOL`). Kopec · terasy se stavbami · rozcestí · telefon: přes hranu · telefon: výběh na horní terase.

**Zdroj:** změna je sada skriptů s náhradami, které se přehrávají na commit (`prehrat.sh <commit>` rozbalí `git archive`, spustí `skripty/01_obrys.py` až `05_most.py` a sestaví). Každá náhrada musí sedět právě jednou. Výpočet mimo Studio: `kontrola/teren.py` porovná díly terénu s `Obrys.vyska`.

1. **Výpočet:** `kontrola/teren.py` nad přehranou kopií hlásí 0 neshod mezi díly a `Obrys.vyska`, nejvyšší schod 0,5 a nejkratší nášlap 1,0.
2. **Nový hráč, chůze:** od člunu po cestě branou věže na střed plošiny bez jediného skoku a pádu. Výšky nohou: tráva 0, terasa 1 = 4, terasa 2 = 8, plošina 11,1. Totéž na telefonu se zapnutým automatickým skokem.
3. **Plot kolem ostrova** u skalní stěny končí kůlem a nahoře pokračuje od hrany dalším kůlem. Žádné prkno nevede šikmo skálou. Branka na vrcholu je široká jako schody.
4. **Parcely:** provaz parcely stojí ve výšce její roviny, pod stěnou terasy má odstup 1,6 studu. Překážky leží na zemi své terasy, úklid zblízka dá +5 zlata, z dálky ne.
5. **Stavba myší:** po výběru stavby leží náhled pod kurzorem ve výšce roviny, na kterou ukazuješ (horní terasa 8, dolní 4). Půdorys přes hranu terasy nebo u vrcholu je červený s textem `Too close to the cliff. Build on one level.` Na jedné rovině je zelený a `Place` stavbu postaví patou na zemi terasy.
6. **Server:** přímá zpráva `Postavit` s místem přes hranu nebo u vrcholu nic nepostaví a zlato se nezmění (`Stavby.lze` vrací `"terasa"`).
7. **Velikosti:** terasa 1 má hloubku 22 studů. Vejde se výběh úrovně 1 a 2, aréna, chovna a farma. Výběh úrovně 3 (26 studů) se nevejde na žádnou terasu, vylepšení tam odmítne hláška o místě; na rovině před kopcem a na dalších ostrovech jde.
8. **Mazlíčci** ve výběhu na terase chodí po jeho podlaze (výška se při chůzi nemění) a jídlo hozené z panelu dopadne k nim.
9. **Starý profil** se stavbami přes hranu: po načtení stojí každá stavba celá na jedné rovině (`Stavby.poTerasach`), přednostně ve své řadě; výběh úrovně 3 se přestěhuje na rovinu. Zlato ve výbězích, mazlíčci i plodiny zůstanou.
10. **Rozcestí bez koupeného mostu:** cedule, zelená ploška a provaz s praporky stojí svisle na plošině. Chůze do neviditelné zábrany postavu zastaví; ani automatický skok na telefonu, ani držený skok ji nepřenese (dřív se zábrana nakláněla se sklonem mostu a šlo po ní vyskákat 60 studů).
11. **Most:** po zaplacení úseků 1 až 3 (`BridgeBuildSpeed 0.12` zpomalí pokládání prken) vede most z plošiny dolů na Blossom bez schodu na obou koncích. Cedule dalšího úseku stojí svisle na šikmé mostovce. Chůze tam i zpět bez skoku a pádu. Piloty nepostavených úseků vedou svisle až pod hladinu.
12. **Průlet po odemčení ostrova** nevede skrz kopec (první bod kamery je 15 studů nad osou mostu).
13. **Telefon (simulovaný iPhone 16):** farma prstem na dolní terase, výběh prstem na horní, odmítnutí přes hranu s textem, tři tlačítka u náhledu mají plochu 48 × 48.
14. **Překryvy:** díly ozdob a obsahu ostrova proti terénu teras: nejvýš dva balvany u paty skály a jeden kůl plotu u stěny.
15. **Výkon:** počet dílů ostrova a snímky za sekundu před změnou a po ní na stejném místě.
16. **Otevřené:** skutečný telefon, host na terasách se dvěma klienty, kontrola typů `--!strict` ve Studiu.

## T42 Zbylí strážci, král a odveta o koruny

Zkušební profil vždy s `pribeh = 1`, všech 8 parcel Farmlandu (aréna se objeví sama), čtyři dospělí kříženci úrovně 10 (`blesk`, `led`, `pisek`, `priroda`) a `patro` o jedna menší než etapa strážce (7, 11, 12). Kroky 9 až 13 platí až po použití skriptu `builds/t42_kral.py` (odveta krále, pole profilu `kral`).

**Pozor při zkoušce přes MCP:** nástroj `execute_luau` po svém návratu vrací typ kamery, který se během volání změnil (v konzoli `The execute_luau changed camera type. Resetting from Scriptable back to Custom`). Souboj proto spouštěj z vlákna odloženého přes `task.delay`, které poběží až po návratu volání; jinak záběr arény zmizí a vypadá to jako chyba hry.

1. **Okno Battle před strážcem:** `patro = 7` ukáže `Lady Petalwing · Guardian of Blossom`, `Lv 7  ·  Water + Earth  ·  HP 334` a větu `Lady Petalwing rules the Petal Court. Earth and Air break her guard.`; `patro = 11` `Frostjaw · Guardian of Frost`, `Lv 10  ·  Water + Air  ·  HP 337`; `patro = 12` `The Ember King · The Old Tower`, `Lv 10  ·  Fire + Earth  ·  HP 427`. Všechny tři texty se vejdou (`TextFits`). V pruhu jsou vyhrané etapy s fajfkou, další dýchá, zbytek je zamčený.
2. **Záběr souboje:** kamera míří do arény (`Scriptable`, zorné pole 78) a zůstane tam až do `Continue`. Strážce má zlaté jméno nad hlavou místo druhu a úrovně, korunku z pěti dílů a je větší než můj mazlíček (naměřeno: Lady Petalwing 3,7 × 4,6 × 3,5, Frostjaw 4,1 × 4,5 × 4,5, král 5,0 × 4,6 × 3,9 proti 3,5 × 3,5 × 3,4).
3. **Pruh souboje:** u strážce stojí vedle portrétu jeho jméno zlatě (`Lady Petalwing`, `Frostjaw`, `The Ember King`), ne druh a úroveň. Zápis tahů i rada po prohře mluví jménem strážce (`The Ember King hits for 78. Super effective!`).
4. **Jmenovky v záběru:** během souboje nejsou vidět jmenovky trofejí na zdi arény (po skriptu; před ním svítily vedle jména soupeře). Po výhře nad strážcem se trofeje postaví znovu a jejich jména se ukážou.
5. **Výhra nad strážcem:** `Lady Petalwing yields!  +700 gold`, `Free Bloomtail egg in a tower nest!`, `+3 gems`; `Frostjaw melts away!  +1100 gold`; `The Ember King kneels!  +1500 gold`, `Free Magmaw egg in a tower nest!`, `+5 gems`. Text se vejde do pruhu na PC i na telefonu.
6. **Vejce strážce s plnými hnízdy:** s vejcem v jediném hnízdě řekne výhra `Frostnip egg in your arms! Carry it to the tower.` a profil má `nese = "led"`. S plným hnízdem i náručí řekne `No room for the egg: bonus gems instead.` a gemů je o 5 víc (král `+10 gems`).
7. **Pruh po výhře:** po `Continue` se medailon strážce rozsvítí (jeden záblesk a 8 jisker, atribut `Lit` pruhu = číslo etapy), dostane fajfku a další značka začne dýchat. U krále stejný efekt na medailonu s korunou.
8. **Trofeje:** model `Trophies` v obsahu ostrova má po kapitole 2 dva poháry, po kapitole 3 tři, po králi čtyři a královský má korunku (`Ziskano` 2, 3, 4).
9. **Prohra:** `Defeated...` a rada (`Tip: The Ember King is strong against this pet. Try another one.`), kamera zůstává v aréně, `Continue` vrátí okno Battle se stejnou etapou.
10. **Po králi (odveta):** okno Battle nabízí `The Ember King · Crown 1/5`, `HP 437` a větu `The King is back and stronger. Win crown 1: 1600 gold and 2 gems!`; medailon krále v pruhu dýchá. Bez skriptu tu stojí jen původní král s větou `Every guardian bows to you…` a výhra dává 375 zlata.
11. **Koruna:** výhra v odvetě dá `Victory!  +1600 gold`, `Crown 1 of 5 is yours!`, `+2 gems`; profil má `kral = 1`. Po `Continue` se medailon krále rozsvítí a místo fajfky má zlatý odznak s číslem `1`; okno nabízí `Crown 2/5`, `HP 447`, 1700 zlata. Na podstavci královy trofeje přibude zlatý kamínek (`CrownPip`, atribut `Korun`). Životy krále podle koruny: 437, 447, 457, 477, 509; odměny 1600/2, 1700/2, 1800/3, 2000/3, 2500/5 (zlato/gemy).
12. **Všechny koruny:** s `kral = 5` říká okno `The Ember King · 5/5 crowns`, `HP 509` a `You wear every crown! The Ember King still loves a duel.`; medailon nedýchá, odznak `5`, pět kamínků. Výhra dává 375 zlata, žádnou korunu ani gemy.
13. **Profil:** `kral = 3` s `patro = 7` se načte jako 0 (koruny jen po dohraném příběhu), `kral = 9` jako 5, starý profil bez pole jako 0.
14. **Telefon (simulovaný iPhone 16):** okno Battle 501 × 278, pruh příběhu 467 × 27 se všemi 13 značkami (medailon krále 30 px, odznak 12 px), tři texty etapy se vejdou; pruh souboje ukazuje `The Ember King`; text výhry se vejde (236 × 80 z 238 × 80); po `Continue` nabídka `Crown 1/5`.
15. **Otevřené:** koruny 2 až 4 vlastním hraním, vzhled kamínků na trofeji pohledem, pohled hosta na trofej s korunami, skutečný telefon, kontrola typů `--!strict` ve Studiu, uložení pole `kral` na testovacím účtu.

## T43 Vzhled Farmlandu s terasami

Kopec staví `shared/Terasy.luau` podle `Obrys.TERASY` (hrany na z = 18 a 41, výšky 4 a 8) a `Obrys.VRCHOL` (rozcestí ve výšce 11). Místní souřadnice ostrova: z roste od člunu k vrcholu. Zkouška v Play s jedním klientem na PC, profil přes `ServerStorage.Test`.

1. **Nový profil, pohled od člunu a z boku:** obě terasy jsou vidět, schody vedou středem cesty, na vrcholu stojí rozcestník s rameny Blossom a Frost a dvě cedule mostů.
2. **Nic nevisí a netrčí:** skript projde překážky, kůly provazů, cedule parcel, stromy, lucerny, květiny a ruiny a porovná jejich spodek s `Obrys.vyska`. Žádná překážka ani kůl provazu nestojí přes hranu terasy ani blíž než 1 stud pod stěnou. Ruina arény leží pod první stěnou, ruina chovny na první terase, obě s nápisem „Old ruins“.
3. **Palmy na pláži** stojí před kopcem (místní z kolem −6 až −18), kmen ani listy se nedotýkají skály terasy. Na žádném z devíti ostrovů nestojí palma na mušli, hvězdici nebo kameni.
4. **Hrana terasy shora:** v okně Build je každá hrana vidět jako trojitý pruh: světlý lem trávy nahoře (`GrassEdge`, 2 study), šedá stěna a tmavší stín pod ní (`WallShade`, 1 stud, kde se nestaví). Ve výřezu schodů lem ani stín není.
5. **Profil se všemi parcelami:** aréna a chovna objevené, výběhy úrovně 1 a 2 a farmy na obou terasách stojí na své rovině, výběh postavený těsně u hrany leží na světlém lemu a nepřesahuje stěnu. Výběh úrovně 3, který se na terasu nevejde, se při načtení přesune na rovinu pod ní.
6. **Zadní skála** (pohled od mostů a z Blossomu nebo Frostu): na skále nad pláží jsou zarostlé římsy a šlahouny, u bašty vrcholu a ústí mostů je volno.
7. **Plot kolem ostrova** na hraně terasy: dolní plot končí u stěny, horní začíná kůlem na hraně; nic nevisí ve vzduchu.
8. **Dva klienti:** host na terase cizího ostrova vidí totéž co majitel (lem, stín, římsy) a chodí po schodech i po terase.
9. **Konzole** bez chyb.

## T44 Sklizeň jen úmyslným stiskem

**Proč:** při zkoušce se dvěma klienty server třikrát dostal `Sklidit(1)`, aniž kdo otevřel okno. Bez vstupu se zpráva neposílá, ale sklidit mohl stisk určený něčemu jinému ([[Deník]] 20. 12. 15:35). Pojistky jsou v `client/Controllers/Sber.luau`: klik přímo na farmu (`SberKlik`) platí do `KLIK_DOSAH` = 32 studů a ne přes viditelné GUI, výzva E farmy ustupuje každé bližší zapnuté výzvě na ostrově, plochy ikon nejdou vybrat ovladačem, klepnutí na ikonu se přesměruje jen mezi farmami a z překrývající se mince a ikony farmy platí ta bližší místu klepnutí. Plocha ikony pro prst platí do `PLOCHA_DOSAH` = 60 studů od postavy (ikona sama je vidět dál). Místo klepnutí se bere z `posledniStisk` (`InputBegan`), protože `Activated` na ploše nad budovou hlásí polohu uvnitř plochy.

1. **E u cedule parcely:** zralá farma 13 studů od cedule, postava 5 studů od cedule a 8 od farmy. Svítí jen `Buy land`, výzva `Harvest` je vypnutá. Držení E koupí parcelu, jídlo se nezmění a plodina zůstane.
2. **E u farmy bez bližší výzvy** sklidí hned (jídlo +25 za Berries).
3. **Klik přímo na záhon z 20 studů** (mimo plochu ikony) sklidí. U rostoucí farmy otevře výlohu.
4. **Klik přímo na záhon ze 40 studů** u rostoucí farmy nic neudělá. U zralé farmy leží z té dálky celá farma pod plochou ikony, klik je tedy klik na ikonu a sklidí. **Z 80 studů** je plocha ikony vypnutá (`SberIkona.Enabled` = false) a klik na ikonu nic neudělá, i když je ikona vidět.
5. **Klik přes neaktivní GUI:** rada nahoře leží na obrazovce přes záhon, klik na ni nesklidí (hlídač farmy klik dostane, `stiskNadGui` ho zahodí). Stejný klik bez rady sklidí.
6. **Ikona nad farmou** myší z 30 studů sklidí, prstem na telefonu také.
7. **Klepnutí přímo na farmu prstem** (12 studů, prázdná farma) otevře výlohu.
8. **Mince a ikona farmy přes sebe** (telefon, farma na (−30,24), výběh za ní na (−30,52), postava 24 studů před farmou, středy ploch 20 px nad sebou): klepnutí na střed mince vybere zlato a farma zůstane zralá, klepnutí blíž ikoně sklidí a zlato ve výběhu zůstane.
9. **Na terasách:** ikona stojí 2,5 studu nad střechou domku jako dole, mince 6 studů nad podlahou výběhu. Panel výběhu se otevře klávesou E u branky, jídlo z panelu dopadne na podlahu výběhu. Výloha se otevře klávesou E u farmy na terase a zasadí.
10. **Šipka dveří v Build:** aréna na terase s dveřmi ke srázu nebo ke skalní stěně má šipku oranžovou, bokem bílou (`Stavby.volnoPredDvermi`).

## T46 Stavby u stěny terasy a růst stavby na terase

Zkušební profil: všech 8 parcel Farmlandu, zlato, výběh úrovně 1 na (30,30) a na (−30,28).

1. **Vylepšení u stěny:** výběh na (30,30) jde vylepšit na úroveň 2 (půdorys 22 sahá od z 19 po 41, zády se dotýká stěny druhé terasy). Zlato klesne o cenu vylepšení.
2. **Přes hranu ne:** výběh na (−30,28) vylepšit nejde (půdorys by sahal od z 17, tedy přes hranu první terasy); tlačítko v Build říká `No room to grow here. Move it first.` a server žádost odmítne, zlato se nezmění.
3. **Úroveň 3 na terasu nepatří:** půdorys 26 je větší než hloubka první terasy (23), výběh úrovně 3 jde postavit jen dole na rovině nebo na dalším ostrově. Starý profil s takovým výběhem na terase ho při načtení dostane přesunutý na nejbližší volné místo.
4. **Růst od země terasy:** nově postavený výběh na horní terase, např. (−30,50), vyrůstá od trávy terasy (díly začínají ve výšce 8 nad trávou ostrova), základová deska stojí od začátku a prach se zvedne na terase, ne pod ní.
5. **Dole beze změny:** stavba na rovině pod terasami roste jako dřív.
6. **Starý profil s úrovní 3 na terase:** profil s výběhem úrovně 3 na (30,29) a na (−30,50) má po načtení oba výběhy dole na rovině zády u stěny první terasy, na (30,5) a (−30,5). Stojí vedle cesty, nepřekrývají se s arénou ani chovnou a mazlíčci v nich zůstali.
7. **Římsy nad plotem:** výběh úrovně 2 na (30,30) a aréna na (−30,30) stojí zády u stěny druhé terasy. Žádná římsa, keřík ani šlahoun stěny neprochází plotem výběhu (všechny ozdoby přední stěny leží nejméně 2,9 studu nad zemí pod stěnou, kůl plotu má 2,8). U arény leží římsy nad její zadní zdí.
8. **Náhled v Build u stěny:** při přesunu arény na (−30,29) a (−30,30) je náhled zelený a štítek říká `Move here`, když dveře míří do strany (viz krok 11); na (−30,31) je červený v každém otočení, štítek `Too close to the cliff. Build on one level.` a tlačítko potvrzení je šedé. Server totéž. Výběh úrovně 2 smí na z 29 a 30 stát v každém otočení (branka jde obejít), na z 31 ne.
9. **Šipka dveří u stěny:** šipka před dveřmi je bílá, když dveře míří do strany (podél stěny), a oranžová, když míří do stěny nebo přes hranu dolů (u arény a chovny je pak i náhled červený, krok 11). Míří-li do stěny, leží šipka nahoře na trávě vyšší terasy, ne ve skále.
10. **Boky kopce a plot:** boční skála teras nad pláží má zarostlé římsy a šlahouny (z mola a ze sousedního ostrova není holá). Plot kolem ostrova končí u stěny terasy kůlem, mezi kůlem a stěnou netrčí ráhna a mezerou se nedá projít.
11. **Dveře arény a chovny na jedné rovině:** čtverec před dveřmi (6 × 6 studů) musí ležet na stejné rovině jako stavba. Aréna na (−30,29) a (−30,30) a chovna na (30,29) až (30,31): otočení dveřmi k cestě a od cesty je zelené (`Move here`), otočení dveřmi nad sráz a do stěny je červené, štítek `The door would face the cliff. Rotate it.` a potvrzení šedé. Dole pod terasou, na (−30,5) až (−30,7), je červené jen otočení dveřmi ke stěně; od z 0 níž jsou zelená všechna čtyři. Server odpovídá stejně: žádost `Presunout` nebo `Postavit` s takovým otočením odmítne a stavba zůstane, kde byla. Výběhů a farem se pravidlo netýká. Na horní terasu se aréna ani chovna nevejde.
12. **Starý profil dveřmi do stěny:** profil s arénou na (−30,30) otočenou dveřmi do stěny (`r = 2`) a chovnou na (30,30) dveřmi nad sráz (`r` chybí) má po načtení obě stavby na stejném místě, otočené dveřmi k cestě (aréna `r = 3`, chovna `r = 1`); dveře i výzva u nich stojí na trávě terasy. Stavba, která vyhovuje, se nemění. Teprve když nevyhoví žádné otočení, stavba se posune na nejbližší místo. Darovaná aréna starého profilu stojí na prázdném ostrově na (−21,0) bez otočení jako dřív; když jí zbude místo jen na terase, dostane otočení dveřmi k cestě. Ruiny nového hráče stojí na (29,6) a (−28,30) beze změny.

## T45 Jmenovky v záběru souboje a okna na telefonu

Zkušební profil: všech 8 parcel, aréna, 4 výběhy (Fire úrovně 3 se čtyřmi mazlíčky, Earth úrovně 2 se třemi), vejce v hnízdě, `patro` 13 a `kral` 3. Simulovaný iPhone 16 (`StudioDeviceSimulatorService:SetDeviceAsync("iphone_16")` před Play), potom krátce PC.

1. **Jmenovky zmizí:** v okně Battle stiskni `Fight`. Dokud kamera hledí do arény, nesvítí v záběru žádná jmenovka výběhu, mazlíčka, mince, ikony sběru, cedule parcely ani hnízda na skalce. Zůstávají jen jména a životy obou bojovníků (`Health`) a čísla zásahů.
2. **Nová jmenovka uprostřed souboje:** jmenovka, která vznikne až během souboje (server přestaví výběh, dozraje plodina), se schová do příštího snímku.
3. **Návrat po Continue:** po výsledku stiskni `Continue`. Všechny jmenovky jsou zpátky přesně jako před soubojem (cedule vlastního ostrova zůstává majiteli schovaná jako dřív), kamera je `Custom`, zorné pole 70.
4. **Návrat po odchodu uprostřed:** opusť souboj křížkem v pruhu souboje. Stav jmenovek je stejný jako v kroku 3. Schování platí jen na klientu hráče (`PlayerToHideFrom`), ostatní hráči jmenovky vidí dál a po odchodu ze hry po něm nic nezůstane.
5. **Okna na telefonu:** projdi Battle (pruh příběhu, nadpis `Crown n/5`), Pets, knihu, Nests, Shop, Passes a Farm. Žádný text nepřesahuje rámeček ani se nepřekrývá, nejmenší písmo má 11 px, každé tlačítko má plochu pro prst aspoň 44 × 44 px (křížek, `Fight`, `Collect`, `Harbor`, tlačítka v Passes a Nests).
6. **Horní lišta:** popisky `Gold`, `Food`, `Gems` mají 11 px, štítek milníku vedle rady se rady nedotýká a jeho text má 11 px.
7. **Panel výběhu:** klepni na výběh (první klepnutí sebere minci, pokud nad výběhem svítí). Text v pruhu XP a `Max level` mají 11 px. Panel vlevo s jedním až třemi mazlíčky končí těsně nad dlaždicemi; `Collect` a příjem, které by zakryl, se schovají a po zavření vrátí, štítek milníku stojí nad panelem. Panel se čtyřmi mazlíčky je vyšší než místo nad dlaždicemi: dlaždice se schovají a vrátí se po zavření křížkem, po odchodu od výběhu (přes 55 studů), po otevření jiného okna (výzva u arény) i po souboji. U výběhu, který jde vylepšit, má tlačítko `Upgrade in Build` na výšku 44 px.
8. **Build:** štítky staveb nad ostrovem mají písmo 11 px a text se do nich vejde. Při pokládání stojí karta `PlaceInfo` a tlačítka `Cancel`/`Rotate`/`Place` (48 px) pod půdorysem, i na horní terase; kamera v Build stoupá se zemí (výška 54 dole, 65 na vrcholu).
9. **PC:** stejná okna na PC nemají text mimo rámeček (písmo v oknech je tam o 2 až 3 body větší než dřív).
10. **Nabídka Build na telefonu:** na iPhonu 16 a na `iphone_7` (667×375, stejná obrazovka jako iPhone SE 2 a 3; iPhone SE v simulátoru není) mají oba řádky nabídky na výšku aspoň 44 px, nepřekrývají se a nabídka končí nad dolním okrajem. Platí pro přehled, pro kartu vybrané stavby (`Move`, `Upgrade`, `Move <mazlíček>`, `Done`) i pro zamčený ostrov s dvouřádkovou radou. Písmo v nabídce a na kartě má aspoň 11 px. Na PC je nabídka vysoká 156 bodů jako dřív.
11. **Přehled Farmlandu v Build:** po otevření Build je vidět celý Farmland včetně vrcholu s rozcestníkem a začátků mostů, přední okraj trávy leží nad nabídkou. Platí na PC i na telefonu (na telefonu je proto ostrov menší než dřív).
12. **Nejmenší telefon:** na `iphone_7` mají popisky `Gold`, `Food`, `Gems` a text štítku milníku 11 px a štítek se nedotýká rady.

Známé meze: štítky staveb mají při pohledu na celý ostrov na telefonu plochu pro prst 27 až 44 px (dřív 36 až 44), protože přehled teď ukazuje celý kopec a plocha končí v půli cesty k sousední stavbě; po přiblížení při pokládání rostou. Na obrazovce vysoké 338 px (`samsung_galaxy_a06`) má nabídka Build řádky 44 px a písmo 11 px, ale popisky počítadel, štítek milníku a texty karty stavby mají 10 px.

## T47 Průchod nového hráče od vejce po druhý ostrov

Jeden klient, PC, nový profil (`ServerStorage.Test:Invoke("profil", false)`). Cílem je v každém kroku přečíst radu nahoře a štítek milníku pod zlatem a ověřit, že říkají pravdu a vedou k dalšímu kroku. Zlato a čekání lze zkrátit testovacím hákem, každé použití zapiš.

1. **Vejce:** u člunu rada „Welcome to Farmland! Walk up to an egg…“, milník „Farmland 1/8 plots“. E u vejce, rada „Carry your egg to the tower!“, průchod branou věže vejce odevzdá.
2. **Výběh a farma:** rada vede do Build, první výběh živlu vejce a první Farm House jsou zdarma (potom 60 a 40 zlata).
3. **Líhnutí:** rada „Your egg is ready! Open Nests…“, Hatch!, Place na výběhu, scéna líhnutí, +1 gem.
4. **Jídlo:** rada „Tap the seed bag above your farm and plant Berries!“, ikona nad farmou otevře výlohu, po 20 s ikona plodiny sklidí (+25 jídla), rada „You have food!…“, krmení z panelu výběhu nebo z okna Pets.
5. **Junior:** na úrovni 4 rada „Your pet is ready to fight. Something old stands on the next plot. Buy the land (100 gold) and clear around it!“.
6. **Aréna:** po koupi parcely rada „Clear the glowing junk on the old ruins to wake the Arena!“, po třetím svítícím kusu scéna „Arena discovered!“ a rada „Open Battle and win your first trial.“
7. **První souboj:** okno Battle s pruhem příběhu (Farmland 1/4 · Trial 1), Fight, výhra +60 zlata a +1 gem, pruh se posune na Trial 2.
8. **Druhý mazlíček:** rada vede k druhému výběhu jiného živlu (60 zlata), do Shopu pro vejce, k líhnutí a krmení.
9. **Terasy a chovna:** rada „Old ruins wait further on your island. Buy the next plot…“ vede po schodech na první terasu; po koupi parcely s ruinou rada o svítících kusech a scéna „Breeding Den discovered!“; E u dveří chovny otevře Breed, po čekání rada „Your new egg is ready! Walk to your Breeding Den and collect it.“
10. **Vrchol a most:** po osmé parcele milník „Bridge to Blossom 0/3“. Na vrcholu rada „You are at the bridge sign!…“, každý díl se po zaplacení postaví sám a další cedule stojí na konci hotového dílu (100, 150, 250 zlata).
11. **Druhý ostrov:** po třetím dílu průlet „Blossom · New island unlocked!“, most je průchozí až na Blossom, všech 8 parcel Blossomu má hráč hned.
12. **Texty:** rada ani štítek milníku nikde nepřetékají (okno 1494×742), konzole bez chyb hry.

Známé nálezy z 20. 12. (sestavení 71d389d) jsou v [[Deník]]u, záznam 17:00, se snímky `docs/T47-01` až `T47-13`.

**Kroky k opravám nálezů 1, 6, 7, 9 a 10** (skript T48, [[Deník]] 17:35, snímky `docs/T47-14` až `T47-25`):

13. **Cedule mostů na rozcestí:** od schodů stojí nápisy `Bridge to Frost · 300 gold` a `Bridge to Blossom · 100 gold` vedle sebe a nepřekrývají se. Uprostřed plošiny není v dosahu žádná výzva. Na zelené plošce u cedule nabídne E jen tento most a výzva říká ostrov a cenu (`Blossom · 100 gold`).
14. **Dva mosty, jedno E:** zaplať první díl mostu na Blossom a bez pohybu podrž E znovu: zlato ani pole `mosty` se nezmění. Díl mostu na Frost jde zaplatit až z jeho plošky.
15. **Líhnutí:** vylíhni vejce do výběhu hned za věží, do výběhu na horní terase a do výběhu na Blossomu. Kamera se za letu zvedne nad věž a letí za mládětem; při dopadu je celý výběh v záběru a nezakrývá ho střecha věže, strom ani terasa. Po scéně je kamera zpět u postavy (`Custom`, zorné pole 70). Ve Studiu scénu zpomalí `workspace:SetAttribute("HatchSceneSpeed", 0.25)`, hodnota 0 ji zastaví.
16. **Za věží:** jdi po cestě od věže k první terase (středem i po kraji cesty): žádný díl věže nezakryje část obrazu.
17. **Nápisy v dálce:** z cesty a ze středu Farmlandu není vidět žádný nápis hnízda na skalce; z pruhu u břehu se objeví nad skalkami naproti. Nápis zamčené parcely nebo zamčeného dílu mostu se objeví až zblízka (kamera do 44 studů), z dálky svítí jen parcela, která jde koupit.
18. **Objev ruiny:** postav se dovnitř půdorysu ruiny a ukliď poslední svítící kus: po objevu stojíš na zemi před dveřmi arény nebo chovny, čelem ke stavbě. Kdo stojí mimo půdorys, zůstane na místě.

## T51 Blackwake Run

Původní stav v první pracovní verzi parkouru šel vyvolat pádem mezi první dvě plošiny. Pirát se objevil až po pádu, chycení jen přesunulo postavu a odměna se připsala hned po doskoku na vzdálený okraj cíle.

1. Přes **Harbor** přijeď na původní společné molo. Kamera míří k oblouku a zůstává volná. Kapitán pozoruje hráče z člunu, na rameni má papouška a pod roztrženou nohavicí okousanou nohu. Vidíš **Home** a **Sails**. Hudební panel zmizel.
2. Začni pod obloukem. Přes bednu a dva sudy doskoč k lávce. Bez skoku projdi tři zužující se úseky kolem chapadel, přes dvě kachny pokračuj k dělu, ráhnu, stěžni a žralokovi. Pořadí hlídá server. Přesun přímo na konec žádnou odměnu nedá.
3. Spadni do vody během pokusu. Pirát seskočí, rozběhne se a chytí tě. **Home** nesmí honičku přerušit. Objeví se záběr zblízka a **YOU DIED**, zdraví klesne na nulu. Po obnovení postavy stojíš u startu. Staré vejce ani plachty se nezměnily. Jinde ve světě lze dál normálně plavat.
4. Dojdi k truhle s plným hnízdem. Původní vejce zůstane na místě. Uvolni hnízdo a zůstaň u truhly. Do hnízda přijde právě jedno vejce Magmaw se vzácností Rare. Pokud ještě zbývá vzor, získáš přednostně vybraný cíl v Sails. Zkontroluj návrat na molo a **Home**.
5. Zopakuj závod se starým vejcem a dalším volným hnízdem. Před dokončením převzetí spadni od truhly do vody. Smrt ukončí pokus a do druhého hnízda nic nepřibude.
6. S druhým hráčem ověř, že první vidí vlastní honičku a druhý může dál běžet. Na telefonu vyzkoušej vedení přes obě zatáčky a čitelnost pruhu i obrazovky smrti.

Automatická zkouška v `tools/blackwake-test.luau` je určená výhradně pro lokální kopii s vypnutým ukládáním a nákupy. Při běhu Studio přidá testovací skripty jen do paměti. Při spuštění nepoužívej produkční profil.

**22. 12. · Výsledek ve Studiu** · V Play postava fyzicky prošla 18 bodů, provedla 13 skoků a tři části lávky přešla pěšky. Při výchozím pohledu se pozice kapitána promítla do obrazu u všech 18 bodů. Prošly také pád, chycení, smrt, návrat, plné hnízdo a udělení jednoho vejce. U vybraných hraničních situací a testu dvou klientů skript přesouval postavy na zadaná místa. Hon za prvním hráčem neovlivnil dokončení druhého. Ruční ovládání na skutečném telefonu a návrat na uložený profil zbývají.

**Kapitán při hlídkování a chycení** · Náhledy v Blenderu používají polohu, tvar a barvu 239 částí herního modelu ze Studia. Světlo a pozadí patří k náhledu.

![[T51-kapitan.png|300]] ![[T51-chyceni.png|460]]

## T52 Přesun staveb přímo ve hře

Původní stav: farmu šlo přesunout jen přes **Build**, kde kamera odletěla nad ostrov a hráč se v nabídce ztratil.

1. Přijď k vlastní farmě. Nad ní je **Hold to move**. Podrž na ní levé tlačítko nebo prst. Kroužek u ukazatele se stáhne a asi po třetině sekundy se stavba zvedne. Kamera zůstane u postavy.
2. Táhni. Stavba jede po mřížce za ukazatelem, zelený podklad znamená volno, červený s důvodem ne. U kraje obrazovky se pohled posouvá. Kolečko nebo **R** stavbu otočí, na telefonu tlačítko otočení druhým prstem.
3. Pusť. U stavby jsou tři tlačítka: zrušit, otočit, potvrdit. Stavbu jde chytit znovu. Potvrzení ji položí a všechno ostatní zmizí, zrušení ji vrátí na původní místo.
4. Zopakuj s výběhem, arénou a chovnou, i na dalším ostrově. Krátký klik dál otevírá panel stavby, puštění po tažení ne.
5. Otevři **Build**. Hráč chodí dál, dole je jen řada staveb. Nová stavba se nabídne před hráčem. Pohled shora zůstává jen při výběru domova pro vejce nebo stěhovaného mazlíčka.
6. Na telefonu: prst, který hned jede, otáčí kamerou. Prst, který stojí, zvedá stavbu.

## T53 Úklid překážek po krocích

Původní stav: nad každou překážkou se zdálky točilo nářadí v plné velikosti a stačilo jedno podržení.

1. Zdálky nad překážkami nic není. Asi 11 studů od nejbližší vyskočí jedno malé nářadí, při odchodu zmizí.
2. Kámen: podrž **E**. Kámen se zmenší a zlatý kruh s **Now this side!** ukáže protější stranu. Odjinud práce nejde. Potom ještě jednou z boku.
3. Strom: zásek ho nakloní, druhý krok je z protější strany. Strom spadne směrem od hráče a zmizí. Hlína má tři místa kolem dokola.
4. Odměna přijde jednou, až po posledním kroku. Překážka u plotu, u vody a na mostě nabídne místo, kam se dá dojít.
5. Se dvěma hráči: druhý může pokračovat v rozdělané práci.

## T54 Prototyp novinek (24. 12.)

Zkušební sestavení má vlevo tlačítko **TEST** (klávesa T). Každá novinka má vypínač v `Config.PROTOTYP`. Co si autor nechá, to se zpevní, zbytek se smaže.

1. **Egg Hunt** · TEST → Hunt: Kraken Climb. Nahoře se ukáže pozvánka, Join tě vezme do přístavu. Otevřená je jen brána vybrané trati, na tabuli běží odpočet a pořadí. Dobíhá se do minuty po zavření. Za jeden lov je jedno vejce. Nový hráč bez mazlíčka pozvánku nevidí.
2. **Parťák** · My Pets → Take along. Mazlíček jde za tebou, vidí ho i ostatní, po kliknutí udělá trik. Za úklid, sklizeň, výhry, hnízda, lov a chůzi dostává XP, ukáže se „+8 XP“ a pruh u jména.
3. **Poklad** · TEST → Treasure map. Na ostrově svítí X, vykope se třemi kroky z různých stran, truhla dá zlato a gemy jednou.
4. **Počasí** · TEST → Golden Hour, Growth Spurt (do 0.42.0 Rainbow Rain, viz [[#T66 Kostkové UI (0.43.0)|T66]]), Shooting Stars. Obloha se změní všem, štítek odpočítává, po vypnutí se vše vrátí.
5. **Denní úkoly** · TEST → Finish daily tasks. Vyzvedni tři odměny, otevři truhlu a vezmi razítko. Podruhé už nic nepřibude.
6. **Training Dojo** · TEST → Training Dojo. U dveří Train otevře okno mazlíčka. Nauč útok, vylepši ho a vyměň třetí za jeden ze dvou naučených. Cena se odečte jednou. V souboji jsou až čtyři tlačítka, soupeř ohlásí zvláštní útok kolo předem.
7. **Update log** · Po nové verzi se hráči s mazlíčkem jednou samo otevře What's new. Potom je pod tlačítkem s knihou vpravo.
8. **Farma** · Okno Farm: domek úrovně 1 až 5, Corn a Starfruit, Sprinkler, Rich Soil a Scarecrow. Cena se odečte jednou a čísla u plodin se změní.

## T55 Kapitán přiváží trať (24. 12.)

Zapni TEST (klávesa T) → **Pirate arrives**. Každé stisknutí přiveze další trať.

1. Doma: zazní roh, nahoře je *Captain Blackwake is coming!* a jméno vejce.
2. Do 11 s se objeví kapitán zblízka, dupne a kamera letí za plošinami, které vyskakují z moře. HUD je schovaný a po scéně se vrátí.
3. Klepnutí nebo krok scénu ukončí. Kdo má otevřené okno, staví nebo je v přístavu, má kameru celou dobu svoji.
4. V 60 s se otevře brána. V 360 s se trať od konce potopí a kdo na ní stojí, vrátí se na molo.
5. Mezi lovy je moře prázdné.
6. Barva plachet a okrajů je modrá pro Rare a fialová pro Epic.
7. Robot `tools/blackwake-test.luau` projde všechny tři tratě a část se dvěma klienty.

## T56 Živí mazlíčci (24. 12.)

1. My Pets: na kartách má každý jiný výraz, vybraný na pódiu dýchá, mává, zařve a poskočí.
2. Souboj: při útoku řve a máchne tlapkami, při zásahu zavře oči, po výhře se raduje. Je mu vidět do tváře.
3. Dojo: při tréninku řve, po naučení se raduje.
4. Na telefonu se seznam My Pets posouvá plynule.

## T57 Živá okna Shop, Battle, Passes a Nests (24. 12.)

1. **Shop** · Klepnutí na kartu ukáže na pultu vejce s mazlíčkem. Tlačítko koupí vejce, a když chybí domov nebo hnízdo, řekne to a vede tam. Dole jsou tři hnízda s odpočtem a Hatch!
2. **Battle** · Proti sobě stojí tvůj mazlíček a další soupeř a řvou na sebe. První v řadě je ten s nejlepší šancí, zelená karta má výhodu, červená nevýhodu. FIGHT! přejde do arény, Continue zpátky do okna s dalším soupeřem.
3. **Battle bez arény** · Mazlíček prochází zarostlou ruinu, dole je rada, jak arénu najít.
4. **Passes** · Každý pass předvádí, co dělá.
5. **Nests** · Hotové vejce poskakuje a září, čekající má pruh, zamčené hnízdo ukazuje cenu v gemech. Vylepšení odečte gemy jednou.
6. Na telefonu na šířku se všechna čtyři okna vejdou a křížek jde trefit.

## T58 Sunset Isles (0.35.0)

Místní sestavení, tlačítko **TEST**.

1. **Breed:** My Pets → Breed. Vyber dva mazlíčky, přiběhnou k hnízdu a stoupají srdíčka. Po Breed běží pruh s časem, hotové vejce jde vyzvednout. Bez chovny je v okně ruina.
2. **Večer:** na serveru `workspace:SetAttribute("DobaTed", "vecer")` (`"zapad"`, `"den"`, `nil` podle času). Lucerny a světlušky svítí, nad Frostem je polární záře. Po počasí z nabídky TEST se obloha vrátí.
3. **Líhnutí:** `ServerStorage.Test:Invoke("profil", { lihen = { druh = "blesk", konec = os.time() - 1, cas = 10 } })`, Nests → Hatch! → domov. Zpomalení `HatchSceneSpeed`. Klepnutí scénu přeskočí.
4. **Posádka:** `workspace:SetAttribute("LovParta", 2)`, doběhni Egg Hunt. Přijde zlato za dva členy a gem.
5. **Build, kniha, Captain's Board, panel výběhu:** modely žijí, nic nepřetéká, na telefonu mají plochy aspoň 44 px.

## T59 Pet Party (0.36.0)

1. Čistý profil: kamera přiletí od moře, klepnutí ji přeskočí, HUD se vrátí. S vejcem v náručí vede k věži šipka.
2. **Battle → Fight:** nástup, „Your turn!“, 2 až 4 karty. Poslední úder je zpomalený, poražený si sedne. Continue vrátí okno Battle, křížek uprostřed souboje vrátí kameru i HUD.
3. TEST → **Pet makes a wish** (každý stisk jiné přání). F pohladí, svačina přes Feed, běh podél plotu, trik parťáka. Odměna XP a zlato.
4. **Farm:** zasadit, koupit vylepšení, sklidit. Vzácnou úrodu vynutí `workspace:SetAttribute("VzacnaPlodina", "obri")` nebo `"zlata"`.
5. Nakrmit z úrovně 3 na 4 a z 6 na 7: film s porovnáním sil, potom se vrátí My Pets.
6. Vylíhnout vejce: mazlíček je velký, jméno dole, HUD se vrátí.
7. **Pets → Collection**, **What's new**, **Harbor → Sails**. Doma nesmí Sails zakrývat denní úkoly.
8. TEST: lov, počasí a poklad naráz. Nahoře jsou nejvýš dva pruhy vedle rady.
9. **Dva klienti:** host pohladí cizího mazlíčka (oba 5 zlata jednou za 10 minut), vidí bublinu, vzácnou plodinu i souboj bez cizí kamery.

## T60 Friendly Isles (0.37.0)

1. **Dva klienti automaticky:** v Edit sestavení `ProbeTest-*` spusť `loadstring(game.ReplicatedStorage.Shared.VisitProbe.Source)()`. Výsledek je v Output za `[Visit] RESULT`.
2. **Islands:** doma na konci mola klávesa E. TEST → **Visit: guest arrives** ukáže okno s hosty, po zavření pruh hosta a srdce.
3. **Srdce:** host u srdíčka vedle brány drží E, oba dostanou 10 zlata. Podruhé ten den výzva zmizí.
4. **Výběh:** nakrm mazlíčka z panelu, běží k misce. V noci (`Lighting.ClockTime = 22`) se v domečku svítí.
5. **HUD:** Collect pošle mince do počítadla, splněná rada se odškrtne, zamčené dlaždice mají zámek.
6. **Battle:** po výhře nalétnou odměny, vpravo je postup a další soupeř. Po prohře poradí, co zkusit.
7. **Dojo:** klepnutí na útok ho předvede na panákovi ještě před koupí.
8. **Harbor:** rozhledna má dalekohled, při pohledu zmizí HUD i pruh lovu, křížek vše vrátí.
9. **Tratě robotem:** `loadstring(game.ReplicatedStorage.Shared.Probe.Source)()`, atributy `OnlyCourse` a `OnePlayer` zkouší jen jednu trať.

## T61 Say Hi! (0.38.0)

1. **Pozdravy:** klávesa G nebo modré tlačítko vpravo otevře kolo. Krok ukončí sed i tanec. S parťákem je uprostřed jeho tvář a pozdrav opakuje.
2. **Plácnutí:** TEST → **High five test friend**. Tlačítko se změní na „High five Test Friend!“, G dokončí plácnutí. XP dostane parťák jen se skutečným druhým hráčem.
3. **Ozdoby:** Build → **Decor**, tři stránky po čtyřech kartách. Potvrzení strhne cenu, další stejná ozdoba je dražší. Podržením se přesune, **Store it** ji uloží do zásoby. TEST → **Decorate island** postaví od každé jednu zdarma.
4. **Houpačka a sezení:** E posadí, skok vstane. Vyzkoušej i odplutí do přístavu vsedě.
5. **Hnízda v moři:** TEST → **Sea nest: next rock** přenese k další skalce. Podržené E vezme vejce, hlídač a sloup světla patří k plnému hnízdu.
6. **Moře:** TEST → **Dolphins and whale**. Želva připlave asi po šesti sekundách plavání.
7. **Blossom a Frost:** TEST → **Go to Blossom / Frost**. Tučňáci stojí na pláži vedle ledového oblouku.
8. **Tratě:** robot z T60, krok 9. Běh rychlejší než 8,3 až 9 s (podle tratě) vejce nedostane.
9. **Srdce na jiném serveru:** na testovacím účtu dej srdce, přejdi na jiný server a zkus to znovu. Druhé nejde.

## T62 First Steps (0.39.0)

1. **Čistý profil:** místní build bez ukládání začíná vždy znovu. Po příletu je dole prázdno a nahoře „Pick your first egg“.
2. **Odemykání:** vejce ve věži → Build, výběh → Nests, farma → Farm, vylíhnutí → Pets, úroveň 2 → Shop, úroveň 3 → denní úkoly, úroveň 4 → Battle se zámkem a Harbor, první výhra → pozdravy, Passes a What's new.
3. **Stopa:** šipky na zemi míří od hráče k cíli rady a u cíle zmizí. Po první výhře jen při rozbalené radě.
4. **Starý hráč:** profil s mazlíčkem má všechna tlačítka hned a bez oslav.
5. **Odplutí vsedě:** sedni si na houpačku, vypluj do přístavu a zpátky. Postava zůstane v cíli.
6. **Posádka:** dva hráči doběhnou stejný lov, oba dostanou zlato. Na jiném serveru ve stejném lovu už zlato nepřijde.
7. **Světla:** `workspace:SetAttribute("DobaTed", "vecer")` a TEST → **Decorate island**. Lampy při chůzi nesmějí rušivě blikat, hlavně na telefonu.

## T63 Gone Fishing (0.40.0)

1. **Sednutí:** v přístavu vlevo vzadu nebo na molu u domácího člunu stiskni E u „Fish“. Postava sedí na hraně, prut drží v pravé ruce, splavek letí na vodu.
2. **Záběr:** splavek se potopí a ukáže se vykřičník. Jedno klepnutí (tlačítko, E, myš), potom držet nebo klepat. Ryba přiletí do rukou s kartou.
3. **Rychlá zkouška:** TEST → **Fishing: rare bite** dá pokaždé jiný vzácný úlovek, sedmý je bota.
4. **Vzhled:** zkontroluj posed, ryby v rukou, tabuli Biggest catch, vlajky nad hlavou a tlačítko na telefonu.
5. **Konec:** krok, skok, otevřené okno, odplutí i tři propásnuté záběry rybaření ukončí a ovládání se vrátí.
6. **Dva hráči:** jedno místo obsadí jen jeden. Vedle sebe berou ryby rychleji. Robot: `loadstring(game.ReplicatedStorage.Shared.FishProbe.Source)()` v ProbeTest, asi minuta.
7. **Tempo:** úseky k Blossomu stojí 3000, 6000 a 9000, k Frostu 5000, 8000, 11000 a 16000. Starý profil s hotovým mostem o nic nepřijde.

## T64 Easy on the Eyes (0.41.0)

1. **Hlavní obrazovka:** počítadla, dlaždice i pravá tlačítka mají jednu tmavou barvu. Zelená znamená „teď můžeš“, zlatá „vybráno“ nebo „nové“. Zlato za minutu je malé pod zlatem.
2. **Okno:** svět za ním ztmavne. Zmizí rada, Collect, Harbor, pravá tlačítka i odpočet lovu. Klepnutí vedle okna ho zavře, na telefonu i nad joystickem. Na PC jde dlaždicí rovnou přepnout na jiné okno.
3. **Farma:** karty **Plant** a **Upgrades**. Ze zamčených plodin je vidět jen nejbližší a její Unlock vede na Upgrades. Zelená cena znamená, že na ni máš.
4. **Shop, Pets, Battle, Breed, Nests, Passes, úkoly, What's new:** žádné křiklavé podklady karet, úroveň je v tmavém štítku, vybraná karta má zlatý okraj.
5. **Telefon:** simulovaný iPhone 16. Texty se nepřekrývají, zlato, jídlo a gemy jsou v okně, protože okno zakrývá počítadla.

## T65 Wild Farmland (0.42.0)

1. **Čistý profil:** kamera ukáže slepičí dvorek vlevo a věž v pravém rohu. V panelu vlevo je úkol „Find your first egg“.
2. **Hromádky:** kopni, popojdi, kopni. Držení klávesy nestačí. Prázdná hromádka napíše „Just worms! Try another pile.“, vejce je ve druhé nebo třetí.
3. **Honička:** kohout zakokrhá a běží za hráčem jen on, slepice se dál pasou (od 24. 12. 17:30). Ve dvoře u věže je `Safe! They gave up.` a kohout to vzdá. Třetí klovnutí vrátí vejce do hlíny, další pokus je pomalejší. Vejce donesené k vratům věže se uloží do hnízda.
4. **Věž:** zezadu ke dveřím nevede cesta, dvůr má jeden vchod. Lucerny v noci nepřepalují.
5. **Překážky:** úrovně 1 až 3 se liší velikostí i rudou, pod některými je bedna.
6. **Příšery:** TEST → **Monster wave**. Hlína se třese, pak vylezou. Útok je F, levý klik, klepnutí nebo tlačítko s mečem. Parťák kouše sám. Zlato přijde po poslední ráně.
7. **Bezpečí:** ve dvoře příšery honičku hned vzdají a zahrabou se (`Safe! They gave up.`). Při otevřeném okně a stavbě neútočí, jen čekají, a po 14 s se zahrabou. Po třetí ráně se hráč probudí ve dvoře a o nic nepřijde.
8. **Vlny samy:** první asi 75 s po prvním mazlíčkovi, jen když je hráč doma a hýbe se.
9. **Hora:** TEST → **Crystal Mine**. Hora stojí vlevo vzadu naproti věži. Jeskyni otevře parcela 7, potom vozík dává zlato.
10. **Starý profil:** stavby z pravého rohu se přesunou jinam a nic nezmizí. Telefon: tlačítko s mečem nepřekrývá skok ani dlaždice.

## T66 Kostkové UI (0.43.0)

Co už prošlo Play, je v [[Deník|Deníku]] 24. 12. 10:40. Pravidla vzhledu: [[Náš styl UI]]. Příprava: TEST → **Full sample island** a **+10k gold, food, gems**. Prvních minut se to netýká, ty hlídá [[#T65 Wild Farmland (0.42.0)|T65]].

**Okna**

1. [ ] **Všechna okna:** cedule s názvem a výstupky v barvě okna, tenký lem, tmavý podklad, červený křížek v pravém horním rohu. Cedule nezakrývá obsah, křížek i klepnutí vedle okna zavírají. Dlaždice dole mají nádech barvy svého okna a otevřená zlatý obrys.
2. [ ] **Farm → Plant:** karty 3 × 2 v barvě plodiny. Zamčená je silueta se zámkem a `Needs house N`, rostoucí má `Growing`, nejlepší dostupná `BEST!`. Cena je zelená, jen když na ni máš. Šestá karta `Bigger House` ukazuje další domek a vede na Upgrades. Zasazení odečte cenu jednou.
3. [ ] **Farm → Upgrades:** čtyři karty (domek, Sprinkler, Rich Soil, Scarecrow) se stupni a účinkem. Nákup odečte cenu jednou a rozsvítí další stupeň, nejvyšší úroveň už koupit nejde.
4. [ ] **Panel habitatu:** cedule, lem i řádky mazlíčků mají barvu živlu. Jméno, výdělek a čísla XP jsou čitelné. `Feed` krmí, `Upgrade` je modré, červený křížek zavře. Zkus všechny čtyři živly.
5. [ ] **Karty v Build:** habitaty v barvě živlu, cena v zeleném štítku, jen když ji zaplatíš, zamčené ztmavené. Zkontroluj i **Decor** a že cedule Build nezakrývá karty.
6. [ ] **My Pets:** karta a jeviště v barvě živlu, kříženec přechází mezi dvěma. Filtr živlů funguje a při nedostatku místa se posouvá. `Take along` je modré, `Send home` zlatohnědé.
7. [ ] **Kniha:** otevřít z My Pets přes Collection, projít záložky živlů, objevený i neobjevený druh, zavřít.
8. [ ] **Shop, Nests, Battle, Passes, Dojo:** každé otevři a udělej jednu věc (koupit vejce, Hatch!, FIGHT!, prohlédnout pass, předvést útok). Cedule ani křížek nic nepřekrývají.

**Svět**

9. [ ] **Bubliny nad budovami:** hotová úroda má kostku s plodinou v její barvě, prázdná farma zelenou, vejce k vyzvednutí modrou. Kliknutí i E dělají totéž co dřív a bublina zmizí. Rostoucí farma ukazuje čas. S otevřeným oknem a při stavbě bubliny nejsou.
10. [ ] **Stavění:** postav habitat a farmu. Kostky přiletí a zapadají odspodu, kolem buší dvě paličky, práší se, na konci stavba poskočí (asi 2 s). **Žádný žlutý paprsek.** Potom nezůstane palička ani díl mimo místo. Vylepšení se přestaví rychleji, bez paliček.
11. [ ] **Growth Spurt** (dřív Rainbow Rain): TEST → **Weather: Growth Spurt**. Štítek říká `Crops grow twice as fast!`, oseté farmy jemně jiskří. **Žádná duha ani barevné kapky.** Čas u plodiny ubývá dvakrát rychleji, po **Weather: off** zase normálně.
12. [ ] **Proměna Baby → Junior ve výběhu:** nakrm mazlíčka z úrovně 3 na 4. Přehraje se film s porovnáním síly a zlata, potom se vrátí kamera i ovládání.
13. [ ] **Proměna mazlíčka, který jde s hráčem:** My Pets → `Take along`, potom ho převeď přes úroveň 4. Vznese se, zesvětlá, střídá starou a novou podobu a vyskočí větší. Přehraje se jednou a potom jde dál za hráčem, není dvakrát ani neviditelný. Zkus i přeskočení klepnutím a chvíli, kdy ho hráč veze na rameni nebo ve vodě.
14. [ ] **Dva hráči:** druhý vidí stavění i proměnu bez cizí kamery. Bubliny vidí jen majitel.

**Výzvy, ruiny a porost**

18. [ ] **Výzvy E, C a F:** tmavá kostka s klávesou pod místem, kterého se týká. Nezakrývá postavu ani bublinu s údery a jde na ni kliknout. Na dotyku má ikonku ruky a aspoň 44 px. Výzva, která se drží (důl), má dole zlatý pruh.
19. [ ] **Hradba:** od věže se do stran snižuje a mizí. Bezpečný dvůr ohraničuje jen barevný pruh v zemi, bez zdí.
20. [ ] **Porost:** nový hráč má parcely zarostlé. **C** seká trs, úder do překážky poseká i trsy kolem. Zhruba každý pátý trs dá 2 zlata, poslední na parcele 5. Zamčené parcely sekat nejdou.
21. [ ] **Dostavba ruiny:** po odklizení posledního kusu zůstane `Broken Arena Lv 0` se čtyřmi hromádkami. Každý úder kladivem postaví čtvrtinu z přilétajících kostek, čtvrtý spustí růst budovy a `LEVEL UP!`. Nic nestojí, stavět smí jen majitel a rozestavěný stav vydrží návrat do hry. Příprava: `Test:Invoke("profil", { ruiny = { arena = { o = 1, x = 29, z = 6, r = 1, stavba = 0 } }, zony = … })`.
22. [ ] **Starý profil:** odkrytá ruina bez údaje `stavba` se načte jako hotová budova a koupené parcely jsou čisté.
23. [ ] **Obrys výběhu:** zvýrazněný je jen výběh s otevřeným panelem. Po zavření panelu nesvítí obrys na celém ostrově.

**Telefon**

15. [ ] **Simulovaný iPhone 16 na šířku:** všechna okna z kroků 2 až 8. Cedule a křížek nejsou uříznuté horním okrajem, texty se nepřekrývají, plochy mají aspoň 44 × 44 px.
16. [ ] **Skutečný telefon:** Farm, panel habitatu, Build a jedna bublina prstem.
17. [ ] **Konzole:** po celém průchodu žádná chyba skriptu hry.

## T67 The Builder Moves In (0.44.0)

Nahrazuje starší kroky s kulatými tlačítky stavby, s výběrem domova shora a s létajícími kostkami (T66 krok 10). Zaškrtnuté kroky prošly v Play s jedním klientem na PC, důkazy: [[Deník]] 24. 12. 12:20. Příprava: TEST → **Full sample island**.

1. [x] **Přílet:** zeď z kostek s názvem hry se otevře, až je svět hotový. Kamera letí plynule a vrátí se k postavě.
2. [x] **První minuty:** vejce z hlíny do věže, `Build a Fire Habitat`, první výběh za 6 s, `Hatch!`, výběr domova, film, úkol `Build a farm house`.
3. [x] **Pokládání stavby:** cedule se jménem, cenou a časem, pod ní křížek, otočení a potvrzení.
4. [x] **Stavba:** přijde stavebník, vyroste lešení, budova přibývá od země a nic nelétá. Tabulka ukazuje zbývající čas.
5. [x] **Vylepšení:** `Building level N`, mazlíčci zůstávají a vydělávají, na konci `LEVEL N!`. Výběh, který by se zvětšený nevešel, vylepšit nejde.
6. [x] **Výběr domova:** kamera je nízko u výběhu a mazlíček se vznáší nad svým místem.
7. [x] **Líhnutí:** nový druh má film, známý druh jen oznámení `X hatched!`.
8. [x] **Krmení:** klepnutí na Throw i držení. Mazlíček jí, XP přibývá a povýšení rozsvítí další kostku.
9. [x] **Proměna v okně krmení:** přechod na úroveň 7 ukáže `LEVEL 7! Adult!` a dospělou podobu.
10. [x] **Jeskyně:** TEST → **60 crystals and cave**. Žíla se kope úder, krok, úder. Zlatá dá trojnásobek, netopýr se chytá klávesou E.
11. [x] **Trénink:** u oltáře krystaly zvednou útok, zdraví nebo zlato. Každý stupeň přidá aspoň 1.
12. [x] **Nálada:** TEST → **Mood** přepíná svítání, den, západ a noc. Noční lampy neoslňují.
13. [ ] **Dva hráči:** druhý vidí stavbu, lešení i horu a nemůže cizí žíly kopat ani u cizího oltáře trénovat.
14. [ ] **Telefon:** pokládání stavby, výběr domova, házení prstem a Pet Training na šířku i na výšku.
15. [ ] **Starý profil:** stavba, která by stála ve skále, se při načtení posune na volné místo. Zkus i téměř plný ostrov.
16. [ ] **Návrat do hry:** rozestavěná budova se za nepřítomnosti dostaví, krystaly, žíly a trénink zůstanou.
17. [ ] **Blossom a Frost:** vlastní nálada, pyl a ledový prach.
18. [ ] **Drobnosti:** přeskočení příletu klepnutím i mezerníkem, tlačítko **Map** s prodejem parcel, šipky mezi více výběhy, proměna Baby → Junior v okně krmení.

## T68 Castle by the Sea (0.44.1)

Podněty autora z hraní 0.44.0. Nahrazuje starší kroky s nápovědou uprostřed nahoře, s krmením po dávkách a s bojem jednoho mazlíčka v aréně. Kroky jsou zatím neodškrtnuté, výsledky patří sem a do [[Deník|Deníku]]. Příprava: kroky 2, 3, 8 a 9 na nové hře, ostatní po TEST → **Full sample island**. Nabídka TEST je jen ve Studiu.

**Svět**

1. [ ] **Kamenná hradba:** obejdi věž zezadu podél břehu. Místo bílého plotu tam stojí kamenná hradba s vežičkami, k moři nižší než u věže. Navazuje na boční zdi i na plot, nikde není díra, kterou by šlo projít nebo prokouknout.
2. [ ] **Rozkopaná hromada:** postav se mezi dvě hromady nebo překážky a jednou udeř. Zůstaň stát a po krátké pauze udeř znovu, krok stranou už potřeba není. Výzva zůstane na té rozkopané, dokud ji nedokopeš, teprve potom se nabídne sousední. Když od rozkopané odejdeš z dosahu, nabídne se zase nejbližší.
3. [ ] **Bezpečný dvůr:** vykopej první vejce a vběhni do dvora u věže. Ukáže se `Safe! They gave up.` a kohout jde domů. Potom TEST → **Monster wave**, nech se honit a vběhni do dvora: stejná hláška a všechny příšery se hned zahrabou, žádná nečeká u vchodu.

**Hlavní obrazovka**

4. [x] **TEST zlato:** TEST → **+10k gold, food, gems**. Počitadlo zlata hned stoupne o 10 000, jídlo o 5 000 a gemy o 50. Není potřeba nic otevírat ani čekat.
5. [ ] **Úkoly vlevo:** dlaždice se svitkem pod zlatem má červené číslo s počtem úkolů.
   - [ ] Nový úkol se sám vysune jako `New quest!` a po chvíli se schová. Uprostřed nahoře už žádná nápověda není.
   - [ ] Klepnutí na dlaždici i klávesa **Q** otevře a zavře seznam `Quests`, nejvýš čtyři řádky. Denní úkoly v něm nejsou, mají vlastní nástěnku vpravo.
   - [ ] Klepni na druhý řádek (`Tap a quest to follow it`). Přesune se nahoru se zlatým okrajem a šipky na zemi vedou k němu.
   - [ ] Splň sledovaný úkol: `Quest done!`, přeškrtnutý název, `Done!`, zelená fajfka a konfety. Oslava proběhne jednou a potom přijde další úkol.
6. [ ] **Klávesy:** na klávesnici mají štítek jen vybraná tlačítka.
   - [ ] **B** otevře stavění, **P** otevře a zavře mazlíčky, **Q** úkoly. Při psaní do chatu nedělají nic.
   - [ ] Při pokládání stavby **R** otočí, **Enter** potvrdí a **Q** zruší. Úkoly se přitom neotevřou.
   - [ ] U příšer **F** útočí, štítek je na tlačítku `Attack`.
   - [ ] Po přepnutí na dotyk (simulovaný telefon) všechny štítky zmizí, po návratu ke klávesnici se vrátí.

**Stavění a zeleň**

7. [ ] **Mezera mezi stavbami:** táhni novou stavbu těsně k jiné.
   - [ ] Náhled sám uskočí na nejbližší volné místo, nejvýš o 3 study. Mezi stavbami zůstane aspoň 1 stud, u staré ruiny aspoň 2, ploty ani zdi se neprolínají.
   - [ ] Kde blízko volné místo není a chybí jen mezera, je náhled červený s hláškou `Too close to another building. Leave a small gap.` Hlouběji v jiné stavbě píše `Something already stands here.`, na ruině `Old ruins stand here. Clear and rebuild them first.`
   - [ ] Stavby, které stály těsně vedle sebe už dřív, zůstanou na místě a jdou otočit i vylepšit jako předtím.
8. [ ] **Keře pod stavbou:** při pokládání přejeď náhledem přes zarostlé místo. Keře a tráva pod ním zmizí a za ním se vrací. Po zrušení (**Q**) jsou všechny zpátky, po postavení pod budovou žádný netrčí.
9. [ ] **Drobnější zeleň:** stromy, keře a kameny jsou z menších kostek ve více odstínech, koruny jsou zakulacené a nic nevisí ve vzduchu.
   - [ ] Slabé zařízení: v nabídce Robloxu dej ručně grafiku na 1 a začni novou hru, ať je ostrov celý zarostlý. V konzoli klienta spočítej díly: `local n = 0 for _, d in workspace.Overgrowth:GetDescendants() do if d:IsA("BasePart") then n += 1 end end print(n)`. Smí jich být nejvýš 280.
   - [ ] Totéž na nejvyšší grafice: zapiš počet a FPS. Trsy jsou na stejných místech a sekání **C** funguje na obou.

**Důl na drahokamy:** nahrazuje zlato z vozíku v T65 kroku 9.

- [ ] Kup parcelu 7 (nebo TEST → **Crystal Mine**). Ve vozíku čekají 4 tyrkysové kusy, `Collect` přidá přesně 4 gemy a ukáže `+4 gems!`. Zlato se nezmění. Potom cedule odpočítává `Next gem in 10:00`.

**Svačiny a přání:** nahrazuje starší kroky, kde svačina bylo běžné krmení.

- [x] Snack Stand u mola naproti věži (Play 24. 12., 1 hráč na PC): `Buy snack` odečte cenu z výzvy, šestou svačinu stánek odmítne a nic neodečte.
- [x] Mazlíček s přáním `Snack?` má přednost před bližším sousedem. **F** ubere jednu svačinu, přidá zlato a jídlo (XP nedává podle kódu, v Play neměřeno). Bez svačiny ukáže `Buy it at the Snack Stand!` a nic se neubere.
- [ ] Hraj 15 minut bez nabídky TEST: přání přijdou nejvýš tři. Host svačinu na cizím ostrově nekoupí.

**Mazlíčci**

10. [ ] **Krmení na 4 hody:** Pets → mazlíček → `Feed`.
    - [ ] Vpravo jsou čtyři dílky a `Throw 1 of 4`. Na tlačítku `Throw` je cena hodu, na úrovni 1 je to `-5`, na úrovni 2 `-20`. Každý hod odečte přesně ji a vyplní jeden dílek.
    - [ ] Čtvrtý hod vždy zvedne úroveň. Projdi aspoň dvě celé úrovně klepáním a jednu držením. Držení hranici úrovně nepřeskočí, další hod přijde až po `LEVEL N!`.
    - [ ] Vyházej jídlo, až na celý hod nestačí. Vpravo stojí `Need N food`, na jevišti `N more food for a throw. Harvest your farm!` a N souhlasí s tím, co do ceny hodu chybí. Nic se neodečte.
    - [ ] Tlačítko se změní na `Go to Farm` a otevře okno farmy. Bez jediné farmy je to `Build a farm` a otevře stavění.
11. [ ] **Mazlíček u hráče:** vezmi mazlíčka s sebou a pusť TEST → **Monster wave**.
    - [ ] Než ho vezmeš, je u něj napsáno, k čemu na mapě je. Hráč to pochopí bez vysvětlování.
    - [ ] Mazlíček sám útočí na příšery v okolí. S ním má rána mečem vyšší číslo než bez něj a starší mazlíček přidá i srdce. Když ho pošleš domů, výhody zmizí.
    - [ ] Chození, hlazení, přání, úklid ani boj nepřidají žádné XP. Zapiš XP před a po pěti minutách, změní ho jen jídlo.
    - [ ] TEST → **Pet makes a wish**, opakuj, dokud neuvidíš všechny druhy. Nikde není `Run with me!`, z každého přání je jasné, co udělat, a jde splnit. O svačinu si mazlíček neřekne, když na ni není jídlo.
12. [ ] **Tým v aréně:** sestav tým a začni souboj.
    - [ ] Do týmu jdou nejvýš tři různí mazlíčci a hráč určí jejich pořadí. Výběr vydrží zavření okna i návrat do hry.
    - [ ] Bojuje vždy jen jeden. Když padne, nastoupí další v pořadí a soupeři zůstanou životy, na kterých byl. Prohra přijde až po pádu posledního.
    - [ ] Silný mazlíček může vyhrát celý souboj sám, ostatní nenastoupí. Odměna přijde jednou.
    - [ ] S jediným mazlíčkem jde souboj normálně začít i dohrát, hra nečeká na tři.
    - [ ] Tým a mazlíček u hráče se neovlivňují: kdo padl v aréně, na mapě dál chodí a pomáhá.

**Podoby mazlíčků:** Baby Lv 1–3, Junior Lv 4–6, Adult Lv 7–9, Max Lv 10. Platí pro všech deset druhů.

- [x] Každý druh má čtyři vlastní modely a Max je asi dvakrát vyšší než Adult (Play 24. 12., 1 hráč na PC, všichni vedle sebe).
- [x] Proměna 9 → 10 v okně krmení: Max je celý v záběru a je vidět, že je obr (Bloomtail, Zephyrl).
- [x] Spánek: velcí mazlíčci mají nohy složené dopředu, nic netrčí nad hřbet.
- [x] Max jako mazlíček u hráče: chodí vedle něj, při **Show pet** stojí před ním a při hlazení mu nestojí v těle (Puddlefin).
- [x] Souboj s The Ember King s týmem na úrovni 10: oba bojovníci jsou celí mezi lištami, brána arény nepřekáží a po boji se vrátí.
- [x] Dva Max ve starém malém výběhu (12 studů) jsou menší a stojí uvnitř plotu. Mince visí nízko nad mláďaty a výš nad Max.
- [x] Tři a čtyři Max ve výběhu, dva v nejmenším (Play 24. 12., 1 hráč na PC, devět Max, 60 s): těla se neprolínají, přes plot přečnívá jen špička ocasu nebo listu, krátce a nejvýš 1,5 studu.
- [x] Hlazení Maxe v nejmenším výběhu ze stran plotu: mazlíček dojde, otočí se a mazlí se (Mossback, Cindrake).
- [ ] Křížení a trénink s Max rodiči od začátku do konce (viděné jen postavené modely).
- [ ] Ostrov plný Max na skutečném telefonu. Na PC 59 FPS, nejdelší snímek 31 ms.

**Opravené známé chyby (24. 12.)**

- [x] Padlá hvězda: 4 000 losování místa ve spuštěné hře, ani jedno v aréně nebo dojo.
- [x] Mapa z Build na malém telefonu (simulovaný Galaxy A06) i na PC: místo useknutých názvů jsou na stavbách obrázky.
- [x] Zvuky okolí: na louce, na pláži, na moři a v jeskyni hraje správná nahrávka (změřeno v Play).
- [ ] Poslechni zvuky ušima: moře u břehu, ptáci na louce ve dne, kapky v jeskyni. Nic nesmí být moc hlasité ani se slyšitelně opakovat.
- [x] Starý plný ostrov s budovou ve skále (Play, zkušební profil): aréna čeká v Build zdarma, chovna našla místo, za dojo se vrátilo 200 zlata.
- [x] Vylepšení habitatu dokončené mimo hru (Play, zkušební profil): dokončené 60 s po odchodu 5 400 zlata, 30 s před návratem 1 845, bez vylepšení 1 800.
- [x] Výběh ve skále na plném ostrově (jen výpočet, 6 ostrovů): když pro něj není místo, zmizí, hráč dostane jeho cenu a zlato z pokladny a mazlíčci se přestěhují. Druhé načtení už nic nezmění.
- [x] Max jde pohladit ze všech čtyř rohů nejmenšího výběhu.
- [x] Zralá farma se sklidí krátkým klikem na záhon, klikem na ikonu i klávesou `E`. Mince nad výběhem se vybere klikem.
- [x] Tlačítka `Move` se jménem mazlíčka mají na simulovaném Galaxy A06 písmo 11 bodů a celá jména.
- [ ] Přepni se do jiného okna a vrať se klikem přímo na zralou farmu: nesmí se sklidit. Další klik sklidí.

**Gemy až s jeskyní** (Play 24. 12., 1 hráč na PC, zkušební profil)

- [x] Bez jeskyně není počítadlo gemů ani žádný text nebo ikona gemu na obrazovce.
- [x] Nests: druhé hnízdo `Unlock 500` za zlato (1200 → 700). Třetí hnízdo a Faster nests píšou `Open the cave`, podvržená zpráva neprojde.
- [x] Build → Decor: Statue a Glow Tree jsou zamčené siluety, klepnutí napíše `Open the cave at the end of Farmland first.`
- [x] Dojo: třetí úroveň útoku píše `Open the cave`, podvržená zpráva neprojde. S jeskyní se koupí za 3 gemy.
- [x] Captain's Board: dárek za 4. a 6. razítko je do té doby zlato.
- [x] Po koupi parcely 7 počítadlo naskočí a přičte dřív nasbírané gemy (7). Vozík přidá další 4.
- [x] Když soused vybere vozík, hráč bez jeskyně nápis o gemech nevidí (podvržená zpráva, ne druhý klient).
- [ ] Bedna, výsledek souboje a odveta krále bez jeskyně: ve zdroji bez gemů, ve hře neviděné.

**Uložení, dva hráči a telefon**

13. [ ] **Starý profil:** na testovací hře načti kopii profilu uloženého ve verzi 0.44.0 nebo starší. Před načtením a po něm zapiš a porovnej:
    - [ ] zlato, jídlo a gemy (zlato smí být vyšší jen o výdělek za nepřítomnost),
    - [ ] každého mazlíčka: druh, úroveň, XP a trénink,
    - [ ] stavby: počet, úroveň, místo a otočení, i ty těsně vedle sebe,
    - [ ] postup v příběhu, koruny, krystaly a mazlíčka, který chodí s hráčem.
    - [ ] Profil bez týmu dostane použitelný tým a může hned do arény. Mazlíček s rozdělaným XP o nic nepřijde, do nejbližší úrovně mu stačí nejvýš 4 hody a poslední může být levnější. Druhé načtení už nic nezmění.
14. [ ] **Dva hráči:** druhý hráč vidí hradbu, cizího mazlíčka i jeho útoky na příšery. Každý má vlastní úkoly, tým i keře pod svým náhledem. Dva souboje týmů naráz se nepletou a odchod jednoho hráče uprostřed boje druhému nic nepokazí.
15. [ ] **Telefon:** simulovaný iPhone 16 na šířku, potom skutečný telefon. Projdi panel úkolů, krmení, kartu mazlíčka, výběr týmu, střídání v aréně a srdce nad tlačítkem útoku. Texty se vejdou, nic se nepřekrývá, tlačítka mají aspoň 44 × 44 px a otevřený seznam úkolů nezakrývá joystick ani skok.
16. [ ] **Konzole:** po celém průchodu žádná nová chyba skriptu hry.

## T69 Rostoucí farma a rychlejší hra (stále 0.44.1)

Zaškrtnuté kroky prošly v Play 24. 12. s jedním hráčem na PC a zkušebním profilem.

1. [x] **Zarostlá farma:** nová hra ukáže úkol `Clear your old farm`. Šest trsů jde vysekat z jednoho místa, potom se odemkne Farm a přijde úkol `Plant Berries`.
2. [x] **Druhá farma při zarostlé první:** dlaždice Farm zůstane odemčená.
3. [x] **Růst farmy:** úrovně 2 až 5 mají jiné pole, domek, plot a vybavení.
4. [x] **Stavba zavírá:** farma ve stavbě nejde osít ani sklidit a plodina na ní neroste, ani při Growth Spurt. Výběh ve stavbě nevydělává.
5. [x] **Dostavba mimo hru:** po načtení se farma dostaví a doroste, sousední ruina zůstane na místě.
6. [x] **Kopání na místě:** překážka se rozbije bez kroku stranou.
7. [x] **Hrad:** od moře i zevnitř jedna hradba, žádný druhý plot.
8. [x] **Souboj:** tah asi 1,8 s, klepnutím 1,3 s. Po Continue se vrátí okno Battle s další zkouškou.
9. [x] **Křížení:** po vyzvednutí vejce je vybraná stejná dvojice, rychlé druhé klepnutí neutratí zlato.
10. [x] **Dojo:** nový útok má scénu, vylepšení proběhne přímo v okně.
11. [x] **Ozdoby:** druhá stejná ozdoba začne se stejným otočením.
12. [x] **Simulovaný iPhone 16:** hlavní obrazovka, Farm, Battle, souboj, Build, pokládání ozdoby a My Pets bez překryvů.
13. [ ] **Nápis kapitána Blackwakea** se neobjeví přes otevřené okno, po zavření okna ano.
14. [ ] **Přesun mazlíčka** mezi dvěma výběhy stejného živlu: přistání se neusekne.
15. [ ] **Dva hráči:** druhý vidí zarostlou i rozestavěnou farmu souseda a nemůže na ní nic dělat.
16. [ ] **Skutečný telefon.**

## T70 Nový vzhled UI (stále 0.44.1)

Zaškrtnuté kroky prošly v Play 24. 12. s jedním hráčem a zkušebním profilem.

1. [x] **Hlavička:** Shop, Farm, My Pets, Collection, Battle, Passes, Nests, Breed, Feeding, Captain's Board a What's new mají pruh přes celou šířku. Přepínače, zůstatky a křížek leží v něm a nepřekrývají se.
2. [x] **Lišta měn:** zlato, jídlo a gemy jsou v jednom pruhu. Bez otevřené jeskyně je kratší a gemy v ní nejsou.
3. [x] **Collect:** přírůstek se ukáže pod správnou ikonou.
4. [x] **Zamčená dlaždice:** ztmavne celá i s výstupky a má zámek.
5. [x] **Málo zlata v Breed:** hláška na růžovém pruhu je čitelná.
6. [x] **Simulovaný iPhone 16:** hlavní obrazovka, Pets, Battle, Farm, Shop a Passes. Křížek má 44 px.
7. [ ] **Dojo, Pet Training, Islands a Sails** otevřené ve hře s obsahem (zatím jen rozložení).
8. [ ] **Skutečný telefon.**

## T71 Hladcí mazlíčci (stále 0.44.1)

Zaškrtnuté kroky prošly v Play 24. 12. s jedním hráčem na PC a zkušebním profilem.

1. [x] **Vzhled:** všech deset druhů ve čtyřech podobách je hladkých, stojí čelem dopředu a každá podoba vypadá jinak.
2. [x] **Výběh a parťák:** mazlíček mrká, chodí a Max se vejde do výběhu.
3. [x] **Krmení a proměna:** Voltail po čtyřech hodech vyroste z Adult na Max.
4. [x] **Líhnutí:** mládě vyskočí z vejce a ukáže se jméno.
5. [x] **Souboj:** tři soupeři za sebou, po výhře je vidět celá hlava Maxe.
6. [x] **Socha:** nejlepší mazlíček ve zlatě.
7. [x] **Kniha:** neobjevený druh je jen tmavý stín.
8. [x] **Korunka strážců** sedí na hlavě (Old Thornback v Play, ostatní tři jen návrh polohy v Edit).
9. [ ] **Skutečný telefon** s plným ostrovem a dva hráči.

## T72 Svěží UI (stále 0.44.1)

Zaškrtnuté kroky prošly v Play 24. 12. s jedním hráčem a zkušebním profilem. Měřič je `tools/ui_kontrola.luau`.

1. [x] **Hlavní obrazovka** na PC i na simulovaném iPhonu 16: světlé štítky, lišta dole, měřič 0 problémů.
2. [x] **Okna** My Pets, Collection, Battle, Farm, Feeding, Shop, Nests, Passes, Breed, Dojo, Pet Training, úkoly, denní úkoly, novinky a panel výběhu: světlá, měřič 0 problémů.
3. [x] **Stavění:** nabídka, výběr živlu, položení domu, mapa ostrova a karta stavby na telefonu.
4. [x] **Nákup:** vejce za 50 zlata se koupí a začne se líhnout.
5. [x] **Krmení:** čtyři hody zvednou Puddlefina z úrovně 7 na 8.
6. [x] **Souboj:** celý až po výhru na PC, první tah na telefonu.
7. [x] **Nový hráč:** přílet, uvítání a první cíl.
8. [x] **Ikony** jsou vidět: PC hlavní obrazovka, Build, Pets, Battle, Passes, Nests, denní úkoly, novinky, pozdravy, úkoly; simulovaný iPhone 16 hlavní obrazovka, Pets, Battle, mapa ostrova. Všech 380 obrázků v UI bere atlas `93266897629082`.
9. [ ] **Plavba, rybaření, přístav a návštěvy** v novém vzhledu. Prošlo: přístav, ukazatel závodu před startem, rybaření, dalekohled, okna Islands a Sails. Zbývá: průběh závodu a návštěva cizího ostrova.
10. [ ] **Skutečný telefon.**

## T73 Vzhled podle živlů (stále 0.44.1)

Nahrazuje vzhled z T72. Zaškrtnuté kroky prošly v Play 24. a 25. 12. s jedním hráčem a zkušebním profilem.

1. [x] **Hlavní obrazovka** na PC ve dne i večer a na simulovaném iPhonu 16: ikony na míru, tmavé podložky, ostrov je vidět, měřič 0 problémů.
2. [x] **Okna na PC:** Pets, Collection, Breed, Feeding, Battle, Shop, Build a Decor, Passes, Nests, úkoly, Captain's Board, novinky.
3. [x] **Okna na simulovaném iPhonu 16:** Pets, Battle, Shop, Farm.
4. [x] **Souboj** se strážcem Old Thornback od prvního tahu po výhru: odměna 300 zlata, 3 gemy a vejce, další etapa se nabídne.
5. [x] **Lov vajec** hlásí na ostrově jen jeden pruh s tlačítkem Join.
6. [ ] **Dojo, Pet Training, Islands, Sails, plavba, závod a návštěva cizího ostrova** v tomto vzhledu.
7. [ ] **Načítací obrazovka** na skutečném telefonu a na pomalém připojení.
8. [ ] **Skutečný telefon a dva hráči.**

## T74 Plynulí mazlíčci a klid ve výběhu (stále 0.44.1)

Zaškrtnuté kroky prošly v Play 25. 12. s jedním hráčem na PC a zkušebním profilem (deset mazlíčků ve čtyřech výbězích).

1. [x] **Parťák při chůzi:** Zephyrl střídá nohy a neskáče snožmo, rozbíhá se a brzdí postupně, při otočení hráče ho oběhne.
2. [x] **Parťák na schodech** (Vapurr): vyběhne na terasu a zpět bez trhnutí.
3. [x] **Mazlíčci ve výběhu** jdou plynule a nohy se jim hýbou v každém snímku. Dál od hráče se šetří.
4. [x] **Lehnutí:** dospělý i Max leží na tlapkách, nikdy s chodidly nahoru.
5. [x] **Cedulky se jmény:** nejvýš čtyři u hráče, nikdy přes sebe. Při stavění žádná.
6. [x] **Vnitřky oken** na PC: Passes, Nests, Breed, Shop, Battle, Collection, Build, novinky, Captain's Board mají obrázky živlů.
7. [ ] **Cedulka a bublina Snack?** u stejného mazlíčka: bublina má přednost.
8. [ ] **Telefon a dva hráči:** cizí parťák, cizí ostrov s mazlíčky, výkon.
9. [ ] **Hlazení velkého mazlíčka** přes roh s domečkem a **rychlé líhnutí**: mazlíček se nechá hladit, jméno se ukáže až s ním. Opraveno jen ve zdroji.

## T75 Tři dungeony a král (0.45.0)

Návrh je v [[Dungeony]], čísla pater v `shared/Boj.luau`. Nahrazuje kroky 1, 3, 5 a 6 z T35. Postup je v profilu jako `dungeony = { 0..10, 0..10, 0..10 }`, `kralPadl` a značka `pribeh = 2`; `patro` je jen počet poražených soupeřů (0 až 31). Zaškrtnuté kroky prošly výpočtem nebo ve zdroji, Play na dungeonech ještě neproběhl.

1. [x] **Obtížnost (výpočet):** patra rostou plynule, Old Thornback, Lady Petalwing, Frostjaw a král jsou stejně silní jako dřív.
2. [x] **Místo pro zříceniny (výpočet):** nejbližší cizí věc je 41 studů od poloostrova.
3. [ ] **Nový hráč** vyhraje patra 1 až 10 v aréně. Na desátém dostane vejce, trofej a klíč.
4. [ ] **Zamčené místo:** bez ostrova Blossom je u jeho záložky zámek, tlačítko `Locked` a věta o mostu. Server souboj nezačne.
5. [ ] (Souboj uvnitř i kamera ověřené 25. 12. na obou místech, chybí příchod po lávce.) **Zřícenina** na Blossom i na Frost: přes plot vede mezera a lávka, u brány svítí výzva `Battle`, okno se otevře na správné záložce a boj proběhne uvnitř. Kameře nic nestojí ve výhledu.
6. [ ] **Král** má v záložce tři klíčové dírky. Bez tří klíčů nejde vyzvat, s nimi bojuje v aréně.
7. [ ] **Prohra:** jde hned bojovat znovu.
8. [ ] **Opakování:** po desátém patře se opakuje strážce za desetinu zlata, bez vejce a klíče. Odvety krále dávají koruny jako dřív.
9. [ ] **Starý profil** (`pribeh = 1`): `patro` 4 → 10/10 na Farmlandu, 6 → 10, 5, 0, 13 → všechno a poražený král, `kral` zůstane. Uložit, odejít, vrátit se: nic se nepřepočítá podruhé.
10. [ ] **Telefon:** čtyři záložky, cesta deseti pater a věta v pruhu jsou čitelné a jdou trefit prstem.
11. [ ] **Dva hráči:** host vidí zříceniny, souboj v nich i trofeje.

## T76 Nové UI (0.46.0)

Nahrazuje vzhled z T70, T72 a T73 a popis oken v T31, T35, T57 a T75 (záložky, dvoustrany knihy, zlatý rám). Pravidla jsou v [[Náš styl UI]]. Okno ve Studiu otevře atribut hráče `OtevriOkno` (Souboj, Sbirka, Obchod, Passy, Hrad, Krizeni, Farma, Ostrovy, Ukoly, Novinky, Plachty, Dojo), prázdný text ho zavře. Postup v dungeonech přidají příkazy TEST > `Dungeons: …`.

1. [x] **Rybaření** v přístavu: `Pull now!` se ukáže do několika vteřin, ryba jde vytáhnout, přijde jídlo, zlato a zápis na tabuli. (Od přestavby panelu do 0.45.0 záběr hráč neviděl.)
2. [x] **Okna na PC:** My Pets, Dojo, Captain's Board, Farm, Breed, Nests, Islands, Battle. Nic se nepřekrývá ani nepřečnívá.
3. [x] **Vzácnost** mazlíčka má tmavý štítek a jde přečíst na každém živlu.
4. [x] **Mapa v Build:** karta stavby má Move a panel u přesunu píše správný živel. Na simulovaném iPhonu 13 se ikony nepřekrývají.
5. [x] **Shop bez volného domova:** `Build home` rovnou začne pokládat habitat správného živlu.
6. [x] **Souboj s králem:** rána do vlastního mazlíčka je červená, po prohře je u soupeře `Try again` a rada.
7. [x] **Simulovaný iPhone 13:** hlavní obrazovka, My Pets, Dojo, Breed, Shop a Build jsou čitelné.
8. [ ] **Breed s hotovým vejcem** bez volného domova: tlačítko vede na stejné místo jako v Shopu.
9. [ ] **Feeding a Pet Training** po poslední úpravě: hotové úrovně jsou tmavé se zelenou fajfkou, nic nepřečnívá.
10. [ ] **Farma se zralou plodinou** píše na kartě `Ready!`.
11. [ ] **Skutečný telefon a ovladač:** všechna okna, zvlášť malé popisky pod 12 bodů.

## T77 Pevná tlačítka a hranatí mazlíčci (0.47.0)

Nahrazuje vzhled z T76, chování oken platí dál. Pravidla jsou v [[Náš styl UI]].

1. [x] **Úvod:** čtyři barvy živlů, čtyři hranatí Max mazlíčci a jméno hry.
2. [x] **Build:** vybrat, `Place`, položit, stavba začne a zlato ubude. Mapa a panel výběhu.
3. [x] **My Pets, Book, Breed, Feeding** včetně čtyř hodů a proměny na Max.
4. [x] **Battle:** výběr týmu, celý souboj, výhra a zlato.
5. [x] **Dojo:** naučit útok, film tréninku, nový útok je v řadě a jde vylepšit.
6. [x] **Shop, Nests, Farm, Passes, Captain's Board, What's New, přístav.**
   - Od 25. 12. odpoledne platí i: **Farm** jde ovládat hned prvním klepnutím (Plant, Harvest, Upgrade, záložky). Keře se sekají klávesou E a výzva nezmizí, když se u parťáka objeví Pet. Na tlačítkách nejsou klávesy. Parcely nemají cedule, u další parcely je jen `E Buy land` s cenou.
7. [x] **Simulovaný iPhone 14:** hlavní obrazovka a dvanáct oken, nic nepřetéká a tlačítka jdou trefit.
8. [ ] **Skutečný telefon.**
9. [ ] **Zvuk:** cvaknutí tlačítek poslechem, nesmí otravovat.
10. [ ] **Ovladač** ve všech oknech.
11. [ ] **Mrkání, chůze a jídlo** u všech deseti nových druhů. Výpočtem prošlo všech 40 podob ve 14 pózách a dvou krocích: víčka se zavřou a nic nezajede pod zem. Zbývá pohled ve hře, hlavně spánek a sezení: Cindrake Max a Mossback Max (ocas), třetí podoba Frostnipa (zvednutá hlava) a Magmawa (klepeta).
