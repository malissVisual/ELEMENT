# Zážitek ze hry

[[Mozek|Zpět k práci]] · [[Hra|Zadání autora]] · [[První výběh]] · [[Řeč ostrovů]] · [[Tempo a souboje]] · [[Zkouška s hráčem]]

> **Co si má hráč pamatovat večer?** „Dal jsem mu výběh hned k mostu. Když jsem se vracel z druhého ostrova, poznal mě už z dálky.“

Tohle je návrh směru pro další ladění. Závazné zadání je v [[Hra#Rozhodnutí autora o ostrovech|rozhodnutí autora]]. Hráč si sám vybere místo, chodí jako Roblox postava a ostrovy přidávají prostor. Druhy zůstávají na autorovi. Níže popsané projevy mazlíčků a změny rozhraní zatím čekají na vyzkoušení.

## Jedna věc, kterou má smysl vypilovat

**Návrat k vlastnímu výběhu.** Když se hráč přiblíží po cestě, nejbližší mazlíček ho zaregistruje, otočí se, dojde k bližší straně ohrádky a provede své malé gesto. Když se hráč zastaví, zůstane chvíli u něj. Když odejde, vrátí se k tomu, co dělal. Při dalším průchodu za dvě sekundy se přivítání neopakuje.

Hráč tím získá důvod promyslet, kolem koho chce každý den chodit. Výběh u mostu má hodnotu pro něj osobně. Přesunutí na Frost nezmění výdělek ani sílu. Záleží na skutečné pozici avatara. Prohlížení mapy ani přepnutí záložky přivítání nespustí.

**Nejmenší ověřitelný pokus** · Jeden pracovní mazlíček, jeden plot, jedno otočení za majitelem a krátký krok. Bez nových měn, úkolů a odměn. Při normální kameře sleduj, jestli se člověk zastaví, vrátí se nebo zkusí přijít z jiné strany. Pokud si reakce nevšimne, uprav směr, načasování a čitelnost pohybu. Otestuj znovu před rozšířením na další tvory.

## Co má mít hráč ve vlastních rukou

| Rozhodnutí | Co hráč vidí před volbou | Co po ní zůstane |
|---|---|---|
| Kde bude bydlet první mazlíček? | Cestu od spawnu, líheň, farmu a směr k mostu | Zvolený domov lze najít i bez otevření Build. |
| Které vejce si vyberu? | Tvar budoucího mazlíčka, krátký projev a element | Při vylíhnutí ho hráč pozná podle gesta z náhledu. |
| Co udělám s první sklizní? | Kolik jídla chybí k růstu a jak pomůže v boji | Růst je patrný na modelu i při návratu do světa. |
| Kam dám křížence? | Rodiče, volné místo, možné znaky potomka | Na potomkovi poznám po jednom znaku od každého rodiče. |
| Proč chci další ostrov? | Vlastní přeplněnou louku a pohled přes vodu | Přibude cesta, výhled a možnost seskupit mazlíčky po svém. |

## Jak má Claude vybírat práci

1. **Rozdělanou věc dokonči.** Při ověřování mostů sleduj i to, jestli hráč poznal, odkud na most vstoupit. Výsledek patří k T3. Není potřeba současně měnit souboje.
2. **Popiš konkrétní okamžik.** Například „Po Place hráč hledá mazlíčka na jiném ostrově.“ Uveď, jestli jde o pozorování, závěr z kódu nebo teprve obavu.
3. **Zkus nejmenší změnu v daném místě.** V tomto příkladu podrž pohled na vybraném výběhu během prvního gesta. Pak obnov kameru u postavy. Nech hráče pohled hned ukončit.
4. **Porovnej stejnou situaci před a po.** Stejný profil, zařízení, místo, úkol. Zapiš, co hráč udělal bez vysvětlení. Když další překryv zakryl svět nebo zpomalil běžnou činnost, zjednoduš ho.
5. **Ulož poznatek.** Stav funkce patří do [[Testy]], skutečné chování do [[Zkouška s hráčem]], další krok do [[Mozek|Mozku]]. Nový rozsah řeš s autorem v [[Nápady|nápadech]].

## Měřítko před rozšířením obsahu

Zahraj jedinou minutu bez zvuku. Pak si ji pusť bez popisků nad tvory. Musí být jasné, který domov vznikl, co se právě vylíhlo a proč se mazlíček pohnul. Když se to ztratí, vylepši scénu, siluetu a pohyb dřív, než vznikne další série druhů.
