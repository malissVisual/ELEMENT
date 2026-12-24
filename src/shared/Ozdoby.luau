--!strict
-- Ozdoby ostrova (zadani autora 20. 12.: vizualni stranka): dlazdena cesta stredem ostrova,
-- lucerny podel ni a kvetiny u plotu. Vsechno je jen na pohled: nekoliduje, nebrani stavbe
-- (lezi v pruzich, kde se nestavi) a klikani ani kamere neprekazi.
local Studs = require(script.Parent.Studs)

local Ozdoby = {}

local rgb = Color3.fromRGB

export type Vzhled = {
	cesta: { Color3 }, -- dva odstiny dlazby, stridaji se
	kvety: { Color3 },
	stonek: Color3,
}

-- Farmland, Blossom, Frost
Ozdoby.OSTROVY = {
	{ cesta = { rgb(214, 178, 120), rgb(198, 160, 104) }, kvety = { rgb(255, 221, 120), rgb(255, 150, 170), rgb(255, 255, 255), rgb(170, 140, 255) }, stonek = rgb(64, 140, 60) },
	{ cesta = { rgb(244, 190, 200), rgb(232, 170, 184) }, kvety = { rgb(255, 176, 203), rgb(255, 120, 160), rgb(255, 240, 200) }, stonek = rgb(110, 170, 90) },
	{ cesta = { rgb(150, 196, 226), rgb(128, 178, 214) }, kvety = { rgb(126, 234, 255), rgb(240, 250, 255), rgb(170, 200, 255) }, stonek = rgb(90, 150, 160) },
} :: { Vzhled }

Ozdoby.SIRKA_CESTY = 6

local function ozdoba(p: BasePart)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end

-- Truhlik s kvetinami v uzkem pruhu mezi dlazbou (3 od stredu cesty) a mistem, kde uz jde stavet (4 od stredu)
local function truhlik(rodic: Instance, misto: CFrame, vzhled: Vzhled, poradi: number)
	local function dil(jmeno: string, y: number, z: number, velikost: Vector3, barva: Color3)
		local p = Studs.dil(rodic, jmeno, misto * CFrame.new(0, y, z), velikost, barva)
		p.CastShadow = false
		ozdoba(p)
	end
	dil("Planter", 0.2, 0, Vector3.new(0.8, 0.4, 3), rgb(150, 104, 66))
	dil("Leaf", 0.5, 0, Vector3.new(0.6, 0.3, 2.6), vzhled.stonek)
	for i, z in { -0.75, 0.75 } do
		dil("Bloom", 0.85 + (i % 2) * 0.2, z, Vector3.new(0.75, 0.5, 0.75), vzhled.kvety[(poradi + i) % #vzhled.kvety + 1])
	end
end

-- Brana z praporku pres cestu: dva kuly v pruzich vedle dlazby a mezi nimi prohnuta snura. Spodek je nad
-- hlavou postavy. Praporky (Bunting) vlaji na klientovi (Controllers/Nadvori), visi od sveho horniho okraje.
local function girlanda(rodic: Instance, misto: CFrame, vzhled: Vzhled)
	local X, VRCH, PRUVES = 3.6, 8, 1
	for _, s in { -1, 1 } do
		ozdoba(Studs.dil(rodic, "BuntingPost", misto * CFrame.new(s * X, VRCH / 2, 0), Vector3.new(0.6, VRCH, 0.6), rgb(120, 84, 56)))
		ozdoba(Studs.dil(rodic, "BuntingCap", misto * CFrame.new(s * X, VRCH + 0.3, 0), Vector3.new(0.9, 0.6, 0.9), rgb(255, 205, 70)))
	end
	local function snura(x: number): number
		return VRCH - 0.4 - PRUVES * (1 - (x / X) ^ 2)
	end
	for i = 0, 3 do
		local x0, x1 = -X + i * X / 2, -X + (i + 1) * X / 2
		local a, b = Vector3.new(x0, snura(x0), 0), Vector3.new(x1, snura(x1), 0)
		local p = Studs.dil(rodic, "BuntingRope", misto * CFrame.lookAt((a + b) / 2, b), Vector3.new(0.12, 0.12, (b - a).Magnitude), rgb(240, 228, 204))
		p.CastShadow = false
		ozdoba(p)
	end
	for i = 1, 6 do
		local x = -X + (i - 0.5) * X / 3
		local p = Studs.dil(rodic, "Bunting", misto * CFrame.new(x, snura(x) - 0.55, 0), Vector3.new(0.8, 1, 0.12), vzhled.kvety[i % #vzhled.kvety + 1])
		p.CastShadow = false
		ozdoba(p)
	end
end

-- Dlazba po mistni ose Z od z0 do z1 (stred cesty je x = 0). Lezi tesne nad travou.
function Ozdoby.cesta(rodic: Instance, povrch: CFrame, z0: number, z1: number, vzhled: Vzhled)
	local DLAZDICE = 12
	local pocet = math.max(1, math.round((z1 - z0) / DLAZDICE))
	local delka = (z1 - z0) / pocet
	for i = 1, pocet do
		local z = z0 + (i - 0.5) * delka
		local p = Studs.dil(rodic, "Path", povrch * CFrame.new(0, 0, z), Vector3.new(Ozdoby.SIRKA_CESTY, 0.24, delka), vzhled.cesta[(i - 1) % #vzhled.cesta + 1])
		p.CastShadow = false
		ozdoba(p)
		-- Dlouha cesta zacina branou z praporku, dal jsou podel ni truhliky (na dalsich ostrovech ridsi)
		if pocet >= 4 and i == 1 then
			girlanda(rodic, povrch * CFrame.new(0, 0, z), vzhled)
		elseif delka >= 6 and (vzhled == Ozdoby.OSTROVY[1] or i % 2 == 0) then
			for _, s in { -1, 1 } do
				truhlik(rodic, povrch * CFrame.new(s * 3.5, 0, z), vzhled, i)
			end
		end
	end
end

-- Lucerna u cesty: sloupek, svitici kostka a striska. misto = pata sloupku na trave.
function Ozdoby.lucerna(rodic: Instance, misto: CFrame)
	local DREVO = rgb(120, 84, 56)
	ozdoba(Studs.dil(rodic, "LampPost", misto * CFrame.new(0, 2.5, 0), Vector3.new(0.8, 5, 0.8), DREVO))
	local svetlo = Instance.new("Part")
	svetlo.Name = "Lamp"
	svetlo.Anchored = true
	svetlo.Size = Vector3.new(1.2, 1.2, 1.2)
	svetlo.CFrame = misto * CFrame.new(0, 5.6, 0)
	svetlo.Color = rgb(255, 215, 136)
	svetlo.Material = Enum.Material.Neon
	svetlo.CastShadow = false
	ozdoba(svetlo)
	local zare = Instance.new("PointLight")
	zare.Color = rgb(255, 214, 150)
	zare.Range = 14
	zare.Brightness = 0.9
	zare.Shadows = false
	zare.Parent = svetlo
	svetlo.Parent = rodic
	ozdoba(Studs.dil(rodic, "LampRoof", misto * CFrame.new(0, 6.4, 0), Vector3.new(2, 0.4, 2), rgb(96, 60, 44)))
end

-- Kvetiny v kruhu kousek pred plotem. polomer(sx, sz) = jak daleko je v tom smeru okraj travy,
-- mezery = uhly ve stupnich (0 = +Z, 180 = -Z), kde je branka a kvetiny tam nerostou.
-- zem(x, z) = vyska zeme nad povrchem (Farmland ma terasy, Obrys.vyska); nil = rovny ostrov.
function Ozdoby.kvetiny(rodic: Instance, povrch: CFrame, polomer: (sx: number, sz: number) -> number, mezery: { number }, vzhled: Vzhled, semeno: number, zem: ((x: number, z: number) -> number)?)
	local nahoda = Random.new(semeno * 31 + 7)
	local POCET = 18
	for i = 1, POCET do
		local stupne = (i - 0.5) * 360 / POCET + nahoda:NextNumber(-5, 5)
		local uBranky = false
		for _, mezera in mezery do
			local rozdil = math.abs((stupne - mezera + 180) % 360 - 180)
			if rozdil < 13 then
				uBranky = true
			end
		end
		-- Nahodu bereme vzdy, at vynechana kvetina neposune ostatni
		-- Plot stoji 1,5 od okraje travy (Ploty.OD_BREHU, kuly do 2,0), provaz parcel od 3,6 a kvet je siroky 1,2:
		-- kvetina roste mezi nimi a je natocena podel plotu, at se jeho kulu nedotyka rohem.
		local odstup = nahoda:NextNumber(2.7, 2.8)
		local vyska = nahoda:NextInteger(1, 2)
		local barva = vzhled.kvety[nahoda:NextInteger(1, #vzhled.kvety)]
		local otoceni = nahoda:NextNumber(0, math.pi)
		if uBranky then
			continue
		end
		local uhel = math.rad(stupne)
		local sx, sz = math.sin(uhel), math.cos(uhel)
		local r = polomer(sx, sz) - odstup
		local misto = povrch * CFrame.new(sx * r, if zem then zem(sx * r, sz * r) else 0, sz * r) * CFrame.Angles(0, uhel + (otoceni - math.pi / 2) * 0.1, 0)
		local stonek = Studs.dil(rodic, "Stem", misto * CFrame.new(0, vyska / 2, 0), Vector3.new(0.4, vyska, 0.4), vzhled.stonek)
		stonek.CastShadow = false
		ozdoba(stonek)
		local kvet = Studs.dil(rodic, "Bloom", misto * CFrame.new(0, vyska + 0.3, 0), Vector3.new(1.2, 0.6, 1.2), barva)
		kvet.CastShadow = false
		ozdoba(kvet)
	end
end

return Ozdoby
