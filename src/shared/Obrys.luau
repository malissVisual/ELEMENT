--!strict
-- Obrys ostrovu (zadani autora 19. 12.: domovsky ostrov ma byt nesymetricky, s nepresnym tvarem
-- a o neco vetsi). Ciste vypocty, pouziva je server pri stavbe ostrova i pravidla pro umisteni staveb.
--
-- Souradnice jsou mistni: stred ostrova je 0, +Z miri od stredu sveta (k mostu na dalsi ostrov),
-- -Z ke spawnu a k pristavu, +X doprava pri pohledu od spawnu.
local Obrys = {}

Obrys.PLAZ = 9 -- o kolik je pisecna plaz sirsi nez trava
Obrys.OKRAJ = 6 -- pruh travy u brehu, kde rostou stromy a nestavi se
Obrys.NEJVETSI = 74 -- zadny bod travy neni od stredu dal

-- Polomer travy domovskeho ostrova po 22,5 stupne. Uhel 0 = +Z (most), 90 = +X, 180 = -Z (spawn, clun).
-- U mostu a u clunu je polomer blizko puvodnich 56, jinde ostrov vybiha do zatok a vybezku.
local DOMOV = { 56, 60, 68, 72, 63, 53, 52, 58, 58, 67, 60, 49, 55, 65, 70, 60 }
local DALSI = 52 -- ostrovy Blossom a Frost zustavaji kulate

-- Polomer travy ve smeru bodu (x, z)
function Obrys.polomer(ostrov: number, x: number, z: number): number
	if ostrov ~= 1 then
		return DALSI
	end
	local n = #DOMOV
	local t = (math.atan2(x, z) % (2 * math.pi)) / (2 * math.pi) * n
	local i = math.floor(t)
	local f = t - i
	local p0, p1, p2, p3 = DOMOV[(i - 1) % n + 1], DOMOV[i % n + 1], DOMOV[(i + 1) % n + 1], DOMOV[(i + 2) % n + 1]
	-- Hladka krivka pres ridici body (Catmull-Rom)
	return 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f * f * f)
end

-- Lezi bod na trave? okraj = o kolik studu dovnitr od brehu musi byt (zaporny = az na plazi).
function Obrys.uvnitr(ostrov: number, x: number, z: number, okraj: number): boolean
	return x * x + z * z <= math.max(0, Obrys.polomer(ostrov, x, z) - okraj) ^ 2
end

return Obrys
