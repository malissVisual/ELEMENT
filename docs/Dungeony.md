# Dungeony

Autor schválil 24. 12. 2026. Kód ještě není. Předloha: dungeony ze Shakes & Fidget.

## Co hráč uvidí
- Tři dungeony po deseti patrech: **aréna** na Farmlandu, **zřícenina** na Blossom, **zřícenina** na Frost. Další se otevře, když hráč vlastní ten ostrov, a bojuje se přímo v něm.
- Boss na 10. patře dá vejce, trofej a klíč. První výhra na každém patře dá zlato.
- Král ve věži pustí jen se všemi třemi klíči.
- Po prohře jde bojovat hned znovu.
- Okno Battle ve světlém stylu ([[Náš styl UI]]): tři záložky míst a záložka krále se třemi klíčovými dírkami, cesta deseti pater, zelené Fight, dole výběr týmu.

## Hotovo, když
1. Nový hráč vyhraje patra 1–10 v aréně a dostane vejce, trofej a klíč.
2. Zříceniny na Blossom a Frost se otevřou jen s ostrovem a boj proběhne v nich.
3. Král pustí jen se třemi klíči.
4. Po prohře jde bojovat hned.
5. Staré profily si nechají poražené bosse a koruny.

## Návrh dat
- Postup je v každém dungeonu zvlášť: nové pole `dungeony = {0..10, 0..10, 0..10}` a příznak krále. Patří do typu, výchozího profilu i načítání v `Data.luau`.
- Pořadí patra pro sílu soupeře: `10 * (dungeon - 1) + patro`, král je 31.
- `patro` v profilu zůstane. Převod starého profilu: strážce poražený na 4, 8 a 12 znamená 10/10 s klíčem, zkoušky mezi nimi poměrně, 13 znamená poražený král a koruny zůstanou. Převod proběhne jednou.
- `SoubojStart` pošle číslo dungeonu, server ověří ostrov, patro a klíče.

## Kde to je v kódu
- **Pravidla:** `shared/Boj.luau` (ETAPY má teď 13 etap, KAPITOLY, POMOCNICI, TYM = 3), `server/Systems/Souboje.luau`, `Pribeh.luau`, `Data.luau` (`pribeh`, `patro`), `Tvorove.luau`, `Uklid.luau`, `Ukoly.luau`.
- **Klient, který čte `patro`:** OknoBoj, CestaPribehu, VysledekSouboje, PruhSouboje, RadaSouboje, RadyNovinek, Hud, Milnik, Odemceni, ArenaVyzva. Seznamy DVERE jsou v `Sber.luau` a `Naradi.luau`. Kontrolu `bojuje()` má Partak, Prisery, Rybareni, plameny Pohyby a Zapas.
- **Místo pro stavby:** `shared/Arena.luau` umí `Arena.postavit(rodic, misto)`, půdorys 22 × 22, brána k −Z. Zříceniny patří na poloostrov ve vzdálenosti 80 až 82 od středu ostrova, poloměr volna kolem 17. Vyhnout se stromům, hoře s třešní nebo ledem (0, 84, poloměr 30), mostům (poloměr 34), iglú (2,27 rad) a tučňákům (2,52 až 2,76 rad). Střed Blossom je (−85, 153), Frost (85, 153).
- **Věž krále:** `Dvur.hrad(povrch)` na (−30, −42).
