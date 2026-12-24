# SIMULATOR

Společná pravidla a postup pro tuto hru jsou v @AGENTS.md

## Pravidla autora (od 24. 12. 2026)

- **Začátek:** přečti `docs/STAV.md`. Další poznámky otevírej podle `docs/INDEX.md`, jen když je potřebuješ.
- **Nejasnosti:** na důležité se zeptej, drobnosti rozhodni sám.
- **Rozsah:** nejjednodušší řešení, měň jen to, co souvisí s úkolem.
- **Subagenti:** větší úkol rozděl a nezávislé části zadej souběžně. Každému napiš cíl, potřebné soubory a co má vrátit. Dva agenti nesmí zároveň měnit stejné soubory. Malé úkoly dělej sám.
- **Hotovo:** před začátkem řekni, jak se pozná, že je hotovo. Na konci to ověř a ukaž výstup. Větší změny nech zkontrolovat novým subagentem.
- **Konec úkolu:** aktualizuj `docs/STAV.md`, přidej krátký záznam do `docs/Deník.md` a řekni autorovi, ať dá `/clear`.

## Technické zásady

- **Kde co je:** mapa oblastí a souborů je v `docs/Mozek.md`, část „Kde hledat v kódu“.
- **Profil:** nový údaj patří do typu, výchozího profilu i načítání v `server/Systems/Data.luau`. Po změně volej `Data.zmeneno`, zlato a gemy přidávej přes `Data.pridat*`.
- **Vejce:** přiděluje jen `Tvorove.datVejce`.
- **Kontrola:** `py -3 -I tools/luau_check.py` před buildem i commitem, nejvýš 200 `local` na soubor.
- **Podklady:** než změníš vzhled, UI nebo obtížnost, otevři k tomu poznámku podle `docs/INDEX.md`.
