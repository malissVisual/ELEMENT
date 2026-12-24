--!strict
-- Obrazky ikon jako mrizky 16 x 16, kresli je Obrazky.nastav. Tecka je pruhledna, znaky barev jsou v Obrazky (barvy).
-- Nova ikona: jeden velky predmet pres celou plochu, 2 az 4 barvy, svetly a tmavy ton, kolem cele siluety obrys #.
-- Detail mensi nez 2 x 2 pixely v malem cipu zmizi. Hlidej 16 radku po 16 znacich.
local V: { [string]: string } = {}

-- kladivo
V.Build = [[
..........####..
...#######wwww#.
..#wwwwwwwwwwww#
.#wwwwwwwwwwwww#
#wwssssssssssss#
#wss##ooaasssss#
#ws#.#ooaaskkk#.
.##..#ooaa####..
.....#ooaa#.....
.....#ooaa#.....
.....#ooaa#.....
.....#ooaa#.....
.....#ooaa#.....
.....#ooaa#.....
.....#aaaa#.....
......####......]]
-- stanek s vejcem
V.Obchod = [[
..############..
.#rrrwwrrwwrrr#.
.#rrrwwrrwwrrr#.
#rrrrwwrrwwrrrr#
#rrrrwwrrwwrrrr#
#rrrrwwrrwwrrrr#
#ppppssppsspppp#
.##############.
.#t####ww####t#.
.#t###wwww###t#.
.#t###wwww###t#.
.#t###wwss###t#.
.#tttttttttttt#.
.#tttttttttttt#.
.#aaaaaaaaaaaa#.
..############..]]
-- mrkev
V.Farma = [[
..##...##...##..
.#gg#.#ll#.#gg#.
.#ggl#llll#lgg#.
..#gglllllggg#..
...#gggllggg#...
..#yooooooooo#..
..#yooooooooo#..
..#yoooooaaao#..
...#yooooooo#...
...#yaaaoooo#...
....#yooooo#....
....#yoooaa#....
.....#yooo#.....
.....#yooo#.....
......#oo#......
.......##.......]]
-- tlapka (My Pets)
V.Sbirka = [[
....###..###....
...#www##www#...
...#www##www#...
.###www##www###.
#ww#www##www#ww#
#ww#sss##sss#ww#
#www########www#
#www##wwww##www#
#sss#wwwwww#sss#
.###wwwwwwww###.
..#wwwwwwwwww#..
..#wwwwwwwwww#..
..#wwwwwwwwww#..
..#swwwsswwws#..
...#sss##sss#...
....###..###....]]
-- zkrizene mece
V.Souboj = [[
.###........###.
#www#......#www#
#wwww#....#wwww#
.#wwww#..#wwww#.
..#wwww##wwww#..
...#sww#wwww#...
....#s#wwww#....
.....#wwww##....
.#..#wwww#ww#.#.
#y##wwws#www##y#
#yy#wws##sww#yy#
.#yyws#..#swyy#.
..#yyy#..#yyy#..
.#aayyy##yyyaa#.
#aaa##y##y##aaa#
.###..#..#..###.]]
-- zlata hvezda (urovne, jiskry, dlazdice Passes pres Passy)
V.Hvezda = [[
.......##.......
......#yy#......
......#yy#......
.....#wyyy#.....
.#####wyyy#####.
#yyyyywyyyyyyyy#
#yywwyyyyyyyyyo#
.#yywyyyyyyyyo#.
..#yyyyyyyyyo#..
...#yyyyyyyo#...
...#yyyyyyyo#...
..#yyyyyyyyyo#..
..#yyyyyyyyyo#..
.#yyyyo##oyyyo#.
.#yoo##..##ooo#.
..###......###..]]
-- vstupenka s hvezdou
V.Listek = [[
................
................
.##############.
#uuuuuuyyuuuuuu#
#uuuuuuyyuuuuuu#
#uuuuuyyyyuuuuu#
.#uuyyyyyyyyuu#.
..#uuyyyyyyuu#..
..#uuuyyyyuuu#..
.#uuuuyyyyuuuu#.
#uuuuyyuuyyuuuu#
#uuuuyuuuuyuuuu#
#vvvvvvvvvvvvvv#
.##############.
................
................]]
-- srdce
V.Krizeni = [[
...###....###...
..#rrr#..#rrr#..
.#rrrrr##rrrrr#.
#rrwwrrrrrrrrrr#
#rwwrrrrrrrrrrr#
#rwrrrrrrrrrrrp#
#rrrrrrrrrrrrrp#
#rrrrrrrrrrrrpp#
.#rrrrrrrrrrpp#.
..#rrrrrrrrpp#..
...#rrrrrrpp#...
....#rrrrpp#....
.....#rrpp#.....
......#pp#......
.......##.......
................]]
-- brana s mecem
V.Arena = [[
.###........###.
#rrr#......#rrr#
#rr###.##.###rr#
#ww#ww#ww#ww#ww#
#wwwwwwwwwwwwww#
#wwwwwwwwwwwwww#
#ssssssssssssss#
#wwww######wwww#
#www###cc###www#
#www###cc###www#
#www###cc###www#
#www##yyyy##www#
#www###aa###www#
#www###aa###www#
#sss########sss#
.###........###.]]
-- domek se srdcem
V.Chovna = [[
.......##.......
......#oo#......
.....#oooo#.....
....#oooooo#....
...#oooooooo#...
..#oooooooooo#..
.#oooooooooooo#.
#aaaaaaaaaaaaaa#
.#wwwrrwwrrwww#.
.#wwrrrrrrrrww#.
.#wwrrrrrrrrww#.
.#wwwrrrrrrwww#.
.#wwwwrrrrwwww#.
.#wwwwwrrwwwww#.
.#ssssssssssss#.
..############..]]
-- most pres vodu
V.Most = [[
...##......##...
..#oo#....#oo#..
.#yooy#..#yooy#.
#yyooyy##yyooyy#
#y#oo#yyyy#oo#y#
.##oo##yy##oo##.
.##oo######oo##.
#tttttttttttttt#
#aaaaaaaaaaaaaa#
.##oo######oo##.
..#oo#....#oo#..
.##oo######oo##.
#cccccbbbcccbbb#
#bbbbbbbbbbbbbb#
.##############.
................]]
-- hnizdo se tremi vejci (okno Nests)
V.Hrad = [[
.......##.......
......#ww#......
...#.#wwww#.#...
..#c#wwwwww#l#..
.#cc#wwwwww#ll#.
#ccc#wwwwww#lll#
#ccc#wwwwww#lll#
#ccc#wwwwws#llg#
#bcc#wwwwss#lgg#
#tttttttttttttt#
#taattttaattttt#
#tttttaattttaat#
.#aattttttttaa#.
..#aaaaaaaaaa#..
...##########...
................]]
-- hnizdo s jednim puntikatym vejcem
V.Hnizdo = [[
.......##.......
......#ww#......
.....#wwww#.....
....#wwwwww#....
....#wwwwww#....
...#wwwuuwws#...
...#wwwuuwws#...
...#uuwwwwws#...
.###uuwwuuss###.
#ttt#wwwuus#ttt#
#tttttttttttttt#
#taattttaattttt#
#tttttaattttaat#
.#aattttttttaa#.
..#aaaaaaaaaa#..
...##########...]]
-- mince
V.Zlato = [[
.....######.....
...##yyyyyy##...
..#yyyyyyyyyy#..
.#yyoooooooyyy#.
.#yoowwyyyyooy#.
#yyowwyyyyyyoyy#
#yyowyyooyyyoyy#
#yyowyyooyyyoyy#
#yyoyyyooyyyoyy#
#yyoyyyooyyyoyo#
#yyoyyyyyyyyoyo#
.#yooyyyyyyooo#.
.#yyoooooooyoo#.
..#yyyyyyyooo#..
...##oooooo##...
.....######.....]]
-- diamant
V.Gemy = [[
................
...##########...
..#wwccccccbb#..
.#wwwccccccbbb#.
#wwwccccccccbbb#
#wwcccccccccbbb#
.##############.
#ccccbbbbbbjjjj#
.#cccbbbbbbjjj#.
..#cccbbbbjjj#..
...#ccbbbbjj#...
....#cbbbbj#....
.....#cbbj#.....
......#bj#......
.......##.......
................]]
-- susenka (svacina ze stanku)
V.susenka = [[
................
.....######.....
...##tttttt##...
..#ttkkttttwt#..
.#tttkktttttwt#.
.#ttttttttkktt#.
#tttttttttkktta#
#tkktttttttttta#
#tkktttkkttttaa#
#ttttttkkttttaa#
#tttttttttkktaa#
.#ttttttttkkaa#.
.#atkktttttaaa#.
..#akkaaaaaaa#..
...##aaaaaa##...
.....######.....]]
-- jahoda (jidlo i plodina Berries)
V.bobule = [[
.......##.......
...##.#gg#.##...
..#gg#gggg#gg#..
..#ggggllgggg#..
.#rrgggllgggrr#.
#rrrrrggggrrrrr#
#rwwrrrrrrryyrr#
#rwrryyrrrrrrrp#
#rrrrrrrrrrrrrp#
.#rrrrrryyrrpp#.
.#ryyrrrrrrryp#.
..#rrrrrrrrpp#..
...#rrryyrpp#...
....#rrrppp#....
.....##pp##.....
.......##.......]]
-- kus melounu
V.meloun = [[
.......##.......
......#rr#......
......#rr#......
.....#rrrr#.....
.....#r#rr#.....
....#rrrrrr#....
....#rrr#rr#....
...#rrrrrrrr#...
...#r#rrrr#r#...
..#rrrr#rrrrr#..
.#rr#rrrrr#rrr#.
.#rrrrrrrrrrrr#.
#wwwwwwwwwwwwww#
#llllllllllllll#
.#gggggggggggg#.
..############..]]
-- dyne
V.dyne = [[
................
........##......
.......#gg#.....
......#ggg#.....
...####gg####...
..#oooyyyyooo#..
.#ooaoyyyyoaoo#.
#oooaoyyyyoaooo#
#ooaooyyyyooaoo#
#ooaooyyyyooaoo#
#ooaooyyyyooaoo#
#oooaoyyyyoaooo#
.#ooaoyyyyoaoo#.
..#aaaooooaaa#..
...##########...
................]]
-- kukurice
V.kukurice = [[
.......##.......
......#yy#......
.....#yyyy#.....
.....#oyoy#.....
....#yyyyyy#....
....#yoyoyo#....
.#..#yyyyyy#..#.
#l#.#oyoyoy#.#g#
#ll##yyyyyy##gg#
#lll#yoyoyo#ggg#
.#lllyyyyyyggg#.
.#llllyyyygggg#.
..#llllyygggg#..
...#llllgggg#...
....##llgg##....
......####......]]
-- Starfruit
V.hvezda = [[
......#.##......
.....#l#gg#.....
.....#llgg#.....
......#gg#......
......#uu#......
.#####wuuu#####.
#uuuuuwuuuuuuuu#
#uuwwuuuuuuuuuv#
.#uuwuuuuuuuuv#.
..#uuuuuuuuuv#..
...#uuuuuuuv#...
..#uuuuuuuuuv#..
..#uuuuuuuuuv#..
.#uuuuv##vuuuv#.
.#uvv##..##vvv#.
..###......###..]]
-- konev (Sprinkler)
V.Kropeni = [[
........####....
.......#jjjj#...
.###..#jj##jj#..
#www#.#j####j#..
.#ww##bbbbbbbb#.
.#wbb#cbbbbbbbj#
#c#bb#cbbbbbb#j#
.##bbbcbbbbbb#j#
#c##bbcbbbbbbjj#
.#.#bbcbbbbbbj#.
#c#.#bcbbbbbb#..
.#...#cbbbbbb#..
.....#cbbbbbb#..
.....#jjjjjjj#..
......#######...
................]]
-- klicek v hline (Rich Soil)
V.Puda = [[
..##.......##...
.#ll#.....#gg#..
#llll#...#gggg#.
#lllll#.#ggggg#.
.#lllll#ggggg#..
..##lllgggg##...
....###gg##.....
.....##gg##.....
...##aaggaa##...
..#aattaaaaaa#..
.#aaaaaaattaaa#.
#aaaaaaaaaaaaaa#
#attaaattaaatta#
#aaaaaaaaaaaaaa#
.##############.
................]]
-- strasak v klobouku
V.Strasak = [[
......####......
.....#yyyy#.....
....#yyyyyy#....
.####rrrrrr####.
#yyyyyyyyyyyyyy#
.#oooooooooooo#.
..##tttttttt##..
...#t##tt##t#...
...#t##tt##t#...
...#tttootttt#..
...#t#tttt#t#...
...#tt####tt#...
.####tttttt####.
#yyyrrrrrrrryyy#
#yyyrrrrrrrryyy#
.##############.]]
-- plachetnice na vode
V.Pristav = [[
........#.......
.......#a#......
......#wa##.....
.....#wwarr#....
....#wwwarrr#...
...#wwwwarrrr#..
..#wwwwwarrrrr#.
.#wwwwwwarrrrrr#
.#ssssssapppppp#
.#######a######.
#tttttttttttttt#
.#aaaaaaaaaaaa#.
.##aaaaaaaaaa##.
#cccbbcccbbcccb#
#bbbbbbbbbbbbbb#
.##############.]]
-- domek
V.Domu = [[
.......##..##...
......#rr##aa#..
.....#rrrr#aa#..
....#rrrrrraa#..
...#rrrrrrrra#..
..#rrrrrrrrrr#..
.#rrrrrrrrrrrr#.
#pppppppppppppp#
.#wwwwwwwwwwww#.
.#wbbbwwwaaaww#.
.#wbbbwwwaaaww#.
.#wbbbwwwaaaww#.
.#wwwwwwwaaaww#.
.#sssssssaaass#.
..############..
................]]
-- lod s velkou plachtou se znakem (Sails)
V.Plachty = [[
.......##.......
...####aa####...
..#aaaaaaaaaa#..
..#wwwwrrwwww#..
..#wwwwrrwwww#..
.#wwrrrrrrrrww#.
.#wwwrrrrrrwww#.
.#wwwwrrrrwwww#.
#wwwwrrwwrrwwww#
#wwwwwwwwwwwwww#
#sssss#aa#sssss#
#a#####aa#####a#
#aattttttttttaa#
.#aaaaaaaaaaaa#.
..#aaaaaaaaaa#..
...##########...]]
-- visaci zamek
V.Zamek = [[
.....######.....
....#ssssss#....
...#ssssssss#...
..#sss####sss#..
..#sss#..#sss#..
..#sss####sss#..
.#yyyyyyyyyyyy#.
.#ywwyyyyyyyyo#.
.#ywyy####yyyo#.
.#yyyy####yyyo#.
.#yyyyy##yyyyo#.
.#yyyyy##yyyyo#.
.#yyyyyyyyyyyo#.
.#oooooooooooo#.
..############..
................]]
-- presypaci hodiny
V.Cas = [[
..############..
.#tttttttttttt#.
.#aaaaaaaaaaaa#.
..#wwwwwwwwww#..
..#wyyyyyyyyw#..
...#yyyyyyyy#...
....#yyyyyy#....
.....#wyyw#.....
.....#wyyw#.....
....#wwyyww#....
...#wwwyywww#...
..#wwwyyyywww#..
..#wyyyyyyyyw#..
.#tttttttttttt#.
.#aaaaaaaaaaaa#.
..############..]]
-- plamen
V.Ohen = [[
.......#........
......#r#.......
......#rr#......
.....#rrrr#.....
...#.#rrrrr#....
..#r#rrrrrr#.#..
.#rr#rrroorr#r#.
.#rrrrooooorrr#.
#rrrrooyyoorrrr#
#rrrooyyyyoorrr#
#rrrooyyyyoorrr#
#rrooyywwyyoorr#
.#roooywwyooor#.
..#oooywwyooo#..
...##oyyyyo##...
.....######.....]]
-- kapka
V.Voda = [[
.......##.......
......#cc#......
......#cc#......
.....#cccb#.....
.....#cccb#.....
....#ccccbb#....
...#cccccbbb#...
..#cccccccbbb#..
..#cwwccccbbb#..
.#ccwwccccbbbb#.
.#cwwcccccbbbb#.
.#cwwcccccbbbj#.
.#cccccccbbbjj#.
..#cccccbbbjj#..
...##bbbbjj##...
.....######.....]]
-- list
V.Zeme = [[
.........######.
......###llllll#
....##lllllllll#
...#lllllllldgg#
..#lllllllldggg#
.#lllllllldgggg#
.#llllllldggggg#
#llllllldgggggg#
#lllllldgggggg#.
#llllldgggggg#..
.#llldggggggg#..
..#ldgggggg##...
..#dgggg###.....
.#dd####........
#dd#............
.##.............]]
-- vitr
V.Vzduch = [[
.....####.......
....#wwww#......
...#ww##ww####..
.#######ww#ccc#.
#wwwwwwwww#c#cc#
#wwwwwwww#.##cc#
.############cc#
#ccccccccccccc#.
#cccccccccccc#..
.############...
#wwwwwwwwwww#...
#wwwwwwwwwwww#..
.##########www#.
......#ww##ww#..
.......#wwww#...
........####....]]
-- otevrena kniha
V.Kniha = [[
................
..#####..#####..
.#wwwww##wwwww#.
#bwwwwwsswwwwwb#
#bwkkkwsswkkkwb#
#bwwwwwsswwwwwb#
#bwkkkwsswkkkwb#
#bwwwwwsswwwwwb#
#bwkkkwsswkkkwb#
#bwwwwwsswwwwwb#
#bwwwwwsswwwwwb#
#bbbbbbbbbbbbbb#
#bbbbbbrrbbbbbb#
.######rr######.
.......##.......
................]]
-- zelena fajfka
V.Fajfka = [[
................
.............##.
............#ll#
...........#lll#
..........#llll#
.........#llll#.
.##.....#llll#..
#ll#...#llll#...
#lll#.#llll#....
#llll#llll#.....
.#lllllllg#.....
..#lllllg#......
...#lllg#.......
....#gg#........
.....##.........
................]]
-- koruna
V.Koruna = [[
................
.##....##....##.
#yy#..#yy#..#yy#
#yy#.#yyyy#.#yy#
#yyy##yyyy##yyy#
#yyyyyyyyyyyyyy#
#yyyyyyyyyyyyyy#
#yywyyyyyyyyyyy#
#yrryyybbyyyrry#
#yrryyybbyyyrry#
#yyyyyyyyyyyyyy#
#oooooooooooooo#
#oooooooooooooo#
.##############.
................
................]]
-- lupa
V.Najit = [[
....####........
..##wwww##......
.#wwwwwwww#.....
.#wwccccww#.....
#wwcwwcccww#....
#wwwwccccww#....
#wwcccccbww#....
#wwccccbbww#....
.#wwccbbww#.....
.#wwwwwwwoo#....
..##wwww#ooo#...
....####.#ooo#..
..........#ooo#.
...........#oao#
............#ao#
.............##.]]
-- zeleny kriz
V.Lek = [[
.....######.....
....#llllll#....
....#llllll#....
....#llllll#....
.####llllll####.
#llllllllllllll#
#llwwllllllllll#
#lllllllllllllg#
#lllllllllllllg#
#gggglllllggggg#
#gggglllllggggg#
.####lllllg####.
....#lllllg#....
....#lllllg#....
....#gggggg#....
.....######.....]]
-- stit
V.Stit = [[
.##############.
#wwwwwwwwwwwwww#
#wwwwwwwwwwwwww#
#wwbbbbbcccccww#
#wwbbbbbcccccww#
#wwbbbbbcccccww#
#wwbbbbbcccccww#
#wwbbbbbcccccww#
#wwbbbbbcccccww#
.#wwbbbbccccww#.
.#wwbbbbccccww#.
..#wwbbbcccww#..
...#wwbbccww#...
....#wwwwww#....
.....##ww##.....
.......##.......]]
-- horici kamen
V.Meteor = [[
..........#..##.
.......#.#o##yo#
......#o#oy#yyo#
.....#oyoyyyyo#.
....#ooyyyyyoo#.
...#tttyyyyyo#..
..#ttttttyyoo#..
.#ttaattaoyyo#..
.#ttaattaaoo#...
#tttttttaaao#...
#ttttttttaa#....
#ttttaattaa#....
.#tttaataaa#....
.#aaaaaaaa#.....
..##aaaaa#......
....#####.......]]
-- tri seky
V.Kombo = [[
.....##..##..##.
....#ww##ww##ww#
...#www#www#www#
...#www#www#www#
...#www#www#www#
..#www#www#www#.
..#www#www#www#.
..#www#www#www#.
..#www#www#www#.
.#www#www#www#..
.#www#www#www#..
.#www#www#www#..
#ccc#ccc#ccc#...
#cc##cc##cc#....
.##..##..##.....
................]]
-- blesk
V.Omraceni = [[
.......#######..
......#yyyyyyy#.
.....#yyyyyyy#..
....#yyyyyyy#...
...#yyyyyyy#....
..#yyyyyyy####..
.#yyyyyyyyyyyy#.
.#yyyyyyyyyyy#..
.#oooooyyyyy#...
..####yyyyy#....
.....#yyyy#.....
....#yyyy#......
....#yyy#.......
...#yyy#........
...#yy#.........
....##..........]]
-- sipka nahoru
V.Posila = [[
.......##.......
......#oo#......
.....#oooo#.....
....#oooooo#....
...#ooyyyyoo#...
..#ooyyyyyyoo#..
.#ooyyyyyyyyoo#.
#oooyyyyyyyyooo#
#oooooyyyyooooo#
.####oyyyyo####.
....#oyyyyo#....
....#oyyyyo#....
....#oyyyyo#....
....#oyyyyo#....
....#oooooo#....
.....######.....]]
-- cervena brana torii
V.Dojo = [[
.##..........##.
#rr##########rr#
#rrrrrrrrrrrrrr#
.#rrrrrrrrrrrr#.
..#rrr#yy#rrr#..
..#rrr#yy#rrr#..
.#rrrrrrrrrrrr#.
.#pppppppppppp#.
..#rrp####rrp#..
..#rrp#..#rrp#..
..#rrp#..#rrp#..
..#rrp#..#rrp#..
..#rrp#..#rrp#..
.#ssss#..#ssss#.
..####....####..
................]]
-- teniska
V.Beh = [[
................
................
.###..##........
#rrr##rr#.......
#rrrrrrrr#......
#rrrrrrwrr##....
#rrrrrrrwrrr##..
#rrwwrrrrrrrrr#.
#rrrwwwrrrrrrrr#
#rrrrrwwrrrrrww#
#pppppppppppwww#
#wwwwwwwwwwwwww#
#ssssssssssssss#
.##############.
................
................]]
-- noty
V.Tanec = [[
.....##########.
....#cccccccccc#
....#cccccccccc#
....#cccccccccc#
....#cc######cc#
....#cc#....#cc#
....#cc#....#cc#
....#cc#....#cc#
..###cc#..###cc#
.#ccccc#.#ccccc#
#cccccc##cccccc#
#cwcccc##cwcccc#
#ccccbb##ccccbb#
.#bbbb#..#bbbb#.
..####....####..
................]]
-- krumpac
V.Krumpac = [[
.....######.....
...##wwwwww##...
..#wwwwwwwwww#..
.#wwwwwwwwwwww#.
#wwss##oa##ssww#
#wss#.#oa#.#ssw#
#ws#..#oa#..#sw#
#s#...#oa#...#s#
.#....#oa#....#.
......#oa#......
......#oa#......
......#oa#......
......#oa#......
......#oa#......
......#aa#......
.......##.......]]
-- sipka dolu
V.Sipka = [[
.....######.....
....#yyyyyo#....
....#yyyyyo#....
....#yyyyyo#....
....#yyyyyo#....
....#yyyyyo#....
.####yyyyyo####.
#yyyyyyyyyyyyyy#
#yyyyyyyyyyyyyo#
.#yyyyyyyyyyyo#.
..#yyyyyyyyyo#..
...#yyyyyyyo#...
....#yyyyyo#....
.....#yyyo#.....
......#yo#......
.......##.......]]
-- otevrena dlan
V.Mavani = [[
.......##.##....
....###yy#yy#...
...#yy#yy#yy###.
...#yy#yy#yy#yy#
...#yy#yy#yy#yy#
...#yy#yy#yy#yy#
.###yy#yy#yy#yy#
#yy#yyyyyyyyyyy#
#yyyyyyyyyyyyyy#
.#yyyyyyyyyyyyy#
..#yyyyyyyyyyyo#
...#yyyyyyyyyo#.
....#yyyyyyyoo#.
....#rrrrrrrr#..
....#rrrrrrrr#..
.....########...]]
-- smejici se oblicej
V.Jasot = [[
.....######.....
...##yyyyyy##...
..#yyyyyyyyyy#..
.#yyyyyyyyyyyy#.
.#yyy##yy##yyy#.
#yyyy##yy##yyyy#
#yyyy##yy##yyyy#
#yyyyyyyyyyyyyy#
#yy##########yy#
#yy#wwwwwwww#yy#
#yyy#rrrrrr#yyo#
.#yyy#rrrr#yyo#.
.#oyyy####yyoo#.
..#ooyyyyyyoo#..
...##oooooo##...
.....######.....]]
-- zidle
V.Sednout = [[
.###............
#ooo#...........
#ooo#...........
#ooo#...........
#ooo#...........
#ooo#...........
#ooo##########..
#ooorrrrrrrrrr#.
#ooorrrrrrrrrr#.
#oooooooooooooo#
#aaaaaaaaaaaaaa#
#aa##########aa#
#aa#........#aa#
#aa#........#aa#
#aa#........#aa#
.##..........##.]]
-- dve dlane a tlesknuti
V.Petka = [[
...#...##...#...
..#w#.#ww#.#w#..
...#w##ww##w#...
..#.#..##..#.#..
.#y#y##..##c#c#.
.#y#y#y##c#c#c#.
.#y#y#y##c#c#c#.
.#yyyyy##ccccc#.
#yyyyyy##cccccc#
#yyyyyy##cccccc#
.#yyyyy##ccccc#.
..#yyyy##cccc#..
..#rrrr##bbbb#..
..#rrrr##bbbb#..
...####..####...
................]]
-- ryba
V.Ryba = [[
................
................
.....####.......
...##oooo##...#.
..#oooooooo#.#o#
.#oooooooooo#oo#
#oow#ooooaooooo#
#oo##ooooaooooo#
#ooooooooaooooo#
#yoooooooaooooo#
.#yyyyoooooo#oo#
..#yyyyyyoo#.#o#
...##yyyy##...#.
.....####.......
................
................]]

-- Passy slouzi i jako hvezda urovne v Dojo a jiskry po nakupu, proto zustava hvezda
V.Passy = V.Listek
V.Plamen = V.Ohen
-- Sede verze: hvezda urovne, kterou hrac jeste nema, a koruna, dokud sbirka neni cela
local SEDA: { [string]: string } = { w = "n", y = "n", o = "m", r = "m", b = "m" }
V.HvezdaNe = (string.gsub(V.Hvezda, "%a", SEDA))
V.KorunaNe = (string.gsub(V.Koruna, "%a", SEDA))

return V
