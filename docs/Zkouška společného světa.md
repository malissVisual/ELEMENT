# Zkouška společného světa

[[Přístav přílivu|Mapa a obrázek]] · [[Píseň dvou břehů|Pravidla]] · [[Vlajky a návraty|Postup]] · [[Plán]] · [[Čísla]]

## První hratelný pokus pro Clauda

Cílem je zjistit, zda se **dva hráči najdou, odpovědí si vlastním pohybem a chtějí si vyměnit role**. Konkrétní řešení s varhanami je výtvarný a herní návrh. Ověření dosavadních funkcí 0.21.0 nech v [[Testy|původních testech]]. Zde zapisuj až výsledky pokusu s přístavem.

### S1 Setkání

- [x] **19. 12., 0.22.0, Play:** molo, varhany, čtyři desky, Harbor a Home fungují. Původní zadání: Založ na jedné mapě provizorní dřevěné molo, tři nápadné píšťaly, čtyři desky s reliéfem, cestu z domova na molo a zpět. Pro první pokus stačí okamžité přemístění avatara na stejném serveru. Není nutné stavět celý člun.
- [ ] Spusť server se dvěma klienty. Každý zná svůj domov. Oba se dostanou na stejné molo, vidí druhou postavu, její mávnutí a krok. Přechod do Build při návštěvě nesmí dovolit práci na cizím pozemku.
- [ ] **19. 12., 0.22.0:** na molu má kamera pevný směr k varhanám pro každého (ověřeno s jedním klientem, dva chybí). Zkontroluj, zda se po vstupu na veřejnou plochu sjednotí orientace obou kamer. Současný pohled je odvozený od vlastního ostrova. Na molu mají oba vidět stejnou levou a pravou stranu, aniž kamera pootočí avatarovi směr uprostřed kroku.
- [ ] Ověř v mobilním náhledu dosah tlačítka a současnou viditelnost obou postav, čtyř desek i dalšího kroku. Po **Home** se vrátí původní kamera a postava na vlastní bezpečné místo.

### S2 Odpověď

- [ ] **19. 12., 0.22.0:** sólo s kolem prošlo v Play (Sun → Wave → Star, zápis do profilu). Ve dvou zatím nezkoušeno. Přehraj ve dvou vzor slunce → vlna → mušle podle [[Píseň dvou břehů]]. Oba klienti vidí shodné pořadí, dva různé hlasy a stejný výsledek. Zopakuj se stejným začátkem a hvězdou místo mušle. Rozdíl musí být vidět i bez zvuku.
- [ ] Nech na desce stát diváka, přeběhni přes nesprávný znak, přeruš hru v půlce a opusť server při třetím tónu. Cizí pohyb nesmí změnit skladbu, správné kroky zůstávají a druhý hráč může dohrát s kolem.
- [ ] Na serveru drž pořadí, roli, účastníky a dokončení. Ověř vstup skutečné postavy na desku a vlastnictví společníka. Odměnu zapiš hráči za jeho dokončený výkon nejvýše jednou za dané kolo. Pohyb světla a zvuk může přehrát klient podle stavu serveru.

### S3 Důvod k návštěvě

- [ ] Ověř nejprve dva hotové vzory plachty. Po návratu domů oba vidí na pozvaném ostrově stejný aktivní motiv a mohou přehrát vystavenou melodii. Přepnutí motivu nemění zlato, XP ani obsah výběhu.
- [ ] Host se vrátí domů, odmítne pozvánku, zkusí znovu vstoupit na uzavřený ostrov a zažije odchod hostitele. Zkontroluj také příchod nového hráče na uvolněné místo. Staré oprávnění hosta musí zaniknout.
- [ ] Zvlášť ověř návrat na novém serveru s uloženým testovacím profilem. Dočasný profil bez ukládání nedokáže prokázat trvalý zápis. Změna čísla ostrova nesmí změnit vlastnictví vlajky. Aktivní návštěvy a rozehraná kola se nepřenášejí.

### S4 Má smysl obsah rozšířit?

Dva lidé bez hlasového hovoru dostanou nezávisle zadání „Zjisti, co se dá na molu dělat s někým dalším.“ Neukazuj jim návod mimo hru. Po prvním pokusu jim nech dvě minuty úplné volnosti.

| Pozorování | Co ověřit v dalším pokusu |
|---|---|
| Jeden druhého vůbec nenajde | Uprav místo výstupu, pohled kamery nebo cestu k přístavu. |
| Vidí se, ale oba čekají | Ukaž přímo na desce, kdo právě hraje. Mazlíček může předvést první krok. |
| Odpoví si, ale nikdo nepozná, co přidal druhý | Přehraj poslední znak samostatně jeho hlasem a zvýrazni stejný tvar na plachtě. |
| Hned zopakují stejnou trasu jen kvůli počítadlu | Ukaž před další hrou alternativní konec a jeho viditelný výsledek. |
| Vymění si role, dobrovolně se navštíví nebo přivedou jiného tvora | Zapiš přesně, která činnost je zaujala. Pak rozpracuj sadu vzorů a ověř skupinu až osmi lidí. |

### Při zkoušce zapiš

Datum, verzi, zařízení, počet hráčů, čas k prvnímu setkání, čas k první společné odpovědi, první samostatnou volbu po dokončení, zda přišla návštěva a co hráči chtějí zkusit příště. Uveď, jestli reagovali na sebe, nebo na pokyn testujícího. Při dalším setkání ověř, k čemu se skutečně vrátili.
