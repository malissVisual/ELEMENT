--!strict
-- Odemceni ostrova jako udalost. Kdyz hrac (nebo host) uklidi posledni usek mostu, server posle vsem
-- zpravu Odemceno a klient ji prehraje:
--   vsichni okolo  nad dominantou noveho ostrova vyskoci velky napis se jmenem ostrova a na konci
--                  mostu vyletí konfety (ty u posledniho kusu dela server)
--   majitel        kratky prulet kamery: od mostu pres novy ostrov k jeho dominante a zpet k postave
--                  (asi 3 s, klepnutim se preskoci stejne jako lihnuti)
-- Host kameru nedostava. Majitel ji nedostane take tehdy, kdyz neni doma (molo, navsteva), stavi
-- z nadhledu, nebo mu kameru prave drzi jina scena.
-- Vsechno je jen na pohled: ostrov odemkl server. Mistni dily lezi ve slozce workspace.IslandScene.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Sceny = require(script.Parent.Parent.Sceny)

local NovyOstrov = {}

local hrac = Players.LocalPlayer

local JMENO_SLOZKY = "IslandScene"
local JMENO_KROKU = "IslandScene"
local JMENO_CASTIC = "IslandEffect"
local DOHLED = 700 -- dal od noveho ostrova se nic nehraje

-- Casy v sekundach od zpravy ze serveru
local NAD_MOST = 0.55 -- kamera je nad zacatkem mostu
local U_DOMINANTY = 2.05 -- doletela k dominante
local ZPET = 2.7 -- vraci se k hraci
local KONEC = 3.25
local NAPIS = 1.25 -- vyskoci napis
local NAPIS_TRVA = 3.6
local ZORNE_POLE = 62

-- Na co se kamera na konci diva: stred dominanty vzhledem k jejimu pocatku u vzdaleneho brehu
-- (souradnice jako v Shared.Dominanty: tresen na Blossomu, jezirko s krystaly na Frostu)
local DOMINANTA: { [number]: Vector3 } = {
	[2] = Vector3.new(9.5, 11, 50),
	[3] = Vector3.new(-1.5, 2.5, 48.4),
}
-- Odkud se na ni kamera na konci diva (vzhledem ke stredu ostrova) a jak vysoko nad ni je napis
local POHLED: { [number]: Vector3 } = {
	[2] = Vector3.new(-14, 14, 22),
	[3] = Vector3.new(9, 11, 25),
}
local NAD: { [number]: number } = { [2] = 12, [3] = 8.5 }

local BARVY_KONFET = { Color3.fromRGB(255, 221, 120), Color3.fromRGB(255, 120, 150), Color3.fromRGB(120, 226, 255), Color3.fromRGB(150, 230, 120) }

type Zprava = { majitel: number, ostrov: number, cislo: number, povrch: CFrame }

type Scena = {
	cas: number,
	slozka: Folder,
	kamera: boolean, -- majitel s kamerou
	odkud: CFrame?,
	fovOd: number,
	body: { Vector3 }, -- kudy kamera leti
	cile: { Vector3 }, -- kam se pri tom diva
	napisKde: Vector3,
	napis: Part?,
	jmeno: string,
	konfety: boolean,
	konecMostu: CFrame,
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

-- Hladka krivka pres ridici body (Catmull-Rom), u = 0 az 1 pres celou cestu
local function poCeste(body: { Vector3 }, u: number): Vector3
	local useku = #body - 1
	local kde = math.clamp(u, 0, 1) * useku
	local i = math.min(math.floor(kde), useku - 1)
	local v = kde - i
	local p0 = body[math.max(i, 1)]
	local p1 = body[i + 1]
	local p2 = body[i + 2]
	local p3 = body[math.min(i + 3, #body)]
	local v2, v3 = v * v, v * v * v
	return 0.5 * ((2 * p1) + (p2 - p0) * v + (2 * p0 - 5 * p1 + 4 * p2 - p3) * v2 + (3 * p1 - p0 - 3 * p2 + p3) * v3)
end

local function postavitNapis(s: Scena)
	local dil = Sceny.kotva(s.slozka, "Sign", s.napisKde)
	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Title"
	tabule.Size = UDim2.fromScale(30, 9)
	tabule.LightInfluence = 0
	tabule.MaxDistance = DOHLED
	tabule.Adornee = dil
	tabule:SetAttribute("Jmeno", s.jmeno)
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
	radek("Island", s.jmeno, Sceny.ZLATA, 0, 0.62)
	radek("Unlocked", Texty.OSTROV_ODEMCEN, Sceny.BILA, 0.6, 0.4)
	tabule.Parent = dil
	TweenService:Create(mera, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	s.napis = dil
	-- Hvezdy kolem napisu
	for _, barva in BARVY_KONFET do
		Sceny.castice(JMENO_CASTIC, s.napisKde, {
			barva = barva,
			barva2 = Sceny.BILA,
			pocet = 16,
			velikost = 2.2,
			rychlost = NumberRange.new(22, 40),
			zivot = NumberRange.new(0.9, 1.5),
			rozptyl = 180,
			tiha = 16,
		})
	end
end

-- Konfety na konci mostu u noveho ostrova: dva gejziry po stranach
local function vypustitKonfety(s: Scena)
	for _, strana in { -1, 1 } do
		local misto = (s.konecMostu * CFrame.new(strana * (Mosty.SIRKA / 2 + 1.5), 1, 0)).Position
		for _, barva in BARVY_KONFET do
			Sceny.castice(JMENO_CASTIC, misto, {
				barva = barva,
				pocet = 14,
				velikost = 1.1,
				rychlost = NumberRange.new(26, 40),
				zivot = NumberRange.new(1.3, 2),
				rozptyl = 16,
				tiha = 34,
			})
		end
	end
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

-- Kamera majitele. Bezi az za kamerou hry, at behem pruletu plati pohled sceny.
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
	local pohled: CFrame
	local prvni = CFrame.lookAt(s.body[1], s.cile[1])
	if t < NAD_MOST then
		pohled = (odkud :: CFrame):Lerp(prvni, Sceny.hladce(t / NAD_MOST))
	else
		local u = Sceny.hladce((t - NAD_MOST) / (U_DOMINANTY - NAD_MOST))
		-- Po doleteni se uz jen pomalu sune dal
		local drift = math.clamp((t - U_DOMINANTY) / (ZPET - U_DOMINANTY), 0, 1) * 0.04
		local kde = poCeste(s.body, math.min(u * 0.96 + drift, 1))
		local cil = poCeste(s.cile, u)
		pohled = CFrame.lookAt(kde, cil)
		if t >= ZPET then
			pohled = pohled:Lerp(odkud :: CFrame, Sceny.hladce((t - ZPET) / (KONEC - ZPET)))
		end
	end
	local zuzeni = if t < ZPET then Sceny.ven(t / NAD_MOST) else 1 - Sceny.hladce((t - ZPET) / (KONEC - ZPET))
	kamera.CameraType = Enum.CameraType.Scriptable
	kamera.CFrame = pohled
	kamera.FieldOfView = s.fovOd + (ZORNE_POLE - s.fovOd) * zuzeni
	kamera.Focus = CFrame.new(s.napisKde)
end

local function krok(dt: number)
	local s = scena
	if not s then
		return
	end
	s.cas += math.min(dt, 0.1) * Sceny.rychlost("IslandSceneSpeed")
	local t = s.cas
	if t >= NAPIS and not s.napis and t < NAPIS + NAPIS_TRVA then
		postavitNapis(s)
	end
	if t >= NAPIS - 0.35 and not s.konfety then
		s.konfety = true
		vypustitKonfety(s)
	end
	if t >= NAPIS + NAPIS_TRVA then
		ukoncit(s)
	end
end

local function zacit(z: Zprava)
	local popis = Config.OSTROVY[z.cislo]
	local kamera = workspace.CurrentCamera
	if not popis or z.cislo < 2 or not kamera then
		return
	end
	local povrch = z.povrch
	local stred = Pozemky.stred(povrch, z.cislo)
	if (stred.Position - kamera.CFrame.Position).Magnitude > DOHLED then
		return
	end
	local stara = scena
	if stara then
		ukoncit(stara)
	end

	local osa = Mosty.osa(povrch, z.cislo) -- most z rozcesti: +Z po mostovce k ostrovu
	local delka = Mosty.delka(z.cislo)
	local uBrehu = stred * CFrame.new(0, 0, Obrys.DALSI - 52)
	local dominanta = (uBrehu * CFrame.new(DOMINANTA[z.cislo] or Vector3.new(0, 6, 48))).Position
	local pohled = (uBrehu * CFrame.new(POHLED[z.cislo] or Vector3.new(0, 12, 32))).Position
	local napisKde = dominanta + Vector3.new(0, NAD[z.cislo] or 10, 0)
	-- Kamera miri kousek pod napis: ten pak sedi nad stredem obrazovky, ale pod napovedou v HUD.
	-- Na nizke obrazovce (telefon) zabira napoveda vic, proto miri primo na napis.
	local stredNapisu = dominanta:Lerp(napisKde, if kamera.ViewportSize.Y < 500 then 1 else 0.75)

	local slozka = Instance.new("Folder")
	slozka.Name = JMENO_SLOZKY
	slozka.Parent = workspace

	local sKamerou = z.majitel == hrac.UserId and jsemDoma() and not stavim() and kamera.CameraType ~= Enum.CameraType.Scriptable
	local s: Scena = {
		cas = 0,
		slozka = slozka,
		kamera = sKamerou,
		odkud = nil,
		fovOd = 70,
		-- Nad zacatkem mostu, podel mostu, pres stred ostrova, pred dominantu
		body = {
			(osa * CFrame.new(7, 15, -12)).Position,
			(osa * CFrame.new(-6, 17, delka / 2)).Position,
			(stred * CFrame.new(-10, 19, -22)).Position,
			(stred * CFrame.new(-4, 16, 6)).Position,
			pohled,
		},
		cile = {
			(osa * CFrame.new(0, 2, delka)).Position,
			(stred * CFrame.new(0, 3, -30)).Position,
			stredNapisu, -- od pulky cesty uz se diva na dominantu: napis vyskoci do stredu zaberu
			stredNapisu,
			stredNapisu,
		},
		napisKde = napisKde,
		napis = nil,
		jmeno = popis.jmeno,
		konfety = false,
		konecMostu = osa * CFrame.new(0, Mosty.VRCH, delka),
		gui = nil,
		vraceno = false,
	}
	scena = s
	RunService:BindToRenderStep(JMENO_KROKU, Enum.RenderPriority.Camera.Value - 1, krok)
	if sKamerou then
		s.gui = Sceny.preskoceni("IslandScene", function()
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

function NovyOstrov.start()
	Sit.zprava("Odemceno").OnClientEvent:Connect(function(z: Zprava)
		if
			typeof(z) ~= "table"
			or typeof(z.majitel) ~= "number"
			or typeof(z.ostrov) ~= "number"
			or typeof(z.cislo) ~= "number"
			or typeof(z.povrch) ~= "CFrame"
		then
			return
		end
		zacit(z)
	end)
end

return NovyOstrov
