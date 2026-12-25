--!strict
-- Nabidka pozdravu (Controllers/Pozdravy): vlevo partak, ktery zkousi, co hrac prave vybira, vpravo sest
-- pozdravu ve dvou radach. Zavira ji volba, klepnuti vedle, klavesa G nebo B na ovladaci.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Pozdravy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local KoloPozdravu = {}

export type Kolo = { otevrit: () -> (), zavrit: () -> (), jeOtevrene: () -> boolean }
type Dlazdice = { t: TextButton, obtah: UIStroke, p: Pravidla.Pozdrav }

local SIRKA, VYSKA = 516, 240 -- okraj 16, jeviste 156 x 208, dlazdice 100 x 100 s mezerou 8
local DLAZDICE, SLOUPCU = 100, 3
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

	local kolo = Styl.ram(gui, "Wheel", 0, 0, SIRKA, VYSKA, Styl.PANEL, Styl.ROH_OKNA)
	kolo.AnchorPoint = Vector2.new(0.5, 0.5)
	kolo.Position = UDim2.fromScale(0.5, 0.5)
	kolo.ZIndex = 2
	kolo.Active = true -- klepnuti mezi dlazdice nabidku nezavre
	kolo.Visible = false
	Styl.stin(kolo, 2.4)
	local mera = Instance.new("UIScale")
	mera.Parent = kolo

	-- Partak (bez nej mavajici ruka a proc nejde ukazat)
	local jeviste = Styl.ram(kolo, "Buddy", 16, 16, 156, 208, Styl.VNITREK, 10)
	jeviste.ClipsDescendants = true
	Zivly.jeviste(jeviste, "Vzduch", 10)
	local ruka = Obrazky.ikona(jeviste, "Mavani", UDim2.fromOffset(78, 84), 80)
	local pohled, kamera = Scenka.pohled(jeviste, 24)
	local oko = Vector3.new(0, 1.3, 0)
	-- Kamera odstoupi tak, aby se cely vesel i siroky mazlicek, kdyz se toci (jeviste je 156 x 208)
	local function odstoupit(polomer: number)
		kamera.CFrame = CFrame.lookAt(oko + Vector3.new(0, 0.09, -1).Unit * math.max(10.4, polomer * 1.1 / (math.tan(math.rad(12)) * 0.75)), oko)
	end
	odstoupit(0)
	local herec: Scenka.Herec? = nil
	local klicHerce = ""
	local rada = Styl.text(jeviste, "Hint", 8, 148, 140, 48, 18, Styl.TEXT)
	rada.Text = T.bezPartaka
	rada.TextWrapped = true
	rada.ZIndex = 8
	Styl.nastred(rada)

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
	local krizek = Styl.tlacitko(kolo, "Close", SIRKA - 36, -30, 44, 44, Styl.KRIZEK, 23, "Krizek", 18)
	krizek.t.ZIndex = 6
	krizek.t.Activated:Connect(zavrit)

	for i, p in Pravidla.SEZNAM do
		local t = Instance.new("TextButton")
		t.Name = p.id
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.Position = UDim2.fromOffset(184 + (i - 1) % SLOUPCU * (DLAZDICE + 8), 16 + (i - 1) // SLOUPCU * (DLAZDICE + 8))
		t.Size = UDim2.fromOffset(DLAZDICE, DLAZDICE)
		t.BackgroundColor3 = Styl.KARTA
		t.Parent = kolo
		Styl.zaoblit(t, 10)
		Styl.nastred(t)
		local obtah = Styl.obtah(t, Styl.OKRAJ, 3, true)
		Obrazky.ikona(t, p.ikona, UDim2.fromOffset(DLAZDICE / 2, 40), 52)
		local napis = Styl.text(t, "Caption", 6, 70, DLAZDICE - 12, 24, 18)
		napis.Text = T[p.id]
		dlazdice[i] = { t = t, obtah = obtah, p = p }
		local function pod(ano: boolean)
			if ano then
				ukazuje = p.id
				Styl.poskocit(t, 1.04)
			elseif ukazuje == p.id then
				ukazuje = nil
			end
			obtah.Color = if ano then Styl.VYBER else Styl.OKRAJ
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
				Styl.poskocit(rada, 1.25)
				Styl.poskocit(t, 0.94)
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
			local popis = if typeof(druh) == "string" then Druhy.najit(druh) else nil
			Zivly.jeviste(jeviste, if popis then popis.elementy[1] else "Vzduch", 10)
			herec = if typeof(druh) == "string" then Scenka.tvor(pohled, druh, faze, 1.75 + faze * 0.2) else nil
			odstoupit(if herec then herec.polomer else 0)
		end
		ruka.Visible = herec == nil
		rada.Visible = not maPartaka()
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
		mera.Scale = math.clamp(math.min((v.X - 24) / SIRKA, (v.Y - 24) / VYSKA), 0.4, 1.15)
		Styl.dorovnat(kolo, mera.Scale) -- pismo roste s nabidkou jako v oknech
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
			for i, d in dlazdice do
				d.obtah.Color = Styl.OKRAJ
				d.t.BackgroundColor3 = if d.p.id == "ukaz" and not maPartaka() then Styl.VYPNUTA else Styl.KARTA
				Styl.poskocit(d.t, 0.8, (i - 1) * 0.02)
			end
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = dlazdice[1].t
			end
			spojeni = RunService.RenderStepped:Connect(hybat)
		end,
	}
end

return KoloPozdravu
