# Plán

Celkem asi **21 pracovních dní**, každý den **jeden** úkol.
Nemusí to být dny po sobě. Když vynecháš den, nic se neděje, prostě pokračuješ dalším úkolem.

**Hotovo** = funguje ve hře při stisknutí Play. Ne „skoro“.
Na konci každé fáze je **kontrola**: zahraješ si to a odškrtneš.

---

## Fáze 0: Příprava (den 1)
- [x] **Den 1:** projekt (Rojo + Git), připojení Studia, první spuštění
  - Hotovo, když: ve Studiu se objeví text „Hra běží“

## Fáze 1: Základ (dny 2–4)
- [x] **Den 2:** ostrov hráče. Každý hráč dostane svůj kus země.
- [ ] **Den 3:** zlato a ukládání. Zlato v rohu obrazovky, zůstane i po odchodu ze hry.
  - Zlato v rohu funguje. Ukládání je napsané, ale jde vyzkoušet až po publikování hry (File > Publish to Roblox).
- [x] **Den 4:** jednoduché menu (obchod, sbírka, souboj). Zatím jen tlačítka.
- [ ] **Kontrola:** přijdu do hry, mám ostrov, zlato se ukládá

## Fáze 2: Tvorové (dny 5–8)
- [x] **Den 5:** seznam tvorů v kódu (10 druhů, elementy, síla)
- [x] **Den 6:** obchod s vajíčky a líheň s časovačem
- [x] **Den 7:** vylíhnutý tvor se objeví na ostrově
- [x] **Den 8:** výběhy. Tvor v nich vydělává zlato, i když jsem offline.
- [x] **Kontrola:** koupím vajíčko, vylíhne se, vydělává

## Fáze 3: Farma a levely (dny 9–11)
- [x] **Den 9:** farma. Zasadím, roste, sklidím jídlo.
- [x] **Den 10:** krmení a levely. Jídlo dá XP, level zvýší sílu i výdělek.
- [x] **Den 11:** sbírka tvorů (které mám, které mi chybí)
- [x] **Kontrola:** pěstuji, krmím, tvor roste

## Fáze 4: Křížení (dny 12–13)
- [x] **Den 12:** křížení. Vyberu 2 tvory a líheň dá křížence.
- [x] **Den 13:** vyladění šancí a časů
- [x] **Kontrola:** vykřížím aspoň 1 nový druh

## Fáze 5: Souboje (dny 14–18)
- [x] **Den 14:** obrazovka souboje (můj tvor proti soupeři, životy)
- [x] **Den 15:** tahy a útoky (základní + elementální)
- [x] **Den 16:** výhody elementů a výhra / prohra
- [x] **Den 17:** věž s 10 patry a bossem
- [x] **Den 18:** odměny za výhry
- [ ] **Kontrola:** dojdu aspoň do 5. patra

## Fáze 6: Dokončení (dny 19–21)
- [ ] **Den 19:** 3 game passy
  - Kód pro Rychlé líhnutí a 2× jídlo je hotový, chybí ID passů v `Config.PASSY` (vytvoří se po publikování). Druhá líheň zatím není.
  - Chybí tlačítko na koupi passu ve hře.
- [ ] **Den 20:** tutoriál na prvních 30 sekund + název hry
  - Tutoriál (rady nahoře na obrazovce) je hotový, název hry ještě není.
- [ ] **Den 21:** ikona a thumbnaily (Higgsfield), závěrečný test
- [ ] **Kontrola:** kamarád hru zahraje bez vysvětlování

## 🚀 Vydání
- [ ] V Game Settings > Places nastavit **Server Size = 8** (stejné číslo jako `MAX_HRACU` v `src/shared/Config.luau`, jinak se hráči navíc nevejdou na ostrovy)
- [ ] Publikovat hru na Roblox (dělá hráč sám, ne Claude)
- [ ] Začít zapisovat [[Čísla]]

---

### Pravidla
1. Nový nápad během práce → zapsat do [[Nápady]], **nedělat ho**.
2. Úkol trvá víc než 1 den → rozdělit ho na menší, ne přidávat.
3. Po každém hotovém dni → Git uloží verzi.
