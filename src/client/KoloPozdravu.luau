--!strict
-- Kolo pozdravu (Controllers/Pozdravy): sest velkych dlazdic kolem partaka, ktery uprostred zkousi, co hrac
-- prave vybira. Zavira ho volba, klepnuti vedle, stred kola nebo B na ovladaci.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Pozdravy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local KoloPozdravu = {}

export type Kolo = { otevrit: () -> (), zavrit: () -> (), jeOtevrene: () -> boolean }
type Dlazdice = { t: TextButton, obtah: UIStroke, p: Pravidla.Pozdrav, misto: UDim2 }

local CELE = 380 -- strana kola v bodech navrhu
local W, H, R = 108, 100, 132
local STRED = UDim2.fromOffset(CELE / 2, CELE / 2)
local STRIDAT = 1.7 -- po kolika sekundach partak zkusi dalsi pozdrav, kdyz hrac na zadny neukazuje
local NALADY: { [string]: string } = { mava = "mava", tanec = "radost", jasa = "rev", sedi = "sedi", petka = "mava", ukaz = "leti" }

function KoloPozdravu.postavit(vybrano: (id: string) -> ()): Kolo
	local hrac = Players.LocalPlayer
	local T = Texty.POZDRAVY
	local gui = Instance.new("ScreenGui")
	gui.Name = "GreetingWheel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3 -- nad Hud, pod okny
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- Enabled patri filmu (Sceny): zhasne ho a pak zase zapne. Kolo proto skryvame pres Visible.

	local vedle = Instance.new("TextButton")
	vedle.Name = "Outside"
	vedle.Text = ""
	vedle.AutoButtonColor = false
	vedle.Selectable = false
	vedle.BorderSizePixel = 0
	vedle.BackgroundColor3 = Styl.INK
	vedle.BackgroundTransparency = 0.6
	vedle.Position, vedle.Size = UDim2.fromOffset(-140, -80), UDim2.new(1, 280, 1, 160) -- i pod horni listou a vyrezem telefonu
	vedle.Visible = false
	vedle.Parent = gui

	local kolo = Styl.ram(gui, "Wheel", 0, 0, CELE, CELE)
	kolo.AnchorPoint = Vector2.new(0.5, 0.5)
	kolo.Position = UDim2.fromScale(0.5, 0.5)
	kolo.ZIndex = 2
	kolo.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = kolo

	-- Stred: partak (bez nej mavajici ruka)
	local stred = Instance.new("TextButton")
	stred.Name = "Buddy"
	stred.Text = ""
	stred.AutoButtonColor = false
	stred.Selectable = false
	stred.BorderSizePixel = 0
	stred.AnchorPoint = Vector2.new(0.5, 0.5)
	stred.Position = STRED
	stred.Size = UDim2.fromOffset(106, 106)
	stred.Parent = kolo
	Styl.zaoblit(stred, 53)
	Styl.obtah(stred, Styl.INK, 4)
	Scenka.prechod(stred, Color3.fromHex("8FD3FF"), Color3.fromHex("4DA8EA"))
	local ruka = Obrazky.ikona(stred, "Mavani", UDim2.fromScale(0.5, 0.5), 60)
	local pohled, kamera = Scenka.pohled(stred, 24)
	local oko = Vector3.new(0, 1.1, 0)
	kamera.CFrame = CFrame.lookAt(oko + Vector3.new(0, 0.9, -8.4), oko)
	local herec: Scenka.Herec? = nil
	local klicHerce = ""

	-- Proc nejde ukazat partaka: hlaska pres stred kola
	local rada = Styl.text(kolo, "Hint", CELE / 2 - 130, CELE / 2 - 22, 260, 44, 19, Styl.ZLATA)
	rada.BackgroundTransparency = 0
	rada.BackgroundColor3 = Styl.PANEL
	rada.Text = T.bezPartaka
	rada.ZIndex = 8
	rada.Visible = false
	Styl.zaoblit(rada, 12)
	Styl.obtah(rada, Styl.INK, 3)

	local dlazdice: { Dlazdice } = {}
	local otevrene, otevrenoOd = false, 0
	local ukazuje: string? = nil -- dlazdice pod mysi nebo vybrana ovladacem
	local spojeni: RBXScriptConnection? = nil

	local function maPartaka(): boolean
		return hrac:GetAttribute("PartakId") ~= nil
	end

	local function zavrit()
		if not otevrene then
			return
		end
		otevrene = false
		vedle.Visible, kolo.Visible = false, false
		ukazuje = nil
		if spojeni then
			spojeni:Disconnect()
			spojeni = nil
		end
		local vybrane = GuiService.SelectedObject
		if vybrane and vybrane:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
	end
	vedle.Activated:Connect(zavrit)
	stred.Activated:Connect(zavrit)

	for i, p in Pravidla.SEZNAM do
		local uhel = (i - 1) / #Pravidla.SEZNAM * 2 * math.pi
		local t = Instance.new("TextButton")
		t.Name = p.id
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Size = UDim2.fromOffset(W, H)
		t.BackgroundColor3 = p.barva
		t.Position = STRED
		t.Parent = kolo
		Styl.zaoblit(t, 18)
		Styl.okraj(t, H, 7)
		local obtah = Styl.obtah(t, Styl.INK, 3.5)
		for _, x in { 11, W - 23 } do
			Styl.ram(t, "Stud", x, 6, 12, 9, p.barva:Lerp(Color3.new(1, 1, 1), 0.35), 4)
		end
		Obrazky.ikona(t, p.ikona, UDim2.fromOffset(W / 2, 39), 54)
		local napis = Styl.text(t, "Caption", 4, 67, W - 8, 24, 19)
		napis.Text = T[p.id]
		local cara = Instance.new("UIStroke")
		cara.Color = Styl.INK
		cara.Thickness = 2
		cara.Parent = napis
		local d: Dlazdice = { t = t, obtah = obtah, p = p, misto = STRED + UDim2.fromOffset(math.sin(uhel) * R, -math.cos(uhel) * R) }
		dlazdice[i] = d
		local function pod(ano: boolean)
			if ano then
				ukazuje = p.id
				Styl.poskocit(t, 1.1)
			elseif ukazuje == p.id then
				ukazuje = nil
			end
			obtah.Color = if ano then Styl.ZLATA else Styl.INK
		end
		t.MouseEnter:Connect(function()
			pod(true)
		end)
		t.MouseLeave:Connect(function()
			pod(false)
		end)
		t.SelectionGained:Connect(function()
			pod(true)
		end)
		t.SelectionLost:Connect(function()
			pod(false)
		end)
		t.Activated:Connect(function()
			if p.id == "ukaz" and not maPartaka() then
				rada.Visible = true
				Styl.poskocit(rada, 0.6)
				Styl.poskocit(t, 0.9)
				return
			end
			pod(false)
			zavrit()
			vybrano(p.id)
		end)
	end

	local function obsadit()
		local druh, level = hrac:GetAttribute("PartakDruh"), hrac:GetAttribute("PartakLevel")
		local faze = if typeof(level) == "number" then Druhy.faze(level) else 1
		local klic = if typeof(druh) == "string" then `{druh}_{faze}` else ""
		if klic ~= klicHerce then
			klicHerce = klic
			if herec then
				herec.model:Destroy()
			end
			herec = if typeof(druh) == "string" then Scenka.tvor(pohled, druh, faze, 1.75 + faze * 0.2) else nil
		end
		ruka.Visible = herec == nil
	end

	local minule = 0
	local function hybat()
		local ted = os.clock()
		if ted - minule < 1 / 31 then
			return
		end
		minule = ted
		local t = ted - otevrenoOd
		local id = ukazuje or Pravidla.SEZNAM[math.floor(t / STRIDAT) % #Pravidla.SEZNAM + 1].id
		local h = herec
		if h then
			local skok = if id == "tanec" or id == "jasa" then 0.16 * math.abs(math.sin(t * 6)) elseif id == "ukaz" then 0.1 + 0.06 * math.sin(t * 5) else 0
			local otoceni = if id == "tanec" then 0.6 * math.sin(t * 3) elseif id == "ukaz" then t * 2.4 else 0.2 * math.sin(t)
			local cas = if id == "jasa" then t % 1.1 else t
			Scenka.hrej(h, CFrame.new(0, skok * h.vyska, 0) * CFrame.Angles(0, otoceni, 0), Pohyb.nalada(NALADY[id], cas))
		else
			ruka.Rotation = 14 * math.sin(t * 7)
		end
	end

	local function prizpusobit()
		local v = gui.AbsoluteSize
		mera.Scale = math.clamp(math.min((v.X - 12) / CELE, (v.Y - 12) / CELE), 0.4, 1.15)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit)
	gui.Parent = hrac:WaitForChild("PlayerGui")
	prizpusobit()

	return {
		zavrit = zavrit,
		jeOtevrene = function(): boolean
			return otevrene
		end,
		otevrit = function()
			if otevrene then
				return
			end
			otevrene, otevrenoOd = true, os.clock()
			obsadit()
			vedle.Visible, kolo.Visible = true, true
			rada.Visible = false
			Styl.poskocit(stred, 0.5)
			for i, d in dlazdice do
				-- Dlazdice vyleti ze stredu jedna po druhe
				d.obtah.Color = Styl.INK
				d.t.Position = STRED
				TweenService:Create(d.t, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (i - 1) * 0.025), { Position = d.misto }):Play()
				Styl.poskocit(d.t, 0.3, (i - 1) * 0.025)
				d.t.BackgroundColor3 = if d.p.id == "ukaz" and not maPartaka() then Styl.VYPNUTA else d.p.barva
			end
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = dlazdice[1].t
			end
			spojeni = RunService.RenderStepped:Connect(hybat)
		end,
	}
end

return KoloPozdravu
