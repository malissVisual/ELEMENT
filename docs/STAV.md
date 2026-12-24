# Stav

**24. 12. 2026, verze 0.44.1 „Castle by the Sea“, hotová v kódu a commitnutá.** Sestavení k hraní: `builds/zivot/LocalTest-154207.rbxl`. Rozcestník: [[INDEX]].

## Hotové (Play, 1 hráč na PC)
- Hradba srostlá s ostrovem, kopání, panel úkolů vlevo (Q), zkratky, šipky jen na začátku hry.
- Krmení na 4 hody s filmem proměny, svačiny ze Snack Standu, méně přání, důl dává gemy.
- Mazlíček u hráče bojuje na mapě, v aréně tým tří proti třem.
- Všech deset druhů má nové modely ve čtyřech podobách. Max na úrovni 10 je obr.
- Starý profil po načtení o nic nepřišel (zkušební profily 0.30 až 0.44, ne skutečné uložení na Roblox).

## Zbývá do vydání
- Skutečný telefon, dva hráči, průchod od začátku po krále bez passů (etapy 11 až 13 nikdo nedohrál).
- Neověřeno: ovladač, odchod hráče uprostřed boje, Reduced Motion, křížení a trénink s Max od začátku do konce.
- ID pro pass Collect All a balíčky gemů, konečný název, ikona a náhledy. Zveřejňuje autor.

## Rozhodnutí
- **XP jen z jídla, 4 hody na úroveň s pevnou cenou:** hráč má vědět, kolik hází. Cena hodu roste s úrovní (5, 20, 45… jídla), aby tempo růstu zůstalo skoro stejné.
- **Mazlíček u hráče a tým do arény jsou dvě věci:** první pomáhá na mapě, druhý bojuje po jednom. Tím neplatí staré „bez týmů 3 na 3“ ve [[Hra]].
- **Max je obr, ale zůstává ve svém výběhu:** velikosti jsou jen v `StudsPets.KROK`. Kamera krmení a souboje se výšce přizpůsobí.
- **Jeskyně je příjem drahokamů** na konci Farmlandu. Dokud není otevřená, hráč gemy nikde nevidí a druhé hnízdo stojí 500 zlata. Server gemy zatím potichu připisuje a při otevření je ukáže najednou (`client/Gemy`, atribut `Gemy` je do té doby prázdný).
- **Svačina není jídlo:** kupuje se ve stánku u mola.
- **Úkoly vlevo nemíchat s denními:** hráč má vidět, co může získat.
- **Drobnější vzhled z menších kostek:** výstupky Robloxu mají pevnou velikost.
- **Kostkové UI, žádná duha ani létající dílky:** staré UI bylo nepřehledné, staví stavebník.
- **Další ostrovy přidávají místo, ne sílu. Vejce jen za herní zlato.**
- **O cenách, odměnách a výsledku boje rozhoduje server.**

## Známé chyby
- Velkému Max u plotu na chvilku přečnívá špička ocasu nebo listu (nejvýš 1,5 studu, dřív 1,9 a mnohem častěji).
- Maxe v nejmenším výběhu nejde pohladit přesně z rohu plotu, ze stran ano.
- Výběh (ne aréna, chovna ani dojo) může na plném starém ostrově zůstat ve skále, když pro něj není nikde místo.
- Zralé pole se jednou samo sklidilo (20. 12.). Znovu se to vyvolat nepodařilo, příčina zůstává neznámá.
- Jména mazlíčků na tlačítkách `Move` mají na nejmenším telefonu 10 bodů, ostatní texty aspoň 11.

## Další krok
Autor si zahraje sestavení 154207 a poslechne si zvuky moře, louky a jeskyně. Potom [[Testy]] T68 kroky 14 a 15: dva hráči a telefon.
