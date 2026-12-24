# Tempo a souboje

[[Zážitek ze hry]] · [[První výběh]] · [[Testy#T4 Věž|Test věže]] · [[Zkouška s hráčem]]

Čísla níže jsou **výpočet, ne měření hráčů**. Při změně hodnot v `Config`, `Druhy`, `Plodiny`, `Boj`, `Partak` nebo `Ukoly` je potřeba je spočítat znovu.

## Milníky celé hry (výpočet 24. 12. 2026)

Simulace rozumného hráče bez Robuxů, medián z 31 průchodů, minuty čisté hry bez přestávek. Aktivní hráč plní radu nahoře a občas jde na Egg Hunt. Společenský chodí na každý lov. Líný klikne jednou za pár minut.

| Milník | Aktivní před | Aktivní teď | Společenský teď | Líný teď |
|---|---:|---:|---:|---:|
| První vylíhnutí | 3 | 3 | 3 | 3 |
| Úroveň 2 / 4 | 3 / 7 | 3 / 9 | 3 / 9 | 6 / 24 |
| Aréna a první výhra | 8 a 10 | 7 a 9 | 7 a 9 | 23 a 26 |
| Druhý mazlíček | 9 | 10 | 10 | 31 |
| Old Thornback | 22 | 19 | 19 | 71 |
| První křížení | 35 | 25 | 27 | 125 |
| Blossom | 18 | 62 | 66 | 160 |
| Lady Petalwing | 52 | 73 | 78 | 234 |
| Frost | 25 | 82 | 85 | 196 |
| Frostjaw | 71 | 98 | 106 | 331 |
| Ember King | 85 | 142 | 153 | 372 |
| Všechny druhy | 81 | 116 | 187 | 299 |

Král vychází aktivnímu hráči asi na 2 hodiny 20 minut, plánované 3 hodiny to ještě nejsou. Od úrovně 3 rostou mazlíčci pomaleji (`Druhy.xpNaDalsi`: `20 * level * level * max(1, level / 3)`). Přísnější varianta s `level / 2` dávala 167 minut, ale jeden z 42 průchodů se u krále zasekl na víc než 9 hodin, proto platí mírnější. V konečném běhu do 14 hodin krále neporazil 1 z 93 průchodů (společenský hráč). Úroveň 10 většina hráčů dosáhne až po králi.

**Co výpočet neumí** · Chůzi, čtení a klikání jen odhaduje. Neřeší přestávky, výdělek přes noc, rybaření, ozdoby ani hráče, který se ztratí. Časy ověř s člověkem podle [[Zkouška s hráčem]].

## Kde se první minuta může pokazit

Vejce se líhne 15 sekund a bobule zrají 20. Po vylíhnutí může být pokyn „Feed it“ předčasný. **Nejdřív vyzkoušej nápovědu podle stavu sklizně a chybějícího jídla.** Při zralém poli hráče veď ke sklizni. Když už má dost jídla, nech ho rovnou krmit.

**Pokus ve Studiu** · Nech jednoho hráče začít vodním a druhého ohnivým vejcem. Po první prohře se zeptej, co zkusí jinak. Pokud hráč chce zahodit oblíbeného vodního tvora, zkus nejprve zpřístupnit příčinu prohry. Před bojem ukaž proti komu stojí a po boji jednu proveditelnou radu, například „Mossback resists Water. Try Strike.“ U slabého mazlíčka s dostatkem jídla může být přesnější rada k růstu.

## Je v každém tahu co rozhodovat?

Bez útoků z Training Dojo má **Strike** základ 1,0. **Element Blast** odpovídá 1,875 při výhodě, 1,25 při neutrálním zásahu a 0,9375 při nevýhodě. V jednom konkrétním souboji se tedy lepší tlačítko nemění. Zkus si zapamatovat, kdy ses naposledy podíval na soupeře před dalším kliknutím.

**Malý návrh k vyzkoušení až po průchodu věží** · V jednom testovacím patře protivník předem ukáže kryt proti elementu na příští tah. Ve stejném kole je užitečný Strike. Po krytu se vrátí původní volba. Stačí viditelné gesto a krátký popis. Ověř, zda hráč přečetl soupeře a sám změnil útok. Pokud jen stále mačká stejné tlačítko, pokus nerozšiřuj. O ladění životů bosse rozhoduj odděleně podle T4.

## Farma a cena času

Na cestu z úrovně 1 na 10 je potřeba **13 538 jídla**. Tabulka počítá se čtyřmi farmami bez vybavení, okamžitou další výsadbou a jediným krmeným mazlíčkem.

| Plodina | Cena | Jídlo | Čas do úrovně 10 | Sklizní |
|---|---:|---:|---:|---:|
| Berries | 10 | 25 | 45 min | 542 |
| Melon | 25 | 55 | 93 min | 247 |
| Pumpkin | 70 | 140 | 125 min | 97 |
| Corn | 180 | 270 | 130 min | 51 |
| Starfruit | 450 | 560 | 140 min | 25 |

Bobule jsou nejrychlejší pro toho, kdo u nich stojí. Dražší plodiny šetří kliknutí. Při zkoušce sleduj, jestli si hráč volí podle toho, jak dlouho chce zůstat. Farma dává společenskému hráči asi 90 % růstu mazlíčků, zbytek je partner na procházce a úkoly.

## Proč otevřít další ostrov

U hráče se dvěma domovy může být důvodem k otevření výhled na květy. U jiného hráče chybějící prostor. Oba důvody jsou v pořádku. Při testu zapiš **kdy hráč zaplatil první úsek mostu**, **kdy chtěl druhý ostrov** a **co tam přestěhoval jako první**. Pokud si ho spletl s bonusem k výdělku, oprav nejprve náhled a text ceny.

## Kdo porazí strážce (výpočet 24. 12. 2026)

- **Old Thornback** · Cindrake na úrovni 4 v 81 %, Mossback a Zephyrl vždy. Puddlefin na něj nestačí.
- **Lady Petalwing** · Kříženec na úrovni 8 v 72 až 100 %. Vapurr ani základní mazlíčci bez naučených útoků ne.
- **Frostjaw** · Kříženec na úrovni 10 bez naučených útoků v 43 až 92 %, Frostnip jen ve 20 %.
- **Ember King** · Bez naučených útoků nejvýš 14 %. S běžnou dvojicí útoků úrovně 3 vyhraje Magmaw v 94 %, Vapurr v 17 %, ostatní kříženci ve 43 až 61 %.

Při zkoušce s hráčem sleduj, jestli po prohře s králem sám zamíří do Training Dojo.
