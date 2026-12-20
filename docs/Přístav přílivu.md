# Přístav přílivu

![[Pristav-prilivu.png]]

*Výtvarná studie. Hlavní motivy jsou mušle s píšťalami, dvě propletené brázdy a plachty s vlastním vzorem. Domy jsou kvůli kompozici blíž u sebe. V herní kameře shora musí zůstat vidět všechny čtyři klávesy. Zvířátka na obrázku jsou ukázkou měřítka, finální druhy zvolí autor.*

[[Mozek]] · [[Hra]] · [[Píseň dvou břehů|Jak se hraje ve dvou]] · [[Vlajky a návraty|Proč se vracet]] · [[Zkouška společného světa|Co ověřit]]

> Po vodě ke mně doplula světelná vlna. Na protějším molu stála holka s modrým mazlíčkem. Stoupl jsem si na druhou značku a z našich barev se na moři upletl vzor. Teď ho mám na plachtě. Chci vidět, co má doma ona.

Tohle je návrh jednoho herního zážitku pro **Element Isles**. Autor chce osobitý vzhled, společný svět, setkávání, spolupráci a dlouhodobý postup. Pracovní řešení níže je určené k vyzkoušení. V prototypu 0.21.0 zatím přístav není.

## Kde se hráči skutečně potkají

Na jednom serveru sdílí až osm lidí **jediné moře a jeden veřejný přístav**. Vlastní domovy zůstávají na okraji mapy. Mezi nimi se dá cestovat, aniž hráč opustí server. V přístavu je vidět každý přítomný avatar, jeho vybraný společník a jeho vlastní vlajka. Z mapy lze poznat, kdo právě hraje u varhan a kdo přijímá návštěvy. Soukromá místa nebo jiné servery mapa neukazuje.

**Problém dnešní mapy.** V `Rozlozeni.luau` je devět míst pro osm hráčů, sousední středy jsou 232 studů od sebe a střed kruhu leží asi 339 studů od základního ostrova. Kamera sleduje postavu zblízka a při běžné chůzi míří od středu ven. Hráči se tak mohou celou dobu míjet.

| Místo | Jak funguje návrh |
|---|---|
| Střed moře | Kolem bodu (0, 0, 0) postav veřejné molo o průměru přibližně 76 studů. Nízká voda pod roštem, společné varhany u zadního okraje, čtyři hrací značky v otevřené přední části. |
| Vnitřní břeh Meadow | Molo u místního záporného Z, přibližně 60 studů od středu vlastního ostrova. Od spawnu k němu vede viditelná řada praporků. Stávající mosty k Blossom a Frost zůstanou na druhé straně. |
| Cesta lodí | Vlastní člun poznáš podle vlajky. Jedním klepnutím vyber **Harbor** nebo **Home**. První pokus může použít krátký střih s brázdou na hladině. Později vyzkoušej asi pětisekundovou plavbu, kterou lze přeskočit. |
| Návštěvy | Na zábradlí přístavu vlají praporky přítomných hráčů. Klepnutí na praporek ukáže jméno, společníka a možnost **Visit**, pokud majitel otevřel návštěvy. Vlastní ostrov má vždy dostupné **Home**. |

### Příchod na server

**První vstup** · Postava vystoupí na společném molu. Před sebou vidí ostatní a nástroj. U svého člunu vidí stejný vzor jako na ceduli svého prvního domova. Může ihned zvolit **Home** a stavět. Pokud se přidá k hraní před prvním vejcem, použije malou lodní píšťalku. Nic si nemusí koupit. Sleduj, jestli příjezd neoddálil první výběh natolik, že hráč zabloudí.

**Návrat** · Pokud hráč odešel doma, vrať ho domů. Když byl na návštěvě nebo v přístavu, vrať ho na veřejné molo. U domácího mola se při živé výzvě na chvíli napne směrová vlajka a z vody se k němu rozběhnou dva oblouky. Hráč si může dopěstovat jídlo, signál nic nepřeruší.

**Když se lidé nepotkají** · Nejdřív změř, kolik lidí přístav vidělo a jak dlouho v něm společně pobyli. Vyzkoušej přesun vstupu k věži ke společnému molu jako další cestu k existujícímu boji. Nech možnost začít boj i z domova. Povinná plavba před každým bojem by se rychle omrzela.

## Podpis světa

Zdejší obyvatelé staví hudební nástroje z lodí, mušlí a větru. **Stejný motiv se v různém měřítku opakuje od vejce po celý přístav.** Vše kresli tak, aby to šlo přečíst zešikma shora.

- **Silueta.** Z moře vyrůstá rozevřená mušle z nestejně dlouhých píšťal. Na jedné straně šlape vodní kolo, na druhé stojí zahnutý mosazný zvon. Nad ním jediná dlouhá rozeklaná vlajka ukazuje vítr. Ze tří čtvrtin mola zůstává volný výhled na protihráče.
- **Povrch.** Jantarové fošny `#C48646`, slonovinová keramika `#F6E8C6`, patinovaná měď `#398E89`, hluboká modř `#173950`. Korálová `#ED654B` označuje délku aktivní stuhy nebo místo dalšího kroku. Svítí jen právě hraná drážka. V klidu jde poznat kudy proud poteče podle reliéfu.
- **Domov.** Střecha líhně vypadá jako poloviny rozlomené mušle. Na sloupku výběhu je vyřezaný znak obyvatele. Vchod na farmu tvoří nízká svinutá plachta. Hráčův vlastní vzor se opakuje na molu, člunu a ohrádce oblíbeného mazlíčka.
- **Pohyb a zvuk.** I na prázdném serveru voda pomalu otáčí kolem. Při prvním tónu se pohne konkrétní klapka. Odpověď druhého hráče rozvine praporek a rozezní druhou barvu nástroje. Obě drážky se setkají a motiv přejde do brázdy za člunem. Celou posloupnost musí jít sledovat bez zvuku.
- **Rozhraní.** Jedna smaltovaná destička u dosažitelné věci, vyražený symbol a krátké sloveso. Při společném hraní uvolni střed obrazu. Vlastní postavu odliší přerušený kroužek pod nohama, spoluhráče vzor vlajky a jméno při přiblížení. I ve stupních šedi odlišíš slunce, vlnu, mušli a hvězdu.

## Co musí být vidět na jediném snímku

Dva avataři na různých koncích téhož světelného vzoru, dva různě tvarovaní společníci a za nimi neobvyklý nástroj s kolem. Na kraji obrazu čeká člun s hráčovým praporkem. Když tento záběr zůstane čitelný po vypnutí všech názvů a tlačítek, máme použitelný podklad pro další vývoj i ikonu.
