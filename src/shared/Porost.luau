--!strict
-- Porost Farmlandu (zadani autora 24. 12.: "aby hrac vic procistoval ostrov, aby to bylo vic zarostle").
-- Na kazde parcele roste deset trsu: vysoka trava, kere, kapradi a parezy s lianou, nejvic kolem ruin. Na koupene
-- parcele je hrac poseka srpem jednim sekem (Systems/Porost), obcas v nich najde zlato. Vic nez deset kusu
-- velkeho neporadku z Shared.Zony se tim nemeni.
--
-- Porost nikomu neprekazi: nekoliduje, Stavby.lze se na nej nepta a pod stavbou sam zmizi (Porost.podStavbami).
-- Dily stavi az klient (Controllers/Porost), server drzi jen stav.
-- Profil `porost`: jedno cislo na parcelu Farmlandu, bit k-1 = trs k jeste roste. Profil bez nej ma koupene
-- parcely posekane, zamcene zarostle.
local Dekorace = require(script.Parent.Dekorace)
local Obrys = require(script.Parent.Obrys)
local Stavby = require(script.Parent.Stavby)
local Zony = require(script.Parent.Zony)

local Porost = {}

Porost.TRSU = 10 -- na parcelu
Porost.PLNY = 2 ^ Porost.TRSU - 1
Porost.PARCEL = Zony.NA_OSTROV -- jen Farmland
Porost.DOSAH = 5.5 -- jeden sek poseka vsechny trsy do tolika studu od postavy
Porost.MEZI_SEKY = 0.3 -- sekund
Porost.SANCE = 0.2 -- ze v trsu je zlato
Porost.ZLATO = 2
Porost.ZA_PARCELU = 5 -- zlato za posledni trs parcely
Porost.JMENO = "Overgrowth" -- nosic stavu v obsahu ostrova: atributy P1 az P8 (stav) a Muze (bity koupenych parcel)
Porost.DRUHU = 4 -- 1 trava, 2 ker, 3 kapradi, 4 parez

export type Trs = { x: number, z: number, druh: number, otoceni: number }

local PUL = 1.6 -- pul strany mista, ktere trs zabira
local U_RUINY = 5 -- tolik trsu parcely roste hned u ruiny, kdyz na ni nejaka je
local ROZESTUP = 7

local function hash(a: number, b: number, c: number): number
	return (a * 73 + b * 151 + c * 389 + a * b * 7) % 997
end

-- Jak daleko je bod od ctverce ruiny (0 = uvnitr nebo na hrane)
local function odRuiny(x: number, z: number): number
	local nej = math.huge
	for typ, m in Stavby.RUINY do
		local pul = Stavby.strana(typ) / 2
		nej = math.min(nej, math.max(0, math.abs(x - m.x) - pul, math.abs(z - m.z) - pul))
	end
	return nej
end

-- Smi tu trs rust? Mimo breh, vez, hrany teras, kusy neporadku, ruiny a dvorek slepic.
local function volno(zona: number, x: number, z: number): boolean
	if not Obrys.uvnitr(1, x, z, Obrys.OKRAJ + 1) or Stavby.uHradu(1, x, z, PUL * 2) then
		return false
	end
	if Obrys.presHranu(1, z - PUL - 1, z + PUL + 1) or Obrys.uVrcholu(1, x, z, PUL + 1) or odRuiny(x, z) < PUL then
		return false
	end
	local dvorek = Stavby.DVOREK
	if math.abs(x - dvorek.x) < dvorek.polomer + PUL and math.abs(z - dvorek.z) < dvorek.polomer + PUL then
		return false
	end
	for kus = 1, Zony.KUSU do
		local kx, kz = Zony.mistoKusu(zona, kus)
		if math.abs(x - kx) < Stavby.KUS / 2 + PUL and math.abs(z - kz) < Stavby.KUS / 2 + PUL then
			return false
		end
	end
	return true
end

local hotova: { [number]: { Trs } } = {}

-- Trsy parcely v mistnich souradnicich Farmlandu. Vzdy stejne na serveru i u vsech klientu.
function Porost.trsy(zona: number): { Trs }
	local znam = hotova[zona]
	if znam then
		return znam
	end
	local _, strana, uvnitr, z0, z1 = Zony.parcela(zona)
	local mista: { { x: number, z: number, los: number, ruina: number } } = {}
	for z = math.ceil(z0) + 2, math.floor(z1) - 2, 2 do
		for odCesty = uvnitr + 2, Obrys.NEJVETSI, 2 do
			local x = strana * odCesty
			if volno(zona, x, z) then
				table.insert(mista, { x = x, z = z, los = hash(x, z, zona), ruina = odRuiny(x, z) })
			end
		end
	end
	table.sort(mista, function(a, b)
		if a.los ~= b.los then
			return a.los < b.los
		elseif a.x ~= b.x then
			return a.x < b.x
		end
		return a.z < b.z
	end)
	local trsy: { Trs } = {}
	local function vybirat(kolik: number, rozestup: number, jenURuiny: boolean)
		for _, m in mista do
			if #trsy >= kolik then
				return
			end
			if jenURuiny and m.ruina > PUL + 3 then
				continue
			end
			local samo = true
			for _, t in trsy do
				if (t.x - m.x) ^ 2 + (t.z - m.z) ^ 2 < rozestup * rozestup then
					samo = false
					break
				end
			end
			if samo then
				table.insert(trsy, { x = m.x, z = m.z, druh = (#trsy + zona) % Porost.DRUHU + 1, otoceni = m.los })
			end
		end
	end
	vybirat(U_RUINY, 4.5, true)
	local rozestup = ROZESTUP
	while #trsy < Porost.TRSU and rozestup >= 2 do
		vybirat(Porost.TRSU, rozestup, false)
		rozestup -= 1
	end
	hotova[zona] = trsy
	return trsy
end

function Porost.roste(stav: number, i: number): boolean
	return bit32.band(stav, bit32.lshift(1, i - 1)) ~= 0
end

-- Novy hrac: zarostly je cely ostrov
function Porost.novy(): { number }
	return table.create(Porost.PARCEL, Porost.PLNY)
end

-- Nacte porost z profilu. Kdo hral pred porostem, tomu na koupenych parcelach nic nevyroste.
function Porost.nacist(ulozene: any, zony: { number }): { number }
	local porost: { number } = {}
	for zona = 1, Porost.PARCEL do
		local stav = if typeof(ulozene) == "table" then ulozene[zona] else nil
		if typeof(stav) == "number" and stav % 1 == 0 and stav >= 0 and stav <= Porost.PLNY then
			porost[zona] = stav
		else
			porost[zona] = if Zony.koupena(zony, zona) then 0 else Porost.PLNY
		end
	end
	return porost
end

-- Trsy pod stavbami zmizi (bez odmeny). Vraci, jestli se neco zmenilo.
function Porost.podStavbami(porost: { number }, r: Stavby.Rozlozeni): boolean
	local stavby: { { x: number, z: number, pul: number } } = {}
	local function pridat(m: { o: number, x: number, z: number }?, strana: number)
		if m and m.o == 1 then
			table.insert(stavby, { x = m.x, z = m.z, pul = strana / 2 + PUL * 0.6 })
		end
	end
	for _, h in r.habitaty do
		pridat(h, Stavby.stranaHabitatu(h))
	end
	for _, m in r.zahony do
		pridat(m, Stavby.stranaFarmy(m))
	end
	pridat(r.arena, Stavby.ARENA)
	pridat(r.chovna, Stavby.CHOVNA)
	pridat(Stavby.dojo(r), Stavby.DOJO)
	for typ, m in r.ruiny or {} do
		pridat(m, Stavby.strana(typ))
	end
	for _, m in Stavby.ozdoby(r) do
		pridat(m, Stavby.strana("ozdoba", Dekorace.index(m.id)))
	end
	local zmena = false
	for zona = 1, Porost.PARCEL do
		if porost[zona] == 0 then
			continue
		end
		for i, t in Porost.trsy(zona) do
			if Porost.roste(porost[zona], i) then
				for _, s in stavby do
					if math.abs(t.x - s.x) < s.pul and math.abs(t.z - s.z) < s.pul then
						porost[zona] -= bit32.lshift(1, i - 1)
						zmena = true
						break
					end
				end
			end
		end
	end
	return zmena
end

return Porost
