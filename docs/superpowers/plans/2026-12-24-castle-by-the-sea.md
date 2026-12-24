# Castle by the Sea (0.44.1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dokončit a předat autorovi verzi 0.44.1 se všemi podněty z hraní 0.44.0.

**Architecture:** Server rozhoduje, pravidla jsou ve `src/shared`, klient jen kreslí a předpovídá. Tři velké části (krmení, mazlíček u hráče, tým v aréně) mají oddělené soubory. Spojí je až společný build a jeden průchod v Play.

**Tech Stack:** Roblox / Luau `--!strict`, Rojo, `tools/luau_check.py`, `tools/studio_test.py`, Roblox Studio MCP.

**Spec:** zprávy autora z 24. 12. 2026, shrnuté v tabulce Stav. Pravidla projektu: `AGENTS.md`.

## Global Constraints

- Hráč vidí angličtinu, s autorem česky. Zachovat `--!strict` a staré profily.
- O nákladech, odměnách, časech, vlastnictví a výsledku boje rozhoduje server.
- XP na úrovně je jen z jídla. Každá úroveň = 4 hody, jeden hod má pevnou cenu.
- V aréně tým až 3 mazlíčků, bojují po jednom. Kdo padne, toho nahradí další.
- Mazlíček u hráče na mapě útočí a přidává hráči staty. S týmem do arény to nesouvisí.
- Nejvýš 200 `local` na soubor. Sdílené soubory (Texty, Config, Sit, Hud) jen malými úpravami.
- Studio PID 12468 a 19680 patří autorovi, nesahat. Testuje se v PID 27668 a dělá to jen hlavní relace.
- Commit na `master` po ověření, přidat `src docs tools art`. Publikuje autor.

## Stav

| # | Podnět autora | Kód | Ověření |
|---|---|---|---|
| 1 | Hradba místo plotu | hotovo | Edit: 0 děr v 301 paprscích; Play: vypadá správně |
| 2 | Kopání nepřeskočí na sousední hromadu | hotovo | Play: rozkopaná hromada byla jediná nabízená, dokud nebyla dokopaná (3 hromady po sobě) |
| 3 | Slepice a příšery to ve dvoře vzdají | hotovo | neověřeno |
| 4 | TEST přidání zlata | hotovo | Play: 20 000 → 30 000 hned v počitadle |
| 5 | Úkoly vlevo s červeným číslem | hotovo | Play: náhled, Q, přepnutí úkolu; oslava a telefon neověřeny |
| 6 | Zkratky na vybraných tlačítkách | hotovo | Play: B, Q a popisky Q/R/Enter; P a stisk R/Enter neověřeny |
| 7 | Mezera mezi stavbami | hotovo | výpočet: mezera 1 stud, u ruin 2, 0 špatných z 498 přichycení |
| 8a | Keře pod pokládanou stavbou zmizí | hotovo | neověřeno |
| 8b | Hezčí stromy, keře, kameny | hotovo | Edit: tvary; nový tvar koruny ještě není v žádném buildu |
| 9 | Krmení na 4 hody | hotovo (subagent) | kontrola zdroje a výpočet; Play ne |
| 10 | K čemu je mazlíček u hráče | rozpracováno (subagent) | ne |
| 11 | Tým v aréně | rozpracováno (subagent) | ne |

## Review Focus

- Starý profil bez `tym` nebo s neplatnými id: hráč dostane použitelný tým a neztratí postup (Úkol 2).
- Hráč s jediným mazlíčkem: může bojovat i krmit, nic nečeká na tři (Úkol 2).
- Jídla je méně než na jeden hod: hra řekne kolik chybí a nenabídne přání, které nejde splnit (Úkol 1).
- Mazlíček u hráče je zároveň v týmu a právě padl v aréně: na mapě dál chodí a pomáhá (Úkol 2 a 5).
- Slabý telefon: 80 keřů má 780 dílů místo dřívějších 280 (Úkol 3).

### Task 1: Uzavřít mazlíčka u hráče

**Files:** Modify `src/shared/Partak.luau`, `src/server/Systems/{Partak,Prisery,Prani}.luau`, `src/client/Controllers/{Partak,Prisery,Mazlicci}.luau`
**Interfaces:** Consumes `Druhy.davka(level, xp)`. Produces atributy hráče `PartakId`, `PartakDruh`, `PartakLevel`; `Partak.xp` už nikdo nevolá.

- [ ] Převzít výsledek subagenta, `grep -rn "Partak.xp\|Bonus XP\|Run with me" src` nic nenajde.
- [ ] `Prani.luau`: přání o svačinu se nabídne jen při `data.jidlo >= Druhy.davka(tvor.level, tvor.xp)`.
- [ ] Nezávislý reviewer projde diff proti zadání, chyby se opraví. `luau_check`: 0 nálezů.

### Task 2: Uzavřít tým v aréně

**Files:** Modify `src/server/Systems/{Souboje,Data}.luau`, `src/shared/{Boj,Utoky,Arena}.luau`, `src/client/Controllers/Zapas.luau`, okno Battle, `src/client/{Pruh,Rada,Vysledek}Souboje.luau`
**Interfaces:** Produces `data.tym: { number }` (0 až 3 různá id vlastních mazlíčků v pořadí nástupu).

- [ ] Převzít výsledek subagenta a simulaci: král se 3 mazlíčky úrovně 9 až 10 s útoky vychází na 50 až 75 %, první zkouška jde s jedním mazlíčkem úrovně 1 až 3.
- [ ] Výpočet načtení profilu: bez `tym`, s cizím id, s duplicitou, se 4 id a s jediným mazlíčkem → vždy platný tým.
- [ ] Nezávislý reviewer projde diff (nástup po pádu, odměny, odpojení uprostřed boje). `luau_check`: 0 nálezů.

### Task 3: Keře na slabém zařízení

**Files:** Modify `src/client/Controllers/Porost.luau`, `src/shared/Zelen.luau`
**Interfaces:** Consumes `Kvalita.podil(): number`.

- [ ] Počet trsů i stébel zmenšit podle `Kvalita.podil()`; při nejnižší kvalitě nejvýš 280 dílů v `workspace.Overgrowth`.
- [ ] Výpočet počtu dílů pro nejnižší a nejvyšší kvalitu. `luau_check`: 0 nálezů.

### Task 4: Nezávislá kontrola krmení a hotových oprav

**Files:** jen čtení: `OknoKrmeni`, `Tvorove`, `Druhy`, `Hud`, `HudRada`, `Klavesy`, `Stavby`, `Stavba`, `Naradi`, `Slepice`, `Zelen`

- [ ] Reviewer hledá chyby proti tabulce Stav, vrací soubor, řádek a jak chybu vyvolat. Opravy dělá hlavní relace.

### Task 5: Společný build a Play

Dělá jen hlavní relace (jediné testovací Studio). Závisí na Úkolech 1 až 4.

- [ ] Build přes `tools/studio_test.py`, kopie do `builds/zivot/LocalTest-HHMMSS.rbxl`, otevřít v PID 27668.
- [ ] Nová hra: slepice ve dvoře, keře pod náhledem, R a Enter při pokládání, oslava úkolu.
- [ ] Pokročilá hra: krmení přes hranici úrovně a bez jídla, mazlíček proti příšeře, příšery ve dvoře, tým a střídání po pádu, výhra i prohra.
- [ ] Velikost telefonu: úkoly, krmení, My Pets, výběr týmu. Konzole bez nových chyb, FPS před a po.
- [ ] Opravit nálezy a nálezem dotčený krok zopakovat.

### Task 6: Poznámky a předání

**Files:** Modify `docs/{Testy,Plán,Nápady,Mozek,Deník}.md`, `src/shared/Novinky.luau`

- [ ] `Testy`: nový T68 s kroky pro podněty 1 až 11, oprava zastaralého kroku 7 v T65. Jde připravit souběžně s Úkoly 1 až 4.
- [ ] `Novinky`: anglicky krmení, buddy, tým v aréně. `Mozek` Teď, `Plán`, `Deník` až podle skutečných výsledků Play.
- [ ] Commit na `master`, otevřít autorovi nový build a napsat krátký český update log.
