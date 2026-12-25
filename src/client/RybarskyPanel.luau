--!strict
-- Ovladani rybareni jednim prstem (Controllers/Rybareni): jedno velke tlacitko dole uprostred. Pri cekani je
-- vypnute, pri zaberu zezelena a pri tahu se plni. Nad nim je kratka rada. Kdyz je ryba venku, stoji na miste
-- tlacitka jen odmena: co a jak velke to je, pise karta nad rybou.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudLista = require(script.Parent.HudLista)
local Klavesy = require(script.Parent.Klavesy)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)

local RybarskyPanel = {}

local W, H = 300, 56 -- hlavni tlacitko
local Y = 36 -- nad nim je rada (28) a mezera (8)

export type Panel = {
	tlacitko: TextButton,
	ukazat: (napis: string, barva: Color3, rada: string, barvaNapisu: Color3?) -> (),
	ulovek: (jidlo: number, zlato: number, slovy: string) -> (), -- misto tlacitka odmena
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
	local drzak = Styl.ram(gui, "Reel", 0, 0, W, Y + H)
	drzak.AnchorPoint = Vector2.new(0.5, 1)
	local mera = Instance.new("UIScale")
	mera.Parent = drzak

	local rada = Styl.ram(drzak, "Hint", W / 2, 0, 0, 28, Styl.PANEL, 8)
	rada.AnchorPoint = Vector2.new(0.5, 0)
	rada.AutomaticSize = Enum.AutomaticSize.X
	rada.Visible = false
	Styl.podlozka(rada)
	local okraj = Instance.new("UIPadding")
	okraj.PaddingLeft, okraj.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	okraj.Parent = rada
	local radaText = Styl.volnyText(rada, "Caption", 28, 16)

	local tl = Styl.tlacitko(drzak, "Pull", 0, Y, W, H, Styl.VYPNUTA, 26)
	Styl.nastred(tl.t)
	tl.obsah.ZIndex = 3
	local plno = Styl.ram(tl.t, "Fill", 0, 0, 0, H, Styl.ZELENA, Styl.ROH)
	plno.ZIndex = 2
	plno.Visible = false
	-- Klavesa je videt, jen kdyz se ma zmacknout: pri cekani by stisk rybu vyplasil
	local klavesa = Styl.ram(tl.t, "KeyHint", W - 40, 0, 28, H)
	klavesa.ZIndex = 4
	Klavesy.stitek(klavesa, "E", UDim2.fromScale(0.5, 0.5))

	local ulovek = Styl.ram(drzak, "Catch", 0, Y, W, H, Styl.PANEL, Styl.ROH)
	ulovek.Visible = false
	Styl.podlozka(ulovek)
	Styl.stin(ulovek)
	Styl.rada(ulovek, 8)
	local jidloZnak = Styl.znak(ulovek, "bobule", 32, 1)
	local jidloText = Styl.volnyText(ulovek, "Food", H, 22, nil, 2)
	local predel = Styl.ram(ulovek, "Gap", 0, 0, 8, 1)
	predel.LayoutOrder = 3
	local zlatoZnak = Styl.znak(ulovek, "Zlato", 32, 4)
	local zlatoText = Styl.volnyText(ulovek, "Gold", H, 22, nil, 5)
	local slovyText = Styl.volnyText(ulovek, "Words", H, 20, nil, 6)

	local naposled = "" -- volaji to kazdy snimek, prekreslit staci pri zmene

	return {
		tlacitko = tl.t,
		ukazat = function(napis: string, barva: Color3, popis: string, barvaNapisu: Color3?)
			local stav = `{napis}|{popis}|{barva:ToHex()}|{barvaNapisu ~= nil}`
			if stav == naposled then
				return
			end
			naposled = stav
			ulovek.Visible = false
			tl.t.BackgroundTransparency = 0
			tl.napis.Text = napis
			tl.napis.TextColor3 = barvaNapisu or Styl.TEXT
			tl.t.BackgroundColor3 = barva
			klavesa.Visible = barva ~= Styl.VYPNUTA
			rada.Visible = popis ~= ""
			radaText.Text = popis
		end,
		ulovek = function(jidlo: number, zlato: number, slovy: string)
			local stav = `ulovek|{jidlo}|{zlato}|{slovy}`
			if stav == naposled then
				return
			end
			naposled = stav
			-- Tlacitko jen zpruhledni: kdyby zmizelo drive, nez ho hrac pusti, zustal by stisk viset
			tl.t.BackgroundTransparency = 0.99 -- vrstvy desky zmizi, prvek uz pruhledny je (Styl.deska)
			tl.napis.Text = ""
			klavesa.Visible, rada.Visible = false, false
			ulovek.Visible = jidlo > 0 or zlato > 0 or slovy ~= ""
			jidloZnak.Visible, jidloText.Visible = jidlo > 0, jidlo > 0
			zlatoZnak.Visible, zlatoText.Visible = zlato > 0, zlato > 0
			predel.Visible = jidlo > 0 and zlato > 0
			slovyText.Visible = slovy ~= ""
			jidloText.Text, zlatoText.Text, slovyText.Text = `+{jidlo}`, `+{zlato}`, slovy
		end,
		plnit = function(podil: number)
			plno.Visible = podil > 0
			plno.Size = UDim2.fromOffset(math.max(2 * Styl.ROH, W * math.clamp(podil, 0, 1)), H)
		end,
		poskocit = function()
			Styl.poskocit(tl.t, 1.2)
		end,
		misto = function()
			local v = gui.AbsoluteSize
			local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
			mera.Scale = math.max(m, 0.8) -- na telefonu ma tlacitko aspon 44 px
			local host = hrac:GetAttribute("PruhHosta") -- na navsteve je dole jeste pruh hosta (Controllers/Navstevy)
			drzak.Position = UDim2.new(0.5, 0, 0, HudLista.nahore(v) - 8 - (if typeof(host) == "number" then host else 0) * m)
		end,
		videt = function(ano: boolean)
			if gui.Enabled ~= ano then
				gui.Enabled = ano
				hrac:SetAttribute("RybarskyPanel", ano) -- vyzva u clunu (Controllers/Pisen) lezi na stejnem miste. "Rybari" patri serveru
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
	kruh.BackgroundColor3 = Styl.PANEL
	kruh.BorderSizePixel = 0
	kruh.Parent = g
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0.2, 0)
	roh.Parent = kruh
	Obrazky.ikona(kruh, "Ryba", UDim2.fromScale(0.5, 0.5), 10).Size = UDim2.fromScale(0.78, 0.78)
	g.Parent = dil
	return g
end

return RybarskyPanel
