# Stav

**25. 12. 2026, verze 0.46.0 „Clean and Clear“, commitnutá a projitá v Play (1 hráč na PC a simulovaný iPhone 13).** Sestavení k hraní: `builds/zivot/LocalTest-031237.rbxl`. Rozcestník: [[INDEX]].

## Hotové (Play, 1 hráč na PC)
- Hradba srostlá s ostrovem, kopání, panel úkolů vlevo (Q), zkratky, šipky jen na začátku hry.
- Krmení na 4 hody s filmem proměny, svačiny ze Snack Standu, méně přání, důl dává gemy.
- Mazlíček u hráče bojuje na mapě, v aréně tým tří proti třem.
- Všech deset druhů má hladké modely z Blenderu ve čtyřech různých podobách, nahrané na Roblox a schválené. Max na úrovni 10 je obr.
- První farma stojí na ostrově od začátku zarostlá, hráč ji vyseká (šest trsů) a pak je jeho.
- Farma s úrovní viditelně roste (pole, domek, plot, brána, vybavení). Než ji stavitel dostaví, je zavřená. Ostatní budovy ve stavbě také nevydělávají.
- Hrad je jedna stavba v hradbě ostrova, bez vlastního plotu. Slepice se volně pasou, vejce hlídá jen kohout. Kope se dál na místě.
- Kratší čekání v souboji, krmení, líhnutí a dojo, čísla jsou v [[Deník|Deníku]] 24. 12. 17:30. Hlavní okna prošla i na simulovaném iPhonu 16.
- Nové čisté UI v celé hře (0.46.0, [[Náš styl UI]]): tmavé klidné plochy, jeden druh tlačítek, zelená jen pro hlavní akci, písmo roste s oknem. Zlatý rám a medailony jsou pryč, obrázky živlů a vlastní ikony zůstaly.
- Rybaření zase jde hrát (záběr hráč neviděl, panel přepisoval údaj serveru).
- Mazlíčci chodí plynule: parťák vedle hráče i na schodech, domácí ve výběhu v každém snímku. Lehají na tlapky, velcí obcházejí domeček. Cedulky se jmény jsou tmavé a nikdy přes sebe (`client/Jmenovky`). Vnitřky oken mají obrázky živlů, láva už v noci nepřesvítí mazlíčky.
- Starý profil po načtení o nic nepřišel (zkušební profily 0.30 až 0.44, ne skutečné uložení na Roblox).

## Hotové, v Play jen z části
- Tři dungeony po deseti patrech a král za tři klíče ([[Dungeony]]). V Play je ověřené okno Battle, výhra nad bossem na Farmlandu a prohra s králem, souboje ve zříceninách ještě ne. Zříceniny stojí na poloostrovech u Blossom a Frost, okno Battle má čtyři záložky. Staré profily se převedou.

## Rozdělané: nový vzhled (25. 12.)
- Tmavé UI z 0.46.0 autor zamítl. Schválil návrh s pevnými 3D tlačítky (`art/navrh-ui`), ale mazlíčci a ikony k němu neseděli.
- **Mazlíčci a ikony se dělají znovu** ze seříznutých kvádrů a desek: `tools/blender/bloky.py`, druhy a ikony v `tools/blender/pevni/`, obrázky v `art/ui-bloky`. Hotový je Cindrake (4 podoby), Frostnip Max, Mossback Junior, Zephyrl a Puddlefin Baby a 26 ikon. Ve hře zatím nejsou, čeká se na autora.
- **Okno Build** se staví do hry podle návrhu (`client/OknoStavby`, `Desky`, `ObrazkyOken`), rozdělané a necommitnuté.
- **GitHub:** adresa `malissVisual/element-isles` je nastavená, ale repozitář tam není nebo k němu není přístup. Nic nahrané není.

## Zbývá do vydání
- **Při zveřejnění 0.46.0 vypnout všechny staré servery** (Creator Dashboard, Shut Down All Servers). Starý server by profil z nové verze přečetl špatně a posunul v něm patra.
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
- **Čisté UI (25. 12.):** autor zamítl zlaté rámy a „funny“ tlačítka. Živly patří jen do obrázků, zbytek okna je tmavý a klidný. Dřív zamítl i kostkové a světlé UI.
- **Další ostrovy přidávají místo, ne sílu. Vejce jen za herní zlato.**
- **O cenách, odměnách a výsledku boje rozhoduje server.**

- **Dungeony (autor schválil 24. 12.):** tři po deseti patrech, jdou hrát v libovolném pořadí: aréna na Farmlandu, zřícenina na Blossom a na Frost. Další se otevře s ostrovem. Boss na 10. patře dá vejce, trofej a klíč, král pustí jen se třemi klíči. Po prohře jde bojovat hned. Staré profily si nechají poražené bosse. Vzhled okna: podle [[Náš styl UI]]. Podrobný návrh a co se dotkne kódu: [[Dungeony]].
- **Hladké modely:** autor nechce kostičkované. Nové se dělají v Blenderu (`tools/blender`), nahrání na Roblox až po jeho souhlasu. Když šablona druhu v `src/shared/PetiModely` chybí, hra postaví starý model z kostek.

## Známé chyby
- Žádná známá chyba hráče nezastaví. Zbývá drobnost: Max v nejmenším výběhu občas přesáhne plot nejvýš o 0,8 studu.
- Samovolná sklizeň z 20. 12. se nikdy nezopakovala a příčina není doložená. Nejspíš to byl klik, kterým se hráč vrátil do okna hry. Takový klik teď nesklidí, v Play to ale ověřené není.

## Další krok
1. [[Testy]] T75 kroky 3 až 11: zahrát souboj v obou zříceninách a načíst starý profil. Potom T76 kroky 8 až 11.
2. [[Testy]] T73 kroky 6 až 8 a T74 kroky 7 až 9 (zbylá okna, skutečný telefon, dva hráči).
3. [[Testy]] T68 kroky 14 a 15, T69 kroky 13 až 16, T70 kroky 7 a 8, T71 krok 9.
