# Stav

**24. 12. 2026, verze 0.44.1 „Castle by the Sea“, rozdělaná a necommitnutá.** Poslední commit je `42bfe9f` (0.44.0). Rozcestník: [[INDEX]].

## Hotové
- **Ověřeno v Play (1 hráč, PC, sestavení 124318):** hradba místo plotu, kopání nepřeskakuje na sousední hromadu, TEST přidání zlata, panel úkolů vlevo (Q, přepnutí úkolu), zkratka B.
- **Ověřeno výpočtem:** mezera mezi stavbami 1 stud, u ruin 2.
- **Jen v kódu:** slepice a příšery to vzdají ve dvoře, keře zmizí pod pokládanou stavbou, hezčí stromy, keře a kameny (tvary viděné v editoru), krmení na 4 hody, zkratky P, R a Enter.

## Zbývá do 0.44.1
1. **Mazlíček u hráče** (útočí na mapě, přidává staty): velká část kódu hotová, práce pozastavená.
2. **Tým tří mazlíčků v aréně:** jen pokusné simulace, v kódu hry zatím nic.
3. **Keře na slabém telefonu:** 80 keřů má 780 dílů, dřív nejvýš 280.
4. Nezávislá kontrola, společný build, průchod v Play, commit. Kroky jsou v [plánu](superpowers/plans/2026-12-24-castle-by-the-sea.md).

## Zbývá do vydání
- Skutečný telefon, dva hráči, návrat se starým profilem, průchod od začátku po krále bez passů.
- ID pro pass Collect All a balíčky gemů, konečný název, ikona a náhledy. Zveřejňuje autor.

## Rozhodnutí
- **XP jen z jídla, 4 hody na úroveň s pevnou cenou:** hráč má vědět, kolik hází. Cena hodu roste s úrovní (5, 20, 45… jídla), aby tempo růstu zůstalo skoro stejné.
- **Mazlíček u hráče a tým do arény jsou dvě věci:** první pomáhá na mapě, druhý bojuje po jednom. Tím neplatí staré „bez týmů 3 na 3“ ve [[Hra]].
- **Úkoly vlevo nemíchat s denními:** hráč má vidět, co může získat.
- **Drobnější vzhled z menších kostek:** výstupky Robloxu mají pevnou velikost.
- **Kostkové UI, žádná duha ani létající dílky:** staré UI bylo nepřehledné, staví stavebník.
- **Další ostrovy přidávají místo, ne sílu. Vejce jen za herní zlato.**
- **O cenách, odměnách a výsledku boje rozhoduje server.**

## Známé chyby
- Přání o svačinu se může nabídnout, i když jídlo na hod nestačí (`server/Systems/Prani.luau`).
- Velká budova může na plném starém ostrově zůstat ve skále.
- Vylepšení dokončené mimo hru zaplatí celou nepřítomnost podle nové úrovně.
- Zralé pole se jednou samo sklidilo (20. 12.), příčina neznámá.
- Na malém telefonu jsou některé štítky a texty malé. Chybí zvuky moře, louky a jeskyně.

## Další krok
Autor schválí plán. Potom dokončit mazlíčka u hráče a tým v aréně.
