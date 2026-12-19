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

- [ ] Na testovacím profilu s mazlíčkem a 2 500 zlatými nejdřív zkus Frost. Musí zůstat zamčený. Odemkni Blossom, potom Frost. Zůstatky po nákupu mají být 2 000 a 0. Dvojklik nesmí strhnout cenu dvakrát.
- [ ] Přejdi po obou mostech s postavou. V **Build** klikni na obsazený výběh, přepni na jiný ostrov a klikni na **+**. Mazlíček má stejné ID, úroveň i příjem. Původní místo se uvolní.
- [ ] Při plných 36 místech zkus koupit a křížit. Zlato se nesmí odečíst. Ve dvou klientech ověř, že stavba jednoho hráče nezmění pozemky druhého.

## T4 Věž

- [ ] Projdi pět pater a poté zbytek věže bez passů. Ověř prohru, odměny, obsazenou líheň a první vítězství nad bossem.
- [ ] Zkontroluj obtížnost. Pro původní hodnoty má Magmaw na konci 658 HP. Výpočet pro úroveň 10, vždy silnější útok hráče, soupeřovy útoky 50/50 a rozptyl 0,9–1,1 dává nejvyšší šanci Dunerake asi 0,046 % na pokus. Pro porovnání vyzkoušej na testovací kopii násobek HP 1,3 místo 2. Výsledek výpočtu ověř hraním.

## T5 Návrat do hry

- [ ] V soukromé testovací hře zaznamenej pozemky, ostrovy, mazlíčky, zlato, vejce, úrodu a patro. Odeber se ze hry, vrať se, srovnej stav a ověř offline příjem. Opakuj s vypnutím celého serveru.
- [ ] Na kopii starého profilu bez pole `pozemky` zkontroluj, že každý mazlíček dostal jeden domov. Profil s vejcem a 40 zlatými si zachová obojí. Profil bez vejce, mazlíčka a příjmu s 20 zlatými dostane rezervu do 50. Další načtení částku nezvýší.

## T6 Passy

- [ ] Ověř zrychlení líhnutí a dvojnásobek úrody s passem i bez něj. Ověř dvě souběžná vejce, poslední volné místo, přesun a návrat do hry. Použij testovací režim bez skutečného utrácení.
  - 19. 12., 0.21.0, Studio Play, účet autora (vlastní všechny tři passy): líhnutí 8 s místo 15, sklizeň 30 místo 15, dvě vejce souběžně, druhé vejce nešlo koupit bez druhého volného výběhu, vejce z druhé líhně se vylíhlo na zvolené místo, po Stop → Play zůstalo vejce v první líhni i oba mazlíčci. Zbývá: hráč bez passu, nákupní okno, poslední volné místo.

## T7 Před vydáním

- [ ] Nový hráč bez nápovědy od autora postaví domov, vylíhne mazlíčka, sklidí jídlo a najde souboj. Zapiš první místo, kde zaváhal.
- [ ] Ověř název, ikonu, náhledy, anglické texty a server pro osm hráčů. O zveřejnění rozhoduje autor.
