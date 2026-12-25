--!strict
-- Odemceni ostrova jako udalost. Kdyz hrac (nebo host) uklidi posledni usek mostu, server posle vsem
-- zpravu Odemceno a klient ji prehraje:
--   vsichni okolo  nad dominantou noveho ostrova vyskoci velky napis se jmenem ostrova a na konci
--                  mostu vyletí konfety (ty u posledniho kusu dela server)
--   majitel        kratky prulet kamery: od mostu pres novy ostrov k jeho dominante a zpet k postave
--                  (asi 4 s, klepnutim se preskoci). HUD, jmeno dole a navrat resi Sceny.film.
-- Host kameru nedostava. Majitel ji nedostane take tehdy, kdyz neni doma (molo, navsteva), stavi
-- z nadhledu, nebo mu kameru prave drzi dulezitejsi scena; vidi pak napis ve svete jako host.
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
local NAD_MOST = 0.6 -- kamera je nad zacatkem mostu
local U_DOMINANTY = 2.45 -- doletela k dominante
local KONEC = 3.9 -- konec zaberu, potom se kamera vrati
local NAPIS = 1.55 -- vyskoci napis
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
	[2] = Vector3.new(-14, 12, 12),
	[3] = Vector3.new(9, 11, 13),
}
-- O kolik nad dominantu kamera miri: vejde se i silueta za plazi (obri tresen, ledova hora) a dole je napis
local MIRI: { [number]: number } = { [2] = 4, [3] = 9 }
local NAD: { [number]: number } = { [2] = 12, [3] = 8.5 }

local BARVY_KONFET = { Color3.fromRGB(255, 221, 120), Color3.fromRGB(255, 120, 150), Color3.fromRGB(120, 226, 255), Color3.fromRGB(150, 230, 120) }

type Zprava = { majitel: number, ostrov: number, cislo: number, povrch: CFrame }

type Scena = {
	cas: number,
	slozka: Folder,
	film: Sceny.Film?, -- majitel s kamerou
	body: { Vector3 }, -- kudy kamera leti
	cile: { Vector3 }, -- kam se pri tom diva
	napisKde: Vector3,
	napis: boolean,
	jmeno: string,
	konfety: boolean,
	konecMostu: CFrame,
}

local scena: Scena? = nil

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
	-- Stejne poradi a barvy jako titulek filmu (Sceny.napsat): maly radek nahore, velke jmeno pod nim
	radek("Unlocked", Texty.OSTROV_ODEMCEN, Sceny.ZLATA, 0, 0.34)
	radek("Island", s.jmeno, Sceny.BILA, 0.34, 0.66)
	tabule.Parent = dil
	TweenService:Create(mera, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Hvezdy nad dominantou
local function vypustitHvezdy(s: Scena)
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

local function ukoncit(s: Scena)
	if scena ~= s then
		return
	end
	scena = nil
	RunService:UnbindFromRenderStep(JMENO_KROKU)
	Sceny.konecFilmu(s.film)
	s.slozka:Destroy()
end

-- Kamera majitele: podel mostu pres ostrov k dominante, tam se uz jen pomalu sune dal
local function zaber(s: Scena): (CFrame?, number?)
	local t = s.cas
	if scena ~= s or t >= KONEC then
		return nil
	end
	local u = Sceny.hladce((t - NAD_MOST) / (U_DOMINANTY - NAD_MOST))
	local drift = math.clamp((t - U_DOMINANTY) / (KONEC - U_DOMINANTY), 0, 1) * 0.05
	return CFrame.lookAt(Sceny.poCeste(s.body, u * 0.95 + drift), Sceny.poCeste(s.cile, u)), ZORNE_POLE
end

local function krok(dt: number)
	local s = scena
	if not s then
		return
	end
	s.cas += math.min(dt, 0.1) * Sceny.rychlost("IslandSceneSpeed")
	local t = s.cas
	if t >= NAPIS and not s.napis then
		s.napis = true
		vypustitHvezdy(s)
		if s.film then
			Sceny.napsat(s.film, { maly = Texty.OSTROV_ODEMCEN, velky = s.jmeno })
		else
			postavitNapis(s)
		end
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
	local cil = dominanta + Vector3.new(0, MIRI[z.cislo] or 0, 0)

	local slozka = Instance.new("Folder")
	slozka.Name = JMENO_SLOZKY
	slozka.Parent = workspace

	local s: Scena = {
		cas = 0,
		slozka = slozka,
		film = nil,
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
			cil, -- od pulky cesty uz se diva na dominantu
			cil,
			cil,
		},
		napisKde = napisKde,
		napis = false,
		jmeno = popis.jmeno,
		konfety = false,
		konecMostu = osa * CFrame.new(0, Mosty.VRCH, delka),
	}
	scena = s
	RunService:BindToRenderStep(JMENO_KROKU, Enum.RenderPriority.Camera.Value - 1, krok)
	if z.majitel == hrac.UserId then
		s.film = Sceny.film({
			jmeno = "IslandScene",
			vaha = 4,
			atribut = "IslandSceneSpeed",
			najezd = NAD_MOST,
			zaber = function()
				return zaber(s)
			end,
			konec = function()
				s.film = nil
			end,
		})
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
