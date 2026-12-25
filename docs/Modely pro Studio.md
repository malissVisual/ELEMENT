# Modely pro Studio · Element Isles

## Hranatí mazlíčci z Blenderu (od 0.47.0, platí)

1. Stavebnice ze seříznutých kvádrů je `tools/blender/bloky.py`, druhy jsou v `tools/blender/pevni/<druh>.py`. Výstup jde do `builds/modely-bloky/<druh>`.
2. ID nahraných dílů jsou v `tools/blender/nahrane.json`, šablony `src/shared/PetiModely/*.model.json` z nich složí `py -3 -I tools/peti_modely.py`.
3. Díly mají stejná jména jako u hladkých modelů, proto na ně sedí pohyby ve hře.

## Hladcí mazlíčci z Blenderu (24. 12. 2026, ve hře už nejsou)

1. Tvar druhu je v `tools/blender/peti_<druh>.py`, společné tvary v `mazlici.py` a `pomoc_*.py`. Spuštění: `blender --background --factory-startup -t 6 --python tools/blender/peti_X.py`. Výstup jde do `builds/modely/<druh>`.
2. Po souhlasu autora se modely nahrají na Roblox. ID a velikosti dílů jsou v `tools/blender/nahrane.json`.
3. `py -3 -I tools/peti_modely.py` z nich složí šablony `src/shared/PetiModely/*.model.json`.
4. Hra je staví v `StudsPets.create`. Roblox při nahrání otočí síť čelem dozadu, proto je tam půlobrat.

## Starší mazlíčci ve stylu studs (záloha, když šablona chybí)

Od 0.30.0 používá hra modely z `src/shared/StudsPets.luau`. Otevři [StudsShowcase.rbxl](../builds/Element-Isles-0.30.0-20261220-032418/StudsShowcase.rbxl) ve Studiu a spusť Play. Ve čtyřech domovech je jedenáct mazlíčků včetně Cindraka na úrovni 1 i 10. Postup se neukládá. Ukázku obnoví `python tools/studio_test.py cesta/k/rojo.exe --pets`.

![[Studs-pets.png]]

Náhled z Blenderu vychází ze stejných souřadnic a barev kostek jako hra. Má vlastní světlo a podstavce. Příkaz `blender -b --factory-startup --python-exit-code 1 --python tools/studs_preview.py` zkontroluje návaznost dílů, výšku i ID a obnoví náhled.

## Původní galerie TideKit

**Nejrychlejší prohlídka** · Otevři [TideGallery.rbxl](../art/TideKit/TideGallery.rbxl) ve Studiu v samostatném okně a spusť Play. Šipky procházejí 63 modelů. **Overhead** přepne kameru nahoru, **Walk** ukáže celou sadu v měřítku postavy a **Inspect** vrátí vybraný kus. Galerie neobsahuje herní profil ani ukládání. Pro hru použij projekt v kořeni.

## Deset druhů a jejich vejce

První řada začíná čtyřmi základními druhy. Od fialového Vapurra dál jde o křížence. Nahoře na vejci se opakuje znak dospělého tvora. Puddlefin má dvojitou ploutev, Mossback lístky a Voltail blesk. Stejný motiv necháme i při případném přejmenování.

![[Tide-pets.png]]

![[Tide-eggs.png]]

Následující pohled z 55° přibližuje zjednodušené díly pro Roblox. Oči míří lehce nahoru. Obrázky Tide jsou rendery v Blenderu. Skutečné světlo, štítky a velikost na mobilu zkontroluj v Play.

![[Tide-top.png]]

## Domovy a přivítání

![[Tide-homes.png]]

Živel určuje podklad i drobnou dekoraci podél zadního okraje. Domov má stejnou výšku u všech živlů. Kříženec přebírá prostředí prvního živlu. Tyto vizuální varianty nemění výdělek ani vlastnosti hráčů.

V galerii se v režimu **Walk** přibliž k mazlíčkovi zepředu. Otočí se, poskočí a vrátí se na místo. Efekt z `Pozdrav.luau` běží jen na klientovi. Když stojíš na místě, tvor pozdrav neopakuje. V samotné hře se pohyb zastaví při otevření stavby.

## Záběry ze Studia od Clauda

Stav 0.22.0 před doplněním dekorací výběhů a zmenšením jmenovek.

*(staré snímky smazány 24. 12.)*

## Co hráči uvidí společně

Mušle z líhně se opakuje na varhanách. Mosazný lem a tyrkys propojují oba objekty. Člun doprovází hráčovu vlajku.

![[Tide-props.png]]

První tón určí znak, druhý lem a třetí střih cípu. Opakování stejného tónu hned za sebou je vyloučeno. Hráč si může podle vlajky druhého zkusit složit stejnou melodii.

![[Tide-flags.png]]

## Použití ve hře

Vše leží v [art/TideKit](../art/TideKit/). Pro hru slouží kopie modulů v `src/shared`. Každý modul vrací přes `create(id, floor, scale)` model bez rodiče, při chybném ID vrací nil. Počátek je u podlahy, čelo směrem k lokálnímu −Z. Díly jsou ukotvené a bez kolizí, dotyků a dotazů. Ovládání patří výběhu nebo podstavci.

| Modul | Klíče | Účel |
| --- | --- | --- |
| TideKit | ohnivy, vodni, zemni, vzdusny, para, lava, blesk, priroda, led, pisek | Stejná ID jako v Druhy. Díl Head nese jmenovku. |
| HarborKit | egg_ + ID druhu, hatchery, organ, skiff | Dno pro vejce je 1,2 studu nad spodkem líhně při měřítku 1. |
| HomeKit | Ohen, Voda, Zeme, Vzduch | Výška podstavce 0,3 studu. Model umísti přímo na trávu výběhu. |
| FlagKit | např. slunce-vlna-musle | Výška 7,375 studu. Látka od žerdi pokračuje k místnímu −X. |

**Úpravy** · Souborům .rbxmx stačí vložení do prázdné scény. Ve hře se modely skládají z místních dílů bez externích ID. `TideKit.blend`, `HarborKit.blend` a `Mesh/` obsahují podrobnější statické modely bez kostry. Pro každý z 23 objektů je tam FBX i GLB s vloženou paletou. Vlajky vznikají kombinací dílů přímo ve hře. Před nasazením meshů porovnej osy, velikost, materiál a oprávnění vlastníka hry.

**Obnova sady** · Uprav `forms.py` nebo `props.py`. V adresáři sady spusť v Pythonu s NumPy `native.py`, `flags.py` a `homes.py`. Zkontroluj rozdíly oproti kopiím v projektu. Galerii sestaví `rojo build gallery.project.json -o TideGallery.rbxl`. Náhledy obnoví Blender 5.2 příkazem `blender -b --factory-startup --python build.py -- pets` a postupně režimy `props`, `top`, `eggs`, `flags` a `homes`. Režimy pets a props přepíší exporty a zdrojové scény. Zpětný import a kontrolu geometrie provede `blender -b --factory-startup --python verify.py`. Výsledky jsou ve `verified.json`. Kontrolu propojení s hrou, množiny ID a rozměrů spustí `python check.py` v úplném projektu.

## Volitelný podklad pro Higgsfield

Použij až s aktuálním záběrem ze Studia a s obrázkem mazlíčků jako druhou referencí. Nejprve ověř, zda generování čerpá kredity. Návrh pro jeden široký náhled hry zní takto.

> Use the supplied in-game harbor screenshot as the scene and camera reference. Keep the actual wooden platform, four floor signs, playable avatars and shell organ exactly where they are. Frame the two players answering each other across the pads. Put the orange fan-crested Cindrake and teal-finned Puddlefin from the model sheet in the two lower corners as small framing portraits. Match the simple rounded geometry and painted cream, brass and turquoise palette. Keep silhouettes readable at phone size. No words, UI, logos, invented rewards or extra buildings. Landscape 16:9.

Navazuje na [[Spolupráce do vydání]] a [[Zkouška společného světa]].
