--!strict
-- Dostavba ruin (zadani autora 24. 12.: "kdyz ocistujes novou budovu, aby si pak jeste neco dostavil a melo to
-- prelevelit s animaci staveni"). Pravidla ma Shared.Stavby, udery a stav Systems/Budovy, tady je jen vzhled:
--   odkryta ruina      porost z ni odleti jako listi
--   uder kladivem      nova ctvrtina budovy se slozi z kostek, ktere priletaji od zeme nahoru, s prachem a klepanim
-- Posledni uder tu nic nedela: hotova budova je novy model, jeji rust hraje Controllers/Vystavba a oslavu Objev.
-- Skutecne dily stoji od zacatku, po dobu skladani jsou jen schovane a letaji jejich mistni kopie.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ruiny = require(ReplicatedStorage.Shared.Ruiny)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Sceny = require(script.Parent.Parent.Sceny)
local Zvuky = require(script.Parent.Zvuky)

local Dostavba = {}

local hrac = Players.LocalPlayer

local NEJSTARSI = 2.5 -- cast postavena pred vic sekundami uz se nesklada (hrac prisel pozdeji)
local DOHLED = 220
local TRVA = 0.95 -- za jak dlouho vyleti posledni kostka
local LET = 0.36 -- jak dlouho jedna kostka leti
local KLEPANI = 0.13 -- sekund mezi klepnutimi

type Kus = { skutecny: BasePart, kopie: BasePart, cil: CFrame, start: CFrame, od: number, hotovo: boolean }
type Skladani = { kusy: { Kus }, cas: number, klep: number, slozka: Folder }

local skladani: { [Model]: Skladani } = {}
local nahoda = Random.new()

local function blizko(misto: Vector3): boolean
	local kamera = workspace.CurrentCamera
	return kamera ~= nil and (kamera.CFrame.Position - misto).Magnitude <= DOHLED
end

-- Je atribut s casem serveru cerstvy? (stare casti stoji bez animace)
local function cerstve(prvek: Instance, atribut: string): boolean
	local kdy = prvek:GetAttribute(atribut)
	return typeof(kdy) == "number" and workspace:GetServerTimeNow() - kdy <= NEJSTARSI
end

local function prach(misto: Vector3, kolik: number)
	Sceny.castice("RebuildDust", misto, {
		barva = Color3.fromRGB(226, 214, 190),
		pocet = kolik,
		velikost = 1.8,
		rychlost = NumberRange.new(8, 15),
		zivot = NumberRange.new(0.5, 0.9),
		rozptyl = 0,
		tiha = 3,
		brzda = 3,
		kolem = true,
	})
end

-- Nova zed nebo strecha muze vyrust tam, kde hrac stoji: postavi se k mistu, kam prave tloukl
local function uhnout(cast: Model)
	local budova = cast.Parent
	local typ = budova and budova:GetAttribute("Ruina")
	local cislo = tonumber(string.match(cast.Name, "_(%d+)$"))
	local mista = if typeof(typ) == "string" then Stavby.DOSTAVBA[typ] else nil
	local bod = if mista and cislo then mista[cislo] else nil
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not bod or not postava or not koren or not koren:IsA("BasePart") or not clovek or clovek.Health <= 0 then
		return
	end
	for _, dil in cast:GetChildren() do
		if dil:IsA("BasePart") and dil.CanCollide then
			local m = dil.CFrame:PointToObjectSpace(koren.Position)
			local pul = dil.Size / 2 + Vector3.new(0.8, 1.5, 0.8)
			if math.abs(m.X) < pul.X and math.abs(m.Y) < pul.Y and math.abs(m.Z) < pul.Z then
				local nadZemi = if clovek.RigType == Enum.HumanoidRigType.R6 then 3 else clovek.HipHeight + koren.Size.Y / 2
				local kam = (cast:GetPivot() * CFrame.new(bod.X, nadZemi + 0.2, bod.Y)).Position
				koren.AssemblyLinearVelocity = Vector3.zero
				postava:PivotTo(koren.CFrame.Rotation + kam)
				return
			end
		end
	end
end

local function ukoncit(cast: Model)
	local s = skladani[cast]
	if s then
		skladani[cast] = nil
		for _, k in s.kusy do
			k.skutecny.LocalTransparencyModifier = 0
		end
		s.slozka:Destroy()
	end
end

local function zacit(prvek: Instance)
	task.wait() -- dily modelu mohou dorazit o snimek pozdeji nez model
	if not prvek:IsA("Model") or not prvek:IsDescendantOf(workspace) or skladani[prvek] or not cerstve(prvek, "Stavi") then
		return
	end
	uhnout(prvek)
	if not blizko(prvek:GetPivot().Position) then
		return
	end
	local dily: { BasePart } = {}
	for _, dil in prvek:GetChildren() do
		if dil:IsA("BasePart") and dil.Transparency < 1 then
			table.insert(dily, dil)
		end
	end
	if #dily == 0 then
		return
	end
	table.sort(dily, function(a, b)
		return a.Position.Y - a.Size.Y / 2 < b.Position.Y - b.Size.Y / 2
	end)
	local slozka = Instance.new("Folder")
	slozka.Name = "RebuildFx"
	local stred = Vector3.zero
	for _, dil in dily do
		stred += dil.Position / #dily
	end
	local kusy: { Kus } = {}
	for i, dil in dily do
		local kopie = dil:Clone()
		kopie:ClearAllChildren() -- svetla ohniste zustavaji jen na skutecnem dilu
		kopie.CanCollide = false
		kopie.CanTouch = false
		kopie.CanQuery = false
		kopie.CastShadow = false
		kopie.Transparency = 1
		kopie.Parent = slozka
		dil.LocalTransparencyModifier = 1
		local ven = (dil.Position - stred) * Vector3.new(1, 0, 1)
		local smer = if ven.Magnitude > 0.5 then ven.Unit else Vector3.zAxis
		local start = CFrame.new(smer * nahoda:NextNumber(3, 6) + Vector3.new(0, nahoda:NextNumber(4, 8), 0))
			* dil.CFrame
			* CFrame.Angles(nahoda:NextNumber(-1, 1), nahoda:NextNumber(-1.5, 1.5), nahoda:NextNumber(-1, 1))
		table.insert(kusy, { skutecny = dil, kopie = kopie, cil = dil.CFrame, start = start, od = (i - 1) / #dily * TRVA, hotovo = false })
	end
	slozka.Parent = workspace
	skladani[prvek] = { kusy = kusy, cas = 0, klep = 0, slozka = slozka }
	prach(Vector3.new(stred.X, prvek:GetPivot().Position.Y + 0.8, stred.Z), 18)
end

local function krok(dt: number)
	for cast, s in skladani do
		if not cast:IsDescendantOf(workspace) then
			ukoncit(cast) -- posledni uder: misto casti uz roste cela budova
			continue
		end
		s.cas += math.min(dt, 0.1) * Sceny.rychlost("RebuildSpeed")
		if s.cas < TRVA + LET and s.cas >= s.klep then
			s.klep = s.cas + KLEPANI
			Zvuky.hrat("dosed", nahoda:NextNumber(1.05, 1.35))
		end
		for _, k in s.kusy do
			local u = (s.cas - k.od) / LET
			if k.hotovo or u <= 0 then
				continue
			end
			if u >= 1 then
				k.hotovo = true
				k.kopie:Destroy()
				k.skutecny.LocalTransparencyModifier = 0
			else
				k.kopie.Transparency = k.skutecny.Transparency
				k.kopie.CFrame = k.start:Lerp(k.cil, Sceny.ven(u))
			end
		end
		if s.cas >= TRVA + LET then
			ukoncit(cast)
		end
	end
end

-- Posledni kus na ruine je pryc: porost z ni odleti
local function odkryto(prvek: Instance)
	task.wait()
	if not prvek:IsA("Model") or not cerstve(prvek, "Odkryto") or not blizko(prvek:GetPivot().Position) then
		return
	end
	for _, bod in Stavby.DOSTAVBA[tostring(prvek:GetAttribute("Ruina"))] or {} do
		Sceny.castice("RuinLeaves", (prvek:GetPivot() * CFrame.new(bod.X, 1.5, bod.Y)).Position, {
			barva = Color3.fromRGB(104, 164, 78),
			barva2 = Color3.fromRGB(176, 206, 104),
			pocet = 16,
			velikost = 1.1,
			rychlost = NumberRange.new(10, 20),
			zivot = NumberRange.new(0.8, 1.4),
			rozptyl = 60,
			tiha = 20,
			brzda = 1,
		})
	end
	prach(prvek:GetPivot().Position + Vector3.new(0, 1, 0), 26)
	Zvuky.hrat("sklizen", 0.8)
end

function Dostavba.start()
	CollectionService:GetInstanceAddedSignal(Ruiny.STITEK_CASTI):Connect(function(prvek)
		task.spawn(zacit, prvek)
	end)
	CollectionService:GetInstanceAddedSignal(Ruiny.STITEK_ODKRYTI):Connect(function(prvek)
		task.spawn(odkryto, prvek)
	end)
	RunService.PreRender:Connect(krok)
end

return Dostavba
