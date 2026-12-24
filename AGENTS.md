# SIMULATOR · Roblox / Luau

Na začátku přečti [STAV](docs/STAV.md). Další poznámky otevírej podle [rozcestníku](docs/INDEX.md), jen když je potřebuješ. Stejné poznámky jsou v Obsidianu. Upravuj jedinou kopii v `docs/`.

1. Pokud hráč zadá konkrétní úkol, má přednost. Při „pokračuj“ vezmi první dostupný nedokončený bod ze STAV. Ověř v aktuálním kódu, že problém ještě existuje. Respektuj rozpracované změny.
2. Najdi odpovídající scénář v [Testech](docs/Testy.md). U oprav nejprve popiš, jak chybu vyvolat. Řeš nejmenší změnu, která umožní hráči pokračovat. Další nápady ulož do [Nápadů](docs/Nápady.md).
3. Pracuj v `src/` přes Rojo. Zachovej `--!strict`. Hráč vidí angličtinu, s autorem mluv česky. O nákladech, odměnách, časech, vlastnictví a výsledku boje rozhoduje server. Zachovej staré profily.
4. Ověř změnu. Zapiš přesně, zda šlo o kontrolu zdroje, výpočet, build, Play nebo návrat na testovací server. Bez Play nech herní test otevřený. Pokud něco vyžaduje Roblox, pokračuj jiným dostupným bodem.
5. Při předání aktualizuj STAV a přidej do [Deníku](docs/Deník.md) krátký záznam: datum, výsledek, důkaz a první další krok. Nepřepisuj starší záznamy. Publikaci na Roblox provádí autor hry.
