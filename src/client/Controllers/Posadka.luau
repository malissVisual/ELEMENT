--!strict
-- Posadka Egg Huntu: kdyz tentyz lov dobehne dalsi hrac, server (Systems/Parkour) odmeni celou posadku a posle
-- zpravu "Posadka". Tady je pruh s odmenou a ohnostroj nad pristavem, jedna raketa za kazdeho clena posadky.
-- Stejny pruh rekne i to, ze vejce z lovu skoncilo kvuli plnym hnizdum v naruci (`vejce` = id druhu).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gemy = require(script.Parent.Parent.Gemy)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Pruhy = require(script.Parent.Parent.Pruhy)
local Styl = require(script.Parent.Parent.Styl)

local Posadka = {}
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local BARVY = { rgb(255, 214, 80), rgb(255, 110, 130), rgb(110, 226, 255), rgb(140, 236, 120), rgb(200, 140, 255), rgb(255, 160, 70) }
local DOHLED = 420 -- dal od pristavu se ohnostroj nestavi
local RAKET = 6
local VYDRZI = 5 -- sekund jeden pruh

local function raketa(i: number, celkem: number)
	local barva = BARVY[(i - 1) % #BARVY + 1]
	local uhel = i / celkem * 2 * math.pi
	local od = Molo.STRED.Position + Vector3.new(math.cos(uhel) * 46, 0, math.sin(uhel) * 46)
	local p = Instance.new("Part")
	p.Name = "CrewRocket"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = barva
	p.Size = Vector3.new(0.8, 2.4, 0.8)
	p.Position = od
	local dole, nahore = Instance.new("Attachment"), Instance.new("Attachment")
	dole.Position, nahore.Position = Vector3.new(-0.5, -1, 0), Vector3.new(0.5, -1, 0)
	dole.Parent, nahore.Parent = p, p
	local stopa = Instance.new("Trail")
	stopa.Attachment0, stopa.Attachment1 = dole, nahore
	stopa.FaceCamera = true
	stopa.LightEmission, stopa.LightInfluence = 0.9, 0
	stopa.Lifetime = 0.5
	stopa.Color = ColorSequence.new(barva)
	stopa.Transparency = NumberSequence.new(0.1, 1)
	stopa.Parent = p
	local vybuch = Instance.new("ParticleEmitter")
	vybuch.Rate = 0
	vybuch.Color = ColorSequence.new(barva, Color3.new(1, 1, 1))
	vybuch.Size = NumberSequence.new(2.4, 0)
	vybuch.Lifetime = NumberRange.new(1, 1.7)
	vybuch.Speed = NumberRange.new(20, 30)
	vybuch.Drag = 1.6
	vybuch.Acceleration = Vector3.new(0, -10, 0)
	vybuch.SpreadAngle = Vector2.new(180, 180)
	vybuch.LightEmission, vybuch.LightInfluence = 0.8, 0
	vybuch.Parent = p
	p.Parent = workspace
	Debris:AddItem(p, 4)
	TweenService:Create(p, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = od + Vector3.new(0, 42 + (i % 3) * 7, 0) }):Play()
	task.wait(1.1)
	p.Transparency = 1
	vybuch:Emit(46)
end

local function ohnostroj(clenu: number)
	local kamera = workspace.CurrentCamera
	if not kamera or (kamera.CFrame.Position - Molo.STRED.Position).Magnitude > DOHLED then
		return
	end
	local kolik = math.clamp(clenu, 2, RAKET)
	for i = 1, kolik do
		task.delay((i - 1) * 0.28, raketa, i, kolik)
	end
end

function Posadka.start()
	if not Config.PROTOTYP.LOV then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "HuntCrew"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = hrac:WaitForChild("PlayerGui")
	local ram = Styl.ram(gui, "Toast", 0, 0, 360, 60, Styl.PANEL, 10)
	Styl.podlozka(ram)
	Styl.stin(ram)
	local pruh = Pruhy.novy(gui, ram, 0)
	local obrazek = Obrazky.misto(ram, UDim2.fromOffset(31, 30), 38)
	local nadpis = Styl.text(ram, "Title", 60, 8, 288, 24, 20, Styl.TEXT, Enum.TextXAlignment.Left)
	local popis = Styl.text(ram, "Reward", 60, 32, 288, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local cinkot = Instance.new("Sound")
	cinkot.SoundId = "rbxassetid://9113849492" -- stejne zlato jako v Controllers/Zvuky
	cinkot.Volume = 0.5
	cinkot.Parent = gui

	-- Dva kamaradi mohou dobehnout tesne po sobe: pruhy cekaji ve fronte, zadna odmena se neprehlizi
	local function ukazat(titul: string, radek: string, znak: string?, vejce: string?)
		Pruhy.ohlasit(pruh, VYDRZI, function()
			nadpis.Text, popis.Text = titul, radek
			if vejce then
				Obrazky.portret(obrazek, vejce, true)
			else
				Obrazky.nastav(obrazek, znak or "Zlato")
			end
			Styl.poskocit(obrazek, 1.7, 0.15)
			cinkot:Play()
		end)
	end

	Sit.zprava("Posadka").OnClientEvent:Connect(function(z: any)
		if z.vejce then
			local druh = Druhy.najit(z.vejce)
			if druh then
				ukazat(Texty.POSADKA.plno, Texty.POSADKA.naruc(druh.jmeno), nil, druh.id)
			end
			return
		end
		ohnostroj(z.clenu)
		if z.zlato then
			ukazat(Texty.POSADKA.clen(z.kdo, z.clenu), Texty.POSADKA.odmena(z.zlato, Gemy.kolik(z.gemy)), "Pristav", nil)
		end
	end)
end

return Posadka
