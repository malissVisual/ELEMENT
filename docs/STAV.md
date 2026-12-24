# Stav

**24. 12. 2026, verze 0.44.1 „Castle by the Sea“, hotová v kódu a commitnutá.** Nový vzhled UI má i ikony. Sestavení k hraní: `builds/zivot/LocalTest-223353.rbxl`. Rozcestník: [[INDEX]].

## Hotové (Play, 1 hráč na PC)
- Hradba srostlá s ostrovem, kopání, panel úkolů vlevo (Q), zkratky, šipky jen na začátku hry.
- Krmení na 4 hody s filmem proměny, svačiny ze Snack Standu, méně přání, důl dává gemy.
- Mazlíček u hráče bojuje na mapě, v aréně tým tří proti třem.
- Všech deset druhů má hladké modely z Blenderu ve čtyřech různých podobách, nahrané na Roblox a schválené. Max na úrovni 10 je obr.
- První farma stojí na ostrově od začátku zarostlá, hráč ji vyseká (šest trsů) a pak je jeho.
- Farma s úrovní viditelně roste (pole, domek, plot, brána, vybavení). Než ji stavitel dostaví, je zavřená. Ostatní budovy ve stavbě také nevydělávají.
- Hrad je jedna stavba v hradbě ostrova, bez vlastního plotu. Slepice se volně pasou, vejce hlídá jen kohout. Kope se dál na místě.
- Kratší čekání v souboji, krmení, líhnutí a dojo, čísla jsou v [[Deník|Deníku]] 24. 12. 17:30. Hlavní okna prošla i na simulovaném iPhonu 16.
- Svěží UI v celé hře: světlá okna, kulatá tlačítka, čitelné písmo ([[Náš styl UI]]). Barvu textu a bílých symbolů si hra hlídá sama podle podkladu. Ikony jsou nahrané na Roblox, schválené a vidět na PC i na simulovaném iPhonu 16.
- Starý profil po načtení o nic nepřišel (zkušební profily 0.30 až 0.44, ne skutečné uložení na Roblox).

## Zbývá do vydání
- Skutečný telefon, dva hráči, průchod od začátku po krále bez passů (etapy 11 až 13 nikdo nedohrál).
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
- **Světlé hladké UI místo kostkového:** autor 24. 12. schválil předlohu, staré mu připadalo jako z roku 1980. Ikony jsou v jednom obrázku (`tools/ui_atlas.py`).
- **Další ostrovy přidávají místo, ne sílu. Vejce jen za herní zlato.**
- **O cenách, odměnách a výsledku boje rozhoduje server.**

- **Dungeony (autor schválil 24. 12.):** tři po deseti patrech: aréna na Farmlandu, zřícenina na Blossom a na Frost. Další se otevře s ostrovem. Boss na 10. patře dá vejce, trofej a klíč, král pustí jen se třemi klíči. Po prohře jde bojovat hned. Staré profily si nechají poražené bosse. Vzhled okna: nový světlý styl. Podrobný návrh a co se dotkne kódu: [[Dungeony]].
- **Hladké modely:** autor nechce kostičkované. Nové se dělají v Blenderu (`tools/blender`), nahrání na Roblox až po jeho souhlasu. Když šablona druhu v `src/shared/PetiModely` chybí, hra postaví starý model z kostek.

## Známé chyby
- Žádná známá chyba hráče nezastaví. Zbývá drobnost: Max v nejmenším výběhu občas přesáhne plot nejvýš o 0,8 studu.
- Samovolná sklizeň z 20. 12. se nikdy nezopakovala a příčina není doložená. Nejspíš to byl klik, kterým se hráč vrátil do okna hry. Takový klik teď nesklidí, v Play to ale ověřené není.

## Další krok
1. Vzhled UI znovu: autor vybral směr **A – živly** a chce ho opravdu detailní. Díly jsou hotové v `art/ui-zivly` (vyrábí je `tools/blender/ui_zivly.py`, `ui_ram.py` a `tools/ui_dily.py`), náhled je `builds/ui/A_detailni.png`. Zbývá nahrát je se souhlasem autora na Roblox a předělat hlavní obrazovku, Battle a načítací obrazovku (`client/Uvod.luau`), potom ostatní okna. Text na kartách ve hře musí být větší než v náhledu.
2. Postavit tři dungeony podle [[Dungeony]] (autor je schválil, kód ještě není).
3. [[Testy]] T68 kroky 14 a 15, T69 kroky 13 až 16, T70 kroky 7 a 8, T71 krok 9, T72 kroky 9 a 10.
