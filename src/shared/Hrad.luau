--!strict
-- Hrad lihne (zadani autora 19. 12.: "neco jako hrad, kde se ti lihnou vejce", nahore
-- "hnizdo, jako ma cap"). Vlastni navrh ve studs stylu: ctyri vezicky, hradby s branou smerem
-- ke spawnu a uprostred vysoka vez s velkym hnizdem z vetvi. Dalsi hnizda (vylepseni hradu)
-- sedi na dvou prednich vezickach. V okraji hnizda jsou kameny, ktere se rozsveci podle toho,
-- jak blizko je vylihnuti. Kdyz je vejce v hlavnim hnizde hotove, zazari majaky na zadnich vezich.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local HarborKit = require(ReplicatedStorage.Shared.HarborKit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Tvary = require(ReplicatedStorage.Shared.Tvary)

local Hrad = {}

Hrad.MAX_HNIZD = 3

local KAMEN = Color3.fromRGB(215, 205, 184)
local KAMEN_TMAVY = Color3.fromRGB(74, 83, 109)
local RIMSA = Color3.fromRGB(255, 234, 188)
local OKNO = Color3.fromRGB(35, 44, 71)
local SLAMA = Color3.fromRGB(226, 190, 96)
local STRECHA = Color3.fromRGB(196, 78, 60) -- prazdny hrad ma cervene strechy
local ZHASNUTO = Color3.fromRGB(70, 72, 84)
local ZLATA = Color3.fromRGB(255, 214, 90)
local DREVO = Color3.fromRGB(124, 92, 70)
local VETEV = Color3.fromRGB(104, 74, 52)
local VETEV_SVETLA = Color3.fromRGB(150, 112, 74)

local function dil(model: Model, jmeno: string, povrch: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	return Studs.dil(model, jmeno, povrch * CFrame.new(x, spodek + vyska / 2, z), Vector3.new(sx, vyska, sz), barva)
end

-- Okenni vyklené osteni s teplym svetlem. Barva strechy podle prvniho vejce.
local function okno(m: Model, cf: CFrame, x: number, y: number, z: number)
	dil(m, "Window", cf, x, y, z, 1.4, 2.7, 0.22, OKNO)
	dil(m, "Arch", cf, x, y + 2.7, z, 0.8, 0.42, 0.22, OKNO)
	dil(m, "Sill", cf, x, y - 0.25, z, 1.9, 0.3, 0.46, RIMSA)
	local sklo = dil(m, "Glass", cf, x, y + 0.35, z - 0.09, 0.66, 2, 0.14, ZLATA)
	sklo.Material = Enum.Material.Neon
end

local function strecha(m: Model, cf: CFrame, x: number, y: number, z: number, barva: Color3)
	for i = 0, 5 do
		local s = 7.5 - i * 1.2
		dil(m, "Roof", cf, x, y + i * 1.22, z, s, 1.22, s, barva:Lerp(OKNO, (5-i) * 0.065))
	end
	dil(m, "Finial", cf, x, y + 7.32, z, 1, 0.5, 1, ZLATA)
	dil(m, "Beacon", cf, x, y + 7.82, z, 0.82, 1.55, 0.82, ZHASNUTO).CanCollide = false
end

local function vlajka(m: Model, cf: CFrame, x: number, y: number, barva: Color3)
	dil(m, "Pole", cf, x, y, 3, 0.32, 5.2, 0.32, DREVO)
	dil(m, "Finial", cf, x, y + 5.2, 3, 0.56, 0.56, 0.56, ZLATA)
	dil(m, "Flag", cf, x + 1.65, y + 2.7, 3, 3.3, 2.2, 0.24, barva)
	for _, h in { 2.7, 4.14 } do
		dil(m, "FlagTip", cf, x + 3.88, y + h, 3, 1.16, 0.76, 0.24, barva)
	end
end

-- Vetev trcici z hnizda (jen na ozdobu)
local function vetev(model: Model, misto: CFrame, delka: number, barva: Color3)
	local v = Studs.dil(model, "Twig", misto, Vector3.new(0.35, 0.35, delka), barva)
	v.CanCollide = false
end

-- Capi hnizdo cislo n: miska z vetvi se slamou. Stred dna je v `misto`, pul = polovina strany misky.
-- V okraji je `kamenu` kamenu Crystal_<n>_<i>, ktere ukazuji postup lihnuti. Vraci vysku dna pro vejce.
local function hnizdo(model: Model, misto: CFrame, n: number, pul: number, velke: boolean): number
	local strana = pul * 2
	local dno = Studs.dil(model, "NestBase", misto * CFrame.new(0, 0.5, 0), Vector3.new(strana, 1, strana), VETEV)
	dno.CanCollide = false
	local slama = Studs.dil(model, "Hnizdo", misto * CFrame.new(0, 1.3, 0), Vector3.new(strana - 2, 0.6, strana - 2), SLAMA)
	slama.CanCollide = false
	local okraj = pul - 0.5
	local cislo = 0
	local function kamen(x: number, z: number)
		cislo += 1
		local k = Studs.dil(model, `Crystal_{n}_{cislo}`, misto * CFrame.new(x, 1.5, z), Vector3.new(1, 1, 1), VETEV)
		k.CanCollide = false
	end
	local function klacek(x: number, z: number, i: number)
		local vyska = if i % 2 == 0 then 0.8 else 1.2
		local k = Studs.dil(model, "Rim", misto * CFrame.new(x, 1 + vyska / 2, z), Vector3.new(1, vyska, 1), if i % 2 == 0 then VETEV_SVETLA else VETEV)
		k.CanCollide = false
	end
	if velke then
		-- Obvod 5 x 5: v rozich a uprostred stran kameny, mezi nimi klacky (po smeru hodin od brany)
		local obvod = { { 0, -1 }, { 1, -1 }, { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 } }
		for i, o in obvod do
			kamen(o[1] * okraj, o[2] * okraj)
			local dalsi = obvod[i % #obvod + 1]
			klacek((o[1] + dalsi[1]) / 2 * okraj, (o[2] + dalsi[2]) / 2 * okraj, i)
		end
		for i, uhel in { 20, 95, 160, 215, 290, 340 } do
			local smer = misto * CFrame.Angles(0, math.rad(uhel), 0)
			vetev(model, smer * CFrame.new(0, 1.1 + (i % 3) * 0.25, -(pul + 0.4)) * CFrame.Angles(math.rad(18), math.rad(i * 37), 0), 2.6, if i % 2 == 0 then VETEV_SVETLA else VETEV)
		end
	else
		-- Male hnizdo 3 x 3: ctyri kameny v rozich, klacky mezi nimi
		for i, o in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			kamen(o[1] * okraj, o[2] * okraj)
		end
		for i, o in { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } do
			klacek(o[1] * okraj, o[2] * okraj, i)
		end
		for i, uhel in { 45, 170, 280 } do
			local smer = misto * CFrame.Angles(0, math.rad(uhel), 0)
			vetev(model, smer * CFrame.new(0, 1.2, -(pul + 0.3)) * CFrame.Angles(math.rad(15), math.rad(i * 50), 0), 1.8, VETEV_SVETLA)
		end
	end
	return 1.4
end

local function vejce(model: Model, n: number, druh: Druhy.Druh, misto: CFrame, meritko: number)
	local vzhled = Tvary.elipsoidy(HarborKit.create("egg_" .. druh.id, misto, meritko))
	if vzhled then
		vzhled.Name = "Vejce_" .. n
		for _, prvek in vzhled:GetDescendants() do
			if prvek:IsA("BasePart") then
				prvek.CanCollide = false
			end
		end
		vzhled.Parent = model
	else
		-- Druh bez modelu dostane hranate vejce v barve druhu
		local nahradni = Studs.dil(model, "Vejce_" .. n, misto * CFrame.new(0, 2 * meritko, 0), Vector3.new(3, 4, 3) * meritko, druh.barva)
		nahradni.CanCollide = false
	end
end

-- Vyzdoba (zadani autora 20. 12.: vizualni stranka), nejvys 17 dilu: praporky na vezich se strechou,
-- dve pochodne na pilirich prujezdu a pruh latky v barve hradu pod klenbou brany. Jen na pohled:
-- nekoliduje a nejde zasahnout mysi ani paprskem. Pochodne visi na celech piliru, do prujezdu nezasahuji.
local function vyzdoba(model: Model, povrch: CFrame, barva: Color3, pocet: number)
	local function ozdoba(jmeno: string, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barvaDilu: Color3): Part
		local p = dil(model, jmeno, povrch, x, spodek, z, sx, vyska, sz, barvaDilu)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		return p
	end
	for _, s in { -1, 1 } do
		-- Praporek na zerdi nad majakem strechy. Predni vez ho ma, jen dokud na ni neni hnizdo.
		-- Zadni prava vez ho nema: primo nad ni vlaji cipy prave vlajky hlavni veze a zerd by jimi prochazela.
		for _, predni in { true, false } do
			local stavet = if predni then pocet < (if s < 0 then 2 else 3) else s < 0
			if stavet then
				local vrch = (if predni then 14 else 19) + 9.37
				local z = if predni then -3 else 3
				ozdoba("PennantPole", 9 * s, vrch, z, 0.3, 2.6, 0.3, DREVO)
				ozdoba("Pennant", 9 * s + 1.05, vrch + 1.5, z, 1.8, 1, 0.2, barva)
			end
		end
		-- Pochoden na cele piliru vedle prujezdu
		ozdoba("Torch", 3.5 * s, 4.4, -6.05, 0.4, 1.6, 0.4, DREVO)
		ozdoba("TorchCup", 3.5 * s, 6, -6.05, 0.7, 0.25, 0.7, ZLATA)
		local plamen = ozdoba("TorchFlame", 3.5 * s, 6.25, -6.05, 0.6, 0.9, 0.6, Color3.fromRGB(255, 170, 70))
		plamen.Material = Enum.Material.Neon
		plamen.CastShadow = false
		local zare = Instance.new("PointLight")
		zare.Color = Color3.fromRGB(255, 190, 110)
		zare.Range = 12
		zare.Brightness = 1.1
		zare.Shadows = false
		zare.Parent = plamen
	end
	-- Latka pod klenbou: pruh pres celou sirku prujezdu, zlaty lem a tri cipy
	ozdoba("Drape", 0, 7.5, -5.95, 6, 0.8, 0.2, barva)
	ozdoba("DrapeTrim", 0, 8.3, -5.95, 6, 0.16, 0.24, ZLATA)
	for _, x in { -2, 0, 2 } do
		local delka = if x == 0 then 0.9 else 0.6
		ozdoba("DrapeTip", x, 7.5 - delka, -5.95, 1, delka, 0.2, barva)
	end
end

-- Kde lezi dno hnizda n (vzhledem k povrchu) a jak je velke
local HNIZDA = {
	{ misto = CFrame.new(0, 26, 0), pul = 2.5, velke = true, meritko = 1.8 },
	{ misto = CFrame.new(-9, 14, -3), pul = 1.5, velke = false, meritko = 1.1 },
	{ misto = CFrame.new(9, 14, -3), pul = 1.5, velke = false, meritko = 1.1 },
}

function Hrad.postavit(povrch: CFrame, jmeno: string, pocet: number, druhy: { [number]: Druhy.Druh }, pruchod: boolean?): Model
	local model = Instance.new("Model")
	model.Name = jmeno
	local hlavni = druhy[1]
	local barva = if hlavni then Druhy.BARVY_ELEMENTU[hlavni.elementy[1]] else STRECHA
	-- Klenuty prujezd po puvodni ceste. Vejce se odevzdava pred vstupem.
	dil(model, "Bridge", povrch, 0, 0, 0, 6, 0.22, 14, DREVO)
	for _, s in { -1, 1 } do
		dil(model, "Inlay", povrch, s * 2.7, 0.22, 0, 0.24, 0.06, 14, ZLATA)
		dil(model, "Pier", povrch, s * 3.5, 0, 0, 1, 10, 11.6, KAMEN_TMAVY)
		dil(model, "Corbel", povrch, s * 2.7, 7.4, 0, 0.6, 1.6, 11.6, KAMEN)
		dil(model, "Corbel", povrch, s * 2, 8.2, 0, 0.8, 0.8, 11.6, RIMSA)
		-- Na plnem starem ostrove zustane pod bocnimi vezemi volna arkada.
		local spodek = if pruchod then 9 else 0
		dil(model, "Wall", povrch, 6 * s, spodek, 0, 4, 13 - spodek, 10, KAMEN)
		dil(model, "Banner", povrch, 5 * s, 9.2, -5.15, 1.65, 3.6, 0.22, barva)
		dil(model, "Braid", povrch, 5 * s, 9.22, -5.3, 1.65, 0.35, 0.12, ZLATA)
		if not pruchod then
			dil(model, "WallBase", povrch, 6 * s, 0, 0, 4, 1.4, 11, KAMEN_TMAVY)
			okno(model, povrch, 4.95 * s, 3.7, -5.05)
		end
		-- Stupnovite spire vzadu, predni vez ma bud strechu nebo skutecne druhe/treti hnizdo.
		for _, predni in { true, false } do
			local x = 9 * s
			local z = if predni then -3 else 3
			local vrch = if predni then 14 else 19
			dil(model, "Tower", povrch, x, spodek, z, 5.8, vrch - spodek, 5.8, KAMEN)
			dil(model, "Plinth", povrch, x, spodek, z, 6, 1.5, 6, KAMEN_TMAVY)
			dil(model, "Cornice", povrch, x, vrch - 1.4, z, 6.5, 0.65, 6.5, RIMSA)
			dil(model, "Parapet", povrch, x, vrch - 0.75, z, 7, 0.75, 7, KAMEN_TMAVY)
			if not pruchod then
				dil(model, "Belt", povrch, x, 6.8, z, 6, 0.55, 6, RIMSA)
				if predni then okno(model, povrch, x, 2.85, z - 2.92) end
			end
			if predni then okno(model, povrch, x, 9.25, z - 2.92) end
			local bocni = povrch * CFrame.Angles(0, -s * math.pi / 2, 0)
			okno(model, bocni, z * s, vrch - 5, -11.94)
			if not predni or pocet < (if s < 0 then 2 else 3) then
				strecha(model, povrch, x, vrch, z, barva)
			end
		end
	end
	dil(model, "Arch", povrch, 0, 9, 0, 8, 3, 11.6, KAMEN)
	dil(model, "Keystone", povrch, 0, 8.65, -5.95, 1.6, 2.3, 0.6, ZLATA)
	dil(model, "Keep", povrch, 0, 12, 0, 11, 12.5, 9, KAMEN)
	dil(model, "Gallery", povrch, 0, 11.7, 0, 12, 1.1, 12, KAMEN_TMAVY)
	for x = -5, 5, 2 do
		dil(model, "Merlon", povrch, x, 12.8, -5.45, 1, 1.1, 1, RIMSA)
	end
	for _, s in { -1, 1 } do
		local cf = if s == 1 then povrch else povrch * CFrame.Angles(0, math.pi, 0)
		for _, x in { -3.4, 0, 3.4 } do
			okno(model, cf, x, 15, -4.55)
		end
		dil(model, "Standard", cf, 0, 19.2, -4.62, 3.6, 4.3, 0.28, barva)
		local znak = dil(model, "Crest", cf, 0, 20.25, -4.83, 1.9, 1.9, 0.22, ZLATA)
		znak.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
		vlajka(model, povrch, s * 5.3, 26, barva)
	end
	dil(model, "Cornice", povrch, 0, 24.5, 0, 12, 0.7, 10, RIMSA)
	dil(model, "Crown", povrch, 0, 25.2, 0, 13, 0.8, 11, KAMEN_TMAVY)
	for _, z in { -5, 5 } do
		for x = -6, 6, 2 do
			dil(model, "Merlon", povrch, x, 26, z, 1, 1.3, 1, KAMEN)
		end
	end

	for n = 1, math.clamp(pocet, 1, Hrad.MAX_HNIZD) do
		local h = HNIZDA[n]
		local misto = povrch * h.misto
		-- Zachovat nazvy krystalu primo v modelu pro Hrad.postup.
		local kos = Instance.new("Model")
		kos.WorldPivot = misto
		local dno = hnizdo(kos, misto, n, h.pul, h.velke) * 2
		kos:ScaleTo(2)
		for _, cast in kos:GetChildren() do cast.Parent = model end
		kos:Destroy()
		local druh = druhy[n]
		if druh then
			vejce(model, n, druh, misto * CFrame.new(0, dno, 0), h.meritko)
		end
		model:SetAttribute("Sviti_" .. n, -1)
	end
	vyzdoba(model, povrch, barva, pocet)
	return model
end

-- Rozsviti kameny hnizda n podle postupu lihnuti (podil 0 az 1). Hotove vejce v hlavnim hnizde
-- rozzari i majaky. Meni dily jen tehdy, kdyz se pocet rozsvicenych zmenil.
function Hrad.postup(model: Model, n: number, druh: Druhy.Druh?, podil: number)
	local kamenu = if n == 1 then 8 else 4
	local hotovo = druh ~= nil and podil >= 1
	local sviti = if druh then math.clamp(math.floor(podil * kamenu), 0, kamenu) else 0
	local klic = if hotovo then kamenu + 1 else sviti
	if model:GetAttribute("Sviti_" .. n) == klic then
		return
	end
	model:SetAttribute("Sviti_" .. n, klic)
	local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else ZHASNUTO
	local predpona = `Crystal_{n}_`
	for _, prvek in model:GetChildren() do
		if not prvek:IsA("BasePart") then
			continue
		end
		if string.sub(prvek.Name, 1, #predpona) == predpona then
			local cislo = tonumber(string.sub(prvek.Name, #predpona + 1)) or 0
			local zapnuto = cislo <= sviti
			prvek.Color = if hotovo then ZLATA elseif zapnuto then barva else VETEV
			prvek.Material = if zapnuto then Enum.Material.Neon else Enum.Material.Plastic
		elseif n == 1 and prvek.Name == "Beacon" then
			prvek.Color = if hotovo then ZLATA else ZHASNUTO
			prvek.Material = if hotovo then Enum.Material.Neon else Enum.Material.Plastic
			local svetlo = prvek:FindFirstChildOfClass("PointLight")
			if hotovo and not svetlo then
				local nove = Instance.new("PointLight")
				nove.Color = ZLATA
				nove.Range = 9
				nove.Brightness = 0.5
				nove.Parent = prvek
			elseif svetlo and not hotovo then
				svetlo:Destroy()
			end
		end
	end
end

return Hrad
