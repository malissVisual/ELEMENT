--!strict
-- Ovladani rybareni jednim prstem (Controllers/Rybareni): jedno velke tlacitko dole uprostred. Pri cekani jen
-- rekne, na co se ceka, pri zaberu se rozsviti a pri tahu se plni. Nad nim je radek s ulovkem nebo radou.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)

local RybarskyPanel = {}

local W, H = 280, 66

export type Panel = {
	tlacitko: TextButton,
	ukazat: (napis: string, barva: Color3, radek: string, barvaRadku: Color3) -> (),
	plnit: (podil: number) -> (),
	poskocit: () -> (),
	misto: () -> (),
	videt: (ano: boolean) -> (),
}

function RybarskyPanel.postavit(): Panel
	local hrac = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Fishing"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = hrac:WaitForChild("PlayerGui")
	local drzak = Styl.ram(gui, "Reel", 0, 0, W, H + 34)
	drzak.AnchorPoint = Vector2.new(0.5, 1)
	local mera = Instance.new("UIScale")
	mera.Parent = drzak

	local radek = Styl.text(drzak, "Caption", -40, 0, W + 80, 28, 20, Styl.TEXT)
	radek.TextStrokeColor3, radek.TextStrokeTransparency = Styl.INK, 0

	local tl = Styl.tlacitko(drzak, "Pull", 0, 34, W, H, Styl.MODRA, 23, "Ryba", 36)
	Styl.nastred(tl.t)
	tl.obsah.ZIndex = 3
	local plno = Styl.ram(tl.t, "Fill", 0, 0, 0, H, Styl.ZELENA, 12)
	plno.ZIndex = 2
	plno.Visible = false
	local klavesa = Styl.ram(tl.t, "Key", W - 18, -8, 28, 28, Styl.BILA, 8)
	klavesa.ZIndex = 4
	Styl.obtah(klavesa, Styl.OKRAJ, 2)
	Styl.text(klavesa, "Text", 0, 0, 28, 27, 18, Styl.INK).Text = "E"

	return {
		tlacitko = tl.t,
		ukazat = function(napis: string, barva: Color3, popis: string, barvaRadku: Color3)
			if tl.napis.Text ~= napis then
				tl.napis.Text = napis
			end
			if radek.Text ~= popis then
				radek.Text = popis
			end
			tl.t.BackgroundColor3 = barva
			radek.TextColor3 = barvaRadku
			-- Tmavy text na zlate, jinak svetly
			tl.napis.TextColor3 = Styl.TEXT
		end,
		plnit = function(podil: number)
			plno.Visible = podil > 0
			plno.Size = UDim2.fromOffset(math.max(24, W * math.clamp(podil, 0, 1)), H)
		end,
		poskocit = function()
			Styl.poskocit(tl.t, 1.2)
		end,
		misto = function()
			local v = gui.AbsoluteSize
			local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
			mera.Scale = math.max(m, 0.77) -- na telefonu ma tlacitko pres 50 px
			local host = hrac:GetAttribute("PruhHosta") -- na navsteve je dole jeste pruh hosta (Controllers/Navstevy)
			drzak.Position = UDim2.new(0.5, 0, 1, -(104 + (if typeof(host) == "number" then host else 0)) * m)
			klavesa.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		end,
		videt = function(ano: boolean)
			if gui.Enabled ~= ano then
				gui.Enabled = ano
				hrac:SetAttribute("Rybari", ano) -- vyzva u clunu (Controllers/Pisen) lezi na stejnem miste
			end
		end,
	}
end

-- Obrazek ryby nad volnym mistem u vody, at je z dalky videt, kde se rybari
function RybarskyPanel.znacka(dil: BasePart): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = "FishingMark"
	g.Size = UDim2.fromScale(2.4, 2.4)
	g.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	g.MaxDistance = 60
	g.LightInfluence = 0
	g.Enabled = false
	local kruh = Instance.new("Frame")
	kruh.Size = UDim2.fromScale(0.86, 0.86)
	kruh.Position = UDim2.fromScale(0.07, 0.07)
	kruh.BackgroundColor3 = Styl.MODRA
	kruh.BorderSizePixel = 0
	kruh.Parent = g
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0.3, 0)
	roh.Parent = kruh
	Styl.obtah(kruh, Styl.OKRAJ, 2.5)
	Obrazky.ikona(kruh, "Ryba", UDim2.fromScale(0.5, 0.5), 10).Size = UDim2.fromScale(0.78, 0.78)
	g.Parent = dil
	return g
end

return RybarskyPanel
