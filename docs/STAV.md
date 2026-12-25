# Stav

**25. 12. 2026, verze 0.47.0 „Built From Blocks“, commitnutá a projitá v Play (1 hráč na PC a simulovaný iPhone 14).** Sestavení k hraní: `builds/zivot/LocalTest-122017.rbxl`. Rozcestník: [[INDEX]].

## Hotové (Play, 1 hráč na PC)
- Hradba srostlá s ostrovem, kopání, panel úkolů vlevo (Q), zkratky, šipky jen na začátku hry.
- Krmení na 4 hody s filmem proměny, svačiny ze Snack Standu, méně přání, důl dává gemy.
- Mazlíček u hráče bojuje na mapě, v aréně tým tří proti třem.
- Mazlíček má čtyři různé podoby, Max na úrovni 10 je obr.
- První farma stojí na ostrově od začátku zarostlá, hráč ji vyseká (šest trsů) a pak je jeho.
- Farma s úrovní viditelně roste (pole, domek, plot, brána, vybavení). Než ji stavitel dostaví, je zavřená. Ostatní budovy ve stavbě také nevydělávají.
- Hrad je jedna stavba v hradbě ostrova, bez vlastního plotu. Slepice se volně pasou, vejce hlídá jen kohout. Kope se dál na místě.
- Kratší čekání v souboji, krmení, líhnutí a dojo, čísla jsou v [[Deník|Deníku]] 24. 12. 17:30. Hlavní okna prošla i na simulovaném iPhonu 16.
- Rybaření zase jde hrát (záběr hráč neviděl, panel přepisoval údaj serveru).
- Mazlíčci chodí plynule: parťák vedle hráče i na schodech, domácí ve výběhu v každém snímku. Lehají na tlapky, velcí obcházejí domeček. Cedulky se jmény jsou tmavé a nikdy přes sebe (`client/Jmenovky`).
- Starý profil po načtení o nic nepřišel (zkušební profily 0.30 až 0.44, ne skutečné uložení na Roblox).

## Hotové, v Play jen z části
- Tři dungeony po deseti patrech a král za tři klíče ([[Dungeony]]). V Play je ověřené okno Battle, výhra nad bossem na Farmlandu, prohra s králem, výhra ve zřícenině na Blossom a prohra s bossem v pevnosti na Frost. Chybí výhra nad bossem na Frost, tedy třetí klíč, a výhra nad králem. Zříceniny stojí na poloostrovech u Blossom a Frost, okno Battle má čtyři záložky. Staré profily se převedou.

## Nový vzhled 0.47.0 (Play, 1 hráč na PC)
- Pevná 3D tlačítka v celé hře podle schváleného návrhu ([[Náš styl UI]]). Tlačítka pruží a cvakají.
- Všech deset druhů ve čtyřech podobách, 64 ikon a úvodní obrazovka jsou z hranatých bloků, nahrané na Roblox a ve hře.
- V Play prošla všechna hlavní okna, stavění, souboj, krmení s proměnou i trénink ([[Testy#T77 Pevná tlačítka a hranatí mazlíčci (0.47.0)|T77]]). Na simulovaném telefonu dvanáct oken bez přetečení.
- **Jeden obrys, jeden roh a jeden křížek v celé hře** (25. 12. odpoledne). Budovy a výběhy na obrázcích mají hranaté výstupky jako svět. Pravidla jsou v [[Náš styl UI]].
- **Farm jde zase ovládat hned prvním klepnutím.** Dřív okno klepnutí zahazovalo při každém překreslení.
- **Méně popisků:** na tlačítkách nejsou klávesy, parcely nemají cedule, u další parcely je jen `E Buy land` s cenou. Keře se sekají klávesou E.
- **GitHub:** celý projekt je v soukromém repozitáři `malissVisual/ELEMENT` (větev `master`).

## Zbývá do vydání
- **Při zveřejnění 0.47.0 vypnout všechny staré servery** (Creator Dashboard, Shut Down All Servers). Starý server by profil z nové verze přečetl špatně a posunul v něm patra.
- Skutečný telefon, dva hráči, průchod od začátku po krále bez passů (Frost a krále nikdo nedohrál).
- Neověřeno: ovladač, odchod hráče uprostřed boje, Reduced Motion, křížení a trénink s Max od začátku do konce.
- ID pro pass Collect All a balíčky gemů, konečný název, ikona a náhledy. Zveřejňuje autor.

## Rozhodnutí
- **Zavřená farma a budova při stavbě:** přání autora, vylepšení má být vidět a něco stát. Plodina na zavřené farmě neroste ani nezmizí.
- **Film proměny zůstává dlouhý (6,5 s):** autor ho chtěl „brutální“. Jde přeskočit klepnutím.
- **XP jen z jídla, 4 hody na úroveň s pevnou cenou:** hráč má vědět, kolik hází. Cena hodu roste s úrovní (5, 20, 45… jídla), aby tempo růstu zůstalo skoro stejné.
- **Mazlíček u hráče a tým do arény jsou dvě věci:** první pomáhá na mapě, druhý bojuje po jednom. Tím neplatí staré „bez týmů 3 na 3“ ve [[Hra]].
- **Max je obr, ale zůstává ve svém výběhu:** velikosti jsou jen v `StudsPets.KROK`. Kamera krmení a souboje se výšce přizpůsobí.
- **Jeskyně je příjem drahokamů** na konci Farmlandu. Dokud není otevřená, hráč gemy nikde nevidí a druhé hnízdo stojí 500 zlata. Server gemy zatím potichu připisuje a při otevření je ukáže najednou (`client/Gemy`, atribut `Gemy` je do té doby prázdný).
- **Svačina není jídlo:** kupuje se ve stánku u mola.
- **Úkoly vlevo nemíchat s denními:** hráč má vidět, co může získat.
- **Drobnější vzhled z menších kostek:** výstupky Robloxu mají pevnou velikost.
- **Pevné 3D UI (25. 12.):** autor schválil syté barvy, seříznuté rohy a tlustou spodní hranu. Zamítl tmavé ploché UI, zlaté rámy, kostkové i světlé UI.
- **Další ostrovy přidávají místo, ne sílu. Vejce jen za herní zlato.**
- **O cenách, odměnách a výsledku boje rozhoduje server.**

- **Dungeony (autor schválil 24. 12.):** tři po deseti patrech, jdou hrát v libovolném pořadí: aréna na Farmlandu, zřícenina na Blossom a na Frost. Další se otevře s ostrovem. Boss na 10. patře dá vejce, trofej a klíč, král pustí jen se třemi klíči. Po prohře jde bojovat hned. Staré profily si nechají poražené bosse. Vzhled okna: podle [[Náš styl UI]]. Podrobný návrh a co se dotkne kódu: [[Dungeony]].
- **Hranatí mazlíčci (25. 12.):** autor chtěl mazlíčky na míru novému UI a schválil tvary ze seříznutých bloků. Každá podoba má jinou siluetu i barvu.

## Známé chyby
- Žádná známá chyba hráče nezastaví. Zbývá drobnost: Max v nejmenším výběhu občas přesáhne plot nejvýš o 0,8 studu.
- Samovolná sklizeň z 20. 12. se nikdy nezopakovala a příčina není doložená. Nejspíš to byl klik, kterým se hráč vrátil do okna hry. Takový klik teď nesklidí, v Play to ale ověřené není.

## Další krok
1. [[Testy]] T77 kroky 8 až 11 (skutečný telefon, zvuk poslechem, ovladač, pohyby mazlíčků). Potom T75: třetí klíč, výhra nad králem a načtení starého profilu.
2. [[Testy]] T73 kroky 6 až 8 a T74 kroky 7 až 9 (zbylá okna, skutečný telefon, dva hráči).
3. [[Testy]] T68 kroky 14 a 15, T69 kroky 13 až 16, T70 kroky 7 a 8, T71 krok 9.
