--!strict
-- Stejna krajina pro lokalni nahled zamceneho ostrova i trvaly ostrov na serveru.
local Config = require(script.Parent.Config)
local Pozemky = require(script.Parent.Pozemky)
local Studs = require(script.Parent.Studs)
local Zelen = require(script.Parent.Zelen)
local Druhy = require(script.Parent.Druhy)
local HomeKit = require(script.Parent.HomeKit)
local Ozdoby = require(script.Parent.Ozdoby)
local Dominanty = require(script.Parent.Dominanty)
local Mosty = require(script.Parent.Mosty)
local Obrys = require(script.Parent.Obrys)
local Stavby = require(script.Parent.Stavby)
local Vybehy = require(script.Parent.Vybehy)
local Zriceniny = require(script.Parent.Zriceniny)
local Krajina = {}
local rgb = Color3.fromRGB
local drevo = rgb(130, 77, 52)

local function dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, material: Enum.Material, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Shape = tvar or Enum.PartType.Block
	p.Anchored = true
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if p.Shape == Enum.PartType.Block and material ~= Enum.Material.Neon then
		Studs.povrch(p) -- studs styl: plast s vystupky
	end
	p.Parent = rodic
	return p
end

-- Jeden postaveny usek mostu z rozcesti (Shared.Mosty): mostovka mezi z0 a z1 na ose mostu.
-- Prkna maji atribut I (poradi od rozcesti): podle nej je klient po koupi sklada (Controllers/MostStavba).
function Krajina.mostUsek(osa: CFrame, z0: number, z1: number, rodic: Instance)
	local delka = z1 - z0
	local stred = osa * CFrame.new(0, 0, (z0 + z1) / 2)
	dil(rodic, "Bridge", stred * CFrame.new(0, -0.55, 0), Vector3.new(10, 1, delka), drevo, Enum.Material.Wood)
	local pocet = math.ceil(delka / 2.5)
	for i = 1, pocet do
		local misto = stred * CFrame.new(0, 0.02, (i - 0.5) * delka / pocet - delka / 2)
		dil(rodic, "Board", misto, Vector3.new(10.3, 0.22, delka / pocet - 0.09), rgb(200, 145, 88), Enum.Material.Wood):SetAttribute("I", i)
	end
	for _, strana in { -1, 1 } do
		local kraj = stred * CFrame.new(4.8 * strana, 0, 0)
		dil(rodic, "Rail", kraj * CFrame.new(0, 2, 0), Vector3.new(0.45, 0.5, delka), drevo, Enum.Material.Wood)
		-- Sloupky ve ctvrtinach useku: sousedni useky se o zadny nedeli a stoji na kulech z Krajina.mostKuly
		for _, cast in { 0.25, 0.75 } do
			local bod = kraj * CFrame.new(0, 0, delka * (cast - 0.5))
			dil(rodic, "Post", bod, Vector3.new(0.85, 5, 0.85), drevo, Enum.Material.Wood)
			dil(rodic, "Light", bod * CFrame.new(0, 2.65, 0), Vector3.one * 0.82, rgb(255, 215, 136), Enum.Material.Neon)
		end
	end
end

local POD_HLADINOU = -3 -- y sveta, kam az sahaji kuly nepostaveneho mostu

-- Usek, ktery jeste nestoji: z vody trci jen kuly, na ktere mostovka dosedne. Ukazuji, kudy most povede.
function Krajina.mostKuly(osa: CFrame, z0: number, z1: number, rodic: Instance)
	for _, strana in { -1, 1 } do
		for _, cast in { 0.25, 0.75 } do
			-- Most z vrcholu kopce klesa (Mosty.osa): kul stoji svisle pod mostovkou a saha az pod hladinu,
			-- takze z vody trci piloty ruzne vysky. Hladina lezi pod y sveta 0, ostrovy maji travu na y 2.
			local hlava = (osa * CFrame.new(4.8 * strana, 0, z0 + (z1 - z0) * cast)).Position
			local smer = osa.LookVector
			local bod = CFrame.new(hlava) * CFrame.Angles(0, math.atan2(-smer.X, -smer.Z), 0)
			local delka = math.max(2, hlava.Y - 0.5 - POD_HLADINOU)
			dil(rodic, "Pile", bod * CFrame.new(0, -0.5 - delka / 2, 0), Vector3.new(0.85, delka, 0.85), drevo, Enum.Material.Wood)
			dil(rodic, "PileCap", bod * CFrame.new(0, -0.4, 0), Vector3.new(1.15, 0.25, 1.15), rgb(200, 145, 88), Enum.Material.Wood)
		end
	end
end

-- Rozcesti na konci cesty pres Farmland (napad autora N2): kamenny zaklad, drevena plosina a rozcestnik
-- s ramenem ke kazdemu dalsimu ostrovu. Mosty z plosiny stavi Systems/Uklid podle profilu hrace.
function Krajina.rozcesti(domov: CFrame, rodic: Instance)
	local stred = domov * CFrame.new(0, Pozemky.VYSKA_ROZCESTI, Pozemky.ROZCESTI)
	local polomer = Pozemky.POLOMER_PLOSINY
	-- Plosina stoji na vrcholu kopce (Obrys.VRCHOL): kamenna basta pod ni saha az pod uroven plaze
	Studs.kruh(rodic, "ForkBase", stred, polomer - 0.6, -5 - Pozemky.VYSKA_ROZCESTI, -0.4, rgb(142, 142, 136))
	-- Vrch plosiny lezi tesne pod vrchem prken mostu, at se plochy neprekryvaji ve stejne vysce
	Studs.kruh(rodic, "ForkDeck", stred, polomer, -0.4, Mosty.VRCH - 0.03, rgb(186, 132, 80))
	-- Rozcestnik stoji mezi ustimi mostu, cesta k obema zustava volna
	local kul = stred * CFrame.new(0, 0, polomer - 1.6)
	dil(rodic, "ForkPost", kul * CFrame.new(0, 3.4, 0), Vector3.new(0.9, 6.8, 0.9), drevo, Enum.Material.Wood)
	dil(rodic, "ForkCap", kul * CFrame.new(0, 7, 0), Vector3.new(1.3, 0.5, 1.3), rgb(200, 145, 88), Enum.Material.Wood)
	for ostrov = 2, #Config.OSTROVY do
		local _, _, uhel = Pozemky.smer(ostrov)
		local zima = ostrov == 3
		local rameno = dil(
			rodic,
			"ForkArm",
			kul * CFrame.new(0, 6.1 - (ostrov - 2) * 1.5, 0) * CFrame.Angles(0, uhel, 0) * CFrame.new(0, 0, 2.3),
			Vector3.new(0.3, 1.2, 4.6),
			if zima then rgb(126, 214, 240) else rgb(255, 176, 203),
			Enum.Material.Plastic
		)
		rameno.CanCollide = false
		for _, strana in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local plocha = Instance.new("SurfaceGui")
			plocha.Face = strana
			plocha.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			plocha.PixelsPerStud = 50
			plocha.LightInfluence = 0.4
			plocha.Parent = rameno
			local jmeno = Instance.new("TextLabel")
			jmeno.Size = UDim2.fromScale(1, 1)
			jmeno.BackgroundTransparency = 1
			jmeno.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
			jmeno.TextScaled = true
			jmeno.TextColor3 = rgb(52, 40, 34)
			jmeno.Text = Config.OSTROVY[ostrov].jmeno
			jmeno.Parent = plocha
		end
	end
end

function Krajina.ostrov(domov: CFrame, index: number, nahled: boolean): Model
	local model = Instance.new("Model")
	model.Name = Config.OSTROVY[index].jmeno
	local stred = Pozemky.stred(domov, index)
	local zima = index == 3
	local breh = if zima then rgb(113, 181, 218) else rgb(242, 197, 149)
	local zem = if zima then rgb(213, 237, 248) else rgb(159, 202, 105)
	-- Velikost ostrova je v Shared.Obrys, vsechno ostatni se od ni odvozuje
	local polomer = Obrys.DALSI
	Studs.kruh(model, "Shore", stred, polomer + Obrys.PLAZ_DALSICH, -20, -1, breh)
	Studs.kruh(model, "Ground", stred, polomer, -3, 0, zem)
	Zriceniny.poloostrov(model, domov, index, breh, zem)
	for i, stupne in Obrys.STROMY_DALSICH do
		local smer = stred * CFrame.Angles(0, math.rad(stupne), 0)
		-- Stromy v pruhu u brehu, kde se nestavi (Obrys.OKRAJ) a kam nedosahnou prekazky parcel:
		-- kmen konci 5,4 studu od okraje travy. Drive stal presne na hranici stavebni plochy.
		local bod = smer * CFrame.new(0, 0, -(polomer - Obrys.KMEN_OD_OKRAJE))
		local s = 0.8 + (i % 3) * 0.18
		dil(model, "Trunk", bod * CFrame.new(0, 3 * s, 0), Vector3.new(1.6, 6 * s, 1.6), drevo, Enum.Material.Wood)
		local nahoda = Random.new(index * 100 + i)
		local function poloz(jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3)
			dil(model, jmeno, cf, velikost, barva, Enum.Material.Plastic).CanCollide = false
		end
		Zelen.kmen(poloz, bod, 6 * s, 1.6, drevo, nahoda)
		if zima then
			Zelen.jehlican(poloz, "Crown", bod, 3.6 * s, 3.9 * s, 5, { stin = rgb(39, 114, 128), zaklad = rgb(39, 132, 140), svetla = rgb(196, 228, 240), slunce = rgb(246, 254, 255) }, nahoda)
		else
			local kvety = Zelen.odstiny(rgb(249, 140, 178), rgb(255, 190, 212))
			Zelen.listnaty(poloz, "Crown", bod, 6 * s, 4.6 * s, kvety, nahoda)
		end
		-- Ozdoba u stromu (ruzovy kamen, ledovy krystal) stoji v pruhu u brehu mezi plotem (kuly do 2 studu
		-- od okraje travy) a provazem parcel (od 3,6), v mezere mezi kvetinami (ty rostou po 20 stupnich
		-- od 10 a nejvys 5 stupnu vedle, Ozdoby.kvetiny). Drive lezela ve stavebni plose a prochazela
		-- prekazkami i stavbami; proto jsou kamen i krystal uzsi (byvaly 3 x 2 x 3 a 1,6 x 5 x 1,6).
		local mezera = stred * CFrame.Angles(0, math.rad(math.round(stupne / 20) * 20), 0)
		local dekorace = mezera * CFrame.new(0, 0.8, -(polomer - 3)) * CFrame.Angles(0, 0, 0.32)
		dil(model, "Accent", dekorace, if zima then Vector3.new(1.4, 5, 1.4) else Vector3.new(1.4, 2.6, 1.4),
			if zima then rgb(126, 234, 255) else rgb(255, 176, 203), Enum.Material.Plastic).CanCollide = false
	end
	-- Cesta od mostu pres stred ostrova (za nim uz zadny most nevede), dve lucerny a kvetiny u brehu
	local vzhled = Ozdoby.OSTROVY[index] or Ozdoby.OSTROVY[1]
	local konecCesty = Mosty.kraj(index) - 1 -- dal uz lezi prkna mostu
	Ozdoby.cesta(model, stred, -konecCesty, konecCesty - 14, vzhled)
	-- Lucerny mezi cedulemi parcel (ve svete 1 staly 24 studu od stredu, parcely se zvetsily stejne)
	local uLucerny = math.round(24 * Obrys.MERITKO)
	Ozdoby.lucerna(model, stred * CFrame.new(-3.6, 0, -uLucerny))
	Ozdoby.lucerna(model, stred * CFrame.new(3.6, 0, uLucerny))
	Ozdoby.kvetiny(model, stred, function(_sx: number, _sz: number): number
		return polomer
	end, { 180, Obrys.ZRICENINA.uhel[index] }, vzhled, index)
	Dominanty.postavit(model, stred, index) -- tresen na Blossomu, jezirko na Frostu
	if nahled then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
			end
		end
	end
	return model
end

function Krajina.vybeh(rodic: Instance, misto: CFrame, index: number, obsazeno: boolean)
	local model = Instance.new("Model")
	model.Name = "Home_" .. index
	local okraj = if obsazeno then rgb(255, 208, 114) else rgb(237, 226, 190)
	dil(model, "Base", misto * CFrame.new(0, 0.12, 0), Vector3.new(13.5, 0.32, 13.5), okraj, Enum.Material.Wood)
	dil(model, "Grass", misto * CFrame.new(0, 0.30, 0), Vector3.new(12.6, 0.18, 12.6), rgb(121, 199, 110), Enum.Material.Grass)
	for _, x in {-1, 1} do
		for _, z in {-1, 1} do
			local roh = misto * CFrame.new(x * 6.1, 1.3, z * 6.1)
			dil(model, "Post", roh, Vector3.new(0.85, 2.6, 0.85), drevo, Enum.Material.Wood)
			dil(model, "Cap", roh * CFrame.new(0, 1.35, 0), Vector3.new(1, 0.3, 1), okraj, Enum.Material.Wood)
		end
		dil(model, "Fence", misto * CFrame.new(x * 6.1, 1.5, 0), Vector3.new(0.38, 0.64, 12), okraj, Enum.Material.Wood).CanCollide = false
	end
	dil(model, "Fence", misto * CFrame.new(0, 1.5, 6.1), Vector3.new(12, 0.64, 0.38), okraj, Enum.Material.Wood).CanCollide = false
	model.Parent = rodic
end

-- Barvy habitatu podle zivlu: podlaha a tmavsi okraj
local PODLAHY: { [string]: { Color3 } } = {
	Ohen = { rgb(120, 62, 50), rgb(84, 44, 44) },
	Voda = { rgb(86, 170, 214), rgb(40, 104, 150) },
	Zeme = { rgb(150, 122, 82), rgb(104, 82, 56) },
	Vzduch = { rgb(214, 236, 246), rgb(150, 190, 214) },
}

-- Ozdoby habitatu podle zivlu (zadani autora 20. 12.: vizualni stranka). Kazdy zivel ma v zadnim pruhu
-- vlastni kulisu a s urovni ji pribyva: uroven 1 ma 6 dilu, uroven 2 ma 10 a uroven 3 ma 14.
-- Vsechno lezi za hranici, kam mazlicci dojdou (Controllers/Prochazka konci 1,8 studu pred zadnim okrajem
-- vybehu), na kulech plotu nebo nad plotem. Pudorys habitatu se nemeni. Dily jsou jen na pohled:
-- nekoliduji a nezachyti dotyk ani klik (mince a tlacitka zustavaji na dosah).
-- Na urovni 3 se kulisa posune doleva a vedle ni postavi Vybehy dominantu (Vybehy.rozvrh). Vraci meritko kulisy.
local function ozdobyHabitatu(model: Model, misto: CFrame, element: string, uroven: number, s: number): number
	local roh = s / 2 - 0.5
	-- Volny stred zadniho pruhu je mezi kulisami HomeKitu siroky s - 10. Podle nej a urovne ma kulisa meritko.
	local k = math.clamp((s - 10) / 8, 0.45, 1) * (1 + 0.15 * (uroven - 1))
	local posun = Vybehy.rozvrh(s, k, uroven)
	local zad = misto * CFrame.new(posun, 0.46, roh - 1.4) -- podlaha uprostred zadniho pruhu
	local function ozdoba(jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, neon: boolean?)
		local p = dil(model, jmeno, cf, velikost, barva, if neon then Enum.Material.Neon else Enum.Material.Plastic)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = not neon and velikost.Y >= 1
	end
	-- Dil kulisy: poloha i velikost v nasobcich k od stredu zadniho pruhu, y od podlahy
	local function kus(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3, neon: boolean?, otoceni: CFrame?)
		ozdoba(jmeno, zad * CFrame.new(x * k, y * k, z * k) * (otoceni or CFrame.identity), Vector3.new(sx, sy, sz) * k, barva, neon)
	end
	local otocit = CFrame.Angles
	if element == "Ohen" then -- lavove kameny, zhave krystaly a ohynky na kulech
		local cedic, tmavy = rgb(62, 46, 50), rgb(46, 36, 42)
		local lava, zar, ruda = rgb(255, 118, 36), rgb(255, 176, 64), rgb(255, 78, 40)
		kus("LavaRock", -0.8, 1, 0, 3, 2, 1.7, cedic)
		kus("LavaRock", 1.7, 0.6, 0.05, 1.8, 1.2, 1.3, tmavy, false, otocit(0, 0.3, 0))
		kus("Crystal", -1.3, 3, 0.1, 0.7, 2.4, 0.7, zar, true, otocit(0, 0.4, 0.22))
		kus("Crystal", -0.2, 2.55, -0.2, 0.5, 1.5, 0.5, ruda, true, otocit(0.25, 0, -0.35))
		for _, x in { -1, 1 } do
			ozdoba("Flame", misto * CFrame.new(x * roh, 2.84, roh), Vector3.one * 0.7, lava, true)
		end
		if uroven >= 2 then
			kus("Crystal", 1.8, 1.9, 0.05, 0.6, 1.7, 0.6, zar, true, otocit(0, 0.2, -0.2))
			kus("LavaVein", -0.8, 0.9, -0.87, 1.8, 0.22, 0.08, ruda, true, otocit(0, 0, 0.25))
			for _, x in { -1, 1 } do
				ozdoba("Flame", misto * CFrame.new(x * roh, 2.36, 0), Vector3.one * 0.6, lava, true)
			end
		end
		if uroven >= 3 then
			kus("Crystal", 0.55, 2, 0.25, 0.9, 4, 0.9, lava, true, otocit(0, 0.6, 0.1))
			ozdoba("LavaVein", misto * CFrame.new(0, 0.55, roh - 0.42), Vector3.new(s - 3, 0.18, 0.3), lava, true)
			for _, x in { -1, 1 } do
				ozdoba("Flame", misto * CFrame.new(x * 2.75, 6.98, -roh), Vector3.one * 0.6, zar, true) -- na brane (Vybehy)
			end
		end
	elseif element == "Voda" then -- jezirko, rakos, lekniny a na urovni 3 vodotrysk
		local voda, kamen, kamen2 = rgb(58, 176, 236), rgb(156, 166, 178), rgb(128, 140, 156)
		local stonek, palice, list, kvet = rgb(72, 150, 84), rgb(124, 82, 54), rgb(96, 190, 104), rgb(255, 168, 206)
		local trpyt, proud = rgb(196, 246, 255), rgb(130, 232, 255)
		kus("Pond", 0, 0.07, 0, 4.6, 0.14, 1.7, voda)
		kus("Stone", -2.6, 0.3, 0, 0.8, 0.6, 1.8, kamen)
		kus("Stone", 2.55, 0.25, 0.1, 0.9, 0.5, 1.5, kamen2, false, otocit(0, 0.2, 0))
		kus("Reed", -1.7, 1.1, 0.55, 0.28, 2.2, 0.28, stonek)
		kus("ReedTop", -1.7, 2.55, 0.55, 0.48, 0.8, 0.48, palice)
		kus("Lily", 1, 0.19, -0.25, 0.9, 0.1, 0.9, list)
		if uroven >= 2 then
			kus("Reed", 1.9, 1.35, 0.6, 0.28, 2.7, 0.28, stonek)
			kus("ReedTop", 1.9, 3.05, 0.6, 0.48, 0.8, 0.48, palice)
			kus("LilyBloom", 1, 0.39, -0.25, 0.4, 0.3, 0.4, kvet)
			kus("Glint", -0.7, 0.17, -0.5, 1.3, 0.06, 0.28, trpyt, true)
		end
		if uroven >= 3 then
			kus("Stone", -0.1, 0.35, 0.3, 1.1, 0.7, 1, kamen)
			kus("Jet", -0.1, 1.7, 0.3, 0.4, 2, 0.4, proud, true)
			kus("Spray", -0.1, 2.82, 0.3, 1.2, 0.26, 1.2, trpyt, true)
			kus("Lily", -1.1, 0.19, 0.35, 0.8, 0.1, 0.8, list)
		end
	elseif element == "Zeme" then -- balvany s mechem, kere, jantar a od urovne 2 strom
		local balvan, balvan2, mech = rgb(134, 128, 118), rgb(108, 102, 96), rgb(88, 150, 70)
		local ker, ker2, mlady = rgb(66, 134, 62), rgb(98, 170, 80), rgb(120, 190, 92)
		local jantar, kvet = rgb(255, 196, 84), rgb(255, 150, 170)
		kus("Boulder", -1.5, 0.9, 0, 2.2, 1.8, 1.3, balvan, false, otocit(0, 0.25, 0))
		kus("Boulder", 0.1, 0.5, -0.25, 1.3, 1, 1.1, balvan2)
		kus("Moss", -1.5, 1.89, 0, 1.6, 0.18, 1, mech, false, otocit(0, 0.25, 0))
		kus("Bush", 2, 0.75, 0.05, 1.8, 1.5, 1.5, ker)
		kus("Bush", 2.2, 1.85, 0.1, 1.1, 0.7, 1, ker2)
		kus("Gem", -1.2, 1, -0.68, 0.5, 0.5, 0.3, jantar, true, otocit(0, 0.25, 0.5))
		if uroven >= 2 then
			kus("Trunk", 0.7, 1.3, 0.45, 0.6, 2.6, 0.6, drevo)
			kus("Leaves", 0.7, 3.35, 0.45, 2.2, 1.6, 1.6, ker2)
			kus("Gem", 0.1, 1.2, -0.25, 0.4, 0.6, 0.4, jantar, true, otocit(0.2, 0.5, 0.2))
			kus("Bloom", 2.6, 1.3, -0.72, 0.35, 0.35, 0.2, kvet)
		end
		if uroven >= 3 then
			kus("Leaves", 0.8, 4.6, 0.45, 1.4, 1, 1.2, mlady)
			ozdoba("Ivy", misto * CFrame.new(0, 1.9, roh), Vector3.new(s - 6, 0.18, 0.5), mech)
			kus("Gem", -2.75, 0.7, -0.3, 0.5, 1.5, 0.5, jantar, true, otocit(0.15, 0.3, 0.3))
			kus("Gem", 2.95, 0.45, -0.4, 0.4, 1, 0.4, jantar, true, otocit(0.1, 0.2, -0.3))
		end
	elseif element == "Vzduch" then -- vetrnik, oblacky na zemi a od urovne 2 i nad plotem
		local oblak, oblak2, tyc = rgb(250, 252, 255), rgb(226, 240, 250), rgb(238, 228, 208)
		local zlata, stred, hvezda, vanek = rgb(255, 204, 96), rgb(255, 222, 120), rgb(255, 236, 150), rgb(206, 244, 255)
		kus("MillPost", 0, 1.7, 0.4, 0.5, 3.4, 0.5, tyc)
		-- Dve zkrizene lopatky maji ruznou tloustku, at se jejich plochy neprekryvaji
		kus("Blade", 0, 3.3, 0.1, 3.2, 0.5, 0.16, oblak, false, otocit(0, 0, math.pi / 4))
		kus("Blade", 0, 3.3, 0.1, 3.2, 0.5, 0.4, zlata, false, otocit(0, 0, -math.pi / 4))
		kus("Hub", 0, 3.3, -0.15, 0.45, 0.45, 0.2, stred, true)
		kus("Cloud", -2, 0.5, 0, 2, 1, 1.5, oblak)
		kus("Cloud", -1.7, 1.3, 0.1, 1.2, 0.6, 1, oblak)
		if uroven >= 2 then
			kus("Cloud", 2, 0.45, 0.05, 1.9, 0.9, 1.4, oblak)
			kus("Cloud", 2.3, 1.18, 0.05, 1, 0.56, 0.9, oblak2)
			for _, x in { -1, 1 } do
				ozdoba("Cloud", misto * CFrame.new(x * (roh - 0.9), 4.3, roh - 0.7), Vector3.new(2.6, 0.8, 1.6), oblak)
			end
		end
		if uroven >= 3 then
			for _, x in { -1, 1 } do
				ozdoba("Spark", misto * CFrame.new(x * (roh - 0.9), 5.15, roh - 0.7) * otocit(0, 0, math.pi / 4), Vector3.one * 0.5, hvezda, true)
			end
			kus("Cloud", 2.2, 5.1, 0.3, 2.4, 0.8, 1.4, oblak2)
			kus("Breeze", -2.6, 2.7, 0.2, 1.8, 0.14, 0.14, vanek, true) -- mimo kruh, ktery opisuji lopatky vetrniku
		end
	end
	return k
end

-- Habitat (zadani autora 19. 12.): ohrada pro vic mazlicku jednoho zivlu. misto = stred na povrchu travy.
-- Vraci stred podlahy, na ktere mazlicci stoji. Pocet svetel na prednich kulech ukazuje uroven.
function Krajina.habitat(rodic: Instance, misto: CFrame, h: Stavby.Habitat, napis: string): CFrame
	local model = Instance.new("Model")
	model.Name = "Home"
	local element, uroven = h.element, h.uroven
	local s = Stavby.stranaHabitatu(h)
	local meritko = (s - 1) / 11
	local barvy = PODLAHY[element] or PODLAHY.Zeme
	local zivel = Druhy.BARVY_ELEMENTU[element :: Druhy.Element] or barvy[1]
	-- Nizka podlaha po cele plose. Okraj kruhu ani rohy nemaji schod pod tlapkami.
	dil(model, "Base", misto * CFrame.new(0, 0.12, 0), Vector3.new(s, 0.24, s), barvy[2], Enum.Material.Plastic)
	dil(model, "Floor", misto * CFrame.new(0, 0.35, 0), Vector3.new(s - 1, 0.22, s - 1), barvy[1], Enum.Material.Plastic)
	local roh = s / 2 - 0.5
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local kul = misto * CFrame.new(x * roh, 1.25, z * roh)
			dil(model, "Post", kul, Vector3.new(1, 2, 1), drevo, Enum.Material.Plastic)
			dil(model, "Cap", kul * CFrame.new(0, 1.12, 0), Vector3.new(1, 0.24, 1), zivel, Enum.Material.Plastic).CanCollide = false
		end
		dil(model, "Post", misto * CFrame.new(x * roh, 1.16, 0), Vector3.new(0.8, 1.8, 0.8), drevo, Enum.Material.Plastic).CanCollide = false
		for i, y in { 0.86, 1.65 } do
			local barva = if i == 1 then drevo else zivel
			dil(model, "Fence", misto * CFrame.new(x * roh, y, 0), Vector3.new(0.34, 0.32, s - 2), barva, Enum.Material.Plastic).CanCollide = false
			local delka = s / 2 - 3.5
			dil(model, "Gate", misto * CFrame.new(x * (2.5 + delka / 2), y, -roh), Vector3.new(delka, 0.32, 0.34), barva, Enum.Material.Plastic).CanCollide = false
		end
		dil(model, "GatePost", misto * CFrame.new(x * 2.75, 1.1, -roh), Vector3.new(0.6, 1.7, 0.7), drevo, Enum.Material.Plastic).CanCollide = false
	end
	dil(model, "Fence", misto * CFrame.new(0, 1.65, roh), Vector3.new(s - 2, 0.32, 0.34), zivel, Enum.Material.Plastic).CanCollide = false
	dil(model, "Threshold", misto * CFrame.new(0, 0.36, -roh), Vector3.new(5, 0.28, 1), drevo, Enum.Material.Plastic)
	-- Uroven: jedno az tri svetla nad vchodem (strana ke spawnu)
	for i = 1, uroven do
		dil(model, "Star", misto * CFrame.new((i - (uroven + 1) / 2), 0.51, -roh), Vector3.new(0.45, 0.07, 0.45), rgb(255, 214, 90), Enum.Material.Neon).CanCollide = false
	end
	-- Prostredek ze sady HomeKit dodava zivlu jeho kulisy (lavove kameny, mušle, kapradi, oblaka)
	local stred = misto * CFrame.new(0, 0.49 - 0.3 * meritko, 0)
	local kulisy = HomeKit.create(element, stred, meritko)
	if kulisy then
		for _, p in kulisy:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanQuery = false
				-- Vysoke kulisy po stranach sady tvori u zadniho plotu dva zahonky.
				-- Nerostou pres hlavy mazlicku ani na nejvetsi podlaze.
				local pozice = stred:ToObjectSpace(p.CFrame)
				if math.abs(pozice.X) > 2 * meritko then
					local strana = math.sign(pozice.X)
					local pomer = 0.65 / meritko
					local zadni = misto * CFrame.new(strana * (s / 2 - 1.8), 0.49 - 0.3 * 0.65, s / 2 - 4.1)
					p.Size *= pomer
					p.CFrame = zadni * CFrame.Angles(0, -strana * math.pi / 2, 0)
						* CFrame.new(pozice.Position * pomer) * pozice.Rotation
				end
			end
		end
		Vybehy.kruh(kulisy, element)
		kulisy.Parent = model
	end
	local k = ozdobyHabitatu(model, misto, element, uroven, s)
	-- Vzor na podlaze, drobnosti u bocnich plotu a na urovni 3 dominanta (shared/Vybehy)
	Vybehy.postavit(model, misto, element, uroven, s, meritko, k, h.id)
	-- Cedulka se zivlem a obsazenosti
	local kul = dil(model, "Sign", misto * CFrame.new(-roh, 2.8, -roh), Vector3.new(0.36, 0.8, 0.36), drevo, Enum.Material.Plastic)
	kul.CanCollide = false
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(6, 0.94)
	tabule.StudsOffset = Vector3.new(0, 0.94, 0)
	tabule.MaxDistance = 48
	tabule.Parent = kul
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = napis
	text.Parent = tabule
	local velikost = Instance.new("UITextSizeConstraint")
	velikost.MinTextSize = 8
	velikost.MaxTextSize = 18
	velikost.Parent = text
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = rgb(30, 30, 30)
	obrys.Parent = text
	model.Parent = rodic
	return misto * CFrame.new(0, 0.49, 0)
end

-- Mince nad habitatem, ze ktereho se vyplati vybrat. pocet = 1 az 3 mince podle toho, kolik zlata ceka
-- (vic minci = vetsi hromadka). Vraci model, na ktery server povesi kliknuti.
function Krajina.mince(rodic: Instance, misto: CFrame, pocet: number?): Model
	local model = Instance.new("Model")
	model.Name = "Coin"
	local zlata = rgb(255, 200, 40)
	local natoceni = CFrame.Angles(0, math.rad(90), 0)
	-- Zarici obruba, hladke lice a svetly znak: kov byl za sera hnedy a mince zanikala (autor 24. 12.)
	local kotouc = dil(model, "Hlavni", misto * natoceni, Vector3.new(0.4, 3, 3), rgb(255, 176, 20), Enum.Material.Neon, Enum.PartType.Cylinder)
	kotouc.CanCollide = false
	dil(model, "Face", misto * natoceni, Vector3.new(0.5, 2.4, 2.4), rgb(255, 214, 60), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder).CanCollide = false
	dil(model, "Mark", misto, Vector3.new(0.6, 1.4, 0.6), rgb(255, 250, 215), Enum.Material.Neon).CanCollide = false
	-- Dalsi mince hromadky: mensi, niz a kousek za prvni, at se plochy neprekryvaji
	local dalsi = { CFrame.new(-1.6, -0.8, 0.6), CFrame.new(1.6, -0.9, -0.6) }
	for i = 2, math.clamp(pocet or 1, 1, 3) do
		local cf = misto * dalsi[i - 1] * CFrame.Angles(0, math.rad(90), 0)
		dil(model, "Extra", cf, Vector3.new(0.34, 2, 2), rgb(255, 176, 20), Enum.Material.Neon, Enum.PartType.Cylinder).CanCollide = false
	end
	-- Neviditelny kvadr kolem mince: at se da trefit mysi i prstem
	local zasah = Instance.new("Part")
	zasah.Name = "Hit"
	zasah.Anchored = true
	zasah.CanCollide = false
	zasah.CanTouch = false
	zasah.Transparency = 1
	zasah.Size = Vector3.new(4.5, 4.5, 4.5)
	zasah.CFrame = misto
	zasah.Parent = model
	local svetlo = Instance.new("PointLight")
	svetlo.Color = zlata
	svetlo.Range = 14
	svetlo.Brightness = 0.9
	svetlo.Parent = kotouc
	-- Stale drobne jiskry kolem, at je videt i zdalky, ze je co vybrat
	local trpyt = Instance.new("ParticleEmitter")
	trpyt.Name = "Shine"
	trpyt.Rate = 4
	trpyt.Lifetime = NumberRange.new(0.7, 1.1)
	trpyt.Speed = NumberRange.new(1.5, 3)
	trpyt.SpreadAngle = Vector2.new(180, 180)
	trpyt.Rotation = NumberRange.new(0, 360)
	trpyt.LightEmission = 1
	trpyt.Color = ColorSequence.new(rgb(255, 236, 150))
	trpyt.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 0) })
	trpyt.Parent = kotouc
	model.PrimaryPart = kotouc
	model.Parent = rodic
	return model
end

-- Kus neporadku na neuklizene zone. druh 1 az 6 urcuje vzhled, misto je na povrchu travy.
-- Prvni dil modelu se jmenuje "Hlavni" (na nem visi znacka pro hrace).
local SEDA = rgb(126, 130, 138)
local PLEVEL = rgb(74, 128, 62)
local STARE_DREVO = rgb(112, 84, 58)
local REZ = rgb(150, 82, 52)

function Krajina.neporadek(rodic: Instance, misto: CFrame, druh: number): Model
	local model = Instance.new("Model")
	model.Name = "Junk"
	local plast = Enum.Material.Plastic
	if druh == 1 then -- bedna
		dil(model, "Hlavni", misto * CFrame.new(0, 2, 0), Vector3.new(4, 4, 4), STARE_DREVO, plast)
		dil(model, "Lid", misto * CFrame.new(0.6, 4.2, 0.4) * CFrame.Angles(0, 0.5, 0.12), Vector3.new(4, 0.4, 2), drevo, plast).CanCollide = false
	elseif druh == 2 then -- kameny
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(5, 3, 4), SEDA, plast)
		dil(model, "Stone", misto * CFrame.new(2.6, 1, 2), Vector3.new(2, 2, 2), rgb(104, 108, 116), plast)
		dil(model, "Stone", misto * CFrame.new(-1, 3.5, 0.4), Vector3.new(2, 1, 2), rgb(146, 150, 158), plast).CanCollide = false
	elseif druh == 3 then -- plevel
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(3, 3, 3), PLEVEL, plast)
		dil(model, "Weed", misto * CFrame.new(2, 2, 1), Vector3.new(2, 4, 2), rgb(92, 150, 70), plast).CanCollide = false
		dil(model, "Weed", misto * CFrame.new(-2, 1, -1.4), Vector3.new(2, 2, 2), rgb(60, 110, 56), plast).CanCollide = false
		dil(model, "Weed", misto * CFrame.new(0.6, 1, -2.4), Vector3.new(2, 2, 2), rgb(104, 160, 76), plast).CanCollide = false
	elseif druh == 4 then -- klada a parez
		dil(model, "Hlavni", misto * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0.4, 0), Vector3.new(2.4, 2.4, 8), drevo, plast)
		dil(model, "Stump", misto * CFrame.new(3, 1, -2), Vector3.new(2, 2, 2), STARE_DREVO, plast)
	elseif druh == 5 then -- sud
		dil(model, "Hlavni", misto * CFrame.new(0, 2.2, 0), Vector3.new(3, 4.4, 3), REZ, plast)
		dil(model, "Band", misto * CFrame.new(0, 3.2, 0), Vector3.new(3.3, 0.5, 3.3), rgb(70, 74, 82), plast).CanCollide = false
		dil(model, "Band", misto * CFrame.new(0, 1.2, 0), Vector3.new(3.3, 0.5, 3.3), rgb(70, 74, 82), plast).CanCollide = false
	else -- rozbity plot
		dil(model, "Hlavni", misto * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, 0.35), Vector3.new(7, 0.8, 0.6), STARE_DREVO, plast)
		dil(model, "Post", misto * CFrame.new(-2.6, 1.5, 0), Vector3.new(1, 3, 1), drevo, plast)
		dil(model, "Post", misto * CFrame.new(2.4, 1, 0.3) * CFrame.Angles(0.3, 0, 0), Vector3.new(1, 2, 1), drevo, plast)
	end
	model.PrimaryPart = model:FindFirstChild("Hlavni") :: BasePart
	model.Parent = rodic
	return model
end

-- Cedule u zony, ktera je na prodej. Vraci kul, na ktery server povesi napis.
-- sirka = sirka desky (na moste je uzsi, at nezakryva, co na nem lezi).
function Krajina.cedule(rodic: Instance, misto: CFrame, sirka: number?): Part
	local kul = dil(rodic, "SignPost", misto * CFrame.new(0, 2.5, 0), Vector3.new(0.8, 5, 0.8), drevo, Enum.Material.Plastic)
	dil(rodic, "SignBoard", misto * CFrame.new(0, 4.6, -0.5), Vector3.new(sirka or 7, 2.6, 0.4), rgb(255, 201, 88), Enum.Material.Plastic).CanCollide = false
	return kul
end

return Krajina
