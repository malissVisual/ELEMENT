--!strict
-- Prekazky na parcelach (zadani autora 20. 12.): kameny, stromy a zarostla hlina, ktere hrac po koupi
-- pudy odklidi krumpacem, sekerou nebo lopatou. Tady jsou jen modely ve studs stylu a naradi do ruky,
-- o uklidu rozhoduje server (Systems/Uklid), animaci dela klient (Controllers/Naradi).
--
-- Kazda prekazka se vejde do pudorysu Stavby.KUS (6 x 6), koruny stromu smeji presahovat (nekoliduji).
-- Prvni dil modelu se jmenuje "Hlavni" a je PrimaryPart.
local Studs = require(script.Parent.Studs)

local Prekazky = {}
local rgb = Color3.fromRGB

export type Nastroj = "krumpac" | "sekera" | "lopata"

export type Druh = {
	nastroj: Nastroj,
	jmeno: string, -- anglicky, vidi ho hrac
}

-- Poradi je soucast vzhledu ostrova (druh se pocita z cisla zony a kusu), nove druhy pridavej na konec trojic.
local DRUHY: { Druh } = {
	{ nastroj = "krumpac", jmeno = "Boulders" },
	{ nastroj = "sekera", jmeno = "Old Tree" },
	{ nastroj = "lopata", jmeno = "Weeds" },
	{ nastroj = "krumpac", jmeno = "Mossy Rock" },
	{ nastroj = "sekera", jmeno = "Pine" },
	{ nastroj = "lopata", jmeno = "Dirt Mound" },
	{ nastroj = "krumpac", jmeno = "Crystal Rock" },
	{ nastroj = "sekera", jmeno = "Stump" },
	{ nastroj = "lopata", jmeno = "Brambles" },
	{ nastroj = "krumpac", jmeno = "Stone Slabs" },
	{ nastroj = "sekera", jmeno = "Fallen Log" },
	{ nastroj = "lopata", jmeno = "Buried Crate" },
}
Prekazky.POCET = #DRUHY

-- Ktery druh lezi na miste (zona, kus). V kazde zone se stridaji vsechny tri nastroje.
function Prekazky.druh(zona: number, kus: number): number
	return (zona * 5 + kus * 7) % #DRUHY + 1
end

function Prekazky.popis(druh: number): Druh
	return DRUHY[(druh - 1) % #DRUHY + 1]
end

local KAMEN = rgb(126, 130, 138)
local KAMEN_TMAVY = rgb(98, 102, 112)
local KAMEN_SVETLY = rgb(152, 156, 164)
local MECH = rgb(92, 150, 70)
local KURA = rgb(112, 84, 58)
local DREVO = rgb(150, 104, 66)
local REZ_DREVA = rgb(214, 176, 120)
local HLINA = rgb(110, 76, 48)
local HLINA_SVETLA = rgb(134, 96, 62)
local PLEVEL = rgb(74, 128, 62)
local KOV = rgb(150, 156, 168)
local KOV_TMAVY = rgb(92, 98, 110)

-- Listi podle ostrova: Farmland zelene, Blossom ruzove, Frost zasnezene
local LISTI = {
	{ rgb(70, 148, 60), rgb(96, 172, 76) },
	{ rgb(249, 158, 190), rgb(255, 201, 219) },
	{ rgb(39, 132, 128), rgb(240, 250, 255) },
}

local function dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, pevny: boolean?): Part
	local p = Studs.dil(rodic, jmeno, cf, velikost, barva)
	if not pevny then
		p.CanCollide = false
	end
	return p
end

local function svitici(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.CanCollide = false
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Material = Enum.Material.Neon
	p.Parent = rodic
	return p
end

-- Stitek (CollectionService) na dilu "Hit" prekazky, kterou jde odklidit. Dil ma atribut Nastroj.
-- Klient podle nej nad prekazkou toci naradi (Controllers/Znacky).
Prekazky.STITEK = "Prekazka"

-- Model prekazky. misto = stred na povrchu travy, ostrov urcuje barvu listi.
function Prekazky.postavit(rodic: Instance, misto: CFrame, druh: number, ostrov: number): Model
	local model = Instance.new("Model")
	model.Name = "Junk"
	local listi = LISTI[math.clamp(ostrov, 1, #LISTI)]
	local d = (druh - 1) % #DRUHY + 1
	local A = CFrame.Angles
	if d == 1 then -- hromada balvanu
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(4, 3, 4), KAMEN, true)
		dil(model, "Stone", misto * CFrame.new(1.8, 1, 1.6) * A(0, 0.5, 0), Vector3.new(2, 2, 2), KAMEN_TMAVY, true)
		dil(model, "Stone", misto * CFrame.new(-1.8, 0.5, -1.6) * A(0, 0.3, 0), Vector3.new(2, 1, 2), KAMEN_SVETLY)
		dil(model, "Stone", misto * CFrame.new(-0.4, 3.5, 0.2) * A(0, 0.7, 0), Vector3.new(2, 1, 2), KAMEN_SVETLY)
		dil(model, "Pebble", misto * CFrame.new(2.2, 0.5, -1.6), Vector3.new(1, 1, 1), KAMEN_TMAVY)
	elseif d == 2 then -- stary listnaty strom
		dil(model, "Hlavni", misto * CFrame.new(0, 3.5, 0), Vector3.new(2, 7, 2), KURA, true)
		dil(model, "Root", misto * CFrame.new(1.4, 0.5, 0.4), Vector3.new(1, 1, 2), KURA)
		dil(model, "Root", misto * CFrame.new(-1.2, 0.5, -0.8), Vector3.new(2, 1, 1), KURA)
		dil(model, "Branch", misto * CFrame.new(1.6, 5, 0) * A(0, 0, -0.7), Vector3.new(1, 3, 1), KURA)
		dil(model, "Crown", misto * CFrame.new(0, 8, 0), Vector3.new(6, 4, 6), listi[1])
		dil(model, "Crown", misto * CFrame.new(0.6, 11, -0.4), Vector3.new(4, 2, 4), listi[2])
		dil(model, "Crown", misto * CFrame.new(2.8, 6.4, 0.6), Vector3.new(2, 2, 2), listi[2])
	elseif d == 3 then -- plevel
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(3, 3, 3), PLEVEL, true)
		dil(model, "Weed", misto * CFrame.new(2, 2, 1), Vector3.new(2, 4, 2), rgb(92, 150, 70))
		dil(model, "Weed", misto * CFrame.new(-2, 1, -1.4), Vector3.new(2, 2, 2), rgb(60, 110, 56))
		dil(model, "Weed", misto * CFrame.new(0.6, 1, -2.4), Vector3.new(2, 2, 2), rgb(104, 160, 76))
		dil(model, "Flower", misto * CFrame.new(2, 4.25, 1), Vector3.new(1, 0.5, 1), rgb(255, 221, 120))
		dil(model, "Flower", misto * CFrame.new(-0.4, 3.25, 0.2), Vector3.new(1, 0.5, 1), rgb(255, 150, 170))
	elseif d == 4 then -- vysoky kamen s mechem
		dil(model, "Hlavni", misto * CFrame.new(0, 2.5, 0) * A(0, 0.3, 0), Vector3.new(3, 5, 3), KAMEN, true)
		dil(model, "Stone", misto * CFrame.new(1.6, 1, -1.2) * A(0, 0.3, 0), Vector3.new(2, 2, 2), KAMEN_TMAVY, true)
		dil(model, "Moss", misto * CFrame.new(0, 5.15, 0) * A(0, 0.3, 0), Vector3.new(3.2, 0.4, 3.2), MECH)
		dil(model, "Moss", misto * CFrame.new(-1.2, 3.4, 1.2) * A(0, 0.3, 0), Vector3.new(1, 2, 1), MECH)
		dil(model, "Moss", misto * CFrame.new(1.6, 2.15, -1.2) * A(0, 0.3, 0), Vector3.new(2.2, 0.4, 2.2), MECH)
	elseif d == 5 then -- jehlican
		dil(model, "Hlavni", misto * CFrame.new(0, 2, 0), Vector3.new(2, 4, 2), KURA, true)
		for patro, strana in { 6, 4, 2 } do
			dil(model, "Crown", misto * CFrame.new(0, 3 + patro * 2, 0), Vector3.new(strana, 2, strana), listi[if patro == 3 then 2 else 1])
		end
		dil(model, "Tip", misto * CFrame.new(0, 10.5, 0), Vector3.new(1, 1, 1), listi[2])
	elseif d == 6 then -- kopec hliny s koreny
		dil(model, "Hlavni", misto * CFrame.new(0, 1, 0), Vector3.new(5, 2, 5), HLINA, true)
		dil(model, "Dirt", misto * CFrame.new(-0.4, 2.5, 0.2), Vector3.new(3, 1, 3), HLINA_SVETLA)
		dil(model, "Dirt", misto * CFrame.new(0.2, 3.25, -0.2), Vector3.new(1, 0.5, 1), HLINA)
		dil(model, "Root", misto * CFrame.new(2.2, 1.6, 1) * A(0, 0.4, 0.5), Vector3.new(0.6, 3, 0.6), KURA)
		dil(model, "Root", misto * CFrame.new(-2, 1.4, -1.4) * A(0.5, 0, -0.4), Vector3.new(0.6, 2.4, 0.6), KURA)
		dil(model, "Grass", misto * CFrame.new(1.4, 2.4, -1.4), Vector3.new(1, 1, 1), PLEVEL)
	elseif d == 7 then -- kamen s krystaly
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(4, 3, 3), KAMEN_TMAVY, true)
		dil(model, "Stone", misto * CFrame.new(-1.6, 0.5, 1.6), Vector3.new(2, 1, 2), KAMEN)
		svitici(model, "Crystal", misto * CFrame.new(0.6, 3.8, 0) * A(0.2, 0.4, 0.2), Vector3.new(1, 2.4, 1), rgb(120, 226, 255))
		svitici(model, "Crystal", misto * CFrame.new(-1, 3.4, 0.4) * A(-0.3, 0, 0.3), Vector3.new(0.8, 1.6, 0.8), rgb(150, 240, 255))
		svitici(model, "Crystal", misto * CFrame.new(1.8, 2, 1.4) * A(0.5, 0, -0.5), Vector3.new(0.7, 1.4, 0.7), rgb(120, 226, 255))
	elseif d == 8 then -- parez s vetvi
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(3, 3, 3), KURA, true)
		dil(model, "Cut", misto * CFrame.new(0, 3.1, 0), Vector3.new(2.6, 0.2, 2.6), REZ_DREVA)
		dil(model, "Root", misto * CFrame.new(2, 0.5, 0.6), Vector3.new(1, 1, 2), KURA)
		dil(model, "Root", misto * CFrame.new(-1.8, 0.5, -1), Vector3.new(2, 1, 1), KURA)
		dil(model, "Branch", misto * CFrame.new(-1.8, 3, 0.8) * A(0, 0, 0.8), Vector3.new(0.8, 3, 0.8), KURA)
		dil(model, "Leaf", misto * CFrame.new(-3, 4.2, 0.8), Vector3.new(2, 1, 2), listi[2])
	elseif d == 9 then -- ostruziny
		dil(model, "Hlavni", misto * CFrame.new(0, 1, 0), Vector3.new(5, 2, 4), rgb(60, 110, 56), true)
		dil(model, "Bush", misto * CFrame.new(-1, 2.5, 0.4), Vector3.new(3, 1, 2), PLEVEL)
		dil(model, "Thorn", misto * CFrame.new(2, 2.4, -1) * A(0.4, 0, -0.5), Vector3.new(0.5, 2.6, 0.5), rgb(96, 70, 56))
		dil(model, "Thorn", misto * CFrame.new(-2.2, 2.2, -1.2) * A(-0.4, 0, 0.5), Vector3.new(0.5, 2.2, 0.5), rgb(96, 70, 56))
		for i, kde in { Vector3.new(1.2, 2.25, 1.2), Vector3.new(-0.6, 3.25, 0.6), Vector3.new(-2, 2.25, 1.4), Vector3.new(0.8, 2.25, -1.6) } do
			dil(model, "Berry", misto * CFrame.new(kde), Vector3.new(0.5, 0.5, 0.5), if i % 2 == 0 then rgb(120, 60, 160) else rgb(214, 60, 90))
		end
	elseif d == 10 then -- kamenne desky
		dil(model, "Hlavni", misto * CFrame.new(0, 0.5, 0), Vector3.new(5, 1, 4), KAMEN, true)
		dil(model, "Slab", misto * CFrame.new(0.4, 1.5, -0.2) * A(0, 0.4, 0), Vector3.new(4, 1, 3), KAMEN_SVETLY, true)
		dil(model, "Slab", misto * CFrame.new(-0.4, 2.5, 0.2) * A(0, -0.3, 0), Vector3.new(3, 1, 2), KAMEN_TMAVY)
		dil(model, "Slab", misto * CFrame.new(2, 1.4, 1.6) * A(0, 0, 0.9), Vector3.new(3, 0.6, 2), KAMEN_TMAVY)
		dil(model, "Moss", misto * CFrame.new(-0.4, 3.1, 0.2) * A(0, -0.3, 0), Vector3.new(1.6, 0.2, 1.2), MECH)
	elseif d == 11 then -- padla klada
		dil(model, "Hlavni", misto * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0), Vector3.new(2.4, 2.4, 6), DREVO, true)
		dil(model, "Cut", misto * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0) * CFrame.new(0, 0, 3.05), Vector3.new(2, 2, 0.2), REZ_DREVA)
		dil(model, "Cut", misto * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0) * CFrame.new(0, 0, -3.05), Vector3.new(2, 2, 0.2), REZ_DREVA)
		dil(model, "Branch", misto * CFrame.new(0.8, 3, -0.8) * A(0, 0.4, -0.5), Vector3.new(0.8, 2.4, 0.8), KURA)
		dil(model, "Leaf", misto * CFrame.new(1.6, 4.2, -0.8), Vector3.new(2, 1, 2), listi[1])
		dil(model, "Moss", misto * CFrame.new(0, 2.5, 0) * A(0, 0.4, 0) * CFrame.new(0, 0, 1), Vector3.new(1.6, 0.2, 2), MECH)
	else -- zakopana bedna
		dil(model, "Hlavni", misto * CFrame.new(0, 0.5, 0), Vector3.new(5, 1, 5), HLINA, true)
		dil(model, "Crate", misto * CFrame.new(0.2, 1.6, 0) * A(0.25, 0.4, 0.15), Vector3.new(3, 3, 3), DREVO, true)
		dil(model, "Plank", misto * CFrame.new(0.2, 1.6, 0) * A(0.25, 0.4, 0.15) * CFrame.new(0, 1.6, 0), Vector3.new(3.2, 0.3, 1), KURA)
		dil(model, "Dirt", misto * CFrame.new(-1.8, 1.5, 1.4), Vector3.new(2, 1, 2), HLINA_SVETLA)
		dil(model, "Dirt", misto * CFrame.new(1.8, 1.25, -1.6), Vector3.new(1, 0.5, 1), HLINA_SVETLA)
		dil(model, "Grass", misto * CFrame.new(-1.8, 2.25, 1.4), Vector3.new(1, 0.5, 1), PLEVEL)
	end
	-- Pivot modelu je misto na zemi (podle nej klient pozna, na ktere prekazce se pracuje)
	local hlavni = model:FindFirstChild("Hlavni") :: BasePart
	hlavni.PivotOffset = hlavni.CFrame:ToObjectSpace(misto)
	model.PrimaryPart = hlavni
	-- Na dotyk tu nic neceka; kolizi si nechava jen hlavni cast prekazky (stoji hraci v ceste)
	for _, cast in model:GetDescendants() do
		if cast:IsA("BasePart") then
			cast.CanTouch = false
			if not cast.CanCollide then
				cast.CanQuery = false -- koruna stromu nesmi zakryt klik na minci za ni
			end
		end
	end
	model.Parent = rodic
	return model
end

-- Naradi do ruky. Model ma pivot v miste, kde ho postava drzi, a nasada miri po mistni ose -Z
-- (hlava nastroje je na konci -Z, pracovni strana dolu po -Y). Dily jsou ukotvene a nekoliduji:
-- klient je kazdy snimek posouva k ruce (Controllers/Naradi).
function Prekazky.naradi(nastroj: Nastroj): Model
	local model = Instance.new("Model")
	model.Name = "Tool"
	local function kus(jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3)
		local p = Instance.new("Part")
		p.Name = jmeno
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Size = velikost
		p.CFrame = cf
		p.Color = barva
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
	end
	local nasada = if nastroj == "lopata" then 4.6 else 4
	kus("Handle", CFrame.new(0, 0, -nasada / 2 + 0.7), Vector3.new(0.34, 0.34, nasada), DREVO)
	local konec = -nasada + 0.7
	if nastroj == "krumpac" then
		kus("Head", CFrame.new(0, 0, konec), Vector3.new(0.5, 0.6, 0.6), KOV_TMAVY)
		kus("Pick", CFrame.new(0, -0.9, konec) * CFrame.Angles(0.25, 0, 0), Vector3.new(0.36, 1.5, 0.4), KOV)
		kus("Pick", CFrame.new(0, 0.9, konec) * CFrame.Angles(-0.25, 0, 0), Vector3.new(0.36, 1.5, 0.4), KOV)
		kus("Tip", CFrame.new(0, -1.75, konec + 0.22), Vector3.new(0.24, 0.5, 0.26), KOV)
		kus("Tip", CFrame.new(0, 1.75, konec + 0.22), Vector3.new(0.24, 0.5, 0.26), KOV)
	elseif nastroj == "sekera" then
		kus("Head", CFrame.new(0, 0, konec), Vector3.new(0.5, 0.6, 0.7), KOV_TMAVY)
		kus("Blade", CFrame.new(0, -0.8, konec), Vector3.new(0.3, 1.1, 1), KOV)
		kus("Edge", CFrame.new(0, -1.45, konec), Vector3.new(0.14, 0.3, 1.3), rgb(214, 220, 230))
	else
		kus("Neck", CFrame.new(0, 0, konec - 0.2), Vector3.new(0.46, 0.46, 0.6), KOV_TMAVY)
		kus("Blade", CFrame.new(0, -0.1, konec - 1.2), Vector3.new(1.4, 0.2, 1.7), KOV)
		kus("Edge", CFrame.new(0, -0.1, konec - 2.15), Vector3.new(1, 0.16, 0.3), rgb(214, 220, 230))
		kus("Grip", CFrame.new(0, 0, 0.75), Vector3.new(0.9, 0.34, 0.3), DREVO)
	end
	model.WorldPivot = CFrame.identity
	return model
end

return Prekazky
