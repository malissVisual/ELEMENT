# Řeč ostrovů

Společná výtvarná předloha pro všechny tři ostrovy je v [[Přístav přílivu|Přístavu přílivu]]. Přenes na každý z nich rozpoznatelný detail mušle, vyřezávanou drážku a vzor hráčovy plachty. Rozdíl mezi ostrovy vytvářej krajinou, světlem a zvukem.

[[Zážitek ze hry]] · [[První výběh]] · [[Hra#Pracovní druhy pro testy|Pracovní druhy]]

Návrh pro vzhled a chování. Nejdřív udělej čitelný jeden záběr z normální herní kamery. V něm musí být poznat avatar, jeho cíl a cesta k němu.

## Každý ostrov má svůj obrys

| Ostrov | Z dálky a shora | Po příchodu pěšky | Jeden zvuk v klidu |
|---|---|---|---|
| Meadow | Měkký oblouk písčiny, nízké koruny, vyšlapaná cesta mezi farmou a hnízdem | Pár trsů trávy se naklání směrem k moři. U vstupu do výběhu je tráva sešlapaná. | Šustění trávy ve větru |
| Blossom | Dvě koruny vytvářejí nad koncem mostu růžovou bránu. Kolem břehu jsou nepravidelné ostrůvky květů. | Pár okvětních lístků přejde ve větru přes cestu a usadí se u plotu. | Měkký šelest listí |
| Frost | Stupňovité okraje ledových ker, skupiny štíhlých jehličnanů, tmavá skála u přístupu | Ve sněhu vynikne teplé dřevo lávky. U kraje se v jedné skupince lesknou ledové hroty. | Tiché křupnutí sněhu při kroku |

**Společné pravidlo** · Stejná velikost pozemků, dosah kliknutí i pravidla ekonomiky. Terén a okolí mohou mít vlastní obrys. Koruny, štíty a částice drž mimo vstupy a siluetu avatara. Ze snímku v odstínech šedi má jít rozlišit, na kterém ostrově stojím.

**Most je součást hry.** Před odemčením má být vidět, odkud by se vycházelo. V náhledu ukaž vzdálený břeh i to, kolik míst přibyde. Po zaplacení veď pohled podél nového mostu. Při chůzi nech hráče dojít až k prvnímu místu na novém ostrově bez dalšího menu. Cestou zpět se orientuje podle známé střechy líhně nebo jiného výrazného bodu na Meadow.

## Mazlíček musí být rozeznatelný shora

V prototypu mají druhy společný základ z kulatého těla, hlavy, očí a rohů. Pro návrh prvních dvou budoucích mazlíčků vyzkoušej protikladné **tvary a rytmy**. Autor si ponechává volbu druhů a jmen.

| Zkouška | Pracovní varianta A | Pracovní varianta B |
|---|---|---|
| Černá silueta | Krátké tělo se dvěma bočními výběžky, široké těžiště | Protáhlý hřbet a ocas stočený vedle těla |
| Pohyb v klidu | Dlouhý klid, krátké zavětření, odpočinek | Pomalu opisuje půlkruh, ocas pohyb dobíhá |
| Přivítání | Přenese váhu dozadu, udělá dva drobné kroky a nakloní hlavu | Otočí se bokem, rozvine ocas k hráči a chvíli vyčká |
| Krmení | Přidrží sousto mezi tlapkami | Nejdřív očichá a pak rychle sousto zvedne |
| Rozpoznatelný růst | Rozšíří se obrys bočních výběžků | Na konci ocasu se rozvine další část |

Při křížení zachovej jeden rozpoznatelný rys od každého rodiče. Příkladem je tělo A a pohyb ocasu B. Vyzkoušej vedle sebe jako tři černé siluety z herní výšky. Když je nelze rozeznat, vrať se k tvaru. Barva a částice přijdou až potom.

## Chování v plném výběhu

- Když se přiblíží majitel, reaguje nejbližší pozorný tvor. Ostatní pokračují ve svém rytmu. U dvou sousedních plotů nedovol přepínání pozornosti při každém kroku.
- Jako první pokus použij příchod pod 10 studů, odchod nad 14 a nejméně 12 sekund mezi pozdravy. Sleduj skutečnou vzdálenost avatara od domova. Při přesunu výběhu obnov výchozí pozici.
- Tlapky při došlapu drží na zemi. Tělo se před krátkým skokem sníží, po dopadu pohyb dozněje. U klidného zvířete stačí otočení hlavy. Všechna zvířata nesmějí poskakovat ve stejném taktu.
- Kosmetickou reakci může přehrát klient. Server dál rozhoduje o umístění a odměnách. U vzdálených mazlíčků vynech drobné pohyby. Porovnej plynulost při 1, 12 a 36 obsazených místech.

## Obrazovka a zvuk

**Při chůzi** nech vyniknout svět. Ukaž zlato, jídlo a právě dostupnou činnost. Zkus schovat stálé řady jmen nad vzdálenými tvory. V blízkosti nebo po výběru ukaž jméno a úroveň přímo u mazlíčka.

**Při stavbě** mají stavy vlastní tvar a slovo. Volná tráva má **+**, prázdný výběh ukazuje otevřenou branku, obsazený ukáže mazlíčka. Při přesunu zůstává zdroj orámovaný až do potvrzení. Zamčený ostrov ukáže zámek a cenu. Dotyk nevyžaduje najetí myší.

**Při odměně** dopřej hlavní okamžik jedinému zdroji. Dřevo zaklapne u plotu, skořápka praskne v hnízdě, mazlíček se ozve v novém výběhu. U běžného výběru zlata stačí krátká odezva podle stisku. Vyzkoušej bez zvuku i s omezením pohybů kamery.
