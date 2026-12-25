--!strict
-- Obrys ostrovu (zadani autora 19. 12.: domovsky ostrov ma byt nesymetricky, s nepresnym tvarem
-- a o neco vetsi). Ciste vypocty, pouziva je server pri stavbe ostrova i pravidla pro umisteni staveb.
--
-- Souradnice jsou mistni: stred ostrova je 0, +Z miri od stredu sveta (k mostu na dalsi ostrov),
-- -Z ke spawnu a k pristavu. Hrac od spawnu hledi k +Z, takze +X ma vlevo a -X vpravo.
local Config = require(script.Parent.Config)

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
-- Poloostrov se zriceninou (Shared.Zriceniny) u ostrovu Blossom a Frost. uhel ve stupnich (0 = +Z, 90 = +X) miri
-- mezi dva stromy dozadu od rozcesti, dal = stred od stredu ostrova, polomer = s brehem, trava = bez nej.
-- Vypocet 25. 12.: nejblizsi cizi vec (druhy poloostrov) je 41 studu daleko.
Obrys.ZRICENINA = { uhel = { [2] = 79.5, [3] = -79.5 } :: { [number]: number }, dal = 81, polomer = 18.5, trava = 16.5 }

-- Jak daleko je bod od stredu poloostrova (nekonecno, kdyz ostrov zadny nema)
function Obrys.kPoloostrovu(ostrov: number, x: number, z: number): number
	local r = Obrys.ZRICENINA
	local stupne = r.uhel[ostrov]
	if not stupne then
		return math.huge
	end
	local dx, dz = x - math.sin(math.rad(stupne)) * r.dal, z - math.cos(math.rad(stupne)) * r.dal
	return math.sqrt(dx * dx + dz * dz)
end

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

-- Hora s jeskyni stoji napul na ostrove (zadani autora 24. 12.: "tu horu bych dal vic do ostrova a prizpusobil
-- bych tomu i teren"). Tady je jen jeji pata: pudorys, na kterem se nestavi, nic neroste a nelezi neporadek.
-- Skalu, jeskyni a predhuri uvnitr paty stavi Shared.Hora.
--   x, z = bod uprostred vchodu na horni terase. Hora miri kolmo od cesty (smer 1 = k +X), vchod hledi na cestu.
--   Vlastni souradnice hory: mx podel ostrova (+ k mostu), mz do hory (+ ven od ostrova).
-- Misto je vybrane vypoctem (24. 12.): 51 % paty lezi na trave a 77 % s plazi, k plazi za mostem zbyva 15 studu vody,
-- k mostu 30, k ceste 37. Obdelniky obou parcel i rozestupy neporadku zustaly a na treti radu se stale vejde stavba 22x22.
type Pata = { x: number, z: number, a: number, b: number }
local SMER = if Config.HRAD.X < 0 then 1 else -1 -- vzdy naproti vezi
Obrys.HORA = {
	x = 48 * SMER, z = 53, smer = SMER,
	-- hlavni vrchol, druhy vrchol ke clunu, hreben k mostu a tunka pod vodopadem
	paty = {
		{ x = -11, z = 23, a = 27.5, b = 22.5 }, { x = -26, z = 27, a = 12.5, b = 13.5 },
		{ x = 9, z = 9, a = 11, b = 8.5 }, { x = -26, z = 5.5, a = 5.5, b = 4 },
	} :: { Pata },
	celo = 10, -- pul sirky rovne steny se vchodem
	predVchodem = 5, zapraz = 7, -- volne misto pred vchodem: pul sirky a hloubka
}
Obrys.OD_HORY = 2 -- nejmensi odstup staveb, neporadku a rostlin od paty

-- Misto ostrova v souradnicich hory (mx, mz)
function Obrys.kHore(x: number, z: number): (number, number)
	return z - Obrys.HORA.z, (x - Obrys.HORA.x) * SMER
end

-- Lezi bod v pate hory (nebo na zaprazi vchodu)? odstup = o kolik studu se pata pocita sirsi
function Obrys.vHore(x: number, z: number, odstup: number): boolean
	local h = Obrys.HORA
	local mx, mz = z - h.z, (x - h.x) * SMER
	if mz < -h.zapraz - odstup or mz > 47 + odstup or mx < -39 - odstup or mx > 20 + odstup then
		return false -- vetsina ostrova je odsud daleko
	end
	if mz < 14 and (math.abs(mx) < h.predVchodem + odstup or (math.abs(mx) < h.celo + odstup and mz > -1 - odstup)) then
		return true
	end
	for _, e in h.paty do
		local dx, dz = (mx - e.x) / (e.a + odstup), (mz - e.z) / (e.b + odstup)
		if dx * dx + dz * dz < 1 then
			return true
		end
	end
	return false
end

-- Je bod uz za prahem jeskyne? Prisery tam nechodi (Systems/Prisery).
function Obrys.vJeskyni(x: number, z: number): boolean
	local _, mz = Obrys.kHore(x, z)
	return mz > 0 and Obrys.vHore(x, z, 0)
end

-- Dotyka se ctverec se stredem x, z a pulstranou `pul` paty hory? Obchazi se po obvodu nejvys po trech studech,
-- at mezi dvema body neprojde uzky vybezek.
function Obrys.uHory(ostrov: number, x: number, z: number, pul: number): boolean
	local h = Obrys.HORA
	if ostrov ~= 1 or x * SMER + pul < h.x * SMER - h.zapraz - Obrys.OD_HORY or z + pul < h.z - 39 - Obrys.OD_HORY then
		return false
	end
	local kroku = math.max(1, math.ceil(pul * 2 / 3))
	for k = 0, kroku do
		local p = -pul + 2 * pul * k / kroku
		if Obrys.vHore(x + p, z - pul, Obrys.OD_HORY) or Obrys.vHore(x + p, z + pul, Obrys.OD_HORY)
			or Obrys.vHore(x - pul, z + p, Obrys.OD_HORY) or Obrys.vHore(x + pul, z + p, Obrys.OD_HORY) then
			return true
		end
	end
	return false
end

-- Lezi bod na trave? okraj = o kolik studu dovnitr od brehu musi byt (zaporny = az na plazi).
-- S kladnym okrajem jde o volne misto (stavba, neporadek, rostliny, prisery), a to neni ani v hore. Se zapornym
-- a nulovym okrajem jde o tvar zeme: trava pokracuje i pod horou, jeji vysky jsou stejne jako driv.
function Obrys.uvnitr(ostrov: number, x: number, z: number, okraj: number): boolean
	if x * x + z * z > math.max(0, Obrys.polomer(ostrov, x, z) - okraj) ^ 2 then
		return false
	end
	return okraj <= 0 or ostrov ~= 1 or not Obrys.vHore(x, z, math.min(okraj, Obrys.OD_HORY))
end

-- Kopec na konci Farmlandu (napad autora N3, 20. 12.: "Farmland ne jen rovny, hornaty povrch, kde se da
-- dal stavet, nahore nejvyssi misto"). Zadni cast ostrova stoupa ve dvou terasach: treti rada parcel
-- (Zony: z od 18) lezi o 4 study vys, ctvrta (z od 41) o 8. Hrana terasy je kolma skalni stena pres celou
-- sirku ostrova. Cestou uprostred vedou kamenne schody zaseknute do terasy: pruh |x| < SCHODY.pul
-- stoupa od hrany po stupnich SCHODY.delka studu do hloubky. Na konci cesty je vrchol s rozcestim
-- (napad N2): kamenna basta s drevenou plosinou, ze ktere klesaji mosty k dalsim ostrovum. Plosinu stavi
-- Krajina.rozcesti jako Studs.kruh o polomeru VRCHOL.polomer kolem z = VRCHOL.z (Pozemky.ROZCESTI,
-- POLOMER_PLOSINY a VYSKA_ROZCESTI se berou odsud), k ni vede sest stupnu.
-- Vysky jsou nad travou ostrova (povrch). Vsechno, co na Farmlandu stoji na zemi, se pta Obrys.vyska.
Obrys.TERASY = { { z = 18, vyska = 4 }, { z = 41, vyska = 8 } } -- z = hrana (zacatek rady parcel), vyska = nad travou
Obrys.SCHODY = { pul = 4, delka = 10, stupnu = 8 }
-- z = stred plosiny (cesta konci pred ni), pul = pul sirky slozene plosiny, hrana = jeji predni okraj nad cestou
Obrys.VRCHOL = { z = math.floor(Obrys.polomer(1, 0, 1)) + 1, polomer = 8.5, pul = 8, vyska = 11, schody = 54, hrana = 60, stupnu = 6 }
Obrys.POD_HRANOU = 1 -- pruh pod skalni stenou se stinem a rimsami (Terasy); u basty vrcholu se v nem nestavi

-- Lezi bod na plosine vrcholu? Plosina je Studs.kruh: pruhy siroke 4 study, kazdy dlouhy podle kruhu
-- zaokrouhlene na cele study. Tady je stejny vypocet, aby vyska sedela s dily na stud presne
-- (pro polomer 8,5: x od -4 do 4 a z od 60 do 76, x od -8 do 8 a z od 62 do 74).
function Obrys.naVrcholu(x: number, z: number): boolean
	local vr = Obrys.VRCHOL
	local sx = (math.floor(x / 4) + 0.5) * 4
	if math.abs(sx) >= vr.polomer then
		return false
	end
	local pul = math.floor(math.sqrt(vr.polomer * vr.polomer - sx * sx) + 0.5)
	return z >= vr.z - pul and z < vr.z + pul
end

-- Vyska zeme nad travou ostrova v miste x, z (mistni souradnice). Ostrovy Blossom a Frost jsou rovne.
-- Mimo travu je 0 (plaz lezi niz, o tu se stara stavba ostrova), jen vrchol presahuje nad plaz.
function Obrys.vyska(ostrov: number, x: number, z: number): number
	if ostrov ~= 1 or z < Obrys.TERASY[1].z then
		return 0
	end
	local vr = Obrys.VRCHOL
	if Obrys.naVrcholu(x, z) then
		return vr.vyska
	end
	if not Obrys.uvnitr(1, x, z, 0) then
		return 0
	end
	local sch = Obrys.SCHODY
	local naSchodech = math.abs(x) < sch.pul
	local vyska = 0
	for _, t in Obrys.TERASY do
		if z >= t.z then
			if naSchodech and z < t.z + sch.delka then
				-- Stupen: prvni zacina hned na hrane a je o jeden dil vys nez zem pod stenou
				local stupen = math.floor((z - t.z) / (sch.delka / sch.stupnu)) + 1
				return vyska + (t.vyska - vyska) * stupen / sch.stupnu
			end
			vyska = t.vyska
		end
	end
	if naSchodech and z >= vr.schody and z < vr.hrana then
		local stupen = math.floor((z - vr.schody) / ((vr.hrana - vr.schody) / vr.stupnu)) + 1
		return vyska + (vr.vyska - vyska) * stupen / vr.stupnu
	end
	return vyska
end

-- Vysky rovin, na kterych se na ostrove stavi, od nejvyssi (pro prumet kurzoru v rezimu stavby)
function Obrys.urovne(ostrov: number): { number }
	if ostrov ~= 1 then
		return { 0 }
	end
	local urovne = { 0 }
	for _, t in Obrys.TERASY do
		table.insert(urovne, 1, t.vyska)
	end
	return urovne
end

-- Lezi pas od z0 do z1 pres hranu terasy? Stavba musi stat cela na jedne rovine. Zady se steny dotknout smi:
-- prvni terasa je hluboka 23 studu a stavba o strane 22 (arena, vybeh urovne 2) by se jinak vesla jen na
-- jedinou lichou polohu, kterou mrizka okna Build nenabizi (20. 12., kontrola zdroje).
function Obrys.presHranu(ostrov: number, z0: number, z1: number): boolean
	if ostrov ~= 1 then
		return false
	end
	for _, t in Obrys.TERASY do
		if z0 < t.z and z1 > t.z then
			return true
		end
	end
	return false
end

-- Zasahuje ctverec se stredem x, z a pulstranou `pul` na vrchol nebo tesne k jeho skale?
function Obrys.uVrcholu(ostrov: number, x: number, z: number, pul: number): boolean
	if ostrov ~= 1 then
		return false
	end
	local vr = Obrys.VRCHOL
	if z + pul <= vr.hrana - Obrys.POD_HRANOU then
		return false
	end
	return math.abs(x) - pul < vr.pul + Obrys.POD_HRANOU
end

return Obrys
