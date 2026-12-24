--!strict
-- Objeveni areny nebo chovny (napad autora N8, 20. 12.). Kdyz majitel (nebo host) odklidi posledni kus,
-- ktery lezel na ruine, server ruinu promeni ve stavbu a posle vsem zpravu Objeveno. Klient ji prehraje:
--   vsichni okolo  nad stavbou vyskoci velky napis "Arena discovered!" / "Breeding Den discovered!" a hvezdy
--   majitel        kratky prulet kamery kolem stavby, ktera prave roste (rust dela Controllers/Vystavba),
--                  asi 3 s, klepnutim se preskoci stejne jako prulet nad novym ostrovem
-- Host kameru nedostava. Majitel ji nedostane take tehdy, kdyz neni doma, stavi z nadhledu, nebo mu kameru
-- prave drzi jina scena. Vsechno je jen na pohled: o objeveni rozhodl server.
-- Mistni dily lezi ve slozce workspace.DiscoveryScene.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Sceny = require(script.Parent.Parent.Sceny)
local Prochazka = require(script.Parent.Prochazka)

local Objev = {}

local hrac = Players.LocalPlayer

local JMENO_SLOZKY = "DiscoveryScene"
local JMENO_KROKU = "DiscoveryScene"
local JMENO_CASTIC = "DiscoveryEffect"
local DOHLED = 420 -- dal od stavby se nic nehraje

-- Casy v sekundach od zpravy ze serveru
local U_STAVBY = 0.6 -- kamera doletela pred stavbu
local ZPET = 2.75 -- vraci se k hraci
local KONEC = 3.3
local NAPIS = 0.85 -- vyskoci napis (stavba uz skoro vyrostla)
local NAPIS_TRVA = 3.4
local ZORNE_POLE = 60
local NAD_STAVBOU = 12.5 -- jak vysoko nad zemi je napis

local BARVY = { Color3.fromRGB(255, 221, 120), Color3.fromRGB(255, 120, 150), Color3.fromRGB(120, 226, 255), Color3.fromRGB(150, 230, 120) }

type Zprava = { majitel: number, ostrov: number, typ: string, misto: CFrame }

type Scena = {
	cas: number,
	slozka: Folder,
	kamera: boolean, -- majitel s kamerou
	odkud: CFrame?,
	fovOd: number,
	misto: CFrame,
	cil: Vector3, -- kam se kamera diva
	napisKde: Vector3,
	napis: boolean,
	text: string,
	majitel: boolean,
	gui: ScreenGui?,
	vraceno: boolean,
}

local scena: Scena? = nil

local function jsemDoma(): boolean
	local naOstrove = hrac:GetAttribute("NaOstrove")
	return hrac:GetAttribute("VPristavu") ~= true and (naOstrove == nil or naOstrove == hrac:GetAttribute("Ostrov"))
end

local function stavim(): boolean
	local gui = hrac:FindFirstChildOfClass("PlayerGui")
	local stavba = gui and gui:FindFirstChild("IslandBuilder")
	return stavba ~= nil and stavba:IsA("ScreenGui") and stavba.Enabled
end

local function postavitNapis(s: Scena)
	local dil = Sceny.kotva(s.slozka, "Sign", s.napisKde)
	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Title"
	tabule.Size = UDim2.fromScale(26, 7)
	tabule.LightInfluence = 0
	tabule.MaxDistance = DOHLED
	tabule.Adornee = dil
	local obsah = Instance.new("Frame")
	obsah.Name = "Rows"
	obsah.BackgroundTransparency = 1
	obsah.Size = UDim2.fromScale(1, 1)
	obsah.Parent = tabule
	local mera = Instance.new("UIScale")
	mera.Scale = 0.15
	mera.Parent = obsah
	local function radek(jmeno: string, text: string, barva: Color3, y: number, vyska: number)
		local napis = Instance.new("TextLabel")
		napis.Name = jmeno
		napis.BackgroundTransparency = 1
		napis.Position = UDim2.fromScale(0, y)
		napis.Size = UDim2.fromScale(1, vyska)
		napis.FontFace = Sceny.FONT
		napis.TextScaled = true
		napis.Text = text
		napis.TextColor3 = barva
		napis.TextStrokeColor3 = Sceny.TMAVA
		napis.TextStrokeTransparency = 0
		napis.Parent = obsah
	end
	radek("Found", s.text, Sceny.ZLATA, 0, if s.majitel then 0.62 else 1)
	if s.majitel then
		radek("Yours", Texty.OBJEVENO_POPIS, Sceny.BILA, 0.62, 0.3)
	end
	tabule.Parent = dil
	TweenService:Create(mera, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	for _, barva in BARVY do
		Sceny.castice(JMENO_CASTIC, s.napisKde, {
			barva = barva,
			barva2 = Sceny.BILA,
			pocet = 14,
			velikost = 1.8,
			rychlost = NumberRange.new(18, 34),
			zivot = NumberRange.new(0.9, 1.5),
			rozptyl = 180,
			tiha = 16,
		})
	end
	Prochazka.oslava(s.misto.Position, 45, 1.8)
	-- Prach a kamínky od zeme: stavba se prave zveda z ruiny
	Sceny.castice(JMENO_CASTIC, (s.misto * CFrame.new(0, 1, 0)).Position, {
		barva = Color3.fromRGB(226, 214, 190),
		pocet = 40,
		velikost = 2.6,
		rychlost = NumberRange.new(14, 24),
		zivot = NumberRange.new(0.7, 1.2),
		rozptyl = 0,
		tiha = 4,
		brzda = 3,
		kolem = true,
	})
end

local function vratitKameru(s: Scena)
	if s.kamera and not s.vraceno then
		s.vraceno = true
		RunService:UnbindFromRenderStep(JMENO_KROKU .. "Camera")
		Sceny.vratitKameru()
		local gui = s.gui
		if gui then
			s.gui = nil
			gui:Destroy()
		end
	end
end

local function ukoncit(s: Scena)
	if scena ~= s then
		return
	end
	scena = nil
	RunService:UnbindFromRenderStep(JMENO_KROKU)
	vratitKameru(s)
	s.slozka:Destroy()
end

-- Kamera majitele: doleti pred dvere stavby, pomalu ji obleti o kus kruhu a vrati se k postave.
-- Bezi az za kamerou hry, at behem pruletu plati pohled sceny.
local function krokKamery()
	local s = scena
	local kamera = workspace.CurrentCamera
	if not s or not kamera or s.vraceno then
		return
	end
	local t = s.cas
	if t >= KONEC then
		vratitKameru(s)
		return
	end
	local odkud = s.odkud
	if not odkud then
		odkud = kamera.CFrame
		s.odkud = odkud
		s.fovOd = kamera.FieldOfView
	end
	-- Oblet: od leveho predniho rohu k pravemu (dvere jsou na strane -Z stavby)
	local u = math.clamp((t - U_STAVBY * 0.5) / (ZPET - U_STAVBY * 0.5), 0, 1)
	local uhel = math.rad(-34 + 58 * Sceny.hladce(u))
	local kde = (s.misto * CFrame.Angles(0, uhel, 0) * CFrame.new(0, 15 - 2 * u, -33 + 3 * u)).Position
	local pohled = CFrame.lookAt(kde, s.cil)
	if t < U_STAVBY then
		pohled = (odkud :: CFrame):Lerp(pohled, Sceny.hladce(t / U_STAVBY))
	elseif t >= ZPET then
		pohled = pohled:Lerp(odkud :: CFrame, Sceny.hladce((t - ZPET) / (KONEC - ZPET)))
	end
	local zuzeni = if t < ZPET then Sceny.ven(t / U_STAVBY) else 1 - Sceny.hladce((t - ZPET) / (KONEC - ZPET))
	kamera.CameraType = Enum.CameraType.Scriptable
	kamera.CFrame = pohled
	kamera.FieldOfView = s.fovOd + (ZORNE_POLE - s.fovOd) * zuzeni
	kamera.Focus = CFrame.new(s.cil)
end

local function krok(dt: number)
	local s = scena
	if not s then
		return
	end
	s.cas += math.min(dt, 0.1) * Sceny.rychlost("DiscoverySceneSpeed")
	local t = s.cas
	if t >= NAPIS and not s.napis then
		s.napis = true
		postavitNapis(s)
	end
	if t >= NAPIS + NAPIS_TRVA then
		ukoncit(s)
	end
end

-- Stavba vyroste na miste ruiny. Kdo pri tom stoji v jejim pudorysu (uklizel posledni kus), toho by
-- zvedla na zed nebo zavrela dovnitr (T47). Postava se proto hned postavi na zem pred dvere (strana -Z
-- stavby, ctverec Stavby.PRED_DVERMI). Kazdy klient hybe jen svou postavou, hostem i majitelem.
local OKRAJ = 2 -- o kolik za pudorys se jeste uhyba: rohove sloupy a strecha presahuji
local function uhnout(z: Zprava)
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not koren or not koren:IsA("BasePart") or not clovek or clovek.Health <= 0 then
		return
	end
	local strana = if z.typ == "arena" then Stavby.ARENA else Stavby.CHOVNA
	local mistne = z.misto:PointToObjectSpace(koren.Position)
	local pul = strana / 2 + OKRAJ
	if math.abs(mistne.X) > pul or math.abs(mistne.Z) > pul or mistne.Y < -4 or mistne.Y > 40 then
		return
	end
	local predDvermi = (z.misto * CFrame.new(0, 0, -(strana / 2 + Stavby.PRED_DVERMI / 2))).Position
	-- Zem pred dvermi: paprsek zacina nizko nad zakladem stavby, at netrefi jeji strechu
	local kolem = RaycastParams.new()
	kolem.FilterType = Enum.RaycastFilterType.Exclude
	kolem.FilterDescendantsInstances = { postava }
	local zasah = workspace:Raycast(predDvermi + Vector3.new(0, 2.5, 0), Vector3.new(0, -12, 0), kolem)
	local zem = if zasah then zasah.Position.Y else predDvermi.Y
	local nadZemi = if clovek.RigType == Enum.HumanoidRigType.R6 then 3 else clovek.HipHeight + koren.Size.Y / 2
	local kde = Vector3.new(predDvermi.X, zem + nadZemi + 0.2, predDvermi.Z)
	local keStavbe = Vector3.new(z.misto.Position.X, kde.Y, z.misto.Position.Z)
	koren.AssemblyLinearVelocity = Vector3.zero
	postava:PivotTo(CFrame.lookAt(kde, keStavbe))
end

local function zacit(z: Zprava)
	uhnout(z)
	local kamera = workspace.CurrentCamera
	if not kamera or (z.misto.Position - kamera.CFrame.Position).Magnitude > DOHLED then
		return
	end
	local stara = scena
	if stara then
		ukoncit(stara)
	end
	local slozka = Instance.new("Folder")
	slozka.Name = JMENO_SLOZKY
	slozka.Parent = workspace

	local majitel = z.majitel == hrac.UserId
	local sKamerou = majitel and jsemDoma() and not stavim() and kamera.CameraType ~= Enum.CameraType.Scriptable
	local napisKde = (z.misto * CFrame.new(0, NAD_STAVBOU, 0)).Position
	local stred = (z.misto * CFrame.new(0, 3.5, 0)).Position
	local s: Scena = {
		cas = 0,
		slozka = slozka,
		kamera = sKamerou,
		odkud = nil,
		fovOd = 70,
		misto = z.misto,
		-- Kamera miri mezi stavbu a napis: napis sedi nad stredem obrazovky, ale pod napovedou v HUD.
		-- Na nizke obrazovce (telefon) saha napoveda do tretiny vysky, proto miri primo na napis:
		-- ten pak sedi uprostred a stavba pod nim.
		cil = stred:Lerp(napisKde, if kamera.ViewportSize.Y < 500 then 1 else 0.45),
		napisKde = napisKde,
		napis = false,
		text = Texty.objeveno(z.typ == "arena"),
		majitel = majitel,
		gui = nil,
		vraceno = false,
	}
	scena = s
	RunService:BindToRenderStep(JMENO_KROKU, Enum.RenderPriority.Camera.Value - 1, krok)
	if sKamerou then
		s.gui = Sceny.preskoceni("DiscoveryScene", function()
			vratitKameru(s)
		end)
		-- HUD pri pruletu zustava: na nizke obrazovce by rada lezela pres dlazdice menu
		local rada = s.gui and s.gui:FindFirstChild("Hint", true)
		if rada and rada:IsA("TextLabel") and kamera.ViewportSize.Y < 500 then
			rada.Position = UDim2.fromScale(0.5, 0.7)
			rada.Size = UDim2.new(0.6, 0, 0, 18)
		end
		RunService:BindToRenderStep(JMENO_KROKU .. "Camera", Enum.RenderPriority.Camera.Value + 2, krokKamery)
	end
end

function Objev.start()
	Sit.zprava("Objeveno").OnClientEvent:Connect(function(z: Zprava)
		if
			typeof(z) ~= "table"
			or typeof(z.majitel) ~= "number"
			or typeof(z.ostrov) ~= "number"
			or (z.typ ~= "arena" and z.typ ~= "chovna")
			or typeof(z.misto) ~= "CFrame"
		then
			return
		end
		zacit(z)
	end)
end

return Objev
