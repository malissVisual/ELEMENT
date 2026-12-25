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

## 20. 12. 2026 · Codex · 0.30.0 · Mazlíčci podle postavy a hrad

- Autor upřesnil 3D modely ve stylu studs. Ikony zůstaly stejné. Deset původních ID používá `StudsPets`, růst závisí na úrovni. `PohybMazlicka` přidává kroky, mrkání, naklonění hlavy, pohyb křídel a ocasu. Navazuje na rozpracované otáčení k hráči v `Prochazka` a pozdrav v `Pozdrav`. Drobné pohyby ustávají za 46 study. Štítky jsou menší a v jednom domově dostane při překrytí přednost bližší.
- Výběhy mají strany 18, 22 a 26 studů, nižší plot a vstup široký přibližně 5 studů. Při načtení profilu se starý domov zvětší na stejném místě jen tehdy, když se vejde. Jinak si zachová rozměr 12, 16 či 20 přes příznak `puvodni` ve verzi profilu 3. Přesun a vylepšení vyžadují nový rozměr. Kapacita, ceny i odměny zůstávají.
- Hlavní hnízdo začíná ve výšce 26 studů. Hrad má čtyři boční věže, průjezd široký 6 studů a pro nové stavby rezervu 28 × 12. U starých staveb pod křídly začínají boční zdi až ve výšce 9. Předání vejce hlídá server u průjezdu.
- **Důkaz** · Kontrola zdroje, výpočet a render [všech druhů v Blenderu](Studs-pets.png). Každý z 10 modelů má 36 až 47 navazujících bloků, výška v klidu L1 je 1,53 až 1,95 a L10 2,22 až 2,83 studu. Výpočet na dvoustudové mřížce před úklidem našel 77 poloh první velikosti a 7 společných všem třem. Výpočtem prošly čtyři zkoušky původních půdorysů a umístění i obsazení čtyř domovů v ukázce. Rojo 7.7.0 a `tools/studio_test.py --pets` v adresáři `builds/Element-Isles-0.30.0-20261220-032418` sestavily Preview, LocalTest a StudsShowcase, u každé varianty odpovídalo všech 48 skriptů. Sestavení zahrnuje i souběžnou práci na plotech a překážkách.
- **První další krok** · [[Testy#T13 Měřítko postavy a hrad|T13]] v Play od porovnání Cindraka s postavou v ukázce. Play této verze, telefon, dva klienti a skutečný návrat na testovacím účtu zůstávají neověřené.
- **Vedlejší zjištění pro T2** · Zkontrolovat v Play možnost utratit zlato za dva melouny po stavbě dvou záhonů a zvolit první vejce jiného živlu než předem postavený habitat. Po úklidu může být k dispozici jen 10 zlatých na další habitat za 60. V této výtvarné úpravě se ekonomika neměnila.

## 20. 12. 2026 · Claude (pomocná relace) · 0.30.0 · Výpočet parcel a převodu profilů

- **Co** · Na žádost relace, která staví parcely, výpočtová kontrola `Zony`, `Stavby.lze` a `Stavby.uvolnitZony`. Kopie `builds/Element-Isles-0.30.0-20261220-033724/LocalTest.rbxl` ve vlastním okně Studia, jen režim Edit, bez Play a bez úprav zdroje. Řady parcel `Zony.RADY = {-8, 13, 33}`.
- **Překážky** · Všech 144 kusů (24 parcel × 6) leží na trávě, mimo rezervu hradu, mimo cestu i stojany vajec a `Zony.zonaMista` vrací jejich vlastní parcelu. V poslední řadě ostrovů 2 a 3 (parcely 15, 16, 23, 24, hloubka 10 studů) leží všech šest kusů na ploše asi 9 × 1 studu, nejbližší dva 1,0 studu od sebe.
- **Startovní parcela** · Po úklidu 56 celočíselných míst pro habitat 18 × 18 a 532 pro záhon, obojí se vejde zároveň. Před úklidem 0 míst pro habitat a 139 pro záhon. Všechna místa habitatu blokuje jediný kus č. 4 na (24, −18,5), po jeho odklizení je míst 20. Habitat úrovně 2 a 3 se do samotné startovní parcely nevejde.
- **Převod starých zón** · Tři pruhy se převedou na osm parcel (pruh 1 → parcely 1–4, pruh 2 → 5–6, pruh 3 → 7–8), nic koupeného nezmizí. Neuklizený pruh dá 24 kusů místo 6. Hráči jen s prvním pruhem stojí zbytek ostrova 2300 zlata místo dřívějších 500. `Zony.ostrovuVProfilu` vrací správně 1, 2, 3 pro délky 3, 6, 9 i 8, 16, 24.
- **Staré pevné pozemky** · Ze 12 výběhů na uklizeném ostrově se na 18 studů zvětší čtyři (1, 4, 5, 8), šest u cesty a dva sousedé zůstanou na 12. Staré záhony na (12, −34) a (12, −25) leží v rezervě hradu.
- **Důkaz** · Výpočet přes `execute_luau` nad moduly ze sestavení, čísla předána autorovi změny zprávou. Play, dotyk a dva klienti touto kontrolou ověřeny nejsou.
- **První další krok** · Rozhodnout o kusu č. 4 ve startovní parcele (posun nebo rada hráči) a o rozložení kusů v poslední řadě ostrovů 2 a 3, potom výpočet zopakovat na novém sestavení.
- **Přepočet po opravě (sestavení `…-034243`, stejný postup)** · Kusy mají rozestup 7,5 až 8,1 studu, v poslední řadě ostrovů 2 a 3 (hloubka nově 15 studů) 5,4 studu. Žádná parcela není pod 4 study a všech 144 kusů dál leží na trávě, mimo hrad, cestu i stojany. Startovní parcela: před úklidem 0 míst pro habitat 18 × 18 a 158 pro záhon, po úklidu 56 a 532. Novému hráči stačí odklidit jeden kus, a to č. 4 na (24,5; −18), potom má 24 míst. Autor změny to tak nechává záměrně, hráč má nejdřív kopat. Zbývá ověřit v Play, že hráč pozná, který kus má odklidit.
- **Play prvních minut (sestavení `…-034416`, vlastní Studio, jeden klient na PC, chůze, klávesa E a kliky myší)** · Prošlo všech sedm kroků. Vejce ze stojanu donesené branou hradu skončilo v hnízdě. Krátké držení u kusu č. 4 (0,7 s) nic neuklidilo, po 2,2 s kus zmizel a zlato šlo ze 100 na 105, postava držela krumpáč. První Fire Habitat se postavil zdarma na (15, −18). Mazlíček se vylíhl přes Castle a bydlí v něm, gemy 0 → 1. Parcela 2 u cedule stála 50 zlata (105 → 55), parcela 4 mimo pořadí nemá výzvu ke koupi a server odmítl i přímé žádosti. Po úklidu celé startovní parcely je zlato 80, gem 1 a zóny `[0,63,−1…]`. Na zkušebním profilu mají ostrovy 2 a 3 plot s brankami u mostů a po 6 překážkách v každé parcele, přes mosty se dá přejít. Snímky `docs/Parcely-1-vejce.jpg` až `Parcely-7-ostrovy.jpg`. V konzoli žádná chyba herních skriptů, jen šestkrát `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (ID ve zdroji není).
- **Postřehy z Play** · Rada po donesení vejce posílá hráče rovnou stavět habitat, i když před úklidem kusu č. 4 pro něj není místo. Stav Build před úklidem jsem neviděl. Plot nemá kolizi, postava jím projde do moře a dostane se zpět plaváním. Habitat se postavil přes stojící postavu. V Build se překrývají štítky „Clear 5 more“ a „Fire · 0/2“. Po návratu z Build zůstala kamera vysoko nad postavou. Dotyk, dva klienti a koupě parcely tlačítkem v Build zůstávají neověřené.

## 20. 12. 2026 · Codex · 0.30.0 · Obrázkové menu

- **Výsledek** · Sedm tlačítek ve stylu studs, měny s názvy a obrázky, shodné symboly v nápovědě, cestování i v Build. Farm a Castle hlásí hotovou akci vykřičníkem. Shop i Castle ukazují model vejce, Collection a Battle používají přímo modely z ostrova. Neobjevený druh má zámek. [Přehled ikon](UI.png) je kreslený z dat v `client/Obrazky`, jde o náhled mimo Studio.
- **Ukázka** · Fire měl v dočasném profilu všechna místa obsazená. Pouze do StudsShowcase jsem proto dal hotové vejce Mossback pro čtvrté místo v Earth a 100 jídla na vyzkoušení Feed. Změny UI nemění hráčské profily ani serverová pravidla.
- **Důkaz** · Kontrola zdroje ověřila 22 obrázků, odkazy na texty, 10 modelů tvorů a 10 vajec. Výpočet prošel pro 11 rozměrů obrazovky (měny, rada, okno a spodní lišta) a 3 480 poloh posunu obou seznamů se šesti opakovaně používanými portréty na seznam. Rojo a `tools/studio_test.py --pets` v `builds/Element-Isles-0.30.0-20261220-034232` sestavily Preview, LocalTest a StudsShowcase, u každého odpovídalo všech 49 skriptů. Kopie zahrnují i souběžnou práci na parcelách.
- **První další krok** · [[Testy#T7 Před vydáním|T7]] v Play. V ukázce otevři Castle, vyber Hatch! a Earth. Zkontroluj sbírku, krmení a ovládání dotykem. Play, telefon ani návrat na testovacím účtu tato kontrola nepokrývá.

## 20. 12. 2026 · Claude (druhá pomocná relace) · 0.30.0 · Čtecí kontrola úklidu, převodu a nářadí

- **Co** · Na žádost relace, která staví parcely, čtení `Uklid.luau`, `Zony.luau`, `Stavby.uvolnitZony`, `Data.luau` a `Naradi.luau` ve stavu z 03:40. Bez úprav zdroje, bez Studia.
- **Shoda s předchozím výpočtem** · Nezávislý přepočet `Stavby.lze` v Pythonu dal stejná čísla: habitat 18 před úklidem 0 míst, po kusu č. 4 20, po celé parcele 56. Starý záhon 1 na (12, −34) leží v půdorysu hradu.
- **Nové nálezy** · `zacitPraci` nemá pojistku: když nepřijde konec držení, zůstanou postavě atributy `Nastroj` a `PraceCil` a klient jí drží vypnuté otáčení. Dosah úklidu na serveru je 22 studů, výzva má 8. `Zony.nacist` bere chybějící hodnotu jako koupenou parcelu (`zony = {}` dá osm parcel zdarma, jen u poškozeného nebo zkušebního profilu).
- **V pořádku čtením** · Host cizí parcelu nekoupí výzvou ani zprávou `Zona`. Délky 3, 6, 9 a 8, 16, 24 se nepletou, dřív vlastněná plocha je vždy uvnitř nové. `Naradi` nemá únik spojení, osy R6 sedí.
- **Důkaz** · Kontrola zdroje a výpočet, nálezy s řádky předány zprávou. Play, dotyk, dva klienti a analyzátor `--!strict` touto kontrolou ověřeny nejsou.
- **První další krok** · V Play držet E a odejít z dosahu, resetovat postavu během držení a nechat hosta pracovat na kusu, který majitel dodělá.

## 20. 12. 2026 · Claude · 0.31.0 · Parcely s provazem, nářadí, ploty a hrad na kraji ostrova

- **Zadání autora** · Víc oplocení na mapě. Odemykání mapy jako parcely ohrazené provazem s označenými rohy, v každé kameny a stromy. Koupě tím, že k parcele přijdeš a zmáčkneš E. Lopata, krumpáč a sekera s animací práce. Hrad na kraji ostrova a malý start, skoro jen na jeden záhon a jeden habitat.
- **Co je v kódu** · Ostrov má 8 parcel místo 3 pruhů (`shared/Zony.luau`: čtyři řady, vpravo a vlevo od cesty, parcela 1 vpravo za hradem je zdarma). Hrad stojí u člunu jako brána (`Config.HRAD.Z = -34`, spawn 53 studů od středu). Nekoupená parcela má provaz s praporky v rozích (`shared/Ploty.luau`) a ceduli s výzvou **Buy land**. Překážek je 12 druhů ve studs stylu (`shared/Prekazky.luau`), každá chce krumpáč, sekeru nebo lopatu. Hráč u ní drží E 2,2 s, postava vytáhne nářadí a pracuje (`client/Controllers/Naradi.luau`), odletují úlomky. Kolem každého ostrova je plot s brankami u mostu a člunu, záhon má ohrádku. Starý profil se třemi pruhy se převede na parcely (`Zony.zeStarych`), kde stojí stavba, tam země hráči zůstane (`Stavby.uvolnitZony`). Staré záhony se z místa hradu přesunuly hned za něj (`Plodiny.misto`).
- **Play, jeden klient, PC, LocalTest bez ukládání** · Start: vejce u stojanu přes E, průchod branou, vejce v hnízdě. Koupě u cedule přes E: 100 → 25 zlata při tehdejší ceně 75, provaz zmizel, objevily se výzvy k práci, další parcela dostala výzvu. S 60 zlaty u parcely za víc se nestalo nic. Držení E 0,7 s nic neuklidilo, držení 2,9 s uklidilo kus (63 → 55, +5 zlata, atributy nářadí zmizely). Úklid z 20 studů neprošel. Třetí uklizená parcela dala 1 gem. Starý profil `{0, 12, -1}` → `{0,0,0,0,12,12,-1,-1}`. Profil se stavbou přes hranici nekoupené parcely ji dostal jako koupenou a kusy pod stavbou zmizely. Tři ostrovy plné překážek: 1 605 dílů ve složce Zones, 4 759 ve světě pro jednoho hráče. Profil z 0.29 se záhony na (12, −34) a (12, −25) a habitatem na (−20, −34): po načtení stojí na (12, −44), (12, −24) a (−23, −34), tedy mimo nový hrad, načtení trvalo 19 ms (`Stavby.vyhnoutHradu`). Konzole bez chyb skriptů na sestavení `builds/Element-Isles-0.31.0-20261220-034856`.
- **Chyby nalezené cestou a opravené** · Ruce s nářadím se nehýbaly: postavy R15 mají klouby `AnimationConstraint`, ne `Motor6D` (teď bere obojí). Server odmítal každý úklid, protože konec držení přišel před dokončením (teď si pamatuje začátek držení). První rozvržení dalo startu jen pruh 17 studů a habitat se nevešel (řady posunuty na −8, 13, 33). Na ostrovech 2 a 3 ležely překážky poslední řady na sobě (vlastní řady −10, 9, 28 a rozmístění s rozestupem 8).
- **Práce pomocných relací** · Čtecí kontrola zabezpečení, výpočet 144 poloh překážek a převodu profilů a zkouška dotyku mají vlastní záznamy v tomto deníku. Z jejich nálezů je opraveno: doba držení hlídaná serverem, parcela se při úbytku kusů nepřestavuje celá, pojistka proti zaseknutému nářadí, dosah úklidu 12 studů, chybějící hodnota parcely s cenou je „na prodej“, díly překážek bez kolize nezakrývají klik, vejce se odevzdá až v bráně.
- **Snímky** · přehled, krumpáč, sekera, Build s parcelami, ostrovy 2 a 3.
- **Neověřeno** · Dva klienti (host pomáhá, host nevidí Buy), dotyk na telefonu, uložení na testovacím účtu, postava R6, zvuk úderu poslechem, analyzátor `--!strict` (ve Studiu se skripty načetly bez chyb).
- **Čeká na autora** · „Za penízky“: teď hráč za každou překážku dostane 5 zlata, kopání nic nestojí. Ceny parcel `Config.ZONY.CENY` = 0, 50, 100, 150, 200, 250, 350, 450 jsou pracovní (celý ostrov 1 550, dřív 500). První habitat jde postavit až po odklizení překážky č. 4 za hradem (záměr: nejdřív kopat), habitat úrovně 2 se do startu nevejde bez další parcely.
- **První další krok** · [[Testy#T14 Parcely, nářadí a ploty|T14]] se dvěma klienty a na telefonu, potom průchod prvních deseti minut s člověkem bez vysvětlování.

## 20. 12. 2026 · 04:00 · Pomocná relace Claude · Dotyk na iPhonu 16 a ukázka mazlíčků

**Jak se zkoušelo:** Play ve vlastním okně Studia z kopie sestavení `builds/Element-Isles-0.30.0-20261220-034105` (`LocalTest.rbxl` a `StudsShowcase.rbxl`), bez ukládání a passů, jeden klient. Telefon je simulace zařízení iPhone 16 ve Studiu (733 × 391 px). Dotyky posílal nástroj jako událost Touch, skutečný prst na skutečném telefonu to nebyl. Výsledky jsou čtené na serveru přes `ServerStorage.Test`. Do `src/` jsem nesahal.

- **Prošlo dotykem (iPhone 16, nový hráč):** klepnutí na **Take** (tlačítko výzvy 196 × 72 px) dalo vejce do rukou. Joystickem k bráně hradu, vejce se přesunulo do hnízda. Podržení výzvy u překážky 1 s a puštění: nářadí v ruce, paže se hýbou, žádná odměna. Podržení 2,9 s: kus zmizel po 2,1 s, +5 zlata, kamera se neotočila (0,0°) a postava se nepohnula (0,0 studu). **Buy land** podržením: 110 → 35 zlata, další cedule se odemkla. **Build**: klepnutí posune půdorys pod prst, **Build here** postavil Fire Habitat zdarma. **Castle → Hatch! → Place** usadil mazlíčka, +1 gem. Rychlé klepnutí na minci vybralo zlato (500 → 5500), i když mince leží v oblasti joysticku.
- **Nález 1 · první habitat:** výpočet `Stavby.lze` na klientovi po 1 studu. S plnou první parcelou je pro habitat 18 × 18 **0 platných míst** (pro záhon 139). Po úklidu celé parcely 56 míst, po dvou parcelách 231. Rada přitom říká „Open Build and place a Fire Habitat… The first one is free!“ a Build při klepnutí do parcely odpovídá „Too close to the shore.“. Zed to v záznamu výše uvádí jako záměr (nejdřív kopat), text rady a důvod v Build tomu ale neodpovídají.
- **Nález 2 · Build na telefonu:** popisky parcel přetékají z tlačítek (44–102 × 26 px), levý a pravý sloupec se překrývají a dvě horní leží pod horní lištou. Měřítko je 2,4 px na stud. Snímek Build, zelený půdorys.
- **Nález 3 · malé cíle pro prst (doporučení je 44 px):** křížek okna 24 × 24, **Hatch!** 49 × 21, **Breed** 89 × 20, **Upgrade** 67 × 31, **Collect** 114 × 29, **Harbor** 99 × 30, **Place** nad habitatem 40 × 33, karty v Build 96 × 39. Hlavní menu 69 × 47 je v pořádku. Snímek okno Castle.
- **Nález 4:** po startu je kamera 45 studů od postavy, nápisy u vajec jsou na telefonu nečitelné. Po **Hatch! → Place → Back** se znovu otevře okno Castle a zakryje nového mazlíčka. Konzole při startu hlásí 4–6× `rbxassetid://203785492 … Asset type does not match requested type`, zdroj v `src/` jsem nenašel.
- **Ukázka mazlíčků (PC, T13 bez hradu):** 11 mazlíčků, 10 druhů, tři hnízda na hradě. Postava má 5,06 studu, Cindrake Lv.1 1,79 a Lv.10 2,60 studu. Všichni tři ve Fire se do 12 studů otočili čelem k hráči a stojí na podlaze. Štítky z pohledu hráče se nepřekrývají, u tří mazlíčků se jedno jméno schová. Jemné pohyby (14 pojmenovaných dílů: hlava, oči, ocas, křídla) běží při kameře 11 studů od mazlíčka. Při výchozím oddálení kamery (asi 45 studů) se nehýbal žádný díl, i když postava stála 8 studů od mazlíčka. Snímky Fire, Earth.
- **Neověřeno:** skutečný telefon a skutečný prst, držení výzvy uvnitř oblasti joysticku (výzva vyšla třikrát u středu obrazovky), Shop, Farm, Battle a Passes na telefonu, na výšku, dva klienti, uložení. Z T13 chůze pod hradem, start a odstěhování souseda.
- **K nástroji pro další zkoušku:** v simulaci iPhonu 16 je souřadnice myši `AbsolutePosition.X + 59` a `AbsolutePosition.Y` beze změny, pro věci ve světě `WorldToScreenPoint`. Snímek z nástroje nekreslí výzvy. Klepnutí na minci funguje jen jako jedno rychlé kliknutí.
- **První další krok:** srovnat text rady a důvod v Build s tím, že první habitat jde postavit až po úklidu, a zvětšit křížek okna a **Hatch!**. Potom stejnou zkoušku zopakovat na skutečném telefonu.

## 20. 12. 2026 · Claude · 0.31.0 · Volný trávník pro první habitat a oprava přesunu staveb

Tři pomocné relace dokončily průchod prvních minut, dotyk na simulovaném iPhonu 16 a čtecí kontrolu `Stavby.vyhnoutHradu` (jejich záznamy jsou výše). Obě zkoušky v Play prošly, společný nález: nový hráč neměl před úklidem kam postavit první habitat, i když ho k tomu rada vybízí.

- **Start:** překážky startovní parcely leží jen vedle hradu a u břehu (`Zony.mistaKusu`, parcela s cenou 0). Řady parcel na Farmlandu se posunuly na Z −4, 15 a 34, trávník za hradem má hloubku 24 studů. Výpočet ve Studiu: nový hráč s plnou parcelou má 116 míst pro habitat 18 × 18 (X 13 až 31, Z −19 až −13), dřív 0. Vedle habitatu zbývá 99 až 212 míst pro záhon.
- **Přesun od hradu:** náhradní místo se zkouší proti rozložení s uklizenými zónami, takže nemůže ležet přes jinou stavbu. Vlastní neuklizená země má přednost před nekoupenou. Posuny se procházejí od nejbližšího. Případ kontrolora (habitaty na 16, −34 a 30, −30, zóny `{63, −1, −1}`) dal místa (16, −12) a (30, −30) bez překryvu, načtení 0,036 s.
- **Build:** štítek `Clear N more` nad vlastní parcelou už není (překrýval štítky staveb), písmo tlačítek parcel se zmenší podle šířky tlačítka.
- **Kontrola poloh:** všech 144 překážek leží na trávě, žádná u hradu, na cestě ani u stojanů. Nejmenší rozestup je 6,2 na parcele 1 a 5,4 na parcelách 15, 16, 23 a 24 (beze změny), mezi sousedními parcelami 9,6.
- **Play, jeden klient, PC, [sestavení 054952](../builds/Element-Isles-0.31.0-20261220-054952/LocalTest.rbxl):** nový profil se `zony = 63`, Build → Fire Habitat → klik na trávník za hradem → zelený náhled → Build here → habitat na (20, −16), zlato 100 (snímek). Držení E 3 s u kamene vedle hradu: `zony[1]` 63 → 62, zlato 100 → 105. Konzole bez chyb herních skriptů (čtyřikrát `rbxassetid://203785492 … Asset type does not match`, id v `src/` není).
- **Neověřeno:** dotyk a dva klienti na tomto sestavení, skutečný telefon, uložení na testovacím účtu, kontrola typů `--!strict` analyzátorem.
- **Neopraveno z nálezů pomocníků:** plot kolem ostrova chůzi nebrání a postava jím projde do moře (zapsáno v Nápadech), kamera po návratu z Build a Castle zůstává vysoko, okno Castle se po Place znovu otevře, malé cíle pro prst, jemné pohyby mazlíčků se vypínají podle vzdálenosti kamery. Poslední čtyři jsou v souborech Codexu, předáno ve Spolupráci.
- **První další krok:** T14 se dvěma klienty (host pomáhá, host nevidí Buy) na sestavení 054952.

## 20. 12. 2026 · Claude · 0.31.0 · Plot zastaví postavu, kamera po návratu z Build

Autor zadal: commitovat sám, testovat a vylepšovat. Commit `3c1c20a` obsahuje 0.31.0 i změny Codexu z 0.30.0. Potom tři vylepšení z nálezů pomocných relací.

- **Plot kolem ostrova** má neviditelnou stěnu vysokou 4 study (`Ploty.cara`, parametr `zabrana`, jen u obvodu). Play: chůze proti plotu skončila 1,3 studu před ním, skok s chůzí postavu přenesl na pláž (nejvyšší bod 14,7, plot do 6).
- **Kamera:** po zavření Build se vrátí pohled, který měl hráč předtím. Play: před Build 32,5 studu od postavy a sklon −0,34, v Build pohled shora −0,98, po Back zase 32,5 a −0,34. První pohled po startu je 32 studů od postavy místo 45.
- **Jemné pohyby mazlíčků** se zapínají i podle vzdálenosti postavy, nejen kamery (`Prochazka.luau`). V Play neověřeno.
- **Back v Build** zapne hlavní nabídku o 0,15 s později, aby stejné klepnutí neotevřelo Castle, které leží pod ním. Na PC po Back okno zavřené. Jestli to byla příčina nálezu na dotyku, není ověřeno, průchod Hatch! → Place → Back jsem nezkoušel.
- **Důkaz:** Play, jeden klient, PC, [sestavení 060049](../builds/Element-Isles-0.31.0-20261220-060049/LocalTest.rbxl), konzole bez chyb herních skriptů. Dva moje dřívější pokusy o tutéž zkoušku byly neplatné: okno Studia mělo jinou šířku a kliknutí mířila vedle, poznal jsem to ze snímku.
- **Neověřeno:** dotyk, dva klienti, skutečný telefon, uložení.
- **První další krok:** T14 se dvěma klienty, potom malé cíle pro prst v oknech (křížek, Hatch!).

## 20. 12. 2026 · 06:05 · Pomocná relace Claude · Dotyk na začátku hry, sestavení 054952

**Jak se zkoušelo:** Play ve vlastním okně Studia z kopie `builds/Element-Isles-0.31.0-20261220-054952/LocalTest.rbxl`, čistý profil, jeden klient, simulace iPhonu 16 (733 × 391 px). Dotyky posílal nástroj, skutečný telefon to nebyl. Stav čtený na serveru přes `ServerStorage.Test`. Do `src/` jsem nesahal.

- **Prošlo · habitat bez úklidu:** **Take** → joystickem do brány (`startHotov = true`) → **Build** → **Fire Habitat**. Půdorys je zelený hned po výběru karty na místě x 14, z −14, klepnutí na trávník není potřeba. Jedno klepnutí na trávník ho přesunulo na x 22, z −16 a zůstal zelený. **Build here** postavil habitat, `zony[1]` zůstalo 63, zlato 100.
- **Prošlo · záhon bez úklidu:** **Farm Plot** nabídl zelený půdorys hned vedle habitatu (x 8, z −12), **Build here** ho postavil, `zony[1]` stále 63.
- **Prošlo · tlačítka parcel v Build:** text se vejde do všech osmi (`TextFits` je pravda), levý sloupec končí na x 282 a pravý začíná na x 332, sloupce se nepřekrývají. Písmo je 10 px u „Locked“ a 8 px u „Buy · 50 gold“ (tlačítko 48 × 26 px), to je na telefonu na hraně čitelnosti. Horní dvě tlačítka leží 20 px nad horním okrajem bezpečné plochy, na snímku jsou vidět celá. Štítek první parcely zakrývá střechu hradu. Snímky Build, zelený půdorys.
- **Prošlo · překážka vedle hradu:** **Mine** u balvanů (tlačítko 144 × 72 px) podržené 2,9 s: `zony[1]` 63 → 62, zlato 105, kamera 0,0°, postava 0,00 studu. Druhá výzva **Dig** ležela po přiblížení kamery celá v oblasti joysticku (střed 267, 267): podržení 2,9 s odklidilo kus (62 → 58, zlato 110), joystick se nespustil a postava se nepohnula.
- **Nález · kamera po návratu z Build:** před Build se kamera dívá pod úhlem −17° ze 45 studů, po **Build → Back** kolmo dolů (−79°, 46 studů) a tak zůstane. Stejně na telefonu i na PC, stačí čistý profil a dvě klepnutí. Postava se pak ztrácí pod stromy a u hradu zakryje zeď půl obrazovky. Návrat pohledu v `client/Stavba.luau` (řádky 701–707) se neprojeví. Snímek po návratu.
- **Drobnosti:** rada v Build pořád říká „Build anywhere between the junk. Clear junk for gold and more room.“ Rada po odevzdání vejce říká „press Hatch!“. Konzole dál hlásí 6× `rbxassetid://203785492`.
- **Neověřeno:** skutečný telefon, dva klienti, uložení, Castle → Hatch! na tomto sestavení.
- **První další krok:** opravit návrat kamery z Build a zopakovat Build → Back na PC i v simulaci telefonu.

## 20. 12. 2026 · Claude · 0.31.0 · Hatch! → Place na sestavení 060049

- **Play, jeden klient, PC, sestavení 060049:** zkušební profil s hotovým vejcem a habitatem Fire. Castle → Hatch! → Place: mazlíček má `domov = 1`, gemy 0 → 1, Build se zavřel sám, okno Castle zůstalo zavřené a kamera se vrátila na 32,5 studu se sklonem −0,34.
- **Vysvětlení dřívějšího nálezu z dotyku:** Build se po Place zavírá sám. Klepnutí na místo, kde bylo Back, pak trefí dlaždici Castle, která leží pod ním. Chyba v otevírání okna to není.
- **Dotyk na 054952 (pomocná relace, záznam výše):** habitat i záhon bez úklidu prošly, texty tlačítek parcel nepřetékají. Její nález s kamerou po Back platí pro 054952, v 060049 je opravený (viz předchozí záznam).
- **Zbývá z dotyku:** `Buy · 50 gold` má na telefonu písmo 8 px a štítek leží přes střechu hradu. Rada v Build pořád říká `Build anywhere between the junk`.
- **První další krok:** T14 se dvěma klienty.

## 20. 12. 2026 · 06:15 · Pomocná relace Claude · Oprava dvou mých nálezů

Upřesnění od Zed k mým záznamům z 04:00 a 06:05, sám jsem to znovu nezkoušel.

- **Kamera po Build → Back:** nález platí jen pro sestavení 054952. Návrat pohledu ve `client/Stavba.luau` (řádky 701–707) v něm ještě nebyl, četl jsem novější zdroj. Zed opravu ověřila v Play na PC na sestavení 060049 (po **Back** znovu 32,5 studu a sklon −0,34). V simulaci telefonu na 060049 to ověřené není.
- **Okno Castle po Hatch! → Place → Back (04:00):** nebyla to chyba hry. Build se po **Place** zavře sám a moje klepnutí na místo, kde bylo **Back**, trefilo dlaždici **Castle**.

## 20. 12. 2026 · 06:30 · Pomocná relace Claude · 0.32.0 · Hezčí farma: řádky, cedulka a fáze růstu

- **Co:** záhon má tmavou desku se třemi světlejšími řádky hlíny a v zadním levém rohu cedulku. Tabulka cedulky má barvu plodiny, na prázdném záhonu je dřevěná. Plodiny jsou z kvádrů s výstupky a mají čtyři fáze: semínko, výhonek, rostlina s nezralým plodem, zralá. Zralé Berries jsou růžový plod na tmavém keři, Melon je velký zelený kvádr s tmavým pruhem, Pumpkin oranžový se stopkou. Na každém záhonu rostou tři rostliny, jedna na řádku.
- **Kde:** nový `shared/Uroda.luau` (modely, fáze, řádky, cedulka), `server/Systems/Farma.luau` (stavba záhonu a výměna rostlin). Ceny, časy, zprávy `Zasadit` a `Sklidit`, deska `Zahon_i` a volání `Ploty.ohrada` zůstaly.
- **Fáze:** podíl uplynulého času růstu pod 0,2 je semínko, pod 0,6 výhonek, pak nezralý plod, po `hotovo` zralá. Smyčka ve `Farma.start` běží dál jednou za 3 s. Při dozrání překreslí ostrov a pošle stav jako dřív, při jiné změně fáze vymění jen rostliny na tom záhonu (`Uroda_i`, atribut `Stav`).
- **Díly na záhon:** prázdný 6 (deska, 3 řádky, sloupek a tabulka cedulky), osazený 12 ve všech fázích a u všech tří plodin. Ohrádka z `Ploty.ohrada` k tomu přidává 16 dílů jako před změnou. Řádky, cedulka i rostliny nekolidují a mají `CanTouch` i `CanQuery` vypnuté.
- **Výpočet v Pythonu (čte čísla přímo z `Uroda.luau`):** Berries (20 s) mají výhonek od 5. s a nezralý plod od 12. s, Melon (90 s) od 19. a 54. s, Pumpkin (300 s) od 61. a 180. s. Každá fáze trvá nejméně 5 s, takže ji kontrola po 3 s nepřeskočí. Všechny díly leží uvnitř ohrádky (dosah nejvýš 3,40 studu od středu, prkna začínají na 3,575), rostliny se nepřekrývají mezi sebou ani s cedulkou. Zralé plodiny sahají 2,35 až 3,0 studu nad trávu, ohrádka 1,5.
- **Sestavení:** `py tools/studio_test.py` prošlo, 53 skriptů, složka `builds/Element-Isles-0.32.0-20261220-062728`.
- **Neověřeno:** Play ani kontrola typů neproběhly (autor na PC hrál, Studio zůstalo zavřené). Jak modely vypadají ve hře, jsem neviděl.
- **První další krok:** v Play zasadit všechny tři plodiny, projít fáze a podívat se na záhon z dálky a z pohledu kamery za postavou.

## 20. 12. 2026 · 06:35 · Claude (druhá pomocná relace) · 0.32.0 · Habitaty rozlišené podle živlu

Zadání autora přes Zed: habitaty mají být hezčí a na první pohled jiné podle živlu.

- **Co se změnilo:** v `shared/Krajina.luau` přibyla místní funkce `ozdobyHabitatu` a `Krajina.habitat` ji volá. `shared/HomeKit.luau` zůstal beze změny. Ceny, pravidla ani jména stávajících dílů se neměnily.
- **Co hráč uvidí:** Fire má lávové kameny, žhavé krystaly a ohýnky na kůlech. Water má jezírko s kameny, rákosem a leknínem, na úrovni 3 vodotrysk. Earth má balvany s mechem, keř a jantar, od úrovně 2 strom a na úrovni 3 břečťan na zadním plotě. Air má větrník a obláčky, od úrovně 2 i obláčky nad zadními rohy.
- **Počet nových dílů:** 6 na úrovni 1, 10 na úrovni 2 a 14 na úrovni 3, u všech čtyř živlů stejně.
- **Výpočet (přepis poloh do Pythonu, šest velikostí 18, 22, 26 a původní 12, 16, 20):** žádný díl nepřesahuje půdorys. Kulisa stojí v zadním pruhu a k nejzazšímu středu mazlíčka zbývá 1,5 až 2,4 studu. Dosavadní kulisy HomeKitu nechávaly 1,9 studu. Ostatní díly jsou na kůlech plotu nebo nad plotem. Všechny mají vypnutou kolizi, dotyk i zásah paprskem.
- **Sestavení:** `py tools/studio_test.py` prošlo, 54 skriptů, složka `builds/Element-Isles-0.32.0-20261220-062822`.
- **Neověřeno:** Play ani kontrola typů neproběhly (autor na PC hrál, Studio zůstalo zavřené). Vzhled ve hře jsem neviděl. U původního habitatu 12 × 12 kulisa zasahuje asi 0,4 studu do kulis HomeKitu.
- **První další krok:** v Play postavit všechny čtyři živly na úrovních 1 až 3 (ukázka `--pets` má Fire 2, Water 2, Earth 3 a Air 1) a podívat se, jestli velcí mazlíčci nezacházejí do kulis a jestli svítící díly u Fire na úrovni 3 nepřebíjejí mazlíčky.

## 20. 12. 2026 · 06:30 · Pomocná relace Claude · Život světa (motýli, racci, rybka)

**Co je nové:** jeden soubor `src/client/Controllers/Zivot.luau`, jiný soubor jsem neměnil. Motýli poletují kolem květin (`Bloom`) a přelétají mezi nimi, tři racci krouží 32–40 studů nad ostrovem, kde hráč stojí, a jednou za 4–9 s vyskočí u břehu rybka s kapkami. Vše vzniká jen na klientovi ve složce `workspace.Wildlife`, díly jsou ukotvené, bez kolizí, dotyku, dotazů a stínu. Žádný zvuk, vstup ani zpráva serveru.

- **Rozpočet:** nejvýš 33 dílů (6 motýlů po 3, 3 racci po 3, rybka 2 + 4 kapky) a jedno spojení `RunService.PreRender`. Květiny a ostrov pod hráčem se hledají jednou za 2 s, jen mezi přímými potomky `Dekorace` a modelů dalších ostrovů.
- **Úklid:** bez postavy se všechny díly zruší a smyčka jen čeká. Motýl zmizí, když jeho květina opustí svět nebo je dál než 120 studů od kamery. Racci zmizí, když hráč není do 110 studů od středu žádného ostrova.
- **Ověřeno:** čtením zdroje a sestavením `py tools/studio_test.py` (54 shodných skriptů, [sestavení 062826](../builds/Element-Isles-0.32.0-20261220-062826/LocalTest.rbxl)). Analyzátor `--!strict` neběžel, typy jsem prošel ručně.
- **Neověřeno, Play je otevřený:** jak to vypadá ve hře. Hlavně velikost motýlů a rybky z výchozí kamery, jestli jsou racci při výchozím sklonu kamery v záběru, směr mávání křídel a jestli rybka neskáče skrz něco u břehu. V Build je kamera výš než 120 studů, takže tam život zmizí a po návratu se do 6 s vrátí.
- **První další krok:** Play na PC u květin na Farmlandu, pak pohled z mola na racky a minutu počkat na rybku.

## 20. 12. 2026 · 06:35 · Pomocná relace Claude · Pohyby ozdob

**Co je nové:** jeden soubor `src/client/Controllers/Pohyby.luau`, jiný soubor jsem neměnil. Ozdoby, které staví server, se na klientovi místně hýbou: větrník v Air habitatu se točí (obě `Blade` a `Hub` o stejný úhel kolem místní osy Z), `Flame` poskakuje a mění velikost od své spodní hrany, `Crystal` pulzuje velikostí a barvou, `Jet` se natahuje a `Spray` na něm leží a rozšiřuje se, `Lily` a květy `Bloom` u plotu se kývají, obláčky `Cloud` nad plotem se vznášejí o 0,14 studu a lucerny `Lamp` mění jas světla o 14 %.

- **Rozpočet:** nejvýš 60 dílů najednou (nejbližší do 70 studů od postavy), jedno spojení `RunService.PreRender`, žádný nový díl. Seznam se obnovuje jednou za 2 s jen mezi přímými potomky `Obsah.Habitat_<id>.Home`, `Dekorace` a modelů dalších ostrovů.
- **Návrat do původního stavu:** původní CFrame, velikost, barva a jas se pamatují při zařazení dílu a pohyb se počítá vždy od nich. Díl, který vypadne ze seznamu, a všechny díly po zmizení postavy se vrátí na místo. Díl, který opustil svět, se jen zapomene.
- **Ověřeno:** čtením zdroje a sestavením `py tools/studio_test.py` (56 shodných skriptů, [sestavení 063250](../builds/Element-Isles-0.32.0-20261220-063250/LocalTest.rbxl)). Analyzátor `--!strict` neběžel.
- **Neověřeno, Play je otevřený:** jak to vypadá ve hře. Hlavně jestli lopatky při otáčení neprocházejí obláčkem na úrovni 3 (výpočet vychází s rezervou 0,01 násobku měřítka), jestli se plamen neodlepuje od kůlu a jestli kývání květu sedí na stonku.
- **První další krok:** Play na PC s ukázkovým profilem (`--pets`), projít Fire, Water úrovně 3 a Air habitat zblízka.

## 20. 12. 2026 · 06:40 · Pomocná relace Claude · 0.32.0 · Kulisy na moři

- **Co:** nový systém `server/Systems/Kulisy.luau` postaví při startu serveru v `init` bez čekání model `Scenery` (trvale načtený všem): tři skalnaté ostrůvky s majákem, dvě kotvící plachetnice, dvě bóje u trasy člunu ke každému z devíti míst ostrovů a třináct skupin skal. Jiné soubory jsem neměnil.
- **Kde co stojí (svět X, Z):** majáky 165 studů od středu světa mezi ostrovy 3–4 (−29, 163), 7–8 (−29, −163) a 9–1 (155, −56). Plachetnice 111 studů za kruhem domovských ostrovů mezi ostrovy 1–2 (423, 154) a 5–6 (−450, 0). Skály v šesti skupinách 174 až 196 studů od středu a v sedmi 98 až 132 studů za kruhem ostrovů. Bóje 130 a 205 studů od středu, 10 studů vedle trasy (vlevo červená, vpravo tyrkysová).
- **Díly:** 149 (majáky 3 × 14, lodě 2 × 16, skály 13 × 3, bóje 18 × 2). Všechny ukotvené, `CanTouch` a `CanQuery` vypnuté. Kolidují skály, ostrůvky a čtyři díly věže majáku; lodě, bóje, lucerny a střechy ne.
- **Výpočet v Pythonu pro všech 9 míst ostrovů (hrana od hrany):** od domovského ostrova s pláží nejméně 49 studů (bóje), 55 (skály), 72 (loď), 91 (maják). Od míst Blossom a Frost nejméně 62 (skály). Od mostů nejméně 105 (skály). Od přístavu s čluny nejméně 76 (bóje). Od trasy člunu majáky i skály nejméně 38, bóje 7,9. Dvě kulisy jsou od sebe nejméně 32.
- **Sestavení:** `py tools/studio_test.py` prošlo, 56 skriptů, složka `builds/Element-Isles-0.32.0-20261220-063351`.
- **Neověřeno:** Play ani kontrola typů neproběhly (autor na PC hrál, Studio zůstalo zavřené). Jak je obzor vidět přes opar z ostrova (nejbližší maják nebo loď je 175 až 193 studů od středu ostrova), jsem neviděl.
- **První další krok:** v Play se rozhlédnout z domovského ostrova a z přístavu, doplavat k majáku a zkontrolovat konzoli (`[Kulisy] Postaveno 149 dilu na mori`).

**20. 12. 06:55 · Claude · 0.32.0 · stromy, pláž a efekty událostí** · V `Ostrovy/Svet.luau` tři druhy stromů, dvě palmy, hvězdice a mušle na pláži (úhly mimo kameny, člun a most). Nový `client/Controllers/Efekty.luau`: jiskry a číslo `+N` při výběru zlata, jiskry u nového mazlíčka, hvězdičky a `Lv N` při povýšení, jiskry po obvodu nového nebo vylepšeného habitatu; jen klient, čte zprávu `Stav`. T15 má nové kroky 12 až 16. **Ověření:** čtení zdroje a sestavení `builds/Element-Isles-0.32.0-20261220-063832` (57 skriptů). Play ani kontrola typů neproběhly, PC autora bylo obsazené. **Další krok:** T15 v Play, hlavně krok 15 (konzole) hned po startu.

## 20. 12. 2026 · 06:45 · Pomocná relace Claude · Plochy pro prst na telefonu

**Co je nové:** `src/client/Controllers/Hud.luau` a `src/client/Stavba.luau`, jiný soubor jsem neměnil. Navazuje na můj nález z dotyku (04:00): na iPhonu 16 je HUD zmenšený na 0,666, obsah okna na 0,559 a nabídka Build na 0,752, takže tlačítka vycházela pod 40 px.

- **Hud:** všech 20 tlačítek jde přes pomocnou `prst(tlačítko, akce)`. Když je měřítko pod 1 a tlačítko má na obrazovce pod 40 px, dostane kolem sebe průhledné pruhy `Dotyk1` až `Dotyk4`, které dělají totéž co ono (a respektují `Active`). Vzhled ani rozložení se nemění, jména prvků, `Obrazky` a klíče Texty zůstaly. Velikost plochy pro prst je v atributech `DotykX` a `DotykY` tlačítka. Pruhy se přepočítávají s ostatním HUDem jednou za 0,2 s.
- **Stavba:** na zmenšené nabídce mají její tlačítka výšku aspoň 40 px na obrazovce (54 místo 52, 50 a 48 jednotek návrhu, nejvýš 56). Tlačítko nad habitatem má na telefonu aspoň 40 × 40 px. Štítek parcely má písmo aspoň 11 px a šířku, do které se text vejde. Kamera, `zavrit()` a zbytek výpočtu parcel jsou beze změny.
- **Výpočet (Python, ze vzorců měřítek):** na 733 × 391 má plocha pro prst u všech jmenovaných prvků aspoň 40 px: křížek 25 × 25 → 40 × 40, Hatch! 49 × 21 → 49 × 40, Breed 90 × 20 → 90 × 40, Upgrade 67 × 31 → 67 × 40, Collect 115 × 29 → 115 × 40, Harbor 100 × 31 → 100 × 40, karty v Build 97 × 39 → 97 × 41, Island a Back 38 → 41 px výšky, Place nad habitatem 40 × 33 → 40 × 40, „Buy · 50 gold“ písmo 8 → 11 px a šířka 48 → 80 px. Na 954 × 764 a 1914 × 764 jsou všechna měřítka 1 a žádná velikost se nemění.
- **Ověřeno:** čtením zdroje, výpočtem a sestavením `py tools/studio_test.py` (57 shodných skriptů). Analyzátor `--!strict` neběžel.
- **Neověřeno, Play je otevřený:** jestli průhledný pruh mimo obrys tlačítka opravdu bere dotyk a nepřebírá ho sousedům (řádky hnízd jsou na telefonu 37 px od sebe, plochy se o 3 px překrývají). Tlačítka nad záhony zůstala malá (17 × 14 px), větší by se překrývala. Štítky parcel mají dál výšku 26 px.
- **První další krok:** dotyk v simulaci iPhonu 16: klepnout těsně nad a pod Hatch!, na okraj křížku a na Collect, a přečíst `DotykX`/`DotykY`.

## 20. 12. 2026 · 06:50 · Pomocná relace Claude · 0.32.0 · Příjezd na ostrov a výzdoba hradu

- **Co:** nový `shared/Prijezd.luau` staví do dekorací domovského ostrova dřevěné molo od konce dlážděné cesty přes pláž do vody, loďku přivázanou u hlavy mola a vítací bránu nad brankou v plotu. V `Ostrovy/Svet.luau` přibyl jen `require` a jedno volání `Prijezd.postavit(dekorace, povrch)`. V `shared/Hrad.luau` přibyla funkce `vyzdoba` a její volání: praporky na věžích se střechou, dvě pochodně na čelech pilířů průjezdu (Neon a PointLight bez stínů) a pruh látky v barvě hradu pod klenbou brány. Nic stávajícího jsem v hradu nepřejmenoval ani neposunul.
- **Kde co stojí (místní souřadnice ostrova, −Z k vodě):** lávka mola |X| ≤ 2,5 od Z −57 do −70, hlava mola X 2,5 až 8,5 a Z −70 až −66, vrch prken 0,2 nad trávou. Loďka X 9,95 až 12,85 a Z −72,3 až −66,5. Brána stojí šikmo o 12,5° jako branka v plotu, sloupy 1,6 studu před krajními kůly plotu směrem k vodě, trám ve výšce 10,6 až 11,6, visící prkno 8,4 až 10,0. Pochodně |X| 3,3 až 3,7 ve výšce 4,4 až 7,15, látka |X| ≤ 3 ve výšce 6,6 až 8,46.
- **Díly:** ostrov 37 (molo 13, loďka 11, brána 13), hrad 19 s jedním hnízdem, 17 se dvěma, 15 se třemi. Kolidují jen dvě desky mola, všechno má `CanTouch` vypnuté a ozdoby i `CanQuery`.
- **Výpočet v Pythonu (čte `Prijezd.luau`, Config, Obrys, Ploty):** od stojanů vajec nejméně 8,0 studu, od pruhu mezi spawnem a hradem a od spawnu 1,0 (začátek mola), od člunu hráče 0,87 (konec lávky), od žerdi vlajky 7,6, od krajních kůlů plotu 0,10 (patky brány, nepřekrývají se). Molo se dlažby dotýká hranou na Z −57 a nepřekrývá ji. Vnitřní hrana sloupů brány je 6,48 od osy, branka v plotu má 6,43 a most 5,15.
- **Sestavení:** `py tools/studio_test.py` prošlo, 58 skriptů, složka `builds/Element-Isles-0.32.0-20261220-064338`.
- **Pozor na commit:** commit `9f1e3b4` jiné relace vzal i moje dva řádky ve `Svet.luau`, ale `shared/Prijezd.luau` v něm není. Dokud nebude commitnutý, verze v gitu bez něj nenaběhne.
- **Neověřeno:** Play ani kontrola typů neproběhly (autor na PC hrál, Studio zůstalo zavřené). Jak brána vypadá v úvodním pohledu kamery za postavou, jsem neviděl; podle výpočtu míjí spodní hrana prkna postavu o 1,3 studu nad hlavou.
- **První další krok:** v Play se objevit na ostrově, podívat se na bránu z úvodní kamery, projít po molu k loďce a zpět do hradu.

## 20. 12. 2026 · 06:50 · Pomocná relace Claude · Živá vejce

**Co je nové:** jeden klientský soubor `src/client/Controllers/Vejce.luau`, jiný soubor jsem neměnil.

- **Co hráč uvidí:** vejce v hnízdě na hradě se občas zakývá (na začátku jednou za 5,5 s, před koncem za 1,8 s a víc). Na vlastním ostrově se posledních 10 s kývá pořád a krátce poskakuje. Hotové vejce skáče každých 0,9 s a drží se kolem něj zlaté jiskry. Vejce na stojanech u startu se vznášejí (0,05 až 0,55 studu) a otáčejí, každé s jinou fází. Vejce v náručí se nehýbe.
- **Podle čeho vejce poznává:** `Ostrov_<i>.Obsah.Lihen.Vejce_<n>` a `Obsah.StartEggs.Stand_<druh>.Egg`. Stav líhnutí čte z atributu `Sviti_<n>` modelu `Lihen` (počet rozsvícených kamenů, o jeden víc znamená hotovo), ten platí pro ostrovy všech hráčů. Přesný čas má jen pro vlastní hnízda ze zprávy `Stav` (`lihen`, `lihen2`, `lihen3` a jejich `zbyva`).
- **Rozpočet:** jedno spojení `PreRender` a jedno na zprávu `Stav`. Hýbe se jen do 90 studů od postavy. Vejce má 15 až 20 dílů a hýbe se celé naráz (`BulkMoveTo` od zapamatovaných CFrame), nejvýš tedy 60 dílů u tří hnízd, nebo 30 u dvou stojanů. Největší posun vršku vejce je 0,55 studu. Na hotové vejce připadá jeden neviditelný díl s jedním emitterem (Rate 5) ve `workspace.EggSparks`.
- **Ověřeno:** čtením zdroje a sestavením `py tools/studio_test.py` (59 shodných skriptů). Analyzátor `--!strict` neběžel.
- **Neověřeno, Play je otevřený:** jak pohyb vypadá z ostrova (hlavní hnízdo je 26 studů nad trávou), jestli jsou jiskry vidět ve dne a jestli se vejce na stojanu při vznášení neprolíná s tabulkou nad ním.
- **První další krok:** v Play koupit vejce, dívat se od brány na hrad v posledních 10 s a po vylíhnutí, a u nového profilu se podívat na stojany.

## 20. 12. 2026 · 06:55 · Pomocná relace Claude · Drobnosti: mince, praporky a kroky

**Co je nové:** jeden klientský soubor `src/client/Controllers/Drobnosti.luau`, jiný soubor jsem neměnil.

- **Co hráč uvidí:** mince nad plným habitatem se otáčí kolem svislé osy, pohupuje se o 0,3 studu a jednou za 3 až 5 s zajiskří. Praporky se třepotají kolem hrany u žerdi, volný konec se vychýlí nejvýš o 0,3 studu, každý s jinou fází podle polohy. Pod nohama běžící postavy se zvedá prach v barvě povrchu (nejvýš 4× za sekundu) a při vstupu do vody jednou vyletí kapky.
- **Podle čeho díly poznává:** mince je model `Obsah.Habitat_<id>.Coin` a hýbe se celý včetně dílu `Hit`. Praporky jsou `Obsah.Zones.<parcela>.Flag`, na hradě `Lihen.Pennant` a `Lihen.Flag` se dvěma `FlagTip`, na vítací bráně `Dekorace.GateFlag` (v `Prijezd.luau` se nejmenuje `Pennant`). Ostrovní plot praporky nemá. Povrch pod nohama zjišťuje paprsek dolů.
- **Rozpočet:** jedno spojení `PreRender`, nejvýš 80 hýbaných dílů (nejbližší do 70 studů), seznam jednou za 2 s. Nové instance: složka `workspace.Details` se dvěma neviditelnými díly a třemi vypnutými emittery (prach, kapky, jiskra mince), ze kterých se jen volá `Emit`. S `Pohyby.luau` a `Vejce.luau` nemá společné jméno ani díl.
- **Ověřeno:** čtením zdroje a sestavením `py tools/studio_test.py` (60 shodných skriptů). Analyzátor `--!strict` neběžel.
- **Neověřeno, Play je otevřený:** jestli se načte textura prachu `rbxasset://textures/particles/smoke_main.dds`, jak vypadají kapky (vějíř nahoru, ne přesný kruh), jestli klik na otáčející se minci sedí a jestli je třepotání praporků z dálky vidět.
- **První další krok:** v Play počkat na plný habitat a kliknout na minci, projít kolem nekoupené parcely a hradu, proběhnout se po trávě, písku a molu a skočit do vody.

## 20. 12. 2026 · 07:00 · Pomocná relace Claude · Dominanty na Blossomu a Frostu, počasí

**Co je nové:** `src/shared/Dominanty.luau` (stavba), v `src/shared/Krajina.luau` jen `require` a jedno volání `Dominanty.postavit(model, stred, index)` před větví `if nahled`, a klientský `src/client/Controllers/Pocasi.luau`.

- **Kde se nestaví:** `Stavby.lze` pustí stavbu jen s celým půdorysem do 46 studů od středu a nejméně 4 od osy cesty. Překážky parcel leží nejdál 46,1 od středu, plot je na poloměru 50,5, tráva končí na 52 (ve skutečnosti stupňovitě 49 až 52 podle pruhů `Studs.kruh`), pláž na 59. Dominanty proto stojí na konci cesty za Z 44: v pásu trávy mezi stavební plochou a plotem a na pláži za plotem.
- **Blossom (27 dílů, místní souřadnice, +Z k mostu na Frost):** kmen třešně roste z pláže vpravo od mostu (X 10,8 až 14,2, Z 51,3 až 54,7) a jako jediný koliduje. Koruna ve výšce 8 až 18 sahá X 5 až 19, Z 44,5 až 56,5 a klene se přes plot nad lavičku (X 5,7 až 9,3, Z 46,2 až 47,65, čelem k ostrovu). Pod korunou visí tři lampiony, jeden se jmenuje `Lamp` a má PointLight, takže ho `Pohyby.luau` nechá blikat. Šest hromádek lístků: tři v trávě u konce cesty, tři na pláži.
- **Frost (28 dílů, +Z je konec cesty):** zamrzlé jezírko hned za dlažbou (|X| ≤ 7, Z 44,4 až 49,6, vrch 0,15), pět krystalů na jeho vzdáleném břehu a tři vysoké na pláži za plotem (tři z osmi jsou Neon), sněhulák vlevo (X −10,9 až −6,7, Z 46,2 až 48,6, výška 5,8, dívá se k cestě), jedna závěj v trávě vpravo a dvě na pláži. Nic tu nekoliduje, po ledu se dá přejít.
- **Počasí:** jedna neviditelná deska 56 × 56 ve `workspace.Weather`, 16 studů nad kamerou a 12 před ní, s jedním emitterem. Blossom: růžové lístky, Rate 11, pád 2,6 až 3,6 studu za sekundu, život 8 až 10 s. Frost: sníh, Rate 14, pád 4,5 až 6, život 5,5 až 7 s. Ostrov se zjišťuje dvakrát za sekundu z `Ostrovy/<ostrov>/Islands/<jméno>` všech hráčů (platí i při návštěvě), do 62 studů od středu ostrova. Když kamera stojí nad mořem, ale dívá se na postavu na ostrově, počasí běží také. Na domovském ostrově a na moři je emitter vypnutý.
- **Výpočet v Pythonu (čte `Dominanty.luau`, polohy překážek převedené ze `Zony.luau`):** nejmenší odstupy Blossom / Frost: stavební plocha 0,55 / 0,64, překážky parcel 0,75 / 3,31, stromy 4,8 / 5,4, dlažba 3,5 / 0,40, plot 0,39 / 0,03, každé možné místo květiny 0,26 / 0,24, prkna mostu 0,45, kůl mostu 0,91, provaz parcel 3,55 / 2,15, od vody 1,8 / 0,9. Koruna třešně přesahuje nad roh stavební plochy nejvýš o 1,2 studu ve výšce 8,6 a víc.
- **Sestavení:** `py tools/studio_test.py` prošlo, 62 skriptů, složka `builds/Element-Isles-0.32.0-20261220-065630`.
- **Neověřeno, Play je otevřený:** Studio se nespouštělo, analyzátor `--!strict` neběžel. Neviděl jsem, jak vypadá textura `smoke_main.dds` jako lístek (zúžená přes `Squash`) a jako vločka, jestli je 11 až 14 částic za sekundu z nadhledu při stavbě vůbec vidět, jestli koruna třešně nezakrývá výhled z mostu a jestli jezírko na konci cesty nepůsobí jako překážka.
- **První další krok:** v Play na zkušebním profilu se třemi ostrovy přejít na Blossom a Frost, dojít na konec cesty, podívat se na náhled ostrova před koupí v Build a zkusit postavit záhon co nejblíž lavičce a jezírku.

## 20. 12. 2026 · 07:05 · Claude (druhá pomocná relace) · 0.32.0 · Opravy z druhé čtecí kontroly

**Výsledek:** šest oprav ve zdroji podle zadání hlavní relace, bez commitu.

- **Hrad (`shared/Hrad.luau`):** zadní pravá věž nemá praporek. Jeho žerď (x 8,85 až 9,15, z 2,85 až 3,15) procházela cípy pravé vlajky hlavní věže (x 8,6 až 9,76, z 2,88 až 3,12). Výzdoba má nejvýš 17 dílů.
- **Vítací brána (`shared/Prijezd.luau`):** visící prkno a oba provázky jsou pryč, v Play zakrývalo jmenovky vajec na stojanech a bránu hradu. Brána má 10 dílů.
- **Plochy pro prst (`client/Controllers/Hud.luau`, `obnovitDotyky`):** pruh nad a pod tlačítkem přesáhne rámeček rodiče nejvýš o 3 px návrhu. V seznamech Collection a Battle tak plocha sahá 10 px nad i pod tlačítko (dřív 16,5 nad a 3,5 pod při měřítku 0,56) a pruh dalšího řádku už nemůže zakrýt tlačítko nad sebou. Tlačítka, která vyplňují celou výšku rodiče (řada plodin, dlaždice dole), omezení nemají. Pruhy přebírají `Active` tlačítka, vypnuté tlačítko okrajem nehraje klik.
- **Build (`client/Stavba.luau`, `kamera`):** nejmenší velikost tlačítka nad habitatem (40 px na telefonu) končí v půlce cesty k sousednímu tlačítku nebo u jeho okraje.
- **Zvuk zlata (`client/Controllers/Zvuky.luau`):** starou pokladnu dopočítává z `prijem` a `strop` stejně jako `Efekty`, zvuk hraje, když nová pokladna klesla pod 1 a dopočtená stará byla aspoň o 1 vyšší.

**Důkaz:** kontrola zdroje a `py tools/studio_test.py` (62 skriptů, `builds/Element-Isles-0.32.0-20261220-065852`). Play ani analyzátor `--!strict` neběžely.

**První další krok:** v Play na zmenšeném okně (telefon) klepnout těsně pod Feed v prvním řádku Collection a ověřit, že se nenakrmí druhý mazlíček; po delší pauze kliknout na minci a poslechnout zvuk. V `docs/Testy.md` krok 17 ještě zmiňuje visící prkno brány.

**20. 12. 07:20 · Claude · 0.32.0 · T15 v Play, jeden klient, PC** · Autor uvolnil PC. Sestavení `065105` a `065529`, čistý start i zkušební profily přes `ServerStorage.Test`. **Prošlo:** konzole bez chyby skriptu a bez varování z nových souborů (jen známé `rbxassetid://203785492`), `[Kulisy] Postaveno 149 dilu na mori`; cesta, lucerny, květiny, tři druhy stromů, palmy; molo, loďka a vítací brána; čtyři habitaty s kulisou podle živlu; záhon s řádky a zralé plodiny; majáky, loď, skály a bóje z ostrova; pohyb ozdob do 70 studů (větrník, ohýnky, krystaly, vodotrysk, leknín, květy); hotové vejce se hýbe (`Sviti_1` = 9); prach při běhu na klávesnici; 5 značek nářadí u startu, po úklidu kusu hvězdičky (`ClearBurst` na místě kusu), koupě parcely 2 klávesou E (zlato 105 → 55); klik na otáčející se minci vybral pokladnu; `+N` po opravě sedí s připsaným zlatem (+1000000 při 9000 → 1009000); jiskry u nového mazlíčka po Hatch! → Place; pruh `Dotyk1` u Hatch! spustil líhnutí jednou; Blossom s třešní a lístky, Frost s jezírkem, sněhulákem a sněhem. 5754 dílů u klienta, 60 snímků za sekundu. **Nálezy a opravy:** bílé díly byly přepálené (Air habitat bez výstupků), `Nebe` má Brightness 2, ExposureCompensation −0,15, OutdoorAmbient 140/148/160; `+N` ukazovalo méně, než přibylo (+145 při +278), `Efekty` dopočítává pokladnu jako Hud; cesty na Blossomu a Frostu splývaly se zemí, barvy jsou sytější; visící prkno vítací brány zakrývalo jmenovky vajec, pomocná relace ho odstraňuje. **Nezkoušeno v tomto běhu:** dotyk na simulovaném telefonu, dva klienti, uložení na testovacím účtu, efekt povýšení, fáze růstu v čase. **Další krok:** třetí běh po opravách z druhé čtecí kontroly, potom nahrání do Robloxu.

**20. 12. 07:45 · Claude · 0.32.0 · třetí běh Play a uložení do Robloxu** · Sestavení `065943`, jeden klient, PC, okno 634 × 420 (pruhy pro prst aktivní). **Prošlo:** vítací brána bez prkna nezakrývá jmenovky vajec; Plant přes dolní pruh tlačítka zasadil jednou (zlato −10), křížek přes rohový pruh zavřel okno; Feed jedním klikem odečetl jídlo jednou (140 → 80), po krmení vyletělo `Lv 2` a `Lv 3`; neaktivní Buy v Shopu nekoupil ani přes pruh; Build: `Too close to the shore` u břehu, Water Habitat postaven za 60 zlata dál od okraje; konzole bez chyb skriptu. Potom cloudová hra Element Isles (place `100240995594480`): Rojo synchronizoval 60 skriptů (verze 0.32.0), Play se skutečným profilem autora naběhl bez chyb (starý profil, zlato 21 653, habitaty stojí), **uloženo do Robloxu jako verze místa 7**. Zveřejnění (Publish) jsem nedělal, to podle AGENTS.md provádí autor. **Nezkoušeno:** dotyk na simulovaném telefonu po úpravě pruhů, dva klienti, fáze růstu plodin v čase, uložení na testovacím účtu. **Další krok:** T15 kroky 9, 11 a 18 na simulovaném iPhonu 16 a T14 se dvěma klienty.

## 20. 12. 2026 · 07:20 · Pomocná relace Claude · Play: růst plodin, dominanty a kulisy

**Jak měřeno:** Play s jedním klientem na PC ve vlastním procesu Studia, kopie `builds/Element-Isles-0.32.0-20261220-065943/LocalTest.rbxl`. Zkušební profily přes `ServerStorage.Test`, stavy čtené skriptem ze serveru i klienta, kliknutí na Farm, Harvest a Harbor myší přes MCP, chůze postavou. Cizí okna Studia jsem nechal být, svá dvě jsem zavřel podle PID.

- **Růst plodin (T15 krok 9) prošel.** Zapisovač po půl sekundě četl `Stav` na `Obsah.Farma.Uroda_i`. Berries (20 s): semínko v 0 s, výhonek v 7,1 s, nezralý plod v 13,3 s, zralá ve 22,0 s. Melon (90 s): výhonek v 19,4 s, nezralý plod v 55,2 s. `Uroda_i` má v každé fázi 6 dílů, prázdný záhon 0. Při všech přechodech včetně dozrání zůstal `Habitat_1` tatáž instance a mince nad ním nezmizela, složka farmy měla pořád 81 dílů.
- **Sklizeň:** Harvest v okně Farm přidal 15 jídla, `Uroda_1` je prázdná, tři řádky hlíny zůstaly a cedulka má zase barvu dřeva (u Melonu je zelená). Snímky `docs/T15-farma-1` až `-5`.
- **Dominanty stavbě nebrání.** Na profilu se třemi ostrovy jsem na serveru prošel všechna celá místa, která `Stavby.lze` pustí (750 pro záhon a 200 pro habitat na každém ostrově za Z 20), a změřil vzdálenost půdorysu ke skutečným dílům dominanty do výšky 6: Blossom záhon 1,80 a habitat 5,80 studu (hromádka lístků), Frost záhon 0,40 a habitat 4,40 (jezírko). Pravidla o dominantách nevědí, pouštějí tedy totéž co bez nich. Zprávou `Postavit` z klienta jsem postavil záhon na Blossomu (8, 40) a na Frostu (−8, 40) a habitaty na (13, 31); o jeden stud dál ke kraji (8, 41) server odmítl. Stavěl jsem zprávou, ne tažením v okně Build.
- **Chůze:** postava přešla na led (stojí na něm, stav Running), došla k lavičce pod korunou a na most na Frost. Z mostu je vidět celá cesta i Frost, koruna zůstává vlevo (`docs/T15-blossom-z-mostu.jpg`). Počasí: nad Frostem sníh s Rate 14, nad Blossomem lístky s Rate 11, na moři vypnuto.
- **Kulisy:** na ostrůvku majáku mezi ostrovy 9 a 1 postava stojí a obejde věž, na skále také stojí (výška 9,0), ve vodě vedle skály plave. Kamera se drží 32,5 studu za postavou a nezasekla se; když stojí postava za věží, věž ji zakrývá. Harbor a zpět fungují. Cesta je přenesení postavy (`Pristav.luau`, `PivotTo`), člun po moři nepluje, bóje mu tedy bránit nemohou a navíc nekolidují.
- **Oprava v mém souboru:** jezírko na Frostu skoro splývalo se sněhem (barva 176, 226, 248 na zemi 213, 237, 248). V `shared/Dominanty.luau` mají tři díly `Pond` novou barvu `HLADINA` (92, 172, 232). Sestavení `builds/Element-Isles-0.32.0-20261220-071502` prošlo (62 skriptů), výpočet odstupů beze změny, v Play na novém sestavení je led zřetelně vidět (`docs/T15-frost-jezirko.jpg`).
- **Cizí nález, neopravoval jsem:** konzole v obou bězích píše pětkrát až šestkrát `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type`. To číslo ve `src/` není, vypadá to na plugin nebo na Roblox samotný. Jiné chyby ze skriptů hry v konzoli nebyly.
- **Neověřeno:** úklid po odchodu hráče (s jedním klientem nejde), stavba tažením v okně Build u dominant a dotyk.
- **První další krok:** commit `shared/Dominanty.luau` (barva ledu) a snímků, potom ve dvou klientech zkusit návštěvu cizího Blossomu, jestli tam padají lístky.

## 20. 12. 2026 · 07:20 · Claude (druhá pomocná relace) · 0.32.0 · Dva klienti přes MCP: ostrovy, host, úklid ve dvou, efekty, odchod hráče

**Výsledek:** zkouška se serverem a dvěma klienty jde spustit bez klikání v pásu Studia a všechny zadané body prošly. Nic jsem neopravoval, v `src/` jsem nic neměnil.

- **Jak spustit:** vlastní kopie `builds/Element-Isles-0.32.0-20261220-065943/LocalTest.rbxl` otevřená ve Studiu, v datamodelu Edit přes `execute_luau` zavolat `task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "x") end)`. Vzniknou tři další procesy Studia (server a dva klienti). V `list_roblox_studios` mají `name: null`, server bere jen datamodel `Server`, klienti jen `Client`. Hráč odejde přes `StudioTestService:LeaveTest()` na svém klientovi, dalšího přidá server přes `AddPlayers(1)`, test ukončí server přes `EndTest(...)` a procesy testu se zavřou samy.
- **Jak měřeno:** Play na místním serveru se dvěma klienty na PC, bez ukládání. Stav jsem četl skriptem na serveru a na obou klientech (atributy hráče, `Stav` parcel, `ServerStorage.Test`). Výzvy jsem držel přes `ProximityPrompt:InputHoldBegin/End` na klientovi, zprávy posílal z klienta. Efekty jsem počítal podle nových dílů ve `workspace` každého klienta (`ClearBurst`, `Effect`, `Reward`, `Confetti`). Očima ani snímkem jsem nic nekontroloval.
- **Ostrovy:** Player1 dostal ostrov 1, Player2 ostrov 2, oba 100 zlata a parcely `63,-1,…`. Stavba Player1 (habitat Ohen na 22, −16) se objevila jen na ostrově 1, stavba Player2 jen na ostrově 2.
- **Návštěva:** z domova server návštěvu odmítl (postava se nepohnula), z mola prošla a `NaOstrove` hosta je 1.
- **Koupě hostem:** výzva `Buy` je na serveru zapnutá, klient hosta ji při prvním zobrazení vypnul (`Naradi.luau:351`), v `PlayerGui.ProximityPrompts` nic nezůstalo a podržení nic nekoupilo. Majitel u stejné cedule koupil parcelu 2 (110 → 60), konfety viděli oba.
- **Úklid hostem:** krátké držení nic, celé držení odklidilo kus, host 100 → 105, majitel 100 → 105, nápis `Player2 helped! +5 gold each` viděl host i majitel. Ze 30 studů výzva neprošla (dosah 8). Úklid majitelem dal +5 jen majiteli.
- **Dva najednou:** ve stejný serverový čas držel každý jinou překážku, oba dokončili (majitel +10, host +5). Stejnou překážku ve stejný čas dostal zaplacenou jen jeden (majitel +5, host 0), `Stav` parcely 63 → 56, nářadí oběma zmizelo z ruky.
- **Hvězdičky:** úklid jednoho viděl druhý ze 7 až 27 studů (po jednom `ClearBurst` u každého). Majitel 80 studů daleko `ClearBurst` nedostal, nápis o pomoci ano.
- **Efekty jen pro majitele:** stavba habitatu, nový mazlíček a výběr dali majiteli 8 + 1 + 2 díly `Effect` a nápis `+44` při skutečném přírůstku 60 → 104. Host stál 14 studů od habitatu, viděl ho i s mazlíčkem a neměl ani jeden díl `Effect`, zlato beze změny.
- **Složky klienta:** server nemá `Wildlife`, `Details`, `Weather`, `EggSparks`, `Effect`, `ClearBurst` ani `ToolMarker`. Majitel na Blossomu měl `Weather`, host na Farmlandu ne. Host po chůzi měl `Details`, majitel ne. `EggSparks` u hotového vejce si udělal každý klient sám.
- **Odchod hráče:** Player1 odešel, ostrov 1 je `Free Island` bez obsahu. Hostovi, který na něm stál vedle 10 zmizelých překážek, nevyletěla žádná hvězdička a nezůstala žádná značka nářadí. Konzole serveru i klienta bez chyby skriptu, jen známé `ContentId: rbxassetid://203785492 … Asset type does not match requested type`. Nově přidaný Player3 dostal uvolněný ostrov 1 s čistými parcelami a 100 zlata.
- **Zprávy hosta z cizího ostrova:** `Zona`, `Postavit`, `Vybrat` a `Presunout` nezměnily na ostrově majitele nic (parcely, habitaty i zlato stejné). Čtyři zprávy v jednom snímku propustil server jen první (`MIN_MEZI_ZPRAVAMI`).
- **Nález k rozhodnutí, neopravoval jsem:** `server/Systems/Uklid.luau:155` (`koupit` ze zprávy `Zona`) a stavba zprávou `Postavit` nehlídají, kde hráč stojí. Host na cizím ostrově si tak zprávou koupil vlastní parcelu 2 (110 → 60) a postavil vlastní habitat, konfety vyletěly na jeho prázdném ostrově. Cizí majetek to nemění a pořadí i cena platí, běžná hra to přes výzvu u cedule neumí.
- **Postřeh:** po odchodu majitele zůstane host stát na volném ostrově s `NaOstrove = 1` a nový hráč může dostat právě tenhle ostrov, na kterém host stojí.
- **První další krok:** T14 kroky 10 a 11 a T3 „stavba jednoho nezmění pozemky druhého“ označit jako prošlé v Play se dvěma klienty na PC, pohled očima na konfety a hvězdičky u druhého hráče při příští zkoušce s člověkem.

## 20. 12. 2026 · 07:35 · Pomocná relace Claude · Dotyková zkouška 0.32.0 na simulovaném iPhonu 16

**Jak:** Play ve vlastním procesu Studia nad kopií sestavení `065943` (LocalTest), simulátor iPhone 16 (733 × 391), jeden klient, dočasný profil přes `ServerStorage.Test`. Dotyky jsem posílal na souřadnice z `AbsolutePosition` (x + 59). Kolikrát která zpráva přišla na server, počítal dočasný posluchač na všech RemoteEventech, stav jsem četl příkazem `stav`. Opravu jsem ověřil stejně na novém sestavení `072832`.

**Prošlo (T15 krok 18, T14 krok 16):**
- **Plochy pro prst:** dotyk na pruh vedle tlačítka spustil akci právě jednou u Collect (nad i pod, zlato 5076 → 5088 → 5104), křížku okna (vpravo i nahoře), Hatch!, Feed, Pick, Breed, Upgrade (gemy 100 → 95), Plant (dvě pole, zlato −10 za každé) a Harbor (`Cestovat("pristav")` jednou, postava v přístavu). Dotyk 2 px mimo pruh neudělal nic.
- **Správný řádek:** v Castle se třemi hnízdy pruh druhého řádku otevřel výběr vodního habitatu a přišlo `Vylihnout(2, 2)`, pruh třetího řádku `Vylihnout(3, 3)`. V Collection pruh Feed druhého řádku nakrmil mazlíčka 2, prvního řádku mazlíčka 1, Pick označil řádky 1 a 3.
- **Neaktivní tlačítka:** Breed bez dvou rodičů a `Max` u hnízd na pruhu nereagovaly.
- **Výzvy v oblasti joysticku:** Chop držený 2,9 s (parcela 63 → 61, zlato 500 → 505) a Buy land 1,2 s (parcela 2 koupená, zlato 505 → 455), postava se ani jednou nepohnula. Kamera byla přiblížená na 12 studů, aby výzva do oblasti joysticku padla.
- **Build:** karty nabídky 96 × 40 px, Island 133 × 40, Back 79 × 40, tlačítko nad habitatem 40 × 40. `Buy · 50 gold` má písmo 11 px, 79 × 26 px a text se vejde. Dotyk na trávník položil půdorys přesně pod prst (místní −18, 30).
- **Plynulost:** 120 až 121 snímků za 2 s na Farmlandu (4 habitaty, hrad), Blossomu i Frostu, nejdelší snímek 19 ms, 6101 dílů ve světě. Měří to výkon tohoto PC, ne telefonu.
- **Vejce na telefonu:** stojany se vznášejí o 0,50 studu a otáčejí, stojan stojí. Posledních 10 s vejce poskakuje o 0,3 studu, hotové o 0,42 a má jiskry.
- **Konzole:** bez chyby skriptu, jen známé `rbxassetid://203785492 … Asset type does not match requested type` (5 až 6×).

**Opraveno (můj soubor, `Hud.luau`):** pruh pod Breed zasahoval 5 px do prvního řádku seznamu a dotyk tam nakrmil prvního mazlíčka místo křížení. `prst()` má nový volitelný strop pro spodní pruh, zbytek se přidá nahoru. Na sestavení `072832`: pruhy Breed 108–126 a 146–148 px, Feed začíná na 149. Dotyk na 147 spustil `Krizit` jednou (zlato 5000 → 4800) a nikoho nenakrmil, dotyk na 151 nakrmil mazlíčka 1, dotyk na 112 spustil druhé křížení.

**Nálezy v cizích souborech (neopravoval jsem):**
1. **`Stavba.luau`, tlačítka a štítky v Build jsou o 59 px vlevo.** Tlačítka nad stavbami a štítky parcel se umísťují podle `WorldToViewportPoint`, ale `IslandBuilder` má `ScreenInsets = None` a začíná o 59 px vlevo od oblasti, ke které se ty souřadnice vztahují (`gui.AbsolutePosition = −59, −58`). Tlačítko vodního habitatu leží na 237–277, habitat na 315 (snímky `Dotyk-065943-build-posun.jpg`, `Dotyk-065943-parcely-posun.jpg`). Dotyk přímo na habitat nic nevybral, dotyk na posunuté tlačítko ano. Štítky pravého sloupce parcel leží na cestě, `Buy · 50 gold` na hradě. Na PC je posun 0. Posun byl nejspíš už v 054952, tehdy jsem měřil tlačítka jen mezi sebou.
2. **`Prijezd.luau`, trám brány:** v úvodním pohledu zakrývá horní 3 px jmenovek vajec (trám končí na 96, jmenovky začínají na 93, písmo 8 px). Nápověda (45–83) jmenovky nezakrývá. Snímek `Dotyk-065943-uvod.jpg`.
3. **Tlačítka nad záhony** mají 16 × 13 px a text `Farm Plot` se do nich nevejde.
4. **Výzva přes spodní nabídku:** když cedule vyjde na obrazovce na dlaždice Build a Shop, dotyk dostane dlaždice (otevřel se Shop, parcela se nekoupila).
5. **Breed svítí, i když server odmítne:** s vejcem v hnízdě, které zabírá poslední volné místo, je Breed aktivní, `Krizit` odejde a nic se nestane.

**První další krok:** opravit posun v `Stavba.luau` (souřadnice vztáhnout k `gui.AbsolutePosition`) a zopakovat dotyk na habitat a na štítek parcely na telefonu.

## 20. 12. 2026 · 07:45 · Pomocná relace Claude · Posun tlačítek v Build je opravený (sestavení 073254)

**Jak:** Play ve vlastním procesu Studia nad kopií sestavení `073254` (LocalTest), jeden klient, dočasný profil. Nejdřív okno na šířku PC bez simulátoru (1704 × 764), potom simulovaný iPhone 16 (733 × 391). Střed tlačítka (`AbsolutePosition` + půlka velikosti) jsem porovnal s `WorldToScreenPoint` středu stavby nebo parcely, dotyky šly na souřadnice.

**Prošlo na iPhonu 16:**
- **Tlačítka nad stavbami:** střed je od středu stavby 0,3 až 1,1 px (Fire 0,9, Water 0,3, Earth 0,4, záhony 0,9 a 1,1). Před opravou to bylo 59 px.
- **Dotyk přímo na habitat** vybral Earth, Water i Fire Habitat (před opravou dotyk na Earth nevybral nic).
- **Štítky parcel:** střed je od středu parcely nejvýš 0,9 px. Levý sloupec končí na x 341, cesta je 359–374, pravý sloupec začíná na 392, takže na cestě neleží žádný. `Buy · 50 gold` (394–472) leží na parcele 2 vpravo od hradu, dotyk na něj koupil parcelu 2 (zlato 500 → 450). Písmo 11 px, text se vejde. Snímek `Dotyk-073254-parcely.jpg`.
- **Půdorys pod prstem:** dotyk na trávník v místě (23, −19,5) položil půdorys na (23, −19), druhý v místě (32, −26,5) na (32, −26), tedy do půl studu (mřížka).

**Prošlo na PC bez simulátoru (posun 0):** tlačítka 0,5 až 1,3 px od staveb, štítky parcel 0,7 px, klik na Earth habitat ho vybral, půdorys záhonu přesně na (−6, 30).

**Konzole:** bez chyby skriptu, jen známé `rbxassetid://203785492`.

**První další krok:** skutečný telefon (dotyk, výřez displeje) a uložení na testovacím účtu.

**20. 12. 07:55 · Claude · 0.32.0 · křížení nepropadne naprázdno** · Nález z dotykové zkoušky: Breed byl aktivní, i když server křížení odmítl (vylosoval druh bez místa), a stisk neudělal nic. Server teď losuje jen z kříženců dvojice, kteří mají kde bydlet (`Boj.moznosti`, `Tvorove.luau`), a tlačítko Breed se řídí stejným pravidlem pro vybranou dvojici (`Hud.luau`). **Play, jeden klient, PC, sestavení `073511`**, profil se čtyřmi habitaty a jediným volným místem ve Water: zpráva `Krizit` pro Mossback + Zephyrl nic nezměnila (zlato 3000, hnízdo prázdné); Vapurr + Dunerake dvanáctkrát za sebou po obnovení profilu dalo vejce pokaždé (7× priroda, 5× led, zlato vždy 2800), dřív by polovina pokusů propadla. V okně Collection: Dunerake + Zephyrl → Breed šedý a nápověda `No free habitat spot…`; Vapurr + Dunerake → Breed fialový, klik dal vejce priroda za 200 zlata. Konzole bez chyb skriptu hry. **Nezkoušeno:** dotyk, dva klienti. Téhož dne pomocná relace potvrdila opravu posunu v Build na simulovaném iPhonu 16 (záznam 07:45 výše).

**20. 12. 08:05 · Claude · 0.32.0 · verze místa 8 v Robloxu** · Commit `aaba50b` vyvezený přes `git archive` do samostatné složky (aby Rojo nevzal rozdělaný soubor pomocné relace) a synchronizovaný do cloudové hry Element Isles: Rojo ukázal změnu právě pěti skriptů (Boj, Dominanty, Tvorove, Hud, Stavba), po přijetí jsou ve zdroji místa `Boj.moznosti`, `vejdouSe`, `bodGui`, `nejvicDole` a `HLADINA`. Play se skutečným profilem autora naběhl bez chyb skriptu (zlato 21 653, verze 0.32.0), **uloženo jako verze místa 8**. Zveřejnění nedělám, to provádí autor. Tlačítko nad osamělým záhonem v Build: Play, jeden klient, PC, okno 634 × 420, sestavení `073939`: osamělý záhon 40 × 40 (text se vejde), dva sousedící 17 × 16, habitat 42 × 40, žádný průnik. **Nezkoušeno:** záhony na simulovaném telefonu a trám brány nad jmenovkami vajec (běží v pomocné relaci).

## 20. 12. 2026 · 08:00 · Pomocná relace Claude · Tlačítka nad záhony na telefonu a vyšší vítací brána

**Jak:** Play ve vlastním procesu Studia, jeden klient. Záhony na kopii sestavení `073939` na simulovaném iPhonu 16 (733 × 391), dočasný profil s habitatem Earth (−22, −10), záhonem těsně u něj (−22, 0), dvěma sousedícími záhony (14, 20) a (22, 20) a osamělým záhonem (−20, 32). Obdélníky tlačítek z `AbsolutePosition` a `AbsoluteSize`, vybranou stavbu jsem poznal podle zlatého tlačítka. Brána na novém sestavení `074539`, čistý začátek: jmenovky vajec jsem promítl z rohů `BillboardGui` (6,5 × 2,4 studu, posun 6,5 nahoru), trám z 81 bodů podél spodních hran přes `WorldToScreenPoint`.

**Tlačítka nad záhony (iPhone 16, `073939`):**
- **Osamělý záhon:** 40 × 40 px, `Farm Plot` se vejde. Dotyk 2 px od levého i pravého okraje a 13 px pod středem ho vybral. Dotyk 2 px od rohu ne, roh je zaoblený.
- **Dva sousedící záhony** (středy 18 px od sebe): každé 18 × 18 px, bez průniku, text se nevejde. Dotyk na střed i 1 až 2 px od společné hrany vybral vždy ten záhon, na který jsem mířil. Je to méně než 24 px, neopravoval jsem.
- **Záhon u habitatu** (středy 22 px nad sebou): záhon 16 × 13 px, habitat 40 × 33 px, obdélníky se překrývají pruhem 16 × 1 px (y 88,5 až 89,5). Dotyk na střed záhonu i 2 px nad jeho spodní hranou vybral záhon, dotyk na střed habitatu i 3 px pod jeho horní hranou vybral habitat.
- Všechna tlačítka leží do 1,3 px od středu své stavby.

**Vítací brána (`shared/Prijezd.luau`, soubor mi svěřil Zed):** spodek trámu je o stud výš, 11,6 místo 10,6 (`Prijezd.VYSKA_TRAMU`), a s ním vrch sloupů, stříška a praporky. Šířka ani poloha se nemění. Sestavení `074539`, 62 shodných skriptů.

| Pohled | Spodek trámu nad jmenovkami | Vrch jmenovek | Mezera | Sloupky od jmenovek | Nápověda |
|---|---|---|---|---|---|
| iPhone 16, 733 × 391, před změnou | 99,0 | 93,0 | −5,9 px (překryv) | 12,5 px | 45–83 |
| iPhone 16, 733 × 391 | 86,7 | 93,0 | 6,3 px | 12,5 px | 45–83 |
| PC 634 × 420 | 97,5 | 104,2 | 6,8 px | 13,4 px | 49–90 |
| PC 844 × 420 | 97,5 | 104,2 | 6,8 px | 13,4 px | 49–90 |
| PC 1261 × 399 | 89,7 | 96,1 | 6,4 px | 12,8 px | 46–85 |
| PC 1894 × 742 | 216,5 | 228,6 | 12,1 px | 23,7 px | 68–124 |

- **Jmenovky:** trám ani sloupky do nich nezasahují v žádném z pěti pohledů.
- **Nápověda:** na širokém okně 1894 × 742 leží celá brána pod ní (stříška od 171, nápověda do 124). Na telefonu a v nízkých oknech PC je vršek brány za pruhem nápovědy (telefon: trám 68–89, nápověda do 83), stejně jako před změnou stříška. Nápověda se kreslí přes svět, takže její text brána zakrýt nemůže. Mezi nápovědou a jmenovkami je jen 10 až 14 px, trám se tam celý nevejde.
- Praporky brány se dál třepetají (výkyv 0,23 a 0,31 rad), sloupky nekolidují. Konzole bez chyby skriptu.
- Snímky `Brana-074539-iphone16.jpg`, `Brana-074539-pc.jpg` (844 × 420), `Brana-074539-siroke.jpg`.

**Pozor na okno Studia:** když jsem své okno zvětšil na celou obrazovku (`ShowWindowAsync`), dostalo se do popředí a postava se v něm začala hýbat skutečným vstupem z klávesnice a myši. Měření z toho pokusu jsem zahodil a okno dál měnil jen přes `SetWindowPos` bez aktivace na druhém monitoru.

**První další krok:** rozhodnout, jestli dva těsně sousedící záhony (18 × 18 px) stačí, nebo jim dát jedno společné větší tlačítko; potom skutečný telefon.

**20. 12. 08:20 · Claude · kamenná věž místo pohádkového hradu** · Zadání autora: hrad má být spíš věž, o něco menší, kamenná „jako z hor“, zarostlá, se skalami a stromky okolo, starší, ale ne zničená; jedno vejce nahoře, další místa na vejce si hráč přikoupí po stranách. `shared/Hrad.luau` je přepsaný: šedá věž přes cestu s cimbuřím (jeden zub chybí, jeden je ulomený), hnízdo na ochozu ve výšce 21 (dřív 26), břečťan a mech, střílny s teplým světlem, pochodně u průjezdu, roztřepený praporec a vlajka v barvě prvního vejce, dvě skály se smrčky a kapradím. Druhé a třetí hnízdo jsou boční vížky vlevo a vpravo; dokud nejsou koupené, leží tam zarostlý základ. Nové `Hrad.nahledHnizda` (hnízdo na římse pro obrázek v okně) a neviditelný díl `NestDoor` před průjezdem pro výzvu. Půdorys v pravidlech (`Config.HRAD`) se nemění, staré profily a stavby zůstávají. **Play, jeden klient, PC, sestavení z HEAD `08c71a0` + nový Hrad.luau:** 230 dílů se dvěma hnízdy (175 s jedním), 25 paprsků průjezdem bez zásahu, strop uprostřed 9 studů, vejce sedí v obou hnízdech, hotové vejce ve druhém hnízdě rozsvítilo kameny (`Sviti_2` = 5), konzole bez chyb skriptu, snímky zepředu a z boku vypadají jako kamenná věž. **Nezkoušeno:** první vejce donesené do brány, dotyk, dva klienti, starý profil se stavbou pod hradem (zúžený spodek). **Rozdáno pomocným relacím:** okno hnízd s obrázkem a výzvou u věže, farmy jako domečky se třemi úrovněmi, zarostlé překážky podle biomu. **Ve frontě od autora:** aréna jako stavba pro souboje, o něco větší ostrovy, zastavěné mosty mezi ostrovy, budova na křížení s časem podle vzácnosti.

## 20. 12. 2026 · 08:10 · Pomocná relace Claude · Farmy jako domečky se třemi úrovněmi

**Zadání autora (přes Zeda):** „ty farmy chci udělat jako domečky, které prostě postavím, a pak upgrady, má to třeba 3, a každý upgrade odemkne nové plodiny." Ceny určil Zed: úroveň 2 za 150 zlata, úroveň 3 za 600.

- **Co hráč uvidí:** farma je Farm House. Na stejném půdorysu 8 × 8 stojí vzadu domek a před ním pole se třemi řádky, cedulka se přesunula z rohu na konec levého řádku před domek. Úroveň 1 je kůlna se slaměnou střechou (7 dílů, 3,9 studu nad trávou), úroveň 2 stodola se sedlovou střechou a sudem (11 dílů, 4,75), úroveň 3 statek s komínem, silem a korouhví (18 dílů, 7,0). Celá farma má bez plodin 29, 33 a 40 dílů, s plodinou o 6 víc. Koliduje jen zeď domku a silo.
- **Pravidla:** `Plodiny.SEZNAM` má pole `uroven` (Berries 1, Melon 2, Pumpkin 3), ceny jsou v `Config.FARMA.VYLEPSENI = { 150, 600 }`. Vylepšuje zpráva `Farma(pořadí)` v `server/Systems/Budovy.luau`, sázení ověřuje úroveň ve `Farma.luau`. Profil: `zahony[i].uroven`, nová farma 1, záhon uložený bez úrovně 3 (`Plodiny.urovenFarmy`). Pole `farma` se při vylepšení nemění, čas dozrání zůstává.
- **Obrazovky:** karta v Build ukazuje hvězdičky, `Level N · Next level unlocks …` a Upgrade s cenou. V okně Farm je nad polem `Farm Lv N`, zamčená plodina má zámek a šedé neaktivní tlačítko `Farm Lv 2`. „Farm Plot" je v textech všude „Farm House".
- **Mimo zadaný seznam souborů:** jeden řádek v `shared/Sit.luau` (nová zpráva `Farma`) a typ `Stavby.Misto` dostal nepovinné `uroven`.
- **Výpočet v Pythonu (čte `Uroda.luau`):** rostliny sahají v ose Z nejdál na 0,7, střechy začínají na 0,9 až 1,0, tabulka cedulky je 0,6 až 0,7 před nimi. Díly domku do výšky ohrádky jsou nejméně 0,0 až 0,1 od vnitřní hrany rohových kůlů a 0,17 od příčky. Rostliny jsou 0,38 od přední příčky a 0,18 od bočních.
- **Play s jedním klientem na PC, vlastní Studio, sestavení 080042 a po úpravě kůlny 080602 (63 skriptů):** stavba zprávou i skutečným oknem Build (Farm House, klepnutí na ostrov, Build here: −40 zlata, úroveň 1). Vylepšení zprávou: 1000 → 990 (Berries) → 840 → 800 (Melon) → 200, čas dozrání melounu beze změny. Vylepšení tlačítkem Upgrade na kartě: 2000 → 1850 → 1250, třetí klepnutí na `Max level` nic. Odmítnuto: Melon na úrovni 1, Pumpkin na úrovni 2, vylepšení nad úroveň 3, s 10 zlata místo 600, s pořadím „a", 9, 1,5, 0 a bez pořadí, a hráč bez mazlíčka se 180 zlata. Starý profil se dvěma záhony bez `uroven` a rostoucí dýní a melounem: úroveň 3, `hotovo` beze změny; hodnota 7,9 oříznuta na 3. Klepnutí na šedé `Farm Lv 3` v okně Farm stav nezměnilo. Konzole bez chyb skriptů (jen cizí hláška o assetu 203785492).
- **Snímky:** `docs/T16-tri-urovne.jpg`, `T16-shora.jpg`, `T16-karta-v-build.jpg`, `T16-okno-farm-zamek.jpg`, `T16-okno-farm-uroven-1.jpg`.
- **Neověřeno:** dotyk a pruhy pro prst na telefonu, analyzátor `--!strict`, dva klienti (farma na cizím ostrově), přesun farmy s úrovní v Build a uložení na testovacím účtu. Tlačítko Upgrade neví o rezervě na první vejce: u hráče bez mazlíčka a vejce svítí, i když server odmítne (stejně se dnes chová stavba farmy).
- **První další krok:** [[Testy#T16 Farmy s úrovněmi|T16]] na telefonu a krok 9 (přesun), potom rozhodnout, jestli má být kůlna úrovně 1 ještě výraznější.

## 20. 12. 2026 · 08:10 · Claude (druhá pomocná relace) · 0.32.0 · Překážky podle biomu: Blossom a Frost mají vlastní sadu, potoky a zarostlé okolí

**Zadání autora (přes Zeda):** další světy mají být zarostlé, s kameny a potoky, které se kopou lopatou, a s jinými věcmi v každém biomu.

**Výsledek:** hotovo a v Play s jedním klientem na PC ověřeno. Pravidla se nezměnila: počet kusů, maska v `data.zony`, odměna 5 zlata, ceny a nářadí podle `Prekazky.druh(zona, kus)` jsou stejné, mění se jen vzhled a anglické jméno podle ostrova.

- **Co hráč uvidí:** Blossom má mechové balvany s kvítky, planou třešeň s popínavkou, potok s kameny a rákosím, kamennou lucernu s břečťanem, padlý třešňový kmen, hromadu okvětních lístků, růženín, pařez s kvetoucím výhonem, šípkové trní, zbytek staré zdi, pergolu s vistárií a potok s leknínem. Frost má ledové balvany, zmrzlou suchou borovici, závěj, skálu s rampouchy, zasněžený pařez, hromadu sněhových koulí, skálu s ledovými krystaly, ojíněnou kládu, zamrzlý potok, ledové kry a zmrzlý keř s bobulemi. Farmland má původní sadu.
- **Potoky:** kde v parcele leží dva kusy potoka (Blossom 11, 12, 13, Frost 20, 21, 22; kusy jsou 7,6 až 9,1 studu od sebe), koryta se natočí k sobě a hladina každého sahá do půli cesty, takže tvoří jeden tok. V ostatních parcelách je jeden krátký úsek. Po vykopání jednoho kusu druhý končí v půli cesty. Koryto je 0,4 studu vysoké a postava přes něj přejde (stav Running).
- **Zarostlé okolí:** každý kus má pod sebou plochu divokého porostu 7 × 7 (na Frostu sněhu) a kolem sebe 2 až 4 trsy, kapradí, kvítky, kamínky nebo sněhové jazyky. Plochy mají výšku podle druhu (0,07 až 0,2), takže se smějí překrývat a neproblikávají, a zůstávají pod podlahou habitatu. Okolí patří k modelu kusu a zmizí s ním.
- **Kód:** `shared/Prekazky.luau` (jména a nářadí po ostrovech, `Prekazky.popis(druh, ostrov)`, nové `Prekazky.potok(druh, ostrov)`, pátý nepovinný argument `soused` u `Prekazky.postavit`, funkce `farmland`, `blossom`, `frost`, `potok`, `okoli`) a `server/Systems/Uklid.luau` (`sousedPotoka`, text výzvy podle ostrova). `Zony.luau`, `Ploty.luau` ani `Texty.luau` jsem neměnil, jména druhů zůstávají v `Prekazky.luau`.
- **Sestavení:** `py tools/studio_test.py` prošel, 63 skriptů, `builds/Element-Isles-0.32.0-20261220-080517`.
- **Play (vlastní Studio, kopie sestavení, profil s `zony` o 24 hodnotách 63):**
  - Díly překážek při třech plných ostrovech: Farmland 473, Blossom 597, Frost 567, dohromady 1637 (dřív asi 843, tedy +794). Nejvíc 14 dílů na kus (Blossom), 13 na Frostu, 12 na Farmlandu. Celý svět má na serveru 7195 dílů, klient 7188.
  - Snímky: 121 za 2 s na každém ze tří ostrovů (60 za sekundu), okno 1500 × 980.
  - Paprsek a kolize: ze 1637 dílů jich koliduje a jde zasáhnout paprskem 180, vždy jen tělo překážky; žádný díl nemá `CanTouch`.
  - Text výzvy: všech 36 druhů má jméno svého ostrova a `Mine`, `Chop` nebo `Dig` podle nářadí (například `Dig / Creek`, `Mine / Old Ruins`, `Chop / Cherry Log`, `Dig / Frozen Brook`, `Mine / Frost Crystal`, `Chop / Frozen Pine`).
  - Úklid přes `Test:Invoke("uklid", …)`: devět kusů (tři nářadí na každém ostrově), pokaždé +5 zlata, model pryč i s okolím, `Stav` parcely 63 → 62 → 60 → 56.
  - Značky nářadí: na každém ostrově 16 značek (strop) a všechny odpovídají atributu `Nastroj` překážky pod nimi.
  - Po úklidu všeho (`zony` samé nuly) nezůstala v `Zones` žádná překážka ani díl okolí, jen ploty ostrovů.
  - Konzole bez chyby skriptu, jen známé `ContentId: rbxassetid://203785492`.
- **Snímky:** `docs/T15-biom-blossom.jpg`, `docs/T15-biom-blossom-potok.jpg`, `docs/T15-biom-frost.jpg`, `docs/T15-biom-frost-potok.jpg`, `docs/T15-biom-farmland.jpg`.
- **Testy:** do [[Testy#T15 Vzhled světa|T15]] přibyl krok 19.
- **Neměřeno:** dotyk na telefonu, dva klienti a kontrola typů ve Studiu (analyzátor mimo Studio není).
- **První další krok:** pohled autora na oba biomy; kdyby chtěl hustší porost, zvětšit plochu `Wild` nebo přidat trs na kus (každý trs je +48 dílů na ostrov).

## 20. 12. 2026 · 08:15 · Pomocná relace Claude · Okno Nests s kartami hnízd a výzva u věže

Zadání autora přes hlavní relaci: vejce se má dát do hnízda přes menu, „obrázek jak je hezky na hnízdě", boční hnízda se přikupují.

- **Co hráč uvidí:** okno **Nests** (dřív Castle) má vlevo tři karty. Velká karta hlavního hnízda ukazuje ve 3D náhledu vejce na hnízdě z větví na kamenné římse (`Hrad.nahledHnizda`), jméno druhu, pruh se zbývajícím časem a **Hatch!**. Dvě menší karty jsou boční hnízda: zamčené ukazuje holou římsu se zámkem a tlačítko `Unlock · 10 gems` (pak 30), odemčené prázdné má misku a **Shop**. Vejce se v náhledu kolébá, posledních 10 s víc, hotové poskakuje a karta má zlatý okraj. Karta More nests vpravo zmizela, zůstala rychlost hnízd, rada ke gemům a řádek balíčků. U věže je výzva **Nests / Hatchery** (E nebo klepnutí), která okno otevře.
- **Kód:** `client/Controllers/Hud.luau` (`postavitHrad`, `nahledHnizda`, typ `KartaHnizda`, `Hud.otevrit`), nový `client/Controllers/Hnizda.luau` (výzva u dílu `NestDoor`, jen vlastní ostrov, skrytá před prvním vejcem a s vejcem v náručí, obnovuje se po přestavbě věže), `shared/Texty.luau` (`HRAD = "Nests"`, `VEZ`, `HNIZDO_KUP_VEJCE`, `HNIZDO_HOTOVE`, `HNIZDO_ODEMKNOUT`, `hnizdoNejdriv`, `casLihnuti`, upravená `RADA_VYLIHNI`), `server/Systems/Tvorove.luau` (stav líhně posílá navíc celkový čas `cas`, jen pro pruh). O ceně a líhnutí dál rozhoduje server přes `Vylepsit("hrad")` a `Vylihnout`.
- **Sestavení:** `py tools/studio_test.py` prošel, 66 skriptů, `builds/Element-Isles-0.32.0-20261220-080934` (PC část na 080357, které se liší jen odsazením textu v tlačítku Unlock).
- **Play, jeden klient, vlastní Studio, PC 1894 × 742 (sestavení 080357):**
  - Obdélníky: karty 236 × 308, 190 × 150 a 190 × 150, pravý sloupec od x 442; žádný průnik mezi šesti bloky, žádný prvek mimo svou kartu, všechny texty `TextFits`.
  - Druh v náhledu: tři hnízda s Cindrake, Puddlefin a Mossback mají v náhledu vejce barvy 255,145,64, 75,133,222 a 152,205,86 a správné jméno. Zamčená karta má v náhledu 6 dílů (jen římsa), prázdná 19 až 30 (římsa s miskou), s vejcem 45.
  - Pohyb: běžící vejce se naklání do 4,8°, hotové do 5,4° a poskakuje o 0,45 studu.
  - Bez gemů: čtyři kliknutí (Unlock 2, Unlock 3, Upgrade, Hatch! u běžícího vejce) = 0 zpráv, gemy 0, `hrad` 0.
  - Se 40 gemy: Unlock u Nest 3 před Nest 2 nic; Unlock Nest 2 → jedna zpráva `Vylepsit("hrad")`, gemy 40 → 30; Unlock Nest 3 → jedna zpráva, 30 → 0, `hrad` 2.
  - Hatch! na kartě 2: výběr vodního habitatu, po potvrzení jedna zpráva `Vylihnout(2, 2)`, `lihen2` prázdné, `lihen` a `lihen3` beze změny, Puddlefin v habitatu 2.
  - Prázdné hlavní hnízdo: **Empty nest · buy an egg in the Shop**, tlačítko **Shop** přepne okno na Shop.
  - Výzva: nový hráč ji má vypnutou; po prvním vejci je ze vzdálenosti 6,5 studu vidět **Nests / Hatchery** a klávesa E otevře okno; s `nese = "vodni"` je vypnutá; na ostatních ostrovech žádná; po dvou přestavbách věže je ve světě právě jedna.
  - 120 snímků za 2 s s otevřeným oknem a třemi náhledy.
- **Play, simulovaný iPhone 16 (733 × 391, sestavení 080934):**
  - Klepnutí na výzvu u věže otevřelo okno. Karty 132 × 172 a 106 × 84 px, žádný průnik, texty `TextFits`.
  - Tlačítka 25 px vysoká mají pruh pro prst 7 px nad sebou a pod sebou přes celou šířku (dohromady 39 až 40 px). Na 080357 byl pruh u Unlock o 17 px užší kvůli odsazení textu, na 080934 je opravený.
  - Bez gemů: šest klepnutí na tlačítka a pruhy = 0 zpráv. Se 40 gemy: pruh pod kartou 3 nic, pruh pod kartou 2 koupil hnízdo (40 → 30), pruh nad kartou 3 koupil třetí (30 → 0).
  - Hatch! přes pruh nad tlačítkem karty 2: `Vylihnout(2, 2)` jednou, Puddlefin v habitatu 2.
  - 121 snímků za 2 s s otevřeným oknem (výkon PC, ne telefonu).
- **Konzole:** bez chyby skriptu, jen známé `ContentId: rbxassetid://203785492`.
- **Snímky:** `docs/Hnizda-080357-pc.jpg`, `docs/Hnizda-080934-iphone16.jpg`.
- **Testy:** [[Testy#T11 Hrad, hnízda a gemy|T11]] má upravené kroky 3, 4 a 8 a nové kroky 9 a 10.
- **Neměřeno:** dva klienti (host u cizí věže; ověřeno jen to, že výzva vzniká místně a jen u vlastní věže), skutečný telefon, balíčky gemů (id v `Config.GEMY.BALICKY` jsou 0), vejce v náručí a tlačítko Shop na telefonu (ověřeno jen na PC), kontrola typů analyzátorem.
- **První další krok:** T11 krok 10 se dvěma klienty přes `StudioTestService:ExecuteMultiplayerTestAsync(2, "x")`: host u věže majitele nesmí vidět výzvu.

### 20. 12. 2026 08:30 · Claude · nová vejce, modely arény a chovny, verze 9 v cloudu
- **Zadání autora:** vejce byla „moc uhlazená a obyčejná, bez textury" a v ruce malá; mazlíčci mají růst Baby → Junior → Adult krmením z farmy; aréna a budova na křížení.
- **Vejce:** nový `shared/Vajicko.luau` (`Vajicko.postavit(druh, misto, meritko)`), hranaté vejce ze sedmi vrstev s výstupky, pruh se zubky v barvě druhého živlu, skvrny a znaky živlu (žhavé praskliny, bubliny, mech a kořeny, pírka). Používá ho věž (`Hrad.luau`), stojany a nošení (`Start.luau`) i obrázky (`Obrazky.portret`). Měřítko v ruce 0,42 → 0,65, na stojanu 0,6 → 0,8.
- **Play, jeden klient, PC, sestavení 081051 (HEAD + soubory vejce, bez rozpracovaných změn ostatních):** deset druhů postaveno vedle sebe (39 až 44 dílů), vejce na stojanu 2,7 × 3,6 studu, v ruce 2,2 × 2,9, převzetí ze stojanu výzvou, odevzdání v bráně věže (`startHotov` true, `lihen.druh` ohnivy, model `Vejce_1` v hnízdě), obrázek vejce v okně Castle, konzole bez chyb skriptů.
- **Modely budov:** `shared/Arena.luau` (74 dílů, strana 22) a `shared/Chovna.luau` (96 dílů, strana 20) postavené skriptem na trávníku v Play, snímky v pořádku. Zatím jen vzhled, stavba v Build a pravidla jsou zadané pomocné relaci (aréna) a čekají (křížení).
- **Cloud:** kód z commitu ed6de3f (věž, brána, překážky podle biomu, modely budov, vejce) synchronizován přes Rojo z exportu HEAD do místa Element Isles, rozdíl odpovídal commitům od verze 8, zdroje ověřeny podle řetězců, krátký Play na profilu autora (věž 234 dílů, `NestDoor` je, konzole bez chyb skriptů), uloženo jako **verze místa 9**. Zveřejnění dělá autor.
- **Pomocné relace:** farmy s úrovněmi (T16) a okno Nests (T11) prošly v jejich Play a čekají v pracovní složce na společný commit s arénou, protože sdílejí `Hud.luau`, `Stavba.luau`, `Data.luau` a `Texty.luau`. Zadáno: aréna jako kupovaná stavba (T17), zastavěné mosty (T18), růst mazlíčka ve třech fázích (T19).
- **Neověřeno:** nová vejce na telefonu a se dvěma klienty, kolébání vejce v kartě okna Nests s novým modelem.
- **První další krok:** po hlášení o aréně sestavit pracovní složku, projít v jednom Play farmy, okno Nests a arénu dohromady, commitnout a uložit verzi 10.

## 20. 12. 2026 · 08:25 · Pomocná relace Claude · Aréna jako kupovaná stavba, bez ní se nebojuje

**Zadání autora (přes Zeda):** „na útočení vytvoř budovu aréna, kterou si musím koupit a postavit." Cenu 400 zlata určil Zed, vzhled je jeho `shared/Arena.luau` (beze změny).

- **Co hráč uvidí:** v Build je šesté tlačítko Arena. Bez arény okno Battle ukáže jednu kartu s mečem, `Build an Arena to battle · 400 gold` a tlačítkem Build Arena, které otevře Build rovnou se zeleným půdorysem 22 × 22. Postavená aréna má u brány výzvu Battle (E nebo klepnutí), která otevře okno Battle. Nápověda nahoře místo prvního souboje radí arénu postavit.
- **Pravidla:** `Config.BUDOVY.ARENA = 400`, `Stavby.ARENA = 22`, jedna na hráče, přesun zdarma, zbourat nejde, platí rezerva na první vejce. `Stavby.lze` hlídá kolizi arény s ostatními stavbami v obou směrech. `Souboje.zacit` bez `data.arena` nic nespustí. Stavbu a přesun řeší `Budovy.luau` zprávami `Postavit("arena", nil, o, x, z)` a `Presunout("arena", 1, o, x, z)`, model `Obsah.Arena` se staví znovu jen po změně místa (atribut `Misto`).
- **Profil:** `arena` (nil nebo místo) a `arenaZdarma` (aréna v zásobě). Profil uložený před arénou se pozná podle chybějícího `arenaZdarma`: s mazlíčkem nebo s vyhraným patrem dostane arénu zdarma přes `Stavby.mistoAreny` (nejdřív volná zem, potom vlastní neuklizená, nekoupená ne). Když místo není, zůstane `arenaZdarma = true` a hráč ji postaví za 0. Zed psal „patro > 1", použil jsem patro aspoň 1, aby o souboje nepřišel nikdo, kdo už vyhrál.
- **Mimo zadaný seznam souborů:** dva řádky ve zprávě `Stav` v `server/Systems/Tvorove.luau` (`arena`, `arenaZdarma`), nový `client/Controllers/ArenaVyzva.luau` (výzva u brány, stejný postup jako `Hnizda.luau`) a v `Hud.luau` tři řádky v `postavitMenu` pro tlačítko karty.
- **Navíc v Build:** náhled půdorysu už nejede za myší, když je myš nad spodní nabídkou. Dřív cestou k Build here ujel z místa, které hra sama našla, pod nabídku a tlačítko zhaslo. Tlačítko Upgrade farmy a tlačítka Farm House a Arena jsou neaktivní i tehdy, když by server odmítl kvůli rezervě na první vejce (žádost Zeda).
- **Play s jedním klientem na PC, vlastní Studio, sestavení 081513 a po dvou úpravách 082136 (69 skriptů):** nový hráč nemá arénu ani zásobu. Bez arény `SoubojStart` nic nespustil (0 zpráv `Souboj`). Stavba s 399 zlata odmítnuta, s 1000 postavena oknem (karta Battle, Build Arena, Build here): 1000 → 600, model 74 dílů a neviditelné dveře, 27 dílů koliduje. Odmítnuto: druhá aréna, přesun přes habitat, na necelé souřadnice, na ostrov, který hráč nemá, a s textem místo pořadí. Přesun oknem z (−16, −12) na (21, −14) zdarma, starý model zmizel. S arénou souboj zprávou i oknem proběhl: výhra v patře 1, +60 zlata, +1 gem, okno ukázalo patro 2. Klávesa E u brány otevřela okno Battle se seznamem. Rezerva: hráč bez mazlíčka se 420 zlata arénu nepostavil a tlačítko bylo neaktivní; se 180 zlata bylo neaktivní Upgrade farmy za 150.
- **Staré profily (zkušební profil s `arenaZdarma = "stary"`):** s mazlíčkem na uklizeném ostrově aréna na (−21, 0); jen s první parcelou na (15, −15); se všemi parcelami plnými překážek na (15, −11) mezi překážkami; pokaždé `Stavby.lze` na tom místě vrací true. S jedinou parcelou zastavěnou habitatem zůstala v zásobě a stavba oknem pak stála 0 (zlato 50 → 50). Bez mazlíčka a patra 0 nic, s patrem 1 aréna. Uložené `arenaZdarma = true` se samo nepostaví, uložená aréna na ostrově, který hráč nemá, se změní na zásobu, platná uložená aréna stojí na svém místě.
- **Dodatek k farmám (T16 krok 9, ověřeno 08:12 na sestavení 080602):** přesun farmy zprávou zachoval úroveň 2 i rostoucí meloun se stejným časem, přesun přes jinou farmu server odmítl. Postava prošla brankou do pole a zastavila se o zeď statku.
- **Konzole:** bez chyb skriptů v obou bězích (jen cizí hláška o assetu 203785492).
- **Snímky:** `docs/T17-battle-bez-areny.jpg`, `T17-umisteni.jpg`, `T17-build-s-arenou.jpg`, `T17-karta-areny.jpg`, `T17-arena.jpg`, `T17-battle-s-arenou.jpg`.
- **Neověřeno:** dotyk na telefonu (výzva klepnutím, šest tlačítek v řádku staveb), dva klienti (host u cizí arény), uložení na testovacím účtu, analyzátor `--!strict`, třetí stupeň hledání místa (aréna na vlastní zemi přes překážku) se v žádném zkoušeném profilu nepoužil.
- **Nález k modelu:** postava vyleze po kamenném stupni pro diváky (0,9 studu) na korunu boční zdi a přejde ji. Hře to nevadí, jen zeď arénu neuzavírá.
- **První další krok:** [[Testy#T17 Aréna|T17]] kroky 7 a 10 na telefonu a testovacím účtu, potom budova na křížení.

## 20. 12. 2026 · 08:35 · Claude (druhá pomocná relace) · 0.32.0 · Zastavěné mosty mezi ostrovy a sněhové plochy s lemem

Zadání autora: „mezi islandama bych udělal nějaké jako mosty, které budou zastavěné a musíš se přes to prouklízet a prokupovat." Čísla určil Claude (hlavní relace): most na Blossom 3 úseky za 100, 150 a 250 zlata, most na Frost 4 úseky za 300, 400, 550 a 750, v každém úseku 3 překážky.

- **Co hráč uvidí:** most na další ostrov stojí od začátku a je zavalený překážkami ve stylu ostrova, ke kterému vede. Za mostem je ostrov vidět jako náhled. Každý úsek má u zábradlí ceduli s cenou a přes most provaz s praporky. Úsek se koupí výzvou u cedule, uklidí nářadím kus po kusu (+5 zlata za kus) a po posledním úseku se ostrov odemkne s konfetami a nápisem `Blossom unlocked!`.
- **Jakou volbu získal:** ostrov se neplatí najednou. Hráč se rozhoduje, jestli zlato dá do dalšího úseku mostu, do parcely nebo do stavby, a k mostu musí dojít.
- **Kód:** nový `shared/Mosty.luau` (pravidla, místa kusů, cedulí a zábran), `Config.MOSTY`, pole `mosty` v profilu (`Data.luau`: typ, nový profil, načtení přes `Mosty.nacist`). `Uklid.luau` má jednu funkci na překážku s výzvou, jednu na ceduli a jeden úklid pro parcely i úseky mostu; mostovku, náhled dalšího ostrova a úseky staví `postavitMosty`. `Krajina.most` je veřejná a `Krajina.ostrov` už most nestaví; `Krajina.cedule` umí užší desku. `Prekazky.postavit` má variantu okolí pro most. `Tvorove.luau` už ostrov neprodává (zpráva `Odemknout` nic nedělá) a posílá `mosty` ve stavu. `Stavba.luau` ukazuje `Clear the bridge: 1/3` místo koupě, `Hud.luau` má radu k mostu, `Texty.luau` nové anglické texty.
- **Staré profily:** kdo ostrov má, má jeho most celý uklizený a nic neplatí znovu. Most celý uklizený bez ostrova (uložení uprostřed) dá ostrov při načtení.
- **Play, jeden klient, PC, vlastní Studio, sestavení `builds/Element-Isles-0.32.0-20261220-083050`** (koupě a úklid přes skutečné výzvy v klientovi, průchod mostem na Blossom na sestavení 081800 a mostem na Frost na 082259, mezi nimi se měnila jen zábrana a cedule):
  - Nový hráč: `mosty` = sedm −1, tři úseky, mostovka a náhled Blossomu stojí. Bez mazlíčka cedule `Hatch your first pet first` a žádná výzva.
  - Zábrana: postava se zastavila 1 až 2,5 studu před ní ze středu, z pláže vedle mostu, z vody u prvního i třetího úseku a při skákání přes zábradlí. První verze měla jen tenkou zeď a z pláže se dala obejít, proto je nekoupený úsek zavřený celý.
  - Koupě: s 99 zlata nic, s 1000 zlata 1000 → 900, konfety, tři výzvy Chop / Dig / Mine, tři značky nářadí. Druhý úsek mimo pořadí výzvu nemá.
  - Úklid: z 35 studů a krátkým držením nic; tři kusy 900 → 905 → 910 → 915, stav 7 → 6 → 4 → pryč, `Bridge part cleared!`.
  - Most na Blossom celý: po třetím úseku `Blossom unlocked!`, konfety, `zony` má 16 čísel, `mosty` = 0, 0, 0, −1, −1, −1, −1, ostrov s plotem stojí, postava došla po mostě na Blossom (x 469).
  - Most na Frost celý: 1999 zlata → 59 po čtyřech úsecích (−2000, +60 za dvanáct kusů), `Frost unlocked!`, oba ostrovy stojí, postava přešla oba mosty až na Frost.
  - Staré profily: 3 ostrovy bez `mosty` → sedm nul a žádný úsek; 2 ostrovy → 0, 0, 0 a čtyři −1; 1 ostrov → sedm −1; most hotový a ostrov chybí → 16 zón; rozpracovaný most (0, 5, −1) zůstal; nesmysl v poli → −1; tři ostrovy s uloženými −1 → nuly.
  - Build: u zamčeného Blossomu štítek `Clear the bridge: 0/3` a rada o mostě, náhled jen jeden (serverový). Horní nápověda `The bridge to Blossom is blocked…` se ukázala s 1000 zlata a s 99 ne.
  - Díly: úseky mostu na Blossom 130 dílů (17 s kolizí), na Frost 176 (24), mostovka 43, náhled ostrova 176 bez kolizí, nejvíc 13 dílů v kusu. 120 a 121 snímků za 2 s u obou mostů. Konzole bez chyb skriptu (jen známá hláška o assetu 203785492).
  - Sníh na Frostu: plocha pod kusem má barvu 184, 212, 240 a lem 132, 190, 234 o 0,03 nižší; na snímku je na bílé zemi čitelná. 48 ploch a 48 lemů na plném Frostu.
- **Snímky:** `docs/T18-most-blossom.jpg`, `T18-most-frost.jpg`, `T18-build-stav-mostu.jpg`, `T15-biom-frost-lem.jpg`.
- **Neověřeno:** host na mostě se dvěma klienty (úklid jde stejnou funkcí jako u parcel, které se dvěma klienty prošly; výzvu ke koupi schovává klient podle stejného atributu `Majitel`), dotyk na telefonu, uložení na testovacím účtu, analyzátor `--!strict`.
- **Nálezy:** zkušební profil, který ubere ostrovy, nechá skutečný ostrov stát vedle náhledu (`Tvorove.obnovitOstrov` ostrovy jen přidává); skutečný profil ostrovy neztrácí. Na mostě na Frost jsou kusy 2,8 studu od sebe, hra proto někdy nabídne výzvu sousedního kusu; uklidit jde kterýkoli.
- **První další krok:** [[Testy#T18 Zastavěné mosty|T18]] krok 10 se dvěma klienty, potom dotyk.

## 20. 12. 2026 · 08:42 · Claude (druhá pomocná relace) · 0.32.0 · Dva klienti: host na mostě, u věže a u arény

Místní server se dvěma klienty (`StudioTestService:ExecuteMultiplayerTestAsync(2, "x")` z Edit, vlastní Studio), sestavení pracovní složky `builds/Element-Isles-0.32.0-20261220-083556`. Majitel Player1 na zkušebním profilu (mazlíček, 1000 zlata, aréna, čtyři uklizené parcely), host Player2 přijel přes přístav zprávou `Cestovat("navsteva")`. Měřeno skripty na serveru a v obou klientech, bez snímků.

- **[[Testy#T18 Zastavěné mosty|T18]] krok 10, host na mostě (prošlo):** majitel koupil první úsek (1000 → 900). Host uklidil všechny tři kusy přes výzvu, kterou mu hra ukázala: host 100 → 105 → 110 → 115, majitel 900 → 915, u hosta nápis `Player2 helped! +5 gold each`. Po třetím kusu úsek zmizel oběma a druhý úsek nabídl koupi.
- **Host nekoupí (prošlo):** výzva `Buy` u druhého úseku se hostovi po přiblížení vypnula. Když si ji klient zapnul násilím a podržel, server nekoupil nic (stav −1, zlato hosta 115).
- **Host neprojde (prošlo):** po mostě došel na x 64,9 (zeď koupeného úseku je na 66,5), od konce koupeného úseku dál nic, z vody vedle druhého úseku zůstal ve vodě (z 8,2, zábrana sahá do 6,5).
- **Stejný stav (prošlo):** majitel i host vidí `Bridge_1` pryč a druhý a třetí úsek se stavem −1; server má `mosty` = 0, −1, −1, −1, −1, −1, −1.
- **[[Testy#T11 Hrad, hnízda a gemy|T11]] a [[Testy#T17 Aréna|T17]], výzvy na cizím ostrově (prošlo):** majitel má u věže `NestDoor/NestPrompt` „Nests" a u arény `ArenaDoor/ArenaPrompt` „Battle", obě zapnuté. V klientovi hosta na ostrově majitele žádná z nich není.
- **Nový zkušební příkaz:** `Test:Invoke("uklid", { most = 2, kus = 1 })` uklidil kus koupeného úseku (stav 7 → 6, +5 zlata), u nekoupeného úseku vrátil `kus se nepodarilo uklidit`. Zpráva `Odemknout` je ze `Sit.luau` pryč.
- **Konzole:** server a majitel bez chyb. U hosta 13 chyb z vnitřních skriptů Robloxu (`CoreGui … PlayerPermissionsModule: Invalid value for enum CreatorType`), žádná ze skriptů hry.
- **Neměřeno:** dotyk, host u cizí chovny.

## 20. 12. 2026 · 08:45 · Pomocná relace Claude · Chovna: kupovaná budova na křížení s čekáním podle vzácnosti

**Zadání autora (přes Zeda):** „budovu na breedovani postavit nějakou pěknou, kde dáš mazlíčky a musíš počkat", čas podle vzácnosti kombinace. Pravidla `shared/Krizeni.luau` a model `shared/Chovna.luau` připravil Zed (beze změny), já je zapojil. Cenu 300 zlata určil Zed.

- **Co hráč uvidí:** v Build je sedmé tlačítko Breeding Den. V Collection je místo výběru rodičů tlačítko Breed, které otevře nové okno Breed (bez dlaždice v dolní liště, otevírá ho i výzva u chovny). Bez chovny je v něm karta se srdcem a tlačítkem Build Den. S chovnou hráč vybere dva mazlíčky, uvidí šance na druhy v barvě vzácnosti, zaplatí 200 a čeká: okno ukazuje `Breeding… 59s` bez druhu, v chovně stojí podoby rodičů a stoupají srdce. Po čase leží v hnízdě svítící vejce, dlaždice Collection má vykřičník a Collect egg (tlačítko nebo výzva u chovny) ho pošle do volného hnízda věže.
- **Pravidla:** `Config.BUDOVY.CHOVNA = 300`, `Stavby.CHOVNA = 20`, jedna na hráče, přesun zdarma, platí rezerva na první vejce, kolize se vším včetně arény v obou směrech. `Tvorove.krizit` chce chovnu a žádné běžící křížení, výsledek losuje hned přes `Krizeni.vyber` a uloží `data.krizeni = { a, b, druh, konec, cas }`; nová zpráva `VyzvednoutVejce` volá `Tvorove.datVejce` a záznam smaže, jen když se vejce vešlo. Klient se druh dozví až u hotového vejce. Konec čekání hlídá smyčka v `Budovy.start` (jednou za sekundu), která postaví vejce do modelu a pošle stav.
- **Rozhodnutí, která jsem udělal sám:** losuje se nejdřív z druhů, které mají už teď kde bydlet (zachovává opravu z dotyku z 20. 12.); když se nevejde žádný, třeba kvůli plným hnízdům, losuje se ze všech a vejce počká v chovně. Okno ukazuje šance stejným pravidlem. Hledání místa pro darovanou budovu je teď obecné (`Stavby.mistoBudovy`), chovna zkouší nejdřív pravou stranu ostrova, aréna levou. Tlačítka Pick z Collection jsou pryč, šedé `Grows up at Lv 4` u mláděte je v okně Breed.
- **Soubory:** `shared` Config, Stavby, Sit (zpráva `VyzvednoutVejce`), Texty; `server/Systems` Data, Budovy, Tvorove (`krizit`, `vyzvednout`, stav); `client` Stavba.luau, Obrazky.luau (jedna ikona srdce `Krizeni`), Controllers/Hud.luau (`postavitSbirku`, nové `postavitKrizeni`, `Hud.vyzvaChovny`, zapojení v `postavitMenu`), nový Controllers/ChovnaVyzva.luau. Rozpracovaný stav z 08:37 je v commitu 8c85473, oprava portrétů a větší text čekání v `Hud.luau` zatím ne.
- **Play s jedním klientem na PC, vlastní Studio, sestavení 083420 a po opravě 083908 (70 skriptů):** nový hráč nemá chovnu ani zásobu. Bez chovny `Krizit` nic nezměnil. Stavba oknem (Collection, Breed, Build Den, Build here): 1000 → 700, model 97 dílů a dveře, 11 koliduje. Odmítnuto beze změny stavu: `Krizit` se stejným mazlíčkem, s mládětem, s neexistujícím, s textem a s necelým číslem, předčasné vyzvednutí, druhá chovna, přesun přes habitat, na ostrov, který hráč nemá, a s textem místo pořadí, křížení se 199 zlata, stavba s 299 zlata, stavba přes arénu, přesun arény přes chovnu, stavba hráče bez mazlíčka se 320 zlata. Křížení oknem Cindrake × Puddlefin: 700 → 500, výsledek Vapurr (Uncommon), čekání 60 s, v modelu dva rodiče a 9 dílů srdcí; druhé křížení během čekání odmítnuto. Přesun během čekání zachoval rodiče i čas. Po 60 s bez zásahu: model `Egg`, atribut `Vejce`, výzva `Collect egg`, vykřičník na Collection, tlačítko v Collection `Collect egg`. S plným hnízdem okno `All castle nests are busy…`, tlačítko šedé a server odmítl; po uvolnění Collect egg poslal vejce do hnízda (líhnutí 120 s) a chovna byla prázdná. Šance Vapurr × Dunerake s volným hnízdem: Magmaw 30 % Rare, Voltail 20 % Epic, Bloomtail 50 % Uncommon (Frostnip nemá kde bydlet); s plným hnízdem všechny čtyři 25, 17, 42 a 16 %, křížení se spustilo (1000 → 800). Klávesa E u chovny s hotovým vejcem ho poslala do hnízda; když chybělo místo v habitatu, otevřela okno s `No free habitat spot…`.
- **Staré profily (zkušební profil s `chovnaZdarma = "stary"`):** dva mazlíčci na uklizeném ostrově chovna (20, −13) a aréna (−21, 0); ostrov plný překážek chovna (41, 1) a aréna (15, −14), překážky pod oběma zmizely (zóny 61, 63, 32, 63, 54, 63, 60, 63); pokaždé `Stavby.lze` vrací true. Jeden mazlíček nic. Uložená zásoba se sama nepostaví a stavba ze zásoby stála 0 (zlato 50 → 50, v Build `Breeding Den · Free`). Uložená chovna s běžícím křížením pokračuje, záznam s neznámým druhem se zahodil, konec o den později se zkrátil na 59 s, chovna na ostrově, který hráč nemá, se změnila na zásobu.
- **Nalezeno a opraveno:** první sestavení při klepnutí na Pick ničilo portréty v seznamu (chyba `The Parent property of Art is locked`, pořadí v `prekreslit`). Po opravě portréty zůstávají a konzole je bez chyb skriptů.
- **Snímky:** `docs/T20-breed-bez-chovny.jpg`, `T20-build-s-chovnou.jpg`, `T20-chovna.jpg`, `T20-sance.jpg`, `T20-breed-bezi.jpg`, `T20-chovna-rodice.jpg`, `T20-chovna-vejce.jpg`, `T20-hotovo-bez-mista.jpg`.
- **Neověřeno:** telefon (sedm tlačítek v řadě staveb má na malém okně drobný text, výzva klepnutím, okno Breed dotykem), dva klienti (host u cizí chovny), uložení na testovacím účtu, čekání 150 a 300 s v reálném čase, vylíhnutí vejce z chovny do habitatu, analyzátor `--!strict`.
- **První další krok:** [[Testy#T20 Chovna a křížení|T20]] kroky 2, 4 a 5 na simulovaném telefonu.

## 20. 12. 2026 · 08:50 · Pomocná relace Claude · Růst mazlíčka: Baby, Junior a Adult podle úrovně

**Zadání autora:** „z vajíčka lýhneš mazlíčky, kteří pak jsou jako baby level, pak junior level a pak dospělý level, ale ty je musíš vykrmit a to krmení farmíš". Čísla určila vedoucí relace: Baby úrovně 1 až 3, Junior 4 až 6, Adult 7 až 10.

- **Co hráč uvidí:** mládě po kolena s velkou hlavou a očima bez ozdob, juniora v dnešní podobě po pás a dospělého k hrudi s rohy, ostny, většími křídly, druhým ocasem, kly nebo květem. Nad mazlíčkem je `Baby Cindrake · Lv 2`. V Collection má každý řádek portrét podle fáze, pruh do další fáze a `2 levels to Junior`. Když krmení posune mazlíčka přes hranici, nový model se nafoukne, vyletí částice a nad ním se ukáže `Cindrake grew into a Junior!`. Mládě se nekříží, v okně Breed má šedé `Grows up at Lv 4`.
- **Kde to je:** `Config.TVOROVE.FAZE = { 1, 4, 7 }`, `Druhy.faze`, `Druhy.dalsiFaze`, `Druhy.postupFaze`, `Druhy.LEVEL_KRIZENI`. Podoby skládá `StudsPets.create(id, podlaha, krok, faze)` z jednoho modelu: mláděti ubere ozdoby a zmenší tělo, dospělému přidá díly z tabulky `dospeli` a zvětší křídla, hřeben a ocas. Velikost v `Tvorove.luau`: krok 0,12, 0,16 a 0,2 studu podle fáze a 3 % na úroveň uvnitř fáze. Server v `Tvorove.krizit` odmítne rodiče pod úrovní 4 dřív, než strhne zlato. Efekt růstu je v `Controllers/Efekty.luau` (atribut `Roste` na modelu) a `PohybMazlicka.luau`, zvuk v `Zvuky.luau`, rozestupy podle velikosti v `Prochazka.luau` (atribut `Polomer`). Do profilu se nic neukládá.
- **Výpočet:** port skládání fází do Pythonu prošel všech 30 podob, každý díl je spojený s tělem.
- **Build:** `tools/studio_test.py` prošel, 70 skriptů, sestavení 082633, 083737 a 084344.
- **Galerie v Edit (082633):** 10 druhů ve třech fázích vedle sebe. Výšky mládě / junior / dospělý ve studech: Cindrake 1,42 / 2,29 / 3,17, Puddlefin 1,33 / 2,07 / 2,71, Mossback 1,09 / 2,01 / 2,84, vzdušný 1,42 / 2,21 / 2,91, Vapurr 1,43 / 2,23 / 2,93, Magmaw 1,10 / 2,27 / 3,25, bleskový 1,36 / 2,36 / 3,24, Bloomtail 1,52 / 2,37 / 3,12, Frostnip 1,13 / 1,96 / 2,73, Dunerake 1,57 / 2,50 / 3,30. Počty dílů například Cindrake 34 / 47 / 54, Puddlefin 42 / 45 / 48, Frostnip 31 / 36 / 40. Nejširší dospělý je bleskový, 4,06 studu.
- **Play, jeden klient, vlastní Studio, PC 1894 × 742 (082633):** 12 mazlíčků na úrovních 1 až 10 dostalo správnou fázi a štítek. Collection: 12 řádků, všechny texty se vešly, mládě mělo neaktivní `Grows up at Lv 4`. Feed z úrovně 3 na 4: model se vyměnil, hlava rostla 0,75 s z 0,97 na 1,54 a ustálila se na 1,44 studu, tři zdroje částic a text `Cindrake grew into a Junior!`. Feed ze 6 na 7: totéž s `Cindrake grew into an Adult!`. Křížení s mládětem poslané přímo: tři žádosti, zlato 5000 → 5000, žádné vejce. Dva junioři: 5000 → 4800 a vejce Vapurr. Chůze 10 s: 600 snímků, čtyři mazlíčci ve vodním výběhu ušli 12 až 15 studů a drželi rozestup, ve vzdáleném zemním výběhu 2 až 5 studů. Pozdrav: mládě, junior i dospělý vyskočili 0,71 až 0,72 studu a vrátili se na zem. Čtyři dospělí úrovně 10 ve výběhu 26 studů: středy nejblíž 3,34 studu, nejdál 12,04 studu od středu včetně obrysu (plot je na 13). Dva dospělí ve výběhu 18 studů: nejdál 6,77 (plot na 9). Díly mazlíčků nejsou pevné (0 ze 104). Nápověda: bez farmy rada stavět farmu, s farmou `Feed your baby with food from the farm…`, s jídlem `You have food! Open Collection and feed your baby so it grows up.` Vejce v kartě Nests se s novým modelem dál kolébá (náklon do 3°). 121 snímků za 2 s s otevřeným oknem, konzole bez chyb skriptů.
- **Play na simulovaném iPhonu 16, 733 × 391 (083737 a 084344):** Collection má u Feed pruhy pro prst nad a pod tlačítkem, 11 řádků bez překryvů, texty se vešly. Klepnutí do pruhu pod Feed nakrmilo jednou (3 → 4, model juniora). Feed ze 6 na 7 ukázal `Adult Cindrake · Lv 7` a `Fully grown`. Okno Breed: mládě šedé bez pruhů, dvě klepnutí nic nevybrala; junior a dospělý šli vybrat, portréty byly podle fáze, šance `Cindrake 73 %` a `Magmaw 27 %`, Breed strhl 200 zlata a spustil křížení. Tři přímé žádosti s mládětem: zlato beze změny. 120 snímků za 2 s, konzole bez chyb skriptů.
- **Nalezeno cestou:** sestavení 083737 mělo v okně Breed chybu `The Parent property of Art is locked` po klepnutí na Pick. Pracovní složka ji už měla opravenou relací s chovnou a na 084344 se neopakovala.
- **Odchylky od zadání:** `Grows up at Lv 4` je na dvou řádcích. Zpráva o růstu je plovoucí text nad mazlíčkem, hra nemá oznámení v HUD. Seznam v Battle ukazuje portréty juniora. Výběh 18 studů má jen dvě místa, čtyři dospělí jsou až ve výběhu 26 studů. Starý mazlíček úrovně 10 vyrostl z 2,6 na 3,2 až 3,5 studu, úrovně 1 se zmenšil z 1,8 na 1,1 až 1,6. Rada bez farmy má nový text `Your baby is hungry! Open Build and add a farm house to grow food.`
- **Snímky:** `docs/T19-faze-rada1.jpg`, `T19-faze-rada2.jpg`, `T19-faze-detail1.jpg`, `T19-faze-detail2.jpg`, `T19-vybeh-pc.jpg`, `T19-collection-pc.jpg`, `T19-collection-iphone16.jpg`, `T19-breed-iphone16.jpg`.
- **Neověřeno:** zvuk růstu poslechem, portréty v Battle v Play, dva klienti (růst cizího mazlíčka očima hosta), skutečný telefon, uložení na testovacím účtu, analyzátor `--!strict`.
- **První další krok:** [[Testy#T19 Růst mazlíčka|T19]] krok 4 se dvěma klienty: host u cizího výběhu má vidět výměnu modelu a zprávu o růstu.

### 20. 12. 2026 09:00 · Claude · společný Play, commity 8c85473 a 2b1fa35, verze 10 v cloudu
- **Co je nové ve hře:** farmy jako domečky se třemi úrovněmi (T16), okno Nests s obrázky hnízd a výzvou u věže (T11), aréna za 400 zlata, bez které se nebojuje (T17), zavalené mosty místo tlačítka pro koupi ostrova (T18), fáze mazlíčka Baby/Junior/Adult (T19), chovna za 300 zlata s čekáním podle vzácnosti (T20, pravidla v `shared/Krizeni.luau`), pohyb plamenů arény a srdcí chovny (`Controllers/Pohyby.luau`). Práce tří pomocných relací a moje; jejich měření jsou v záznamech 08:10 až 08:50 výše.
- **Společný Play snímku pracovní složky, jeden klient, PC, sestavení 083520:** krmení 3 → 4, vylepšení farmy 150 a meloun 40, aréna 400, chovna 300, křížení 200 (zlato 3000 → 1910), křížení bez chovny odmítnuto beze změny zlata, v chovně podoby rodičů a srdce, čas 60 s pro Vapurra, okna Nests, Farm, Collection a Battle se otevřela, konzole bez chyb skriptů. Commit 8c85473 je přesně tento snímek.
- **Play kandidáta na verzi 10, jeden klient, PC, sestavení 084822 (8c85473 + šest souborů s opravami):** Collection ukazuje fázi a pruh do další, v okně Breed je mládě šedé „Grows up at Lv 4", Pick dvou mazlíčků nechá portréty a ukáže „Vapurr 100% Uncommon", Breed 3000 → 2800 a „Breeding… 58s", úklid nekoupeného úseku mostu přes zkušební háček odmítnut, konzole bez chyb skriptů. Commit 2b1fa35.
- **Cloud:** export commitu 2b1fa35 synchronizován přes Rojo do místa Element Isles, 15 kontrol zdrojů podle řetězců prošlo. Krátký Play na profilu autora: starý profil dostal arénu zdarma na (−21, 0) a chovnu na (27, 0), čtyři farmy mají úroveň 3, mosty jsou zavalené (má jeden ostrov), dva mazlíčci úrovně 1 jsou Baby, zlato 21 653 beze změny, konzole bez chyb skriptů. Uloženo jako **verze místa 10**. Zveřejnění dělá autor.
- **Neověřeno:** dotyk u arény, chovny, farem a mostů (běží u pomocné relace), dva klienti u mostů, věže a arény (běží), skutečný telefon, uložení na testovacím účtu, čekání 150 a 300 s v chovně v reálném čase, průchod nového hráče celou novou hrou (běží).
- **Rozpracováno v pracovní složce (necommitnuto):** větší ostrovy s měřítkem 1,2 (T21), řada staveb v Build pro telefon, fáze rodičů v chovně a kolébání vejce v chovně.
- **První další krok:** po hlášení o větších ostrovech sestavit pracovní složku, projít starý profil autora a nového hráče, commitnout a uložit verzi 11.

## 20. 12. 2026 · 09:00 · Claude (druhá pomocná relace) · 0.32.0 · Větší ostrovy: měřítko 1,2 a přepočet starých profilů

Zadání autora: „ve finále ještě o trochu větší ten Farmland a celkově islandy, protože nechci, aby věci byly scvrknuté, ale nepřeháněl bych to." Měřítko 1,2 určil Zed.

- **Co se změnilo:** `shared/Obrys.luau` má obrys domovského ostrova × 1,2 (tráva 59 až 86 studů od středu), `Obrys.DALSI = 62` pro Blossom a Frost, a nové `SVET = 2`, `MERITKO = 1.2`, `PLAZ_DALSICH`, `S_PLAZI` a `Obrys.breh`. `Config`: `POLOMER_PLAZE` 66 → 77, `SPAWN_OD_STREDU` 53 → 64, `HRAD.Z` −34 → −45 (věž zůstává 19 studů od místa příchodu), vzdálenosti ostrovů 144 → 165 a 280 → 321 (mosty mají dál 48 a 46 studů). `Zony`: řady −5, 18, 41 a −12, 11, 34, volný trávník do x 52. Konce mostů počítá `Mosty.kraj` z obrysu. Napevno psané poloměry zmizely z `Krajina.ostrov`, `Svet.postavitOstrov` (konec cesty, lucerny), `Dominanty` (posun k novému břehu), `Zivot`, `Pocasi`, `Pohyby`, `Drobnosti` a z kamery v `Stavba.luau`: příští změna velikosti se dělá jen v `Obrys` a ve vzdálenostech v `Config`.
- **Staré profily:** profil má nové pole `svet`. Profil bez něj se při načtení jednou přepočítá: x a z každého habitatu, farmy, arény i chovny × 1,2 se zaokrouhlením (`Stavby.zvetsitMisto`), potom `Stavby.poZvetseni` posune stavbu, která by stála přes břeh, cestu, věž nebo jinou stavbu, na nejbližší volné místo (stejné hledání jako `vyhnoutHradu`). Kde místo není, stavba zůstane; o žádnou hráč nepřijde. `Stavby.lze` dostalo nepovinný poslední parametr `strana` (původní malý habitat se zkouší ve své velikosti).
- **Play, jeden klient, PC, vlastní Studio, sestavení `builds/Element-Isles-0.32.0-20261220-085013`, zkušební profil:** [[Testy#T21 Větší ostrovy|T21]] kroky 1 až 13.
  - Start: příchod na z −64, stojany na −57, věž na −45; vejce od stojanu přes bránu do hnízda prošlo (`startHotov = true`, `lihen` s druhem `ohnivy`). Pro první habitat je na startu 110 míst v mřížce po 2 studech.
  - Parcely: 48 překážek na Farmlandu, 48 na Blossomu a 48 na Frostu, pod každou tráva, výškový rozdíl 0. Devět kusů na mostě leží na prknech.
  - Stavba: habitat na (63, 26) postaven, na (67, 28) a ve vodě odmítnut; pod pěti body půdorysu tráva.
  - Okraj: 15 342 bodů uvnitř obrysu, žádný bez trávy. Pláž je kolem celé trávy ve 180 směrech. Postava se zastavila na x 72,7 u plotu (tráva končí na 75,6).
  - Mosty: úsek 1 koupen výzvou (5000 → 4900), tři úseky uklizeny (4915, 4930, 4945), po třetím `zony` 16 čísel a ostrov Blossom v `Islands`. Přechod postavou z Farmlandu na Blossom a z Blossomu na Frost: výška 2,98 až 3,12, bez propadnutí.
  - Moře: z 149 dílů kulis žádný přes břeh, nejmenší odstup 59,5 studu; přístav 236 studů.
  - Starý profil A (4 habitaty na ostrovech 1 a 3, 2 farmy, aréna, chovna na Blossomu, 3 mazlíčci, rostoucí plodina): všech 8 staveb přesně × 1,2, všechny platné, 0 posunů, 0 překryvů, mazlíčci bydlí dál ve svých habitatech, plodina zůstala.
  - Starý profil B (záměrně ve věži, za břehem, na cestě, dvě na stejném místě, farma ve vodě, aréna přes farmu, chovna za břehem; 10 staveb): po načtení 10 staveb, všechny platné, 9 posunuto, 0 překryvů, pod každou tráva.
  - Profil ve světě 2: souřadnice beze změny.
  - Díly a snímky (stejný profil se třemi uklizenými ostrovy): svět 5494 → 6032 dílů (prázdný ostrov 445 → 503, je jich devět), domovský ostrov s obsahem 1531 → 1605, Blossom 176 → 186, Frost 175 → 185. 181 a 180 snímků za 3 s. Konzole: jen známá zpráva o assetu 203785492.
- **Neměřeno:** dotyk, skutečný telefon, dva klienti, uložení na testovacím účtu, velmi starý profil s pevnými pozemky (pole `pozemky`; jde stejnou cestou přepočtu, ale zkušební příkaz ho neumí nasimulovat), analyzátor `--!strict` (ověřeno jen během hry).
- **První další krok:** Zed sestaví pracovní složku s ostatními změnami, projde starý profil autora v cloudu (stavby se mají posunout o pětinu dál od středu a zůstat platné) a commitne.

### 20. 12. 2026 09:10 · Claude · větší ostrovy, commit f447033, verze 11 v cloudu
- **Co je nové:** ostrovy mají měřítko 1,2 (pomocná relace, záznam 09:00 a [[Testy]] T21), stavby a mazlíčci zůstali stejně velcí. Profil má značku `svet = 2`; profil bez ní se při načtení jednou přepočítá. Řada staveb v Build má jednu dlaždici Habitat místo čtyř živlů (rozpracovaná úprava pro telefon od jiné relace, v Play na PC funguje).
- **Play snímku pracovní složky, jeden klient, PC, sestavení 090015:** nový hráč má `svet` 2; starý profil se třemi habitaty, čtyřmi farmami, arénou a chovnou se přepočítal (aréna −21, 0 → −25, 0, chovna 27, 0 → 32, 0, habitat, který by po zvětšení zasahoval do chovny, se posunul o 4 study), nic se neztratilo, zlato beze změny, Build ukázal všechny stavby, konzole bez chyb skriptů. Commit f447033 je přesně tento snímek.
- **Cloud:** export commitu f447033 synchronizován přes Rojo, devět kontrol zdrojů podle řetězců prošlo. Krátký Play na profilu autora: `svet` 2, tři habitaty a čtyři farmy na nových souřadnicích bez viditelného překryvu (snímek shora), aréna (−21, 0) a chovna (29, 0) darované, dva mazlíčci, zlato 21 653, konzole bez chyb skriptů. Uloženo jako **verze místa 11**. Zveřejnění dělá autor.
- **Neověřeno:** dva klienti po zvětšení (běží), dotyk u nových staveb (běží), průchod nového hráče od začátku (běží), skutečný telefon, uložení na testovacím účtu, velmi starý profil s polem `pozemky` po zvětšení.
- **První další krok:** po hlášení o dotyku, dvou klientech a průchodu nového hráče projít snímek v Play, commitnout a uložit verzi 12.

## 20. 12. 2026 · 09:08 · Claude (druhá pomocná relace) · 0.32.0 · Dva klienti po zvětšení ostrovů: most, věž, aréna, chovna a fáze mazlíčků

Zadání Zeda (část A znovu, už s většími ostrovy). Místní server a dva klienti přes `StudioTestService:ExecuteMultiplayerTestAsync(2, "x")` z vlastního Studia, PC, sestavení pracovní složky `builds/Element-Isles-0.32.0-20261220-090057`. Player1 je majitel na zkušebním profilu (3 mazlíčci úrovně 1, 4 a 7, tři habitaty, farma, aréna, chovna s hotovým vejcem, koupený první úsek mostu, 1000 zlata), Player2 je nový hráč jako host (100 zlata, bez mazlíčka). V kódu jsem nic neměnila.

- **Most ([[Testy#T18 Zastavěné mosty|T18]] krok 10):** host uklidil všechny tři kusy koupeného úseku výzvami Chop, Dig a Mine (držení 2,2 s). Host 100 → 105 → 110 → 115, majitel 1000 → 1005 → 1010 → 1015. Výzva `Buy bridge part · 150 gold` na druhém úseku je u hosta vypnutá a nezobrazí se; po místním zapnutí a podržení se nic nekoupilo (zlato obou beze změny, `mosty` = 0, −1, …). Host se na zavřeném úseku zastavil na z 78,9 (zábrana od 80) a skok nepomohl. Server, majitel i host mají v `Zones` stejné díly: `Bridge_2`, `Bridge_3`, `Deck_2`.
- **Věž, aréna, chovna ([[Testy#T11 Hrad, hnízda a gemy|T11]] krok 10, [[Testy#T17 Aréna|T17]] krok 7, [[Testy#T20 Chovna a křížení|T20]] krok 12):** majitel má `NestDoor/NestPrompt` „Nests · Hatchery", `ArenaDoor/ArenaPrompt` „Battle · Arena" a `DenDoor/DenPrompt` „Collect egg · Breeding Den". U klienta hosta žádná z těch tří výzev na ostrově majitele neexistuje a nezobrazila se ani s postavou přímo u dveří (u chovny se ukázala jen výzva Chop u sousední překážky, tedy pomoc s úklidem).
- **Zprávy hosta z cizího ostrova:** `VyzvednoutVejce`, `Krizit(2, 3)`, `Vylihnout(1, 1)` a `Nakrmit(1)` nezměnily u majitele nic: `krizeni` zůstalo, hnízdo věže prázdné, úrovně 1, 4 a 7, zlato 1000. Majitel si potom vejce vyzvedl sám (`krizeni` nil, `lihen` s druhem `ohnivy`, atribut `Vejce` na chovně true → false).
- **Fáze mazlíčků ([[Testy#T19 Růst mazlíčka|T19]]):** host i majitel čtou u `Tvor_1`, `Tvor_2`, `Tvor_3` stejné atributy a rozměry: fáze 1, 2, 3, úrovně 1, 4, 7, výška 1,42, 2,07 a 2,84 studu, šířka 1,46, 2,55 a 3,28.
- **Sousední ostrovy ([[Testy#T21 Větší ostrovy|T21]] krok 14):** voda mezi plážemi domovských ostrovů 1 a 2 je nejméně 104 studů, Blossom souseda je od cizího domovského ostrova 186 a 195, Blossomy od sebe 229, Frosty 336. Na spojnici středů není mimo ostrovy žádná pevná zem. Pěšky se postava zastavila o plot 57,9 studu od středu svého ostrova. **Doplavat se dá:** z pláže doplavala k sousedovi za 11 s a atribut `NaOstrove` se přepnul na 1. Je tam ve stejném postavení jako po návštěvě přes molo (viz zprávy výše), takže jsem to neopravovala; moře bylo průplavné i před zvětšením (tehdy asi 92 studů). Jestli má být moře mezi ostrovy neprůchozí, je to rozhodnutí o hře.
- **Shoda klientů:** oba vidí 149 dílů kulis a 277 dílů přístavu, ostrov 1 má u obou 2050 dílů a ostrov 2 má 2106, parcely, úseky mostu, prkna a náhled Blossomu (186 dílů) mají u obou stejné počty.
- **Konzole:** server, majitel i host bez chyby skriptu, jen známá zpráva o assetu 203785492.
- **Neměřeno:** dotyk u hosta, host s vlastní chovnou a mazlíčky (jeho `Krizit` by pracovalo s jeho profilem), víc než dva hráči, skutečný server Robloxu.
- **První další krok:** rozhodnout, jestli plavání k sousedovi vadí; jinak je část A uzavřená.

## 20. 12. 2026 · 09:20 · Pomocná relace Claude · 0.32.0 · Telefon pro nové stavby: řada staveb po dlaždicích, okna Farm a Breed, dotyk u arény, chovny, farem a mostu

Zadání Zeda. Play ve vlastním procesu Studia nad kopiemi sestavení pracovní složky `084827`, `085715` a `090601` (LocalTest, 70 skriptů), jeden klient, dočasný profil přes `ServerStorage.Test`. Simulovaný iPhone 16 (733 × 391) a okno PC 634 × 420. Dotyky šly na souřadnice z `AbsolutePosition` (na telefonu x + 59), u výzev na `WorldToScreenPoint` dílu s výzvou. Rozměry, průniky a `TextFits` měřil skript nad všemi viditelnými tlačítky včetně pruhů `Dotyk`, zprávy od klienta počítal dočasný posluchač na všech RemoteEventech. Řadu staveb, texty a první úpravy oken commitnul Zed v f447033, zbytek (propadnutí klepnutí, zaokrouhlení pruhů, řádky Breed, Plant, text čekání) je necommitnutý ve `Stavba.luau` a `Hud.luau`.

- **Řada staveb (`client/Stavba.luau`):** místo sedmi tlačítek 67 × 40 px s písmem zmenšeným až na 22 px výšky dvou řádků má hlavní řada čtyři dlaždice Habitat, Farm House, Arena a Breeding Den (šířky v poměru 0,9 : 1 : 0,9 : 1,2, aby i nejdelší název měl plné písmo). Habitat rozbalí výběr živlu: šipka zpět a Fire, Water, Earth, Air. Při líhnutí a stěhování je výběr živlu vidět rovnou. iPhone: hlavní dlaždice 109, 123, 109 a 148 × 40 px, živly 109 × 40, šipka 48 × 40. PC: 117, 132, 117, 159 × 42, živly 117 × 42, šipka 51 × 42. Průniků 0, přetékající text 0. Snímky `docs/T20-rada-pred-iphone16.jpg`, `T20-rada-po-iphone16.jpg`, `T20-rada-zivly-iphone16.jpg`, `T20-rada-po-pc.jpg`, `T20-rada-zivly-pc.jpg` (PC před změnou je `T20-build-s-chovnou.jpg`).
- **Nalezeno a opraveno:**
  - Joystick a tlačítko skoku ležely na telefonu přes kraje nabídky Build. V Build je teď dotykové ovládání skryté (`GuiService.TouchControlsEnabled`), po Back se vrátí (změřeno: false v Build, true po návratu).
  - Klepnutí na zhasnuté Build here propadlo na ostrov a půdorys skočil pod nabídku (z břehu na místní 33, −84). Nabídka teď klepnutí pohltí a plocha ho nad nabídkou ignoruje. Po opravě na PC i iPhonu tři klepnutí (zhasnuté Build here, řádek s radou, prázdné místo): půdorys zůstal na 66, −3 a na server nepřišlo nic.
  - Popis na kartě chovny přetékal (`TextFits` false). Zkrácen na `Two pets meet here and leave an egg to collect.`
  - Upgrade na kartě farmy měl 142 × 40 px s písmem 14. Farma vedle sebe nemá tlačítka mazlíčků, takže je teď 225 × 40 s písmem 17.
  - Okno Farm: řada plodin 121 × 31 px s jedním dlouhým řádkem a pruh křížku okna ji překrýval o 25 × 4 px. Řada je teď 121 × 40, text má dva podobně dlouhé řádky (`Berries · 10 gold` / `20s · +15 food`), pruh pod křížkem je nejvýš 10 bodů návrhu. `Farm Lv 2` nad polem 14 → 18. Plant měl plochu 78 × 37,5, teď 78 × 40,3.
  - Okno Breed: Pick měl plochu 62 × 32 px (řádek 52). Řádek je 68, Pick 74 × 40,3, jméno 22 a živly se vzácností 18, popis nahoře 18, text čekání 26, Breed a Collect egg 85 × 40,3.
  - Pruhy pro prst v `Hud.obnovitDotyky` vycházely na 39,2 px místo 40: `UDim` bere jen celá čísla a zlomek poloviny odřízl. Polovina se teď zaokrouhluje nahoru. Po opravě je nejmenší plocha v oknech Farm, Breed a na kartách 40,3 px.
- **Prošlo dotykem na iPhonu 16:** stavba habitatu Earth přes výběr živlu (jedna zpráva `Postavit`), arény (5000 → 4600) a chovny z nabídky i z karty v okně (5000 → 4700), farmy; přesun arény a chovny (po jedné zprávě `Presunout`, zdarma); Upgrade farmy na kartě (jedna zpráva `Farma`, −150); zámek Pumpkin v okně Farm a šedé `Farm Lv 3` (dvě klepnutí, 0 zpráv), Melon a Plant (jedna zpráva `Zasadit`, −40); karty `Build an Arena to battle · 400 gold` a `Build a Breeding Den · 300 gold` (tlačítko otevře umisťování i klepnutím na okraj); výzva Battle u brány (139 × 72 px) otevřela okno Battle; výzva Breed u chovny (170 × 72) otevřela okno Breed; šedý Breed a šedé `Grows up at Lv 4` 0 zpráv; dva Pick ukázaly `Vapurr 100% Uncommon`; Breed jedna zpráva `Krizit`, −200, pruh čekání; po čase výzva `Collect egg` (178 × 72) klepnutím poslala vejce do hnízda (jedna zpráva `VyzvednoutVejce`); totéž tlačítkem Collect egg v okně; výzva `Buy bridge part · 100 gold` (209 × 72): krátké klepnutí nic, držení 1,1 s koupilo úsek (3910 → 3810); kus na mostě: držení 0,9 s nic, držení 2,9 s uklidilo (`mosty[1]` 7 → 6, +5 zlata), postava se nehnula.
- **Průniky a text:** v Build (řada, výběr živlu, umisťování, karty), v oknech Farm, Battle bez arény, Breed (karta, výběr, šance, čekání, hotovo) 0 průniků cílů a 0 přetékajících textů. Konzole bez chyby skriptu, jen známá zpráva o assetu 203785492.
- **Nalezeno a neopraveno (patří jiným relacím nebo je to rozhodnutí o rozvržení):**
  - Okno má na iPhonu měřítko 0,56 (403 × 224 px z 733 × 333), protože se vejde mezi horní pruh a dolní dlaždice. Seznamy s řádkem 52 mají plochu tlačítek 32 px: Fight v Battle 62 × 32 a Feed v Collection 73 × 32. Řádek 68 jako v Breed dá 40 px.
  - Štítky staveb v Build se na iPhonu u sousedních staveb zmenšují pod 40 px (Earth 34 × 34, Breeding Den 38 × 36), po zvětšení ostrovů vychází 1 stud na 1,9 px.
  - Karta vybrané stavby zakrývá na iPhonu spodní třetinu ostrova včetně štítku stavby, která tam stojí.
  - Výzvy nejsou na snímcích Studia vidět, proto k nim snímek chybí; poloha a velikost jsou změřené.
- **Neměřeno:** skutečný telefon a prst, na výšku, dva klienti dotykem, pass Extra Nest, čekání 150 a 300 s v reálném čase, analyzátor `--!strict`.
- **První další krok:** Zed commitne `Stavba.luau`, `Hud.luau`, T16 až T20 a snímky; potom zvětšit řádky Battle a Collection na 68, až relace s růstem mazlíčka pustí `Hud.luau`.

## 20. 12. 2026 · 09:27 · Pomocná relace Claude · 0.32.0 · Telefon podruhé: okno přes místo dlaždic, řádky Collection a jednořádková karta stavby

Zadání od vedoucí relace (rozhodnutí k nálezům z 09:20): otevřené okno má na telefonu schovat dolní dlaždice a zabrat jejich místo, Collection má mít řádek 68 a Feed aspoň 40 px, karta vybrané stavby v Build má být nižší a stavba má zůstat nad ní vidět. Battle (`postavitSouboj`) a štítky sousedních staveb zůstaly beze změny podle zadání.

- **Okna (`Hud.luau`, `postavitMenu`):** když hráč ovládá dotykem (`UserInputService.PreferredInput`) a okno by se mezi horní pruh a dlaždice vešlo jen zmenšené, otevřené okno dlaždice schová, posune se o 41 jednotek níž a smí narůst do měřítka 1,05. Křížek dlaždice vrátí. S myší se nic nemění, takže na PC jde dál kliknout z okna rovnou na jinou dlaždici.
- **Collection (`postavitSbirku`):** řádek 68 místo 52, jméno písmem 21, popis 18 přes volnou šířku, pruh růstu 12, Feed 140 × 48 s písmem 21.
- **Karta stavby (`Stavba.luau`, `rozlozitKartu`):** na zmenšené nabídce (iPhone i PC 634 × 420) má karta jeden řádek 700 × 40 (pruh živlu, název, hvězdičky, popis, u habitatu pokladna) a nabídka pod ní jen radu a tlačítka, řada ostrovů se po dobu výběru schová. Popis má `TextScaled` s horní mezí 15, aby delší věta nepřetekla. V nezmenšeném okně zůstává původní karta 430 × 84.
- **Kamera v Build:** když by štítek vybrané stavby ležel pod kartou, kamera se plynule posune po ostrově tak, aby byl celý nad ní (30 px nad horním okrajem karty), a po Done se vrátí.

**Ověření · Play v mém vlastním Studiu, jeden klient, dočasný profil, sestavení 091701 a 092109 (71 skriptů)**

- **iPhone 16 (733 × 391), okna:** všech sedm oken má 501 × 278 px (měřítko okna 1,045, skutečné 0,696; dřív 403 × 224 a 0,56), leží mezi y 43 a 322 z 333, dlaždice jsou schované a po křížku zpátky. Nejmenší plocha pro prst 40,4 px, 0 průniků cílů, 0 přetékajících textů v Shop, Farm, Collection, Passes, Nests a Breed. Collection: Feed 97 × 33 s plochou 97 × 40,4 (dřív 73 × 32), klepnutí poslalo jednu `Nakrmit` (jídlo 500 → 420). Farm: záložky plodin 151 × 50, Plant 97 × 40,4, klepnutí jedna `Zasadit`. Breed: Pick 92 × 40,4, dva Picky a Breed poslaly jednu `Krizit` (−200). Shop z okna Nests a Breed z Collection přepnuly obsah, dlaždice zůstaly schované.
- **iPhone 16, Battle:** samotné měřítko zvedlo plochu Fight z 62 × 32 na 77 × 39,7 px; do 40 chybí 0,3 px, řádek patří relaci, která `postavitSouboj` přepisuje.
- **PC 634 × 420 (myš):** okno 437 × 243 jako dřív (měřítko 0,608), dlaždice vidět, klik z Collection na dlaždici Farm přepnul okno jedním kliknutím. Collection: Feed 85 × 29 s plochou 85 × 40,1, jedna `Nakrmit`. 0 průniků, 0 přetékajících textů.
- **Karta na iPhonu:** karta 526 × 30 px na y 211, nabídka 526 × 73 pod ní; dohromady zakrývají 110 px místo 188 a celý ostrov včetně hradu je nad kartou. Habitat (název, ★☆☆, `Pets 2/2 · +105 gold/min`, pokladna 135 × 15), farma (`Level 2 · Next level unlocks Pumpkin`), chovna i aréna: texty se vejdou, 0 průniků, nejmenší cíl 40,0 px. Upgrade farmy jedna `Farma` (−600, úroveň 3), Move otevřel umisťování s plnou nabídkou a řadou ostrovů.
- **Kamera:** chovna zkusmo posunutá přes testovací profil na přední cíp (z = −58) měla štítek přesně 30 px nad kartou (y 181, karta 211), kamera se posunula o 7,2 studu, během 60 snímků se nehnula (rozptyl 0,0000) a po Done se vrátila na původní místo. Na běžných místech ostrova se kamera nehýbe, stavby jsou nad kartou samy.
- **Karta na PC 634 × 420:** karta 565 × 32 na y 232, nabídka 565 × 79; texty se vejdou, 0 průniků, tlačítka 42 px vysoká.
- **Konzole:** bez chyby skriptu, jen známá zpráva o assetu 203785492.
- **Snímky:** před `T19-collection-iphone16.jpg`, `T20-breed-iphone16.jpg`, `T16-farm-iphone16.jpg`, `T20-karta-iphone16.jpg`; po `T19-collection-po-iphone16.jpg`, `T20-breed-po-iphone16.jpg`, `T16-farm-po-iphone16.jpg`, `T20-karta-po-iphone16.jpg`, `T19-karta-habitat-iphone16.jpg`, `T19-collection-radek68-pc.jpg`, `T19-karta-habitat-pc.jpg`. Kroky jsou v [[Testy]] T19 krok 12 a T20 krok 15.
- **Neměřeno:** skutečný telefon a prst, na výšku, nezmenšené okno PC (původní karta je ověřená jen čtením zdroje), tablet, přepnutí vstupu z dotyku na myš při otevřeném okně, analyzátor `--!strict`.
- **Vedlejší nález (cizí text):** okno Shop píše `in a Earth Habitat` a `in a Air Habitat`, správně `an`.
- **První další krok:** Zed commitne `Hud.luau`, `Stavba.luau`, `Testy.md` a snímky; relace se soubojem přidá řádku Fight 0,3 px (řádek 53 nebo mezera 6).

## 20. 12. 2026 · 09:32 · Pomocná relace Claude · 0.32.0 · První hodina nového hráče: průchod, řetěz nápověd a čísla tempa

Zadání od vedoucí relace: projít novou hru za sebou jako nový hráč, opravit řetěz nápověd tak, aby v každé chvíli byla právě jedna věc a šla udělat, a navrhnout úpravy čísel. Ceny a časy jsem neměnil.

**Průchod · Play v mém vlastním Studiu, jeden klient na PC, čistý profil, sestavení 085941 (70 skriptů)** · Jen výzvy (E), klepnutí a okna, bez `Test:Invoke("profil")`. Zkrácen byl jen růst Berries: 36 sklizní po 20 s, celkem 720 s, pokaždé s připsáním zlata, které by habitaty za tu dobu vydělaly. Líhnutí (15 s) i křížení (60 s) běžely skutečný čas. „Čas hry" je skutečný čas plus přeskočené vteřiny.

| Krok | Rada nahoře (obrázek) | Čas hry | Zlato má / potřebuje | Vede správně? |
|---|---|---|---|---|
| Start u mola | `Welcome to Farmland! Walk up to an egg and take your first pet egg. It is free.` (hnízdo) | 0:00 | 100 / 0 | ano, stojany jsou 8 studů před postavou |
| Vejce v rukou | `Carry your egg into the Hatchery castle!` (hrad) | 0:13 | 100 / 0 | ano, 24 studů |
| Vejce ve věži | `Open Build and place a Fire Habitat for your pet. The first one is free!` (Build) | 0:16 | 100 / 0 | ano |
| Habitat stojí | `Your egg is ready! Open Nests, press Hatch! and pick a habitat.` (hrad, vykřičník na Nests) | 0:47 | 100 / 0 | ano |
| Vylíhnuto | `Your baby is hungry! Open Build and add a farm house to grow food.` (Build) | 1:41 | 100 / 0 | ano |
| Farm House | `Feed your baby with food from the farm. Plant Berries in the Farm!` (farma) | 1:59 | 100 / 10 | ano |
| Zasazeno | `Your crops are growing…`, po 18 s `Your crops are ready…` | 2:08 | 90 | ano |
| 30 jídla | `You have food! Open Collection and feed your baby so it grows up.` (sbírka) | 3:27 | 70 | ano |
| Lv 2 | před opravou `…add an Arena (400 gold)!` s 80 zlata, po opravě dál farma | 3:44 | 70 / 10 | **zásek, opraveno** |
| Junior Lv 4 | `Your pets earned enough for an Arena. Tap Collect (top left)!` (zlato) | 12:10 | 115 + 317 v pokladně / 400 | ano |
| Collect | `Your pet is ready to fight. Open Build and add an Arena (400 gold)!` (Build) | 12:17 | 442 / 400 | ano |
| Aréna stojí | `Your pet is ready. Try the Battle tower!` (souboj) | 12:44 | 42 | věta přepsána, „tower" je teď líheň |
| První výhra | `The bridge to Blossom is blocked. Walk there, buy the next part at its sign and clear it!` (zámek) | 13:38 | 102 / 100 | ano, 97 studů po cestě |
| Úsek koupen | `Your bridge part is paid. Walk to the bridge to Blossom and clear it with your tools!` | 14:05 | 2 | ano |
| Úsek uklizen | 085941: `…enough for a second egg…`, obchod prodá jen Cindrake, ostatní vejce šedá bez důvodu | 14:48 | 17 + 246 / 110 | **zásek, opraveno** |
| Water Habitat | start parcela plná (habitat, farma, aréna, 6 překážek), Build here šedé, text beze změny | 15:30 | 263 / 60 | **zásek, opraveno** |
| Druhé mládě | 085941: rada o dalším úseku mostu, po opravě farma | 19:51 | 183 | **opraveno** |
| Druhý Junior | `Your pets are grown up. Open Build and add a Breeding Den (300 gold)!` (Build) | 28:50 | 407 / 300 | ano, ale viz další řádek |
| Chovna | nevejde se ani na uklizenou start parcelu, Build here šedé bez důvodu; po koupi parcely 2 (50) se vejde | 30:10 | 407 / 350 | **zásek, opraveno** |
| Chovna stojí | `Your pets earned enough for breeding. Tap Collect (top left)!`, po Collect `Two of your pets are grown up. Walk to your Breeding Den and breed them!` (srdce) | 31:11 | 57 + 1247 / 200 | ano |
| Křížení běží | okno `Vapurr 100% Uncommon`, Breed (200), `Breeding… 58s`; rada mezitím míří na další úsek mostu | 32:30 | 1109 | ano |
| Vejce hotové | `Your new egg is ready! Walk to your Breeding Den and collect it.` (srdce) | 33:30 | 1109 | ano |
| Vyzvednuto | vejce je v hnízdě věže, chovna prázdná | 34:04 | 1109 | ano |

Konzole: žádná chyba hry (jediná zapsaná chyba byla z mého měřicího skriptu).

**Opravy řetězu (`Hud.luau`, `radaSMazlickem`; texty v `Texty.luau`)**

- Po vylíhnutí vede farma až do Juniora. Arénu rada nabídne až Juniorovi a jen když na ni hráč má; jinak říká cíl a cenu (`Next goal: … Collect your gold and clear junk to get there!`), nebo že stačí vybrat pokladny (`Your pets earned enough for … Tap Collect (top left)!`). Stejně u prvního úseku mostu, habitatu, vejce, chovny, křížení a parcely.
- Po první výhře: první úsek mostu → zaplacený úsek uklidit → habitat jiného živlu → vejce toho živlu → vykrmit mládě → chovna → křížení → vyzvednout vejce → další úseky mostu → přístav. Dvě stejná mláďata dají jen stejný druh, proto rada chce jiný živel a nejdřív habitat (obchod vejce bez domova neprodá).
- Dokud má hráč mládě, má farma přednost před dalším úsekem mostu a přístavem.
- Když se stavba na zem hráče nevejde, rada pošle uklidit vlastní nepořádek, a když je uklizeno, koupit další parcelu. Hledá se stejnou mřížkou jako náhled v Build a výsledek se pamatuje do změny rozložení.
- Obchod: vejce bez místa v habitatu má pod jménem žlutě `Needs a free spot in a Water Habitat` (člen `an` u Earth a Air).
- Build (`Stavba.luau`, jeden řádek): když náhled nenajde žádné místo, píše `No room on your land. Clear junk with your tools or buy more land first.`
- `RADA_BOJUJ` je `Your pet is ready to fight! Open Battle and beat Tower Floor 1.`

**Ověření oprav · Play, sestavení 092356 a 092754 (71 skriptů), stavy nastavené zkušebním háčkem** · Junior s 50 zlata bez arény → cíl aréna; s 380 v pokladně → Collect; s arénou → nová věta o souboji; po výhře s 50 zlata → cíl první úsek mostu; s uklizeným úsekem a plnou start parcelou → úklid; po úklidu → Water Habitat (60); s Water habitatem → Water egg; s mládětem a 500 zlata → farma; dva Junioři bez místa → parcela (50) a hláška v Build; chovna a 50 zlata → cíl křížení. 0 chyb i varování v konzoli klienta.

**Drobnosti z bodu 3 · Play** · Podoby rodičů v chovně mají fázi rodičů (`Chovna.obsadit(…, fazeA, fazeB)`, `Budovy.luau`): dospělý Cindrake Lv 7 je vysoký 3,01 studu (54 dílů), junior Puddlefin 2,07 (45 dílů); po dorostení na Lv 7 během čekání se podoba vyměnila na 2,58 (48 dílů), srdce nad hnízdem dál stoupají. Hotové vejce v chovně (`Vejce.luau`) poskakuje 0,42 studu a naklání se do 3,4°, 242 snímků za 4 s, bez dalšího emitoru jisker.

**Čas podle dnešních čísel (výpočet v Pythonu, hráč jde podle rad, jedna farma, sklizeň s obsluhou 24 s)** · Junior 9,6 min, aréna 10,6 min, první úsek mostu uklizen 12,0 min, druhý Junior 20,6 min, vejce z chovny 22,6 min. Na zlato se nikde nečeká déle než 4 s. Do Juniora je to ale 19 stejných sklizní po 20 s (7,6 min), u druhého mazlíčka znovu.

**Návrhy čísel (nezměněno, rozhoduje vedoucí relace)**

1. Berries 15 → 25 jídla: Junior v 6,8 min (12 sklizní), vejce z chovny v 17,6 min.
2. K tomu aréna 400 → 300: jinak rychlejší krmení skončí čekáním 63 s na zlato na arénu (se dvěma farmami 197 s). S 25 jídla a arénou za 300 vyjde aréna na 7,7 min a most na 9,1 min bez čekání.
3. Druhá farma (40 zlata) zkrátí krmení na polovinu, žádná rada ji nezmiňuje. Při dnešní ceně arény by jen přesunula čekání ze sázení na zlato.

**Nálezy v cizích souborech (neměněno)**

- Výběr živlu v Build (085007): hráč s Fire vejcem viděl u Water, Earth a Air `Free`, klepnutí nic neudělalo a nic neřeklo.
- Výzva Nests u dveří věže má dosah 10 studů a hráč po položení vejce stojí 11 studů od ní; E tam nic neudělá, dlaždice Nests funguje.
- Automatické místo chovny dalo dveře 4 study od překážky; výzva `Dig` má přednost před `Breed`, dokud ji hráč neodklidí.
- V konzoli je známá zpráva o assetu 203785492.

**Snímky** · `T22-rada-arena-vyber-pc.jpg`, `T22-obchod-sede-bez-duvodu-pc.jpg` (před), `T22-obchod-duvod-pc.jpg` (po), `T22-chovna-neni-misto-pc.jpg` (před), `T22-build-neni-misto-pc.jpg` (po), `T22-breed-pc.jpg`.

**Neověřeno** · Celý průchod od nuly jen klepáním na konečném sestavení (nové rady jsou ověřené na nastavených stavech), délka nových rad na telefonu, dva klienti, skutečný telefon, uložení na testovacím účtu, analyzátor `--!strict`.

**První další krok** · Vedoucí relace rozhodne o Berries 25 a aréně 300 a commitne `Texty.luau` (člen `an`), `Testy.md`, `Deník.md` a dva nové snímky; potom [[Testy#T22 První hodina nového hráče|T22]] na simulovaném iPhonu.

## 20. 12. 2026 · 09:45 · Claude (druhá pomocná relace) · 0.32.0 · Souboj je vidět v aréně

**Zadání od vedoucí relace** · Souboj se dnes odehrával jen v okně Battle. Má být vidět v aréně: podoba mazlíčka proti soupeři z věže, každý tah pohybem a číslem, výhra a prohra efektem, host to vidí taky. Rozhoduje dál jen server.

**Co hráč uvidí** · Po Fight se okno Battle zmenší na pruh dole a kamera se podívá do arény. Vlevo stojí jeho mazlíček ve skutečné fázi a velikosti, vpravo soupeř, nad oběma jméno a pruh životů. Po klepnutí na útok mazlíček skočí, soupeř se otřese a blikne, vyletí číslo poškození a soupeř úder vrátí. Poražený soupeř se rozpadne na kostičky pod konfetami, poražený mazlíček se zmenší a zmizí v obláčku. Boss má zlatý nápis, korunku a je větší.

**Změny** · `shared/Arena.luau`: `Arena.BOJOVNIK`, `NOS`, `NEJDAL`, `STITEK_SOUBOJE`, `POHLED_NEJDAL`, `Arena.obsadit(model, ja, souper)` (model `Fight` s `Mine` a `Foe`, korunka bosse). `Systems/Souboje.luau`: podoby při začátku, atributy tahu (`Dal`, `MujNasobek`, `MujTyp`, `Dostal`, `JehoNasobek`, `JehoTyp`, `Konec`, `ZivotyJa`, `ZivotySouper`, nakonec `Tah`), úklid při `SoubojKonec`, novém souboji a odchodu, znovupostavení po přesunu arény. `Systems/Tvorove.luau`: `Tvorove.krokVzhledu(level)`. Nový `client/Controllers/Zapas.luau` (pohyb, čísla, pruhy, výhra, prohra, kamera `Zapas.sledovat`). `Controllers/Hud.luau` jen v `postavitSouboj`: řádky 68 a Fight 124 × 58, souboj jako pruh dole, `SoubojKonec` při zavření okna. `Controllers/Pohyby.luau`: vyšší plameny při souboji. `Texty.SOUBOJ_ZACINA`. `Nápady.md`: poznámka o plavání k sousedovi.

**Volba pohledu** · Pruh dole místo tlačítka Watch: hráč nemusí nic přepínat a aréna je vidět po celý souboj. Kamera stojí uvnitř za bránou, bojovníci jsou z boku. Majitel i host jdou stejnou cestou přes atributy modelu, zprávu `Souboj` používá jen okno.

**Ověřeno v Play** · Vlastní minimalizované Studio, zkušební profil, čtyři sestavení za sebou. Konečný vzhled na PC, telefon a dva klienti na `builds/Element-Isles-0.32.0-20261220-093642`, poslední kontrola kroků 3, 4 a 8 na `…-094238` (proti 093642 jen přejmenovaný štítek). Křížek, přesun arény, plameny a výkon na `…-092952`; po něm se měnil jen záběr kamery, velikost pruhů životů, barva čísel a výška plamene. [[Testy#T23 Souboj v aréně|T23]] kroky 1 až 13:
- Patro 1, Cindrake 1 proti Mossbackovi 1: 5 tahů, čísla −15, −9 … podle zpráv, výhra, patro 0 → 1, zlato 5000 → 5060, gemy 0 → 1, po Continue žádný `Fight`.
- Boss: Mossback 9 a Cindrake 1 proti Magmaw 10 s korunkou. Prohra Cindraka ve dvou tazích (−56, −51 v barvě ohně), mazlíček schovaný, `Konec = prohra`.
- Čísla: 22 čísel ve třech záznamech (9, 6 a 7 u hosta) odpovídá `dal` a `dostal` ze zpráv. Slabý zásah šířka 2,6 a šedá, běžný 3,6, silný 5,4 s vykřičníkem.
- Tři druhy ve třech fázích proti patru 5: krok 0,120 · 0,165 · 0,212, soupeř 0,185, atributy tahu stejné jako zpráva.
- Křížek uprostřed souboje, útok po konci, přesun arény při souboji (životy 97/411 zůstaly, tah pokračoval) a po prohře.
- Plamen: nejvýš 1,10 bez souboje, 3,06 se soubojem, jen když postava stojí do 90 studů. Potom jsem násobek výšky snížil z 2,1 na 1,65 (na snímku zvenku byl plamen moc velký) a znovu neměřil.
- Výkon: 5907 dílů bez souboje, 6001 s bossem (92 dílů podob), 181 snímků za 3 s v obou případech.
- Telefon: simulovaný iPhone 16, celý souboj klepáním, rozměry v kroku 12.
- Dva klienti: host viděl 7 čísel shodných se zprávami majitele, konec, zmizení po Continue a po vyhození majitele ze hry. Kamera hosta zůstala `Custom`.
- Konzole serveru čistá. U klienta jen známý asset 203785492.

**Nálezy mimo zadání** · Nový `Controllers/Vystavba.luau` jiné relace píše u klienta `[Vystavba] The current thread cannot call 'GetDebugId' (lacking capability Plugin)` (řádek 541, funkce `opustit`), čtyřikrát po nastavení profilu se stavbami a znovu po odchodu majitele. `screen_capture` nekreslí BillboardGui s `AlwaysOnTop`, pruhy životů a čísla ho proto nemají.

**Snímky** · `T23-zacatek-pc.jpg`, `T23-zasah-pc.jpg`, `T23-vyhra-pc.jpg`, `T23-boss-pc.jpg`, `T23-boss-utoci-pc.jpg`, `T23-prohra-pc.jpg`, `T23-vyber-iphone16.jpg`, `T23-boss-iphone16.jpg`, `T23-tah-iphone16.jpg`, `T23-host.jpg`, `T23-host-konec.jpg`. Snímky boss-utoci a prohra jsou ze sestavení 092952 se starším záběrem kamery a většími pruhy životů.

**Neověřeno** · Skutečný telefon, zvuky tahů, souběh přesunu arény s efektem `Vystavba`, více než dva hráči, analyzátor `--!strict`.

**První další krok** · Vedoucí relace commitne `Arena.luau`, `Souboje.luau`, `Zapas.luau`, `Pohyby.luau`, část `Hud.luau` a `Texty.luau`, `Testy.md`, `Deník.md` a snímky T23; relace s `Vystavba.luau` opraví `GetDebugId`.

## 20. 12. 2026 · 09:54 · Pomocná relace Claude · 0.32.0 · Stavby rostou, dosedají a zní; vlastní obrázky arény, chovny a mostu

Zadání Zeda (vzhled a pocit). Vlastní Studio, zkušební profil, bez nákupů. Sestavení pracovní složky `093748`, `094349` a `095119`.

**Co hráč uvidí** · Farm House, aréna, chovna a habitat už nenaskočí střihem. Díly se během 0,8 s vynoří ze země odspodu nahoru s malým překmitem, u země se zvedne prach, na konci vyletí hvězdičky. Vylepšení farmy a habitatu stavbu „přestaví“ (stejný růst, rychlejší sled dílů). Po přesunu stavba dosedne z výšky 1,6 studu s prachem. Při příchodu na ostrov a na návštěvě stojí všechno hned hotové.

**Jak to funguje** · Nový `client/Controllers/Vystavba.luau`, po síti nejde nic nového. Klient sleduje složku `Obsah` každého ostrova: nový model `Arena` nebo `BreedingDen` (atribut `Misto`), `Home` v `Habitat_<id>` (atribut `Podpis`) a `Dum_<i>` ve `Farma` (atribut `Uroven`, poloha záhonu). Nová stavba roste, vyšší úroveň se přestaví, jiná poloha dosedne. Dokud na ostrově nestojí věž a neuplyne sekunda klidu, všechno se jen zapíše bez efektu. Díly, které řídí `Pohyby.luau` (plameny, srdce, lopatky…), se jen skryjí přes `LocalTransparencyModifier` a nehýbe se s nimi; `State`, `Fight` a `Coin` zůstávají bez zásahu. Po efektu se každému dílu vrátí uložená velikost a poloha; při chybě také. `GetDebugId` ve zdroji není (nahlášená chyba byla ze staršího rozpracovaného sestavení), ostrovy mají vlastní čítač.

**Play PC, jeden klient (634 × 420, sestavení 093748)** · Načtení ostrova: `Efektu` = nil. Každá akce jednou přes skutečnou zprávu (9 zpráv, každá jednou): stavba arény (74 viditelných dílů, první sekunda 59 snímků, průměr 59,4 fps, nejdelší snímek 32,4 ms), chovny (95 dílů, 60,4 fps, nejdelší 18,2 ms) a farmy (60,4 fps), vylepšení farmy a habitatu (60,2 až 60,4 fps), přesun arény, chovny, farmy a habitatu. Růst: v čase 0,11 s je menších 88 z 95 dílů chovny, od 0,81 s jsou všechny díly na místě a v plné velikosti; dosednutí je hotové do 0,41 s. Po všech akcích je otisk dílů (poloha na 0,01 studu, natočení, velikost, průhlednost) na klientu stejný jako na serveru: Arena 73 dílů, BreedingDen 91, Dum_1 úrovně 2 11, Farma 33, Habitat_1 47, Habitat_2 37; skrytých dílů 0.

**Play PC, sestavení 095119** · Před vykreslením není žádný snímek s hotovou arénou bez efektu (105 snímků, 0 bez efektu; první snímek má 17 % objemu, to je nehybná základová deska). Zrušená a znovu postavená aréna roste znovu, přesun dá dosednutí. Konzole bez chyby skriptu.

**Dva klienti a třetí hráč (místní server, sestavení 094349)** · Po připojení mají majitel i host na obou ostrovech `Efektu` = nil. Majitel postavil arénu, chovnu a farmu, vylepšil farmu a přesunul arénu: oba klienti mají na jeho ostrově 7 efektů a host má otisk dílů shodný se serverem (Arena 73, BreedingDen 91, Farma 33), 0 skrytých. Třetí hráč přidaný potom: na žádném ze čtyř ostrovů efekt nehrál (4760 dílů, 0 skrytých). Napodobený příchod majitele s uloženými stavbami (prázdný `Obsah`, za 2 s věž a pět staveb najednou): žádný efekt; habitat přidaný o 3 s později vyrostl. Po odchodu majitele je konzole hosta bez hlášení `[Vystavba]`. U třetího hráče vypsalo Studio vlastní chyby CoreScriptů (`Invalid value for enum CreatorType`), ze hry žádná.

**Zvuky (simulovaný iPhone 16, sestavení 094349 a 095119)** · Stejné prostředky jako dosud, jen jiná výška a hlasitost, žádný nový asset. Měřeno spuštěním přehrávače v `PlayerGui.Sounds`: koupě úseku mostu `most`, uklizený kus závalu `sklizen`, odemčení ostrova `ostrov`, začátek křížení `krizeni`, hotové vejce `vejceHotovo`, vyzvednutí `vejceVyzvednuto`, vylepšení farmy `vylepseni`, přesun `dosed`, stavba arény a chovny `stavba`.

**Obrázky** · V `Obrazky.luau` nové vzory `Arena` (brána se zkříženými meči), `Chovna` (domek se srdcem) a `Most` (lávka s provazem nad vodou). Použité v dlaždicích řady staveb, v kartách `Build an Arena` a `Build a Breeding Den` a v radách o mostu. Snímky `T17-ikona-arena-pc.jpg`, `T17-ikona-arena-iphone16.jpg`, `T20-ikona-chovna-pc.jpg`, `T20-ikona-chovna-iphone16.jpg`, `T18-ikona-most-rada-pc.jpg`, `T18-ikona-most-rada-iphone16.jpg`, `T18-ikony-rada-staveb-pc.jpg`, `T18-ikony-rada-staveb-iphone16.jpg`.

**Text v Shopu** · Člen `a`/`an` podle první hlásky už ve `Texty.luau` opravila jiná relace (`clen`), tady beze změny.

**Neověřeno** · Růst jsem neviděl na snímku uprostřed efektu (13 snímků zachytilo stavbu vždy před efektem nebo po něm), průběh je doložený jen měřením dílů po snímcích. Zvuky poslechem. Snímková frekvence během efektu na telefonu. Větev pro `StreamingEnabled` (jen čtení zdroje, sestavení má streamování vypnuté). Skutečný telefon, analyzátor `--!strict`.

**Soubory** · `src/client/Controllers/Vystavba.luau` (nový), `Zvuky.luau`, `Obrazky.luau`, dvě dlaždice ve `Stavba.luau`, pět obrázků v `Hud.luau`, `docs/Testy.md` (T16 krok 12, T17 krok 13, T18 krok 14, T20 krok 16).

**První další krok** · Autor nebo vedoucí relace se podívá na růst arény a chovny vlastníma očima a poslechne nové zvuky; podle dojmu doladit dobu (`VYSKOK`, `ROZFAZOVANI` ve `Vystavba.luau`) a výšku tónů v `Zvuky.luau`.

### 20. 12. 2026 10:05 · Claude · commity 43fdeec a 97fb515, verze 12 v cloudu
- **Co je nové:** souboj je vidět v aréně (`Controllers/Zapas.luau`, T23), stavby při stavbě rostou a při přesunu dosedají (`Controllers/Vystavba.luau`), vlastní ikony arény, chovny a mostu, zvuky nových událostí, okna na telefonu přes místo dolních dlaždic, řada staveb se čtyřmi dlaždicemi, jednořádková karta stavby, řetěz nápověd od prvního vejce po chovnu (T22), podoby rodičů v chovně ve správné fázi, líhnutí jako scéna (`Controllers/Lihnuti.luau`, rozpracované, T24). Práce pomocných relací, jejich měření jsou v záznamech 09:08 až 09:54 výše.
- **Čísla (rozhodl Claude podle průchodu nového hráče):** Berries 15 → 25 jídla, Melon 70 → 150, Pumpkin 300 → 700 (jídlo za sekundu 1,25 / 1,67 / 2,33), aréna 400 → 300 zlata.
- **Play snímku 092709, jeden klient, PC (commit 43fdeec):** krmení, křížení 3000 → 2800, Fight přepne kameru na arénu s podobami obou bojovníků, tři údery (65 → 11), konzole bez chyb skriptů.
- **Play snímku 095551, jeden klient, PC (commit 97fb515, 73 skriptů):** sklizeň Berries +25 jídla; aréna 3000 → 2700 a model roste 0,7 s (nejvyšší viditelný díl 3,8 → 9,1 studu s překmitem na 9,2, 0 skrytých dílů od 0,67 s); souboj na patře 1 čtyřmi údery, výhra +60 zlata a +1 gem, soupeř se rozpadl na kostky; líhnutí z okna Nests: výběr habitatu, scéna se skořápkou, jménem „Puddlefin" a „Common", po ní 2 mazlíčci, hnízdo prázdné, kamera zpět na Custom, 0 zbytků scény; konzole bez chyb skriptů.
- **Cloud:** export commitu 97fb515 synchronizován přes Rojo, 10 kontrol zdrojů podle řetězců prošlo. Krátký Play na profilu autora: `svet` 2, zlato 21 653, jídlo 370, 2 mazlíčci, 3 habitaty, 4 farmy, aréna (−21, 0), chovna (29, 0), v hnízdě hotové vejce Cindrake, konzole bez chyb skriptů. Uloženo jako **verze místa 12**. Zveřejnění dělá autor.
- **Neověřeno:** scéna líhnutí u hosta, na telefonu a pro boční hnízda (běží), průchod nového hráče od nuly s novými čísly (běží), vizuální kontrola všech ostrovů (běží), skutečný telefon, uložení na testovacím účtu, zvuky poslechem.
- **První další krok:** po hlášení o líhnutí, druhém průchodu a vizuální kontrole projít snímek v Play, commitnout a uložit verzi 13.

### 20. 12. 2026 10:25 · Claude · velmi starý profil po zvětšení ostrovů (Play, commit 97fb515)
- **Jak vyvolat:** sestavení 095551, jeden klient, PC. Háčkem nastaven profil bez `habitaty`, `zony`, `zahony`, `mosty`, `svet`, `arena`, `chovna` a s polem `pozemky` (24 míst na dvou ostrovech: 6 mazlíčků a 2 prázdné výběhy), `zahonu = 4`, `patro = 3`. Háček klíč smazat neumí, proto `false` a u `arenaZdarma`/`chovnaZdarma` číslo 0 (načítání bere jako „pole chybí“ všechno, co není boolean).
- **Výsledek:** `svet` 2, 8 habitatů (6 na Farmlandu, 2 na Blossomu) na přepočítaných místech, všech 6 mazlíčků má domov ve výběhu svého živlu, 4 farmy úrovně 3 s rozpěstovanými Berries a Pumpkin, obě řady parcel uklizené, most na Blossom hotový (`mosty` 0, 0, 0, −1…), aréna zdarma na (−25, −30) a chovna zdarma na (22, 3). Podle pravidla `Stavby` se žádné dva půdorysy nepřekrývají (aréna se s výběhy 1 a 2 jen dotýká), pohled shora to potvrzuje. Konzole bez chyb skriptů.
- **Neověřeno:** uložení takového profilu a jeho druhé načtení (zkušební profil se neukládá).

### 20. 12. 2026 10:45 · Claude · nezávislá kontrola serverového kódu a tři opravy
- **Kontrola zdroje (pomocný agent, jen čtení):** `Data`, `Budovy`, `Uklid`, `Tvorove`, `Souboje`, `Farma`, `Test` a sdílená pravidla. Žádná vážná chyba: všechny zprávy kontrolují typy a čísla, požadavky (aréna, chovna a Junior, čas vejce, živel a kapacita habitatu, úroveň farmy) hlídá server, mezi kontrolou a zápisem se nikde nečeká, starý profil se převádí jednou a dary se neopakují, zkušební háček mimo Studio nefunguje. Nekontrolováno: `Nakupy`, `Pisen`, `Pristav`, `Vlajky`.
- **Oprava 1, zahozená druhá zpráva:** všechny zprávy měly jeden společný čas a druhá do 0,15 s se bez odpovědi zahodila (dvě sklizně po sobě, mince a hned stavba; nejspíš i nezopakovaná žádost o záhon z 19. 12.). `Tvorove.prijmout` má teď zásobu 4 zpráv, která se doplňuje jednou za 0,15 s.
- **Oprava 2, zásek nového hráče:** před vzetím prvního vejce šlo zprávou postavit habitat zdarma pro libovolný živel a utratit zlato za semínka; habitat pro vejce pak stál 60 a nebylo kde je vzít. Hráč bez vejce a s `startHotov = false` teď habitat nepostaví (`Budovy.pasujeNaVejce`, stejné pravidlo v `client/Stavba.luau`, dlaždice píše `No egg yet`).
- **Oprava 3:** převod uložených dat v `Data.nacist` běží v `pcall`; kdyby selhal, hráč je vyhozen se zprávou místo hraní bez profilu. Uložená data se při tom nepřepíší.
- **Play, jeden klient, PC, sestavení 102221 (commit 97fb515 a čtyři opravené soubory):** nový hráč před vejcem poslal `Postavit` habitat Earth → 0 habitatů; s Fire vejcem v náručí Earth odmítnut, Fire postaven zdarma (zlato 100). Dvě sklizně poslané těsně po sobě → jídlo 0 → 50, obě pole prázdná. Dvanáct krmení najednou → přijata 4 (jídlo −160, úroveň 1 → 3), tři krmení po 0,2 s → přijata všechna. Konzole bez chyb skriptů.
- **Neopraveno, zapsáno:** zámek relace při ukládání ([[Plán]], Vydání), přestavba modelu farmy při každé změně ([[Nápady]]).

### 20. 12. 2026 10:40 · Claude (druhá pomocná relace) · 0.32.0 · Líhnutí jako scéna, zvuky souboje, výška plamene

- **Co hráč uvidí:** po `Place` kamera přejede před věž, vejce třikrát poskočí a popraská, rozletí se ve hvězdách, vyskočí mládě se jménem, vzácností a u nového druhu zlatým `New!`, a obloukem doletí do zvoleného habitatu. Trvá 2,75 s, klik nebo klepnutí ji přeskočí. Host u věže vidí totéž bez zásahu do kamery. Scénář je [[Testy#T24 Líhnutí|T24]].
- **Kód:** zpráva `Lihnuti` v `shared/Sit.luau`, odeslání v `Tvorove.vylihnout` (po zápisu do profilu, `novy` počítá server), `Hrad.vejce(n)` a atribut `Povrch` na věži, `Vajicko.praskliny`, texty `NOVY_DRUH`, `PRESKOCIT_KLEP`, `PRESKOCIT_KLIK`, nový `client/Controllers/Lihnuti.luau`. Z `Efekty.luau` zmizel záblesk u nového mazlíčka a ze `Zvuky.luau` zvuk při přibytí mazlíčka (obojí teď dělá scéna). Zvuky souboje jsou v `Zvuky.ZVUKY` (`prasklina`, `uder`, `uderSilny`, `uderSlaby`, `boss`; jen prostředky, které projekt už používal, s jinou rychlostí a hlasitostí) a hraje je `Zapas.luau`; posluchač zprávy `Souboj` ve `Zvuky.luau` je pryč, aby výhra nezněla dřív, než soupeř spadne.
- **Od verze 12 v cloudu se změnily jen `Lihnuti.luau` a `Vajicko.luau`** (verze 12 má ranou podobu scény): skořápka neletí do kamery a mizí za 0,7 s, vejce i štítek jsou pod nápovědou na PC i telefonu (záběr se počítá z výšky okna), mládě stojí 1,5 studu nad dnem hnízda, nápis pro přeskočení je nad dlaždicemi, praskliny jsou tenčí.
- **Play, jeden klient, PC, vlastní Studio, zkušební profil, sestavení 103557:** Cindrake z hnízda 1, Puddlefin z 2, Mossback z 3, Zephyrl z 1, Vapurr z 2, Voltail z 3, Frostnip z 1 → pokaždé správný štítek (`…/Common/true`, `Vapurr/Uncommon/true`, `Voltail/Epic`, `Frostnip/Epic`), zvuky `prasklina` 0,27 až 0,30 · 0,52 až 0,55 · 0,75 až 0,78 s a `lihnuti` 0,92 až 0,97 s, scéna do 2,78 s, 100 až 112 dílů ve vrcholu, 216 až 218 snímků za 3,6 s (60 za sekundu, bez scény 181 za 3 s), kamera po scéně `Custom`/`Humanoid`/70, po dohoření hvězd 0 dílů navíc a 0 schovaných dílů mazlíčků. Známý druh (Cindrake s `objevene.ohnivy`) → štítek jen `Cindrake` a `Common`, bez `New!`. Konzole bez chyb skriptů (jen známá zpráva o prostředku 203785492).
- **Dřívější sestavení téhož dne:** celá cesta Nests → `Hatch!` → Build → `Place` kliknutím (095747); přeskočení kliknutím 0,65 s po začátku a dvě líhnutí 0,6 s po sobě (102554, první scéna skončila hned, nikdy víc než jedna složka `HatchScene`); Magmaw, Bloomtail a Dunerake z hnízda 3 (102554, 103215).
- **Simulovaný iPhone 16 (733 × 391):** celá cesta klepnutím (Nests 649,301 → `Hatch!` 121 × 31 px → `Place` 47 × 40 px), `Tap to skip`, po scéně Build zavřený, Hud zapnutý, dotykové ovládání zpět (102554). Na 103215 záběr mláděte se štítkem `New!` / `Dunerake` / `Rare` pod nápovědou a klepnutí doprostřed obrazovky scénu ukončilo (kamera `Custom`/`Humanoid`/70, mazlíček viditelný).
- **Dva klienti, místní server, sestavení 103215:** host stál 17 studů před věží majitele. Puddlefin z hnízda 2: u hosta praskliny 12 → 28, mládě se štítkem `Puddlefin/Common/false`, let do habitatu, kamera po celou dobu `Custom`, žádná vrstva pro přeskočení, zvuky `prasklina` 0,25 · 0,50 · 0,72 s a `lihnuti` 0,90 s, po scéně 0 dílů navíc. Cindrake z hnízda 1 → snímek hosta `docs/T24-host.jpg`. Konzole serveru i hosta bez chyb.
- **Zvuky souboje v Play (102554, majitel u arény):** Cindrake Lv. 1 proti patru 1: `uder` 0,17 s po každé zprávě o tahu a znovu po 0,73 s (úder soupeře), `vyhra` 0,5 s po posledním tahu. Puddlefin Lv. 5 proti bossovi: `boss` při začátku, `uderSilny` u zásahů ×1,5, `prohra` 1,3 s po posledním tahu. Cindrake proti vodnímu soupeři: `uderSlaby` u ×0,75 a `uderSilny` u ×1,5. Ukončení uprostřed souboje nehraje výhru ani prohru.
- **Výška plamene u arény (měřeno, nejvyšší díl `ArenaFlame` za 2,5 s):** bez souboje 1,34, při souboji 2,51 studu, tedy asi 1,9krát výš (dřív se starým násobkem 3,06).
- **Neověřeno:** skutečný telefon a poslech zvuků člověkem.
- **Soubory k commitu:** `src/client/Controllers/Lihnuti.luau`, `src/shared/Vajicko.luau`, `docs/Testy.md`, `docs/Deník.md`, `docs/T24-*.jpg` (10 snímků). Necommitováno, předáno hlavní relaci.
- **První další krok:** po commitu uložit do cloudu jako další verzi místa a zkusit líhnutí na skutečném telefonu.

### 20. 12. 2026 11:00 · Claude · commit 93e5fcf, verze 13 v cloudu
- **Co je nové proti verzi 12:** opravená scéna líhnutí (skořápka letí do stran, mládě stojí nad okrajem hnízda, štítek New!/jméno/vzácnost je mezi nápovědou a dlaždicemi; [[Testy]] T24, záznam pomocné relace 10:40), zvuky souboje a tři opravy z kontroly serveru (commit 6b2db3c, záznam 10:45).
- **Play snímku 104128, jeden klient, PC (přesně commit 93e5fcf, 73 skriptů), scéna zpomalená na 0,15:** Nests → Hatch! → Place kliknutím; vejce se svítivými prasklinami v záběru na hnízdo věže, mládě se štítkem `New! / Puddlefin / Common` letí do vodního výběhu; po scéně kamera Custom, cíl Humanoid, FOV 70, žádná složka `HatchScene`, 0 skrytých dílů ve výbězích; konzole bez chyb skriptů.
- **Cloud:** export commitu 93e5fcf synchronizován přes Rojo (rozdíl: Vajicko, Budovy, Data, Tvorove, Stavba, Lihnuti), 7 kontrol zdrojů podle řetězců a shodná délka `Lihnuti` (23 951 bajtů) a `Vajicko` (7 132). Krátký Play na profilu autora: `svet` 2, zlato 23 159, jídlo 670, 3 mazlíčci, 3 habitaty, 4 farmy, aréna (−21, 0), chovna (29, 0), hnízdo prázdné (autor mezitím na verzi 12 vylíhl vejce), konzole bez chyb skriptů. Uloženo jako **verze místa 13**. Zveřejnění dělá autor.
- **Běží u pomocných relací:** okamžik dorůstání, krmení ve světě a průlet po odemčení ostrova (T25); druhý průchod nového hráče s novými čísly; vizuální kontrola všech ostrovů.
- **První další krok:** po jejich hlášení projít snímek v Play, commitnout a uložit verzi 14.

### 20. 12. 2026 11:40 · Claude (pomocná relace) · krmení, dorůstání a nový ostrov (T25), necommitováno
- **Zadání hlavní relace:** dorůstání, krmení ve světě a odemčení ostrova mají být vidět stejným rukopisem jako scéna líhnutí; staré efekty nahradit, ne zdvojit.
- **Co hráč uvidí:** při krmení spadne před mazlíčka bobule, mazlíček k ní poskočí, sní ji a vyletí srdíčko; nová úroveň ukáže zlaté `Lv N`; na hranici fáze se mazlíček ve staré podobě rozzáří, smrskne a vyskočí v nové podobě s hvězdami, štítkem `Grew up!` a majiteli s kartou na HUD; po odklizení posledního kusu mostu kamera proletí nad mostem k dominantě nového ostrova, kde vyskočí jeho jméno a `New island unlocked!`, a vrátí se. Scénář je [[Testy#T25 Krmení, dorůstání a nový ostrov|T25]].
- **Kód:** nové `client/Sceny.luau` (společné kousky scén, používá je i `Lihnuti`), `Controllers/Krmeni.luau`, `Controllers/NovyOstrov.luau`; zprávy `Krmeni` a `Odemceno` v `Sit.luau`; `Tvorove.nakrmit` posílá `Krmeni`, `Uklid.uklidit` posílá `Odemceno` místo textové zprávy; texty `OSTROV_ODEMCEN`, `VYROSTL`, `urovenKratce`. Z `Efekty.luau` zmizelo staré povýšení a růst, `Zvuky.luau` má `krmeni` (existující zvuk projektu, nižší tón) a zvuky `level` a `rust` už nehraje ze stavu. `PohybMazlicka` má křivku růstu a atributy `Roste`/`RosteOd`.
- **Změna na serveru, která stojí za pozornost:** podpis výběhu už neobsahuje úroveň mazlíčka. Při změně úrovně se vymění jen model krmeného mazlíčka, dřív se přestavěl celý `Habitat_<id>` a sousedé na jeden snímek zmizeli. Každý model mazlíčka má nový atribut `Dilu` (počet dílů); klient podle něj pozná, že model dorazil celý (`Prochazka.uplny`), protože přestavěný model chodí na klienta i ve dvou snímcích a dřív z toho zůstávaly díly stranou.
- **Play, jeden klient, PC, vlastní kopie sestavení (112331 a 113513), zkušební profil:** krmení uvnitř fáze (Magmaw 2 → 3): 1 bobule, 1 srdíčko, `LevelUp` 0,93 až 2,23 s, zvuky `krmeni` 0,82 s a `level` 0,93 s, 60,0 snímků/s. Čtyři krmení po 0,12 s (Cindrake 3 → 4): stará podoba do 1,62 s, nová od 1,62 s, nejvýš 1 bobule, 3 srdíčka, 1 karta, zvuky `krmeni` 0,83 s a `rust` 1,62 s, 0 dílů stranou, složka výběhu vyměněna 0krát, soused vyměněn 0krát a jeho skok 0,00 studu, 60,0 snímků/s; po efektu žádné `PetCare`, `CareEffect`, `GrowCard`, `Rezie`, `Roste`, `RosteOd`. Mossback 6 → 7 jedním krmením stejně (měřeno na 111941). Krmení kliknutím na `Feed` při otevřeném okně Collection: okno zůstalo, karta nad oknem; opakované kliky vedly k úrovním podle serveru (jídlo 9000 → 8040).
- **Odemčení v Play (113307):** Blossom: kamera `Scriptable` 0 až 3,25 s, zorné pole 70 → 62 → 70, nápis od 1,25 s, potom `Custom`/`Humanoid`/70, složka pryč v 4,85 s, 0 kotev, 181 snímků za první 3 s (stejně jako bez scény). Frost: průlet a koncový záběr na PC na sestavení 111459, na 113307 na telefonu. Přeskočení kliknutím (111459) i klepnutím (113307, 113513): kamera hned `Custom`/`Humanoid`/70, vrstva pryč, nápis doběhl.
- **T24 kroky 1 až 3 po úpravě `Lihnuti` (112722, kliknutím Nests → Hatch! → Place):** praskliny 12/20/28 v 0,23 · 0,50 · 0,71 s se zvukem `prasklina`, `lihnuti` 0,90 s, konec 2,75 s, kamera `Custom`/`Humanoid`/70, Build zavřený, 2 mazlíčci ve výběhu (nový přibyl přestavbou celého výběhu), 0 skrytých dílů, 0 zbytků, 181 snímků za 3 s se scénou i bez ní.
- **Simulovaný iPhone 16 (733 × 391):** `Feed` klepnutím v okně Collection, karta u horního okraje okna vedle titulku; se zavřeným oknem karta pod nápovědou (258,87 · 233 × 43 px). Průlet: nápis mířil pod nápovědu a `Tap to skip` ležel přes dlaždice, proto na nízké obrazovce kamera míří přímo na nápis a rada je menší a výš (0,7 výšky); na 113513 je nápis Blossomu mezi nápovědou a dlaždicemi a rada pod ním. Klepnutí průlet ukončilo, dotykové ovládání zůstalo zapnuté.
- **Dva klienti, místní server (112722):** host na ostrově majitele viděl bobuli, kopii staré podoby, `GrewUp`, 3 srdíčka, slyšel `krmeni` a `rust`, 0 snímků s kartou (majitel 168), kamera `Custom`; při odemčení Blossomu měl složku `IslandScene` s nápisem, žádnou vrstvu pro přeskočení a kameru `Custom`, majitel měl průlet 3,25 s. Po efektech u hosta 0 zbytků. Konzole serveru i obou klientů bez chyb skriptů (jen známé varování k assetu 203785492).
- **Neověřeno:** skutečný telefon, poslech zvuků člověkem, starý uložený profil (profil se nemění, přibyly jen zprávy a atribut na modelu).
- **Soubory k commitu:** `src/shared/Sit.luau`, `src/shared/Texty.luau`, `src/server/Systems/Tvorove.luau`, `src/server/Systems/Uklid.luau`, `src/client/Sceny.luau`, `src/client/PohybMazlicka.luau`, `src/client/Controllers/Krmeni.luau`, `NovyOstrov.luau`, `Lihnuti.luau`, `Prochazka.luau`, `Efekty.luau`, `Zvuky.luau`, `docs/Testy.md`, `docs/Deník.md`, `docs/T25-*.jpg` (14 snímků). Necommitováno, předáno hlavní relaci.
- **První další krok:** commit, uložit do cloudu jako další verzi místa a zkusit krmení a odemčení ostrova na skutečném telefonu.

### 20. 12. 2026 12:00 · Claude · commit d16985f, verze 14 v cloudu
- **Co je nové proti verzi 13:** krmení je vidět ve výběhu (bobule, poskok, srdíčko), dorůstání Baby → Junior → Adult je okamžik se štítkem `Grew up!` a kartou v HUD, po odemčení ostrova proletí kamera nad mostem k dominantě ([[Testy]] T25, záznam pomocné relace 11:40). Při změně úrovně se už nepřestavuje celý výběh, jen model krmeného mazlíčka.
- **Play snímku 113929, jeden klient, PC (přesně commit d16985f, 76 skriptů):** krmení Baby Cindrake Lv 3 (jídlo 2000 → 1940, bobule u mazlíčka na snímku); další dvě krmení → Junior Lv 4: výška modelu 1,53 → 1,36 → 2,45 → 2,3 studu, štítek `Grew up` a karta `Baby → Junior` v 1,55 s, složka výběhu zůstala stejná; poslední kus závalu třetího úseku → `mosty` 0, 0, 0, Blossom odemčen, kamera Scriptable 3,2 s a zpět na Custom, cíl Humanoid, FOV 70; konzole bez chyb skriptů. Nápis při průletu jsem sám nezachytil (můj filtr textu ho nenašel), dokládají ho snímky T25 pomocné relace.
- **Cloud:** export commitu d16985f synchronizován přes Rojo, délky sedmi zdrojů v místě se shodují s commitem (Krmeni 30 279, NovyOstrov 11 151, Sceny 5 279, Lihnuti 21 056, Tvorove 30 253, Uklid 21 260, Prochazka 13 547 bajtů). Krátký Play na profilu autora: 3 mazlíčci s atributem `Dilu`, 3 habitaty, 4 farmy, zlato 23 159, jídlo 670, mosty neodemčené, konzole bez chyb skriptů. Uloženo jako **verze místa 14**. Zveřejnění dělá autor.
- **Běží:** vizuální kontrola všech ostrovů a místo darované arény (převzala ji druhá pomocná relace). Dvě pomocné relace od 10:05 stojí a čekají na autora; druhý průchod nového hráče s novými čísly proto neproběhl.
- **První další krok:** po hlášení o vizuální kontrole projít snímek v Play, commitnout a uložit verzi 15.

### 20. 12. 2026 12:25 · Claude (pomocná relace) · vizuální kontrola světa, necommitováno
- **Co hráč uvidí:** trávník všech tří ostrovů už není jednolitá plocha (odstíny trávy, trsy a kvítka na Farmlandu, spadané okvětí a keříky na Blossomu, ledové plotny a závěje na Frostu), sněhulák má ruce u těla, překážky parcel nestojí v kmenech a v plotě, darovaná aréna a chovna se nelepí na výběhy. Volbu hráč nezískal žádnou, jde jen o vzhled.
- **Jak ověřeno:** sestavení pracovní složky `builds/Element-Isles-0.32.0-20261220-121539` (poslední), Play ve vlastní kopii Studia, jeden klient, PC 1914 × 772; simulovaný iPhone 16 (733 × 391) na sestavení 120505. Hledal jsem skriptem (díly nad zemí a pod zemí, průniky, dvě plochy ve stejné rovině, výzvy blíž než 6 studů, schody na cestě), přesným testem natočených kvádrů u plotu a očima ze 30 pohledů. Profily: nový hráč, všechno zarostlé (`zony` 63), všechno uklizené a prázdné, plný (6 výběhů na třech ostrovech, 4 farmy, aréna, chovna, 7 mazlíčků), podobný autorovu (a) a velmi starý s pevnými pozemky (b). Vždy dočasný zkušební profil, nic se neukládalo.

| Co | Kde | Výsledek |
|---|---|---|
| Ruce sněhuláka visely 0,3 studu od těla | Frost, dominanta (`Dominanty.luau`) | Opraveno. *(staré snímky smazány 24. 12.)* |
| Zadní stěna malé koruny třešně v rovině velké koruny (blikání) | Blossom, dominanta | Opraveno (posun o 0,3). |
| Dva pruhy břečťanu ve stejné rovině jako pruh pod nimi | Stará věž (`Hrad.luau`) | Opraveno (o 0,03 ven, širší o 0,06). Zbývá jedna společná plocha 0,9 studu² uvnitř zdi, není vidět. |
| Překážky parcel prorůstaly kmeny, korunami, obvodovým plotem a ozdobami u břehu (na zarostlém profilu asi 57 řádků průniků, nejhlubší 2,4) | Všechny tři ostrovy (`Zony.mistaKusu`) | Opraveno: na Farmlandu stojí střed překážky nejméně 9,5 studu od okraje trávy, na kulatých ostrovech 7,5 a k tomu 7 studů od každého kmene (`Obrys.STROMY_DALSICH`). Přesný test po opravě: 5 doteků, nejhlubší 0,84 (trs trávy u kmene, Zone_7). Polohy se počítají, profil drží jen masky, starý profil je beze změny. |
| Stromy Blossomu a Frostu stály kmenem přesně na hranici stavební plochy, velká ozdoba u nich 3 study uvnitř plochy | Blossom, Frost (`Krajina.ostrov`) | Opraveno: kmen 4,6 od okraje, ozdoba 3 od okraje v mezeře mezi květinami, užší (1,4). U plotu mezera 0,1 až 0,5. |
| Květiny u plotu se dotýkaly sloupků a břevna | Všechny ostrovy (`Ozdoby.kvetiny`) | Opraveno: 2,7 až 2,8 od okraje, natočené podél plotu. Největší zbylý dotek 0,21 studu (květ o sloupek na Farmlandu), okem není poznat. |
| Cedule dalšího úseku mostu stála v poslední překážce předchozího (hloubka 1,0) | Oba mosty (`Mosty.kus`) | Opraveno: poslední kus úseku je o 1,5 studu blíž, první zůstal. |
| Darovaná aréna u velmi starého profilu se dotýkala dvou výběhů hranou o hranu | Farmland (`Stavby.mistoBudovy`) | Opraveno: darované místo chce 2 study od věže, cesty, výběhů, farem i druhé darované stavby a volno před dveřmi; když takové není, bere postupně místo jen s volnými dveřmi, jen s mezerou, jakékoli. Ruční stavba hráče se nemění. (b): aréna (−22, 32), chovna (22, 5), nejbližší stavba 2, dveře volné. (a): aréna (17, 0), chovna (40, 0), nejbližší stavba 2, cesta 2, dveře volné. *(staré snímky smazány 24. 12.)* |
| Autorovo rozložení (aréna (−21, 0), chovna (29, 0), 3 výběhy a 4 farmy vlevo) | Farmland | Bez nálezu, nic se nekryje. *(starý snímek smazán 24. 12.)* |
| Po zvětšení ostrovů působil uklizený trávník prázdně | Farmland | Návrh 1, udělán: louka, nejvýš 150 dílů (34 odstínů, 34 trsů, 24 kvítek), po úklidu všeho 143. *(staré snímky smazány 24. 12.)* |
| Totéž | Blossom | Návrh 2, udělán: spadané okvětí, trsy a kvetoucí keříky, nejvýš 110 dílů, po úklidu 107. *(staré snímky smazány 24. 12.)* |
| Totéž | Frost | Návrh 3, udělán: ledové plotny, závěje a zmrzlé trsy, 106 dílů. *(staré snímky smazány 24. 12.)* |
| Sloupky provazu parcel v kmenech a v obvodovém břevně (0,46 až 0,5) | Farmland, parcely u břehu | Ponecháno: tenké sloupky, z cesty nejsou vidět. |
| Koruny stromů přesahují plot, rákos překážky pod korunou (0,6) | Blossom, Frost | Ponecháno, vypadá přirozeně. |
| Hromady závalu na mostě se navzájem prolínají | Oba mosty | Ponecháno, je to zával. |
| Plamen arény, srdce chovny a stojan se zbraněmi „ve vzduchu“, záď člunu 0,1 pod pláží | Aréna, chovna, molo | Záměr, respektive není vidět. |
| Výzvy Nests, Battle, Breed, Visit a cedule parcel | Všechny profily | Bez nálezu: žádné dvě blíž než 6 studů. |

- **Louka (`client/Controllers/Louka.luau`, nový, jen u klienta):** drobnosti se rozmístí jednou podle čísla ostrova (u všech hráčů stejně), nemají kolize ani stíny a nejsou u okraje, na cestě ani u věže. Dvakrát za sekundu a jen po změně staveb se podle mřížky po 2 studech schovají ty, na kterých něco stojí (výběh, farma, aréna, chovna, překážka, plot parcely). Ověřeno: nový hráč 38 dílů (zbytek je pod překážkami), zarostlý profil 99, autorovo rozložení 305, plný profil 261, uklizeno a prázdno 356; průnik louky se stavbou ani společná plocha žádná. Serverové květiny a stromy pod stavbou nemizí a nemusí: stojí v pruhu u břehu, kde se stavět nedá (`Obrys.OKRAJ` 6, stavba ruší až 2 study od plotu).
- **Počty dílů ve Workspace a snímky za sekundu (PC, jeden klient):** nový hráč 6573 → 6616, 60,3 → 60,3; plný profil 7014 → 7250, 60,3 → 60,3; zarostlý 7964 → 8037, 60,3 → 60,7; uklizeno a prázdno 6421 s loukou, 60,3 s loukou i se schovanou loukou. Simulovaný iPhone 16: 60,3 (jen simulace, o skutečném telefonu to nic neříká).
- **Chůze postavou (120505):** 30 bodů od mola bránou věže, ke dveřím arény a chovny, přes oba mosty, po trávníku Blossomu až na konec Frostu; všechny dosaženy, výška 2,71 až 3,45, nikde uvíznutí ani propad. Kamera Build na Farmlandu a Frostu: louka neruší náhled půdorysu. *(staré snímky smazány 24. 12.)*
- **Konzole:** bez chyb skriptů, jen známé varování k assetu 203785492.
- **Neověřeno:** skutečný telefon, dva klienti (pohled hosta na louku cizího ostrova), starý uložený profil z cloudu, chůze a iPhone znovu na posledním sestavení 121539 (od 120505 se změnily jen polohy překážek, květin, ozdob u stromů a kusů mostu). Vkus louky má posoudit autor; vypnout ji jde smazáním jednoho souboru.
- **Soubory k commitu:** `src/shared/Dominanty.luau`, `Hrad.luau`, `Ozdoby.luau`, `Krajina.luau`, `Obrys.luau`, `Zony.luau`, `Mosty.luau`, `Stavby.luau`, `src/server/Systems/Ostrovy/Svet.luau` (jen komentář), nový `src/client/Controllers/Louka.luau`, `docs/Testy.md` (T26), `docs/Deník.md`, `docs/Vzhled-*.jpg` (15 snímků). Necommitováno, předáno hlavní relaci.
- **První další krok:** projít sestavení 121539 v Play na profilu autora, commitnout a uložit verzi 15; potom louku ukázat autorovi a zkusit na skutečném telefonu.

### 20. 12. 2026 12:45 · Claude · commit cc84c10, verze 15 v cloudu
- **Co je nové proti verzi 14:** vizuální kontrola světa ([[Testy]] T26, záznam pomocné relace 12:25): překážky parcel už neprorůstají stromy a ploty, stromy Blossomu a Frostu stojí mimo stavební plochu, opravené ruce sněhuláka, koruna třešně a břečťan věže, darovaná aréna a chovna mají mezeru 2 study od ostatních staveb, louka na všech třech ostrovech (`Controllers/Louka.luau`, jen klient, schová se pod stavbou).
- **Play snímku 122126, jeden klient, PC (přesně commit cc84c10, 77 skriptů):** profil podobný autorovu (3 habitaty, 4 farmy, aréna (−21, 0), chovna (29, 0)). Se zarostlými parcelami 29 překážek na ostrově, s částečně uklizenými 13; pod půdorysem stavby žádná (`Stavby.uvolnitZony` při načtení uklidí, co by pod stavbou leželo), aréna a chovna zůstaly na místě. Pohled shora bez viditelného překryvu, konzole bez chyb skriptů.
- **Cloud:** export commitu cc84c10 synchronizován přes Rojo, délky devíti zdrojů se shodují s commitem. Krátký Play na profilu autora: všechny parcely uklizené (`zony` samé 0), 0 překážek, stavby na místě (habitaty (13, −13), (13, 13), (34, 34), aréna (−21, 0), chovna (29, 0)), zlato 23 159, 3 mazlíčci, louka vidět, konzole bez chyb skriptů. Uloženo jako **verze místa 15**. Zveřejnění dělá autor.
- **Druhý průchod nového hráče (hlášení relace „druhá“, sestavení 093825, nová čísla, skutečný čas):** vylíhnutí 1:40, Junior 7:28, zlato na arénu 8:17, první výhra asi 9:40, první úsek mostu 11:15, druhý mazlíček 12:50, druhý Junior 18:45, chovna asi 20:00, vejce z chovny hotové asi 22:25; vyzvednutí vejce neproběhlo (pád Studia). Jediné čekání na zlato: 49 s před arénou.
- **Běží:** průchod na dnešním stavu (relace „mezi“), délky rad na telefonu a texty (relace „druhá“), přístav po přestavbě a kontrola `Nakupy`, `Pisen`, `Pristav`, `Vlajky` (třetí relace, T27).
- **První další krok:** po jejich hlášení projít snímek v Play, commitnout a uložit verzi 16.

### 20. 12. 2026 12:44 · Claude (pomocná relace „druhá“) · texty a rady na telefonu, necommitováno

Úkol od vedoucí relace: délky rad a nových textů na simulovaném iPhonu 16, texty a testy se starými čísly, množné číslo u gemů a cedule parcel v záběru arény.

- **Změny ve zdroji (čtyři cílené náhrady, necommitováno):**
  - `shared/Texty.luau`: pomocná `gemu(pocet)` dává `1 gem` a `2 gems`; používají ji `cenaGemy`, `balicekGemu` a `gemyZaVyhru`. `umistitDo` a `radaHabitat` berou člen přes `clen` (`Pick an Earth habitat…`, `…place an Air Habitat…`). Ostatní texty s počtem jsem prošel hledáním ve zdroji: `gold` a `food` jsou nepočitatelné, `1 habitat` / `2 habitats` a `1 level` / `2 levels to Junior` už rozlišené byly, `room for {3, 4} pets` je vždy množné.
  - `client/Controllers/Zapas.luau`: `schovatCedule` a `vratitCedule`. Když kamera majitele přejde do arény (`namirit`), klient vypne všechny `BillboardGui` ve složce `Zones` svého ostrova (cedule parcel a úseků mostu) a při `Zapas.sledovat(false)` je zapne. Jen místně, ostatní hráči je vidí dál.
  - `client/Controllers/Hud.luau`: rada nahoře se schová, dokud v `PlayerGui` existuje vrstva `HatchScene` nebo `IslandScene` (vrstvy z `Sceny.preskoceni`). Důvod je nález níže.
- **Nález na telefonu (sestavení 122226, Play, simulovaný iPhone 16):** při líhnutí vyskakující mládě vynese štítek pod radu. Zapisovač po 0,04 s spočítal průnik textu `New!` s pruhem rady u 13 z 31 vzorků (až 49 × 23 px), u jména druhu u 5 z 31. V klidu štítek sedí pod radou, jak říká T24. U titulku nového ostrova průnik u 11 z 309 vzorků při vyskočení.
- **Sestavení:** `py -3 -I tools/studio_test.py` → `builds/Element-Isles-0.32.0-20261220-123738/LocalTest.rbxl`, 77 skriptů se `--!strict` (sestaveno z pracovní složky včetně rozdělaných změn ostatních relací v tu chvíli). Kontrola typů neproběhla, analyzátor není k dispozici.
- **Play, vlastní Studio, simulovaný iPhone 16 (733 × 391), jeden klient, zkušební profil přes `ServerStorage.Test`, 0 chyb a varování skriptů na klientu i serveru:**
  - Rada: pruh 359 × 37 px na y 45 až 82, horní řada (zlato, jídlo, gemy, Harbor) končí na y 37, Harbor je na x 622 až 721, rada na x 194 až 553. Nepřekrývají se.
  - Všech 50 textů řetězu (`RADA_*`, `rada*` se všemi větvemi a nejdelšími jmény, `chybiHabitat`) na kopii rámu rady: `TextFits` pravda u všech; výpočtem `TextService:GetTextBoundsAsync` se každý vejde nejvýš na dva řádky v plné velikosti 19. Nejdelší je `radaSetri` pro most, 93 znaků. (Sestavení 122226.)
  - Líhnutí: `New!` 49 × 25 px, `Puddlefin` 149 × 38, `Common` 96 × 27, `Tap to skip` 116 × 26 na y 252, všechny `TextFits` pravda. Na 123738 je rada během scény schovaná (340 vzorků se scénou, rada vidět u 3, tedy prvních 0,2 s) a po scéně zpět. *(starý snímek smazán 24. 12.)*
  - Dorůstání: nad mazlíčkem `Grew up!` / `Junior`, karta 233 × 42 px na y 43 s `Cindrake grew into a Junior!` (124 × 10) a `Baby → Junior` (91 × 14), po dokončení náběhu `TextFits` pravda; druhá zkouška Junior → Adult stejně. Karta leží pod horní řadou, Harbor nezakrývá. *(starý snímek smazán 24. 12.)* (Sestavení 122226.)
  - Nový ostrov: `Blossom` 159 × 47 px a `New island unlocked!` 256 × 30 px na tabuli 259 px, `TextFits` pravda, titulek pod horní řadou a nad `Tap to skip` (82 × 18 na y 197). Na 123738 je rada po celou dobu průletu schovaná (238 vzorků, 0 s radou). *(starý snímek smazán 24. 12.)*
  - Build: dlaždice `Fire / Free` aktivní, `Water`, `Earth`, `Air` s `No egg yet` neaktivní (109 × 40 px), nápověda `Your egg needs a Fire Habitat. The first one is free!`; při líhnutí `Pick a Water habitat with a free spot for your pet.`; bez místa `No room on your land. Clear junk with your tools or buy more land first.` s šedým Build here. Všechny `TextFits` pravda. *(starý snímek smazán 24. 12.)*
  - Obchod: `Needs a free spot / in an Earth Habitat` a `… in an Air Habitat`, `TextFits` pravda, tlačítko šedé. *(starý snímek smazán 24. 12.)*
  - Souboj (123738): před soubojem 8 zapnutých cedulí ve `Zones`, během pohledu do arény 0 zapnutých a 8 vypnutých, po Continue zase 8 zapnutých a kamera `Custom`. Výsledek `Victory!  +60 gold / +1 gem`. *(starý snímek smazán 24. 12.)*
  - Místo před dveřmi (123738): aréna na (−16, −16); kolem jejích dveří je 37 míst, kde `Stavby.lze` habitat povolí, 6 z nich leží ve čtverci před dveřmi a `Stavby.volnoPredDvermi` je vyřadí (výpočet na živém profilu). Náhled nového habitatu v Build stál mimo čtverec (střed 357, 36; dveře 344, 16).
- **Neověřeno:** množné `+2 gems` v Play (jen zdroj), cedule z pohledu druhého klienta (jen zdroj: `Enabled` se mění na klientu majitele), skutečný telefon.
- **Nález pro autorku `Zapas.luau`:** na telefonu jméno nad vlastním bojovníkem (`Cindrake Lv.4`) zasahuje do horní řady u gemů, viz snímek souboje. Neupravoval jsem.
- **Testy:** [[Testy#T22 První hodina nového hráče|T22]] má nová čísla (12 sklizní, aréna 300, časy z průchodu na 093825) a nové kroky: důvod u výběru živlu, výzva Nests ze vstupu brány, přednost výzvy budovy u dveří, místo před dveřmi, `+1 gem`, cedule při souboji a krok 16 s délkami textů na telefonu.
- **První další krok:** vedoucí relace commitne; při příštím Play se dvěma klienty zkontrolovat, že host cedule při souboji majitele vidí.

### 20. 12. 2026 13:15 · Claude (pomocná relace) · druhý průchod nového hráče (T22), necommitováno
Zadání od vedoucí relace: projít celou novou hru znovu na dnešním stavu a zapsat čas, zlato, jídlo a radu u každého kroku. Tabulka patří vedle té z 09:32, tu neměním. Délky rad na telefonu a opravy textů dělá jiná relace (záznam 12:44); do `Hud.luau` a `Texty.luau` jsem nesahal, nálezy jsou níže k předání.

- **Jak:** Play ve vlastní kopii Studia, sestavení `builds/Element-Isles-0.32.0-20261220-121539` (stav commitu cc84c10, tedy ještě bez oprav z dae3e40: `+1 gems`, cedule při souboji a rada při scénách jsou tu ve starém stavu). Jeden klient, PC 1914 × 772, úplně nový hráč. Jen klávesa E, klepnutí myší na dlaždice a okna a chůze postavou; žádný `Test:Invoke("profil")` a **žádné zkracování času**, plodiny, líhnutí i křížení běžely skutečný čas. Sázení, sklizeň a krmení jsem klepal ve smyčce po 27 s (20 s růstu a 7 s klepání), to odpovídá hráči, který nezahálí. Ostatní kroky zdržuje odezva mých nástrojů o 5 až 10 s na krok, člověk by byl stejně rychlý nebo rychlejší.

| Krok | Rada, která k němu vedla | Čas | Zlato · jídlo | Šlo to hned? |
|---|---|---|---|---|
| Start u mola | `Welcome to Farmland! Walk up to an egg and take your first pet egg. It is free.` | 0:09 | 100 · 0 | ano, E u stojanu |
| Vejce v rukou | `Carry your egg into the Hatchery castle!` | 0:16 | 100 · 0 | ano |
| Vejce ve věži | `Open Build and place a Fire Habitat for your pet. The first one is free!` | 0:18 | 100 · 0 | ano, náhled stál hned na volném místě |
| Habitat stojí, vejce hotové | `Your egg is ready! Open Nests, press Hatch! and pick a habitat.` | 0:58 | 100 · 0 | ano |
| Vylíhnuto | `Your baby is hungry! Open Build and add a farm house to grow food.` | 1:20 | 100 · 0 | ano, scéna líhnutí nic nezakryla |
| Farm House, zasazeno | (okno Farm jsem otevřel hned, radu o sázení jsem nezachytil) | 1:50 | 90 · 0 | ano |
| První sklizeň | `Your crops are ready. Harvest them in the Farm!` | 2:18 | 90 · 0 | ano |
| První krmení, Lv 2 | `You have food! Open Collection and feed your baby so it grows up.` | 2:45 | 80 · 25 → 5 | ano |
| Smyčka farmy (11 sklizní) | střídá se `Your crops are ready…` → `You have food!…` → `Your crops are growing. Collect your gold meanwhile!` | 3:07 až 8:42 | 137 → 315 · 0 až 30 | ano, zlata je pořád dost na sázení |
| Junior Lv 4 | `Your pet is ready to fight. Open Build and add an Arena (300 gold)!` | 8:45 | 315 · 0 | ano, zlato už bylo; karta `Cindrake grew into a Junior!` je pod radou a nic neblokuje |
| Aréna stojí | nejdřív `Your crops are ready…` a `You have food! … feed your pets to level them up.`, teprve potom `Your pet is ready to fight! Open Battle and beat Tower Floor 1.` | 9:05, rada o souboji 9:32 | 15 · 0 | ano, ale farma má 27 s přednost před prvním soubojem |
| První výhra | `Victory! +60 gold +1 gems`, potom `The bridge to Blossom is blocked. Walk there, buy the next part at its sign and clear it!` | 10:20 | 167 · 0 | ano, po Continue se vrátí okno Battle a kamera |
| První úsek koupen | `Your bridge part is paid. Walk to the bridge to Blossom and clear it with your tools!` | 10:54 | 67 · 0 | ano |
| První úsek uklizen | `No room to build yet. Clear the junk on your land with your tools!` | 11:28 | 82 · 0 | **ano, ale trvalo to 1:51:** druhý výběh se vejde až po úklidu všech šesti překážek startovní parcely a rada neříká, co se má stavět |
| Parcela uklizena | `Two different pets can make a new kind. Open Build and add a Water Habitat (60 gold)!` | 13:19 | 112 · 0 | ano |
| Water Habitat stojí | `Your Water Habitat is waiting. Open the Shop and buy a Water egg!` | 13:43 | 52 · 0 | ano (vejce 50) |
| Vejce koupeno, líhne se | `Nice win! Sail to the Harbor (top right) and play a song to earn your flag.`, po Collect `The bridge to Blossom is blocked…` | 14:02 | 2, po Collect 339 | **rada vede jinam:** 12 s před hotovým vejcem posílá do přístavu nebo utratit 150 za další úsek |
| Druhé vejce hotové | `Your egg is ready! Open Nests, press Hatch! and pick a habitat.` | 14:15 | 339 · 0 | ano |
| Druhé mládě | `Feed your baby with food from the farm. Plant Berries in the Farm!` | 14:34 | 339 · 0 | ano |
| Smyčka farmy (12 sklizní) | stejné tři rady | 14:47 až 21:03 | 329 → 1034 · 0 až 25 | ano; zlato jen přibývá, není za co utrácet |
| Druhý Junior | `Your land is full. Walk to a "Buy land" sign, buy the next parcel (50 gold) and clear it!` | 21:07 | 1034 · 0 | ano |
| Parcela 2 koupena | `Your pets are grown up. Open Build and add a Breeding Den (300 gold)!` | 21:29 | 984 · 0 | ano, bez úklidu; jediné volné místo má ale překážku 3 study před dveřmi chovny |
| Chovna stojí | `Two of your pets are grown up. Walk to your Breeding Den and breed them!` | 21:50 | 684 · 0 | ano |
| Křížení běží | okno `Vapurr 100% / Uncommon`, Breed (200), `Breeding… 56s`; rada mezitím `The bridge to Blossom is blocked…` | 22:22 | 484 · 0 | ano |
| Vejce v chovně hotové | `Your new egg is ready! Walk to your Breeding Den and collect it.` | 23:25 | 484 + 400 v pokladnách | ano, jedno E a vejce je v hnízdě věže (líhnutí 2:00) |
| Druhý úsek mostu | `The bridge to Blossom is blocked…` → `Your bridge part is paid…` | koupen 24:09, uklizen 24:40 | 956 → 806 → 821 | ano |
| Třetí úsek koupen | stejné | 24:55 | 571 | ano |
| Kříženec hotový | `Your egg is ready! Open Nests, press Hatch! and pick a habitat.` (má přednost před zaplaceným úsekem) | 25:28 | 581 | ano, vylíhnuto dlaždicí Nests přímo z mostu |
| Kříženec vylíhnut | `Your bridge part is paid…` | 25:42 | 581 · gemy 4 · +240 zlata/min | ano |
| Blossom odemčen | `Feed your baby with food from the farm. Plant Berries in the Farm!` | 25:54 | 586 | ano, kamera zpět `Custom`, ovládání vrácené |

- **Proti prvnímu průchodu (09:32):** Junior 8:45 (tehdy 12:10), aréna 9:05 (12:44), první výhra 10:20 (13:38), chovna 21:50 (31:11), vejce z chovny 23:27 (34:04). Shoduje se s časy v T22 kroku 14.
- **Čekání na zlato:** nikde. Nejtěsněji bylo po aréně (15 zlata, sázení stojí 10) a po druhém vejci (2 zlata, v pokladně 335). Od 15. minuty zlato jen roste (1034 u druhého Juniora, 586 po všem); k rozhodnutí, čísla neměním: během krmení druhého mláděte (14:34 až 21:07) hráč utrácí jen 10 zlata za sázení a vydělá přes 700.
- **Scény:** líhnutí (2×), souboj, dorůstání (2×) ani odemčení ostrova nezablokovaly další klepnutí. 24 krmení za sebou: žádné okno ani vrstva přes obrazovku, karta jen při změně fáze. Zapisovač u jednoho krmení: bobule 8 dílů, 6 srdíček, štítek `LevelUp`, 2 zdroje částic, po 10 s ve Workspace nic nezbylo. Průlet nad Blossomem jsem **nezachytil**: snímek přišel až po něm (nápis ještě dobíhal a z pohledu postavy ho ořízl horní okraj obrazovky).
- **Nálezy k předání (rady a řetěz, soubory jiné relace):**
  1. Líhnutí druhého vejce: `Nice win! Sail to the Harbor…` a po Collect `The bridge to Blossom is blocked…`. Dokud se líhne vejce a hráč nemá dva dorostlé, měla by rada čekat s ním (`Your egg is hatching…`) nebo vést farmou.
  2. `No room to build yet. Clear the junk on your land with your tools!` neříká, na co místo je (o druhém výběhu se hráč dozví až po úklidu), a po dnešních polohách překážek musí pryč všech šest kusů, i když dva z nich (pařez a kamenné desky u břehu) nevadí. Návrh textu: `No room for a Water Habitat yet. Clear the junk on your land with your tools!`
  3. Chovna po koupi parcely 2: `kdeStavet` řekne „ano", i když žádné místo nenechá volno před dveřmi; náhled pak vezme první místo, kam se vejde, a u dveří stojí hromada hlíny s vlastní výzvou. Návrh: u arény a chovny počítat za „ano" jen místo, kde platí `Stavby.volnoPredDvermi`, jinak poslat uklidit. *(starý snímek smazán 24. 12.)*
  4. Po stavbě arény má sklizeň a krmení přednost před prvním soubojem (27 s). Hráč právě zaplatil 300 a čeká souboj; návrh: s arénou a `patro == 0` dát souboj před farmu.
  5. Rada `…buy the next parcel (50 gold) and clear it!`: úklid potřeba nebyl, chovna se vešla hned.
  6. Při líhnutí křížence okno píše `Pick a Fire habitat with a free spot for your pet.`, tlačítko Place je ale na ohnivém i vodním výběhu.
  7. U arény se na (37, −36) nabízí současně výzva překážky i `Battle / Arena` (dveře 9 studů, dosah 10).
  8. Cedule `Land for sale · 50 gold / Walk here and buy it` prosvítá skrz pruh rady, když stojí za ním (snímek Juniora). *(starý snímek smazán 24. 12.)*
  9. Při každém krmení se přestaví celý model `Farma` (26 dílů), i když se farma nezměnila.
- **Snímky:** `docs/T22b-1` až `T22b-9` (Junior s kartou, souboj, výhra, náhled Water Habitatu, druhé mládě, okno Breed, chovna s překážkou u dveří, kříženec vylíhnutý z mostu, Blossom odemčen).
- **Konzole:** bez chyb skriptů hry (jediná zapsaná chyba je z mého měřicího příkazu), známé varování k assetu 203785492.
- **Neověřeno:** průlet kamery v tomto průchodu, totéž na sestavení s commitem dae3e40, telefon, druhý klient.
- **První další krok:** vedoucí relace předá nálezy 1 až 6 relaci, která má `Hud.luau` a `Texty.luau`; po opravě zopakovat kroky „vejce koupeno" a „parcela 2 koupena" ze zkušebního profilu.

### 20. 12. 2026 13:30 · Claude · commit dae3e40, verze 16 v cloudu (autor chce verzi na hraní)
- **Co je nové proti verzi 15:** `+1 gem` / `+2 gems`, člen `an` u Earth a Air, cedule parcel schované při souboji, rada schovaná při scéně líhnutí a průletu (commit dae3e40, záznam pomocné relace 12:44).
- **Play, jeden klient, PC, sestavení 124513 (přesně zdroje commitu dae3e40):** 10 zapnutých cedulí parcel → při souboji 0 → po Continue 10; výsledek `Victory! +60 gold +1 gem`; kamera po souboji Custom; konzole bez chyb skriptů. Stejné sestavení je uložené v `builds/Element-Isles-0.32.0-20261220-124513/LocalTest.rbxl` (čistý začátek bez ukládání).
- **Cloud:** rozdíl Rojo jen Texty, Hud, Zapas; tři kontroly zdrojů podle řetězců; krátký Play na profilu autora (zlato 23 159, 3 mazlíčci, 3 habitaty, 4 farmy, aréna a chovna na místě), konzole bez chyb skriptů. Uloženo jako **verze místa 16**. Zveřejnění dělá autor.
- **Druhý průchod nového hráče (relace „mezi“, záznam 13:15, sestavení 121539, skutečný čas bez zkracování):** Junior 8:45, aréna 9:05, první výhra 10:20, chovna 21:50, vejce z chovny 23:27, kříženec 25:42, Blossom 25:54; na zlato se nikde nečeká. Devět nálezů v radách a stavbě (rada při líhnoucím se vejci, text `No room to build yet`, místo arény a chovny bez volných dveří, pořadí rad po aréně, text okna u křížence, souběh výzev u arény, cedule pod pruhem rady, přestavba modelu farmy) opravuje táž relace.
- **Běží:** těch devět oprav; přístav po přestavbě a kontrola `Nakupy` (T27); štítek bojovníka na telefonu a podklady pro stránku hry.
- **První další krok:** po hlášeních projít snímek v Play, commitnout a uložit verzi 17.

### 20. 12. 2026 13:02 · Claude (pomocná relace „druhá“) · záběr souboje na telefonu a podklady pro stránku hry, necommitováno

- **Záběr souboje na telefonu (`client/Controllers/Zapas.luau`, `namirit`, dvě cílené náhrady):** na nízké obrazovce (`ViewportSize.Y < 500`) stojí bojovníci na 0,69 výšky místo 0,58, horní okraj záběru je na 0,24 místo 0,2 a zorné pole se smí rozšířit do 80° místo 78°. Na vyšší obrazovce (PC) platí původní čísla beze změny.
  - **Jak chybu vyvolat (sestavení 124558, simulovaný iPhone 16, Play):** horní řada HUDu končí na y 38, pruh souboje začíná na y 228. Boss s Baby, Juniorem i Adultem: štítek `Tower Boss` na y −11 až 31, tedy 50 px nad koncem horní řady. Adult proti bossovi: štítek vlastního mazlíčka přes gemy 73 × 2 px. Junior proti běžnému patru: přes gemy 74 × 9 a jídlo 36 × 9 px. Adult proti běžnému patru: přes gemy 74 × 14 px.
  - **Nové hodnoty zkoušené v téže hře kopií `namirit` (kamera nastavená ze zkušebního kódu, sestavení 124558):** boss s Baby, Juniorem i Adultem: `Tower Boss` na y 48 až 88 (9 px pod horní řadou), štítek vlastního mazlíčka 52 až 115 px pod horní řadou, nohy 15 až 19 px nad pruhem souboje, zorné pole 78,1 až 78,8°. Junior proti běžnému patru: 14 px pod horní řadou. Adult proti běžnému patru: 10 px pod horní řadou. Nikde žádný průnik s horní řadou, Harborem ani pruhem souboje.
  - **Skutečný kód (sestavení 125158, simulovaný iPhone 16, Play):** Adult Cindrake Lv 8 proti bossovi: `Tower Boss` y 48 až 88, `Cindrake Lv.8` y 94 až 124, nohy 17 a 18 px nad pruhem, zorné pole 78,8°, 0 průniků, 0 chyb. Shoduje se se zkouškou. *(starý snímek smazán 24. 12.)* Baby a Junior jsem se skutečným kódem znovu neměřil.
  - **PC (sestavení 125158, 1894 × 742, Play):** stejný souboj má zorné pole 78°, nohy na 0,58 výšky, 0 průniků. To jsou původní hodnoty, záběr se nezměnil. Štítek bosse leží na PC na y 30 až 111, horní řada končí na y 58: je ve výšce horní řady, ale vodorovně mezi gemy a Harborem, takže nic nepřekrývá. To je starý stav, neupravoval jsem ho.
- **Podklady pro stránku hry:** [[Vydání]] a složka `docs/vydani/`. Pět náhledů (věž s vejci a hráčem, výběh se třemi mazlíčky, souboj s bossem, chovna s vejcem, most na Blossom a Frost), dva navíc (praskající vejce nad souostrovím, tři ostrovy shora) a tři kandidáti na ikonu. Náhledy mají 1319 × 742 (výřez 16 : 9 ze snímku 1894 × 742), tedy méně než 1920 × 1080, a nejsou zvětšené. Ikony mají 512 × 512, zmenšené z výřezů 742 a 560 px. K tomu anglický popis ve dvou odstavcích a pět klíčových slov.
  - **Jak snímky vznikly (sestavení 125158, Play na PC, jeden klient):** zkušební profil s 24 uklizenými parcelami a hotovými mosty, 6 habitatů (Fire 3, Water 2, Earth 2, Air 1, Water 3, Air 2 na třech ostrovech), 4 farmy úrovně 3 s úrodou, aréna (−18, −14), chovna (24, 6), 11 mazlíčků (4 základní druhy a kříženci Vapurr, Magmaw, Voltail, Frostnip, Bloomtail, Dunerake ve fázích Baby, Junior, Adult), tři vejce v hnízdech věže, křížení v chovně, patro 10. Místa staveb vybral výpočet přes `Stavby.lze` a `Stavby.volnoPredDvermi`. Kamera přes `screen_capture` s vlastní polohou, HUD schovaný místně. U výběhu jsem postavu postavil k plotu, aby se mazlíčci otočili ke kameře. Scény líhnutí jsem zpomalil a zastavil přes `HatchSceneSpeed`. Konzole klienta i serveru bez chyb.
  - **Neověřeno:** věta popisu o přístavu (přístav právě přestavuje jiná relace, v tomto sestavení jsem ho neprocházel).
- **Nedotčeno:** `Pisen`, `Pristav`, `Vlajky`, `Lihnuti`, `Krmeni`, `NovyOstrov`. Do [[Testy#T23 Souboj v aréně|T23]] jsem nezapisoval, čísla výše se do něj dají převzít.
- **První další krok:** vedoucí relace commitne; autor vybere ikonu a náhledy, případně je pořídí znovu v okně 1920 × 1080 podle poloh kamery ve [[Vydání]].

### 20. 12. 2026 13:05 · Claude (pomocná relace) · přístav po přestavbě (T27), necommitováno
Zadání od vedoucí relace: projít přístav a společný svět po dnešních změnách, opravit jasné chyby vzhledu, udělat tři návrhy vzhledu a zkontrolovat zdroj `Pristav`, `Pisen`, `Vlajky` a `Nakupy`. Scénář je [[Testy#T27 Přístav po přestavbě|T27]].

- **Jak:** Play ve vlastní kopii Studia, sestavení `122339` (před změnami) až `125757` (konečné). Jeden klient PC 1274 × 420, simulovaný iPhone 16 (733 × 391, dotyk), dva klienti přes `ExecuteMultiplayerTestAsync(2, "x")` na sestavení `124312` a krátce znovu na konečném `125757`. Zkušební profil přes `ServerStorage.Test`, zprávy počítané na serveru.
- **Prošlo beze změny:** cesta tam i zpět, sólo melodie s vodním kolem, okno Sails (vzor a cíl), návrat se vzorem, výzvy u věže, arény, chovny a mostu, Build, louka. Ve dvou klientech duet, výměna rolí, plachta viděná druhým hráčem, návštěva a pohled hostitele. Konzole serveru i klientů bez chyb hry; server přijal 3743 zpráv při záplavě bez chyby.
- **Opraveno:**
  1. Okraj mola: boční stěny pruhů prken a lemu ležely ve stejných rovinách (největší překryv 197,6 studu²). Prkna teď leží na lemu (`Pristav.luau`).
  2. Vodní kolo zasahovalo lopatkami 0,7 studu do lemu a viselo bez opory. Osa je o 1,5 studu dál a nese ji trám mezi dvěma kůly.
  3. Líhnutí spuštěné z přístavu odneslo majiteli kameru na 2,5 s k věži 310 studů daleko. Majitel mimo svůj ostrov teď dostane jen zvuk a hvězdy (`Lihnuti.luau`, 7 řádků); po opravě 0 snímků se skriptovanou kamerou.
  4. Kamera po příjezdu držela směr z domova: z krajního výstupu mířila přes vodní kolo, na telefonu (režim Follow) stála čelem od varhan, 125° od směru postavy. Po plavbě a po souboji spuštěném z přístavu se staví za postavu; měřeno 0 až 4° na PC, iPhonu i doma. *(staré snímky smazány 24. 12.)*
  5. Při souboji spuštěném z přístavu překrýval panel melodie jmenovku mazlíčka. Panel se schová, dokud kamera ukazuje arénu. *(starý snímek smazán 24. 12.)*
  6. V místním testu se dvěma klienty psala výzva u člunu „Visit ?'s island“ a tlačítko návštěvu neodeslalo, protože hledání majitele nepočítalo se záporným id. Ve skutečné hře se to neprojeví. Na konečném sestavení píše u vlastního člunu „Sail home“, u cizího „Visit Player1's island“ a klepnutí hosta přenese na ostrov 1.
  7. Plochy pro prst na telefonu: Sails 99 × 23 → 99 × 42 px, Play 89 × 27 → 89 × 41, výzva u člunu 219 × 33 → 219 × 41, křížek 29 × 26 → 42 × 33.
- **Tři úpravy vzhledu** (`shared/Nabrezi.luau`, 156 dílů, 13 kolizních, 8 světel): kůly s lucernami a šňůrou praporků kolem mola; kamenná hradba a dvě věže s praporci za varhanami; tmavé pódium pod deskami, podpěra kola, bedny a sudy. Přístav měl 235 dílů, má 415 včetně člunu s vlajkou. Na PC 60,0 snímků doma a 60,3 v přístavu, nejdelší snímek 18,4 ms. Kontrola geometrie: nic ve vzduchu kromě člunu na hladině, žádné dvě různobarevné plochy v jedné rovině. Měřítko mola (poloměr 38) jsem neměnil: výstupy, čluny a kamera melodie na něm závisí a s kulisou už vedle ostrovů nepůsobí prázdně.
- **Kontrola zdroje** (čtení a pokusy v Play, T27 krok 8). Klient nic nezíská bez zaplacení, nejedná za jiného hráče a špatné typy server odmítne. Drobnosti, neopravoval jsem:
  - `Pristav.luau:161` · cesta do přístavu a domů nekontroluje `ostrov.platny` jako návštěva na řádku 182. Oprava: přidat `or not ostrov.platny`.
  - `Pisen.luau:186` · `Molo.rada(klic)` dělí text dřív, než omezí jeho délku. Oprava: `or #klic > 32` před voláním.
  - `Pisen.luau:216` · `minuleRole` drží odkaz na hráče i po odchodu. Oprava: vynulovat v `PlayerRemoving` (řádek 489).
  - `Nakupy.luau:33–36` · id nákupu se zapíše před gemy a výsledek `Data.pridatGemy` se nečte. Oprava: zapsat id až po úspěšném připsání, jinak vrátit `NotProcessedYet`.
  - `Nakupy.luau:30` · neznámé id produktu vrací `NotProcessedYet` potichu. Oprava: `warn` s id produktu.
  - `Nakupy.luau:39` · nákup se potvrdí až po uložení a dvakrát se nepřipíše (id se zapíše před prvním čekáním, `bezUkladani` platí jen ve Studiu). Bez zámku relace může starší server přepsat novější uložení i s gemy; hráč by o ně přišel, zdvojit nejdou.
- **Neověřeno:** skutečné nákupy, zvuky poslechem, skutečný telefon, tři a více hráčů, plné molo osmi člunů. Druhý běh se dvěma klienty byl kvůli paměti stroje krátký (příjezd obou s kamerou 0° od směru postavy, výzvy u člunů, návštěva tlačítkem); konzoli jsem v něm nečetl a duet neopakoval. Kontrolu typů `--!strict` nemám čím spustit, skripty v Play běžely bez chyb. Snímky „po“ z PC vznikly se zkušebním profilem, proto je na nich rada o výběhu.
- **Změněné soubory:** `src/shared/Nabrezi.luau` (nový), `src/server/Systems/Pristav.luau`, `src/client/Controllers/Pisen.luau`, `src/client/Controllers/Lihnuti.luau`, `docs/Testy.md`, 15 snímků `docs/T27-*.jpg`.
- **První další krok:** vedoucí relace rozhodne o drobnostech ze zdroje a commitne; potom T27 na skutečném telefonu.

### 20. 12. 2026 14:00 · Claude (pomocná relace) · opravy devíti nálezů z druhého průchodu (T22), necommitováno
Zadání od vedoucí relace: opravit nálezy ze záznamu 13:15, ověřit každý v Play na nastaveném stavu a body 1 až 5 ještě krátkým průchodem od nuly po první výhru; PC a simulovaný iPhone 16. Vycházel jsem z dae3e40.

| Nález | Co hráč uvidí teď | Kde |
|---|---|---|
| 1. Rada při líhnutí druhého vejce vedla do přístavu a k mostu | Dokud se vejce líhne a hráč nemá dva dorostlé, rada zůstává u farmy: `Your egg is hatching. Plant some Berries in the Farm meanwhile!`, potom `Your crops are growing…` | `Hud.luau` (`radaSMazlickem`, `lihneSe`) |
| 2. `No room to build yet…` neříkalo co a které kusy | `No room for a Water Habitat yet. Clear the glowing junk on your land with your tools!` a kusy, které opravdu překáží, žlutě svítí (i skrz stromy) | `Hud.luau` (`hledatMisto`, `oznacitKusy`), `Stavby.kusyVCeste`, `Texty.radaMistoUklid` |
| 3. Chovna šla postavit s překážkou před dveřmi | Rada počítá za volné jen místo, kde zůstane volno před dveřmi; jinak chce úklid a rozsvítí nejmenší počet kusů. Náhled v Build pak stojí na místě s volnými dveřmi | `Hud.luau` (`hledatMisto`) |
| 4. Po stavbě arény měla farma přednost před soubojem | S arénou, Juniorem a `patro = 0` je první souboj před sklizní a krmením | `Hud.luau` |
| 5. `…and clear it!`, i když úklid potřeba nebyl | Rada zkusí, jak by stavba dopadla s koupenou parcelou; když se vejde hned, věta končí `…and buy the next parcel (50 gold)!` | `Hud.luau` (`kdeStavet` s parcelou), `Texty.radaParcela` |
| 6. Kříženec: `Pick a Fire habitat…` | `Pick a Fire or Water habitat with a free spot for your pet.`, bez místa `No free Fire or Water habitat. Build one or upgrade one first.` | `Texty.umistitDo`, `Texty.chybiHabitat`, `Stavba.luau`, `Hud.luau` |
| 7. Souběh výzev u arény | Pravidlo od chovny platí i pro arénu a nově i dál než 6 studů: v dosahu výzvy budovy se vypne výzva překážky, ke které je dál než ke dveřím | `Naradi.luau` (`dvereVDosahu`, `prednostBudov`) |
| 8. Cedule parcel prosvítaly skrz radu | Pruh rady má plný podklad (průhlednost 0). Schovávání cedulí podle promítnutí jsem zavrhl: plný podklad zakryje jakýkoli text ze světa najednou a cedule mizející při pohybu kamery by rušila víc | `Hud.luau` |
| 9. Model `Farma` se stavěl znovu při každé obnově ostrova | Farma má podpis (místa a úrovně); beze změny zůstává stát, při sázení a sklizni se vymění jen cedulka `Cedule_i` a rostliny | `Farma.luau`, `Tvorove.luau` |

- **Proč se výběh vešel až po všech šesti kusech (bod 2):** chyba v `Stavby.lze` ani v `kdeStavet` to nebyla. Výpočet nad sdílenými moduly ve Studiu (výběh na (14, −14), farma (8, −28), aréna (34, −16), všech 64 kombinací ležících kusů startovní parcely): vodní výběh se vejde, jakmile zmizí kusy 1 (20, −45) a 3 (33,5, −42); kusy 2, 4, 5 a 6 můžou zůstat (5 míst kolem (24, −36)). V průchodu jsem uklízel od vzdálených kusů, protože rada neřekla které, a rozhodující dva přišly na řadu poslední. Teď je rada ukáže.
- **Sestavení:** `py -3 tools/studio_test.py` → `builds/Element-Isles-0.32.0-20261220-130127/LocalTest.rbxl` (pracovní složka včetně rozdělaných změn ostatních relací). Kontrola typů neproběhla, analyzátor není k dispozici; skripty v Play běžely bez chyb.
- **Play, vlastní Studio, jeden klient, PC 1914 × 772, stavy přes `ServerStorage.Test`:**
  - Bod 2: rada o vodním výběhu, svítí `Zone_1/Junk_1` a `Junk_3`; po jejich odklizení (`zony[1] = 58`) nesvítí nic a rada je `Two different pets can make a new kind. Open Build and add a Water Habitat (60 gold)!`. *(starý snímek smazán 24. 12.)*
  - Bod 1: vejce se líhne 40 s, 339 zlata: `Your egg is hatching. Plant some Berries…` → po zasazení `Your crops are growing…` → `Your crops are ready…` → `Your egg is ready!…`. Přístav ani most se neobjevily.
  - Body 3 a 5: parcela 2 nekoupená `…buy the next parcel (50 gold) and clear it!`; koupená a plná `No room for a Breeding Den yet…`, svítí jen `Zone_2/Junk_4`; po jeho odklizení `…add a Breeding Den (300 gold)!`, náhled v Build a postavená chovna na (−14, −16), `Stavby.volnoPredDvermi` pravda, 0 kusů v cestě. *(starý snímek smazán 24. 12.)* Zastavěná startovní parcela s jedním Juniorem: `Your land is full. Walk to a "Buy land" sign and buy the next parcel (50 gold)!` (po koupi je bez úklidu 19 míst pro výběh).
  - Bod 4: zralá úroda a 50 jídla, rada `Your pet is ready to fight! Open Battle and beat Tower Floor 1.`
  - Bod 6: okno Build `Pick a Fire or Water habitat with a free spot for your pet.`, Place na obou výbězích; s plnými výběhy rada `No free Fire or Water habitat. Build one or upgrade one first.` *(starý snímek smazán 24. 12.)*
  - Bod 7: dveře arény (34, −27), plevel (34, −42). Na (34, −38): `Dig` zapnutá, aréna 10,1 studu (mimo dosah). Na (34, −35): `Dig` vypnutá, `Battle` zapnutá (dveře 7,2, plevel 7,3). Na (34, −32): `Dig` vypnutá. Po odchodu na (34, −44) `Dig` zase zapnutá.
  - Bod 8: `BackgroundTransparency` pruhu rady 0, na snímcích nic neprosvítá.
  - Bod 9: krmení: 0 nových modelů `Farma`, 0 nových dílů. Sklizeň a zasazení: 0 nových modelů, 2 díly cedulky při každé změně a rostliny (3 fáze po 6 dílech). Stavba druhé farmy: 1 nový model, podpis `1:1,8,-28,1;2:1,16,-28,1`, nový domek roste (největší díl 2,19 → 3,03 → 2,90 za 0,5 s), starý stojí celou dobu na 2,90; úroda na první farmě zůstala ve fázi 4.
  - Hledání místa: jeden průchod mřížkou trvá 9 až 13 ms na PC (výpočet stejných kroků na serveru) a dělá se jednou po změně rozložení, výsledek se pamatuje.
- **Krátký průchod od nuly po první výhru (PC, stejný Play, nový profil):** vejce 0:11, věž 0:16, výběh a líhnutí do 0:59, farma 1:09, první sklizeň a krmení 1:52 po skutečném růstu. Dalších jedenáct sklizní jsem **zkrátil** háčkem (`jidlo = 275`, `zlato = 315`), krmení už klepáním: Junior ve 2:15, `…add an Arena (300 gold)!`. Arénu jsem postavil se zralou úrodou na poli: rada hned `Your pet is ready to fight!…` (3:00), výhra nad patrem 1, potom `Your crops are ready…`, `You have food!…`, `Your pets earned enough for the first bridge part. Tap Collect (top left)!` a `The bridge to Blossom is blocked…`. Rady vejce, věže, výběhu, farmy a krmení beze změny.
- **Simulovaný iPhone 16 (733 × 391, dotyk), stejný Play:** pruh rady 359 × 37 px, `TextFits` pravda u všech nových textů včetně nejdelších (`No room for an Earth Habitat yet…` 86 znaků, `…buy the next parcel (1000 gold) and clear it!` 91 znaků), vždy dva řádky. Svítící kusy jsou vidět, okno Build u křížence `Pick a Fire or Water habitat…` (`TextFits` pravda), Place na obou. *(staré snímky smazány 24. 12.)* Průchod od nuly jsem na telefonu neopakoval.
- **Konzole:** bez chyb a varování skriptů, jen známé varování k assetu 203785492.
- **Neověřeno:** vylepšení farmy po změně (jen zdroj: úroveň je v podpisu, model se postaví znovu jako dřív), druhý klient (svícení i vypínání výzev je jen u majitele, host nic nevidí: jen zdroj), skutečný telefon, délka hledání místa na skutečném telefonu.
- **K rozhodnutí vedoucí relace:** po prohraném prvním souboji s Juniorem rada dál vede do arény a ne na farmu (okno souboje radí krmit); horní karty zlata, jídla a gemů jsou pořád lehce průhledné (0,06), cizí cedule skrz ně při pohledu od břehu slabě prosvítá.
- **Změněné soubory:** `src/client/Controllers/Hud.luau`, `src/client/Controllers/Naradi.luau`, `src/client/Stavba.luau`, `src/server/Systems/Farma.luau`, `src/server/Systems/Tvorove.luau`, `src/shared/Stavby.luau`, `src/shared/Texty.luau`, `docs/Testy.md` (T22 kroky 8, 10 a nový 18), `docs/T22c-1` až `T22c-5`.
- **První další krok:** vedoucí relace commitne; při příštím Play se dvěma klienty ověřit, že host svícení nevidí a výzvy hostitele se mu nemění.

### 20. 12. 2026 13:35 · Claude · commit 16dfab7, verze 17 v cloudu, nápady autora N1 až N8 rozdané

- **Co je ve verzi 17:** devět oprav z druhého průchodu nového hráče (záznam 14:00 výše), přístav po přestavbě s `shared/Nabrezi.luau` (záznam 13:05), záběr souboje na nízké obrazovce (záznam 13:02), kontroly v `Pristav.luau` a `Pisen.luau` a pořadí zápisu v `Nakupy.luau` (ID nákupu až po připsání gemů, varování u neznámého produktu, zkušební účtenka přes `Test:Invoke("nakup", …)`).
- **Play, jeden klient, PC, moje Studio, snímek pracovní složky 131921 (zdroj = commit 16dfab7):** vymyšlená účtenka známého balíčku: gemy 0 → 50, podruhé se stejným ID zůstává 50, neznámý produkt nic nepřipíše a vypíše varování (rozhodnutí je ve všech třech případech `NotProcessedYet`, protože sestavení bez ukládání nákup nepotvrzuje). Farma: po zasazení i po dvou krmeních je `Obsah.Farma` tatáž instance, 0 nových modelů, cedulka `Cedule_1` se změnila na bobule. Aréna na (−26, −50) a chovna na (24, −38) postavené na místech, kde `Stavby.volnoPredDvermi` platí; rada potom `Your pet is ready to fight! Open Battle and beat Tower Floor 1.`, podklad rady má průhlednost 0. Přístav: 391 dílů, 8 světel, po připlutí kamera 0° od směru postavy a `Custom`, cesta domů vrátí postavu na ostrov. Konzole klienta i serveru: jen známé varování k assetu 203785492 (v `src/` to číslo není) a očekávané varování `[Nakupy] Neznamy produkt 999`.
- **Neověřeno mnou v tomto běhu:** souboj na telefonu, svítící překážky, text křížence, líhnutí z přístavu a dva klienti v přístavu; ty ověřily pomocné relace (záznamy 13:02, 13:05, 14:00). Skutečný nákup nikdo nezkoušel.
- **Cloud:** Rojo ukázal rozdíl jen v 15 souborech commitu, délky 13 zdrojů v Edit odpovídají commitu. Krátký Play na profilu autora: zlato 23 159, jídlo 670, 3 mazlíčci, 3 habitaty, 4 farmy (podpis `1:1,23,-26,3;…`), aréna (−21, 0), chovna (29, 0), přístav 417 dílů včetně člunu. Uloženo jako **verze místa 17**, nezveřejněno.
- **Nápady autora (odpoledne):** `docs/Nápady.md` má nahoře místo pro autora, pod ním frontu se stavem a dole poznámky agentů. N1 (ikony sběru nad budovami, Collect All jako pass) a N5a (výloha farmy) dělá relace s přístavem; N5b a N5d (krmení z panelu u výběhu, okno Pets, kniha sbírky) relace „druhá“ po opravě překreslování po `Stav` (její měření: posluchač `Stav` v `Hud.luau` trvá 36,7 ms s 24 mazlíčky); N4 (pokládání zblízka, ✓ ✗ ⟳, otáčení) a N8 (aréna a chovna jako ruiny objevené postupem po Farmlandu) relace s opravami z průchodu. N2, N3, N6 a N7 jsou ve frontě; N7 (hnízda s vejci na skalkách) mám rozmyšlené, kód ještě není.
- **Paměť stroje:** 15,9 GB nestačí na čtyři Studia a hru autora zároveň (volných bylo 0,5 až 2,7 GB). Pomocníci mají pravidlo jedno Studio na relaci a žádný test se dvěma klienty, dokud není 6 GB volných.
- **První další krok:** po hlášeních N1, N4, N5 a N8 projít snímek v Play, commitnout a uložit verzi 18.

### 20. 12. 2026 13:33 · Claude (pomocná relace „druhá“) · výkon plného serveru, oprava překreslování po `Stav`, záběr souboje na telefonu, necommitováno

**Výsledek:** plný server (8 ostrovů s plným profilem) drží na tomto PC 60 snímků za sekundu ve všech měřených situacích. Jediná zjevná zbytečná práce byla v `Hud.luau`: každá zpráva `Stav` přestavěla seznamy Collection, Breed a Battle i při zavřených oknech (36,7 ms, snímek 55 až 67 ms). Po opravě 0,02 ms a snímek 19 ms.

**Jak měřeno** · Play ve vlastním Studiu, jeden klient, PC (i7-13700F, RTX 4070), okno hry 1894 × 742. Test s více klienty jsem nespustil: stroj měl volných 1 až 6 GB paměti (commit až 33,4 z 34,6 GB) a běžela Studia autora a dalších relací. Nejhorší případ je proto složený: jeden skutečný hráč s plným profilem (6 habitatů úrovně 3 po 4 mazlíčcích, 4 farmy úrovně 3, aréna, chovna, tři vejce ve věži, tři ostrovy) a sedm dalších ostrovů naplněných na serveru kopií jeho složek `Obsah` a `Islands`. **Zátěž klienta je tím věrná** (stejné instance, jména, atributy a štítky, klientské smyčky je berou jako skutečné), **zátěž serveru a sítě za osm hráčů je přepočet z jednoho**. Měřicí kopie hry: `scratchpad/vykon/merici_build.py` zkopíruje `src/` mimo repozitář, obalí 22 spojení `RunService` a 9 posluchačů zpráv měřením `os.clock` a postaví `.rbxl`; do zdroje hry nic nepřidává. „Před“ je zdroj z 13:07, „po“ pracovní složka s opravou z 13:22. Paměť hlásí `Stats` za celý proces Studia (editor, server i klient dohromady), ne za klienta.

| Stav (PC, před opravou) | Instancí / dílů ve Workspace | Snímků za s | Nejdelší snímek | p99 | RenderCPU | Smyčky skriptů na snímek | Paměť procesu |
|---|---|---|---|---|---|---|---|
| Nový hráč, prázdný svět (server) | 7 328 / 6 704 | | | | | | 2 779 MB |
| 1 plný ostrov, klid | 9 224 / 8 433 | 60,0 | 20,4 ms | 18,9 ms | 6,54 ms | 0,64 ms | 2 812 MB |
| 8 plných ostrovů, klid 30 s | 32 863 / 29 986 | 60,0 | 20,5 ms | 19,3 ms | 6,65 ms | 0,73 ms | 2 993 MB |
| 8 plných, chůze přes ostrov a most 30 s | | 60,0 | 21,4 ms | 20,3 ms | 6,87 ms | 0,97 ms | 2 971 MB |
| 8 plných, souboj s bossem 30 s | | 59,9 | 38,9 ms | 20,1 ms | 6,96 ms | 1,23 ms | 3 002 MB |
| 8 plných, líhnutí (okno, výběr místa, scéna) 30 s | | 59,8 | 63,4 ms | 20,4 ms | 7,07 ms | 0,79 ms | 2 974 MB |
| 8 plných, přístav, pohled z mola 15 s | 32 559 / 29 683 | 60,0 | 20,0 ms | 19,2 ms | 7,04 ms | 0,28 ms | 2 973 MB |
| 8 plných, simulovaný iPhone 16, klid 30 s | 32 869 / 29 992 | 60,0 | 22,0 ms | 19,3 ms | 5,96 ms | 0,69 ms | 3 013 MB |
| 8 plných, simulovaný iPhone 16, chůze 30 s | | 60,0 | 23,1 ms | 20,1 ms | 6,30 ms | 0,92 ms | |

- **Co tabulka říká:** 60 je strop Studia, rezervu ukazuje RenderCPU (asi 7 z 16,7 ms). Sedm cizích plných ostrovů přidá klientovi 23 600 instancí, 0,1 ms RenderCPU, 0,09 ms smyček a asi 180 MB procesu (server i klient dohromady, tedy řádově 13 MB na ostrov a stranu). Z domova se cizí ostrovy nekreslí: 441 vykreslovacích volání a 356 tisíc trojúhelníků s jedním ostrovem, 443 a 363 tisíc s osmi; z přístavu 430 volání a 584 tisíc trojúhelníků. Nejdelší snímky u souboje a líhnutí dělala zpráva `Stav` (oprava níže). **Simulace iPhonu běží na procesoru a grafice PC, skutečný výkon telefonu neukazuje;** na telefonu čekám úzké hrdlo v počtu dílů (30 tisíc bez streamování), to je odhad.
- **Smyčky klienta (8 plných ostrovů, klid, ms na snímek / nejdelší volání):** `Prochazka` Heartbeat 0,22 / 1,3 (při chůzi 0,50 / 3,2); `Pohyby` 0,16 / 0,55; `Zivot` 0,12 / 0,59; `Vejce` 0,06 / 0,37; `Pozdrav` 0,06 / 1,55; `Drobnosti` 0,04 / 1,47; `Hud` (časovače) 0,02; `Zapas` 0,001 (při souboji 0,19); `Stavba` kamera, `Naradi`, `Pisen`, `Pocasi`, `Vystavba`, `Znacky` každá pod 0,01. Běží 18 spojení na snímek a k nim smyčky s čekáním 0,15 až 0,5 s (`Louka`, `Hnizda`, `ArenaVyzva`, `ChovnaVyzva`, `Efekty`, `Hud`, `Naradi`), ty jsem neměřil. Všechny smyčky už mají dosah od postavy nebo kamery (60 až 170 studů), sousední domovský ostrov je 254 studů daleko, takže cizí ostrovy jen projdou seznamem.
- **MicroProfiler (LibMP podle `rbx-perf-profiling`, 36 snímků, celý proces Studia):** `Script_Client` 0,89 ms, `RunService.Heartbeat` 0,77 ms, `RunService.PreRender` 0,45 ms, `BindToRenderStep` 0,19 ms, vykreslení `Perform` 5,76 ms a `Present` 4,46 ms na snímek. Sedí s měřením smyček.
- **Server (jeden skutečný hráč):** 60 kroků za sekundu ve všech stavech, `HeartbeatTimeMs` 0,09 (prázdný svět), 0,13 (plný ostrov), 0,09 až 0,14 (8 plných), fyzika 0,01 ms, odesláno 0,41 až 0,46 kB/s v klidu. Obnova ostrova beze změny: volání 0,4 ms, 0 instancí, asi 6 kB za 4 s. Mazlíček o úroveň výš: 1,7 ms, vyměněno 48 instancí, asi 9 kB. Sklizená farma: 0,7 ms, +2 a −8 instancí, asi 9 kB. Server staví podle podpisů a beze změny nic nepřestavuje. **Přepočet na 8 hráčů:** jeden plný hráč přidal 0,04 ms na krok, osm asi 0,3 ms; klid asi 0,4 kB/s na klienta; změna na jednom ostrově jde bez streamování všem osmi klientům. Neměřeno se skutečnými klienty.
- **`StreamingEnabled`:** `default.project.json` vlastnosti `Workspace` nenastavuje, místní sestavení má `StreamingEnabled = false` (ověřeno v Edit, `StreamingMinRadius` 64, `StreamingTargetRadius` 1024). **Cloudové místo jsem nekontroloval**, jeho hodnotu určuje uložené místo, ne Rojo. Vypnuto: každý klient má všech 32 600 instancí plného serveru. Zapnuto (čtení zdroje, nespuštěno): modely ostrovů jsou `PersistentPerPlayer` a vlastník je přidán přes `AddPersistentPlayer`, takže vlastní skupinu tří ostrovů má hráč vždy celou; cizí skupiny by se načítaly jako celek podle vzdálenosti, přístav a kulisy jsou `Persistent`. Klientské moduly na díly cizích ostrovů nečekají: `Louka`, `Pohyby`, `Zivot`, `Drobnosti`, `Vejce`, `Prochazka`, `Krmeni` hledají přes `FindFirstChild` v pravidelném přehledu, `Vystavba` má pro streamování vlastní větev (jen vlastní ostrov), jediná `WaitForChild` na svět jsou `Ostrovy`, `Harbor` a `Wheel` (vždy načtené) a bojovníci v `Zapas` s limitem 5 s. Slabé místo při zapnutí: `Pristav.luau` přenáší hosta na cizí ostrov přes `PivotTo` bez `RequestStreamAroundAsync` (domů ho `Ostrovy/init.luau` volá). Nastavení jsem neměnil.

**Oprava** · `client/Controllers/Hud.luau` (soubor mi svěřila vedoucí relace): nová funkce `liny(rodic, kreslit, podpis?)` a tři cílené náhrady u `table.insert(poStavu, …)` pro Collection, Breed a Battle. Obsah, který není vidět, se jen označí jako starý a nakreslí se při zobrazení okna nebo záložky. Collection se navíc znovu nekreslí, když se nezměnil podpis (jídlo, objevené druhy, id, druh, úroveň a XP mazlíčků).

| Zpráva `Stav`, 24 mazlíčků, PC | Posluchač v Hud | Snímek po zprávě |
|---|---|---|
| Před, okna zavřená | 36,7 ms (Collection 28,5, Breed 4,6, Battle 3,6) | 55 až 67 ms |
| Po, okna zavřená, 5 zpráv | 0,02 ms | 19,3 ms (ostatní snímky 19,5 ms) |
| Po, 1 mazlíček, 5 zpráv se změnou zlata | 0,01 ms | 18,6 ms |
| Po, Collection otevřená, beze změny / změna zlata | 0,06 / 0,03 ms | |
| Po, Collection otevřená, změna úrovně mazlíčka | 35,4 ms (seznam se přestaví celý) | |

- **Ověřeno v Play (kopie „po“, simulovaný iPhone 16 a PC):** Collection po otevření má 24 řádků, po změně úrovně ukáže `Junior Vapurr · Lv 6` a `XP 40/720`; Battle má 24 tlačítek Fight a soupeře `Tower Boss: Magmaw Lv.10`; souboj jde spustit z řádku i po zprávách při zavřeném okně. Okno Breed jsem po opravě neotevíral. Konzole klienta i serveru bez chyb skriptů.
- **Zůstává:** otevřené okno Collection se při krmení přestaví celé (35 ms na PC). Nahradí ho nové okno Pets (zadání N5d), kde se řádky upravují na místě.

**Záběr souboje na simulovaném iPhonu 16, skutečný kód (`Zapas.luau` z 12:49, kopie „po“, souboj spuštěný klepnutím na řádek)** · horní řada končí na y 38, pruh souboje začíná na y 228.

| Případ | Štítek vlastního mazlíčka | Štítek soupeře | Nohy nad pruhem | Zorné pole | Průniky |
|---|---|---|---|---|---|
| Baby Voltail Lv 2 proti bossovi | y 153 až 171 | `Tower Boss` y 48 až 88 (9 px pod horní řadou) | 18 a 17 px | 78,8° | žádné |
| Junior Vapurr Lv 6 proti bossovi | y 123 až 147 | y 48 až 88 (9 px) | 19 a 17 px | 78,8° | žádné |
| Junior Vapurr Lv 6 proti Mossback Lv 1 | y 51 až 94 (13 px pod horní řadou) | y 120 až 150 | 20 a 16 px | 60,0° | žádné |
| Adult Magmaw Lv 9 proti Mossback Lv 1 | y 49 až 90 (10 px) | y 145 až 166 | 19 a 17 px | 65,6° | žádné |

*(staré snímky smazány 24. 12.)*

- Po zavření souboje je kamera `Custom` a zorné pole 70°. Polohy štítků počítám z polohy dílu, velikosti štítku ve studech a zorného pole přes `WorldToScreenPoint` (štítek ve světě svou polohu na obrazovce nehlásí); první snímek s tím sedí.
- **Scénář:** [[Testy#T28 Plný server|T28]]. **Neověřeno:** skutečný telefon, osm skutečných klientů, streamování v cloudovém místě, okno Breed po opravě.
- **První další krok:** vedoucí relace commitne `Hud.luau`; já pokračuji zadáním N5b a N5d (panel výběhu, okno Pets, Collection Book).

### 20. 12. 2026 13:50 · Claude · N7 hnízda s vejci na skalkách v moři, commit po zkoušce

- **Co hráč uvidí:** v moři mezi ostrovy trčí malé skalky s hnízdem a nápisem (`Fire Egg Nest`, `Swim over and take an egg!`). Sopečná skála se žhavými spárami, korálový útes, mechový ostrůvek s pařezem a houbami, světlý útes se stupni, oblaky a větrným rukávem. Hráč doplave, vezme vejce do náruče (stejné nošení jako první vejce) a donese ho do věže. **Volba:** kam plavat pro který živel a jestli čekat osm minut na hnízdo, nebo koupit vejce v obchodě. Skalky jsou společné pro oba sousedy, čekání má každý hráč vlastní a počítá se podle živlu.
- **Čísla (určil Claude):** obnova 480 s na živel, 8 % šance na vejce křížence s tím živlem, dosah serveru 18 studů, výzvy 14. V každé liché mezeře Fire a Water, v sudé Earth a Air, v poslední (lichý počet ostrovů) všechny čtyři, takže každý ostrov má u dvou sousedních mezer všechny živly.
- **Profil:** nové pole `skalky` (živel → `os.time`, od kdy je hnízdo zase plné), starý profil ho nemá a má hnízda plná. `nese` smí být vejce kteréhokoli druhu (dřív jen dvě startovní). `Stav.skalky` posílá sekundy do nového vejce.
- **Play, jeden klient, PC, moje Studio, oddělené sestavení commitu 16dfab7 a souborů N7 (133946, první běh 133302):** 20 skalek, 1190 dílů, 0 překryvů s cizími díly (`GetPartBoundsInBox` přes obálku každé skalky). Nový hráč: `Hatch your first egg first`, výzva vypnutá. Po `startHotov`: vzetí ohnivého vejce → v náruči `ohnivy`, obě ohnivé skalky `New egg in 7:59`, vejce v hnízdě skryté (39 z 39 dílů), zemní skalka `Carry your egg home first`. U brány věže: `nese` prázdné, `lihen` = ohnivy na 15 s. Druhé (zemní) vejce při plném hnízdě věže zůstalo v náruči. Vzdušný útes: vejce vzato ze spodního stupně (6,8 studu od hnízda). Profil s `skalky = { Ohen = teď + 99999, Voda = "x", Nic = 5 }` a `nese = "neexistuje"`: po načtení zbylo jen `Ohen` zkrácené na hodinu a prázdné ruce. Konzole: jen známé varování k assetu 203785492.
- **Vylézání z vody:** s kolmým břehem 0,7 studu nad hladinou postava vedená `MoveTo` nevylezla (1 ze 3 směrů). Po úpravě (břeh 0,2, skála 1,6, čtyři šikmé nájezdy do hloubky 6) vylezla bez skoku v 10 z 12 směrů u čtyř skalek. Vejce jde vzít i z vody.
- **Neověřeno:** plavání a stisk výzvy skutečnou rukou a na telefonu, druhý klient (vlastní čekání každého hráče je jen ze zdroje), šance 8 % (jen zdroj), uložení pole `skalky` na testovacím účtu. Rada v HUD při nesení vejce po začátku hry ukazuje radu o farmě; úprava je zadaná relaci, která drží `Hud.luau`.
- **První další krok:** se snímkem verze 18 ověřit skalky se dvěma klienty, až bude paměť.

### 20. 12. 2026 14:05 · Claude (pomocná relace) · N1 ikony sběru s passem Collect All a N5a výloha farmy (T32), necommitováno

Zadání od vedoucí relace podle nápadů autora N1 a N5a. Scénář je [[Testy#T32 Ikony sběru nad budovami, Collect All a výloha farmy|T32]].

- **Co hráč uvidí:** nad zralou farmou poskakuje plodina, nad prázdnou pytlík se sazenicí, nad rostoucí štítek s časem, nad chovnou a před věží hotové vejce, nad výběhem jedna až tři mince podle naplnění pokladny. Klik, klepnutí nebo `E` sebere a obrázky přiletí k počítadlu `Food` nebo `Gold`, které poskočí a ukáže `+N`. Klik na prázdnou farmu otevře výlohu se skleníkem a plodinami podle úrovně farmy, jedno klepnutí zasadí. Okno Farm má skleník v pozadí, `Plant all` a `Harvest all`. Tlačítko `Collect` je pass `Collect All`: bez něj má zámek a vede do `Passes`, sbírá se po jedné budově.
- **Zdroj:** nové `client/Controllers/Sber.luau` a `client/Controllers/Vyloha.luau`. `Systems/Farma.luau`: `Zasadit("vse", plodina)`, `Sklidit("vse")` a sklizeň všech zralých farem při `Vybrat()` s passem. `Systems/Tvorove.luau`: mince podle `hromadka` (práh dvě minuty výdělku, 40 % a plná pokladna), atribut `Hromadka`, `Vybrat()` bez čísla výběhu jen s `Passy.smi(hrac, "SBER_VSEHO")`, kotva mince přes `Stavby.svet(..., h.r)`. `Systems/Passy.luau`: `Passy.smi` (pass s ID 0 nikoho neomezuje). `Config.PASSY.SBER_VSEHO = 0`. `Krajina.mince(rodic, misto, pocet)`. `Texty.luau`: blok textů výlohy, passu a hromadných tlačítek na konci souboru. `Hud.luau` cíleně: tlačítko `Collect` se zámkem a atributem `SberVse`, karta `Collect All` v `Passes`, okno Farm (skleník `Backdrop`, řada `Bulk` s `PlantAll` a `HarvestAll`, nižší karty farem). O sklizni, sazení a zlatě rozhoduje server, profil nemá žádné nové pole.
- **Play, jeden klient, PC, moje Studio, sestavení 133422, 134534, 135103 a 135721:** klik na ikonu sklidil (jídlo 40 → 65, tři bobule přiletěly k `Food`), `E` u záhonu sklidil meloun (65 → 215), klik na minci vybral jeden výběh (zlato 990 → 3 980). `Collect` s ID 0: zlato 3 980 → 10 915 a jídlo 215 → 1 090 jedním kliknutím. Výloha: zamčený `Melon` na farmě úrovně 1 nic neudělal, `Berries` zasadil (zlato 1 000 → 990) a panel se zavřel. Okno Farm: `Plant Berries x3 · 30 gold` osázel tři farmy za 30 zlata, `Harvest all (3)` přidal 75 jídla a rostoucí dýni nechal. Mince podle zlata 9, 109, 512, 3 012, 6 009 a 12 000 při stropu 12 000: žádná, žádná, 1, 1, 2, 3. Klik na vejce u věže otevřel `Nests`, klik na vejce nad chovnou přesunul vejce do hnízda věže. Sousední farmy 54 px od sebe: klik u melounu sklidil meloun (+150), bobule zůstaly. 60 snímků za sekundu se 4 farmami a 6 výběhy. Konzole: jen známé varování k assetu 203785492.
- **Stav bez passu a s passem** (zkušební sestavení 134532 z kopie zdroje s vymyšleným ID passu, v repozitáři zůstává 0): bez passu je `Collect` fialový se zámkem a otevřel `Passes`, přímá zpráva `Vybrat()` nechala zlato na 1 000. Po `Test:Invoke("passy", true)` je tlačítko zelené a jedno kliknutí dalo zlato 1 000 → 24 759 a jídlo 40 → 390 (dvojité jídlo je v témže zkušebním přepínači).
- **Nález vedoucí relace, výzva farmy přebila dveře arény:** Roblox vybírá výzvu podle pohledu kamery. `Sber.luau` proto zapíná výzvu jen u nejbližší farmy a jen tehdy, když není blíž jiná zapnutá výzva (dveře věže, arény a chovny, branka výběhu, překážka); do 6 studů ode dveří budovy nesvítí vůbec. Play: postava 3,8 studu od `ArenaDoor` a 4,9 od záhonu → výzva farmy vypnutá, `E` otevřelo `Battle`. Postava 8,3 ode dveří a 3,6 od záhonu → `E` sklidilo farmu. Opačný směr (dveře arény v dosahu 10 studů zůstávají zapnuté i u bližší farmy) jsem neměnil, patří do `ArenaVyzva.luau`.
- **Host:** dva klienty jsem kvůli paměti nespouštěl. Místně přepnutý atribut `Ostrov` (klient se chová jako návštěvník): zůstaly jen modely dvou zralých plodin a mince serveru, žádná plocha pro prst, obrys ani výzva. Server: `Sklidit` a `Vybrat` pracují s profilem odesílatele, klik na minci porovná hráče s majitelem (zdroj).
- **Simulovaný iPhone 16 (733 × 391, dotyk):** plochy pro prst u ikon a mincí 72 × 72 px, u štítku s časem 96 × 46 px. Výloha 373 × 225 px leží mezi počítadly (konec 38,6) a dlaždicemi (začátek 277,1) na výšce 44,4 až 269,6; křížek 45 px, karty plodin 117 × 83 px, `Harvest` 45 px. Klepnutí na ikonu sklidilo (40 → 190), klepnutí na kartu `Melon` na farmě úrovně 2 zasadilo (zlato 1 000 → 960). Okno Farm: `PlantAll` 277 × 44,5 px, `HarvestAll` 184 × 44,5 px, `Harvest all (1)` přidal 25 jídla.
- **Starý profil:** farmy bez `uroven` a výběhy `puvodni = true` úrovně 1 s 900 zlata: farmy se načetly s úrovní 3, všech šest výběhů mělo minci, ikony a tlačítka stejné.
- **Snímky:** `docs/T32-1` až `T32-9` (PC: ikony, výloha, Collect s passem, zámek bez passu, okno Farm; iPhone 16: ikony, výloha, okno Farm, rostoucí farma). Jsou focené z okna Studia.
- **Neověřeno:** `--!strict` analyzátorem (bez nástroje), skutečná koupě passu a jeho ID, dva klienti (host na cizím ostrově), skutečný telefon, otočená farma v Play (ikony berou polohu z modelu domku, kotva mince ze `Stavby.svet(..., h.r)`; jen zdroj).
- **K rozhodnutí vedoucí relace:** rada v HUD pořád říká `Harvest them in the Farm!`, sklízí se teď kliknutím na plodinu nad farmou. Štítek s časem je vidět i přes zeď věže. `src/shared/Vybehy.luau` (vnitřek výběhů, T29) je samostatný nepřipojený soubor, nikdy neběžel a hru neovlivňuje.
- **První další krok:** vnitřek výběhů podle živlu (T29), po něm host na cizím ostrově se dvěma klienty, až bude paměť.

### 20. 12. 2026 14:10 · Claude · N6 příběh se strážci ostrovů, commit po zkoušce

- **Co hráč uvidí:** místo „Tower Floor 4“ má Battle kapitoly. Farmland, Blossom a Frost mají každý tři zkoušky a strážce se jménem (Old Thornback, Lady Petalwing, Frostjaw), na konci čeká The Ember King ve staré věži. Před soubojem stojí v pruhu jedna věta příběhu, která u strážce napoví živel („Air pets shake him“). Strážce má korunku, je větší a má nad hlavou jméno. Po výhře dá 3 gemy a vejce svého druhu a na zadní zdi arény přibude zlatý pohár s jeho jménem. **Volba:** kterého mazlíčka vychovat a přivést na kterého strážce; jeden silný mazlíček na všechno nestačí.
- **Čísla (určil Claude, výpočet):** 13 etap. Zkoušky zůstaly jako dřívější patra (stejný druh, úroveň a násobek životů 0,8, první 0,5), strážci jsou navíc: Mossback Lv 4 × 1,0, Bloomtail Lv 7 × 1,1, Frostnip Lv 10 × 1,15, král Magmaw Lv 10 × 1,3 jako dřívější boss. Simulace v Pythonu (`pribeh_sim.py` ve scratchi, 1500 pokusů na dvojici, hráč volí lepší útok): Old Thornback padá před ohnivým Lv 4 v 81 % a před vzdušným vždy, vodní Lv 4 má 0 % a Lv 6 32 %; Lady Petalwing: kříženci Lv 7 91 až 100 % (Vapurr 0 %), zemní a vzdušný Lv 8 71 a 79 %; Frostjaw: kříženci Lv 10 79 až 100 %; král 47 až 68 % pro nejlepší křížence. Zlato: zkouška 60 × číslo etapy, strážci 300, 700, 1100, král 1500.
- **Profil:** nová značka `pribeh = 1`. Profil bez ní je z doby věže a `patro` se při načtení přepočítá přes `Boj.PREVOD_VEZE`; strážce, přes kterého by se hráč k dosažené etapě nedostal, se počítá jako poražený.
- **Play, jeden klient, PC, moje Studio, oddělené sestavení commitu 900c4dd a souborů N6 (140335):** převod 0 → 0, 3 → 3, 4 → 5, 7 → 8, 10 → 11, 11 → 13, 25 → 13, profil se značkou zůstává (6 → 6). Okno Battle u etapy 4: `Old Thornback · Guardian of Farmland:  Mossback  Lv.4  ·  Earth  ·  HP 188`, `TextFits` pravda. Souboj přes okno (Zephyrl Lv 5): strážce s korunkou a jménem nad hlavou, v pruhu věta příběhu, po šesti útocích výhra, zlato 1000 → 1300, gemy 0 → 3, v hnízdě věže vejce `zemni`, `patro` 4, model `Trophies` má `Ziskano` 1 a nápis Old Thornback. *(staré snímky smazány 24. 12.)* Konzole: jen známé varování k assetu 203785492.
- **Po zkoušce změněno a v Play už nespuštěno (jen sestavení 140656):** vítězné věty zkrácené na jednu krátkou (v pruhu měly s odměnou pět řádků), poháry zvětšené 1,4× (král 1,75×), protože byly od brány arény malé.
- **Neověřeno:** ostatní tři strážci a král v Play (jen výpočet a zdroj), telefon, pohled hosta na trofeje, přesun arény s trofejemi, uložení na testovacím účtu. Souboj spuštěný jen zprávou bez otevřeného okna Battle klient sám ukončí (tak je to od dřívějška), proto se zkouší přes okno.
- **Pro další relace:** `Boj.souper`, `Boj.odmena` a `Boj.POCET_PATER` zůstaly, nově `Boj.etapa(patro)`, `Boj.nazev(patro)`, `Boj.porazenychStrazcu(patro)`. `Texty.BOSS` je „Guardian“, `Texty.patro` už nikdo nevolá.
- **První další krok:** se snímkem verze 18 projít souboj se strážcem na simulovaném iPhonu a trofeje po přesunu arény.

### 20. 12. 2026 14:15 · Claude (pomocná relace) · vnitřek výběhů podle živlu (T29) a tři úpravy sběru, necommitováno

Zadání od vedoucí relace: připojit `shared/Vybehy.luau` a k tomu tři drobnosti ke sběru z T32. Scénáře [[Testy#T29 Vnitřek výběhů podle živlu|T29]] a [[Testy#T32 Ikony sběru nad budovami, Collect All a výloha farmy|T32]].

- **Co hráč uvidí:** každý výběh má podlahu podle živlu (Fire žhavé spáry v kůře, Water jezírko s lekníny a vlnkami, Earth mech s pěšinou a kořeny, Air dlážděnou větrnou růžici) a drobnosti u bočních plotů. Na úrovni 3 přibude vedle kulisy dominanta: sopka, vodopád, obří muchomůrka nebo balón. Vylepšení výběhu je tak vidět na první pohled.
- **Zdroj:** `Krajina.luau` cíleně: `require` modulu `Vybehy`, `ozdobyHabitatu` posouvá kulisu podle `Vybehy.rozvrh` a vrací její měřítko, `Krajina.habitat` volá `Vybehy.kruh` a `Vybehy.postavit`. `Stavby`, `Stavba`, `Tvorove` ani `Prochazka` se neměnily, atribut `Podlaha` a půdorys zůstávají.
- **Edit, příkazová řádka, moje Studio, sestavení 135721 (před) a 140436 (po):** galerie 24 výběhů (4 živly × 3 úrovně, nový i původní půdorys) se postavila bez chyby. Dílů navíc proti stavu před změnou: úroveň 1 má 21 až 27 (limit 40), úroveň 2 má 32 až 40, úroveň 3 má 53 až 70 (limit 80). Žádný díl `Inside` nekoliduje ani nezachytí klik (0 z 24 variant). Snímky před a po: `docs/T29-1` až `T29-4`, úroveň 3 zblízka `T29-5` a `T29-6`.
- **Play, jeden klient, PC, moje Studio, sestavení 140436:** šest výběhů úrovně 3 (Fire, Water, Earth, Air, Fire, Water) se čtyřmi mazlíčky, 4 farmy, aréna a chovna, 2 846 dílů v obsahu ostrova, 60 snímků za sekundu. Mazlíčci chodí po vzoru a jsou vidět, cedulky jsou čitelné (`T29-7`). Mince nad plnými výběhy jsou vidět zepředu i zezadu vedle balónu; klik na minci nad výběhem Earth s muchomůrkou vybral zlato (1 000 → 9 001 000, zkušební hodnota pokladny) a mince zmizela. Konzole: jen známé varování k assetu 203785492.
- **Tři úpravy sběru podle vedoucí relace:** (1) `Texty.RADA_SKLID` říká `Tap the crop above your farm to harvest!`. (2) Štítek s časem nad rostoucí farmou (`SberCas`) není „vždy navrchu“ a nemá plochu pro prst; Play: zpoza věže vidět není, klik na záhon rostoucí farmy otevřel výlohu se zbývajícím časem. (3) `Sber.dvereSmi` a jeho volání v `ArenaVyzva.luau` a `ChovnaVyzva.luau`: výzva dveří zhasne, když hráč stojí dál než 6 studů ode dveří a blíž farmě se sklizní nebo brance výběhu. Play: 6,9 studu od dveří arény a 2,0 od záhonu → výzva arény vypnutá, `E` sklidilo (jídlo 40 → 65); 3,2 studu od dveří → `E` otevřelo `Battle`; 6,2 od dveří chovny a 2,8 od záhonu → výzva chovny vypnutá; 7 studů na druhou stranu → obě výzvy dveří zapnuté. Obě smyčky dveří běží po 0,25 s místo 0,5 s.
- **Neověřeno:** `--!strict` analyzátorem, simulovaný i skutečný telefon pro vnitřky, náhled výběhu v Build (jen zdroj: volá stejné `Krajina.habitat`), branka výběhu blíž dveřím než 20 studů (pravidla stavby ji tak blízko nepustí, větev s `PetsSpot` je jen ze zdroje), klepnutí prstem na rostoucí farmu.
- **První další krok:** T29 krok 7 na simulovaném iPhonu 16 spolu se snímkem verze 18.

### 20. 12. 2026 14:20 · Claude (pomocná relace) · doplněk k T29: simulovaný iPhone 16, necommitováno

- **Play, jeden klient, simulovaný iPhone 16 (733 × 391, dotyk), moje Studio, sestavení 140436:** šest výběhů úrovně 3 s 24 mazlíčky, 4 farmy, aréna a chovna: 60 snímků za sekundu, vzor podlahy i dominanty čitelné (`docs/T29-8-vnitrky-iphone16.jpg`). Klepnutí na minci nad výběhem Earth vybralo zlato (1 000 → 9 001 000, zkušební hodnota pokladny). Klepnutí na domek rostoucí farmy otevřelo výlohu `Farm 3 · Level 3` se zbývajícím časem, štítek s časem plochu pro prst nemá. Konzole: jen známé varování k assetu 203785492.
- **Zůstává neověřeno:** `--!strict` analyzátorem, skutečný telefon, náhled výběhu v Build v Play, dva klienti.

### 20. 12. 2026 14:25 · Claude (pomocná relace) · oprava: `Vybrat(id)` jen u výběhu s mincí, necommitováno

- **Nález z kontroly kódu (vedoucí relace):** zpráva `Vybrat(id)` pro jeden výběh neověřovala, že nad ním stojí mince. Klient bez passu Collect All mohl smyčkou `Vybrat(1..N)` vybírat všechno kdykoli.
- **Oprava:** `Tvorove.vybrat` u jednoho výběhu vyžaduje `hromadka(zlato, příjem, úroveň) > 0`, tedy stejný práh, podle kterého `obnovitMince` minci staví (dvě minuty výdělku, nejméně 10 zlata).
- **Play, jeden klient, PC, moje Studio, sestavení 141732, přímé zprávy z klienta:** výběh 1 s 33 zlata bez mince: pětkrát `Vybrat(1)` a `Vybrat(99)` nechalo zlato na 1 000. Výběh 2 s 3 003 zlata a mincí: `Vybrat(2)` dalo 1 000 → 4 004, druhé `Vybrat(2)` už nic. `Vybrat("1")` se bere jako hromadný sběr a s ID passu 0 projde všem, jak je teď zamýšleno.

### 20. 12. 2026 14:20 · Claude (pomocná relace) · N4 pokládání zblízka s otáčením (T30) a N8 ruiny arény a chovny (T33), necommitováno

- **N4, co hráč uvidí:** po výběru stavby v Build kamera sjede k místu, menu se smrskne na pruh s radou a stavba stojí jako průhledný náhled na zelené nebo červené desce. Táhne se myší nebo prstem, u kraje obrazovky se posouvá kamera, kolečko a dva prsty přibližují, kulatá tlačítka ✕ ↻ ✓ ruší, otáčejí (i klávesa R) a potvrzují. Stavby mají v profilu pole `r` (0 až 3), dveře a branka míří podle něj. Dlaždice `Build here` a `Cancel` nahradila kulatá tlačítka; starší scénáře v [[Testy]] je ještě jmenují.
- **N8, co hráč uvidí:** aréna a chovna se nekupují. Na třetí parcele vpravo a na třetí vlevo stojí od začátku zarostlé ruiny s nápisem `Old ruins`. Rada k nim vede přes koupi parcel, tři kusy nepořádku na ruině svítí, po odklizení posledního ruina zmizí, stavba vyroste, nad ní je `Arena discovered!` a majitel vidí krátký průlet kamery. Nic se neplatí. Čísla: aréna po parcelách za 50 a 100 zlata, chovna po dalších za 150, 200 a 250.
- **Soubory:** `shared/Stavby.luau` (otočení, `Stavby.RUINY`, `mistoRuiny`, `ruinaPlati`, `zonaRuiny`, `kusyRuiny`, `objevit`, důvod `"ruina"` v `lze`), `server/Systems/Data.luau` (pole `r` a `ruiny`, načtení starých profilů), `server/Systems/Budovy.luau` (otočení, stavitel ruin, `Budovy.objevit`), `client/Stavba.luau` (pokládání, dlaždice `Not found yet`, atribut `Placing` na `IslandBuilder` a `Stavba.poklada()`), nové `shared/Ruiny.luau` a `client/Controllers/Objev.luau`. Cílené zásahy mimo ně: `Sit.luau` (zpráva `Objeveno`), `Tvorove.luau` (`r` a `ruiny` ve stavu, habitat přes `Stavby.svet(..., h.r)`), `Farma.luau` (`Stavby.svet(..., kde.r)`), `Vystavba.luau` (klíč místa s otočením), `Uklid.luau` (`Budovy.objevit` po koupi a po úklidu, cedule `Plot with old ruins`), `Texty.luau` (texty pokládání a ruin), `Hud.luau` (prázdný stav oken Battle a Breed, rada `radaRuina`).
- **Play, jeden klient, PC, moje Studio, sestavení 133959 až 141616, zkušební profil přes háček:** T30 kroky 1 až 11 kromě štípnutí dvěma prsty a vejce v hnízdě otočené chovny (čtyři druhy staveb × čtyři otočení na serveru, neplatné `r` odmítnuto, přesun bez `r` otočení nechá, starý profil bez `r` = 0; přesun arény přes okno: `Misto=1:28:-2:2`; souboj v otočené aréně s výhrou, křížení v otočené chovně s rodiči na polštářích). T33 kroky 1 až 12: nový profil má obě ruiny a žádnou stavbu; rady `Old ruins wait further…` → `Something old stands on the next plot…` → `Clear the glowing junk…` se třemi svítícími kusy; po úklidu kusů 1, 2 a 4 třetí parcely `arena = {1, 29, 6, r 1}`, zlato 1 860 → 1 865 (jen 5 za kus), model `ArenaRuin` pryč a `Arena` na místě; totéž chovna na šesté parcele (`{1, -28, 30, r 3}`). `Postavit` výběhu na (29, 6), arény a chovny bez zásoby server odmítl, zlato beze změny. Náhled výběhu přes ruinu je červený s `Old ruins stand here. Clear around them first.` Staré profily přes háček s `ruiny = false`: se stavbami zůstaly na místě bez ruin; se zásobou a nekoupenou zemí zásoba zůstala; se zásobou a vlastní třetí parcelou aréna na (29, 6) a kusy pod ní pryč (63 → 52); se zastavěným pevným místem ruiny posunuté na (29, −14) a (−28, 16) a hned objevené; se vším uklizeným obě stavby hned. Nový formát se znovu načetl se stejnými ruinami.
- **Play, simulovaný iPhone 16 (733 × 391, dotyk):** tlačítka pokládání 48 px, tažení prstem, držení u levého kraje posunulo kameru z −28 na −89 (oprava: kraj se měří od bezpečné plochy), souboj v aréně otočené o půl otáčky s oběma zápasníky a životy nad panelem, okno Breed bez chovny, objevení chovny s nápisem pod nápovědou.
- **Dvě opravy z Play:** nápis objevení se s `AlwaysOnTop` na billboardu nevykreslil (příčinu jsem nehledal), bez něj je vidět na PC i na telefonu; důvod `"ruina"` se v `Stavby.lze` kontroluje před nepořádkem, jinak hráč četl `Junk is in the way`.
- **Snímky:** `docs/T30-1` až `T30-4`, `docs/T33-1` až `T33-6`. Konzole: jen známé varování k assetu 203785492.
- **Neověřeno:** `--!strict` analyzátorem, štípnutí dvěma prsty (nejde simulovat), skutečný telefon, pohled hosta na otočenou stavbu, ruinu a objevení (dva klienti čekají na pokyn vedoucí relace). Nález předaný dál: `E` u dveří arény natočených k farmě otevíralo okno Farm; opravuje relace s ikonami sběru pravidlem bližšího cíle.
- **První další krok:** T30 krok 12 a T33 krok 14 se dvěma klienty spolu se snímkem verze 18.

### 20. 12. 2026 14:30 · Claude (pomocná relace „druhá“) · N5b a N5d: panel výběhu, hod jídla, okno My Pets, kniha sbírky a rady pro vejce (T31), necommitováno

**Co hráč uvidí** · Klik nebo klepnutí do vlastního výběhu (nebo `E` u branky, výzva `Pets`) otevře u kraje obrazovky panel výběhu: každý mazlíček má portrét, jméno s fází, `Lv`, pruh s čísly `120 / 500 XP` a tlačítko `Feed (100)` s dávkou jídla. Po stisku vyletí bobule z ruky postavy obloukem do výběhu, mazlíček se otočí, dojde k ní, sní ji a zůstane tam stát. Držené tlačítko krmí dál po 0,5 s. Dlaždice `Pets` (dřív Collection) otevře okno `My Pets` s kartami všech mazlíčků (pruh, kolik úrovní chybí do další fáze, domov, terčík, `Feed`) a v rohu má tlačítko `Book 7/10`: knihu sbírky s listováním, objevené druhy barevně, neobjevené jako siluetu `???` s návodem, jak je získat. **Volba hráče:** krmit toho, na koho se dívá, po dávkách a bez limitu, a vidět v knize, kterou dvojici živlů křížit pro chybějící druh.

**Soubory** · nové `Controllers/VybehPanel.luau`, `Controllers/Mazlicci.luau`, `Controllers/Kniha.luau`; hod z ruky a chůze k bobuli v `Controllers/Krmeni.luau` (`Krmeni.RYTMUS`), nové `Prochazka.postavit`; v `Hud.luau` jen napojení záložky (`Mazlicci.postavit`, `postavitSbirku` je pryč, `portretySeznamu` zůstal pro Breed a Battle), název okna `My Pets`, odznak dlaždice a rady; v `Texty.luau` cílené náhrady (`SBIRKA = "Pets"`, rady o krmení, `RADA_NES_DONES`, `RADA_NES_PLNO`) a přidané texty panelu, knihy a `RADA_SKALKY`; v `Obrazky.luau` ikony `Kniha` a `Najit`. Server se neměnil, o dávce, jídle a úrovni rozhoduje dál `Tvorove.nakrmit`. Čísla jsem neměnil.

**Ověření · Play v jednom vlastním Studiu, zkušební profil přes `ServerStorage.Test`, sestavení 134959 až 142253 (90 skriptů)** · Krmení, fáze, mince a rady běžely na dřívějších sestaveních téhož odpoledne, na posledním 142253 znovu terčík na PC i telefonu, obojí s 0 chybami.

| Co | PC 1894 × 742 | simulovaný iPhone 16 (733 × 391) |
|---|---|---|
| Panel po kliknutí do výběhu, `E` u branky | otevřel se, řádky a dávky sedí; `E` otevřelo panel druhého výběhu na levé straně | otevřel se klepnutím, se 4 mazlíčky y 41..324 z 333 |
| Tlačítko `Feed`, křížek | 130 × 48, 48 × 48 px | 86 × 44, 44 × 44 px, nápisy na jednom řádku |
| Držení `Feed` | 6 dávek za 2,3 s (zprávy `Krmeni` po 0,5 s) | 4 dávky za 1,7 s, jedno klepnutí 1 dávka |
| Hod | bobule z ruky (346,8; 4,6; 5,2) obloukem přes výšku 9,7 do výběhu za 0,8 s, mazlíček došel 1,6 studu, snědl, srdce, zůstal stát | viděno na snímku |
| Hranice fáze z panelu | Baby 150/180 → Junior a Junior 700/720 → Adult jedním `Feed`, karta `grew into…`, řádek se přepsal | neopakováno |
| Mince při otevřeném panelu | klik vybral 2 855 zlata (12 000 → 14 855) | nezkoušeno |
| Okno My Pets, 24 mazlíčků | 5 karet v seznamu, `Feed` a terčík fungují | karty a tlačítka fungují, plochy pro prst 40 px (společné `prst`) |
| Terčík | postava a kamera se otočily, mazlíček uprostřed obrazovky (947, 303), panel se otevřel | kamera se sama vrací, proto 3,5 s sleduje mazlíčka (uprostřed 354, 198) a pak se vrátí k postavě |
| Kniha | 10 a 4 objevených, listování po dvoustranách, čísla neschovaná pod šipkou | 10, 5 a 0 objevených, vejde se do okna |
| Nový objev | štítek `NEW!` na tlačítku knihy | odznak na dlaždici, kniha se otevřela na Frostnipovi s razítkem `NEW!` |
| Snímek po `Stav`, okno otevřené | 24 mazlíčků nejdéle 19,4 ms, 1 mazlíček 19,0 ms (medián 16,6) | neměřeno |

Rady (vejce v náruči na PC, skalky na telefonu, čtené z HUDu po změně profilu): s vejcem v náruči a mazlíčky `Carry your egg to the tower!`, s plnými třemi hnízdy `All tower nests are busy. Hatch an egg, then bring yours in.`; `Egg nests wait on the rocks in the sea…` se ukázala u hráče s dospělými mazlíčky, prázdnými hnízdy a skalkami na 0, zmizela, když všechny skalky čekaly na nové vejce i když v hnízdě leželo vejce, a vrátila se po jeho odebrání. Dokud má hráč jinou akci (vybrat zlato, koupit vejce, přístav), rada o skalkách se neukáže. Střídání 15 s ze 45 s při radách „čekej, roste, šetři“ je jen ze čtení zdroje. Klient i server 0 chyb skriptů ve všech bězích.

**Vady nalezené a opravené cestou** · řádek s úrovní v panelu ležel pod pruhem; `UIStroke` na tlačítku knihy obtahoval nápis místo tlačítka; šipky knihy zakrývaly čísla; `Feed (100)` se lámal na dva řádky (pevná mezera); panel se čtyřmi mazlíčky na telefonu přetekl dolní okraj o 12 px; terčík na dotykové kameře neotočil pohled.

**Neověřeno** · skutečný telefon, dva klienti (host vidí hod majitele jen podle zdroje: `Krmeni` posílá server všem), uložení na testovacím účtu, ovladač. Kontrola typů `--!strict` proběhla jen jako `loadstring` syntaxe 90 skriptů a běh v Play, analyzátor Luau tu není. Na telefonu panel vpravo zakryje konec řádku rady nahoře a se čtyřmi mazlíčky tlačítko Harbor, dokud je otevřený.

Snímky: panel a hod na PC · My Pets · kniha 4 z 10 · panel na iPhonu po terčíku · kniha s novým druhem · rada o skalkách. Scénář [[Testy#T31 Panel výběhu, okno My Pets a kniha sbírky|T31]].

**První další krok** · T31 kroky 13 a 14 se dvěma klienty a na skutečném telefonu; v téže zkoušce změřit snímek po `Stav` na telefonu.

### 20. 12. 2026 14:40 · Claude · verze místa 18 v cloudu (commit 2b1a6c3), kontrola kódu, rozdělení N2 a N3

- **V cloudu jako verze 18 (uloženo, nezveřejněno):** N1 ikony sběru a Collect All, N5a výloha farmy, N5b a N5d panel výběhu, okno My Pets a kniha sbírky, N4 pokládání s otáčením, N8 ruiny arény a chovny, vnitřky výběhů (T29), N6 příběh se strážci, N7 hnízda na skalkách. Zdroj: commity 900c4dd, 89fd4d3 a 2b1a6c3.
- **Nezávislá kontrola kódu (pomocný agent, jen čtení zdroje):** žádný vážný nález. Opraveno z ní: `Vybrat(id)` pro jeden výběh vybere jen s mincí nad výběhem (třetí relace, Play: 1 000 → 1 000 bez mince, 3 003 → 4 004 s mincí); vejce strážce při plných hnízdech nepropadne (jde do náruče přes `data.nese`, s plnou náručí 5 gemů navíc); strážce je vždy větší než zkouška před ním (zkoušky rostou o 0,015 na etapu, strážce 1,22, král 1,3). Bezpečné podle kontroly: host nevybere cizí zlato ani úrodu, hromadné sázení neutratí víc než hráč má a nezasadí zamčenou plodinu, odměna za strážce se nedá získat dvakrát.
- **Play, jeden klient, PC, moje Studio, snímek pracovní složky (sestavení 142216):** nový profil má `ruiny` na (29, 6) a (−28, 30), v obsahu ostrova `ArenaRuin` a `DenRuin`, 20 skalek, rada „Welcome to Farmland!…“. Profil se vším uklizeným: aréna a chovna stojí hned na místech ruin. Souboj s Old Thornbackem s plným hnízdem: výhra, zlato 20 000 → 20 300, gemy 0 → 3, `nese = zemni`, v pruhu „Mossback egg in your arms! Carry it to the tower.“, rada v HUD „All tower nests are busy. Hatch an egg, then bring yours in.“ *(starý snímek smazán 24. 12.)* Okno My Pets: Feed u třetího mazlíčka jídlo 360 → 320 a XP 0 → 40; kniha „2 / 10 discovered“; Build ukazuje Arena a Breeding Den jako `Built`. `patro = 13`: čtyři poháry se jmény *(starý snímek smazán 24. 12.)* (tři jména se na snímku překrývala, proto jsou teď užší a každé druhé výš; tahle úprava a poslední změna `Mazlicci.luau` prošly jen sestavením 142715). Konzole serveru i klienta: jen známé varování k assetu 203785492.
- **Cloud:** Rojo přijal rozdíl, 18 zdrojů má stejnou délku jako v commitu (18 systémů, 29 kontrolerů). Play na profilu autora: zlato 23 159, jídlo 670, 3 mazlíčci, 3 výběhy, 4 farmy, aréna (−21, 0) a chovna (29, 0) beze změny, `ruiny` prázdné, `patro` 2 se značkou `pribeh`, 20 skalek, rada „A habitat is full of gold! Tap the coin above it.“, konzole čistá. Uloženo jako verze 18.
- **Pozor při zveřejnění:** profil uložený novým serverem má značku `pribeh`. Starý server (verze 17), který by po zveřejnění ještě běžel, ji při uložení zahodí a nový server by pak postup přepočítal podruhé. Při zveřejnění proto restartovat všechny servery (Roblox: Restart servers for updates).
- **Rozdáno:** N3 terasy a `Obrys.vyska` dělá třetí relace v oddělené kopii; N2 rozcestí se dvěma mosty, které se po zaplacení staví samy, dělám já v oddělené kopii (nová `Mosty.luau`, `Pozemky.stred` s natočením ostrovů, `Krajina.mostUsek`, `Krajina.rozcesti`); relace s `Hud.luau` dělá pruh příběhu v okně Battle a plochy pro prst; relace N4/N8 kontroluje pohled hosta se dvěma klienty a má připravený soupis pro vlastnictví ostrovů jako množinu (Frost bez Blossomu).
- **Neověřeno ve verzi 18:** dva klienti u nových věcí (běží), skutečný telefon, uložení na testovacím účtu, strážci 2 a 3 a král v Play.
- **První další krok:** dopsat serverovou část mostů z rozcestí v `Uklid.luau` a klientské skládání prken, sestavit oddělenou kopii a projít ji v Play.

### 20. 12. 2026 14:45 · Claude (pomocná relace) · pohled hosta se dvěma klienty: T30 krok 12 a T33 krok 14 prošly

- **Co šlo:** Play se dvěma klienty na místním serveru (`ExecuteMultiplayerTestAsync(2, "x")`) nad snímkem commitu 2b1a6c3 (`git archive HEAD`, sestavení 143101 ve scratchi, 90 skriptů), PC, vlastní Studio. Majitel Player1 měl zkušební profil (zlato 1000, jídlo 100, `patro = 8`, `pribeh = 1`, parcely `0,0,63,0,0,0,-1,-1`, výběh Fire (30, −30) `r = 1` se 400 zlata, výběh Water (30, −54) `r = 3`, farma (−30, −30) `r = 2` se zralými Berries). Host Player2 byl skutečný nový hráč (zlato 100) a přišel přes přístav (`Cestovat("navsteva")`).
- **Otočené stavby u hosta:** branka výběhu `r = 1` na místním (21,5; −24,8), u `r = 3` na (38,5; −59,2), domek farmy `r = 2` na (−30; −32,3), dveře chovny `r = 3` na (−17,5; 30). Sedí se směry `Stavby.smerDveri`.
- **Ruina a objevení:** host viděl `ArenaRuin` na (29, 6) s nápisem „Old ruins“, arénu ne. Host uklidil kusy 1, 2 a 4 parcely 3: zlato hosta 100 → 105 → 110 → 115, majitele 1000 → 1005 → 1010 → 1015 (rada u hosta „you both earn gold“), parcela 3 z 63 na 52. Po třetím kusu měl majitel `arena = 1:29:6:1` a prázdné `ruiny`, oba klienti dostali `Objeveno`. U hosta nápis „Arena discovered!“ bez pohybu kamery (posun do 1 studu, `CameraType` pořád Custom), u majitele průlet (Scriptable 3,3 s). Snímek u hosta.
- **Trofeje:** model `Trophies` s `Ziskano = 2`, dva poháry se jmény „Old Thornback“ a „Lady Petalwing“ na zadní zdi otočené arény (místní x 39,2), u hosta viditelné. Snímek trofejí.
- **Sběr u hosta:** v `PlayerGui` hosta žádný billboard (žádná plocha pro prst), nad zralou farmou jen obrázek plodiny bez výzvy, na cizí farmě 0 `ClickDetector`. Dva kliky hosta na minci nad výběhem: zlato majitele 1000 → 1000, hosta 100 → 100, mince zůstala. Zprávy hosta `Sklidit(1)`, `Zasadit(2, "bobule")`, `Nakrmit(2)`, `Vybrat(1)`, `Vybrat()`, `Zona(7)`: majitel beze změny (zlato 1000, jídlo 175, pole 1 zralé, pole 2 prázdné, mazlíček 2 úroveň 2), host zlato 100, jídlo 0. Výzvy „Buy land 350 gold“ a „Buy bridge part 100 gold“ jsou u hosta zapnuté, po podržení hostem se nestalo nic (zlato hosta 115 → 115, parcely a mosty majitele stejné).
- **Hnízdo na skalce:** host si nejdřív doma odnesl první vejce do věže (`nese` ohnivy → prázdné, vejce v hnízdě). U skalky `Rock_19` (Voda): host `nese` prázdné → `vodni`, čekání Voda 0 → 479 s, u hosta nápis „New egg in 7:59“. Majitel o 40 s později viděl na téže skalce „Swim over and take an egg!“, vzal si: `nese` prázdné → `vodni`, čekání 0 → 478 s; druhý pokus hned potom nic. Hostovi mezitím běželo vlastní čekání (433 s).
- **Nevysvětleno:** třikrát na začátku testu se majiteli zralé pole 1 sklidilo samo (jídlo 100 → 125 → 150 → 175, na serveru zachycena zpráva `Player1:Sklidit(1)`), bez mého vstupu do okna majitele. Další tři pokusy se stejným postupem a 12 minut se zralým polem už nic. Příčinu neznám (kurzor myši stál v okně majitele; skutečný klik nevylučuji).
- **Konzole serveru:** jen známé varování assetu 203785492.
- **Neověřeno:** skutečný telefon, štípnutí rukou, host na simulovaném telefonu, úklid hostem u ruiny chovny.
- **První další krok:** vlastnictví ostrovů jako množina (Frost bez Blossomu), až bude v repu N2; soupis míst má Zed.

### 20. 12. 2026 15:00 · Claude · N2: rozcestí na konci Farmlandu a dva mosty, které se po zaplacení staví samy (T38)

- **Co hráč uvidí:** na konci cesty přes Farmland dřevěnou plošinu s rozcestníkem, vlevo Frost a vpravo Blossom šikmo přes vodu, k oběma řadu kůlů. Po zaplacení úseku u cedule přiletí prkna jedno po druhém, vyrostou sloupky se světly a jde se dál. *(staré snímky smazány 24. 12.)*
- **Volba a pravidla:** první úsek jde koupit až s mazlíčkem a se všemi osmi parcelami Farmlandu (cedule říká, kolik parcel zbývá). Ceny úseků jsou stejné jako dřív (Blossom 100, 150, 250; Frost 300, 400, 550, 750). Pořadí zatím zůstává Blossom, potom Frost; cedule Frostu to říká. Úklid překážek na mostě zanikl, most se už nezavaluje.
- **Zdroj:** `shared/Mosty.luau` (nová: `osa`, `delka`, `usek`, `cedule`, `ploska`, `provaz`, `zabrana`; stav −1 a 0), `shared/Pozemky.luau` (`ROZCESTI`, `smer`, `stred` s natočením ostrova), `shared/Config.luau` (`OSTROVY[i].x, z` místo `vzdalenost`), `shared/Krajina.luau` (`mostUsek`, `mostKuly`, `rozcesti`), `server/Systems/Uklid.luau` (`coBraniUseku`, `postavitUsek`, `postavitMosty`), `server/Systems/Kulisy.luau` (tři skály dál od nových pláží), `client/Controllers/MostStavba.luau` (nový), `NovyOstrov`, `Louka`, `Pocasi`, `Pohyby`, `Zivot`, `Drobnosti`, `Stavba` (kamera a rada podle rámu ostrova), `Hud` (rada k mostu mlčí, dokud není koupený celý Farmland), `Texty`, `Test` (`{ most = n }` zaplatí úsek).
- **Výpočet (Python, polohy z Configu):** nejbližší ostrovy dvou sousedních hráčů mají mezi plážemi 60,9 studu moře, Blossom a Frost téhož hráče 32, další ostrov od domovského 24 mezi trávou. Okraj dalšího ostrova je nejvýš 18,7° od osy místa hráče (půl místa je 20°), takže `Rozlozeni.ostrovNa` platí dál. Skály a lodě kulis jsou po posunu tří skal aspoň 29 studů od pláží, hnízda na skalkách aspoň 44 od kulis.
- **Play, jeden klient, PC, moje Studio, oddělená kopie (commit 2e5c38a + změny; sestavení 143702 a 144824):** nový profil: 7 modelů úseků, cedule u obou mostů, náhledy obou ostrovů. *(starý snímek smazán 24. 12.)* Se 7 parcelami `Unlock all of Farmland first · 1 plot to go` a koupě odmítnuta (zlato 9 000 → 9 000). Koupě výzvou E: 9 000 → 8 900, `mosty` `[0,-1,…]`, další cedule `Bridge to Blossom · 150 gold`. Úsek 3 před 2, úsek Frostu před Blossomem a úsek 2 podruhé odmítnuty. Po třetím úseku `zony` 16 a průlet `Blossom · New island unlocked!`. *(starý snímek smazán 24. 12.)* Chůze z plošiny na Blossom: výška kořene postavy 4,87 až 5,13, bez plavání. Výběh položený v Build na Blossomu (o 2, x −14, z −18) stojí 22,5 studu od středu ostrova, jak má. *(starý snímek smazán 24. 12.)* Zábrana Frostu drží postavu 5,2 studu od středu plošiny. Čtyři úseky Frostu: zlato −2 000, `zony` 24, chůze až na Frost (výška 4,84 až 5,14). Staré profily: 16 parcel s `{0,0,0,5,-1,-1,-1}` → `[0,0,0,0,-1,-1,-1]`; 8 parcel s `{0,3,-1,…}` → `[0,0,-1,…]`; poškozený `{-1,-1,-1,0,0,0,0}` → samé −1; 24 parcel bez pole → samé 0; 8 parcel s celým zaplaceným mostem → Blossom při načtení. Konec: 9 270 dílů u klienta, 60 fps, žádný schovaný díl mostu ani zbylá složka efektu, konzole serveru i klienta bez chyb (jen dvě chyby mých vlastních dotazů).
- **Nezávislá kontrola zdroje (pomocný agent, jen čtení):** žádný vážný nález. Zapracováno: cedule obou mostů u vnějšího zábradlí (nápisy se na rozcestí překrývaly), úsek mostu jako `Atomic` a krátké opakování na klientovi, `Mosty.nacist` nenechá stát most na ostrov o dva dál, zkušební koupě mimo omezovač zpráv, rada v Build podle parcel, komentáře. Bez nálezu: koupě dvakrát, zadarmo, mimo pořadí nebo hostem.
- **Neověřeno:** dva klienti (host u skládání prken), telefon skutečný ani simulovaný, analyzátor `--!strict`, pracovní složka dohromady s rozdělanými změnami relace Hud (záplaty na ni sedly, sestavení a Play proběhly jen na oddělené kopii).
- **První další krok:** třetí relace přehraje terasy N3 na tento commit a zvedne rozcestí na vrchol (`Pozemky.VYSKA_ROZCESTI`); relace N4/N8 udělá vlastnictví ostrovů jako množinu, aby šel Frost před Blossomem.

### 20. 12. 2026 15:05 · Claude (pomocná relace „druhá“) · pruh příběhu v okně Battle, plochy pro prst 44 px v My Pets, panel výběhu pod Harborem a rady o sběru a sázení (T37), necommitováno

**Co hráč uvidí** · V okně Battle je nad kartami bojovníků cesta příběhem: 13 značek spojených čarou, zkoušky jako tečky, tři strážci a král jako medailony s portrétem (král s korunkou). Vyhrané etapy jsou zlaté s fajfkou, další etapa pulzuje v barvě svého ostrova, zbytek je šedý s nádechem barvy kapitoly a strážci jsou tmavé siluety se zámkem. Pod pruhem je žlutě název další etapy, vpravo síla soupeře a na druhém řádku věta příběhu. Po výhře značka při návratu na výběr poskočí; u strážce se rozběhne prstenec a rozletí osm jisker. **Volba hráče:** vidí, kolik zkoušek zbývá ke strážci a koho si na něj vychovat, dřív než začne bojovat.

**Soubory** · nový `Controllers/CestaPribehu.luau` (pruh, mimo Hud); v `Hud.luau` řádek etapy v `postavitSouboj` (rámeček `Next` se `Stage`, `Rival`, `Story`), `prst(..., nejmene)` a doplnění plochy dolů, když nahoře není místo, `zpusobSberu()` pro rady a schování rady pod panelem (atribut hráče `PanelVybehu` typu Rect); `Mazlicci.luau` a `Kniha.luau` (hlavička 48, seznam od 60, `Back` 44); `VybehPanel.luau` (hlášení obdélníku, stažení řádků, vlevo začátek pod Collect); `Obrazky.luau` (ikony `Fajfka`, `Koruna`); `Texty.luau` (tři rady o sázení, `RADA_VYBER_MINCE`, `RADA_MINCE_BRZY`, `radaVyberMince`, `PRIBEH_HOTOV`). Server ani čísla se neměnily.

**Ověření · Play v jednom vlastním Studiu, zkušební profil s `pribeh = 1`, sestavení 144133, 144654 a 145323 (poslední už s commitem N2 6f1b22c, 92 skriptů, 0 chyb syntaxe)**

| Co | PC 1894 × 742 | simulovaný iPhone 16 (733 × 391) |
|---|---|---|
| Pruh s `patro` 0, 3, 4, 8, 12, 13 | stavy značek, zlatá čára (0, 94, 151, 359, 567, 636 bodů) a texty etapy sedí u všech šesti (145323) | totéž u všech šesti (144654), `patro` 8 a 9 znovu na 145323 |
| Šířka | pruh 672 bodů, tečky 16, medailony 36, král 40 | pruh x 132..600 v okně 115..616, tečka 11,5 px, medailon 25 px, bez posouvání |
| Texty pod pruhem | na jednom řádku | výška řádku 16, 14 a 13 px (jména na kartách 13 px), všechny se vešly (`TextFits`) |
| Karty a `Fight` | dvě celé karty a většina třetí | dvě celé a většina třetí, `Fight` 86 × 40 px |
| Efekt po výhře | skutečný souboj s Old Thornbackem (144133): po `Continue` medailon poskočil z 0,6; prstenec a 8 jisker u všech čtyř medailonů při změně profilu (145323), po 1,2 s nic nezůstalo | skutečný souboj Frost 1/4 (145323): tečka poskočila bez prstence, po prohře další etapy se pruh nezměnil |
| Plochy pro prst My Pets a kniha | na PC se nepřidávají | `Breed` 104 × 45, `Book` 121 × 45, terčík 44 × 45, `Feed` 95 × 45, `Back` 90 × 45, šipky 44 × 45; křížek okna 40 × 40 končí na y 87, hlavička začíná na 89, první karta na 134 (144654) |
| Klepnutí na okraj | | horní okraj `Book` (y 90) otevřel knihu, spodní okraj plochy křížku (y 86) okno zavřel |
| Panel výběhu, 4 mazlíčci | vlevo začíná na y 148 pod `Collect` (do 112) a příjmem (do 142) | y 41..324, `Harbor` y 7..38 zůstal celý; rada zmizela, po zavření panelu se vrátila; `Feed` 86 × 44 |

Rady (iPhone, čtené z HUDu, 144654): `Your baby needs food. Tap the seed bag above your farm and plant Berries!` s prázdnou farmou a 30 zlata (pytlík nad farmou ve světě stál). Bez passu Collect All (v kopii místa `SBER_VSEHO = 1`, `passy` false, `Collect` se zámkem): s mincí `You are out of gold. Tap the coins above your habitats…` a `Your pets earned enough for the first bridge part. Tap the coins above their habitats!`; bez mince `Coins will pop up above their habitats soon!` a u farmy čekací rada. S passem zůstalo `Tap Collect (top left)!`. Všechny se vešly do rámečku rady na telefonu. Střídání rady o skalkách s čekací radou z T31 je teď změřené: 14 až 15 s ze 45 s. Klient i server 0 chyb skriptů ve všech bězích.

**Neověřeno** · skutečný telefon; na posledním sestavení 145323 jsem na telefonu znovu neprocházel My Pets, panel a rady (od 144654 se v mých souborech změnily jen dvě barvy pruhu, přibyl ale commit N2 se změnou jednoho bloku rad v `Hud.luau`); souboj s králem a efekt u něj jen změnou profilu; kontrola typů jen jako `loadstring` a běh. Texty `castle nest` v okně Breed a u passu zůstaly (věž se jinde jmenuje tower), nechávám na rozhodnutí vedoucí relace.

Snímky: začátek příběhu · před králem · hotovo s prstencem · iPhone 16 · panel pod Harborem. Scénář [[Testy#T37 Pruh příběhu v okně Battle, plochy pro prst a rady o sběru|T37]].

**První další krok** · T37 kroky 6 až 8 na skutečném telefonu; po vložení řádků o cílovém ostrově rad od relace „Předání práce“ znovu sestavit a přečíst radu k mostu.

### 20. 12. 2026 15:05 · Claude (pomocná relace) · vlastnictví ostrovů jako množina: Frost jde koupit před Blossomem (T39), oddělená kopie, necommitováno

- **Co hráč uvidí:** po koupi celého Farmlandu nabízí rozcestí oba mosty zároveň („Bridge to Blossom · 100 gold“, „Bridge to Frost · 300 gold“). Kdo zaplatí čtyři úseky na Frost, má Frost a Blossom mu zůstává jako náhled s cedulí. Rozestavěné smí být oba mosty. Ceny beze změny (Blossom 500, Frost 2000).
- **Jak:** pole `zony` má vždy 24 čísel, −2 = parcela ostrova, který hráč nemá (`Zony.BEZ_OSTROVA`). Nové `Zony.ma`, `Zony.ostrovu`, `Zony.datOstrov`, `Zony.prvnich`, `Zony.maVProfilu`, `Stavby.ma`, `Stavby.pocetOstrovu`, `Mosty.cil` (kam vedou rady: rozestavěný most, jinak nejlevnější). `Mosty.lzeKoupit` a `Mosty.nacist` berou místo počtu ostrovů parcely a množinu. Zrušeno `Stavby.ostrovu`, `Zony.pridatOstrov`, `Zony.ostrovuVProfilu`, `Uklid.ostrovuHrace`, texty `usekPoOstrove`, `nejdriv`, `ZAMCENO`. Profil má značku `ostrovy = 1`.
- **Soubory (skript náhrad nad 6f1b22c, 48 náhrad, každá právě jednou):** `shared/Zony.luau`, `shared/Mosty.luau`, `shared/Stavby.luau`, `shared/Texty.luau`, `server/Systems/Data.luau`, `Tvorove.luau`, `Uklid.luau`, `client/Stavba.luau`, `client/Controllers/Hud.luau` (tři místa: `hledatMisto`, cíl rad k mostu, první úsek), `Naradi.luau`. Skript: `C:\Users\malis\AppData\Local\Temp\claude\s\767700684571\scratchpad\nahrady_mnozina.py <kořen>`. Nanečisto prošel i nad kopií pracovní složky s commitem 6565392.
- **Výzvy u hosta:** čtení atributu `Majitel` už existovalo (`Naradi.skrytCizi` na `PromptShown`), výzva se ale schovala až ve chvíli, kdy se měla ukázat. Nově má výzva štítek `OwnerPrompt` a klient hosta ji vypne hned, jak mu dorazí.
- **Play, jeden klient, PC, vlastní Studio, sestavení kopie 145824 (91 skriptů), zkušební profil:** T39 kroky 1 až 8 a 10 až 15 podle čísel ve scénáři. Frost první: zlato 5000 → 4700 → 4300 → 3750 → (úsek 1 Blossomu) 3650 → 2900, `zony` Farmland + 8× −2 + 8× 63, stavba na Frostu 2900 → 2840, na Blossomu odmítnuta. Okno Build: „Blossom / Locked“, „Frost / 0 habitats“ (snímek). Rady v Hud v obou pořadích a se dvěma rozestavěnými mosty. Staré délky 3, 8, 16, 24, zaplacený most bez ostrova (Blossom i Frost), tři poškozené profily a zahozená stavba na ostrově, který hráč nemá. Čisté funkce (`maVProfilu`, `nacist`, `cil`, `lzeKoupit`) navíc na 12 polích v datamodelu Edit. Konzole: jen známé varování assetu 203785492.
- **Výzva u hosta:** ověřeno jen na klientovi majitele (vlastní výzva zapnutá, zkušební výzva s cizím `Majitel` se vypnula do 0,3 s). Se dvěma klienty ne, paměť byla 0,65 GB.
- **Pozor při zveřejnění:** profil uložený novým serverem má 24 parcel s −2 a značku `ostrovy`. Starší server (verze 18 a 19) značku nezná, −2 vezme jako poškozenou hodnotu a hráči by při načtení daroval Blossom i Frost. Při zveřejnění proto restartovat všechny servery (Roblox: Restart servers for updates), stejně jako kvůli značce `pribeh`.
- **Nalezeno cestou (neměnil jsem):** rada v okně Build u zamčeného ostrova („Walk to the signpost at the far end of Farmland. Pay for each part…“) je na PC širší než panel a přetéká na obou stranách (N2, `Texty.radaMost`). T38 krok 3 („Reach Blossom first“) a krok 13 už neplatí, nahrazují je T39 kroky 3 a 11.
- **Neověřeno:** T39 krok 9 (Blossom až po Frostu) koupí v Play, jen načtením profilu se všemi ostrovy; koupě přes skutečné výzvy u cedulí (úseky kupoval zkušební háček stejnou funkcí); krok 16 se dvěma klienty, telefon, analyzátor `--!strict`, uložení na testovacím účtu.
- **První další krok:** po N3 přehrát skript na repo (Zed), potom dva klienti: host na Frostu bez Blossomu a schovaná výzva.

### 20. 12. 2026 15:15 · Claude · zámek relace při ukládání (T41), commitnuto; v cloudu zatím není

- **Co se změnilo:** nový `shared/Zamek.luau` (čistá pravidla) a `server/Systems/Data.luau`: načtení i uložení jdou přes `UpdateAsync`, profil v úložišti nese `zamek = { s = id relace, t = čas }`. Jiná relace profil nenačte, dokud zámek drží někdo jiný a není starší než 180 s (čeká 20 s, pak hráče nepustí s `Texty.DATA_JINDE_UKLADA`). Zapisuje jen relace, která zámek právě drží; ostatní zápis se zahodí, profil se označí `ztracen` a hráč dostane `Texty.DATA_JINDE`. Průběžné uložení zámek obnovuje i u nezměněného profilu, odchod ho pouští. Nový hráč má do prvního uložení v úložišti jen značku `prazdny`. `tools/studio_test.py` vyřezává ukládání podle nových funkcí.
- **Nezávislá kontrola zdroje** (pomocný agent, jen čtení): žádný kritický ani vysoký nález. Opraveno podle ní: zápis jen s vlastním zámkem (dřív prošel i do hodnoty bez zámku, tedy po převzetí a puštění jinou relací), id relace místo id serveru (návrat na tentýž server je nová relace, zrušeno počítadlo `odchazi` s limitem 30 s), druhé odchodové uložení při vypnutí serveru už nic nezapisuje (`pusteno`), načítání se počítá do `ukladaSe`, opravený komentář o hodinách.
- **Výpočet:** pravidla po opravách proti falešnému úložišti, 22 z 22 scénářů (port do Pythonu); před opravami 20 z 20 v Luau ve Studiu.
- **Play se skutečným úložištěm** (moje Studio, cloudové místo, zdroj přes Rojo z oddělené kopie, úložiště přejmenované na `Hraci_zamek_test`, perioda ukládání 15 s, jeden klient, PC; místo jsem neuložil): T41 kroky 1 až 7 prošly. Nový hráč: značka `prazdny` a zámek, po průběžném uložení 32 polí. Živý cizí zámek: po 20 s hláška `Your progress is still saving on another server…`, v úložišti dál 777 zlata a cizí zámek. Prošlý cizí zámek (201 s): načteno za 0,4 s, zámek náš. Převzetí za běhu: hráč vyhozen do 9 s s `Your island was opened on another server.`, v úložišti stav druhé relace. Opožděný zápis po puštění: v úložišti dál 4242 zlata bez zámku. Odchod: po Stop uložen stav s neseným vejcem, zámek puštěný. Server 0 chyb a varování.
- **Sestavení:** `LocalTest.rbxl` bez ukládání se z oddělené kopie sestavil (150852).
- **Neověřeno:** dva skutečné servery (krok 10), návrat na tentýž server v Play (krok 9 jen výpočtem), starý profil autora s novým kódem (jen pravidlem a výpočtem; ověří se při ukládání verze 19 krátkým Play na jeho profilu), analyzátor `--!strict`, chování při vypnutí serveru s více hráči.
- **Zbylo po zkoušce:** v úložišti `Hraci_zamek_test` zůstal klíč autora se zkušebním profilem (smazání z Edit odmítlo API chybou 502). Hra to úložiště nečte.
- **Při zveřejnění:** restartovat všechny servery. Starý server zámek nezná a přepsal by ho, hráč na novém serveru by pak dostal `Your island was opened on another server.`; značku `prazdny` by starý server četl jako starý profil.
- **První další krok:** terasy N3 a množina ostrovů do repa, Play celku, verze 19 s krátkým Play na profilu autora (načtení starého profilu bez zámku).

### 20. 12. 2026 15:16 · Claude (pomocná relace) · rada v okně Build se zalomí na dva řádky, skript náhrad, jen kontrola zdroje

- **Chyba a jak ji vyvolat:** v okně Build vybrat zamčený ostrov. Rada „Walk to the signpost at the far end of Farmland. Pay for each part of the bridge to Blossom and it builds itself.“ je jeden řádek písmem 17 a na PC přetéká nabídku širokou 700 na obou stranách (snímek). Stejně text `radaMostFarmland`.
- **Oprava (`client/Stavba.luau`, 4 náhrady):** rada má `TextWrapped`. Když se text písmem 17 nevejde na jeden řádek (`TextService:GetTextSize`), dostane písmo 15 a výšku 38, tedy dva řádky nad tlačítky; krátké rady zůstávají jako dřív. Na 733 × 391 má nabídka měřítko 0,75, písmo 15 je tam 11 px.
- **Skript:** `C:\Users\malis\AppData\Local\Temp\claude\s\767700684571\scratchpad\nahrady_rada_build.py <kořen>`, přehrává se po `nahrady_mnozina.py`. Oba po sobě prošly nad kopií pracovní složky (HEAD fec5534).
- **Ověření:** jen kontrola zdroje a přehrání náhrad. V Play ne (paměť 1,2 GB, Studio má Zed pro zkoušku množiny).
- **První další krok:** po commitu množiny dva klienti (T39 krok 16, výzva `OwnerPrompt`, stavba mostu u hosta) a při tom rada v Build na PC a na 733 × 391.

### 20. 12. 2026 15:25 · Claude (pomocná relace) · N3: terasy na Farmlandu a rozcestí na vrcholu (T36), oddělená kopie nad 6f1b22c, necommitnuto

- **Co hráč uvidí:** za věží stoupá Farmland ve dvou terasách (4 a 8 studů) ke kamennému vrcholu s rozcestím (11,1), nahoru vedou schody v cestě. Staví se na každé rovině zvlášť, přes hranu je půdorys červený s textem `Too close to the cliff. Build on one level.` Kopec · terasy · rozcestí · telefon.
- **Kde to je:** pracovní složka se nezměnila. Skripty s náhradami `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\n3\skripty\` (`01_obrys.py`, `02_svet.py` s novým `shared/Terasy.luau` ze složky `nove`, `03_pravidla.py`, `04_louka.py`, `05_most.py`), přehrání a sestavení `n3\prehrat.sh <commit>`. Mění `Obrys`, `Svet`, `Ozdoby`, `Pozemky`, `Krajina`, `Ploty`, `Zony`, `Stavby`, `Data` (jeden řádek), `Texty`, `Stavba`, `Louka`, `Mosty`. Poslední sestavení `n3\work\builds\Element-Isles-0.32.0-20261220-151856\LocalTest.rbxl`.
- **Rozhodnutá čísla:** hrany teras Z 18 a 41, výšky 4 a 8, schody široké 8 se stupněm 0,5; vrchol = plošina rozcestí z N2 ve výšce 11 (`Pozemky.ROZCESTI`, `POLOMER_PLOSINY`, `VYSKA_ROZCESTI` z `Obrys.VRCHOL`). Terasa 1 má hloubku 22 studů: výběh úrovně 3 (26) se na terasy nevejde, na rovině a dalších ostrovech ano.
- **Výpočet (Python mimo Studio):** 268 674 bodů trávy a plošiny, 0 neshod mezi díly a `Obrys.vyska`; plochy rovina 10 017, terasa 1 3 417, terasa 2 2 946, plošina 232 stud²; nejvyšší schod 0,5.
- **Play na PC, jeden klient, vlastní kopie Studia:** chůze od člunu na plošinu bez skoku a pádu; výběh myší na horní terase (náhled pod kurzorem ve výšce 8, zlato −150) a farma na dolní; přes hranu červená s textem; server čtyři přímé zprávy `Postavit` přes hranu a u vrcholu odmítl, zlato beze změny; úklid překážky na obou terasách +5 zlata, z dálky ne; mazlíčci na terase chodí po podlaze výběhu; starý profil se čtyřmi výběhy a třemi farmami přes hranu se celý posunul na jednu rovinu, nic se neztratilo; most na Blossom tam i zpět bez skoku, odchylka nohou od mostovky nejvýš 0,18; Frost odemčen; konzole čistá.
- **Play na simulovaném iPhonu 16 (733 × 391):** chůze na vrchol s automatickým skokem za 10 s bez skoku; farma prstem na dolní terase a výběh na horní (zlato 5 000 → 4 940, pata na 8); odmítnutí přes hranu s textem; most na Blossom tam i zpět bez skoku a pádu; 60 snímků za sekundu.
- **Chyba nalezená na telefonu a opravená:** neviditelná zábrana nepostaveného mostu se po zvednutí rozcestí naklonila se sklonem mostu (10,6°) a postava po ní automatickým skokem vyskákala z 11 do 68 studů. Cedule, provaz a zábrana teď stojí svisle (`Mosty.luau`, pomocná `rovne`), ploška prvního úseku leží na rovné plošině. Po opravě: 6 s chůze do zábrany, 0 skoků, výška beze změny; držený skok ji nepřenese.
- **Další opravy z kontroly překryvů:** plot kolem ostrova u skalní stěny končí kůlem a nahoře pokračuje od hrany (dřív vedlo prkno šikmo skálou), provaz parcel má pod stěnou odstup, palmy stojí dál na pláži. Z 2 344 dílů zbyly tři neškodné překryvy (dva balvany u paty skály, jeden kůl u stěny).
- **Výkon:** ostrov nového hráče 2 426 → 2 694 dílů (terasy 260, z toho 178 s kolizí), 60,0 snímků za sekundu před i po, nejdelší snímek 19 ms.
- **Jen kontrola zdroje:** průlet po odemčení ostrova (první bod kamery 15 studů nad osou mostu), jídlo hozené z panelu (míří vůči podlaze výběhu), `Ruiny.luau` (staví vůči `Stavby.svet`).
- **Neověřeno:** skutečný telefon, host na terasách se dvěma klienty, kontrola typů `--!strict` ve Studiu.
- **První další krok:** přehrát skripty na commit s množinou ostrovů (kotvy v `Mosty.luau` a `Stavby.luau` upravit ve skriptech), Play celku a commit u vedoucí relace.

### 20. 12. 2026 15:25 · Claude (pomocná relace „druhá“) · slovo tower, štítek s dalším milníkem souostroví a rada k mostu bez první výhry (T40), necommitováno

- **Co hráč uvidí:** vlevo pod `+N gold/min` je pořád malý štítek s obrázkem a tenkým pruhem: `Farmland 5/8 plots`, po osmé parcele `Bridge to Blossom 0/3`, potom `Bridge to Frost 0/4` a nakonec `All islands unlocked`, který po 10 sekundách zmizí. Když číslo vzroste, štítek poskočí a pruh zeleně doroste. Nový hráč ho má od první minuty na místě `Collect` (`Farmland 1/8 plots`). Je jen na pohled.
- **Volba hráče:** rada ho po koupi celého Farmlandu pošle na rozcestí i bez první výhry, když má zlato na první úsek (100). Bez zlata ho dál posílá do prvního souboje. U cedule se zlatem na úsek říká `You are at the bridge sign! Pay for the next part and the bridge to Blossom builds itself.` a neposílá jinam.
- **Soubory:** nový `client/Controllers/Milnik.luau` (štítek; cílový ostrov vybírá jediná funkce `cilovyOstrov`, relace s množinou ostrovů ji přepíše na `Mosty.cil`), `client/Controllers/Hud.luau` (umístění a schování štítku v `postavitZlato`, příznak `bojuje`, rady k mostu v `radaSMazlickem`, nové `modelUseku` a `stojimU`), `shared/Texty.luau`, `client/Controllers/VybehPanel.luau` (`NAHORE_VLEVO` 148 → 190, panel na levé straně začíná pod štítkem).
- **Změněné věty (`Texty.luau`):** `Collect it to send it to a free castle nest.` → `…free tower nest.` · `All castle nests are busy. Hatch an egg, then collect this one.` → `All tower nests are busy.…` · `Keep the path to the castle and the bridge free.` → `…to the tower and the bridge free.` · `One more castle nest: hatch one more egg at the same time.` → `One more tower nest: hatch two eggs at once.` (kratší, původní se na telefonu do karty passu nevešla) · `Free {jméno} egg in your hatchery!` → `Free {jméno} egg in a tower nest!` · `Hatchery is empty. Buy an egg!` → `The tower nests are empty. Buy an egg!` · druhý řádek výzvy u věže `Hatchery` → `Tower`. V kódu nepoužité: `…build your Hatchery castle. It is free.` → `…build your tower. It is free.` · `Hatchery goes here` → `Tower goes here` · `Build Hatchery` → `Build tower` · `No Hatchery yet.…` → `No tower yet.…` · `Now open Build and build your Hatchery.…` → `…build your tower.…` · `Hatchery is busy` → `The tower nests are busy`. Okno `Nests` a pass `Extra Nest` beze změny. V řetězcích `Hud.luau` ani jiných kontrolerů žádné `castle` ani `hatchery` nebylo.
- **Rady k mostu (úkol 3), co se změnilo v pořadí:** blok mostu se počítá hned na začátku `radaSMazlickem`. Rada k mostu mlčí, když na mostě nic nestojí a chybí parcela Farmlandu (pravidlo serveru `Uklid.coBraniUseku`), a navíc když model cedule ve světě (`Obsah/Zones/Bridge_<usek>`) nemá `Kupovat = true`. První úsek už nečeká na první výhru: se zlatem na něj má přednost před radou o prvním souboji, bez zlata se šetří jen po první výhře nebo s dorostlým mazlíčkem (mládě vede farma). „Další úsek, když na něj hráč má“ platí i před první výhrou, pozvánka do přístavu jen po ní. U cedule (do 34 studů od svítící plošky; 22 nestačilo, po koupi úseku je další ploška 24 studů od místa koupě) se zlatem na úsek má rada o ceduli přednost přede vším.
- **Kontrola zdroje:** sestavení 152413, 94 skriptů, `--!strict` u všech (kontrola `tools/studio_test.py`). `loadstring` nad všemi skripty v datamodelu Edit: 0 chyb. Analyzátor typů neběžel.
- **Play, jeden klient, PC (1894 × 742), vlastní Studio, zkušební profil, sestavení 150919 a 151622:** štítek na (16, 148) 204 × 34 pod příjmem (y 118 až 142), rada x 689 až 1229. Sedm změn profilu po sobě: `Farmland 6/8 plots` → `Bridge to Blossom 0/3`, `1/3`, `2/3` → `Bridge to Frost 0/4`, `2/4` → `All islands unlocked`; při každé `Bumped` +1, měřítko až 1,15, pruh během 0,15 s zelený a v pohybu, na konci přesně podíl; po odemčení všeho zmizel po 10 s. Skutečná koupě úseku klávesou E u cedule: zlato 500 → 400, štítek `Bridge to Blossom 1/3`, `Bumped` 4 → 5. V Build je vypnutý celý HUD, při souboji `Goal.Visible = false` a po zavření souboje zpět. Panel výběhu se otevřel vpravo (x 1508 až 1880) a štítku se nedotkl.
- **Rady v Play (PC):** 8 parcel, `patro` 0, aréna, zlato 500 → rada k rozcestí; zlato 30 → první souboj; 7 parcel a 500 → první souboj a cedule `Kupovat = false`; mládě a 500 → rozcestí; mládě a 30 → farma; `patro` 2 a 30 → `Next goal: the first bridge part for 100 gold…` (střídá se s radou o skalkách a s `…Tap Collect`); jeden úsek, `patro` 0 → souboj; jeden úsek, `patro` 2 → druhý mazlíček jako dřív. U cedule (6 studů) se zlatem → `You are at the bridge sign!…`, bez zlata nebo se 7 parcelami ne, 32 studů od ní běžná rada.
- **Play, simulovaný iPhone 16 (733 × 391), sestavení 151622 a v Edit vložená hodnota 34 a kratší věta passu:** štítek x 10 až 146, y 98 až 121, `Collect` y 45 až 74, příjem y 78 až 94, rada x 194 až 554, dlaždice od y 277; text 106 × 13 px, `TextFits`. Po koupi úseku 24 studů od další plošky → rada o ceduli, 58 studů → jiná rada. Panel výběhu vlevo (x 9 až 257) štítek schoval, po zavření se vrátil; panel vpravo ho nechal. Otevřené okno ho schová spolu s `Collect`. Nový hráč: `Farmland 1/8 plots` na místě `Collect`, `Bumped` 0. Shop: `The tower nests are empty. Buy an egg!` 330 z 424 px. Passes: `One more tower nest: hatch two eggs at once.` `TextFits` (původní znění ne). Konzole: jen známé varování assetu 203785492.
- **Snímky:** `docs/T40-1-stitek-pc.jpg`, `T40-2-souboj-bez-stitku.jpg`, `T40-3-telefon-most.jpg`, `T40-4-telefon-panel.jpg`.
- **Neověřeno:** skutečný telefon; scéna líhnutí, přístav a cizí ostrov (schování je stejná podmínka jako u rady, v Play jsem ji nezkoušel); rada u cedule proti hotovému vejci a plnému výběhu jen čtením zdroje; panel na levé straně na PC jen hodnotou (190 > 182); postup štítku kromě jedné koupě měnil zkušební profil; poslední sestavení 152413 se od spuštěného liší jen dvěma hodnotami vloženými v Edit (34 a věta passu).
- **Rozhodnutí k potvrzení (Zed):** rada k prvnímu úseku má se zlatem přednost před radou o prvním souboji. Kdyby měl mít přednost souboj, stačí smazat `and not maNaPrvni` a posunout větev `if ostrov and maNaPrvni` za blok `if s.patro == 0`.
- **První další krok:** commit (Zed), potom náhrady relace s množinou ostrovů nad touto verzí `Hud.luau` a `Milnik.luau` a Play štítku s Frostem před Blossomem.

### 20. 12. 2026 15:35 · Claude (pomocná relace) · sklizeň bez úmyslu: kontrola zdroje `Sber.luau` a `Vyloha.luau`, skript se dvěma pojistkami, necommitnuto

- **Otázka:** při zkoušce se dvěma klienty server třikrát dostal `Sklidit(1)` od majitele, aniž kdo otevřel okno. Existuje cesta, která zprávu pošle bez stisku?
- **Nález:** bez vstupní události ne. `Sklidit(n)` posílají jen tři místa: ikona a farma ve světě (`Sber.luau:715` přes `spustit`), tlačítko Harvest ve výloze (`Vyloha.luau:392`, jen když je výloha otevřená a pole zralé) a karta v okně Farm (`Hud.luau:817`). Žádné najetí myší, časovač ani smyčka `akce` nevolá; `sebranoVse` jen kreslí přílet. Po sklizni ikona na 2,5 s zmizí, druhá zpráva ze světa tedy nepřijde dřív.
- **Tři cesty, kterými sklidí stisk určený něčemu jinému:** (1) výzva `SberPrompt` má `HoldDuration = 0`, takže jediné E do 9 studů od zralé farmy sklidí hned; ustupuje jen dveřím, brance výběhu a překážkám, cedulím parcel a mostů ne, a klávesa poslaná do okna majitele místo hosta sklidí také. (2) `SberKlik` je `ClickDetector` na celém domku, záhonu i rostlinách s dosahem 70 studů: sklidí každý levý klik nebo klepnutí na farmu, i ten, kterým se oknu dává fokus, a klik skrz neaktivní GUI (rada nahoře, štítek milníku). (3) Neviditelná plocha ikony 72 × 72 je vždy navrchu do 170 studů a `podPrstem` klepnutí přesměruje k nejbližší ikoně, takže klepnutí na ikonu arény nebo chovny vedle zralé farmy může sklidit farmu. Navíc jde plocha vybrat ovladačem (`Selectable`).
- **Skript:** `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\sber\nahrady_sber.py <kořen>` (3 náhrady v `Sber.luau`): plochy pro prst mají `Selectable = false` a přesměrování platí jen mezi farmami. Přehrání na kopii HEAD fec5534 prošlo. Výzvu E a `ClickDetector` skript nemění, to je rozhodnutí o ovládání.
- **Ověření:** jen kontrola zdroje a přehrání náhrad, v Play ne.
- **První další krok:** při příští zkoušce se dvěma klienty zapsat u každého `Sklidit`, kde stál majitel a kam šel poslední klik nebo E; podle toho zkrátit dosah `SberKlik` nebo dát výzvě krátké držení.

### 20. 12. 2026 15:35 · Claude · T40 a množina ostrovů commitnuté, Play konečné kombinace

- **Commity:** e1757dc (T40 pomocné relace: slovo tower, štítek milníku, rada k mostu) a commit s množinou ostrovů (skript náhrad pomocné relace, 48 náhrad, její oprava rady v okně Build a moje oprava zvuku nového ostrova v `Controllers/Zvuky.luau`: pole `zony` už neroste, zvuk se pozná podle počtu parcel bez −2).
- **Kontrola zdroje:** přečetl jsem rozdíl v `Zony`, `Mosty`, `Stavby` a `Uklid` a prošel všechna místa, která čtou stav parcely nebo délku `zony`; jediné neošetřené bylo v `Zvuky.luau` (opraveno).
- **Play, jeden klient, PC, moje Studio, dvě sestavení z oddělené kopie (151718 a konečné 152647 = HEAD e1757dc + náhrady):** nový profil 63, 7 × −1, 16 × −2, značka `ostrovy` 1; s mazlíčkem a celým Farmlandem cedule `Bridge to Blossom · 100 gold` i `Bridge to Frost · 300 gold` s výzvou zároveň; úsek 5 před 4 odmítnut; 4, 5, 6 (5000 → 3750), potom úsek 1 Blossomu (3650) a cedule nabízejí úsek 2 a 7; po úseku 7 `zony` = Farmland, 8 × −2, 8 × 63, `Preview_3` pryč, `Fence_3` a parcely 17 až 24 stojí, `Preview_2` zůstává; úsek 7 podruhé odmítnut. **Blossom až po Frostu koupí** (T39 krok 9, pomocná relace měla jen načtením): úseky 2 a 3 (2900 → 2500), `zony` bez −2, `Preview_2` pryč, `Fence_2` a `Zone_9` stojí. Okno Build: `Blossom · Locked`, `Frost · 0 habitats`, u zamčeného Blossomu `Bridge parts built: 1/3` a rada celá uvnitř panelu (snímek při zkoušce, do docs neukládán). Štítek milníku: `Bridge to Blossom 0/3` → po úseku 4 `Bridge to Frost 1/4` → po Frostu `Bridge to Blossom 0/3` → `All islands unlocked` a zmizí. Rada nahoře po celém Farmlandu se zlatem: `Walk to the signpost… bridge to Blossom!`. Server i klient 0 chyb.
- **Neověřeno:** dva klienti (T39 kroky 15 a 16, zadáno pomocné relaci), telefon, zvuk nového ostrova poslechem, staré profily v konečné kombinaci (pomocná relace je prošla na svém sestavení), analyzátor `--!strict`.
- **Při zveřejnění:** restartovat všechny servery (značka `ostrovy`: starší server by −2 přepsal a daroval Blossom i Frost).
- **První další krok:** relace s terasami přehraje N3 na tento commit; potom Play celku a verze 19.

### 20. 12. 2026 15:40 · Claude (pomocná relace) · N3 přehráno na e3cb936 (množina ostrovů), jen výpočet nad moduly, necommitnuto

- **Přehrání:** `sh n3/prehrat.sh e3cb936` prošlo bez úpravy kotev, všech 13 souborů sedí. Sestavení `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\n3\work\builds\Element-Isles-0.32.0-20261220-153233\LocalTest.rbxl`. Řádek `Stavby.poTerasach` je v `Data.luau` dál mezi `vyhnoutHradu` a `uvolnitZony`.
- **Výpočet v režimu Edit téže kopie (moduly `Shared`, bez Play, volných bylo 1,2 GB):** rozcestí 68, výška 11, délka obou mostů 60,2; zábrana, cedule a provaz všech sedmi úseků stojí svisle. Starý profil se stavbami přes hranu ve dvou podobách, jen Farmland a Frost bez Blossomu (`Stavby.ma` = ano, ne, ano): po `Stavby.poTerasach` projde každá stavba `Stavby.lze`, stavby na Frostu zůstaly na místě. Terén mimo Studio: 268 674 bodů, 0 neshod.
- **Chyba nalezená výpočtem a opravená (`03_pravidla.py`):** výběh úrovně 3 na (58,30) při aréně na (29,−20) neměl v dosahu ±45 studů žádné místo a zůstal ležet přes hranu terasy. `poTerasach` teď při neúspěchu hledá ještě na druhé straně cesty; výběh skončí na (−41,4).
- **Neověřeno:** Play přehrané kopie (načtení, chůze, stavba, most na novém základu). Play celku dělá vedoucí relace.
- **První další krok:** Play ke skriptu sklizně `sber\nahrady_sber.py`, až bude volných aspoň 3,5 GB.

### 20. 12. 2026 15:40 · Claude (pomocná relace) · dva klienti na e3cb936: host na Frostu bez Blossomu, stavba mostu u hosta, štítek milníku; panel Build u zamčeného ostrova (skript, necommitováno)

Kopie `git archive e3cb936` + `nahrady_panel_build.py`, sestavení 153104, vlastní Studio, PC. Jeden klient pro okno Build, potom místní server a dva klienti přes `ExecuteMultiplayerTestAsync(2, "x")`. Majitel Player1: celý Farmland, Frost (8 parcel po 63), bez Blossomu, 5000 zlata. Host Player2: nový profil, 100 zlata.

- **T39 krok 15 prošel:** host měl výzvu majitele „Build bridge part · 100 gold“ vypnutou už před cestou i 0,1 až 3,3 s po příchodu (žádný okamžik se zapnutou cizí výzvou), majitel ji měl zapnutou. Když ji host u sebe zapnul násilím, do 0,2 s se zase vypnula a podržení nic nezměnilo (zlato 105 → 105).
- **T39 krok 16 prošel:** host i majitel mají stejný obsah ostrova (krajina `Frost` 188 dílů, `Preview_2` 189, `Fence_3` 215, `Zone_17` až `Zone_24`, mosty `Bridge_1` až `Bridge_7` se stejnými počty dílů). Host na Frostu odklidil „Frozen Creek“ v parcele 17: host 100 → 105, majitel 5000 → 5005, parcela 63 → 62. Snímek.
- **T38 stavba mostu viděná hostem prošla:** majitel zaplatil všechny tři úseky k Blossomu skutečnou výzvou u cedule (5005 → 4905 → 4755 → 4505). U hosta se pokaždé objevila složka `BridgeBuildFx` s 19 kopiemi, skutečná prkna byla po dobu skládání schovaná a kopie mizely jedna po druhé (první úsek 1,6 s; třetí zpomalený přes `BridgeBuildSpeed`, snímek). Cedule dalšího úseku u hosta ukázala „Bridge to Blossom · 150 gold“ a potom 250. Po dostavění host přešel pěšky z rozcestí na Blossom (8 kroků po 8 studech, výška 5,0 až 5,1, nikde nepropadl) a viděl `Fence_2`, krajinu Blossomu a 16 parcel, `Preview_2` zmizel.
- **Štítek milníku u hosta prošel:** na cizím ostrově `Goal.Visible = false` (po příchodu i po odemčení Blossomu), po návratu domů se ukázal s „Farmland 1/8 plots“. Majitel měl „Bridge to Blossom 0/3“, po prvním úseku 1/3.
- **Panel Build u zamčeného ostrova (`nahrady_panel_build.py`, 4 náhrady ve `client/Stavba.luau`, nad e3cb936, prošel i nad dnešní pracovní složkou):** karty ostrovů a Back se posunou hned pod radu a panel má výšku 104 místo 156. Na PC rada 671 × 15 v poli 684 × 38, na simulovaném iPhonu 16 (733 × 391, měřítko 0,75) písmo 11,3 px, karty 133 × 40, panel 526 × 78; po kliknutí na vlastní ostrov zpět 156 se stavbami. Snímky PC a telefon. Do [[Testy]] přidán krok 17 u T39.
- **Konzole:** server i host bez chyb, jen známé varování k assetu 203785492.
- **Neověřeno:** skutečný telefon, host na simulovaném telefonu, stavba mostu sledovaná z velké dálky (hranice 260 studů).
- **První další krok:** přehrát `nahrady_panel_build.py` do repa a commitnout; potom verze 19.

### 20. 12. 2026 15:45 · Claude · N3 terasy commitnuté, Play celku nad množinou ostrovů

- **Commit:** skripty N3 pomocné relace (13 souborů, nový `shared/Terasy.luau`) přehrané na e3cb936 bez úpravy kotev, k tomu skript panelu Build u zamčeného ostrova (4 náhrady ve `Stavba.luau`, ověřený v Play pomocnou relací nad e3cb936; v kombinaci s N3 jen přehrání a sestavení 154309).
- **Kontrola zdroje:** přečetl jsem celý rozdíl N3 (`Obrys`, `Pozemky`, `Zony`, `Stavby`, `Mosty`, `Krajina`, `Ploty`, `Svet`, `Stavba`, `Terasy`).
- **Play celku, jeden klient, PC, moje Studio, sestavení 153331 z oddělené kopie (HEAD e3cb936 + N3):** nový hráč načten, model `Terasy` 264 dílů, ostrov 2 694 dílů, plošina rozcestí ve výšce 11 nad trávou; chůze `MoveTo` od věže po cestě na vrchol: výšky nohou 0 → 1,55 → 3,98 → 5,42 → 7,99 → 9,44 → 11,09, **0 skoků**; Frost první (úseky 4 až 7, 9000 → 7000), chůze po klesajícím mostě z vrcholu na Frost 0 skoků, nejnižší výška 5,0 (nikde nepropadl), skončil na trávě Frostu; starý profil se stavbami přes hranu: výběh úrovně 2 z (30,18) na (30,29), výběh z (−30,42) na (−30,50), farmy, aréna (−21,0) a chovna (29,0) na místě, domovy mazlíčků zachované, výběhy stojí ve výšce své terasy (průměr dílů 3,5 / 7,2 / 11,1); 12 736 instancí, 60 fps, server i klient 0 chyb a varování.
- **Neověřeno mnou:** stavba myší a prstem na terase a odmítnutí přes hranu (prošla pomocná relace nad 6f1b22c), skutečný telefon, host na terasách, analyzátor `--!strict`.
- **První další krok:** pojistky sklizně a T42 od pomocných relací, potom verze 19 do cloudu s krátkým Play na profilu autora (starý profil bez zámku a bez značky `ostrovy`, stavby vůči terasám).

### 20. 12. 2026 16:05 · Claude (pomocná relace) · T42: strážci kapitol 2 a 3 a král v Play, dvě opravy v mých souborech, odveta krále o koruny jako skript, necommitnuto

- **Zadání od vedoucí relace:** projít v Play zbylé strážce a krále, opravit, co je v mých souborech, zbytek připravit jako skript; když hra po králi nemá co nabídnout, udělat nejmenší důvod pokračovat.
- **Opraveno přímo v repu (`Hud.luau`, `Texty.luau`):** pruh souboje ukazoval u strážce druh a úroveň (`Bloomtail Lv.7`), teď jeho jméno zlatě; jménem strážce mluví i zápis tahů a rada po prohře. Když se vejce strážce nevejde do hnízd ani do náruče, výhra říkala jen `+10 gems`; teď přidá `No room for the egg: bonus gems instead.` (`Texty.VEJCE_NAHRADA`).
- **Skript náhrad `builds/t42_kral.py` (33 náhrad v 9 souborech, každá musí sedět právě jednou; použití `py -3 -I builds/t42_kral.py .`):** odveta krále. Po dohraném příběhu hraje hráč o pět korun (`data.kral`, 0 až 5); král má s každou víc životů (násobek 1,33 / 1,36 / 1,39 / 1,45 / 1,55 místo 1,3) a první výhra v odvetě dává 1600/2, 1700/2, 1800/3, 2000/3, 2500/5 zlata a gemů; s pěti korunami zůstává čtvrtina zlata krále. Mění `Boj.luau` (`Boj.KORUN`, `Boj.koruna`, `Boj.odveta`, druhý parametr `Boj.souper`), `Data.luau` (pole `kral`, starý profil 0, bez dohraného příběhu 0), `Souboje.luau`, `Tvorove.luau` (`kral` ve zprávě `Stav`), `Pribeh.luau` (zlaté kamínky `CrownPip` na královské trofeji), `Hud.luau`, `CestaPribehu.luau` (odznak s počtem korun na medailonu krále), `Texty.luau` a `Zapas.luau` (jmenovky trofejí se během souboje schovají jako cedule parcel). **Výpočet:** 20 000 simulovaných soubojů na dvojici, hráč volí lepší útok: nejlepší kříženec úrovně 10 vyhraje korunu 1 až 5 asi v 63, 57, 44, 28 a 19 % pokusů (král bez korun 64 až 68 %), základní druhy 0 %.
- **Sestavení:** repo s přímými opravami 154931 (95 skriptů, HEAD 1b1b975); kopie stromu se skriptem 153824 (nad e3cb936, 94 skriptů) a 154934 (nad 1b1b975, 95 skriptů, `loadstring` 95 zdrojů bez chyby). Skript sedí na dnešní strom beze změny.
- **Play, jeden klient, PC, moje Studio (kopie se skriptem):** Lady Petalwing (`patro = 7`): okno, záběr, jméno, korunka, výhra `Lady Petalwing yields!  +700 gold`, vejce Bloomtail do hnízda, +3 gemy, dva poháry, medailon se rozsvítil (1 záblesk, 8 jisker). Frostjaw (`patro = 11`): výhra, vejce do náruče (`nese = "led"`, hnízdo plné), tři poháry. Král (`patro = 12`): dvě prohry (zbylo mu 4 a 104 životů) s textem `Defeated...` a radou, pak výhra `The Ember King kneels!  +1500 gold`; s plným hnízdem i náručí nový řádek o vejci a `+10 gems`; čtyři poháry. Po králi `Crown 1/5`, HP 437; výhra `Crown 1 of 5 is yours!`, zlato 3600 → 5200, +2 gemy, `kral = 1`, odznak `1`, jeden kamínek, další nabídka `Crown 2/5` HP 447. `kral = 5`: `5/5 crowns`, HP 509, výhra +375 zlata bez koruny. `kral = 3` s `patro = 7` → 0, `kral = 9` → 5. Jmenovky trofejí během souboje schované (0 viditelných). Konzole: jen známé varování assetu 203785492.
- **Play, simulovaný iPhone 16 (733 × 391):** okno Battle před králem, souboj s králem (pruh souboje se jménem), výhra s vejcem Magmaw do hnízda a +5 gemy (text 236 × 80 z 238 × 80), po `Continue` nabídka `Crown 1/5`; s `kral = 3` odznak `3` a `Crown 4/5`, HP 477, všechny texty se vejdou.
- **Není chyba hry:** kamera, která se mi při prvním průchodu vrátila od arény k postavě, byla věc nástroje (`execute_luau` po návratu vrací změněný typ kamery, konzole to píše). Se soubojem spuštěným z odloženého vlákna drží záběr až do `Continue`. Postup je v [[Testy]] T42.
- **Co jsem viděl a neměnil:** v záběru souboje jsou za zdí arény vidět jmenovky výběhů a mazlíčků, které stojí za ní (`Earth · 1/…`, `Adult Bloomtail · Lv`); záleží na rozložení hráče. Odznak s korunami má na telefonu 12 px, stejně jako fajfka.
- **Neověřeno:** koruny 2 až 4 vlastním hraním, vzhled kamínků na trofeji pohledem (ověřen jen počet dílů), pohled hosta, skutečný telefon, analyzátor `--!strict`, uložení pole `kral` na testovacím účtu. Snímky `docs/T42-1` až `T42-7`.
- **První další krok:** vedoucí relace použije skript, sestaví a commitne; potom pohled na trofej s korunami a jedna odveta v Play celku před verzí 19.

### 20. 12. 2026 16:00 · Claude (pomocná relace) · pojistky sklizně a zkouška na terasách (T44), dva skripty nad 1b1b975, necommitnuto

- **Skripty:** `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\sber\nahrady_sber.py <kořen>` (15 náhrad v `Sber.luau`) a `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\n3\dalsi\nahrady_dvere.py <kořen>` (1 náhrada ve `Stavby.luau`). Oba se přehrály na kopii 1b1b975, sestavení `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\sber\zk\builds\Element-Isles-0.32.0-20261220-155543\LocalTest.rbxl`.
- **Co se mění pro hráče:** klik přímo na farmu sklízí jen do 32 studů (bylo 70) a ne přes viditelné GUI; E u farmy ustoupí bližší ceduli parcely nebo mostu; klepnutí na ikonu arény nebo chovny nesklidí sousední farmu; neviditelné plochy ikon nejdou vybrat ovladačem; z mince a ikony farmy přes sebe platí ta bližší místu klepnutí.
- **Play na PC, jeden klient (sestavení 153517 = e3cb936 + N3 + prvních 10 náhrad sklizně; `Sber.luau` je v 1b1b975 stejný):** E u cedule parcely vedle zralé farmy koupilo parcelu (zlato 1000 → 950, `zony[2]` −1 → 63), jídlo 0 a plodina zůstala; E bez cedule sklidilo (+25). Klik na záhon z 20 studů sklidil, ze 40 studů u rostoucí farmy výlohu neotevřel a z 20 ano. Klik přes radu nahoře nesklidil, stejný klik bez rady sklidil. Ikona z 30 studů sklidila. Radu jsem pro zkoušku posunul o 45 px dolů, aby ležela přes záhon; kamerou to nešlo nastavit.
- **Na terasách tamtéž:** ikona farmy 2,5 studu nad střechou, mince 6 studů nad podlahou výběhu na horní terase; panel výběhu se otevřel klávesou E, jídlo dopadlo na (28; 8,68; 43,8), tedy na podlahu výběhu, mazlíček +25 XP; výloha farmy na terase se otevřela klávesou E a zasadila (zlato −10); průlet po odemčení Blossomu z vrcholu: první bod kamery 14,9 studu nad plošinou, nejníž 14 studů nad zemí, 195 snímků a žádný blíž než 1 stud k zemi.
- **Simulovaný iPhone 16:** klepnutí na ikonu farmy sklidilo, klepnutí přímo na záhon z 12 studů otevřelo výlohu.
- **Nález na telefonu a oprava:** mince výběhu stojícího za farmou se na obrazovce kryla s ikonou farmy a klepnutí na minci otevřelo výlohu. Posledních 5 náhrad dává přednost cíli bližšímu místu klepnutí. **Tahle úprava v Play neprošla** (po otevření Studia zbývalo 0,8 GB), ověřena je jen syntaxe (`loadstring`) a přehrání.
- **Druhý nález:** stavba na předním kraji terasy má dveře nebo branku přímo nad srázem. `nahrady_dvere.py` doplňuje pravidlo místa před dveřmi arény a chovny o stejnou rovinu; výpočet v režimu Edit: aréna na (30,29) má volno jen s dveřmi do boku, darovaná aréna dostane místo na rovině (−21,0). Výběh na kraji terasy pravidlo nemá: panel se dá otevřít zdola pod srázem nebo po otočení stavby.
- **K zadání „ze 40 studů ne“:** u zralé farmy leží z té dálky celá farma pod plochou ikony 72 × 72, takže klik na ni je klik na ikonu a sklidí. Dosah 32 studů je vidět na rostoucí farmě. Zkrátit dosah ikony (170 studů, vždy navrchu) je další rozhodnutí o ovládání.
- **První další krok:** Play posledních pěti náhrad na telefonu (T44 krok 8), až bude volných 3,5 GB.

### 20. 12. 2026 15:55 · Claude · verze místa 19 uložená v cloudu (nezveřejněná)

- **Co je v ní:** commit 1b1b975: rozcestí a mosty, které se staví samy (N2), ostrovy v libovolném pořadí (T39), kopec s terasami a rozcestím na vrcholu (N3, T36), pruh příběhu (T37), slovo tower a štítek milníku (T40), zámek relace při ukládání (T41), panel Build u zamčeného ostrova.
- **Postup:** moje Studio, `git archive HEAD` do oddělené složky, Rojo, Accept v okně Rojo; ve Studiu 95 skriptů a 1 370 722 bajtů zdroje, stejně jako v commitu (porovnáno po převodu konců řádků); zkušební název úložiště ani atribut `HlidatZamek` v místě nejsou.
- **Play na profilu autora** (jeden klient, PC, skutečné úložiště `Hraci_v1`): před Play uloženo 23 159 zlata, 670 jídla, 3 mazlíčci, `zony` 8 × 0, bez značek. Po načtení: zlato a jídlo stejné, `zony` 8 × 0 a 16 × −2, `ostrovy` 1, `pribeh` 1, `patro` 2, domovy mazlíčků 2, 1, 2; farmy, aréna (−21,0) a chovna (29,0) na místě, výběh 2 z (13,13) na (13,11) a výběh 3 z (34,34) na (34,31) kvůli hraně terasy; v úložišti hned po načtení zámek této relace. Rada `A habitat is full of gold!…`, štítek `Bridge to Blossom 0/3`, 60 fps, server i klient 0 chyb a varování. Po Stop: v úložišti 34 polí, zámek puštěný, hodnoty stejné (T41 krok 8 tím prošel na skutečném starém profilu).
- **Uložení:** `save_place` vrátil verzi 19. Zveřejnění dělá autor.
- **Při zveřejnění:** restartovat všechny servery (značky `pribeh` a `ostrovy`, zámek relace). Kdyby na profil autora sáhl server se starším kódem, přečte −2 jako poškozené parcely.
- **Neověřeno:** dva skutečné servery pro zámek, skutečný telefon, uložení na testovacím účtu.
- **První další krok:** převzít T42 (strážci, král a jeho odveta), pojistky sklizně a vizuální kontrolu teras od pomocných relací, potom verze 20.

### 20. 12. 2026 16:10 · Claude · T42 převzato: jména strážců v souboji a odveta krále o pět korun, commitnuto

- **Commit:** opravy pomocné relace v `Hud.luau` a `Texty.luau` (jméno strážce v pruhu souboje, věta při vejci bez místa) a její skript odvety krále (33 náhrad v 9 souborech: `Boj.koruna/odveta`, pole profilu `kral` 0 až 5, `Souboje`, `Pribeh` s kamínky na trofeji, `Zapas` schovává jmenovky trofejí, nadpis `The Ember King · Crown n/5`).
- **Ověření:** Play pomocné relace na PC a simulovaném iPhonu 16 (záznam 16:05, T42). U mě kontrola zdroje serverové části (`Boj`, `Souboje`, `Data`, `Tvorove`: korunu a plnou odměnu dá jen první výhra v dané odvětě, o všem rozhoduje server, starý profil bez pole začíná od nuly) a sestavení 155813 spojené kopie. Vlastní Play jsem nepustil, paměť měly zkoušky pomocných relací.
- **Neověřeno:** koruny 2 až 4 hraním, pohled hosta, skutečný telefon, uložení `kral` na testovacím účtu, analyzátor `--!strict`.
- **První další krok:** pojistky sklizně (T44) po zkoušce na telefonu, vizuální kontrola teras (T43), potom verze 20.

### 20. 12. 2026 16:05 · Claude (pomocná relace) · T43 vizuální kontrola Farmlandu s terasami, tři opravy vzhledu (skript, necommitováno)

Kopie `git archive 1b1b975`, sestavení 154426 (před) a 160125 (po `nahrady_terasy_vzhled.py`), vlastní Studio, Play s jedním klientem na PC, profil přes `ServerStorage.Test`. Pohledy kamerou od člunu, z boku, na obě stěny, schody, vrchol zepředu i zezadu, plot na hranách a okno Build shora; nový profil i profil se všemi parcelami, objevenou arénou a chovnou, šesti výběhy a třemi farmami.

- **Kontrola skriptem (před opravou):** 48 překážek, 205 kůlů provazů a cedulí, 14 kmenů, 14 květin, 3 lucerny, 69 kůlů plotu a obě ruiny proti `Obrys.vyska`. Žádná překážka ani kůl provazu nestojí přes hranu ani do 1 studu pod stěnou. Nález: dvě palmy na pláži (úhly 105 a 255) rostly kmenem skrz roh první terasy a listy ležely na její trávě (před). Ruina arény končí 0,3 studu pod první stěnou (jen plevel na kraji, na pohled bez vady).
- **Oprava 1, palmy (`Svet.luau`):** úhly 80 a 280, palmy stojí před kopcem (po). Na všech devíti ostrovech je od palmy k nejbližší mušli, hvězdici nebo kameni aspoň 1,5 studu.
- **Oprava 2, hrana shora (`Terasy.luau`):** v okně Build byla hrana jen tenká šedá linka (před). První 2 study čepice u hrany jsou světlejší (`GrassEdge`) a pod stěnou leží tmavší pruh (`WallShade`, 71 dílů, 1 stud, nekoliduje a nechytá paprsky), takže hrana je trojitý pruh (po shora, zblízka).
- **Oprava 3, zadní skála (`Terasy.luau`):** skála nad pláží za druhou terasou byla holá (před); přibylo 14 říms s mechem a keři a 7 šlahounů (`rimsyZadni`, vlastní náhoda, přední římsy se nezměnily), u bašty a mostů je volno.
- **Bez vady:** schody, lucerny u schodů, cedule parcel, provazy pod stěnou, rozcestník a cedule mostů na vrcholu, ruina chovny na první terase, výběhy a farmy na obou terasách (celek po). Plot kolem ostrova na hraně: dolní část končí pahýly ráhen u stěny, horní začíná kůlem na hraně; nechal jsem to tak.
- **Skript:** `C:\Users\malis\AppData\Local\Temp\claude\s\767700684571\scratchpad\nahrady_terasy_vzhled.py <kořen>`, 7 náhrad v `shared/Terasy.luau` a `server/Systems/Ostrovy/Svet.luau` nad 1b1b975. Konzole čistá. Scénář [[Testy]] T43.
- **Neověřeno:** host na terase cizího ostrova (T43 krok 8, čeká na 6 GB paměti), telefon, boční skála teras (římsy jsou jen na čelních a zadních plochách).
- **První další krok:** T43 krok 8 se dvěma klienty, potom přehrát skript do repa.

### 20. 12. 2026 16:15 · Claude (pomocná relace) · T44 krok 8 v Play na telefonu, dosah ikony 60 studů od postavy, skripty nad 96c190b, necommitnuto

- **Sestavení:** `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\sber\zk\builds\Element-Isles-0.32.0-20261220-160408\LocalTest.rbxl` = 96c190b + `nahrady_sber.py` (teď 20 náhrad v `Sber.luau`) + `nahrady_dvere.py`. Play na simulovaném iPhonu 16, jeden klient, vlastní Studio.
- **První pokus neprošel a proč:** klepnutí na střed mince sklidilo farmu. `Activated` na ploše nad budovou (BillboardGui) hlásí polohu uvnitř plochy: klepnutí na obrazovce (366,43) přišlo jako (36,14). Ze stejné polohy počítalo i starší přesměrování mezi sousedními farmami (`podPrstem`), na telefonu tedy nepřesměrovalo; u myši na PC jsem polohu z `Activated` neměřil. Oboje teď bere místo klepnutí z `posledniStisk` (`InputBegan`).
- **Po opravě:** mince a ikona přes sebe (středy 20 px nad sebou). Klepnutí na střed mince: zlato 1000 → 3400, farma zůstala zralá. Klepnutí 5 px od středu ikony: jídlo 0 → 25, zlato ve výběhu zůstalo 2400.
- **Dosah ikony:** `BillboardGui.MaxDistance` měří od kamery, ne od postavy (postava 41 studů, kamera 71, plocha s `MaxDistance` 60 klepnutí nedostala). Dosah proto hlídá přehled podle polohy postavy (`PLOCHA_DOSAH` = 60, čtyřikrát za sekundu) a `MaxDistance` plochy je 200. Výsledek: postava 77 studů od ikony, ikona na obrazovce, plocha vypnutá, klepnutí nesklidilo; postava 38 studů (kamera 68,5), klepnutí sklidilo (+25).
- **Konzole:** bez chyb hry. Platí pro všechny ikony s plochou pro prst (farma, hnízdo, aréna, chovna); štítek s časem a mince se nemění (mince dál 170 od kamery).
- **První další krok:** commit u Zeda; přesměrování mezi dvěma sousedními farmami (teď poprvé funkční) vyzkoušet při příštím Play se dvěma farmami vedle sebe.

### 20. 12. 2026 16:17 · Claude (pomocná relace) · T43 krok 8: host na terase cizího ostrova prošel

Sestavení 160125 (1b1b975 + `nahrady_terasy_vzhled.py`), místní server a dva klienti přes `ExecuteMultiplayerTestAsync(2, "x")`, PC, vlastní Studio. Majitel: Farmland se dvěma neuklizenými parcelami a třemi výběhy (jeden na každé terase).

- **Chůze:** host vyšel pěšky středem cesty od z = 8 až na vrchol: výška nohou 0 → 1,2 (schody) → 4,0 (první terasa) → 5,7 → 7,9 (druhá) → 11,0 (plošina rozcestí). Nikde nepropadl ani se nezasekl.
- **Stejný kopec:** host má v modelu `Terasy` stejné díly jako server (2 `GrassEdge`, 71 `WallShade`, 36 `Ledge`, 29 `Vine`, 22 `Step`).
- **Pomoc na terase:** host odklidil „Buried Crate“ na druhé terase (místní x −18, z 48, stojí ve výšce 8,0): zlato hosta 100 → 105, kus zmizel. Snímek.
- **Konzole serveru** čistá (jen známý asset 203785492). Před spuštěním bylo volných 3,95 GB při otevřeném vlastním Studiu, tedy těsně pod domluvenými 6 GB; test doběhl bez potíží.
- **Neověřeno:** telefon, host na simulovaném telefonu.
- **První další krok:** přehrát `nahrady_terasy_vzhled.py` do repa a commitnout (Zed).

### 20. 12. 2026 16:20 · Claude · kandidát verze 20: převzaté T43 a T44, hrana terasy a růst stavby na terase

- **Nezávislá kontrola zdroje** (pomocný agent, jen čtení, změny od 6565392 po 96c190b): nic kritického. Čisté: cizí ostrov nebo parcela přes síť (A), načítání profilu (B), volání odstraněných funkcí (C), odveta krále (D). Čtyři nálezy:
  1. První terasa je hluboká 23 studů a pod stěnou byl pruh 1 stud, takže půdorys 22 (aréna, výběh úrovně 2) šel jen na z = 29, kterou sudá mřížka okna Build nenabízí; půdorys 26 nikam. Ověřeno výpočtem v Edit nad `Obrys.uvnitr`: 83 poloh pro 22, žádná sudá.
  2. Server se starším kódem by z −2 udělal uklizené parcely a ostrovy tím daroval. Řeší restart všech serverů při zveřejnění (už v Mozku).
  3. `Vystavba.luau` brala zem z pivotu ostrova, na terase díly rostly ze skály.
  4. Ostrov přidaný podle hotového mostu až po načtení výběhů: jen u poškozeného pole `zony`, neopraveno.
- **Opravy (`$TEMP/ei/p86.py`):** `Obrys.presHranu` už nechce volný pruh pod stěnou, stavba se jí smí dotknout zády (půdorys 22 má 165 poloh, 40 sudých); `Vystavba.zemePod` počítá zem pod stavbou přes `Obrys.vyska` a atribut `Index` ostrova.
- **Převzato od pomocných relací:** vzhled teras (palmy mimo skálu, světlý lem `GrassEdge`, stín `WallShade`, římsy na zadní skále; T43 včetně hosta), pojistky sklizně (`Sber.luau`, 20 náhrad, dosah plochy ikony 60 studů od postavy; T44 na PC i simulovaném iPhonu 16), měkké pravidlo místa před dveřmi na terase (`Stavby.volnoPredDvermi`).
- **Play u mě** (sestavení 161444 = 96c190b + čtyři sady změn, PC, jeden klient): výběh (30,30) vylepšen na úroveň 2 (60 000 → 59 750), výběh (−30,28) odmítnut; nový výběh na (−30,50) začal růst ve výšce 7,87 nad trávou ostrova (terasa 8); model `Terasy` má 2 `GrassEdge` a 71 `WallShade`; server i klient 0 chyb a varování. Scénář [[Testy]] T46.
- **Neověřeno:** úroveň 3 na terase a přesun starého profilu pohledem, růst arény a farmy na terase (stejná funkce, zkoušen výběh), skutečný telefon.
- **První další krok:** T45 (jmenovky v záběru souboje, okna na telefonu) od pomocné relace, potom uložit verzi 20.

### 20. 12. 2026 16:45 · Claude (pomocná relace) · T45 jmenovky v záběru souboje a průchod oken na simulovaném iPhonu 16 (necommitováno)

- **Jmenovky (skript `builds/t45_nahrady.py`, `Zapas.luau`):** po dobu pohledu do arény dostane každý `BillboardGui` ve `workspace` a v `PlayerGui` kromě `Health`, `Damage` a `Float` `PlayerToHideFrom = hráč`; původní hodnota se pamatuje a po souboji vrací. Nové jmenovky hlídá `DescendantAdded`. `Enabled` se nemění, takže se to nepere se `Sber`, `Vyloha` a `Krmeni`. Je to jen na klientu, po odchodu hráče nic nezůstává.
- **Play, simulovaný iPhone 16, jeden klient (sestavení kopie 96c190b + skript + moje změny):** před soubojem 54 jmenovek, 1 schovaná (cedule vlastního ostrova); během souboje 53 z 55 schovaných, vidět jen 2 × `Health`; zkušební jmenovka přidaná uprostřed souboje se schovala; po `Continue` (výhra koruny 4, +2000 zlata, +3 gemy, `kral` 3 → 4) i po odchodu křížkem uprostřed souboje 1 schovaná jako na začátku, kamera `Custom`, FOV 70. Snímky `docs/T45-01` a `T45-02`.
- **Nálezy z průchodu oken (měřeno skriptem: skutečné px písma, plocha tlačítka včetně pruhů `Dotyk`):** písmo pod 11 px měly popisky `Gold`/`Food`/`Gems` (9,3), údaje v řádku mazlíčka v Battle (9,7), čísla v pruhu životů (8,7), v Nests název malého hnízda, čas, popis rychlosti a rada o gemech (9,0 až 10,4), v Pets `NEW!` a text v pruhu XP (9,7), v knize vzácnost, `How to get` a číslo stránky (9,7 až 10,4), v panelu výběhu text v pruhu XP (8,7) a `Max level` (10,7), v Build štítky staveb (9). Plochy 40 až 41 px: křížek oken, `Collect`, `Harbor`, tlačítka v Passes a Nests; `Upgrade in Build` v panelu výběhu 24 px. Panel výběhu vlevo zakrýval dlaždice Build a Shop, se čtyřmi mazlíčky i vpravo.
- **Opravy v mých souborech:** `Hud.luau` (`PRST` 44, písma 16 až 17, sloupec údajů v Battle širší, dlaždice se schovají pod panelem výběhu), `Mazlicci.luau`, `Kniha.luau`, `VybehPanel.luau` (písma, panel vlevo končí nad dlaždicemi, patička s `Upgrade` vysoká jako plocha pro prst), `Milnik.luau` (strop písma 17), `Texty.GEMY_RADA` zkrácená na `Gems are rare. Win trials, beat guardians and hatch new species.` **Skriptem:** `Stavba.luau` `PRST` 44 a nejmenší písmo štítků staveb 11.
- **Po opravách (Play na telefonu):** HUD, Battle, Pets, kniha, Nests, Shop, Passes, Farm a panel výběhu bez textu mimo rámeček, nejmenší písmo 11 px, žádná plocha pod 44 px; dlaždice se pod panelem se čtyřmi mazlíčky schovaly a po zavření vrátily; `Upgrade in Build` 113 × 44 px. Build: štítky 11 px, tlačítka u náhledu 48 px, karta pod půdorysem; na vrcholu kopce kamera 65 proti 54 dole (první průchod, sestavení 160232). PC (1894 × 742): HUD, Nests, Battle a Pets bez textu mimo rámeček. Server i klient bez chyb, jen známé varování k assetu 203785492. Snímky `docs/T45-03` až `T45-17`, scénář [[Testy]] T45.
- **Poznámka k měření:** štítky s `Obrazky.limit` (`TextScaled`) mají strop ve skutečných px a s měřítkem okna se nezmenšují; jejich stropy jsem proto nechal na původních hodnotách. Menší než 11 px vycházejí jen štítky s pevným `TextSize` pod 16 v oknech a pod 17 v HUDu a panelu výběhu.
- **Neověřeno v Play:** poslední úprava po průchodu na telefonu (stropy šesti škálovaných štítků zpět na původní hodnoty, pruh času malého hnízda 18 a pruh XP v panelu 20 bodů na výšku) prošla jen syntaxí (95 zdrojů přes `loadstring`) a pohledem na PC bez panelu výběhu; panel vlevo se dvěma mazlíčky po zvýšení patičky je jen výpočet (horní okraj 120 px, dolní 273, dlaždice od 277); skutečný telefon; druhý hráč při souboji.
- **Známé meze:** řádky nabídky Build 42 px na výšku, štítky staveb při pohledu na celý ostrov 36 až 44 px ([[Testy]] T45).
- **První další krok:** Zed použije `py -3 -I builds/t45_nahrady.py .` (4 náhrady v `Zapas.luau` a `Stavba.luau`), commitne a vezme do verze 20.

### 20. 12. 2026 16:50 · Claude · T45 převzato a commitnuto (jmenovky při souboji, okna na telefonu)

- **Commit:** práce pomocné relace: `builds/t45_nahrady.py` (4 náhrady v `Zapas.luau` a `Stavba.luau`) a její úpravy v `Hud`, `Mazlicci`, `Kniha`, `VybehPanel`, `Milnik`, `Texty` (písmo aspoň 11 px, plochy aspoň 44 px, panel výběhu nezakrývá dlaždice).
- **Ověření:** Play pomocné relace na simulovaném iPhonu 16 a PC (její záznam 16:45, T45). U mě kontrola zdroje změny v `Zapas.luau` (schování přes `PlayerToHideFrom`, původní hodnota se vrací, jen klient) a sestavení 164328 pracovního stromu. Vlastní Play jsem nepustil, paměť měly zkoušky T46 a T47.
- **Neověřeno:** poslední úprava stropů šesti štítků a výšky panelu výběhu v Play, skutečný telefon, pohled druhého hráče při souboji.
- **První další krok:** T46 a T47 od pomocných relací, potom verze 20 s krátkým Play celku (souboj, panel výběhu, terasy).

### 20. 12. 2026 17:00 · Claude (pomocná relace) · T47 průchod nového hráče od vejce po Blossom (jen nálezy, bez změn kódu)

- **Jak:** Play ve vlastním Studiu, sestavení 162022 z commitu 71d389d, jeden klient, PC (okno 1494×742), nový profil. Prošel jsem [[Testy]] T47 kroky 1 až 12 vlastním ovládáním (chůze, E, myš). **Zkratky přes testovací hák:** +600 zlata po druhé setbě (před vylepšením farmy na úroveň 2), +300 zlata před třetím dílem mostu, pětkrát okamžité dozrání plodiny (jedny Berries, čtyři Melony). Křížení (58 s) a líhnutí jsem nečekal zkratkou.
- **Co sedí:** rada nahoře vedla ke každému dalšímu kroku od vejce po zaplacení mostu a žádný text v radě, milníku ani v oknech nepřetekl. Milník šel 1/8 až 7/8, po osmé parcele „Bridge to Blossom 0/3 → 2/3“ a po dostavbě „Bridge to Frost 0/4“. Sběr ikonami, mince nad výběhem, výloha, okna Farm, Pets, Breed, Battle a Nests fungovaly. Schody na terasy a most z vrcholu jsou průchozí. Konzole bez chyb hry (třikrát „rbxassetid://203785492 … Asset type does not match“, id ve zdroji hry není).
- **Nálezy** (soubory mimo můj seznam, proto jen popis; snímky `docs/T47-…`):
  1. **Rozcestí na vrcholu, `Uklid.luau` `cedule` a `Texty.KOUPIT_USEK`:** výzva říká jen „Build bridge part · 300 gold“ bez jména ostrova, cedule stojí 10,8 studu od sebe a dosah výzvy je 12. Po prvním dílu na Blossom je na rozcestí v dosahu už jen výzva Frostu, takže E tam zaplatí druhý most. Nápisy obou cedulí se při příchodu překrývají (`T47-08`, `T47-09`). Návrh: do `ObjectText` jméno ostrova („Frost · 300 gold“), dosah 8 a nápisy výš nad sebou nebo užší.
  2. **Rada `RADA_PRISTAV` („Nice win! Sail to the Harbor…“), `Hud.luau` kolem 3148:** objeví se až po startu křížení, dlouho po výhře, a vrací se pokaždé, když hráč nemá na další díl mostu (`T47-07`, `T47-09`). Návrh: bez „Nice win!“, a když je rozestavěný most, raději „Collect gold for the next bridge part (150 gold)“.
  3. **`Texty.radaMost…` (řádky 77 a 83):** „signpost at the far end of Farmland“, rozcestník teď stojí na vrcholu kopce. Návrh: „at the top of the hill“.
  4. **`RADA_ZASAD` a `RADA_LIHNE_SE`:** „plant Berries“ i s odemčeným melounem a „Tap the seed bag above your farm“ i na Blossomu, 150 studů od farmy (`T47-11`). Návrh: „Open Farm and plant food“ mimo dosah ikony.
  5. **Po příchodu na Blossom** milník hned ukáže „Bridge to Frost 0/4“ a rada mluví o jídle (`T47-10`, `T47-11`). Nic neřekne, k čemu Blossom je. Návrh: jedna rada po průletu („Blossom is yours. Clear it and build more habitats here!“).
  6. **Scéna líhnutí (`Lihnuti.luau`/`Sceny.luau`):** uprostřed letu zabírá střecha věže pravou polovinu obrazu a výběh je za ní (`T47-03`), stejně při třetím líhnutí do téhož výběhu u cesty (druhé, do vodního výběhu, jsem v letu nezachytil). Návrh: kameru vést o 10 studů výš nebo ze strany od cesty.
  7. **Kamera v bráně věže:** při průchodu věží je obraz plný stěn (`T47-01`); hned za věží zakryje pravou čtvrtinu obrazu koruna stromu u startovní parcely (`T47-02`). Návrh: stromu u cesty zmenšit korunu nebo ho posunout o 6 studů, v bráně nechat kameru přiblížit (díly věže `CanQuery` pro kameru).
  8. **Přehled v Build a při volbě výběhu (`client/Stavba.luau`):** vrchol s rozcestím a horní okraj druhé terasy jsou nahoře uříznuté (`T47-04`). Návrh: střed záběru posunout o 12 studů k vrcholu nebo oddálit.
  9. **Štítky hnízd na skalkách (`Skalky.luau`, `MaxDistance` 260):** „Air Egg Nest / Swim over…“ se kreslí přes počítadlo zlata a je vidět i v záběru souboje (`T47-05`, `T47-03` vlevo nahoře). Malé nápisy zamčených parcel zajíždějí pod pruh rady. Návrh: při souboji a scénách schovat (jako jmenovky v T45), jinak `MaxDistance` 140.
  10. **Objev arény a chovny:** stavba vyroste pod hráčem, který uklízel poslední kus, a zvedne ho na zeď (`T47-06`); na zarostlou ruinu chovny se dá vylézt. Návrh: při objevu hráče odsunout před dveře.
- **Neověřeno:** vzhled výchozí výzvy E na obrazovce (nástroj pro snímky ji nezachytí; `TextFits` u „Build bridge part“ hlásí false), telefon, druhý hráč, přístav, Frost, stavba na Blossomu.
- **První další krok:** Zed rozdělí nálezy (1 až 5 relace s `Hud`/`Texty`, 6 až 10 podle vlastníka souboru); bod 1 mohu připravit jako skript náhrad v `Uklid.luau`, když mi soubor přidělí.

### 20. 12. 2026 17:02 · Claude (pomocná relace) · T46 stavby u stěny terasy: kontrola v Play a čtyři opravy vzhledu (skript, necommitováno)

Zadání od Zeda nad commitem 71d389d. Play s jedním klientem na PC ve vlastním Studiu: sestavení 162042 (71d389d, „před“), 163204 a 170009 (71d389d + `nahrady_t46.py`, „po“). Skript: `C:\Users\malis\AppData\Local\Temp\claude\s\767700684571\scratchpad\nahrady_t46.py <kořen>`, 14 náhrad v `shared/Terasy.luau`, `shared/Ploty.luau` a `client/Stavba.luau`. Zdroj v repu jsem neměnil.

- **Starý profil s úrovní 3 na terase (T46 krok 6):** výběhy úrovně 3 na (30,29) a (−30,50) se po načtení přesunuly na (30,5) a (−30,5), tedy rovně dolů na rovinu zády ke stěně první terasy. Vypadá to rozumně, mazlíčci zůstali (snímek).
- **Růst staveb (kroky 4 a 5), měřeno po snímcích:** farma na první terase (50,30) roste od výšky 3,97 (zem 4) po 7,7, prach ve výšce 4,4. Výběh na druhé terase (−30,50) od 7,98 po 11,0, prach 8,4. Přesunutá aréna na první terase dosedá shora na 4,00, prach 4,4. Výběh dole na rovině (−26,−22) od −0,02 po 3,0, prach 0,4.
- **Nález 1, římsy v plotu:** u výběhu úrovně 2 na (30,30) procházela římsa s mechem horním ráhnem plotu a na ráhně seděl květ (před); u arény ležela římsa na zadní zdi (před). **Oprava:** římsy, keříky a šlahouny přední stěny leží nejméně 2,9 studu nad zemí pod stěnou (kůl plotu má 2,8), tedy v pásu těsně pod hranou; pořadí náhodných čísel se nemění, rozmístění podél stěny zůstalo. Po opravě sken průniků: žádná ozdoba stěny se nedotýká dílů výběhu ani farmy; u arény zbylo 5 dotyků s horní řadou zdi a pilířem, na pohled římsa nad zdí (po, celek). Stín pod stěnou (`WallShade`) stavba zakryje, neprobleskuje.
- **Okno Build u stěny (krok 8):** aréna na (−30,29) a (−30,30) zelená ve všech čtyřech otočeních, štítek `Move here`; na (−30,31) červená, `Too close to the cliff. Build on one level.`, potvrzení šedé (snímek). Server stejně: 8 žádostí `Presunout` na z 29 a 30 přijal, 4 na z 31 odmítl; výběh úrovně 2 na (30,29) a (30,30) přijal, (30,31) odmítl. Šipka dveří: do strany bílá, do stěny a přes hranu oranžová.
- **Nález 2, šipka dveří ve skále:** když dveře arény míří do stěny, ležela oranžová šipka uvnitř skály a nebyla vidět (před). **Oprava v `ukazatDucha`:** šipka se zvedne na zem, která před dveřmi opravdu je (měřeno: výška 8,3 místo 4,3; do strany a přes hranu beze změny 4,3) (po).
- **Nález 3, boční skála:** boky teras nad pláží byly holé (před). Nová `rimsyBocni` a zadní čela první terasy: 16 říms navíc (52 místo 36), šlahounů 34 místo 29 (po).
- **Nález 4, plot u stěny:** mezi kůlem a stěnou terasy vedla krátká ráhna zapíchnutá do skály (před). **Oprava v `Ploty.cara`:** dole plot končí kůlem půl studu před stěnou; stojí-li tam kůl blíž než 1,2 studu, zůstane jen on a ráhna se vynechají, neviditelná zábrana vede dál až ke stěně (po). Na Farmlandu platí u všech čtyř přechodů druhý případ. Větev s novým kůlem jsem ověřil jen v Edit režimu voláním `Ploty.cara` přes hranu oběma směry a přes obě hrany najednou (kůl 17,0 až 18,0, ráhna končí na 17,5).
- **Konzole** serveru i klienta bez chyb hry (jen známý asset 203785492).
- **Neřešeno, k rozhodnutí Zeda:** aréna jde postavit dveřmi do stěny (server to přijme, šipka je oranžová). Dveře a výzva pak leží ve skále. Pravidlo stavby jsem podle zadání neměnil.
- **Neověřeno:** telefon a dotyk, host u stavby zády ke stěně, typová kontrola `--!strict` (jen běh v Play bez chyb), chovna a farma s domkem přímo u stěny.
- **První další krok:** přehrát `nahrady_t46.py` nad 71d389d a commitnout (Zed); rozhodnout o dveřích do stěny.

### 20. 12. 2026 17:05 · Claude · T46 převzato a commitnuto, T47 rozděleno k opravám

- **Commit:** skript pomocné relace `nahrady_t46.py` (14 náhrad): římsy přední stěny nejméně 2,9 studu nad zemí (nelezou do plotu výběhu u stěny), římsy na boční skále, plot končí u stěny kůlem, šipka dveří v Build se zvedne na zem před dveřmi. S tím zápisy T46 a T47 a snímky.
- **Ověření:** Play pomocné relace na PC (záznam 17:02); u mě jen sestavení 170332 (HEAD 047091a + tři soubory). Vlastní Play jsem nepustil, paměť měly zkoušky.
- **T47 (průchod nového hráče, záznam 17:00):** prošel celý, 10 nálezů. Nálezy 1, 6, 7, 9, 10 opravuje třetí relace (`Uklid`, `Mosty`, `Lihnuti`, `Sceny`, `Svet`, `Objev`, `Skalky`), nálezy 2, 3, 4, 5, 8 druhá (`Hud`, `Texty`, `Stavba`).
- **Rozhodnuto:** aréna a chovna nepůjdou postavit dveřmi do skalní stěny ani nad sráz (tvrdé pravidlo v `Stavby.lze`), zadáno relaci s terasami.
- **První další krok:** převzít opravy T47 a pravidlo dveří, Play celku u mě, uložit verzi 20.

### 20. 12. 2026 17:15 · Claude · Play celku na commitu fb087df (souboj se schovanými jmenovkami)

- **Jak:** moje Studio, sestavení 170332 (zdroj = fb087df), PC, jeden klient, zkušební profil s `patro = 12`, čtyřmi kříženci úrovně 10 a výběhem úrovně 2 na (30,30).
- **Výsledek:** okno Battle ukázalo pruh příběhu a `The Ember King · The Old Tower`; po Fight je záběr arény bez jmenovek světa i bez štítku milníku (před soubojem 42 jmenovek, 1 schovaná; po odchodu křížkem po jednom tahu zase 42 a 1), kamera zpět `Custom`, zorné pole 70. Server 0 chyb a varování, klient 0 chyb hry.
- **Viděno:** rada stále říká `signpost at the far end of Farmland` (nález 3 z T47, opravuje druhá relace).
- **Neověřeno:** výhra nad králem a odveta v tomto sestavení (zkoušela pomocná relace v T42 a T45), telefon.
- **První další krok:** opravy T47 (T48) a pravidlo dveří od pomocných relací, potom verze 20.

### 20. 12. 2026 17:35 · Claude (pomocná relace) · T48: opravy nálezů 1, 6, 7, 9 a 10 z T47 jako skript, Play na PC, necommitnuto

- **Co hráč uvidí:** na rozcestí stojí cedule obou mostů u krajů plošiny, nápisy se nepřekrývají a výzva říká ostrov a cenu (`Blossom · 100 gold`). Po zaplacení dílu jednoho mostu už E na místě nezaplatí druhý most. Při líhnutí kamera vyletí nad věž za mládětem a dopad do výběhu nic nezakrývá. Za věží nezakrývá čtvrtinu obrazu zelený pruh. Nápisy hnízd na skalkách jsou vidět jen z pruhu u břehu, nápisy zamčených parcel jen zblízka. Po objevu arény nebo chovny stojí postava na zemi před dveřmi.
- **Skript:** `C:\Users\malis\AppData\Local\Temp\claude\s\393865260741\scratchpad\t48\skripty\nahrady_t48.py <kořen>`, 16 náhrad v 7 souborech, sedí na 561351b (každá náhrada právě jednou). `shared/Mosty.luau` (cedule prvního dílu na −4,4 napříč a 1,6 před ústím, ploška blíž k ceduli, nové `Mosty.DOSAH = 8` a `Mosty.dosah(usek)`), `shared/Texty.luau` (jen nová funkce `usekVyzva`), `server/Systems/Uklid.luau` (cedule mostu s vlastním textem výzvy, dosahem a užším nápisem 11 × 2,5; nápis zamčených míst `MaxDistance` 55 → 44), `server/Systems/Skalky.luau` (nápis hnízda 260 → 110), `client/Controllers/Lihnuti.luau` (za letu se kamera přesune nad věž směrem k výběhu, k dalekému výběhu letí za mládětem a zastaví 38 studů před ním), `client/Controllers/Objev.luau` (klient postaví vlastní postavu před dveře, když stojí v půdorysu rostoucí stavby), `shared/Hrad.luau` (porost zadní stěny věže přesunutý k rohům).
- **Nález 7 nebyl strom.** Zelený pruh ze snímku `T47-02` je mech na zadní stěně věže (díl `Ivy` na x −1,5, z 4,36, výška 11,9 až 15,1 nad zemí). Kamera se hned za věží opře o tuhle stěnu (místní z −40,8, výška 13 až 16) a díl s `CanQuery = false` jí leží 0,1 studu před objektivem. Stromy ostrova stojí nejblíž 42 studů od cesty (výpis kmenů v Play). Proto jsem nepřesouval strom ve `Svet.luau`, ale tři díly porostu zadní stěny k rohům (|x| ≥ 3,45, cesta je široká 6). Bránu věže jsem neměnil. `Hrad.luau` nebyl v zadání, změna je ve skriptu jako samostatný blok.
- **Dosah na rozcestí (výpočet a Play):** cedule stojí na (∓6,22; 68,0), 12,45 studu od sebe; `Mosty.dosah` prvního dílu = 12,45 / 2 − 0,3 = 5,92, další díly mají 8. Uprostřed plošiny (0; 67,2) je to k oběma cedulím 6,29, tedy mimo dosah. Z plošky Blossomu (−3,1; 69,8) je cedule Blossomu 3,63 a cedule Frostu 9,51 daleko.
- **Play, moje Studio, PC 1494×742, jeden klient, zkušební profil** (sestavení 170710 = fb087df + první verze skriptu, potom 171956 = 561351b + konečný skript; mezi nimi se změnil jen dosah nápisu hnízd 90 → 110, let kamery k dalekému výběhu a porost věže):
  - Rozcestí: výzvy `Build bridge part` / `Blossom · 100 gold` a `Frost · 300 gold`, nápisy vedle sebe (`T47-17`, `T47-18`). E na plošce Blossomu: `mosty[1]` −1 → 0, zlato 5000 → 4900. Druhé E na stejném místě: beze změny, v dosahu žádná výzva (další cedule Blossomu 21,4 daleko s dosahem 8). E na plošce Frostu: `mosty[4]` → 0, zlato 4600.
  - Líhnutí se scénou zpomalenou na 0,25 a zastavenou v letu a po dopadu: výběh za věží (−14, −27) celý v záběru, vidět jen žerď vlajky věže z boku (`T47-23`); výběh na horní terase (30, 50), kamera při dopadu na (18,8; 8,5) ve výšce 32 (`T47-24`); výběh na Blossomu, kamera doletí nad Blossom (`T47-25`). Jednou v plné rychlosti: po scéně kamera `Custom`, zorné pole 70, 33 studů od postavy.
  - Za věží: postava na cestě (0; −14,5) a u kraje (−2,3; −15,1), kamera na stejném místě jako v `T47-14`, obraz čistý (`T47-22`).
  - Nápisy: ze středu Farmlandu žádný nápis hnízda (nejbližší skalka 95 studů od kamery, `T47-19`); z východního břehu tři nápisy nad skalkami 92, 99 a 110 studů od kamery (`T47-20`). Zamčené parcely: z cesty u věže svítí jen `Land for sale · 50 gold`, šest zamčených nápisů a dva zamčené díly mostu jsou schované (`T47-21`).
  - Objev: postava v půdorysu ruiny arény (25,6; 8,4) po úklidu posledního kusu stojí na (15,0; 6,0) na zemi před dveřmi (`T47-15`); v půdorysu chovny na první terase (−27; 31) → (−15; 30) ve výšce terasy, stav `Running` (`T47-16`); postava mimo půdorys (−14,5; 34) zůstala na místě.
  - Konzole bez chyb hry (jen známé `rbxassetid://203785492`).
- **Viděno a neměněno:** při letu na Blossom je asi uprostřed letu krátce v záběru jen obloha s mládětem (oblouk letu je vysoký); dopad je v pořádku. Nástroj `execute_luau` po svém běhu vrací typ kamery na hodnotu z jeho začátku, takže konec scény je potřeba měřit zvlášť (tak jsem ho měřil).
- **Neověřeno:** vzhled výchozí výzvy E (snímek z MCP ji neukazuje, četl jsem `ActionText`, `ObjectText` a dosah), dotyk a telefon, pohled hosta (hosta při objevu posouvá stejný kód, zkoušel jsem jen majitele), líhnutí do výběhu na Frostu, analyzátor `--!strict`. Nálezy 2, 3, 4, 5 a 8 má druhá relace.
- **První další krok:** vedoucí relace použije skript, sestaví a commitne; potom krátký Play celku s jedním líhnutím a průchodem přes rozcestí před verzí 20.

### 20. 12. 2026 17:40 · Claude · T48 převzato a commitnuto (opravy nálezů 1, 6, 7, 9, 10 z průchodu nového hráče)

- **Commit:** skript pomocné relace `nahrady_t48.py` (16 náhrad v 7 souborech) přehraný na čistou kopii HEAD 561351b: cedule mostů na rozcestí dál od sebe s výzvou `Blossom · 100 gold` a dosahem podle `Mosty.dosah`, záběr líhnutí nad věží směrem k výběhu, mech zadní stěny věže mimo objektiv kamery (`Hrad.luau`), nápisy hnízd na skalkách do 110 studů, zamčené parcely do 44, postava po objevu arény na zemi před dveřmi.
- **Ověření:** Play pomocné relace na PC (záznam 17:35, T47 kroky 13 až 18); u mě sestavení 172559 čisté kopie. Vlastní Play nepuštěn, Studio má fronta pomocných relací.
- **Neověřeno:** telefon, host, Frost.
- **První další krok:** pravidlo dveří arény (relace s terasami je na řadě v Play), rady a nabídka Build (druhá relace), potom Play celku a verze 20.

### 20. 12. 2026 17:33 · Claude (pomocná relace) · T46: dveře arény a chovny nesmí mířit do stěny terasy ani nad sráz, skript, Play na PC, necommitnuto

- **Jak chybu vyvolat (před opravou):** aréna na první terase na (−30,30), v Build otočit dveřmi ke stěně druhé terasy a potvrdit. Server přesun přijal, dveře i výzva skončily ve skále.
- **Oprava:** skript `nahrady_dvere.py` v pracovní složce pomocné relace, 19 náhrad ve 4 souborech; sedí na fb087df i na b115a8f (tam sestavení 173244). `shared/Stavby.luau`: `Stavby.dvereNaRovine` (pět bodů čtverce před dveřmi musí mít výšku stavby, rozdíl do 1 studu kvůli schodům v cestě), desátý parametr `otoceni` u `Stavby.lze` s důvodem `dvere` jen pro arénu a chovnu (bez otočení se dveře nehlídají, takže ostatní volání fungují jako dřív), `poTerasach` uloženou stavbu nejdřív otočí (k cestě, od cesty, pak jinam; přednost má otočení s volnem před dveřmi) a posune ji, až když nevyhoví žádné, `mistoBudovy` dá darované stavbě na terase otočení k cestě, `mistoRuiny` a `ruinaPlati` hlídají otočení ruiny. `server/Systems/Budovy.luau`: `Postavit` a `Presunout` předávají otočení (při přesunu bez otočení to uložené). `client/Stavba.luau`: náhled i hledání místa předávají otočení, text `Texty.NEJDE_DVERE` = `The door would face the cliff. Rotate it.` Měkké `volnoPredDvermi` zůstalo pro šipku a pro výběr místa.
- **Ověření v Play (moje Studio, sestavení 170939 = fb087df + skript, PC, jeden klient, zkušební profil):**
  - Server, žádosti `Presunout` z klienta, pokaždé z výchozího místa: aréna na (−30,29) a (−30,30) a chovna na (30,29) až (30,31) přijaty jen s dveřmi k cestě a od cesty (r 1 a 3), odmítnuty s dveřmi nad sráz a do stěny (r 0 a 2); dole na z 6 a 7 odmítnuto jen r 2; aréna na z 31 odmítnuta vždy (přes hranu, jako dřív).
  - Okno Build, přesun arény: na (−30,30) a (−30,29) zelená a `Move here` pro r 1 a 3, červená, `The door would face the cliff. Rotate it.` a šedé potvrzení pro r 0 a 2 (`T46-13`, `T46-14`); na (−30,5) červená jen pro r 2. Potvrzení zeleného náhledu arénu přesunulo (`1:-30:5:3`). Shoda se serverem ve všech zkoušených případech.
  - Starý profil: aréna (−30,30) `r = 2` a chovna (30,30) bez `r` → po načtení na stejných místech s `r = 3` a `r = 1`, `ArenaDoor` a `DenDoor` ve výšce terasy a mimo díly skály (`T46-15`). Aréna dole (30,6) `r = 2` → `r = 1`. Vyhovující stavba beze změny.
  - Dar starému profilu: na celém ostrově aréna (−21,0) a chovna (20,0) bez `r` jako dřív; když je dole volný jen start, aréna (−21,29) s `r = 3`.
  - Nový hráč: ruiny na (29,6) `r = 1` a (−28,30) `r = 3` beze změny.
  - Konzole bez chyb hry (jen známé `rbxassetid://203785492`).
- **Zjištěno:** na horní terasu se aréna ani chovna nevejde v žádné poloze (`Stavby.lze` tam vrací břeh), zkouška „na horní terase“ proto odpadá. Dveřmi ke stěně smí aréna dole stát až od z 0 (čtverec před dveřmi nesmí sahat na hranu).
- **Blossom a Frost:** jen rychlý pohled ze šesti záběrů (celek, příchod z mostu, dominanta Blossomu): mosty dosedají na ostrov, zábradlí navazuje na plot, cesta, překážky a dominanty stojí na svých místech, nic rozbitého jsem neviděl. Podrobné síto zblízka (cedule mostu, plot u stromů, překážky jednotlivě) neproběhlo, Studio jsem pustil další relaci ve frontě.
- **Neověřeno:** kontrola typů `--!strict` (jen čistý běh), stavba ze zásoby (`Postavit` arény u profilu s `arenaZdarma`) v okně Build, přesun, když na místě nevyhoví žádné otočení (taková poloha na dnešním Farmlandu není), telefon a dotyk, pohled hosta. Rada v `Hud.luau` (`hledatMisto`) otočení nepředává; na rovině dole vždy nějaké vyhoví, takže radu to nemění.
- **První další krok:** vedoucí relace přehraje skript na HEAD, sestaví a commitne; potom podrobné síto Blossomu a Frostu, až bude Studio ve frontě volné.

### 20. 12. 2026 17:45 · Claude · pravidlo dveří arény a chovny převzato a commitnuto

- **Commit:** skript pomocné relace `nahrady_dvere.py` (19 náhrad ve 4 souborech) přehraný na čistou kopii HEAD b115a8f: `Stavby.dvereNaRovine`, desátý parametr `otoceni` u `Stavby.lze`, důvod `dvere` jen pro arénu a chovnu, text `The door would face the cliff. Rotate it.`, uložená stavba dveřmi do stěny se při načtení otočí.
- **Ověření:** Play pomocné relace na PC (záznam 17:33, T46 kroky 8 až 12); u mě sestavení čisté kopie. Vlastní Play nepuštěn, Studio má fronta.
- **Zjištění pomocné relace:** na horní terasu se aréna ani chovna nevejde vůbec.
- **Neověřeno:** stavba ze zásoby v okně Build, telefon, host.

### 20. 12. 2026 17:50 · Claude (pomocná relace) · T45 doověření, nabídka Build na 44 px, nálezy T47 č. 2, 3, 4, 5 a 8

- **Co se změnilo:** moje soubory `Hud.luau`, `Texty.luau`, `VybehPanel.luau`, `Milnik.luau` a skript `builds/t45b_build_menu.py` (14 náhrad ve `src/client/Stavba.luau`; použití `py -3 -I builds/t45b_build_menu.py <kořen repa>`, na 887fbba sedí). Necommitováno.
  - **Nabídka Build:** řádky mají na zmenšené obrazovce 44 px (strop `NEJVYSSI_RADEK` 72, nabídka se o rozdíl roztáhne dolů), písmo tlačítek 17 bodů, karta stavby a dvouřádková rada 16 bodů.
  - **Nález 8:** přehled Farmlandu v Build počítá `zaberFarmlandu` z tvaru ostrova a výšky nabídky: rozcestník na vrcholu leží těsně pod horním okrajem, přední okraj trávy těsně nad nabídkou. Kamera stoupla z 190 na 202 studů na PC a na 236 na iPhonu 16. Blossom a Frost mají záběr jako dřív.
  - **Nález 2:** při rozestavěném mostě bez zlata rada řekne, kolik chybí („needs 130 more gold“), nebo pošle vybrat zlato z pokladen. Pozvánka do přístavu je bez „Nice win!“ a ukáže se jednou za relaci (30 s na obrazovce, nebo dokud hráč nevypluje).
  - **Nález 3:** rady k mostu míří na vrchol kopce a na ceduli se jménem ostrova („pay at the Blossom sign“), i `radaMostTady`.
  - **Nález 4:** rada k setbě jmenuje nejlepší plodinu, kterou hráč může hned zasadit (volné pole, úroveň farmy, zlato). Když stojí na jiném svém ostrově než farma, říká „Your farm is on Farmland: walk back or open Farm and plant Melon!“. Variantu „postav farmu tady“ jsem nepřidal: stojí zlato, které rada o kus výš radí šetřit na most.
  - **Nález 5:** po odemčení ostrova rada pošle přes most, po příchodu 20 s říká, k čemu ostrov je. Štítek milníku s dalším mostem do té doby čeká (nejdéle 120 s od odemčení). Platí pro ostrov, na kterém hráč ještě nic nepostavil; počítadla jsou jen v relaci, v profilu nic nepřibylo.
  - **Panel výběhu vlevo:** končí těsně nad dlaždicemi a `Collect` s příjmem, které zakryje, se schovají.
  - **Nejmenší telefon:** popisky počítadel 18 bodů, štítek milníku širší (216) s vyšším řádkem.
- **Jak ověřeno:** Play ve vlastním Studiu, jeden klient, zkušební profil přes `ServerStorage.Test`, sestavení z b115a8f + skript + moje změny (kontrola syntaxe 95 zdrojů bez chyb). Poslední tři úpravy (strop 72, písmo 17, šířka štítku 216, popisky 18) jsem do běžícího místa vložil přepsáním zdroje v Edit, stejné řetězce jsou v souborech.
  - **iPhone 16 (simulátor):** doověření z 16:45 prošlo: šest škálovaných štítků má aspoň 11 px a vejde se, pruh času malého hnízda 11,1 px, pruh XP 11,3 px; panel se čtyřmi mazlíčky schová dlaždice a vrátí je po křížku, po odchodu (zavřel se na 66 studech), po okně Battle z výzvy u arény a po souboji. Nabídka Build: řádky 44,3 px v přehledu, na kartě i u zamčeného ostrova, písmo od 12 px, vrchol na y 9 z 391, předek trávy 242, nabídka od 257. Rady: „needs 130 more gold“, „Walk across it to Blossom“, rada o Blossomu se štítkem schovaným a po ní „Bridge to Frost 0/4“, setba Melon doma, Berries se 30 zlata a věta o farmě na Farmlandu z Blossomu, pozvánka do přístavu zmizela a nevrátila se. Levý panel: `Collect` schovaný, po zavření zpět.
  - **`iphone_7` (667×375, velikost iPhonu SE 2 a 3; iPhone SE v simulátoru není):** nabídka Build se vejde (241 až 361 z 374), řádky 44,5 px, písmo od 11,5 px, karta i zamčený ostrov; HUD po úpravě bez písma pod 11 px, štítek milníku 11 px a rady se nedotýká.
  - **`samsung_galaxy_a06` (výška 338):** nabídka Build 230 až 346 z 359, řádky 44,1 px, písmo 11 px; popisky počítadel, štítek milníku a texty karty stavby 10 px (známá mez v T45).
  - **PC (1894×742):** přehled s celým Farmlandem i vrcholem, nabídka 156 bodů jako dřív, karta se čtyřmi mazlíčky bez textu mimo rámeček, rada nahoře se vejde.
  - Konzole bez chyb hry (jen známé „rbxassetid://203785492“). Snímky `docs/T45b-01` až `T45b-10`.
- **Vedlejší účinek:** štítky staveb mají v přehledu na telefonu plochu pro prst 27 až 44 px (dřív 36 až 44), protože ostrov je kvůli celému kopci menší.
- **Neověřeno:** poslední tři úpravy na iPhonu 16 a PC (jen `iphone_7` a A06); rady při skutečném zaplacení posledního dílu mostu a průletu (odemčení jsem vyvolal přepnutím zkušebního profilu, Blossom byl bez překážek); druhý farmový ostrov; přehled Build při volbě výběhu pro vejce; skutečný telefon; sestavení nad 887fbba prošlo jen jako build, Play běžel nad b115a8f.
- **První další krok:** Zed přehraje skript a commitne; při příštím průchodu T47 projít nové rady skutečným zaplacením mostu.

### 20. 12. 2026 17:55 · Claude · rady z T47 a nabídka Build na telefonu převzaty a commitnuty

- **Commit:** práce pomocné relace: `builds/t45b_build_menu.py` (14 náhrad ve `Stavba.luau`: řádky nabídky Build 44 px, přehled s celým kopcem) a její úpravy v `Hud`, `Texty`, `VybehPanel`, `Milnik` (nálezy T47 č. 2, 3, 4, 5, 8: rada k rozestavěnému mostu s chybějícím zlatem, vrchol kopce a cedule se jménem ostrova, nejlepší plodina v radě k setbě, rada po příchodu na nový ostrov).
- **Ověření:** Play pomocné relace na simulovaném iPhonu 16, `iphone_7`, Galaxy A06 a PC nad b115a8f (záznam 17:50); u mě sestavení pracovního stromu nad 887fbba. Vlastní Play celku přijde při ukládání verze 20.
- **Rozhodnuto:** variantu rady „postav farmu tady“ nepřidávat (stála by zlato, které jiná rada radí šetřit na most). Menší přehled Build na telefonu kvůli celému kopci nechávám.
- **Neověřeno:** rady při skutečném zaplacení posledního dílu mostu a průletu, skutečný telefon.

### 20. 12. 2026 18:05 · Claude · verze místa 20 uložená v cloudu (nezveřejněná), práce pro dnešek ukončena

- **Co je v ní:** commit 200127c: vše z verze 19 a navíc odveta krále o pět korun (T42), vzhled teras a stavba zády u stěny (T43, T46), pojistky sklizně (T44), jmenovky schované při souboji a okna pro telefon (T45), opravy z průchodu nového hráče (T47, T48), pravidlo dveří arény a chovny.
- **Postup:** Rojo z `git archive HEAD`; ve Studiu 95 skriptů a 1 420 422 bajtů jako v commitu. Krátký Play na profilu autora: profil beze ztrát (23 159 zlata, 3 mazlíčci, výběhy, aréna, chovna na místě), server 0 chyb, po Stop zámek puštěný. `save_place` vrátil verzi 20.
- **Při zveřejnění:** restartovat všechny servery.
- **Autor ukončil práci (došly kredity):** pomocné relace zastaveny. Průchod druhé poloviny hry (T49) a vizuální kontrola Blossomu a Frostu (T50) nezačaly nebo zůstaly nedokončené a nejsou v repu.


### 22. 12. 2026 13:50 · Codex · Blackwake Run v Element Isles v20

- **Návaznost** · Po uložení rozpracované v20 vznikla [záloha](../builds/Element-Isles-v20-parkour-backup.rbxl) s otiskem SHA-256 `ED82D26CCB158E041C5575AC3D3AD9319FFA0F8F615F073842059C3D1051AA5C`. Zachovala skrytý panel Pisen, vypnutou obsluhu písně, plachty i nedokončený modul. Změny pokračují v `src/` přes Rojo. Původní soubor i cloud zůstaly beze změny.
- **Výsledek** · [Element Isles v20 pro místní Play](../builds/Element-Isles-v20-Pirate-Run.rbxl) otevři přes Harbor. Kapitán s pohyblivýma očima, hákem, papouškem a okousanou nohou sleduje hráče od mola. Voda během pokusu spustí honičku, chycení zakončí záběr zblízka, smrt a nový pokus. Server vyžaduje všech 18 bodů a 0,65 s u vejce. Do volného hnízda přijde jedno vzácné vejce Magmaw a v Sails se odemkne vybraný nebo další chybějící vzor. Náhledy obou póz v [[Testy#T51 Blackwake Run|T51]] vznikly z poloh 239 dílů modelu v Blenderu.
- **Zdroj a sestavení** · SHA-256 místní hry je `8F758EFD53FA25F109DAEA3227DA58AA4D947EF451757CA1DBF29C4EE25EA930`. Z binárních souborů jsem porovnal obsahy skriptů po sjednocení konců řádků a oříznutí okrajů. Z 96 původních se 89 nezměnilo, 7 se upravilo, 5 přibylo. Všech 101 skriptů má `--!strict`. Rojo sestavilo i běžnou verzi odpovídající zdrojům. V místní hře se liší jen Data, Config a Hud, shodné s původní místní v20 bez ukládání a placených nákupů.
- **Studio Play** · `tools/blackwake-test.luau` a [výstup](../builds/Blackwake-Studio.log) z 13:45 uvádějí `failures=0`. Postava fyzicky provedla 13 skoků a prošla tři prkna ve dvou zatáčkách. V základním záběru byla pozice kapitána v obraze u 18 z 18 bodů. Ověřeno přeskočení trati bez odměny, smrt po pádu, blokace Home při honičce, návrat na molo, ochrana plného hnízda, výhra a pád u truhly bez ztráty staršího vejce.
- **Dva klienti** · `MULTI true PASS`. Plavání mimo trať zůstalo bezpečné, honička a smrt prvního hráče neovlivnily vejce a vybranou plachtu druhého. Pro cílené situace a druhý průchod test přesouval postavy po jednotlivých bodech. Studio opakovaně hlásilo nesprávný typ assetu `203785492`. Jeho ID se v původním ani novém rozbaleném souboru nenašlo. Na výsledek T51 nemělo hlášení pozorovatelný vliv.
- **První další krok** · Na skutečném telefonu ověřit zatáčky lávky, výhled na kapitána a obrazovku smrti. Na odděleném testovacím účtu s ukládáním potom ověřit návrat s vejcem a plachtou. Zveřejnění provádí autor.

### 24. 12. 2026 · Claude · 0.33.0 a 0.34.0: lov, kapitán, živí mazlíčci a nová okna

- **0.33.0 (commit bf3d7c4)** · Prototyp: lov vajec na třech tratích, parťák, dojo s útoky, poklady, počasí, denní úkoly, přesun staveb přímo ve hře, nová okna My Pets a Farm, update log.
- **0.34.0** · Kapitán přiváží trať pro celý server a po lovu se trať potopí. Mazlíčci mají výrazy a pohyb. Okna Shop, Battle, Passes a Nests jsou malá jeviště podle návrhů ve Figmě. Kamera v doju kouká mazlíčkovi do tváře, název útoku stojí mezi bojovníky a nezakrývá životy.
- **Fotky** · 377 starých snímků z `docs/` je pryč (zůstaly v gitu), nové jsou v [[Galerie|galerii]].
- **Robot `tools/blackwake-test.luau`** · Jelly Lagoon a Kraken Climb vyšplhal fyzicky v prvním běhu. Na Blackwake se v něm zastavil u 12. bodu, protože krátký skok nezkusil. Po úpravě robota prošla Blackwake celá (`failures=0`) i část se dvěma klienty (`MULTI true PASS`).
- **Play na PC, jeden klient** · T57 celé kromě nákupu passů a gemů za Robuxy: koupě vejce, odemčení hnízda za 10 gemů, zrychlení za 5, líhnutí, výběr bojovníka, výhra, Continue, ruina bez arény. Dojo: naučení, vylepšení, výměna útoku, souboj se čtyřmi útoky.
- **Simulovaný iPhone 16 na šířku** · Shop, Battle a Nests se vejdou a křížek zavírá. Okno Passes jsem na telefonu neotevřel.
- **Neověřeno** · Skutečný telefon, ukládání na testovacím účtu, růst parťáka na další úroveň. Poslední posun názvu útoku níž je po kontrole zdroje a sestavení, bez snímku.
- **První další krok** · Autor si zahraje a vybere, co zůstane, potom zpevnění.

### 24. 12. 2026 03:35 · Claude a pět pomocných relací · 0.35.0 Sunset Isles (noční smyčka, kolo 1)

- **Hráč uvidí:** okno Breed jako živé jeviště (`client/OknoKrizeni.luau`, starý vzhled z `Hud.luau` zmizel), líhnutí podle vzácnosti, parťáka, který běží, skáče a usne, večer se západem a polární září (`Controllers/DenNoc`, `Polarka`), pobřeží s pěnou (`Pobrezi`), létající ostrovy, obří třešeň a ledovou horu, karty Build s 3D stavbou (`client/KartaStavby.luau`), živější panel výběhu, knihu a Captain's Board, společnou odměnu za Egg Hunt (`Controllers/Posadka`, `Lov.CREW_*`).
- **Opravy pravidel:** denní úkoly se neztratí při změně dne a nedají nesplnitelný úkol, mapa k pokladu se vrátí, když se X nikam nevejde, vejce z lovu jde při plných hnízdech do náruče. Upravené útoky a životy krále v odvetě (`Utoky.luau`, `Boj.luau`).
- **Oprava při zkoušce:** polární záře nebyla vidět (paprsek s jedním dílkem), odměna u truhly přetékala z karty (oprava po zkoušce už vidět nebyla).
- **Ověřeno v Play na PC, 1 klient:** celé křížení od výběru po vyzvednutí, večer, západ, návrat oblohy po počasí, karty Build včetně pokládání, úkoly s vyzvednutím dne, kniha, panel výběhu, líhnutí Epic s výběrem domova, spící parťák, dorůstání Junior → Adult (jen proužek, ne zblízka), posádka tří (+620 zlata a 1 gem; dva členové byli dosazení atributem `LovParta`). Robot `blackwake-test` prošel Blackwake Run a zkouška se dvěma klienty dala PASS.
- **Simulovaný iPhone 16:** Build a panel výběhu se vejdou, plochy mají aspoň 44 px.
- **Neověřeno:** skutečný telefon, uložení na testovacím účtu, ruina v okně Breed, posádka se dvěma skutečnými hráči, vejce z lovu do náruče, líhnutí Rare a Uncommon.
- **První další krok:** kolo 2 (souboj, slavnější dorůstání, farma, kniha, přístav).

### 24. 12. 2026 03:55 · Claude a pět pomocných relací · 0.36.0 Pet Party (noční smyčka, kolo 2)

- **Hráč uvidí:** souboj s nástupem, kartami útoků a zpomaleným koncem (`client/PruhSouboje.luau`, `client/UtokShow.luau`, `Controllers/Zapas.luau`; starý pruh z `Hud.luau` zmizel), hlazení a přání mazlíčků (`shared/Prani.luau`, `Systems/Prani.luau`, `Controllers/Prani.luau`, vypínač `Config.PROTOTYP.PRANI`), živou farmu a vzácnou úrodu Giant a Golden (`client/ZivaFarma.luau`, `Controllers/Farmy.luau`, `Config.FARMA.VZACNE`), krátké filmy při líhnutí, dorůstání a příletu nového hráče (`Sceny.film`, `Controllers/Prilet.luau`), novou knihu, What's new a Sails. Nahoře jsou nejvýš dva pruhy (`client/Pruhy.luau`).
- **Vzácná úroda** je zapsaná v poli `plodina` (`"dyne+zlata"`). Starší verze hry by takovou rostoucí plodinu při načtení zahodila.
- **Opravy při zkoušce:** název útoku mezi zápasníky je výš, joystick se při souboji schová, výzva Pet je pod bublinou, cena v knize nepřekrývá minci, výhoda parťáka „junk -1s“ je „digs faster“. Oprava Sails, které doma zakrývalo denní úkoly.
- **Ověřeno v Play na PC, 1 klient:** přílet nového hráče, souboj od Fight po Continue, pohlazení s odměnou +6 zlata, okno Farm se sklizní, koupí dvou vylepšení a zasazením, obří jahody ve světě, kniha (obsah, známý i neznámý druh), What's new, Sails, dorůstání Junior → Adult, líhnutí Uncommon, pruhy při lovu, počasí a pokladu naráz.
- **Simulovaný iPhone 16:** Sails, Battle, souboj včetně zavření křížkem a okno Farm se vejdou.
- **Druhá zkouška (sestavení 035130):** název útoku výš, nástup a první úder proti Ember King, zlatá dýně ve světě, film po postavení arény. Schovaný joystick a posunutou výzvu Pet jsem po opravě neviděl.
- **Neověřeno:** skutečný telefon, dva klienti (hlazení cizího mazlíčka, host u souboje), sklizeň zlaté plodiny, konec souboje s králem, film nového ostrova a objevené ruiny, výkon s osmi hráči.
- **Zkoušení:** snímky z nástroje Studia neukazují jmenovky s `AlwaysOnTop` (bublina s přáním, výzvy). Příkaz `execute_luau` spuštěný během filmu nechá kameru ve stavu Scriptable a okna se pak nedají otevřít; není to chyba hry.
- **Figma:** denní limit volání plánu Starter je vyčerpaný, návrhy kola 2 tam proto nejsou.
- **První další krok:** kolo 3 (přístav a tratě, výběhy a okolí hradu už se dělají), zkouška se dvěma klienty.

### 24. 12. 2026 04:50 · Claude a sedm pomocných relací · 0.37.0 Friendly Isles (noční smyčka, kolo 3)

- **Hráč uvidí:** návštěvy ostrovů (okno Islands u mola, srdce ostrova, uvítání hosta; `shared/Navstevy.luau`, `Systems/Navstevy.luau`, `client/OknoNavstevy.luau`, vypínač `Config.PROTOTYP.NAVSTEVY`, pole profilu `srdce` a `srdceDen`), mazlíčky, kteří jedí z misky, hrají si a spí v domečku (`Controllers/VybehyZivot`, `client/ZivelMazlicka.luau`), živé výběhy, kašnu a menší cedule (`Controllers/Nadvori`, `Cedule`), vraky, medúzy, Krakena a dalekohled u tratí (`client/TrateSvet`, `TrateDojem`, `Namornici`, `Controllers/Dalekohled`), nové horní počítadla s letícími mincemi (`client/HudMena`, `HudRada`, `HudLista`), scénky v Captain's Board, slavnostní konec souboje s letícími odměnami (`client/VysledekSouboje`, `RadaSouboje`) a Dojo, které útok předvede před koupí (`client/UkazkaUtoku`, `KartaUtoku`).
- **Bezpečnost a výkon:** hvězdy z počasí se počítají na hráče podle UserId, id majitele musí být celé číslo, nabídka TEST v cloudovém místě přepne na neukládaný profil. Vzdálené ostrovy na klientovi dělají méně práce.
- **Robot tratí** · Na palubě Krakena padal podle toho, kde bylo zrovna chapadlo. Teď chapadla přeskakuje a z rohu paluby dojde po okraji (`tools/blackwake-test.luau`). Pravidla ani tvar tratě se neměnily.
- **Ověřeno robotem:** všechny tři tratě, plné hnízdo, smrt a návrat na kontrolní bod, zkouška se dvěma klienty (`failures=0`, MULTI PASS).
- **Ověřeno se dvěma klienty** (`tools/navsteva-test.luau`): plavba na cizí ostrov, zpráva majiteli, jedno srdce za 10 zlata oběma, druhé a vlastní srdce odmítnuté, odchod majitele přesune hosta do přístavu.
- **Ověřeno v Play na PC, 1 klient:** letící mince, úkoly s vyzvednutím dne, souboj se strážcem až po Continue, My Pets, krmení ve výběhu, okno Islands, Dojo s koupí útoku. Bez chyb skriptů.
- **Simulovaný iPhone 16:** HUD a okno Islands se vejdou.
- **Neověřeno:** skutečný telefon, uložení srdcí na testovacím účtu, pruh s hostem a Captain's Board na telefonu, spánek v domečku a hra s míčem, výkon s osmi hráči. Zámek „srdce jednou denně“ si pamatuje jen server, na jiném serveru drží jen denní stropy.
- **Zkoušení:** `execute_luau` po sobě vrací CameraType. Kameru uvolni přes `task.delay` až po skončení příkazu.
- **První další krok:** kolo 4 podle Mozku.

### 24. 12. 2026 05:25 · Claude a čtyři pomocné relace · 0.38.0 Say Hi! (noční smyčka, kolo 4)

- **Hráč uvidí:** kolo pozdravů na klávese G a plácnutí dvou hráčů (`shared/Pozdravy`, `Systems/Pozdravy`, `Controllers/Pozdravy`, `client/KoloPozdravu`, `client/PozaPostavy`, vypínač `Config.PROTOTYP.POZDRAVY`), 12 ozdob ostrova v Build (`shared/Dekorace`, `shared/DekoraceModel`, `Systems/Dekorace`, `Controllers/Dekorace`, vypínač `OZDOBY`, pole profilu `ozdoby`), nové siluety a hlídače mořských hnízd (`Systems/Skalky`, `Controllers/SkalkyZivot`), rybky, želvu, delfíny a velrybu (`Controllers/MorskyZivot`), lampiony a vážky na Blossomu, tučňáky na Frostu (`Controllers/OstrovyZivot`, `client/ZivotBlossom`, `client/ZivotFrost`).
- **Server:** nejkratší možný čas tratě 8,3 až 9 s, kusy mapy pokladu se neztratí, srdce jednou denně platí i na jiném serveru (`srdceDen.komu`), brzda zpráv `server/Brzda.luau`, déšť posílá stav po 12 s.
- **Výkon:** mazlíčci, výběhy a farmy mimo záběr počítají méně (`client/Zaber.luau`). Zrychlení nikdo neměřil.
- **Opravy při zkoušce:** hrany podvodních nájezdů u skalek netrčí z vody, dalekohled schová i pruh brány, okno se zavře při plavbě, jemnější noční světla v přístavu.
- **Ověřeno robotem na sestavení 050947:** všechny tři tratě `failures=0`, dva klienti `MULTI PASS`, návštěvy se dvěma klienty všech 10 kontrol PASS. O sestavení dřív robot jednou spadl na Krakenovi u plošiny 12, při opakování ani v dalším celém běhu ne.
- **Ověřeno v Play na PC, 1 klient:** Decor s koupí květin (−55 zlata), všech 12 modelů na ostrově, kolo pozdravů, sed, plácnutí se zkušební postavou, vejce ze sopečného hnízda, velryba, Blossom, tučňáci na Frostu, dalekohled, noc ve výběhu. Bez chyb skriptů.
- **Simulovaný iPhone 16:** HUD s novým tlačítkem, kolo pozdravů a Build se šesti kartami se vejdou.
- **Neověřeno:** sezení na houpačce zblízka, plácnutí dvou skutečných hráčů a XP za něj, honička dvou parťáků, přesun a uložení ozdoby do zásoby, vylézání z vody na skalku po úpravě nájezdů, ostatní tři hnízda, skutečný telefon, uložení ozdob a srdcí na testovacím účtu, výkon s osmi hráči.
- **První další krok:** kolo 5 podle Mozku, potom T61 kroky 2 a 4 se dvěma klienty.

### 24. 12. 2026 05:50 · Claude a tři pomocné relace · 0.39.0 First Steps (noční smyčka, kolo 5)

- **Hráč uvidí:** tlačítka se novému hráči odemykají po jednom s kartičkou „New!“ (`client/Odemceni`, `Controllers/Odemykani`), zlatá stopa po zemi vede k dalšímu kroku (`Controllers/Stopa`, `client/Smerovka`), rada má další krok i po první výhře (`client/RadyNovinek`), štítek „First steps n/8“. Kdo vstoupí s mazlíčkem, má hned všechno.
- **Opravy serveru:** zlato posádky za jeden lov přijde jen jednou i po přechodu na jiný server (nové pole profilu `lovParta`, starý profil ho nemá a nevadí to). Poškozené denní úkoly se při načtení zahodí (`Ukoly.platny`). Kdo sedí na houpačce nebo lavičce, může odplout: přesun postavy je teď na jednom místě (`server/Presun.luau`) a dvě sekundy hlídá, jestli hráče nevrátilo k sedadlu.
- **Výkon:** parťáci, lucerny, zvířata a ozdoby mimo záběr stojí, svítí nejvýš 20 nejbližších světel, na dotyku 10 (`Controllers/Svetla`). Ve Studiu na PC večer s 12 ozdobami svítilo 20 z 91 světel při 61 snímcích za sekundu. Telefon ani osm hráčů nikdo neměřil.
- **Opravy při zkoušce:** šipky na zemi ukazovaly zpátky k hráči (i u prvního vejce), nápis nad věží zakrývala šipka.
- **Ověřeno robotem:** `tools/navsteva-test.luau` se dvěma klienty, 21 kontrol PASS (nově plácnutí a XP, sezení, uložení ozdoby do zásoby, odplutí z houpačky). `tools/blackwake-test.luau` na sestavení 053357: první běh `failures=2`, robot spadl na Blackwake u plošiny 10, opakovaný běh `failures=0` a `MULTI PASS` včetně zlata posádky pro oba hráče. Trať se neměnila, příčinu pádu neznám.
- **Ověřeno v Play, 1 klient:** přílet, vejce do věže, Build, a po etapách nastavený profil až po první výhru na PC; kartičky a lišta i na simulovaném iPhonu 16. Celou cestu vlastním hraním bez zkušebního profilu nikdo neprošel.
- **Neověřeno:** přechod mezi dvěma skutečnými servery, uložení na testovacím účtu, skutečný telefon, nápis nad věží po posunutí.
- **První další krok:** kolo 6 (rybaření v přístavu, tempo celé hry výpočtem).

### 24. 12. 2026 06:15 · Claude a dvě pomocné relace · 0.40.0 Gone Fishing (noční smyčka, kolo 6)

- **Hráč uvidí:** rybaření u vody v přístavu (6 míst) a na molu doma (2 místa). Sedne si, nahodí, při záběru klepne a rybu vytáhne. Je tu 11 druhů ryb, bota a láhev s kouskem mapy, tabule největšího úlovku a rychlejší braní ve skupině. O záběru, úlovku i odměně rozhoduje server (`Systems/Rybareni`, `shared/Ryby`).
- **Tempo:** Blossom 18 000 a Frost 40 000 zlata, dražší 3. a 4. farma a vylepšení, levnější a méně výnosné velké plodiny, silnější soupeři od šestého patra, od úrovně 3 pomalejší růst mazlíčků. Král vychází výpočtem aktivnímu hráči na 142 minut místo 85 ([[Tempo a souboje]]). Je to simulace, ne měření hráčů.
- **Ověřeno v Play, 1 klient, zprávami bez obrazu:** všech sedm zkušebních úlovků a jejich připsání, odmítnuté vytažení hned po záběru, odmítnuté sednutí z dálky, konec po třech propásnutých záběrech a po odplutí. Podle souřadnic postava sedí na hraně mola a prut má v ruce. Ceny úseků 1 až 6 se strhly přesně, úsek 3 s 8 999 a úsek 7 se 7 000 zlata server odmítl.
- **Ověřeno robotem:** `tools/navsteva-test.luau` se dvěma klienty na sestavení 061323, všech 21 kontrol PASS. V prvním běhu (060849) hlásil FAIL jen chybu chatu Studia (`CoreGuiChatConnections`), tu test teď přeskakuje.
- **Neověřeno:** vzhled rybaření, vlastní stisk E a tlačítko na telefonu, dva rybáři vedle sebe, tratě robotem na této verzi, nové tempo s člověkem. Monitor počítače od 05:53 spal a Studio nekreslilo.
- **První další krok:** T63 kroky 1 až 4 na obrazovce.

### 24. 12. 2026 06:33 · Claude · tratě robotem bez obrazu

- `tools/blackwake-test.luau` na 0.40.0 (sestavení 061323) skončil `failures=9`. Stejný běh na 0.39.0 (053357), která s obrazem prošla s `failures=0`, selhal ve stejných devíti bodech. Test skáče přes `BindToRenderStep` a měří záběr, a Studio kvůli spícímu monitoru nekreslí. Chyba verze 0.40.0 se tím neukázala.
- **Prošlo i bez obrazu:** pořadí plošin na Blackwake, smrt po chycení, vejce, zlato posádky jednou za lov, návrat domů. Lagoon, Kraken a část se dvěma hráči na 0.40.0 ověřené nejsou.
- **První další krok:** až bude Studio kreslit, T63 kroky 1 až 4 a tratě robotem znovu.

### 24. 12. 2026 07:34 · Claude · dva rybáři vedle sebe

- **Ověřeno robotem:** nový `tools/rybareni-test.luau` se dvěma klienty, 14 kontrol PASS za 56 sekund. Jedno místo obsadí jen jeden hráč, oba vidí dva pruty i cizí úlovek, oběma se připíše odměna, nesmyslné zprávy nic nezmění. Chůze pryč, smrt i odchod ze hry místo uvolní a po odešlém hráči nezůstane prut.
- První dva běhy hlásily po jednom FAIL. V obou případech šlo o chybu testu (kamera bez kreslení nejde za hráčem, prut se počítal až po novém nahození), hra se neměnila.
- **Neověřeno:** Studio v 07:32 pořád nekreslilo, vzhled rybaření tedy nikdo neviděl. Herní kód je stejný jako v sestavení 061323.
- **První další krok:** T63 kroky 1, 2 a 4 na obrazovce, potom tratě robotem.

### 24. 12. 2026 08:54 · Claude · 0.41.0 Easy on the Eyes

- **Podnět autora:** v UI se špatně vyzná a bolí ho z něj oči.
- **Hráč uvidí:** jednu tmavou barvu tlačítek a oken, zelenou jen u toho, co teď může udělat, zlatou u vybraného a nového. Za otevřeným oknem svět ztmavne a klepnutí vedle okno zavře. Farma má karty Plant a Upgrades a ukazuje jen nejbližší zamčenou plodinu. Zlato za minutu je pod zlatem, úroveň mazlíčka v tmavém štítku, drobné texty jsou větší.
- **Ověřeno v Play, 1 klient na PC, na snímcích:** hlavní obrazovka doma i v přístavu, Build, Shop, Farm (obě karty, zasazení Berries), Pets, Battle, Passes, Nests, Breed, úkoly, What's new, Islands, Dojo, Sails. V konzoli žádná chyba skriptů hry.
- **Simulovaný iPhone 16:** hlavní obrazovka, Shop, Farm, Pets, Battle a Nests. Klepnutí vedle okna vlevo nefungovalo, protože ho bral joystick. Opraveno a v Play potvrzeno.
- **Robot, dva klienti:** návštěvy 21 kontrol PASS (sestavení 084609). Tratě Blackwake, Lagoon a Kraken `failures=0` a část se dvěma hráči PASS (084953). Noční selhání tedy způsobilo Studio bez obrazu.
- **Neověřeno:** skutečný telefon, zkouška s člověkem. Souboj jsem viděl jen na začátku (karty útoků jsou čitelné).
- **První další krok:** autor si zahraje a řekne, které okno je pořád nepřehledné.

### Wild Farmland, rozpracovaná 0.42.0 · 24. 12. 09:25 (Claude)

**Nové v kódu:** první vejce zakopané na slepičím dvorku a honička se slepicemi, věž v pravém rohu s bezpečným dvorem, kopání úder a krok, úrovně překážek a bedny, hora s Crystal Mine, nové ikonky, příšery s mečem (`shared/Prisery.luau`, `Systems/Prisery.luau`, `Controllers/Prisery.luau`). Vejce na moři jsou vypnutá (`Config.PROTOTYP.SKALKY`), vodní svět je až po obou ostrovech.

**Ověřeno v Play (starší sestavení LocalTest-091634, jeden klient na PC):** hra se spustí bez chyby skriptu, věž stojí vpravo, hora a ikonky jsou vidět, jedna hromádka šla vykopat.

**Ověřeno jen zdrojem a výpočtem:** kontrola zdroje 224 souborů bez nálezů, sestavení `builds/zivot/LocalTest-092412.rbxl`. Mimo Studio došla příšera k hráči ve 21 z 21 pokusů, nejdéle za 14 s.

**Neověřeno:** příšery ve hře, honička až do hnízda, bedny, důl, telefon a převod starého profilu. Studio měl v tu chvíli jiný asistent.

**První další krok:** [[Testy]] T65 v nejnovějším `builds/zivot/LocalTest-*.rbxl`.

### Wild Farmland, úpravy po prvním testu · 24. 12. 09:30 (Claude)

**Připomínky z testu 091634:** větší vejce a méně šedých panelů u hnízd, zvýraznit místo pro stavbu, předem vysvětlit tři klovnutí, ztlumit věž a lampy. Všechno je v kódu. Lucerny se večer zesilovaly 2,4krát, teď 1,4krát. Hejno je pomalejší (13,4, výpad 19) a rozbíhá se po 2 s. Hora se přestěhovala vlevo dozadu naproti věži a důl otevírá parcela 7.

**Ověřeno v Play (LocalTest-092653, nový profil, jeden klient na PC, robot):** hra naběhla bez chyby skriptu. Druhý úder bez kroku neplatí. Vejce z páté hromádky doneslo 16 studů za sekundu ke vratům za 5 s bez ztráty, vejce je v hnízdě a dvorek zmizel. Věž, dvůr a hora jsou na místě. Potom si autor hru převzal a postavil výběh a dvě farmy.

**Neověřeno ve hře:** příšery a meč, zvýraznění místa pro stavbu, nové okno Nests, cedule s pravidly nad dvorkem (na snímku hned po příletu nebyla vidět), večerní světlo, vrácení vejce po třetím klovnutí a pomalejší další pokus, bedny, důl, telefon, starý profil.

**První další krok:** [[Testy]] T65 kroky 3 (cedule), 4 a 6 až 10.

### Brick by Brick 0.43.0 · 24. 12. 10:40 (Claude)

- **Podněty autora:** celé UI ve vlastním stylu včetně vyskakovacích ikonek a My Pets, pryč s duhou a padajícími kapkami, živější stavění místo žlutého paprsku, ověřit proměnu Baby → Junior, hradba kolem hradu a dvůr jen ohraničený, víc zarostlý ostrov a po očištění budovy ji ještě dostavit.
- **Původ duhy a kapek:** patřily k události Rainbow Rain (jednou za 20 minut na 3 minuty, `shared/Pocasi.luau`). Teď se jmenuje Growth Spurt, plodiny pořád rostou dvakrát rychleji a duha ani kapky nejsou.
- **Proměna partáka:** u mazlíčka, který chodí s hráčem, se opravdu jen vyměnil model. Má novou scénu (`client/Evoluce.luau`).
- **Hráč uvidí navíc:** výzvy E, C a F jako malé kostky s klávesou místo šedého okénka Robloxu (`Controllers/Vyzvy.luau`), sekání porostu klávesou C a rozbitou arénu, kterou čtyřmi údery kladivem dostaví.
- **Ověřeno v Play, 1 klient na PC, na snímcích (sestavení 095437 až 103844):** Farm, Shop, Battle, Passes, Nests, What's new, My Pets, kniha, Breed (výběr rodičů), nástěnka, panel ohnivého výběhu, stavění farmy, Training Dojo, Sails, Islands, začátek nového hráče, proměna partáka z úrovně 3 na 4, hradba a dvůr, Growth Spurt, příšery se srdíčky a tlačítkem Attack, sekání klávesou C, dostavba arény všemi čtyřmi údery, kliknutí na výzvu myší. V konzoli žádná chyba skriptů hry.
- **Ověřeno příkazem na serveru:** starý profil s odkrytou ruinou dostal arénu i chovnu hotovou a čisté parcely. Rozestavěná aréna zůstala rozestavěná i po převodu profilu, skutečné uložení na Roblox jsem nezkoušel.
- **Simulovaný iPhone 16:** hlavní obrazovka a výzva s ikonkou ruky.
- **Opravené nálezy:** po zavření panelu výběhu svítil obrys na celém ostrově. Bonus skoku od partáka se mohl teoreticky násobit, protože původní hodnota byla ve slabé tabulce. Pruh s příštím lovem nestál na středu. Pozvánka na lov, pruh v přístavu a oznámení návštěvy byly ploché, teď mají kostkový styl. Nápověda „Hold to move“ ležela přes výzvu s klávesou, teď se u ní schová.
- **Pozor při testech:** nástroj na snímky ze Studia nekreslí nápisy s `AlwaysOnTop` (cedule, výzvy, bubliny). Skutečný obraz dá jen snímek okna Studia.
- **Robot `tools/blackwake-test.luau`:** na 102129 první běh `failures=2` (nedoskočil z plošiny 10 na Blackwake a kvůli tomu chyběl i záběr kapitána), opakovaný běh ve stejném okně nedoběhl do 400 sekund a výsledek nedal. Počítač měl v tu chvíli jen asi 430 MB volné paměti. V čerstvě otevřeném 103135 `failures=0` na všech třech tratích. Příčinu prvního selhání jistě neznám. Po 103135 se změnily jen dva pruhy a nápověda „Hold to move“, robot na 103844 neběžel.
- **Neověřeno:** dva hráči u stavění, proměny a dostavby, skutečný telefon, proměna ve výběhu, útěk před slepicemi v nové podobě okna, bubliny nad úrodou, důl a bedny z T65.
- **První další krok:** autor si zahraje a vybere nové živly z návrhu [[Nápady#Návrh · zhruba 10 živlů (N26)|N26]]. Potom [[Testy#T66 Kostkové UI (0.43.0)|T66]] krok 14 se dvěma klienty.

### The Builder Moves In 0.44.0 · 24. 12. 12:20 (Claude, workflow s osmi pomocníky)

- **Podněty autora po hraní 0.43.0:** přílet se seká, UI stavění je staré, dílky nemají létat vzduchem, stavbu má stavět stavebník a má chvíli trvat i při vylepšení, při pokládání mazlíčka je kamera moc daleko, film líhnutí jen u nových druhů, hora víc na ostrově s něčím ke hraní a s vylepšením statistik, krmení házením, kde je vidět každá úroveň, a lepší atmosféra.
- **Hráč uvidí:** plynulý přílet, stavebníka s lešením, rekonstrukci při vylepšení, výběr domova zblízka, horu na horní terase, v ní krystalové žíly, netopýra a Pet Training, okno Feeding a nové světlo pro ráno, den, západ a noc.
- **Kontrola zdroje a sestavení:** `luau_check` 262 souborů bez nálezu, sestavení 120732 má 262 shodných skriptů.
- **Play, 1 klient na PC, sestavení 115648:** přílet měl medián snímku 16,7 ms a nejdelší snímek 56,6 ms. Prošla stavba farmy a dojo, vylíhnutí známého druhu, krmení z úrovně 4 na 5, netopýr (+3 krystaly), nákup dvou stupňů tréninku, západ a noc. Na ukázkovém ostrově medián 16,6 ms.
- **Play, 1 klient na PC, sestavení 120732:** celý začátek nového hráče od vejce po film s Cindrakem, vytěžení zlaté žíly (60 → 63), vylepšení vodního výběhu 2 → 3 až po `LEVEL 3!` (konec urychlený zkušebním příkazem) a proměna Bloomtaila na dospělého v okně krmení. V konzoli žádná chyba skriptů hry. Postavu jsem mezi místy přesouval příkazem, pěšky trasu nikdo neprošel.
- **Opravené nálezy:** stavebník hlásil chybu `ZAxis`. Světla krystalů prosvítala skálou a hora vypadala jako sklo. Trénink mladého mazlíčka ukazoval útok 12 → 12, teď každý stupeň přidá aspoň 1. Kamera u výběru domova je blíž. Dojo v noci oslňovalo. Ikonka chovny na čtvrté úrovni překrývala meč.
- **Slepice (`b799db7`):** po třetím klovnutí už hned nezačne nová honička. Do deníku zapsáno až teď, dnes v Play znovu nezkoušeno.
- **Známé meze:** na úplně plném starém ostrově může velká budova zůstat ve skále a hráč ji musí přesunout sám. Vylepšení dokončené mimo hru zaplatí celou nepřítomnost podle nové úrovně. Zvuky moře, louky a jeskyně chybí, v repu nejsou vhodné soubory.
- **Neověřeno:** dva hráči, telefon, starý profil, skutečné uložení na Roblox, nálada Blossomu a Frostu.
- **První další krok:** autor si zahraje sestavení 120732. Potom [[Testy#T67 The Builder Moves In (0.44.0)|T67]] krok 13 se dvěma klienty.

### Castle by the Sea 0.44.1 · 24. 12. 14:55 (Claude s pomocníky)

- **Podněty autora:** hradba místo plotu a srostlá s ostrovem, kopání nepřeskakuje mezi hromadami, příšery to ve dvoře vzdají, úkoly vlevo, klávesové zkratky, mezera mezi stavbami, hezčí zeleň, smysl mazlíčka u hráče, tým v aréně, krmení na 4 hody, šipky jen na začátku, důl jako příjem gemů, méně otravná přání, svačiny ze stánku a úplně nové modely mazlíčků ve čtyřech podobách, kde je Max opravdu obr.
- **Hráč uvidí:** všech deset druhů v podobách Baby, Junior, Adult a Max (úroveň 10, vysoký 8 až 9 studů, dospělý asi 4), film proměny při krmení, tři mazlíčky v aréně a parťáka, který bojuje s ním.
- **Kontrola zdroje a sestavení:** `luau_check` 278 souborů bez nálezu, sestavení 145047 má 278 shodných skriptů.
- **Play, 1 klient na PC:** nový hráč naběhl bez chyby. Proměna 9 → 10, spánek, Max u hráče, souboj s The Ember King (těsná prohra, král 131 z 641), okno What's new a dva Max v malém starém výběhu. Ostrov s 11 mazlíčky na úrovni 10: 59 FPS, nejdelší snímek 31 ms. V konzoli žádná chyba skriptů hry.
- **Opravené nálezy nezávislé kontroly a Play:** Max se ve starých malých výbězích překrývali, parťák Max stál při hlazení v hráči, otevřená pusa byla širší než čumák, mince nad mláďaty visela moc vysoko. V aréně horní lišta zakrývala hlavu velkého soupeře, kamera teď poodstoupí před bránu a bránu divákovi schová.
- **Staré profily (v030 až v044):** zkouška ve Studiu bez skutečného uložení na Roblox. Mazlíčci, zlato, jídlo, gemy, postup i výběhy zůstaly, přibyla jedna svačina na začátek a druhé načtení nic nezměnilo. U v030 až v041 se jeden výběh posunul, protože na jeho místě stojí hora.
- **Co se nepovedlo:** návrh ve Figmě skončil na limitu bezplatného tarifu. Tři Max v jednom výběhu mají těsno.
- **Neověřeno:** telefon, dva hráči, ovladač, odchod uprostřed boje, Reduced Motion, etapy 11 až 13 poctivým hraním, křížení a trénink s Max od začátku do konce.
- **První další krok:** autor si zahraje sestavení 145047. Potom [[Testy#T68 Castle by the Sea (0.44.1)|T68]] kroky 14 a 15.

### Gemy až s jeskyní, stále 0.44.1 · 24. 12. 15:15 (Claude)

- **Přání autora:** schovat gemy, dokud hráč neotevře jeskyni.
- **Hráč uvidí:** do otevření jen zlato a jídlo, druhé hnízdo za 500 zlata, u ostatních věcí za gemy `Open the cave`. Po otevření počítadlo naskočí a přiletí do něj vše, co nasbíral dřív.
- **Kontrola zdroje a sestavení:** `luau_check` 279 souborů bez nálezu, sestavení 150951 má 279 shodných skriptů.
- **Play, 1 klient na PC:** okna Nests, Decor, dojo a Captain's Board, koupě hnízda za zlato, odmítnuté podvržené zprávy, otevření jeskyně (0 → 7) a vozík (7 → 11). V konzoli žádná chyba skriptů hry.
- **Opravené nálezy:** klepnutí na zamčenou kartu v Build nic neudělalo, teď napíše proč. Nezávislá kontrola našla nápis sousedova vozíku, gem v nápisu u bedny a radu na třetí úroveň útoku bez jeskyně.
- **Neověřeno:** dva skuteční klienti, telefon, výsledek souboje a bedna bez jeskyně ve hře.
- **První další krok:** autor si zahraje sestavení 150951. Potom [[Testy#T68 Castle by the Sea (0.44.1)|T68]] kroky 14 a 15.

### Známé chyby ze STAV, stále 0.44.1 · 24. 12. 15:50 (Claude)

- **Přání autora:** opravit známé chyby.
- **Hráč uvidí:** velcí mazlíčci se drží uvnitř plotu, padlá hvězda nepřistane na budově, mapa na telefonu má na stavbách obrázky, drobné texty jsou větší a ostrov má zvuky moře, louky a jeskyně. Budova, která po načtení starého ostrova zůstane ve skále, se vrátí do nabídky Build (dojo jako 200 zlata). Vylepšení dokončené mimo hru už neplatí celou nepřítomnost podle nové úrovně.
- **Kontrola zdroje a sestavení:** `luau_check` 281 souborů bez nálezu, sestavení 154207.
- **Play, 1 klient na PC, zkušební profil:** devět Max ve třech výbězích: přes plot 5 % vzorků (dřív 12 %), nejvýš 1,5 studu, těla v sobě 3 z 2 260 dvojic. Hvězda 4 000× mimo arénu i dojo. Zvuky podle místa změřené, ne poslechnuté. Na simulovaném Galaxy A06 prošla hlavní okna. V konzoli žádná chyba skriptů hry.
- **Jen výpočet, ne Play:** budova ve skále (8 z 8 plných ostrovů) a výdělek mimo hru (6 případů).
- **Opravený nález nezávislé kontroly:** velký Max se kvůli nové hranici u plotu často nezačal mazlit. Teď zůstane, kam došel, a otočí se k hráči.
- **Co se nepovedlo:** samovolnou sklizeň se nepodařilo znovu vyvolat, zralé pole zůstalo ve všech zkouškách netknuté.
- **Neověřeno:** dva klienti, skutečný telefon, poslech zvuků.
- **První další krok:** autor si zahraje sestavení 154207 a poslechne si zvuky. Potom [[Testy#T68 Castle by the Sea (0.44.1)|T68]] kroky 14 a 15.

### Zbytek známých chyb, stále 0.44.1 · 24. 12. 16:20 (Claude)

- **Přání autora:** dodělat známé chyby.
- **Hráč uvidí:** klik na záhon konečně sklízí spolehlivě, Maxe pohladí i z rohu plotu, ocas už neprochází plotem a jména na tlačítkách `Move` jsou na telefonu čitelná. Výběh, pro který na starém plném ostrově není místo, se vrátí jako zlato.
- **Nová nalezená chyba:** kroužek u kurzoru (`HoldRing`) blokoval sklizeň každým klikem na farmu delším než 0,08 s. Ikona nad farmou a `E` fungovaly.
- **Kontrola zdroje a sestavení:** `luau_check` 281 souborů bez nálezu, sestavení 161011 (k hraní jako 161600).
- **Play, 1 klient na PC, zkušební profil:** hlazení ze 12 rohů tří výběhů; osm Max 50 s: plotem 5 % vzorků, nejvýš 0,8 studu (předtím 1,7); sklizeň klikem, ikonou i `E`; mince; budova ve skále a výdělek mimo hru; jména na simulovaném Galaxy A06 11 bodů. V konzoli žádná chyba skriptů hry.
- **Jen výpočet:** výběh ve skále (6 z 6 ostrovů).
- **Opravený nález nezávislé kontroly:** pojistka proti kliku, který hru jen probudí, chyběla na ploše mince.
- **Neověřeno:** klik při návratu do okna hry (okno Studia se při testu nesmí přepínat), dva klienti, skutečný telefon. Příčina sklizně z 20. 12. doložená není.
- **První další krok:** autor si zahraje sestavení 161600. Potom [[Testy#T68 Castle by the Sea (0.44.1)|T68]] kroky 14 a 15.

### Rostoucí farma, jeden hrad a rychlejší hra, stále 0.44.1 · 24. 12. 17:30 (Claude)

- **Přání autora:** projít plynulost UI a zkrátit zdlouhavé věci, slepice ať se pasou, kopání bez kroku stranou, viditelná vylepšení se stavbou, hrad jako jedna budova, zarostlá farma na začátku.
- **Hráč uvidí:** první farma čeká zarostlá na ostrově. Farma s každou úrovní roste a při stavbě je zavřená. Hrad stojí přímo v hradbě u moře. Vejce hlídá jen kohout.
- **Naměřeno v Play (dřív → teď):** tah v souboji 2,7 až 3,0 → 1,8 s, poražení a střídání 5,8 → 3,4 s, poslední rána až Continue 3,8 → 2,9 s. Nejdelší snímek při prvním otevření Battle 58 → 41 ms. My Pets se nezlepšilo: 61 ms předtím, 46 a 71 ms ve dvou měřeních potom.
- **Kontrola zdroje a sestavení:** `luau_check` 281 souborů bez nálezu, sestavení 172108.
- **Play, 1 klient na PC, zkušební profil:** nová hra až po otevřenou farmu, stavba farmy i výběhu, souboj, krmení, křížení, dojo a ozdoby. Na simulovaném iPhonu 16 hlavní okna a začátek souboje. V konzoli žádná chyba skriptů hry.
- **Opravené nálezy:** nezávislá kontrola našla 9 chyb (2 střední, 7 malých), žádná nebrala farmu ani zlato. V Play se našel ještě nápis kapitána přes otevřené okno.
- **Jen kontrola zdroje a sestavení:** schování nápisu kapitána a návrat první farmy u nečitelného profilu.
- **Neověřeno:** přesun mazlíčka mezi výběhy, dva klienti, skutečný telefon, ovladač.
- **První další krok:** autor rozhodne o dungeonech (N41 v [[Nápady|Nápadech]]) a zahraje si sestavení 172108 od nové hry. Potom [[Testy#T69 Rostoucí farma a rychlejší hra (stále 0.44.1)|T69]] kroky 13 až 16.

### Nový vzhled UI podle Canvy, stále 0.44.1 · 24. 12. 18:55 (Claude)

- **Přání autora:** lepší UI s pomocí Canvy.
- **Hráč uvidí:** barevný kostkový pruh přes celou šířku okna, větší syté kostky dole se světlým štítkem, zlato, jídlo a gemy v jedné liště. Podklad oken je dál tmavý, teď námořnický modrý.
- **Návrhy:** https://canva.link/339x5s1tr025tac
- **Kontrola zdroje a sestavení:** `luau_check` 281 souborů bez nálezu, sestavení 184708.
- **Play, 1 klient na PC a simulovaný iPhone 16, zkušební profil:** [[Testy#T70 Nový vzhled UI (stále 0.44.1)|T70]] kroky 1 až 6. V konzoli žádná chyba skriptů hry.
- **Opravené nálezy nezávislé kontroly:** hlavička knihy zůstala na starém místě, růžová hláška v Breed splývala s pruhem, zamčené dlaždice měly jasné výstupky.
- **Neověřeno:** Dojo, Pet Training, Islands a Sails s obsahem, skutečný telefon.
- **První další krok:** ukázat autorovi hladkého Cindrakea z Blenderu.

### Hladcí mazlíčci ve hře, stále 0.44.1 · 24. 12. 20:10 (Claude)

- **Přání autora:** předělat mazlíčky v Blenderu, ať nejsou kostičkovaní, a každá evoluce ať vypadá jinak. Nahrání všech deseti schválil.
- **Hráč uvidí:** hladké mazlíčky ve čtyřech různých podobách všude ve hře. Mrkají, při krmení otevřou tlamu a na úrovni 10 vyroste obr.
- **Nahráno:** 40 modelů, 701 dílů, všechny schválené Robloxem.
- **Kontrola zdroje a sestavení:** `luau_check` 281 souborů bez nálezu, sestavení 200433.
- **Play, 1 klient na PC, zkušební profil:** [[Testy#T71 Hladcí mazlíčci (stále 0.44.1)|T71]] kroky 1 až 8. Se sedmi mazlíčky 60 snímků za sekundu, sítě 20 MB, 385 tisíc trojúhelníků v záběru. V konzoli žádná chyba skriptů hry.
- **Opravené nálezy:** neobjevený druh byl v knize vidět barevně, jídlo letělo mimo tlamu, korunka strážce se vznášela nad ušima, kamera po výhře uřízla Maxovi hlavu.
- **Neověřeno:** skutečný telefon, plný ostrov mazlíčků, dva klienti, korunky zbylých tří strážců v souboji.
- **První další krok:** tři dungeony podle [[STAV]].

### Svěží UI v celé hře, stále 0.44.1 · 24. 12. 21:00 (Claude)

- **Přání autora:** lepší a svěžejší UI v celé hře s pomocí Canvy, staré vypadalo jako z roku 1980. Plán i nahrání ikon schválil.
- **Hráč uvidí:** světlá okna, kulatá tlačítka a čitelné písmo. Plovoucí jmenovky mazlíčků a oznámení kapitána jsou taky světlé.
- **Kontrola zdroje a sestavení:** `luau_check` 279 souborů bez nálezu, sestavení 205516.
- **Play, 1 klient na PC a simulovaný iPhone 16, zkušební profil:** [[Testy#T72 Svěží UI (stále 0.44.1)|T72]] kroky 1 až 7 a část kroku 9. Měřič `tools/ui_kontrola.luau` hlásí na prošlých obrazovkách 0 problémů. Na PC 60 snímků za sekundu.
- **Opravené nálezy:** nápis závodu v přístavu byl světlý na světlém, 22 bílých symbolů by po nahrání ikon nebylo vidět (před opravou 22 špatně, po ní 0 z 24), tlačítko Islands bylo bílé na šedém, při rybaření trčela za tlačítkem výzva od člunu.
- **Neověřeno:** ikony (obrázek ještě není na Robloxu), průběh závodu, návštěva cizího ostrova, skutečný telefon, dva klienti.
- **První další krok:** autor povolí složku `builds/ui/ikony` ve Studiu, pak nahrát obrázek a projít krok 8.

### Ikony ve hře, stále 0.44.1 · 24. 12. 22:45

- **Výsledek:** obrázek s 64 ikonami je nahraný na účtu autora (`93266897629082`, stav Approved) a zapsaný v `client/IkonyAtlas`.
- **Důkaz:** kontrola zdroje `279 souboru, 0 nalezu`, build `LocalTest-223353`. V Play na PC používá atlas všech 380 obrázků v UI a jeho načtení hlásí `Success`, prošlo deset obrazovek. Na simulovaném iPhonu 16 čtyři obrazovky. V Output žádná chyba skriptů hry.
- **Neověřeno:** skutečný telefon, okno Farm s ikonami, dva hráči. Koruna krále v cestě okna Battle je nahoře kousek uříznutá, okno se u dungeonů předělává.
- **První další krok:** tři dungeony podle [[Dungeony]].

## 2026-12-24 · Směr A s detailními živly (23:20)

- **Výsledek:** autor vybral vzhled A a chce detailní živly. V Blenderu vznikl zlatý rám s medailony, tlačítka, lišty a pozadí lávy, vody, lesa a nebe, k tomu návrh načítací obrazovky. Přibyl návod [[Druhý počítač]] a skript `tools/sestavit.sh`.
- **Důkaz:** obrázky v `art/ui-zivly`, náhled `builds/ui/A_detailni.png`. `tools/sestavit.sh` prošel: `279 souboru, 0 nalezu`, build `LocalTest-231950`.
- **Neověřeno:** nic z nového vzhledu ještě není ve hře a obrázky nejsou nahrané. Přenos na druhý počítač nikdo nezkusil.
- **První další krok:** nahrát obrázky se souhlasem autora a předělat hlavní obrazovku, Battle a načítání.

## 2026-12-25 · Vzhled podle živlů a ikony na míru (00:15)

- **Přání autora:** hra působila „rychle sestaveně“, UI bylo nepřehledné a ikony se ke hře nehodily.
- **Výsledek:** klidná hlavní obrazovka bez krabic, modrý večer místo hnědého, 64 vlastních ikon z Blenderu, medailony živlů v rozích oken, mince s tlapkou, v Battle jedna čitelná věta. O lovu vajec mluví jen jeden pruh.
- **Důkaz:** `280 souboru, 0 nalezu`, build `LocalTest-000910`. V Play na PC celý souboj až po výhru a okna z [[Testy#T73 Vzhled podle živlů (stále 0.44.1)|T73]], na simulovaném iPhonu 16 čtyři okna. V konzoli žádná chyba skriptů.
- **Nezávislá kontrola změny** našla a opravili jsme: neviditelný text pozvánky k plácnutí, křížku u dalekohledu a šipky u krmení, film kapitána doma bez vysvětlení, načítání mazlíčků zdržující úvodní obrazovku a nepoužitý kód. V Play je potvrzená barva pozvánky a že úvod zmizí do 6 s od spuštění, ostatní jen ze zdroje.
- **Neověřeno:** skutečný telefon, dva hráči, Dojo, Training, Islands, Sails, závod. Větší písmo v Battle a na kartě mazlíčka po úpravě na telefonu. Obrázek ikon `92349841238375` byl při nahrání ve stavu Reviewing.
- **První další krok:** tři dungeony podle [[Dungeony]].

### Plynulí mazlíčci a dodělané vnitřky oken · 25. 12. ~01:25 (Claude, Play na PC a simulovaném iPhonu 16)
- **Výsledek:** parťák i mazlíčci ve výběhu chodí bez cukání, leží na tlapkách, velcí obcházejí domeček. Cedulky se jmény se nepřekrývají, láva v noci neoslňuje. Vnitřky oken mají obrázky živlů.
- **Důkaz:** `281 souboru, 0 nalezu`, build `LocalTest-011446`. Měření 22 až 25 s u deseti mazlíčků: dřív 88 až 733 cuknutí na mazlíčka, teď 0 až 9, Max Frostnip 27 (pak ještě zjemněno odstupování od plotu, znovu neměřeno). Nohy se hýbou v 99 až 100 % snímků, 60 snímků/s. Schody: 0 trhnutí. Povýšení parťáka: zůstal na místě a poskočil.
- **Nezávislá kontrola** našla čtyři chyby, všechny opravené: parťák po povýšení obíhal hráče, radostný skok neměl výšku, velký mazlíček se u domečku nenechal hladit, jméno viselo nad ještě skrytým mláďetem. První dvě opravy ukázal Play při povýšení, druhé dvě jsou ověřené jen ve zdroji.
- **Neověřeno:** skutečný telefon, dva hráči, [[Testy#T74 Plynulí mazlíčci a klid ve výběhu (stále 0.44.1)|T74]] kroky 7 až 9.
- **První další krok:** tři dungeony podle [[Dungeony]].

### Tři dungeony a král za tři klíče, 0.45.0 · 25. 12. 01:42 (Claude, jen zdroj, autor hrál)
- **Výsledek:** místo 13 etap jsou tři dungeony po deseti patrech. Na Blossom a Frost stojí na nových poloostrovech zahradní dvůr s červenou bránou a ledová pevnost. Okno Battle má záložky míst a krále se třemi klíči. Staré profily se jednou převedou.
- **Důkaz:** `282 souboru, 0 nalezu`, build `LocalTest-014233`. Simulace obtížnosti všech 31 soupeřů přečtená z hotového `Boj.luau`: strážci a král jako dřív, mezi nimi plynule. Výpočet mapy: 41 studů volno. Obě zříceniny vykreslené v Blenderu zvenku i z pohledu kamery souboje.
- **Nezávislá kontrola** nenašla nic, co by hráče zastavilo. Opravené drobnosti: výzva u brány přepne i otevřené okno, chybějící typ `klic`, hlasité moře ve zřícenině, host za zadní zdí zříceniny přestal být hostem.
- **Neověřeno:** celé v Play, tedy souboj ve zříceninách, okno na telefonu i převod uloženého profilu. Strict typy nekontroloval žádný nástroj.
- **Pozor při zveřejnění:** vypnout všechny staré servery, jinak by starý server posunul patra v novém profilu.
- **První další krok:** [[Testy#T75 Tři dungeony a král (0.45.0)|T75]] kroky 3 až 11.

### Nové čisté UI, 0.46.0 · 25. 12. ~03:15 (Claude a 20 pomocníků, Play na PC a simulovaném iPhonu 13)
- **Přání autora:** UI bylo „furt příšerné“ a tlačítka „funny“, chtěl kompletní kontrolu a zlepšit všechno.
- **Výsledek:** všechna okna, hlavní obrazovka, souboj a hlášky mají jeden čistý tmavý vzhled. Kontrola navíc našla, že od přestavby panelu nešlo rybařit: panel na klientovi přepisoval atribut `Rybari`, ve kterém má server id místa. Panel teď používá vlastní atribut `RybarskyPanel`.
- **Důkaz:** `283 souboru, 0 nalezu`, build `LocalTest-030359`. V Play chycený Golden Koi včetně odměny a tabule, osm oken na PC, přesun z mapy, souboj s králem až po prohru, šest obrazovek na telefonu, cesta ze Shopu k pokládání Fire Habitatu. V konzoli žádná chyba skriptů. Fotky jsou v `builds/fotky-ui`.
- **Nezávislá kontrola kódu** porovnala zprávy serveru, nákupy a klávesy s verzí před přestavbou a nenašla ztracenou funkci. Nálezy testu ve hře jsou z větší části opravené.
- **Neověřeno:** skutečný telefon, ovladač, dva hráči, Feeding a Pet Training po poslední úpravě. Strict typy nekontroloval žádný nástroj.
- **První další krok:** [[Testy#T75 Tři dungeony a král (0.45.0)|T75]], souboj v obou zříceninách.

### Hranatí mazlíčci a ikony, první ukázka · 25. 12. ~09:30 (Claude, jen modely a obrázky)
- **Přání autora:** nové UI se líbí, ale mazlíčci a ikony k němu nesedí, předělat celé.
- **Výsledek:** nová stavebnice ze seříznutých kvádrů (`tools/blender/bloky.py`). Cindrake ve čtyřech podobách, čtyři další mazlíčci a 26 ikon, dosazené do okna My Pets a hlavní obrazovky (`art/navrh-ui/Novi-mazlicci-*.png`). Mazlíčci mají stejné názvy dílů jako dnešní modely, aby seděli na pohyby ve hře.
- **Důkaz:** vykreslené obrázky. Na Roblox nic nahrané není a ve hře to nikdo neviděl.
- **První další krok:** souhlas autora se stylem, potom zbylé podoby všech deseti druhů a zbytek ikon.

### Pevné 3D UI a hranatí mazlíčci v celé hře, 0.47.0 · 25. 12. ~10:30 (Claude, Play na PC a simulovaném iPhonu 14)
- **Přání autora:** návrh schválil („wooow yes“), chtěl ho brutálně vyladit: smooth, interaktivní, rychlé a clicky zvuk. Potom hrát na PC a průběžně opravovat.
- **Výsledek:** celá hra má pevná 3D tlačítka, všech deset druhů ve čtyřech podobách a 64 ikon je z hranatých bloků. Nová je i úvodní obrazovka. Nová okna kreslí `client/Desky`, ostatní stejným vzhledem `Styl.deska`.
- **Důkaz:** `289 souboru, 0 nalezu`, build `LocalTest-102206`. V Play prošla všechna okna, postavení výběhu, krmení s proměnou, naučení útoku, rybaření, výhra ve zřícenině na Blossom a prohra s bossem na Frost. Dvanáct oken na simulovaném telefonu bez přetečení. V konzoli žádná chyba skriptů.
- **Nezávislá kontrola kódu** našla jednu chybu: okno Farm padalo při barvení nočního nebe. Opravené a ověřené v Play.
- **Neověřeno:** zvuk poslechem, ovladač, skutečný telefon, dva hráči.
- **První další krok:** [[Testy#T77 Pevná tlačítka a hranatí mazlíčci (0.47.0)|T77]] kroky 8 až 11.

### Mazlíčci se nepropadají do země · 25. 12. ~11:50 (Claude, výpočet v editoru, bez Play)
- **Chyba:** hranatí mazlíčci mají jiné proporce než staří. Při sezení a spánku jim ocas nebo hlava zajely až 6 dílků mřížky (1,5 studu) pod zem, při chůzi tlapky až 1,5 dílku.
- **Výsledek:** `Pohyb.poza` zastaví tělo, hlavu, klepeta i tlapky o zem a ocas se zvedne od kořene. Platí jen pro modely z Blenderu.
- **Důkaz:** `289 souboru, 0 nalezu`, build `LocalTest-114524`. Výpočet přes 40 podob, 14 póz, chůzi a běh: nejhlouběji 0,33 dílku, jen otevřený zobák při jídle.
- **Neověřeno:** jak pózy vypadají, autor právě hrál a okno Studia bylo jeho.
- **První další krok:** [[Testy#T77 Pevná tlačítka a hranatí mazlíčci (0.47.0)|T77]] krok 11 pohledem.

### Jednotný obrys, funkční Farm a méně popisků · 25. 12. ~12:30 (Claude, Play na PC, 1 hráč)
- **Přání autora:** všude stejný obrys, budovy ne jako LEGO, vejce v Shopu nesmí splývat, sekání mimo C, žádné klávesy na tlačítkách, u kopání jen „Dig“, parcely bez cedulí, menší okno Farm, ve kterém jde klikat, a celý projekt na GitHubu.
- **Výsledek:** jeden obrys, seříznutý roh a křížek X ve všech oknech, panelech i štítcích. Obrázky budov a výběhů jsou vykreslené znovu s hranatými výstupky. Okno Farm je menší a klepnutí platí hned.
- **Příčina chyby ve Farm:** kód porovnával popisek tlačítka s jeho textem, který se ale sám přepisuje na velká písmena. Každé překreslení proto znovu spustilo ochranu proti dvojkliku.
- **Při kontrole nalezené a opravené:** sekání mizelo, když přišel parťák s výzvou Pet. Bílé jeviště v Breed, rudé portréty v souboji a text schovaný pod vlastní deskou (rada v krmení, čísla fází, hláška v úkolech, „+N“ u zlata).
- **Důkaz:** `289 souboru, 0 nalezu`, build `LocalTest-122017`. V Play skutečnou myší zasazení, sklizeň a vylepšení farmy, klávesou E šest keřů, výhra v souboji. Okna prohlédnutá na snímcích.
- **Neověřeno:** skutečný telefon, zvuk poslechem, ovladač, dva hráči.
- **První další krok:** [[Testy#T77 Pevná tlačítka a hranatí mazlíčci (0.47.0)|T77]] kroky 8 až 11.
