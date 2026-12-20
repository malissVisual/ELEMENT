# První výběh

[[Zážitek ze hry]] · [[Testy#T1 Stavba|Funkční test]] · [[Tempo a souboje|Čísla za prvním krmením]]

**Návrh prvního hraní bez passů.** Čas je orientační. Další krok určuje stav hráče. Pokud si dvě minuty vybírá nejhezčí výhled, nech ho vybírat.

## Od spawnu k prvnímu mazlíčkovi

| Okamžik | Co má být ve světě | Co stačí v rozhraní |
|---|---|---|
| Příchod | Avatar stojí u začátku pěšiny. Je vidět prázdné hnízdo a místo pro první domov. Kamera drží postavu i směr chůze. | Zvýrazni **Build**. Hráč si může jít ostrov nejdřív prohlédnout. |
| Výběr | Kamera odhalí pozemky, cesta a líheň zůstávají orientačními body. Nad volným místem ukaž obrys skutečně velkého plotu. | Jediná věta „Choose a spot for your first pet.“ Zobraz, že je zdarma. |
| Postavení | Plot krátce vyroste od země v místě kliknutí. Zůstane vidět otevřená strana ohrádky. | Nabídni **Choose egg** a ponech **Back**. Další prázdné výběhy nevnucuj. |
| Nákup | U dvou cenově dostupných vajec ukaž rozdílnou siluetu a pohyb. Po potvrzení se vybrané vejce objeví v přesném hnízdě. | Ukaž cenu a čas ještě před zaplacením. Hráč se může vrátit bez nákupu. |
| Čekání | Nejlevnější vejce trvá 15 s. Na farmě jde mezitím zasadit dvě pole bobulí. Sklizeň trvá 20 s od zasazení, vejce tedy může být připravené dřív. | „Plant Berries in two plots for your first level-up.“ Pouze pokud na obě pole zbývá zlato a jsou volná. |
| Vylíhnutí | Po **Place** se v cílovém výběhu ozve prasknutí, objeví se mládě, rozhlédne se a poprvé udělá vlastní gesto. | Na chvíli skryj značky ostatních pozemků. Nech vyniknout nového mazlíčka. |
| První setkání | Kamera se vrátí k avatarovi. Mazlíček zareaguje až na jeho příchod k ohrádce. | Klepnutí na mazlíčka může otevřít přímo jeho řádek ve sbírce. |
| První růst | Po krmení vidím, který mazlíček povyrostl. Změnu doprovodí krátký pohyb typický pro jeho druh. | Před krmením ukaž zbývající XP, po zvýšení úrovně jen důležitou změnu, třeba „30 → 45 gold/min“. |

## Když hráč udělá něco jiného

| Stav | Užitečná reakce |
|---|---|
| Starý profil má hotové vejce bez výběhu | „Your egg is ready. Build a home first.“ Po stavbě vrať hráče k připravenému vejci. |
| Jedna sklizeň dala 15 jídla | Po nakrmení ukaž „5 more food to level up.“ Pokud už druhé pole roste, ukaž jeho zbývající čas. |
| Hráč nemá dost zlata na druhé pole | Když už má tvora, ukaž čekající výdělek u **Collect**. Před prvním vejcem vysvětli rezervu na nákup. |
| Hráč má dvě vejce a vrátí se z výběru místa | Zachovej obě vejce i časovače. Při dalším pokusu musí být zřejmé, které vejce umísťuje. |
| Hráč vylíhl mazlíčka na jiném ostrově | Ukaž cílové místo a jméno ostrova, po návratu k postavě krátce označ správný most. Avatar zůstane tam, kde stál. |
| Všechna místa jsou obsazená | Rozliš volný pozemek, prázdný výběh a rezervaci pro vejce. Nabídni jen proveditelný krok. Plná kapacita 36 vyžaduje rozhodnutí o uvolnění místa. |
| Hráč už základ zvládl | Po návratu mu ukaž, co je na jeho ostrově připravené. První výuku neopakuj. |

## Zkouška bez vysvětlování

Dej novému hráči jen zadání „Zařiď tady domov pro jednoho mazlíčka.“ Sleduj, jestli si místo vybere sám, pozná rozdíl mezi vejcem a výběhem a po návratu z mapy k mazlíčkovi dojde. Potom se zeptej, proč zvolil právě to místo. Odpověď „protože tam blikala šipka“ znamená, že je potřeba vrátit mu víc volby.
