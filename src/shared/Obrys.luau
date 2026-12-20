--!strict
-- Obrys ostrovu (zadani autora 19. 12.: domovsky ostrov ma byt nesymetricky, s nepresnym tvarem
-- a o neco vetsi). Ciste vypocty, pouziva je server pri stavbe ostrova i pravidla pro umisteni staveb.
--
-- Souradnice jsou mistni: stred ostrova je 0, +Z miri od stredu sveta (k mostu na dalsi ostrov),
-- -Z ke spawnu a k pristavu, +X doprava pri pohledu od spawnu.
local Obrys = {}

-- Svet 2 (zadani autora 20. 12.: „o trochu vetsi ten Farmland a celkove islandy, at veci nejsou scvrknute"):
-- vsechny ostrovy jsou 1,2x vetsi nez ve svete 1. Stavby, mazlicci, vez, cesta i postava zustavaji stejne velke.
-- Profil ulozeny ve svete 1 (bez znacky `svet`) se pri nacteni jednou prepocita (Systems/Data, Stavby.zvetsit).
-- Z techto cisel se odvozuji parcely (Zony), mosty (Mosty), ploty, ozdoby, krajina i zivot kolem ostrova:
-- pristi zmena velikosti se dela tady a ve vzdalenostech ostrovu v Configu.
Obrys.SVET = 2 -- verze sveta, kterou si profil pamatuje
Obrys.MERITKO = 1.2 -- o kolik je svet 2 vetsi nez svet 1

Obrys.PLAZ = 9 -- o kolik je pisecna plaz sirsi nez trava
Obrys.PLAZ_DALSICH = 7 -- totez na ostrovech Blossom a Frost
Obrys.OKRAJ = 6 -- pruh travy u brehu, kde rostou stromy a nestavi se
Obrys.NEJVETSI = 89 -- zadny bod travy neni od stredu dal
Obrys.S_PLAZI = Obrys.NEJVETSI + Obrys.PLAZ -- zadny bod ostrova (ani plaze) neni od stredu dal

-- Polomer travy domovskeho ostrova po 22,5 stupne. Uhel 0 = +Z (most), 90 = +X, 180 = -Z (spawn, clun).
-- U mostu a u clunu je polomer blizko 67 az 70, jinde ostrov vybiha do zatok a vybezku.
-- (Svet 1: 56, 60, 68, 72, 63, 53, 52, 58, 58, 67, 60, 49, 55, 65, 70, 60.)
local DOMOV = { 67.2, 72, 81.6, 86.4, 75.6, 63.6, 62.4, 69.6, 69.6, 80.4, 72, 58.8, 66, 78, 84, 72 }
Obrys.DALSI = 62 -- ostrovy Blossom a Frost zustavaji kulate (svet 1: 52)
-- Stromy na kulatych ostrovech: uhly ve stupnich (strom stoji ve smeru -sin, -cos od stredu) a jak daleko
-- od okraje travy je stred kmene. Stavi je Krajina.ostrov, vyhybaji se jim prekazky parcel (Zony).
Obrys.STROMY_DALSICH = { 27, 55, 85, 116, 154, 206, 244, 275, 305, 333 }
Obrys.KMEN_OD_OKRAJE = 4.6

-- Polomer travy ve smeru bodu (x, z)
function Obrys.polomer(ostrov: number, x: number, z: number): number
	if ostrov ~= 1 then
		return Obrys.DALSI
	end
	local n = #DOMOV
	local t = (math.atan2(x, z) % (2 * math.pi)) / (2 * math.pi) * n
	local i = math.floor(t)
	local f = t - i
	local p0, p1, p2, p3 = DOMOV[(i - 1) % n + 1], DOMOV[i % n + 1], DOMOV[(i + 1) % n + 1], DOMOV[(i + 2) % n + 1]
	-- Hladka krivka pres ridici body (Catmull-Rom)
	return 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f * f * f)
end

-- Kam az v danem smeru saha ostrov i s plazi
function Obrys.breh(ostrov: number, x: number, z: number): number
	return Obrys.polomer(ostrov, x, z) + (if ostrov == 1 then Obrys.PLAZ else Obrys.PLAZ_DALSICH)
end

-- Lezi bod na trave? okraj = o kolik studu dovnitr od brehu musi byt (zaporny = az na plazi).
function Obrys.uvnitr(ostrov: number, x: number, z: number, okraj: number): boolean
	return x * x + z * z <= math.max(0, Obrys.polomer(ostrov, x, z) - okraj) ^ 2
end

return Obrys
