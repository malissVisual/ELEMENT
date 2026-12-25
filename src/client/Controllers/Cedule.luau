--!strict
-- Cedule parcel, mostu a ruin (24. 12.): z dalky jen maly stitek s cenou, zamkem nebo lupou, cely text ma
-- jedina cedule, a to ta nejblizsi do CTENI studu. Server ke kazde ceduli dava velky napis (Systems/Uklid,
-- Systems/Budovy); ten se tu mistne vypne a jeho text se pouzije na kartu. Stitky, ktere by se na obrazovce
-- prekryvaly, se schovaji: prednost ma karta, pak cedule, ktere jde koupit, pak ty blizsi.
-- Souboj schovava vsechny BillboardGui sam pres PlayerToHideFrom (Controllers/Zapas), tady staci Enabled.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)

local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)

local Cedule = {}

local hrac = Players.LocalPlayer

local PREHLED = 0.2 -- jak casto se hledaji nove cedule a pocita prekryti
local OSTROV = 260 -- ostrovy dal od hrace se neprohlizeji (velke napisy serveru konci na 120)
local CTENI = 18 -- z teto dalky je videt cely text
local NAVIC = 2.5 -- karta preskoci na jinou ceduli, az kdyz je o tolik bliz
local MEZERA = 6 -- px mezi stitky na obrazovce

type Zaznam = {
	kotva: BasePart,
	stitek: BillboardGui,
	karta: BillboardGui?,
	text: string,
	ikona: string,
	cena: number?,
	cenaText: TextLabel?,
	mam: boolean?, -- ma hrac na cenu? nil = jeste se nepocitalo
	dohled: number,
	sirka: number,
	prednost: number, -- mensi cislo vyhrava
	vyska: number, -- stitek nad stredem kotvy (study)
	dal: number,
}

local zaznamy: { [BasePart]: Zaznam } = {}
local ctena: BasePart? = nil

local function tabule(kotva: BasePart, jmeno: string, sirka: number, vyska: number, nad: number, dohled: number): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = jmeno
	g.Size = UDim2.fromOffset(sirka, vyska)
	g.SizeOffset = Vector2.new(0, 0.5)
	g.StudsOffsetWorldSpace = Vector3.new(0, nad, 0)
	g.LightInfluence = 0
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.MaxDistance = dohled
	g.ResetOnSpawn = false
	g.Enabled = false
	g.Parent = kotva
	return g
end

local function podklad(g: BillboardGui, sirka: number, vyska: number): Frame
	local f = Styl.ram(g, "Back", 0, 0, sirka, vyska, Styl.PANEL, 10)
	Styl.podlozka(f)
	return f
end

-- Obrazek primo na prkne cedule, at neni prazdne
local function obrazekNaPrkno(prkno: Instance?, ikona: string)
	if not prkno or not prkno:IsA("BasePart") or prkno:FindFirstChild("SignIcon") then
		return
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "SignIcon"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.MaxDistance = 70
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f.Parent = g
	Obrazky.ikona(f, ikona, UDim2.fromScale(0.5, 0.5), 60)
	g.Parent = prkno
end

local function pridat(kotva: BasePart, napis: BillboardGui, ikona: string, cena: number?, dohled: number, prednost: number, vyska: number)
	local popis = napis:FindFirstChildOfClass("TextLabel")
	napis.Enabled = false
	local castka = if cena then Styl.sCarkami(cena) else ""
	local sirka = if cena then 44 + #castka * 10 else 36
	local g = tabule(kotva, "SignChip", sirka, 34, vyska, dohled)
	local f = podklad(g, sirka, 34)
	Obrazky.ikona(f, ikona, if cena then UDim2.new(0, 19, 0.5, 0) else UDim2.fromScale(0.5, 0.5), 22)
	local cenaText: TextLabel? = nil
	if cena then
		local t = Styl.text(f, "Price", 34, 5, sirka - 42, 24, 18, Styl.TEXT, Enum.TextXAlignment.Left)
		t.Text = castka
		cenaText = t
	end
	zaznamy[kotva] = {
		kotva = kotva,
		stitek = g,
		karta = nil,
		text = if popis then popis.Text else "",
		ikona = ikona,
		cena = cena,
		cenaText = cenaText,
		mam = nil,
		dohled = dohled,
		sirka = sirka,
		prednost = prednost,
		vyska = vyska,
		dal = math.huge,
	}
end

-- Karta s celym textem: vlevo obrazek, vpravo nadpis (prvni radek) a rada
local function ukazatKartu(z: Zaznam)
	if z.karta then
		z.karta.Enabled = true
		return
	end
	local radky = string.split(z.text, "\n")
	local rada = radky[2]
	local dlouha = rada ~= nil and #rada > 40
	local sirka = if rada then 320 else math.clamp(60 + #radky[1] * 10, 130, 320)
	local vyska = if not rada then 40 elseif dlouha then 80 else 60
	local g = tabule(z.kotva, "SignCard", sirka, vyska, z.vyska, 90)
	g.AlwaysOnTop = true
	local f = podklad(g, sirka, vyska)
	Obrazky.ikona(f, z.ikona, UDim2.new(0, 26, 0.5, 0), if rada then 34 else 26)
	local titul = Styl.text(f, "Title", 50, if rada then 7 else 8, sirka - 62, 24, 19, Styl.TEXT, Enum.TextXAlignment.Left)
	titul.Text = radky[1]
	if rada then
		local t = Styl.text(f, "Hint", 50, 32, sirka - 62, if dlouha then 40 else 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
		t.TextWrapped = true
		t.Text = rada
	end
	g.Enabled = true
	z.karta = g
end

local function zahodit(z: Zaznam)
	z.stitek:Destroy()
	if z.karta then
		z.karta:Destroy()
	end
	zaznamy[z.kotva] = nil
end

local function napisServeru(kotva: Instance): BillboardGui?
	for _, d in kotva:GetChildren() do
		if d:IsA("BillboardGui") and d.Name ~= "SignChip" and d.Name ~= "SignCard" then
			return d
		end
	end
	return nil
end

local function parcelaNeboMost(prvek: Instance, muj: boolean)
	local kul = prvek:FindFirstChild("SignPost")
	if not kul or not kul:IsA("BasePart") or zaznamy[kul] then
		return
	end
	local napis = napisServeru(kul)
	local druh, cislo = string.match(prvek.Name, "^(%a+)_(%d+)$")
	local n = tonumber(cislo)
	if not napis or not napis:FindFirstChildOfClass("TextLabel") or not n then
		return -- napis dorazi pozdeji nez kul
	end
	local cena = (if druh == "Bridge" then Mosty.cena(n) else Zony.cena(n)) or 0
	local kupovat = prvek:GetAttribute("Kupovat") == true
	local popis = napis:FindFirstChildOfClass("TextLabel")
	local ruina = druh == "Zone" and popis ~= nil and popis.Text == Texty.zonaSRuinou(cena, kupovat)
	local ikona = if ruina then "Najit" elseif kupovat then (if druh == "Bridge" then "Most" else "Zlato") else "Zamek"
	if kupovat and muj then
		pridat(kul, napis, ikona, cena, 110, 1, 3.7)
	else
		pridat(kul, napis, ikona, nil, 46, 3, 3.7)
	end
	obrazekNaPrkno(prvek:FindFirstChild("SignBoard"), ikona)
end

local function najit(kde: Vector3)
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if not ostrovy then
		return
	end
	local mujOstrov = "Ostrov_" .. tostring(hrac:GetAttribute("Ostrov"))
	for _, ostrov in ostrovy:GetChildren() do
		local obsah = ostrov:FindFirstChild("Obsah")
		if not obsah or not ostrov:IsA("Model") or (ostrov:GetPivot().Position - kde).Magnitude > OSTROV then
			continue
		end
		local zony = obsah:FindFirstChild("Zones")
		if zony then
			for _, prvek in zony:GetChildren() do
				parcelaNeboMost(prvek, ostrov.Name == mujOstrov)
			end
		end
		for _, jmeno in { "ArenaRuin", "DenRuin" } do
			local ruina = obsah:FindFirstChild(jmeno)
			local kotva = ruina and ruina:FindFirstChild("RuinSign")
			if kotva and kotva:IsA("BasePart") and not zaznamy[kotva] then
				local napis = napisServeru(kotva)
				if napis and napis:FindFirstChildOfClass("TextLabel") then
					pridat(kotva, napis, "Najit", nil, 70, 2, 0)
				end
			end
		end
	end
end

type Obdelnik = { x0: number, y0: number, x1: number, y1: number }

local function prehled()
	local postava = hrac.Character
	local kamera = workspace.CurrentCamera
	if not postava or not kamera then
		return
	end
	local kde = postava:GetPivot().Position
	najit(kde)

	local rada: { Zaznam } = {}
	local nej: Zaznam? = nil
	for kotva, z in zaznamy do
		if not kotva:IsDescendantOf(workspace) then
			zahodit(z)
			continue
		end
		local rozdil = kotva.Position - kde
		z.dal = Vector3.new(rozdil.X, 0, rozdil.Z).Magnitude -- cedule ruiny visi vysoko, plati vzdalenost po zemi
		if kotva == ctena then
			z.dal -= NAVIC
		end
		if z.dal <= CTENI and math.abs(rozdil.Y) < 14 and (not nej or z.dal < nej.dal) then
			nej = z
		end
		table.insert(rada, z)
	end
	ctena = if nej then nej.kotva else nil
	table.sort(rada, function(a, b)
		if (a == nej) ~= (b == nej) then
			return a == nej
		elseif a.prednost ~= b.prednost then
			return a.prednost < b.prednost
		end
		return a.dal < b.dal
	end)
	local zlato = hrac:GetAttribute("Zlato")
	local zabrano: { Obdelnik } = {}
	for _, z in rada do
		if z == nej then
			ukazatKartu(z)
		elseif z.karta then
			z.karta.Enabled = false
		end
		local videt = z == nej
		local bod, naObrazovce = kamera:WorldToViewportPoint(z.kotva.Position + Vector3.new(0, z.vyska, 0))
		if naObrazovce and bod.Z <= z.dohled + 1 then
			local karta = if z == nej then z.karta else nil
			local sirka = if karta then karta.Size.X.Offset else z.sirka
			local vyska = if karta then karta.Size.Y.Offset else 34
			local o: Obdelnik = { x0 = bod.X - sirka / 2 - MEZERA, y0 = bod.Y - vyska - MEZERA, x1 = bod.X + sirka / 2 + MEZERA, y1 = bod.Y }
			videt = true
			for _, j in zabrano do
				if o.x0 < j.x1 and o.x1 > j.x0 and o.y0 < j.y1 and o.y1 > j.y0 then
					videt = false
					break
				end
			end
			if videt then
				table.insert(zabrano, o)
			end
		end
		z.stitek.Enabled = videt and z ~= nej
		-- Cena, na kterou hrac nema, je cervena
		local cena, t = z.cena, z.cenaText
		if cena and t then
			local mam = typeof(zlato) ~= "number" or zlato >= cena
			if mam ~= z.mam then
				z.mam = mam
				t.TextColor3 = if mam then Styl.TEXT else Styl.CHYBI
			end
		end
	end
end

function Cedule.start()
	local od = 0
	RunService.PreRender:Connect(function(dt: number)
		od += dt
		if od >= PREHLED then
			od = 0
			prehled()
		end
	end)
end

return Cedule
