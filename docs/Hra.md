---
stav: plánování
nazev: ? (vymyslíme ve fázi 6)
zanr: líhnutí a souboje tvorů (styl Dragon City, vlastní tvorové)
---

# Hra

Hlavní poznámka. Co hra je a hlavně co v ní **nebude**.
Claude si ji přečte před každou prací. Postup práce → [[Plán]]

## Jazyk
Hra je **v angličtině**: všechno, co hráč vidí (nápisy, menu, zprávy, název hry).
Texty pro hráče jsou v kódu na jednom místě: `src/shared/Texty.luau`.
Poznámky a dokumenty zůstávají česky.

## Jedna věta
Líhneš elementální tvory, krmíš je z vlastní farmy a s nimi porážíš čím dál silnější soupeře.

## Herní smyčka
1. **Líheň:** koupíš vajíčko za zlato, líhne se v reálném čase
2. **Výběhy:** tvorové v nich bydlí a vydělávají zlato (i když nehraješ)
3. **Farma:** sázíš jídlo, roste v čase, sklízíš
4. **Krmení:** jídlo dává XP, tvor dostane level, víc síly, víc zlata
5. **Souboje:** porážíš soupeře, dostaneš zlato a odměny, další soupeř je silnější
6. **Křížení:** dva tvorové dají nový druh

## Elementy
4 základní: **Oheň, Voda, Země, Vzduch**

Výhody (o 50 % víc poškození):
Voda > Oheň > Vzduch > Země > Voda

## Tvorové v1 (10)
| Druh | Element | Jak získat |
|---|---|---|
| ohnivý | Oheň | vajíčko |
| vodní | Voda | vajíčko |
| zemní | Země | vajíčko |
| vzdušný | Vzduch | vajíčko |
| Pára | Oheň + Voda | křížení |
| Láva | Oheň + Země | křížení |
| Blesk | Oheň + Vzduch | křížení |
| Příroda | Voda + Země | křížení |
| Led | Voda + Vzduch | křížení |
| Písek | Země + Vzduch | křížení |

Kříženec má oba elementy (útok i slabiny po obou rodičích).
Jména a vzhled tvorů vymyslíme sami. **Nic nekopírujeme z Dragon City.**

## Souboje v1
- **1 na 1**, tahové, proti počítači
- Každý tvor má 2 útoky: **základní** a **elementální**
- Souboj ve **věži**: 10 pater a na konci boss, každé patro silnější
- Výhra dává zlato a jednou za čas vajíčko

## Co BUDE ve v1
- [ ] vlastní ostrov hráče
- [ ] líheň s časovačem a obchod s vajíčky
- [ ] výběhy, které vydělávají zlato
- [ ] farma s jídlem
- [ ] krmení a levely (max level 10)
- [ ] křížení
- [ ] souboje ve věži (10 pater + boss)
- [ ] sbírka tvorů
- [ ] ukládání postupu
- [ ] 3 game passy: **Rychlé líhnutí**, **2× jídlo**, **Druhá líheň**
- [ ] tutoriál na prvních 30 sekund

## Co ve v1 NEBUDE
Souboje proti hráčům, obchodování, týmy 3 na 3, víc ostrovů, klany, eventy.
Všechno ostatní patří do [[Nápady]].

## Monetizace
- Vajíčka se kupují **jen za herní zlato** (pravidla Robloxu pro loot boxy)
- Za Robuxy jen game passy a zrychlení

## Pravidlo
**v1 je hotová, když jde hrát od začátku do konce a dá se vydat.**
Ne když je dokonalá.

Postup → [[Plán]] · [[Deník]] · Po vydání → [[Čísla]]
