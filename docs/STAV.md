# Stav

**25. 12. 2026, verze 0.45.0 „Three Dungeons“, hotová v kódu a commitnutá. Dungeony ještě nikdo nehrál.** Sestavení k hraní: `builds/zivot/LocalTest-014233.rbxl`. Poslední verze ověřená v Play je 0.44.1 (`LocalTest-011446.rbxl`). Rozcestník: [[INDEX]].

## Hotové (Play, 1 hráč na PC)
- Hradba srostlá s ostrovem, kopání, panel úkolů vlevo (Q), zkratky, šipky jen na začátku hry.
- Krmení na 4 hody s filmem proměny, svačiny ze Snack Standu, méně přání, důl dává gemy.
- Mazlíček u hráče bojuje na mapě, v aréně tým tří proti třem.
- Všech deset druhů má hladké modely z Blenderu ve čtyřech různých podobách, nahrané na Roblox a schválené. Max na úrovni 10 je obr.
- První farma stojí na ostrově od začátku zarostlá, hráč ji vyseká (šest trsů) a pak je jeho.
- Farma s úrovní viditelně roste (pole, domek, plot, brána, vybavení). Než ji stavitel dostaví, je zavřená. Ostatní budovy ve stavbě také nevydělávají.
- Hrad je jedna stavba v hradbě ostrova, bez vlastního plotu. Slepice se volně pasou, vejce hlídá jen kohout. Kope se dál na místě.
- Kratší čekání v souboji, krmení, líhnutí a dojo, čísla jsou v [[Deník|Deníku]] 24. 12. 17:30. Hlavní okna prošla i na simulovaném iPhonu 16.
- Vzhled podle živlů v celé hře ([[Náš styl UI]]): zlatý rám s medailony, pozadí živlů, klidné tmavé plochy, 64 ikon na míru z Blenderu, nová načítací obrazovka. Hlavní obrazovka je bez krabic, zprávy se nehlásí víckrát a večer je modrý místo hnědého.
- Mazlíčci chodí plynule: parťák vedle hráče i na schodech, domácí ve výběhu v každém snímku. Lehají na tlapky, velcí obcházejí domeček. Cedulky se jmény jsou tmavé a nikdy přes sebe (`client/Jmenovky`). Vnitřky oken mají obrázky živlů, láva už v noci nepřesvítí mazlíčky.
- Starý profil po načtení o nic nepřišel (zkušební profily 0.30 až 0.44, ne skutečné uložení na Roblox).

## Hotové jen ve zdroji (bez Play)
- Tři dungeony po deseti patrech a král za tři klíče ([[Dungeony]]). Zříceniny stojí na poloostrovech u Blossom a Frost, okno Battle má čtyři záložky. Staré profily se převedou.

## Zbývá do vydání
- **Při zveřejnění 0.45.0 vypnout všechny staré servery** (Creator Dashboard, Shut Down All Servers). Starý server by profil z nové verze přečetl špatně a posunul v něm patra.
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
- **UI podle živlů (směr A):** autor zamítl kostkové UI i světlé UI („omalovánka“). Detail patří do rámu a ikon, plochy mezi tím zůstávají klidné, jinak je to nepřehledné.
- **Další ostrovy přidávají místo, ne sílu. Vejce jen za herní zlato.**
- **O cenách, odměnách a výsledku boje rozhoduje server.**

- **Dungeony (autor schválil 24. 12.):** tři po deseti patrech, jdou hrát v libovolném pořadí: aréna na Farmlandu, zřícenina na Blossom a na Frost. Další se otevře s ostrovem. Boss na 10. patře dá vejce, trofej a klíč, král pustí jen se třemi klíči. Po prohře jde bojovat hned. Staré profily si nechají poražené bosse. Vzhled okna: podle [[Náš styl UI]]. Podrobný návrh a co se dotkne kódu: [[Dungeony]].
- **Hladké modely:** autor nechce kostičkované. Nové se dělají v Blenderu (`tools/blender`), nahrání na Roblox až po jeho souhlasu. Když šablona druhu v `src/shared/PetiModely` chybí, hra postaví starý model z kostek.

## Známé chyby
- Žádná známá chyba hráče nezastaví. Zbývá drobnost: Max v nejmenším výběhu občas přesáhne plot nejvýš o 0,8 studu.
- Samovolná sklizeň z 20. 12. se nikdy nezopakovala a příčina není doložená. Nejspíš to byl klik, kterým se hráč vrátil do okna hry. Takový klik teď nesklidí, v Play to ale ověřené není.

## Další krok
1. [[Testy]] T75 kroky 3 až 11: zahrát dungeony v Play, hlavně souboj v obou zříceninách, záložky na telefonu a starý profil.
2. [[Testy]] T73 kroky 6 až 8 a T74 kroky 7 až 9 (zbylá okna, skutečný telefon, dva hráči).
3. [[Testy]] T68 kroky 14 a 15, T69 kroky 13 až 16, T70 kroky 7 a 8, T71 krok 9.
