# Dungeony

Autor schválil 24. 12. 2026. V kódu od 0.45.0 (25. 12.), v Play zatím neověřeno: [[Testy#T75 Tři dungeony a král (0.45.0)|T75]]. Předloha: dungeony ze Shakes & Fidget.

## Co hráč uvidí
- Tři dungeony po deseti patrech: **aréna** na Farmlandu, **zřícenina** na Blossom, **zřícenina** na Frost. Další se otevře, když hráč vlastní ten ostrov, a bojuje se přímo v něm.
- Boss na 10. patře dá vejce, trofej a klíč. První výhra na každém patře dá zlato.
- Král pustí jen se všemi třemi klíči. Bojuje se s ním v aréně.
- Po prohře jde bojovat hned znovu.
- Okno Battle ([[Náš styl UI]]): vlevo čtyři karty míst (král má tři klíče), nahoře cesta deseti pater, uprostřed oba týmy proti sobě, dole výběr týmu, odměna a zelené Fight.

## Hotovo, když
1. Nový hráč vyhraje patra 1–10 v aréně a dostane vejce, trofej a klíč.
2. Zříceniny na Blossom a Frost se otevřou jen s ostrovem a boj proběhne v nich.
3. Král pustí jen se třemi klíči.
4. Po prohře jde bojovat hned.
5. Staré profily si nechají poražené bosse a koruny.

## Data
- Profil: `dungeony = {0..10, 0..10, 0..10}`, `kralPadl`, značka `pribeh = 2`. `patro` je jen počet poprvé poražených soupeřů (0 až 31), `kral` jsou koruny z odvet.
- Číslo soupeře uvnitř hry: `10 * (dungeon - 1) + patro`, král je 31.
- Převod starého profilu (`Boj.zPribehu`, jednou): strážce poražený na 4, 8 a 12 = 10/10 s klíčem, zkoušky mezi nimi 2, 5 nebo 7 pater, 13 = poražený král a koruny zůstanou.
- `SoubojStart` posílá tým a číslo dungeonu, server ověří ostrov, klíče i arénu.

## Rozhodnutí o číslech
- Strážci a král jsou stejně silní jako dřív, patra mezi nimi rostou plynule (simulace 25. 12.).
- Opakovaný strážce dává desetinu zlata, protože jde porazit pořád dokola. Král čtvrtinu jako dřív.
- Gemy: 1 na 3., 6. a 9. patře, strážce 3, král 5. Dohromady stejně jako za 13 etap.

## Kde to je v kódu
- **Pravidla:** `shared/Boj.luau` (tabulka `PATRA`, `otevreny`, `dalsi`, `doporuceny`), zvláštní útoky `Utoky.luau`, souboj `server/Systems/Souboje.luau`.
- **Svět:** `shared/Zriceniny.luau` vzhled, místo `Obrys.ZRICENINA`, stavbu a trofeje dělá `server/Systems/Pribeh.luau`. Jména modelů, ve kterých se bojuje, jsou v `Arena.MODELY`.
- **Okno:** `client/OknoBoj.luau`, cesta pater a klíč `Controllers/CestaPribehu.luau`, výsledek `VysledekSouboje.luau`, výzva u bran `Controllers/ArenaVyzva.luau`.
