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

### 0.22.0 · Přístav, společná melodie a modely z TideKit · 19. 12. ~12:00 (Claude, Play ve Studiu, jeden klient)

- **Přístav (S1):** uprostřed moře stojí molo s varhanami, čtyřmi deskami a vodním kolem. Tlačítko **Harbor** vpravo nahoře přenese postavu na molo, **Home** zpět na vlastní ostrov. Ověřeno: po Home stojí postava na svém místě a kamera je zpět podle ostrova. Na molu se všichni dívají stejným směrem (varhany vzadu).
- **Melodie (S2), sólo s kolem:** Play → dva kroky po deskách → kolo zopakuje a přidá třetí znak → hráč zahraje všechny tři → „Song complete! New sail pattern!“. Špatná deska nic nezmění. Stání na desce se nepočítá dvakrát. Melodie se zapsala do profilu (`melodie`, `vzor`). Kolo vybírá třetí znak tak, aby hráči vznikla melodie, kterou ještě nemá (ověřeno: ze tří konců zbýval jen Star a kolo ho zvolilo).
- **Modely od Codexu:** deset mazlíčků, líheň ve tvaru mušle, vejce, varhany, člun a vlajka podle melodie jsou ve hře. Mazlíčci mají měřítko 1,9 (při 1,22 byli z herní kamery vysocí asi 40 px). **Nalezená vada:** díl `Shape = Ball` s různými osami kreslí Roblox jako malou kouli, takže křídla, uši a trup člunu vypadaly jako kuličky. Opravuje `shared/Tvary.luau` (kvádr se SpecialMesh Sphere). Snímky po opravě: `docs/Studio-pets-front.jpg`, `docs/Studio-pets-top.jpg`, `docs/Studio-harbor.jpg`.
- **Plynulost:** 36 mazlíčků z nových modelů, 2 183 dílů ve světě, 60 FPS doma i na molu (Studio na PC).
- **Vlajka a člun (S3, jen vzhled):** vlajka se vzorem stojí u místa, kde se hráč doma objeví, člun kotví u vnitřního břehu a druhý u mola. Bez melodie vlajka chybí.
- **Neověřeno:** dva klienti (Join, výměna rolí, odchod partnera, předání vedení), zvuk poslechem (tóny jsou tři krátké zvuky z knihovny Roblox, nikdo je zatím neslyšel), telefon na molu, uložení melodie po Stop → Play na skutečném profilu.
- **Pozor:** první zkušební melodii jsem dohrál na skutečném profilu autora, má tedy zapsaný vzor Wave–Sun–Star.
- **První další krok:** přivítání mazlíčka u plotu podle [[Zážitek ze hry]] a průchod hrou od úrovně 1 bez zkratek.

### Přivítání u plotu, okno Sails a cíl melodie · 19. 12. ~12:15 (Claude, Play ve Studiu, zkušební profil)

- **Přivítání (Pozdrav.luau od Codexu):** po příchodu k plotu nejbližší mazlíček poskočil o 0,72 studu, otočil se o 26° za hráčem a vrátil se přesně na místo. Jen na klientovi, nic se neukládá.
- **Okno Sails:** tlačítko „Sails 4/36“ pod Harbor otevře přehled všech 36 melodií ve čtyřech stránkách po devíti. Klepnutí na vlastněnou melodii ji dalo na vlajku (vlajka u domu se hned přestavěla), klepnutí na chybějící ji označilo jako cíl. Snímek `docs/Studio-sails.jpg`.
- **Cíl:** ukládá se do profilu (`cil`), panel na molu ho ukazuje („Goal: ☀ 🌊 ⭐“) v klidu i během kola, takže ho vidí spoluhráč. Vodní kolo v sólu cíl zahraje, když sedí první dva znaky. Po dohrání se cíl sám zruší.
- **Nový hráč:** stavba výběhu, vejce, vylíhnutí s novým modelem, sadba a sklizeň prošly přes zprávy na čistém zkušebním profilu. Po první výhře ve věži a bez melodie zve rada do přístavu.
- **Uložení melodie:** vzor Wave–Sun–Star z první zkoušky byl po Stop → Play na skutečném profilu zpět (atribut `Vzor` při startu). Další zkoušky už jen na zkušebním profilu.
- **Neověřeno:** dva klienti, dotyk, poslech zvuků, průchod od úrovně 1 vlastním hraním.
- **První další krok:** zvuky hlavních činností (zlato, vylíhnutí, výhra) a odhad času od prvního vejce po bosse výpočtem.

### 0.23.0 · Zvuky, výhody před soubojem, domovy a výpočet tempa · 19. 12. ~12:40 (Claude, Play ve Studiu, zkušební profil)

- **Zvuky (`client/Controllers/Zvuky.luau`):** osm zvuků z knihovny Roblox (Pro Sound Effects a starý klik Roblox). V Play se všechny načetly a spustily se ve správnou chvíli: výběr zlata, stavba výběhu, vylíhnutí, nový level po krmení, sklizeň, prohra ve věži a klik na tlačítko. Výhra se ve zkoušce nepřehrála, protože souboj skončil prohrou. **Nikdo je zatím neslyšel**, hlasitost a vhodnost musí posoudit člověk.
- **Výhody před soubojem:** okno Battle ukazuje elementy soupeře („Tower Boss: Magmaw Lv.10 · Fire + Earth · HP 427“) a u každého mazlíčka zeleně/červeně „Strong attack“, „Weak attack“, „Takes extra damage“, „Resists“. Počítá se stejnou funkcí jako na serveru. Snímek `docs/Studio-battle.jpg`.
- **Domovy od Codexu:** deset druhů na ostrově s ozdobenými domovy, žádná ozdoba nezakrývá obličej, pozdrav u plotu dál funguje (skok 0,72, návrat na místo). Snímky `docs/Studio-homes.jpg` a `docs/Studio-homes-top.jpg`.
- **Výpočet tempa (node, ne Play):** bezchybný hráč s kříženci je na 10. patře asi za 18 minut, skutečný hráč odhadem 2–3× déle. **Boss:** na úrovni 10 ho porazí Dunerake v 68 %, Bloomtail v 65 %, Frostnip v 49 %, Voltail v 47 %, Vapurr v 16 %, Magmaw v 6 %, základní čtyři nikdy. Tabulka je v [[Tempo a souboje]].
- **Zjištění k rozhodnutí:** zlato po 10. patře nemá kam jít (po čtyřech hodinách simulace přes 130 000, ostrovy stojí 500 a 2 000). Hodnoty jsem neměnil.
- **Neověřeno:** poslech zvuků, dva klienti, dotyk, průchod vlastním hraním, nákupní okno bez passu.
- **První další krok:** uložit místo do Robloxu (bez publikace) a projít seznam k vydání v [[Plán]].

### Návštěvy ostrovů a poslech melodie u vlajky · 19. 12. ~13:00 (Claude, Play ve Studiu, zkušební profil, jeden klient)

- **Návštěva:** u každého člunu na molu je výzva. U cizího člunu tlačítko „Visit <jméno>'s island“ přenese hráče na ostrov majitele, u vlastního „Sail home“ domů. Nastupuje se jen z mola, cíl ověřuje server (`Pristav.navstivit`). Na cizím ostrově nejde nic změnit, všechny zprávy pracují jen s vlastním profilem.
- **Poslech:** u vlajky doma tlačítko „Listen to <jméno>'s song“ přehraje tři tóny vzoru jen tomu, kdo ho stiskl. V Play zazněly tóny Sun, Wave, Shell (rychlosti 1 · 1,125 · 1,25). Snímek `docs/Studio-listen.jpg`.
- **Kamera a tlačítko domů:** server hlásí atribut `NaOstrove`. Po přenesení na ostrov 4 se kamera otočila podle něj, tlačítko vpravo nahoře ukázalo „Home“ a vrátilo mě na ostrov 1.
- **Proč vlastní tlačítko:** výchozí okno ProximityPrompt se při kameře shora nevykreslilo (objekt existoval, na snímku nebyl). Výzvy mají styl Custom a kreslí je `client/Controllers/Pisen.luau`. Klávesa E funguje dál.
- **Neověřeno:** skutečná návštěva druhým hráčem (jméno v tlačítku a v radě „You are visiting …“), dotyk.
- **První další krok:** nezávislá kontrola zabezpečení zpráv a ukládání, potom uložení místa do Robloxu.

### Nezávislá kontrola zabezpečení a ukládání · 19. 12. ~13:30 (Claude, čtení zdroje druhým agentem, opravy zatím bez Play)

Kontrola prošla všechny zprávy klient → server a ukládání. Kritickou chybu nenašla. Stavba, vejce, křížení, krmení, farma, věž, cestování a zkušební nástroj (jen Studio) jsou v pořádku: náklady, časy a výsledky počítá server a odměnu z věže nejde získat bez výhry.

**Opraveno v kódu (ověřeno jen čtením, Play následuje):**
- **Ukládání při výpadku:** jediné neúspěšné čtení při startu živého serveru dřív vypnulo ukládání všem až do konce serveru. Teď se zkušební čtení dělá jen ve Studiu, na živém serveru se hráč bez úložiště nevpustí (`Data.init`, `nacist`).
- **Odchod během průběžného ukládání:** profil se dřív zahodil, i když běžící uložení selhalo. Teď odchod i vypnutí serveru počkají a uloží znovu (`ulozitNaKonec`).
- **Passy:** kontrola vlastnictví při příchodu se opakuje až 4×. Po zavření nákupního okna se vlastnictví ještě ověří u Robloxu (dokumentace: událost na serveru nese konečný výsledek a aktualizuje odpověď `UserOwnsGamePassAsync`). Bez skutečného nákupu to nejde vyzkoušet.
- **Společná melodie:** kolo trvá nejvýš 180 s. Kdo právě dohrál, nechá 5 s přednost čekajícím. Když spoluhráč nechá cizí část dohrát vodním kolem, zastoupený hráč o zápis nepřijde, dokud stojí na molu.
- **Zbytečné přestavby:** přesun výběhu sám na sebe nic nedělá, vzor vlajky jde měnit nejvýš jednou za sekundu.

**Vědomě neopraveno:** profil nemá zámek relace. Při rychlém přeskoku na jiný server během ukládání může hráč přijít o posledních až 120 s postupu. Oprava znamená přepsat ukládání na `UpdateAsync` se zámkem a vyzkoušet ji na odděleném účtu. Připojení k rozehrané melodii zůstává otevřené každému (je to záměr hry ve dvou).
- **První další krok:** Play po opravách (start serveru, sólo melodie, přesun výběhu) a zápis výsledku průchodu automatickým hráčem.

## 19. 12. · 0.24.0 · Studs styl, Play po opravách a průchod automatickým hráčem (~14:00)

**Zadání autora:** „ve studs stylu“. Svět je teď z plastu s klasickými výstupky Robloxu.

- **Co hráč uvidí:** ostrovy, pláže, další ostrovy (Blossom, Frost), mosty, výběhy, záhony a molo mají výstupky. Stromy jsou hranaté (kmen a koruna ze dvou kostek). Okraj ostrovů je schodovitý, složený z rovných pruhů. Mazlíčci, domovy, varhany a vlajky od Codexu zůstaly oblé.
- **Jak je to udělané:** výstupky kreslí engine sám (`SurfaceType.Studs`), ale jen na kvádrech, na válci ani kouli ne (zkouška ve Studiu). Nový `shared/Studs.luau`: `Studs.povrch(dil)`, `Studs.dil(...)` a `Studs.kruh(...)`, který složí kruh z pruhů širokých 4 study. Použito ve `Svet.luau`, `Krajina.luau`, `Pristav.luau` a `Farma.luau`. Moře zůstalo terénní voda.
- **Ověření (Play na PC, jeden klient, zkušební profil):** start serveru bez chyb, 1 517 dílů, 60 snímků za sekundu doma i na molu. Snímky `docs/Studio-studs-home.jpg`, `Studio-studs-harbor.jpg`, `Studio-studs-isles.jpg`. Chůze po ostrově a po molu funguje (postava došla na desky varhan).
- **Opravy z nezávislé kontroly v Play:** sólo melodie dohrána a zapsána (2/36), tři žádosti o změnu vlajky za 0,4 s změnily vzor jednou a další po 1,8 s prošla, přesun výběhu sám na sebe a mezi dvěma prázdnými neposlal žádnou zprávu, skutečný přesun jednu. Neověřeno: ukládání při výpadku úložiště a nákup passu (nejde vyvolat ve Studiu).
- **Průchod automatickým hráčem (starší kód 0.23.0, čistý profil, skutečné zprávy, účet se třemi passy):** patra 1–10 za 8:28, boss poražen v 16:29 Bloomtailem L10 na první pokus, 11 soubojů, 0 proher. Bloomtail vznikl křížením Puddlefin + Mossback v 1:22. Od 8:28 do 16:22 robot jen krmil na úroveň 10 (osm minut bez boje). Bez passů bude průchod pomalejší, to zůstává otevřené.
- **Neověřeno:** telefon (počet dílů vzrostl asi o 330), dva klienti, pohled člověka na nový vzhled.
- **První další krok:** autor se podívá na studs vzhled v Play. Codex rozhodne, zda oblé sady přiblížit studs stylu.
- **Doplněno ~14:15:** moře je klidné a sytě modré (bez vln a odlesků), aby sedělo ke stavebnici. Snímek `docs/Studio-studs-sea.jpg`. Nový hráč na čistém zkušebním profilu postavil výběh, koupil vejce a došel po trávě až na pláž bez zaseknutí o pruhy (výška postavy beze změny).

## 19. 12. · 0.25.0 · Farmland se zónami nepořádku, volná kamera a průchod bez passů (~15:00)

**Zadání autora:** „začínající svět bude Farmland… prostor, kde je bordel, musíš ho vyčistit, ty zóny a koupit si je… a pak další budovy“, „nevím, jak to udělat, aby hráči hráli spolu“ a „kameru chci volně pohybovatelnou“.

- **Co hráč uvidí:** první ostrov se jmenuje Farmland a leží na něm bedny, kameny, plevel, klády, sudy a rozbité ploty. Nad každým kusem, který jde uklidit, je koště. U zóny na prodej stojí cedule s cenou. Kamera se při chůzi otáčí a přibližuje podle hráče, na začátku se podívá od břehu na celý ostrov.
- **Jakou volbu získal:** kterou zónu koupit a uklidit dřív a jestli jet pomoct kamarádovi. Za uklizený kus dostane 5 zlatých pomocník i majitel.
- **Kód:** `shared/Zony.luau` (pravidla a polohy), `server/Systems/Uklid.luau` (koupě zprávou `Zona`, úklid přes `ClickDetector`, o ceně, vzdálenosti a odměně rozhoduje server), `Krajina.neporadek`, `Config.ZONY`, pole `zony` v profilu, tlačítka zón v `client/Stavba.luau`. Stavba, přesun i vejce za odměnu počítají jen s uklizenou zónou.
- **Ověření (Play na PC, jeden klient, zkušební profil bez passů):** celý [[Testy#T8 Farmland, úklid a volná kamera|T8]] kromě dvou klientů a dotyku. Skutečné kliknutí myší uklidilo kus, skutečný dvojklik v Build koupil zónu jednou. Starý profil autora se načetl s uklizenými zónami. Start bez chyb, 1 404 dílů. `rojo build` prošel. Snímky `docs/Studio-farmland.jpg`, `Studio-farmland-build.jpg`, `Studio-farmland-blossom.jpg`.
- **Průchod automatickým hráčem bez passů (0.24.0, před zónami, skutečné zprávy):** nový přepínač `Test:Invoke("passy", false)` vypne passy do konce návštěvy. Čistý profil došel na 9. patro za 9:54 bez prohry (Bloomtail na úrovni 6, kříženec v 3:43). Běh jsem přerušil kvůli novému zadání. K bossovi chybělo asi 4 600 jídla, to je při čtyřech dýních nejméně 19 minut samého krmení. **Průchod až po bosse bez passů tedy zůstává otevřený.**
- **Neověřeno:** úklid hostem a odměna pro oba (jen čtení kódu), dotyk, otáčení kamery člověkem, cedule a nepořádek na telefonu.
- **Odloženo:** zámek relace v ukládání (rozpracovat jsem ho nestačil, v kódu z něj nic není).
- **Pozor:** `docs/Nápady.md` je v pracovní kopii vyprázdněný a `docs/Čísla.md` rozšířený změnou, která není moje. Do Gitu jsem je nedával.
- **První další krok:** autor řekne, které budovy má hráč stavět. Potom dva klienti: úklid na návštěvě.

## 19. 12. · 0.26.0 · Budovy na Farmlandu (Claude)

**Zadání autora:** na návrh „začít záhony farmy a líhní, později sklad nebo věž“ odpověděl „ano“.

- **Co hráč uvidí:** po úklidu první zóny jsou na ostrově dvě světlé desky s nápisem „Hatchery goes here“ a „Farm plot goes here“. V Build jsou na jejich místě žlutá tlačítka s cenou. Po postavení stojí líheň a záhon tam, kde byly dřív od začátku.
- **Jakou volbu získal:** jestli zlato dát do dalšího záhonu (víc jídla), do zóny (víc míst), nebo do vejce.
- **Pravidla:** líheň zdarma, záhony 0, 40, 120, 300 zlatých popořadě. Bez líhně nejde koupit vejce, bez záhonu sázet. Hráč bez mazlíčka a vejce si musí nechat 50 zlatých na první vejce. O všem rozhoduje server.
- **Kód:** `server/Systems/Budovy.luau` (zpráva `Budova`, staveniště), `Config.BUDOVY`, `Plodiny.misto`, pole `lihenStoji` a `zahonu` v profilu (`Data.opravit`: starý profil má všechno postavené), kontroly v `Tvorove.volnaLihen` a `Farma`, tlačítka v `client/Stavba.luau`, texty a rady v `Texty` a `Hud`.
- **Ověření (Play na PC, jeden klient, zkušební profil bez passů):** [[Testy#T9 Budovy na Farmlandu|T9]]. Skutečné kliknutí postavilo líheň, skutečný dvojklik jeden záhon. Odmítnutí: vejce bez líhně, sadba bez záhonu, záhon pod rezervou na vejce, záhon bez zlata, líheň podruhé, neznámá budova. Start bez chyb skriptů. `rojo build` prošel. Snímek `docs/Studio-farmland-buildings.jpg`.
- **Nevysvětleno:** v jednom ze tří automatických běhů neprošla první žádost o záhon zdarma (0,4 s po jiné zprávě, ochrana proti zahlcení má 0,15 s). Opakování se záznamem zpráv na serveru prošlo celé. Příčinu neznám.
- **Neověřeno:** dotyk, uložení profilu s rozestavěnou farmou (zkušební profil se neukládá), průchod člověkem, dva klienti.
- **První další krok:** autor si zahraje začátek od čistého profilu a řekne, jestli ceny a pořadí sedí. Potom dva klienti: úklid na návštěvě.

## 19. 12. · 0.27.0 · První vejce v náručí a hrad líhně (Claude, ~17:45)

**Zadání autora:** nový hráč si vybere první vejce, postava ho nese v rukou a donese ho do líhně, která vypadá „jako hrad“.

- **Co hráč uvidí:** u břehu stojí dva stojany s vejcem (Puddlefin · Water, Cindrake · Fire). Po **Take** (klávesa E nebo klepnutí na výzvu) drží postava vejce oběma rukama. Líheň je hrad se čtyřmi věžičkami a střední věží, vejce leží nahoře. Střechy mají barvu živlu vejce, osm krystalů se rozsvěcí podle času a po vylíhnutí zazáří majáky.
- **Jakou volbu získal:** který ze dvou živlů bude jeho první mazlíček. Vejce je zdarma, 100 zlatých mu zůstane na záhony a osivo.
- **Kód:** `server/Systems/Start.luau` (stojany, nošení přes svar a `IKControl`, položení u hradu), `shared/Hrad.luau`, `Config.START`, pole `startHotov` a `nese` v profilu (starý profil začátek přeskočí). Rezerva zlata na první vejce neplatí pro hráče, který má vejce zdarma před sebou nebo v náručí (`Budovy`, `Farma`, `Data`, `Hud`).
- **Ověření (Play ve druhém Studiu ze sestaveného souboru, bez ukládání, čistý profil):** [[Testy#T10 První vejce a hrad|T10]]. Skutečná klávesa E vzala vejce, skutečné kliknutí v Build postavilo hrad, chůze k bráně vejce položila, Hatch! a Place vylíhly Puddlefina. Vejce zůstalo v rukou po respawnu. Bez passů: s vejcem v náručí šly koupit dva záhony a dvě sadby až na 10 zlatých. Při plné líhni zůstalo druhé vejce v rukou a po vylíhnutí se samo položilo. Bez chyb skriptů. `rojo build` prošel.
- **Oprava z Play:** hrad 12 × 12 zasahoval do rohů čtyř prostředních výběhů. Má teď půdorys 8 × 8 a je vyšší. Nápisy nad stojany se překrývaly, jsou dvouřádkové. Snímky `docs/Studio-start-eggs.jpg`, `Studio-start-carry.jpg`, `Studio-castle-ready.jpg`, `Studio-castle-top.jpg`.
- **Neověřeno:** dotyk, uložení profilu s vejcem v náručí (soubor bez ukládání), druhý hráč, postava R6.
- **Pozor:** v hlavním Studiu běžel Play autora na 0.26.0, proto zkouška proběhla ve druhém okně. Místo Element Isles v Robloxu má stále 0.26.0, dokud se nepřijme synchronizace Rojo.
- **Nová zadání autora během práce (zatím nezapracována):** habitaty podle živlu pro dva až tři mazlíčky s mincí nad plným habitatem, čapí hnízdo na hradě s vylepšeními za gemy a Robuxy, nepravidelný větší ostrov s hradem od začátku a volným umístěním staveb.
- **První další krok:** hrad od začátku s hnízdem a vylepšeními, potom habitaty a volná stavba.

## 19. 12. · 0.28.0 · Hrad od začátku, čapí hnízda a gemy (Claude, ~18:30)

**Zadání autora:** nahoře na hradě hnízdo „jako má čáp“, hnízda mají vylepšení na čas, hrad má vylepšení na více líhnutí naráz, platí se vzácnější měnou gemy a hlavně Robuxy. Hrad má na ostrově stát od začátku.

- **Co hráč uvidí:** hrad stojí uprostřed Farmlandu hned po příchodu. Na střední věži je velké hnízdo z větví se slámou, vejce leží v něm. Další hnízda sedí na dvou předních věžičkách. Kameny v okraji hnízda se rozsvěcí podle času, hotové vejce zlatě svítí. Vlevo nahoře je vedle zlata a jídla počet gemů. Nové okno **Castle** ukazuje tři hnízda (co se líhne, **Hatch!**, zamčená), vylepšení **More nests** a **Faster nests** a místo pro balíčky gemů.
- **Jakou volbu získal:** za gemy buď další hnízdo (10 a 30 gemů, nejvýš tři hnízda), nebo rychlejší líhnutí ve všech hnízdech (5, 15 a 40 gemů za 85 %, 70 % a 50 % času). Gemy jsou vzácné: 1 za každé poprvé poražené patro věže, 5 za bosse, 1 za první vylíhnutí nového druhu, 1 za celou uklizenou zónu. Čísla jsou pracovní návrh v `Config.HRAD` a `Config.GEMY`.
- **Kód:** `shared/Hrad.luau` (hnízda, `Hrad.postavit(povrch, jmeno, pocet, druhy)`, `Hrad.postup(model, n, druh, podil)`), `Tvorove.luau` (`pocetHnizd`, `datPrvniVejce`, zpráva `Vylepsit("hrad" | "hnizdo")`, bašta `Lihen2` zrušena), `Data.luau` (pole `hrad`, `hnizdo`, `gemy`, `nakupy`, `lihen3`, u vejce `cas`; `Data.hnizdo`, `Data.vajec`, `Data.pridatGemy`, `Data.ulozitHned`), nový `Nakupy.luau` (`ProcessReceipt` pro balíčky gemů), `Hud.luau` (počítadlo gemů, okno Castle, až tři hnízda v Shopu).
- **Staré profily:** `lihen` a `lihen2` zůstaly pod stejnými jmény, takže rozlíhnutá vejce se nikam nestěhují. `lihenStoji` je vždy true. Pass Second Hatchery se teď jmenuje **Extra Nest** a přidává jedno hnízdo navíc (strop tři). Vejce v hnízdě, na které hráč zrovna nemá nárok, zůstává vidět a jde vylíhnout.
- **Robuxy:** balíčky gemů mají v `Config.GEMY.BALICKY` id 0, takže se neprodávají a v okně nejsou vidět. Developer produkty musí vytvořit autor a doplnit jejich id. Připsání gemů za nákup proto **nebylo zkoušeno**, jen přečteno: gemy se připíší jednou podle ID nákupu a nákup se potvrdí až po uložení profilu.
- **Ověření (Play ve druhém Studiu ze sestaveného souboru, bez ukládání, bez passů):** [[Testy#T11 Hrad, hnízda a gemy|T11]]. Start bez chyb skriptů na 0.28.0. Nový hráč má hrad s jedním hnízdem, vejce ze stojanu donesl do hnízda i s neuklizenou zónou. Bez gemů server vylepšení odmítl. Se 100 gemy skutečná kliknutí v okně Castle koupila druhé hnízdo a dvě úrovně rychlosti (zbylo 70). Koupené vejce šlo do druhého hnízda s časem 11 s místo 15, třetí vejce server odmítl. Úklid zóny dal 1 gem, každý nový druh 1 gem. Neplatné hodnoty v profilu se opravily (`hrad` na 0, `hnizdo` na 3, záporné gemy na 0). `rojo build` prošel. Snímky `docs/Studio-castle-nests.jpg` a `Studio-castle-window.jpg`.
- **Oprava z Play:** vejce se pokládalo až 6,5 studu od středu, z úhlopříčky se k hradu tak blízko nedalo dojít. Dosah je teď 8,5.
- **Neověřeno:** nákup gemů za Robuxy, třetí hnízdo v Play, gemy za patro věže a bosse (jen čtení kódu), dotyk, uložení na testovacím účtu, dva klienti.
- **První další krok:** habitaty podle živlu s mincí nad plným habitatem, volné umístění staveb a nepravidelný větší ostrov.

## 19. 12. · 0.29.0 · Habitaty podle živlu, volná stavba, nepravidelný ostrov (Claude, 18:15 podle hodin PC)

- **Zadání autora:** domovy pro více mazlíčků podle živlu („zoo“), mince nad plným habitatem, základní ostrov nepravidelný a o něco větší, všechny stavby kromě hradu volně. Během práce doplnil: mazlíčci se v habitatu procházejí, habitat začíná se 2 místy, vylepšením má 3 a 4 a zvětší se, od začátku má jít dělat víc věcí a stavění má mít promyšlené okno.
- **Co hráč uvidí:** Farmland má zátoky a výběžky. V **Build** vybere habitat živlu nebo záhon, klepne na ostrov a vidí půdorys: zelený se vejde, červený ne a řádek nahoře řekne proč. Habitat má 12 × 12 studů a 2 místa, po vylepšení 16 × 16 a 3 místa, pak 20 × 20 a 4 místa. Když na místě nemá kam vyrůst, tlačítko to řekne a hráč ho nejdřív přesune. Mazlíčci se po habitatu procházejí a nevrážejí do sebe. Každý habitat má pokladnu, nad plnou svítí mince a kliknutí na ni vybere jen ten habitat. Tlačítko Collect vybere všechny.
- **Volba hráče:** kam co postaví, který habitat vylepší a které mazlíčky dá k sobě. Kříženec smí do habitatu kteréhokoli ze svých živlů.
- **Víc věcí od začátku:** nepořádek už neblokuje celou zónu, jen místo, kde leží. Nový hráč může hned postavit první habitat i první záhon (obojí zdarma), vzít vejce a uklízet v libovolném pořadí.
- **Okno stavby:** označená stavba má kartu se jménem, hvězdami úrovně, počtem mazlíčků, výdělkem za minutu a plnící se pokladnou. Pod ní jsou Move, Upgrade a tlačítko pro přestěhování každého mazlíčka.
- **Kód:** nové `shared/Obrys.luau` (tvar ostrova), `shared/Stavby.luau` (pravidla umístění, velikost a kapacita podle úrovně, `Stavby.lze`), `client/Controllers/Prochazka.luau` (procházení, jen na klientovi). Přepsané `client/Stavba.luau` a `server/Systems/Budovy.luau` (zprávy `Postavit`, `Presunout`, `Habitat`; zpráva `Budova` zrušena). `Tvorove.luau` počítá výdělek po habitatech, staví složky `Habitat_<id>` a mince, nová zpráva `Presadit`. `Studs.obrys` skládá libovolný tvar z pruhů. Čísla jsou pracovní návrh v `Config.HABITATY`.
- **Staré profily:** pole `pozemky` a `zahonu` se při načtení převedou. Z každého výběhu je habitat první úrovně na stejném místě se živlem svého mazlíčka, prázdný výběh dostane živel vejce, které čeká v hnízdě. Záhony zůstanou na starých místech. Volné zlato `nasbirano` zůstává a vybere se s prvním Collect.
- **Ověření (Play ve druhém Studiu ze sestaveného souboru, bez ukládání, bez passů, jeden klient na PC):** [[Testy#T12 Habitaty a volná stavba|T12]]. Start bez chyb skriptů na 0.29.0. Nový hráč s neuklizenou zónou postavil skutečnými kliky Fire Habitat a záhon, oba zdarma. Půdorys přes nepořádek a u břehu byl červený s důvodem. Server odmítl 9 neplatných žádostí o stavbu (břeh, cesta, nekoupená zóna, překryv, neznámý živel a typ, necelé číslo, zamčený ostrov, NaN), zlato se nezměnilo. Vylepšení kliknutím: 5000 → 4100 zlata, kapacita 3 → 4, habitat viditelně větší. Vylepšení na místě u břehu server odmítl. Přesun kliknutím prošel. Čtvrté vejce se vylíhlo do habitatu přes Castle → Hatch → Place. Ohnivé vejce při plném ohnivém habitatu nešlo koupit, vodní ano. Přesazení do cizího živlu a do plného habitatu server odmítl, do volného vodního prošlo. Collect vybral 130 → 730, klik na minci vybral jen svůj habitat. Polohy mazlíčků se během 10 s měnily a zůstaly uvnitř výběhu. Starý profil se třemi výběhy a dvěma záhony se převedl na tři habitaty a dva záhony na původních místech. `rojo build` prošel. Snímky `docs/Studio-habitats.jpg` a `Studio-habitat-card.jpg`.
- **Změněno po posledním Play, ověřeno jen sestavením:** pruh u břehu, kde se nestaví, je 6 studů místo 8.
- **Neověřeno:** dotyk (klepnutí na ostrov a na minci), dva klienti (host nesmí stavět ani vybírat na cizím ostrově, čtením kódu zprávy pracují jen s profilem odesílatele), uložení na testovacím účtu, habitaty na druhém a třetím ostrově v Play, pozdrav u plotu spolu s procházením.
- **K rozhodnutí autora:** ve hře jsou živly Fire, Water, Earth a Air, v zadání zaznělo „tráva“. Zůstal Air, přejmenování na Grass je malá změna. Pokladna habitatu (20, 60 a 240 minut výdělku podle úrovně) nahradila společný osmihodinový strop, tempo je potřeba přepočítat. Ceny habitatů a vylepšení potvrdit.
- **První další krok:** zkouška na telefonu (klepnutí na ostrov při stavbě) a dva klienti podle T3 a T12.
