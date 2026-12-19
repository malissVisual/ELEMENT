# Tempo a souboje

[[Zážitek ze hry]] · [[První výběh]] · [[Testy#T4 Věž|Test věže]] · [[Zkouška s hráčem]]

Čísla jsou výpočty z pravidel 0.21.0 bez passů ze dne 19. 12. 2026. Použij je jako výchozí bod pro Play. Při změně hodnot v `Config`, `Druhy`, `Plodiny`, `Boj`, `Tvorove` nebo `Souboje` příslušný výpočet obnov. Nejde o naměřené chování hráčů.

## Kde se první minuta může pokazit

Nový hráč dostane 100 zlatých. Domov je zdarma. Po vejci za 50 a dvou záhonech bobulí za 10 zbude **30 zlatých**. Sklizeň přinese 30 jídla. Na úroveň 2 jde 20, zůstává 10. U obou dostupných mláďat vzroste příjem z 30 na 45 zlatých za minutu.

Jedno pole dá jen 15 jídla. Při prvním krmení pak chybí 5 XP a hráč nevidí růst. Vejce se navíc líhne 15 sekund a bobule zrají 20. Po vylíhnutí může být pokyn „Feed it“ předčasný. **Nejdřív vyzkoušej nápovědu podle stavu sklizně a chybějícího jídla.** Při dvou zralých polích hráče veď ke sklizni. Když už má dost jídla, nech ho rovnou krmit.

## Proč na prvním krmení záleží

Prvním soupeřem je zemní Mossback se 104 životy. Hráč začíná a pokaždé volí útok s vyšším očekávaným poškozením. Soupeř volí oba útoky se stejnou pravděpodobností. Pro jednotlivé zásahy počítáme rovnoměrný rozptyl 0,9–1,1 a zaokrouhlení dolů podle kódu.

| První volba za 50 | Vhodný útok proti Mossbackovi | Výhra na úrovni 1 | Výhra na úrovni 2 |
|---|---|---:|---:|
| Cindrake | Element Blast | 100 % | 100 % |
| Puddlefin | Strike | přibližně 10 % | přibližně 79 % |

**Změna 19. 12. (Claude)** · Tabulka výše platí pro původních 104 životů. První patro má teď násobek životů 0,5, Mossback tedy 65 životů. Simulace 6 000 soubojů na případ: všichni čtyři základní mazlíčci vyhrají na úrovni 1 prakticky vždy. V Play vyhrál Puddlefin na úrovni 1 úderem Strike po 7 tazích se 35 životy. Past se přesunula na 3. patro (Puddlefin, 114 životů): Cindrake tam na úrovni 1 a 2 nevyhraje, na úrovni 3 asi v 21 %. Po prohře hra ukáže jednu radu (odolný soupeř → Strike, silný soupeř → jiný mazlíček, jinak krmení).

**Jak ověřit výpočet** · Pro každou celočíselnou škodu vezmi podíl intervalu možných zásahů, který do ní po zaokrouhlení spadne. Postupně sčítej škody až do vyčerpání životů. Výhra nastane, když hráč zasadí poslední nutný zásah ve stejném nebo dřívějším kole než soupeř. Výpočet nezahrnuje chyby při ovládání ani náhodnou volbu hráče.

**Pokus ve Studiu** · Nech jednoho hráče začít vodním a druhého ohnivým vejcem. Po první prohře se zeptej, co zkusí jinak. Pokud hráč chce zahodit oblíbeného vodního tvora, zkus nejprve zpřístupnit příčinu prohry. Před bojem ukaž proti komu stojí a po boji jednu proveditelnou radu, například „Mossback resists Water. Try Strike.“ U slabého mazlíčka s dostatkem jídla může být přesnější rada k růstu.

## Je v každém tahu co rozhodovat?

Při dnešních pravidlech má **Strike** základ 1,0. **Element Blast** odpovídá 1,875 při výhodě, 1,25 při neutrálním zásahu a 0,9375 při nevýhodě. V jednom konkrétním souboji se tedy lepší tlačítko nemění. Zkus si zapamatovat, kdy ses naposledy podíval na soupeře před dalším kliknutím.

**Malý návrh k vyzkoušení až po průchodu věží** · V jednom testovacím patře protivník předem ukáže kryt proti elementu na příští tah. Ve stejném kole je užitečný Strike. Po krytu se vrátí původní volba. Stačí viditelné gesto a krátký popis. Ověř, zda hráč přečetl soupeře a sám změnil útok. Pokud jen stále mačká stejné tlačítko, pokus nerozšiřuj. O ladění životů bosse rozhoduj odděleně podle T4.

## Farma a cena času

Na cestu z úrovně 1 na 10 je podle vzorce 20 × součet čtverců 1 až 9 potřeba **5 700 jídla**. Tabulka počítá se čtyřmi poli, dostatkem zlata, okamžitou další výsadbou a jediným krmeným mazlíčkem.

| Plodina | Potřebná sklizená pole | Cena celkem | Čas při 4 polích | Sázení a sklizeň po jednotlivých polích |
|---|---:|---:|---:|---:|
| Berries | 380 | 3 800 | 31 min 40 s | 760 stisků |
| Melon | 82 | 3 280 | 31 min 30 s | 164 stisků |
| Pumpkin | 19 | 2 850 | 25 min | 38 stisků |

Dýně vyhrává časem, cenou i počtem stisků, vyžaduje ale 150 zlatých na pole a pět minut do první sklizně. Bobule dávají smysl pro rychlé dokrmení. Při zkoušce sleduj, jestli si hráč volí podle toho, jak dlouho chce zůstat. Pokud po prvním růstu jen opakuje čtyři stejné stisky bez volby, otestuj společnou sklizeň zralých polí dřív než další plodinu.

## Proč otevřít další ostrov

Jeden mazlíček na úrovni 1 vydělá 500 zlatých za 16 min 40 s, na úrovni 2 přibližně za 11 min 7 s. Je to izolovaný přepočet od nuly, bez bojů, výdajů a dalších tvorů. Skutečný čas měř zvlášť. U hráče se dvěma domovy může být důvodem k otevření výhled na květy. U jiného hráče chybějící prostor. Oba důvody jsou v pořádku.

Při testu zapiš **kdy měl hráč poprvé 500**, **kdy chtěl druhý ostrov** a **co tam přestěhoval jako první**. Pokud si ho spletl s bonusem k výdělku, oprav nejprve náhled a text ceny.

## Kdo porazí které patro (výpočet 19. 12., pravidla 0.23.0)

Simulace 1 500–4 000 soubojů na buňku, hráč volí lepší útok, soupeř náhodně. V buňce je nejnižší úroveň s výhrou aspoň v 60 % a šance na úrovni 10.

| Mazlíček | 5 | 6 | 7 | 8 | 9 | 10 | Boss |
|---|---:|---:|---:|---:|---:|---:|---:|
| Cindrake | L4 / 100 % | – / 17 % | – / 0 % | L10 / 88 % | L7 / 100 % | – / 0 % | – / 0 % |
| Puddlefin | – / 28 % | L5 / 100 % | – / 0 % | – / 10 % | L8 / 100 % | – / 4 % | – / 0 % |
| Mossback | – / 45 % | L4 / 100 % | L6 / 100 % | L9 / 90 % | – / 0 % | – / 0 % | – / 0 % |
| Zephyrl | L4 / 100 % | – / 32 % | L6 / 100 % | – / 21 % | – / 0 % | – / 6 % | – / 0 % |
| Vapurr | L3 | L4 | L9 | L6 | L4 | L7 | – / 16 % |
| Magmaw | L2 | L3 | L4 | L5 | L5 | L8 | – / 6 % |
| Voltail | L1 | L7 | L5 | L5 | L6 | L7 | – / 47 % |
| Bloomtail | L6 | L2 | L5 | L5 | L6 | L7 | L10 / 65 % |
| Frostnip | L3 | L4 | L5 | L6 | L6 | L8 | – / 49 % |
| Dunerake | L3 | L3 | L3 | L5 | L10 / 77 % | L7 | L10 / 68 % |

**Co z toho plyne** · Magmaw vypadá nejsilněji a věží projde nejsnáz, ale proti bossovi (také Magmaw) má 6 %. Hráč, který do něj dal všech 5 700 jídla, musí vykrmit druhého křížence (dalších asi 25 minut farmy). Od 0.23.0 to okno Battle ukazuje předem: u Bloomtaila, Dunerakea a Frostnipa svítí „Strong attack“, u Magmawa nic. Při zkoušce s hráčem sleduj, jestli si toho všimne dřív, než dokrmí špatného mazlíčka.

**Čas** · Bezchybný hráč (okamžité klikání, dýně hned jak na ně má, dva kříženci) dojde na 10. patro asi za 18 minut a na úroveň 10 potřebného křížence za dalších 10–25 minut. Skutečný hráč odhadem 1–2 hodiny do bosse. Jde o výpočet, ne měření.
