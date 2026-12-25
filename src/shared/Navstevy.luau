--!strict
-- Navstevy (prototyp, Config.PROTOTYP.NAVSTEVY): srdce ostrova, denni stropy a dve male stavby u mola.
-- Srdce da host u srdicka vedle vitaci brany, jednou za den. Odmena je mala a stropovana na obou stranach,
-- at se nevyplati falesne ucty. O vsem rozhoduje Systems/Navstevy, klient (Controllers/Navstevy) jen ukazuje.
local Config = require(script.Parent.Config)
local Studs = require(script.Parent.Studs)

local Navstevy = {}

Navstevy.ZLATO = 10 -- hostovi i majiteli za jedno srdce
Navstevy.ODMEN_ZA_DEN = 5 -- tolik darovanych a tolik prijatych srdci za den jeste nese zlato
Navstevy.SRDCI_ZA_DEN = 20 -- vic jich ostrov za den nedostane
Navstevy.NEJVIC = 999999
Navstevy.DOSAH = 16 -- studu od srdicka, odkud server srdce prijme (vyzva pousti z 11)
Navstevy.DOSAH_VYZVY = 11
Navstevy.OHLASIT_ZNOVU = 120 -- sekund, nez majitel znovu uvidi prichod tehoz hosta

Navstevy.KOMU = 30 -- tolik poslednich majitelu si profil hosta pamatuje

-- Co si profil pamatuje o dnesku: kolik srdci hrac dal, kolik jich jeho ostrov dostal a komu dal svoje
-- (UserId; nil = nikomu nebo profil z doby, kdy se to neukladalo). Diky tomu srdce nejde dat znovu na jinem serveru.
export type Den = { den: number, dano: number, prijato: number, komu: { number }? }

function Navstevy.den(ted: number): number
	return ted // 86400
end

local function cele(v: any, nejvic: number): number
	return if typeof(v) == "number" and v == v then math.floor(math.clamp(v, 0, nejvic)) else 0
end

-- Ulozene hodnoty z profilu. Stary profil je nema, poskozene se zahodi.
function Navstevy.nacistSrdce(ulozene: any): number?
	local n = cele(ulozene, Navstevy.NEJVIC)
	return if n > 0 then n else nil
end

-- Seznam UserId z profilu: jen cela cisla, kazde jednou, nejvys KOMU poslednich
local function nacistKomu(ulozene: any): { number }?
	if typeof(ulozene) ~= "table" then
		return nil
	end
	local komu: { number } = {}
	for i = math.max(1, #ulozene - Navstevy.KOMU + 1), #ulozene do
		local id = ulozene[i]
		if typeof(id) == "number" and id % 1 == 0 and math.abs(id) <= 2 ^ 53 and not table.find(komu, id) then
			table.insert(komu, id)
		end
	end
	return if #komu > 0 then komu else nil
end

-- Dal uz hrac s timto zaznamem dnes srdce majiteli `id`?
function Navstevy.dal(d: Den?, dnes: number, id: number): boolean
	return d ~= nil and d.den == dnes and d.komu ~= nil and table.find(d.komu, id) ~= nil
end

function Navstevy.zapsatKomu(d: Den, id: number)
	local komu = d.komu or {}
	d.komu = komu
	table.insert(komu, id)
	while #komu > Navstevy.KOMU do
		table.remove(komu, 1)
	end
end

function Navstevy.nacistDen(ulozene: any, ted: number): Den?
	if typeof(ulozene) ~= "table" then
		return nil
	end
	local dnes = Navstevy.den(ted)
	-- Den z budoucnosti (posunute hodiny serveru) se bere jako dnesek, at strop nejde obejit
	if cele(ulozene.den, math.huge) < dnes then
		return nil
	end
	return {
		den = dnes, dano = cele(ulozene.dano, Navstevy.NEJVIC), prijato = cele(ulozene.prijato, Navstevy.NEJVIC),
		komu = nacistKomu(ulozene.komu),
	}
end

------------------------------------------------------------------------
-- Stavby u mola. Souradnice jako v Prijezdu: -Z miri k vode, hrac se objevi na 0, -SPAWN_OD_STREDU.
------------------------------------------------------------------------

local rgb = Color3.fromRGB
local DREVO, DREVO_TMAVE, KREM = rgb(150, 100, 62), rgb(96, 66, 46), rgb(255, 243, 210)
local RUZOVA, RUZOVA_SVETLA, INK = rgb(255, 92, 132), rgb(255, 190, 208), rgb(20, 32, 57)
-- Ram cedulky podle poctu srdci: drevo, stribro, zlato
local RAMY = { { od = 50, barva = rgb(255, 205, 70) }, { od = 10, barva = rgb(206, 218, 232) }, { od = 0, barva = DREVO } }
local SIPKY = { rgb(237, 101, 75), rgb(57, 162, 157), rgb(255, 205, 70) }

-- Vlevo od cesty mezi vlajkou a branou, licem k prichozimu
function Navstevy.mistoSrdce(povrch: CFrame): CFrame
	local z = -Config.OSTROV.SPAWN_OD_STREDU
	return povrch * CFrame.lookAt(Vector3.new(-6.4, 0, z + 2), Vector3.new(0, 0, z - 8))
end

-- Rozcestnik stoji na bedne u hlavy mola (Prijezd: bedna je vysoka 2,2)
function Navstevy.mistoRozcestniku(povrch: CFrame): CFrame
	return povrch * CFrame.new(7, 2.2, -(Config.OSTROV.SPAWN_OD_STREDU + 14.2))
end

local function ozdoba(p: Part): Part
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	return p
end

-- Srdce z rovnych radku kostek { y, x, sirka }. cf = stred srdce, k = strana policka.
local RADKY = { { 2, -1.75, 2.5 }, { 2, 1.75, 2.5 }, { 1, 0, 7 }, { 0, 0, 7 }, { -1, 0, 5 }, { -2, 0, 3 }, { -3, 0, 1 } }
function Navstevy.srdce(cf: CFrame, k: number): Model
	local model = Instance.new("Model")
	model.Name = "IslandHeart"
	for _, r in RADKY do
		local p = Studs.dil(model, "HeartTile", cf * CFrame.new(r[2] * k, (r[1] + 0.5) * k, 0), Vector3.new(r[3] * k, k, 1.5 * k), RUZOVA)
		Studs.povrch(p, true)
		ozdoba(p)
	end
	-- Lesk vlevo nahore pri pohledu zepredu (divak ma +X vlevo)
	ozdoba(Studs.dil(model, "HeartTile", cf * CFrame.new(1.9 * k, 1.5 * k, -0.7 * k), Vector3.new(k, k, 0.3 * k), RUZOVA_SVETLA))
	model.WorldPivot = cf
	return model
end

-- Srdicko na sloupku s poctem
function Navstevy.postavitSrdce(povrch: CFrame): Model
	local m = Navstevy.mistoSrdce(povrch)
	local model = Instance.new("Model")
	model.Name = "HeartPost"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- klient srdicko houpe, musi prijit cele
	local function dil(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Part
		return Studs.dil(model, jmeno, m * CFrame.new(x, y, z), Vector3.new(sx, sy, sz), barva)
	end
	dil("Base", 0, 0.3, 0, 2.4, 0.6, 2, DREVO_TMAVE)
	dil("Post", 0, 2.6, 0.2, 0.7, 4, 0.7, DREVO)
	ozdoba(dil("Frame", 0, 2.7, -0.3, 3.4, 1.9, 0.4, DREVO))
	local cedulka = ozdoba(dil("Sign", 0, 2.7, -0.55, 2.9, 1.4, 0.2, KREM))
	cedulka.FrontSurface = Enum.SurfaceType.Smooth
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Count"
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(290, 140)
	gui.LightInfluence = 0.6
	gui.MaxDistance = 90
	gui.Parent = cedulka
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(0.05, 0.06)
	t.Size = UDim2.fromScale(0.9, 0.88)
	t.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	t.TextColor3 = INK
	t.TextScaled = true
	t.Text = "0"
	t.Parent = gui
	Navstevy.srdce(m * CFrame.new(0, 6, 0.1), 0.42).Parent = model
	model.WorldPivot = m
	return model
end

function Navstevy.napsatSrdce(model: Instance, srdci: number)
	for _, d in model:GetChildren() do
		if d.Name == "Frame" and d:IsA("BasePart") then
			for _, r in RAMY do
				if srdci >= r.od then
					d.Color = r.barva
					break
				end
			end
		end
	end
	local t = model:FindFirstChild("Text", true)
	if t and t:IsA("TextLabel") then
		t.Text = tostring(srdci)
	end
end

-- Rozcestnik s tremi sipkami k ostatnim ostrovum
function Navstevy.postavitRozcestnik(povrch: CFrame): Model
	local m = Navstevy.mistoRozcestniku(povrch)
	local model = Instance.new("Model")
	model.Name = "IslandSign"
	ozdoba(Studs.dil(model, "Post", m * CFrame.new(0, 2.4, 0), Vector3.new(0.5, 4.8, 0.5), DREVO_TMAVE))
	for i, barva in SIPKY do
		local strana = if i % 2 == 0 then -1 else 1
		local cf = m * CFrame.new(0, 5 - i * 0.95, 0) * CFrame.Angles(0, math.rad(strana * 14), 0)
		ozdoba(Studs.dil(model, "Arrow", cf * CFrame.new(strana * 0.9, 0, -0.35), Vector3.new(2.8, 0.7, 0.3), barva))
		ozdoba(Studs.dil(model, "ArrowTip", cf * CFrame.new(strana * 2.3, 0, -0.35) * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(0.5, 0.5, 0.29), barva))
	end
	model.WorldPivot = m
	return model
end

return Navstevy
