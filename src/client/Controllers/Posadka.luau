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
local PocasiSveta = require(script.Parent.PocasiSveta)
local Obrazky = require(script.Parent.Parent.Obrazky)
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
	local ram = Styl.ram(gui, "Toast", 0, 0, 392, 56, Styl.PANEL, 14)
	ram.AnchorPoint = Vector2.new(0.5, 0)
	ram.Visible = false
	Styl.obtah(ram, Styl.ZLATA, 2)
	local mera = Instance.new("UIScale")
	mera.Parent = ram
	local obrazek = Obrazky.misto(ram, UDim2.fromOffset(32, 28), 42)
	local nadpis = Styl.text(ram, "Title", 62, 5, 320, 24, 19, nil, Enum.TextXAlignment.Left)
	local popis = Styl.text(ram, "Reward", 62, 29, 320, 22, 18, Styl.ZLATA, Enum.TextXAlignment.Left)
	local cinkot = Instance.new("Sound")
	cinkot.SoundId = "rbxassetid://9113849492" -- stejne zlato jako v Controllers/Zvuky
	cinkot.Volume = 0.5
	cinkot.Parent = gui

	-- Dva kamaradi mohou dobehnout tesne po sobe: pruhy cekaji ve fronte, zadna odmena se neprehlizi
	type Pruh = { nadpis: string, popis: string, znak: string?, vejce: string? }
	local fronta: { Pruh } = {}
	local bezi = false
	local function ukazovat()
		if bezi then
			return
		end
		bezi = true
		while #fronta > 0 do
			local pruh = table.remove(fronta, 1) :: Pruh
			nadpis.Text, popis.Text = pruh.nadpis, pruh.popis
			if pruh.vejce then
				Obrazky.portret(obrazek, pruh.vejce, true)
			else
				Obrazky.nastav(obrazek, pruh.znak or "Zlato")
			end
			cinkot:Play()
			local konec = os.clock() + VYDRZI
			while os.clock() < konec do
				local meritko = PocasiSveta.meritko(gui)
				mera.Scale = meritko
				ram.Position = UDim2.new(0.5, 0, 0, PocasiSveta.dole(gui, meritko, true))
				ram.Visible = not PocasiSveta.ruseno()
				task.wait(0.2)
			end
			ram.Visible = false
		end
		bezi = false
	end

	Sit.zprava("Posadka").OnClientEvent:Connect(function(z: any)
		if z.vejce then
			local druh = Druhy.najit(z.vejce)
			if druh then
				table.insert(fronta, { nadpis = Texty.POSADKA.plno, popis = Texty.POSADKA.naruc(druh.jmeno), vejce = druh.id })
				task.spawn(ukazovat)
			end
			return
		end
		ohnostroj(z.clenu)
		if z.zlato then
			table.insert(fronta, { nadpis = Texty.POSADKA.clen(z.kdo, z.clenu), popis = Texty.POSADKA.odmena(z.zlato, z.gemy or 0), znak = "Pristav" })
			task.spawn(ukazovat)
		end
	end)
end

return Posadka
