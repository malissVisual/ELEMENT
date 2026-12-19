# Deník

Každý den **jeden** malý cíl. Když je hotový, odškrtni ho.
Co je na řadě → [[Mozek]] · [[Plán]]

## 2026-12-19
- [x] Vybrat téma hry: líhnutí a souboje tvorů (styl Dragon City)
- [x] Naplánovat v1 → [[Plán]]
- [x] Den 1: projekt + připojení Studia (ve Studiu se vypsalo „Hra bezi“)
- [x] Den 2: ostrov hráče (vyzkoušeno ve Studiu, hra je v angličtině)
- [ ] Den 3: zlato a ukládání (zlato funguje, ukládání čeká na publikování hry)
- [x] Den 4: menu se třemi tlačítky (Shop, Collection, Battle)
- [x] Dny 5–8: 10 druhů tvorů, obchod s vajíčky, líheň, tvor na ostrově, výdělek zlata (výdělek offline půjde ověřit až s ukládáním)
- [x] Dny 9–11: farma (4 pole, 3 plodiny), krmení a levely, sbírka
- [x] Dny 12–18: křížení, souboje ve věži (10 pater + boss), odměny
- [ ] Dny 19–20: passy a tutoriál rozdělané (viz Plán)
- [x] Roblox (Claude přes Studio, ~11:00): hra je na Robloxu jako **soukromý** zážitek „Element Isles“ (universe `10790533470`, place `100240995594480`), Server Size 8, zapnutý „Enable Studio Access to API Services“, Team Create vypnutý.
  - Ukládání ověřeno přes Play ve Studiu (kód 0.20.0 + oprava): koupě vejce a zasazení pole → Stop → Play → zlato 40, vejce i pole zůstaly. Důkaz: výpis stavu z klienta, v Output žádná chyba `[Data]`.
  - Nalezená a opravená chyba v `Data.luau`: `BindToClose` nečekal na uložení, které začalo už v `PlayerRemoving`, takže se postup při vypnutí serveru ztratil. Teď se počítají běžící uložení (`ukladaSe`).
  - Passy vytvořené, ID jsou v `Config.PASSY`: Fast Hatching `2128689668` (99 R$), Double Food `2129611633` (79 R$), Second Hatchery `2128233885` (149 R$).
  - Studio má otevřené cloudové místo a Rojo plugin je připojený (`rojo serve` běží), takže změny v `src/` jdou rovnou do Studia. Do cloudu se ukládá až přes Save, hráčům až přes Publish.
  - Další krok: druhá líheň v kódu a záložka na koupi passů (priorita 5 v [[Mozek]]). Nedělal jsem je, protože ve stejných souborech právě probíhaly cizí rozpracované změny (pozemky).

### Ostrovy a mazlíčci · 0.21.0

Autor chce vybírat pozemky z nadhledu a chodit po ostrovech vlastní Roblox postavou. Další ostrovy slouží jen jako prostor. Druhy mazlíčků zůstávají otevřené.

V kódu je kamera, volba výběhu, líhnutí na vybrané místo, přesun mezi ostrovy, ukládání pozic a načtení starého profilu. Farma má nechat zlato na první vejce. Rojo sestavilo projekt. Další krok je [[Testy#T1 Stavba|T1 ve Studiu]], pak první vejce a přechod přes most.

### Ověření 0.21.0 a passy · 19. 12. ~11:20 (Claude, Play ve Studiu)

- **Způsob ověření:** Play ve Studiu na cloudovém místě „Element Isles“, PC a myš, původní profil autora (40 zlata, hotové vejce, zralé pole, bez pole `pozemky`). Output: „Hra bezi (server) - verze 0.21.0“, žádná chyba.
- **T1 částečně:** kamera shora, Build ukázal 12 míst **+**, Blossom a Frost zamčené. Dvě kliknutí postavila dva výběhy zdarma, prázdný výběh šel přesunout na **+** a původní místo zůstalo trávou. Neověřeno: dotyk, chůze mezi výběhy, zrušení výběru.
- **T2 částečně:** Hatch! → Place vylíhl právě jednoho mazlíčka na zvolené místo, příjem +30/min, Collect funguje. Neověřeno: ochrana zlata na farmě na čistém profilu, zrušení volby místa.
- **T5 částečně:** starý profil bez `pozemky` se načetl i s vejcem a 40 zlatými. Po Stop → Play zůstaly výběhy, mazlíčci na svých místech, vejce v líhni a zlato; naběhl offline příjem.
- **Druhá líheň a záložka Passes (nový kód):** `lihen2` v profilu, `Tvorove.muzeVejce` a `Tvorove.datVejce` pro nákup, křížení i odměnu z věže, druhé hnízdo na ostrově, dva řádky líhně v Shopu, záložka **Passes** s cenou z Robloxu. Výsledky jsou u [[Testy#T6 Passy|T6]].
- **Zbývá:** nákupní okno u hráče bez passu, poslední volné místo, mosty a druhý ostrov (T3), věž (T4), druhý hráč, dotyk.
- **První další krok:** T3 na testovacím profilu s 2 500 zlatými (odemčení Blossom a Frost, přechod přes mosty).

### Věž, souostroví a první minuta · 19. 12. ~11:30 (Claude, Play ve Studiu)

- **Zkušební profil:** nový systém `Test` jen pro Studio. `ServerStorage.Test:Invoke("profil", false)` dá nového hráče, s tabulkou přepíše údaje. Takový profil se neukládá. Po zkouškách měl skutečný profil autora dál 43 zlata, dva mazlíčky a vejce.
- **T2 na čistém profilu:** vejce bez výběhu server odmítl (100 → 100), první meloun 100 → 60, druhý odmítnut, bobule 60 → 50, vejce 50 → 0, druhé vejce bez druhého volného výběhu odmítnuto.
- **T3:** odemčení v pořadí a za správné ceny, dvojitý požadavek strhl cenu jednou, postava přešla oba mosty až na Frost, přesun mazlíčka na třetí ostrov zachoval ID.
- **T4:** boss s násobkem životů 2 nešel porazit (0 z 20 000 simulovaných soubojů u každého druhu). Nově 1,3. V Play padl na 5. pokus s Dunerake na úrovni 10. První patro má násobek 0,5.
- **První minuta:** rada po vylíhnutí se řídí stavem (zasadit → sklidit → nakrmit → věž). Po prohře se ukáže jedna rada, ověřeno hláškou „Puddlefin resists Element Blast. Use Strike instead.“
- **Zbývá:** kliknout T3 v Build, plných 36 míst, dva hráči, dotyk, průchod věží od úrovně 1.
- **První další krok:** dotykové ovládání a malé obrazovky (T1).

### Plný ostrov, Build mezi ostrovy a telefon · 19. 12. ~11:40 (Claude, Play ve Studiu)

- **T3 naklikáno v Build (zkušební profil, 2 600 zlata):** náhled zamčeného Blossom s tlačítkem „Unlock · 500 gold“, po kliknutí 2 100. Výběr obsazeného výběhu na Meadow → záložka Blossom → **+** přestěhoval Cindrake z místa 7 na místo 18 se stejným ID, na původním místě zůstala tráva.
- **36/36 obsazeno (zkušební profil, 1 000 zlata):** koupě vejce, křížení, stavba na obsazeném místě i přesun na obsazené místo nic neodečetly. 36 mazlíčků běželo ve Studiu na 60 FPS.
- **Telefon (simulátor Samsung Galaxy A16, 780×360, na šířku):** HUD, lišta i dotykové ovládání se vejdou a nepřekrývají. Měřítko HUD jsem zvedl (výška 500 místo 600), tlačítka lišty jsou asi o pětinu větší. **Neověřeno:** skutečné klepnutí. Nástroj pro myš v simulaci dotyku tlačítka nestiskne, takže stavbu, sklizeň a boj na dotyk musí zkusit člověk na telefonu.
- **Zbývá:** dva klienti, průchod od úrovně 1 bez zkratek, nákupní okno u hráče bez passu.
- **První další krok:** pokus [[Zkouška společného světa#S1 Setkání|S1]] podle vzkazu od Codexu.
