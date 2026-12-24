--!strict
-- Kreslene ikonky stavebniho rezimu (OvladaniStavby, VyberDomova, lista v Stavba.luau). Vzory jsou 16 x 16 jako
-- v IkonyVzory a do stejne tabulky se pridaji, takze je kresli Obrazky.nastav podle jmena.
-- Bile: lezi na barevne kostce tlacitka. Znaky (krizek, sipky) v pismu hry chybi, proto se kresli.
local Vzory = require(script.Parent.IkonyVzory)

-- svitek s ukolem
Vzory.Ukol = [[
................
.##############.
#oowwwwwwwwwwoo#
#aowwwwrrwwwwoa#
.##wwwwrrwwww##.
..#wwwwrrwwww#..
..#wwwwrrwwww#..
..#wwwwrrwwww#..
..#wwwwwwwwww#..
..#wwwwrrwwww#..
.##wwwwrrwwww##.
#oowwwwwwwwwwoo#
#aossssssssssoa#
.##############.
................
................]]
-- zrusit
Vzory.Krizek = [[
................
..###......###..
.#www#....#www#.
#wwwww#..#wwwww#
#wwwwww##wwwwww#
.#wwwwwwwwwwww#.
..#wwwwwwwwww#..
...#wwwwwwww#...
...#wwwwwwww#...
..#wwwwwwwwww#..
.#wwwwwwwwwwww#.
#wwwwww##wwwwww#
#sssss#..#sssss#
.#sss#....#sss#.
..###......###..
................]]
-- otocit po smeru hodin
Vzory.Otocit = [[
................
....#####.......
...#wwwww##.....
..#wwwwwwww#....
.#wwww##wwww#...
#www##..#www#...
#ww#....##www##.
#ww#...#wwwwwww#
#ww#...#wwwwwww#
#ww#....#wwwww#.
#www##...#www#..
.#wwww##..#w#...
..#sssss#..#....
...#ssss#.......
....####........
................]]
-- zpet
Vzory.Vlevo = [[
................
......###.......
.....#ww#.......
....#www#.......
...#wwww#######.
..#wwwwwwwwwwww#
.#wwwwwwwwwwwww#
#wwwwwwwwwwwwww#
#wwwwwwwwwwwwww#
.#wwwwwwwwwwwww#
..#wsssssssssss#
...#ssss#######.
....#sss#.......
.....#ss#.......
......###.......
................]]
-- presunout: sipky na ctyri strany
Vzory.Presun = [[
.......##.......
......#ww#......
.....#wwww#.....
....#wwwwww#....
.....##ww##.....
..##..#ww#..##..
.#w####ww####w#.
#wwwwwwwwwwwwww#
#wwwwwwwwwwwwww#
.#s####ww####s#.
..##..#ww#..##..
.....##ww##.....
....#ssssss#....
.....#ssss#.....
......#ss#......
.......##.......]]
-- mapa ostrova: ostrov v mori na slozenem papiru
Vzory.Mapa = [[
................
.####......####.
#wwww######wwww#
#wbbbsbbbbsbbbw#
#wbbbsbbbbsbbbw#
#wbbyyyyyyybbbw#
#wbyyglllgyybbw#
#wbyglllllgybbw#
#wbyglllllgyybw#
#wbyygglrlrgybw#
#wbbyyyylryyybw#
#wbbbsyyrlrybbw#
#wbbbsbbbbsbbbw#
#wwww######wwww#
.####......####.
................]]

local function zrcadlit(vzor: string): string
	local radky = string.split(vzor, "\n")
	for i, radek in radky do
		radky[i] = string.reverse(radek)
	end
	return table.concat(radky, "\n")
end
Vzory.Vpravo = zrcadlit(Vzory.Vlevo)
-- bila fajfka na zelene kostce
local BILA: { [string]: string } = { l = "w", g = "w", d = "s" }
Vzory.Potvrdit = (string.gsub(Vzory.Fajfka, "%a", BILA))

return Vzory
