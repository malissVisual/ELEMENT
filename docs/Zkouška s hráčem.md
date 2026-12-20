# Zkouška s hráčem

[[Mozek]] · [[Zážitek ze hry]] · [[Testy|Technické testy]] · [[Deník]]

**Účel** · Play ukáže, jestli hra provede akci. Tady sledujeme, jestli hráč sám dostal chuť něco udělat, rozuměl výsledku a chtěl pokračovat. Níže je připravený scénář. Žádné výsledky od hráčů ještě nezapisujeme bez skutečného pozorování.

## Prvních deset minut

Připrav čistý profil bez passů a vypni vývojářské zkratky. Jednomu člověku dej myš, jinému telefon. Ovládání předem nevysvětluj. Zapisuj krátké výroky a konkrétní kroky bez přezdívek nebo ID účtů.

1. **„Zařiď tady domov pro jednoho mazlíčka.“** Kde hráč klikne poprvé? Vybere si místo, nebo hledá jediné povolené políčko? Jak pozná, že je vejce hotové? Měř čas do chvíle, kdy v ohrádce uvidí mazlíčka.
2. **„Teď si chvíli dělej, co chceš.“** Sleduj první spontánní akci po vylíhnutí. Přijde se podívat? Začne stavět druhý domov? Zůstane stát a hledá další šipku? Neprozrazuj, že tě zajímá přivítání.
3. **„Jak bys ho připravil na souboj?“** Všimne si jídla, farmy a úrovně? Po prohře se zeptej, co zkusí příště. Zapiš přesně, zda viděl nějakou volbu.
4. **„Co bys mi tady chtěl ukázat?“** Nech ho dojít k vybranému místu. Zapiš, jestli vypráví o konkrétním tvorovi, stavbě, úspěchu nebo jen o výši zůstatku.

Pokud se hráč zasekne, nejprve se zeptej „Co teď čekáš, že se stane?“ Po nápovědě může pokračovat. U daného kroku označ, že potřeboval pomoc. Když se během deseti minut nedostane k souboji, zapiš poslední činnost. Neukončuj zajímavé stavění kvůli plnění seznamu.

## Druhý pokus se souostrovím

Na **jiném testovacím profilu** připrav jednoho mazlíčka a dost zlata na Blossom. Dej zadání „Přestěhuj ho na ostrov s květy a dojdi za ním.“ Nezmiňuj tlačítka. Sleduj, jestli hráč rozlišuje mapu a místo, na kterém stojí avatar. Po přechodu se zeptej, co se změnilo. Očekáváme místo navíc a jiný vzhled. Pokud očekává vyšší příjem, poznamenej si, co ho k tomu vedlo.

## Co opravit jako první

| Pozorování | Nejbližší pokus |
|---|---|
| Platba proběhla, domov nebo vejce chybí | Zastav další rozšiřování této funkce, zaznamenej reprodukci a řeš ztrátu dat. |
| Hráč po Place neví, kde je mazlíček | Porovnej okamžitý návrat kamery s krátkým pohledem na cílový pozemek. |
| Hráč splnil úkol, ale nevšiml si, že tvor vyrostl | Zopakuj scénu s čitelnou změnou obrysu a beze změny dalších prvků. |
| Po každém pokynu čeká na další | Po vylíhnutí nech vedle sebe dostupné dvě přirozené možnosti. Pozoruj, co si sám vybere. |
| Hráč si sám přesouvá domovy a zkouší různé cesty | Zachovej volbu. Zjisti, co mu v úpravách vadí, než přidáš další systém. |

## Zápis k opakovanému použití

Zkopíruj do [[Deník|deníku]] pro každý skutečný pokus. Při dalším testu změň jednu věc. Výsledek jediného člověka označ jako konkrétní pozorování.

- **Datum, verze, zařízení, profil a passy** …
- **Zadání a čas do prvního mazlíčka** …
- **První spontánní akce a vlastní slova hráče** …
- **Místo zaváhání, potřebná pomoc a následek** …
- **Co zachovat** …
- **Co změnit při dalším pokusu a podle čeho poznáme zlepšení** …
