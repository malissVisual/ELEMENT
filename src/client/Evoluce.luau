--!strict
-- Promena partaka do dalsi faze (Baby > Junior > Adult), kdyz jde vedle hrace. Ve vybehu ma svou scenu
-- Controllers/Krmeni; partak se do 0.43.0 jen vymenil za vetsi model a hrac si promeny nevsiml.
--   nabiti      zvedne se, trese se a zesvetla, kostky v barvach zivlu se k nemu stahuji
--   stridani    svetla silueta blika mezi starou a novou podobou, cim dal rychleji
--   vybuch      zablesk, kostky odleti, nova podoba vyskoci v plne barve a raduje se
-- Majitel to vidi jako kratky film (Sceny.film) se jmenem a silou predtim a potom, ostatni bez filmu.
-- Jen na pohled: o urovni rozhodl server. Skutecneho partaka po tu dobu schova Controllers/Partak.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Pohyb = require(script.Parent.PohybMazlicka)
local Sceny = require(script.Parent.Sceny)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local Evoluce = {}

local NABITI = 1.2
local VYBUCH = 2.7 -- konec stridani
local KONEC = 5.1
local ROST = 0.45 -- nova podoba doroste po vybuchu
local KOSTEK = 14
local POLE = 45
local SKLON = math.rad(14)
local BILA = Color3.fromRGB(255, 252, 236)

export type Popis = {
	misto: Vector3, -- zem pod partakem
	druh: Druhy.Druh,
	pred: number, -- uroven predtim a potom
	level: number,
	krokPred: number, -- velikost kostky modelu predtim a potom (StudsPets.create)
	krok: number,
	moje: boolean,
	konec: () -> (), -- zavola se prave jednou
}

Evoluce.NEJDELE = KONEC + 2

local function vyska(model: Model): number
	local stred, rozmery = model:GetBoundingBox()
	return stred.Position.Y + rozmery.Y / 2
end

-- Odkud se divat: co nejbliz soucasnemu pohledu, ale tak, aby v ceste nic nestalo
local function vybratSmer(stred: Vector3, dal: number): Vector3
	local kamera = workspace.CurrentCamera
	local k = if kamera then (kamera.CFrame.Position - stred) * Vector3.new(1, 0, 1) else Vector3.zAxis
	k = if k.Magnitude > 0.5 then k.Unit else Vector3.zAxis
	local filtr = RaycastParams.new()
	local mimo: { Instance } = {}
	for _, kdo in Players:GetPlayers() do
		-- Vlastni postava v ceste vadi: jinak by film ukazoval zada hrace
		if kdo.Character and kdo ~= Players.LocalPlayer then
			table.insert(mimo, kdo.Character)
		end
	end
	filtr.FilterDescendantsInstances = mimo
	-- Hrac nesmi stat ani za mazlickem: zabiral by mu pozadi. Kdyz to jinak nejde, staci volna cesta.
	local postava = Players.LocalPlayer.Character
	local kHraci = if postava then (postava:GetPivot().Position - stred) * Vector3.new(1, 0, 1) else Vector3.zero
	local blizko = kHraci.Magnitude > 0.1 and kHraci.Magnitude < 9
	local nouzovy: Vector3? = nil
	for _, stupne in { 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 } do
		local smer = CFrame.Angles(0, math.rad(stupne), 0):VectorToWorldSpace(k)
		local ke = smer * dal * math.cos(SKLON) + Vector3.new(0, dal * math.sin(SKLON), 0)
		if not workspace:Raycast(stred, ke * 1.1, filtr) then
			if not blizko or -smer:Dot(kHraci.Unit) < 0.45 then
				return smer
			end
			nouzovy = nouzovy or smer
		end
	end
	if nouzovy then
		return nouzovy
	end
	return k
end

-- Napis nad promenenym mazlickem pro toho, kdo nema film
local function napis(misto: Vector3, text: string)
	local kotva = Sceny.kotva(workspace, "EvolveText", misto, 2)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(7, 1.1)
	tabule.MaxDistance = 90
	tabule.Parent = kotva
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = Sceny.FONT
	t.TextScaled = true
	t.TextColor3 = Sceny.ZLATA
	t.TextStrokeColor3 = Sceny.TMAVA
	t.TextStrokeTransparency = 0.1
	t.Text = text
	t.Parent = tabule
	TweenService:Create(tabule, TweenInfo.new(1.8), { StudsOffset = Vector3.new(0, 1.6, 0) }):Play()
end

-- Prehraje promenu. false = model se nepovedl postavit, volajici si povyseni oslavi sam.
function Evoluce.prehrat(p: Popis): boolean
	local fazePred, faze = Druhy.faze(p.pred), Druhy.faze(p.level)
	local stary = StudsPets.create(p.druh.id, CFrame.identity, p.krokPred, fazePred)
	local novy = StudsPets.create(p.druh.id, CFrame.identity, p.krok, faze)
	if not stary or not novy then
		return false
	end
	local vyskaPred, vyskaPo = vyska(stary), vyska(novy)
	local meritko = novy:GetScale()
	local velky = math.max(vyskaPred, vyskaPo)
	local _, rozmery = novy:GetBoundingBox()
	local polomer = math.max(rozmery.X, rozmery.Z) / 2

	local slozka = Instance.new("Folder")
	slozka.Name = "Evolution"
	slozka.Parent = workspace
	local dal = math.max(velky / 0.4, polomer * 2 / 0.8) / (2 * math.tan(math.rad(POLE / 2)))
	local smer = vybratSmer(p.misto + Vector3.new(0, velky * 0.6, 0), dal)
	local zaklad = CFrame.lookAt(p.misto, p.misto + smer) -- celem ke kamere

	local silueta = Instance.new("Highlight")
	silueta.Name = "Glow"
	silueta.FillColor = BILA
	silueta.OutlineColor = Druhy.BARVY_ELEMENTU[p.druh.elementy[1]]
	silueta.FillTransparency = 1
	silueta.OutlineTransparency = 1
	silueta.DepthMode = Enum.HighlightDepthMode.Occluded
	silueta.Parent = slozka

	local kostky: { Part } = {}
	for i = 1, KOSTEK do
		local d = Sceny.kotva(slozka, "Spark", p.misto)
		d.Transparency = 0
		d.CastShadow = false
		d.Material = Enum.Material.SmoothPlastic
		d.Color = if i % 3 == 0 then Sceny.ZLATA else Druhy.BARVY_ELEMENTU[p.druh.elementy[(i - 1) % #p.druh.elementy + 1]]
		d.Size = Vector3.one * velky * 0.09
		kostky[i] = d
	end

	local hodiny, stridani, ukazuje = 0, 0, 0
	local vybuchl, hotovo = false, false
	local odchodOd: number? = nil -- film skoncil, model pocka, nez se kamera vrati k hraci
	local figurka: Pohyb.Figurka? = nil
	local film: Sceny.Film? = nil
	local spojeni: RBXScriptConnection? = nil

	local function skoncit()
		if hotovo then
			return
		end
		hotovo = true
		if spojeni then
			spojeni:Disconnect()
		end
		slozka:Destroy()
		stary:Destroy()
		novy:Destroy()
		p.konec()
	end

	-- 1 = stara podoba, 2 = nova
	local function ukazat(ktera: number)
		if ukazuje ~= ktera then
			ukazuje = ktera
			stary.Parent = if ktera == 1 then slozka else nil
			novy.Parent = if ktera == 2 then slozka else nil
			silueta.Adornee = if ktera == 1 then stary else novy
		end
	end
	ukazat(1)
	stary:PivotTo(zaklad)

	local function krok(dt: number)
		hodiny += dt * Sceny.rychlost("PetCareSpeed")
		local t = hodiny
		if odchodOd and t >= odchodOd or not odchodOd and t >= (if film then KONEC + 1.5 else KONEC) then
			skoncit()
			return
		end
		if t < VYBUCH then
			local u = math.clamp(t / NABITI, 0, 1)
			local v = math.clamp((t - NABITI) / (VYBUCH - NABITI), 0, 1)
			local nahoru = velky * 0.35 * Sceny.hladce(u) + velky * 0.03 * math.sin(t * 8)
			local tres = velky * 0.025 * u * math.sin(t * 55)
			local kde = zaklad * CFrame.new(tres, nahoru, 0) * CFrame.Angles(0, v * v * 4 * math.pi, 0)
			silueta.FillTransparency = 1 - Sceny.hladce(u)
			silueta.OutlineTransparency = 1 - u
			if v > 0 then
				stridani += dt * (3 + 13 * v)
				local ktera = if math.floor(stridani) % 2 == 1 then 2 else 1
				if ktera ~= ukazuje then
					ukazat(ktera)
					if p.moje then
						Zvuky.hrat("plod", 0.7 + 0.8 * v)
					end
				end
				novy:ScaleTo(meritko * math.clamp(vyskaPred / vyskaPo + (1 - vyskaPred / vyskaPo) * v, 0.3, 1))
			end
			(if ukazuje == 1 then stary else novy):PivotTo(kde)
			local cely = t / VYBUCH
			for i, d in kostky do
				local uhel = i / KOSTEK * 2 * math.pi + t * (1.5 + 5 * cely)
				local r = (polomer + velky * 0.9) * (1 - 0.7 * cely * cely) * math.min(1, t * 4)
				local y = nahoru + velky * (0.1 + 0.9 * ((i * 0.37 + t * 0.6) % 1))
				d.CFrame = CFrame.new(p.misto + Vector3.new(math.cos(uhel) * r, y, math.sin(uhel) * r)) * CFrame.Angles(uhel, uhel * 2, 0)
			end
			return
		end
		local po = t - VYBUCH
		if not vybuchl then
			vybuchl = true
			ukazat(2)
			local stred = p.misto + Vector3.new(0, vyskaPo * 0.6, 0)
			for i, d in kostky do
				local uhel = i / KOSTEK * 2 * math.pi
				TweenService:Create(d, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = stred + Vector3.new(math.cos(uhel), 0.5 * math.sin(i * 2.4), math.sin(uhel)) * velky * 2.6,
					Size = Vector3.one * 0.02,
				}):Play()
			end
			Sceny.castice("EvolveStars", stred, {
				barva = Sceny.ZLATA, barva2 = Druhy.BARVY_ELEMENTU[p.druh.elementy[1]], pocet = 40, velikost = velky * 0.22,
				rychlost = NumberRange.new(velky * 3, velky * 6), zivot = NumberRange.new(0.6, 1.1), rozptyl = 180, tiha = velky * 5,
			})
			Sceny.castice("EvolveRing", p.misto + Vector3.new(0, 0.3, 0), {
				barva = Sceny.BILA, barva2 = Sceny.ZLATA, pocet = 30, velikost = velky * 0.2,
				rychlost = NumberRange.new(velky * 5, velky * 5.6), zivot = NumberRange.new(0.5, 0.7), rozptyl = 0, tiha = 0, brzda = 3, kolem = true,
			})
			if p.moje then
				Zvuky.hrat("rust")
				Zvuky.hrat("vyhra", 1.2)
			end
			if film then
				Sceny.zablesk(film, 0.8, 0.45)
				Sceny.otrast(film, 0.35)
				Sceny.napsat(film, {
					maly = `{Texty.FAZE[fazePred] or ""}  →  {Texty.FAZE[faze] or ""}`,
					velky = Texty.vyrostl(p.druh.jmeno, faze),
					srovnani = {
						{ klic = "Souboj", popis = Texty.VYROSTL_SILA, od = Boj.bojovnik(p.druh, p.pred).sila, na = Boj.bojovnik(p.druh, p.level).sila },
						{ klic = "Zlato", popis = Texty.VYROSTL_ZLATO, od = Druhy.prijem(p.druh, p.pred), na = Druhy.prijem(p.druh, p.level) },
					},
				})
			else
				napis(p.misto + Vector3.new(0, vyskaPo + 1.2, 0), `{Texty.VYROSTL} {Texty.FAZE[faze]}`)
			end
		end
		silueta.FillTransparency = math.clamp(po / 0.5, 0, 1)
		silueta.OutlineTransparency = math.clamp(po / 0.8, 0, 1)
		local skok = if po < 0.55 then math.sin(po / 0.55 * math.pi) * velky * 0.55 else 0
		if po < ROST then
			novy:ScaleTo(meritko * (0.7 + 0.3 * Sceny.pruzne(po / ROST)))
			novy:PivotTo(zaklad * CFrame.new(0, skok, 0))
			return
		end
		if not figurka then
			-- Kosti se meri na modelu v zakladni poloze a v plne velikosti
			novy:ScaleTo(meritko)
			novy:PivotTo(CFrame.identity)
			figurka = Pohyb.figurka(novy)
		end
		local kde = zaklad * CFrame.new(0, skok + velky * 0.18 * math.abs(math.sin(math.max(0, po - 0.55) * 6)) * math.clamp(2.2 - po, 0, 1), 0)
		if figurka then
			Pohyb.poza(figurka, kde, Pohyb.nalada(if faze >= 3 and po < 1.3 then "rev" else "radost", po - ROST))
		else
			novy:PivotTo(kde)
		end
	end

	if p.moje then
		film = Sceny.film({
			jmeno = "GrowScene",
			vaha = 3,
			atribut = "PetCareSpeed",
			nejdele = 12,
			najezd = 0.5,
			ostrost = 14,
			vratitOkno = true,
			zaber = function(): (CFrame?, number?, Vector3?)
				if hotovo or hodiny >= KONEC then
					return nil
				end
				local t = hodiny
				local stred = p.misto + Vector3.new(0, velky * 0.62, 0)
				local blizko = if t < VYBUCH then 1.15 - 0.25 * Sceny.hladce(t / VYBUCH) else 0.9 + 0.18 * Sceny.ven((t - VYBUCH) / 0.4)
				local kam = CFrame.Angles(0, math.rad(-14 + 28 * t / KONEC), 0):VectorToWorldSpace(smer)
				local kde = stred + (kam * math.cos(SKLON) + Vector3.new(0, math.sin(SKLON), 0)) * dal * blizko
				return CFrame.lookAt(kde, stred - Vector3.new(0, velky * 0.14, 0)), POLE, stred
			end,
			konec = function()
				film = nil
				-- Vola se, jeste nez se kamera vrati. Po preskoceni je nova podoba hned videt.
				hodiny = math.max(hodiny, VYBUCH)
				odchodOd = math.max(hodiny, VYBUCH + ROST) + 0.55
			end,
		})
	end
	if not hotovo then
		spojeni = RunService.Heartbeat:Connect(krok)
	end
	return true
end

return Evoluce
