--!strict
-- Karta utoku v souboji (client/PruhSouboje). Jmeno a znak utoku bere odsud i Training Dojo (Controllers/Dojo),
-- at hrac v souboji pozna, co si koupil. Karta je klidna plocha, zivel prinasi obrazek pod znakem utoku.
-- Karta je ukotvena za stred, aby pri poskoceni rostla na vsechny strany.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local KartaUtoku = {}

export type Karta = {
	t: TextButton,
	obtah: UIStroke, -- v klidu (Styl.OKRAJ) neni videt, Styl.VYBER oznaci vybranou
	dlazdice: Frame, -- obrazek zivlu pod znakem
	znak: Frame,
	jmeno: TextLabel,
	ucinek: TextLabel,
	stitek: Frame,
	stitekText: TextLabel,
	clona: Frame, -- ztmavi znak, kdyz utok zrovna nejde pouzit
}

KartaUtoku.W, KartaUtoku.H = 204, 80 -- ctyri karty prave vyplni sirku pruhu souboje (864)

function KartaUtoku.jmeno(id: string?): string
	local u = if id then Utoky.najit(id) else nil
	return if u then u.jmeno elseif id == "element" then Texty.UTOK_ELEMENT else Texty.UTOK_ZAKLADNI
end

-- Obrazek utoku: zivlovy ma znak prvniho zivlu mazlicka
function KartaUtoku.znak(id: string, druh: Druhy.Druh): string
	local u = Utoky.najit(id)
	return if u then u.znak elseif id == "element" then druh.elementy[1] else "Souboj"
end

function KartaUtoku.nova(rodic: Instance, jmenoKarty: string): Karta
	local w, h = KartaUtoku.W, KartaUtoku.H
	local t = Instance.new("TextButton")
	t.Name = jmenoKarty
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromOffset(w, h)
	t.BackgroundColor3 = Styl.KARTA
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = rodic
	Styl.zaoblit(t, Styl.ROH)
	local obtah = Styl.obtah(t, Styl.OKRAJ, 3, true)
	local dlazdice = Styl.ram(t, "Icon", 8, 8, 64, 64, Styl.VNITREK, 8)
	local znak = Obrazky.misto(dlazdice, UDim2.fromOffset(32, 32), 46)
	local clona = Styl.ram(dlazdice, "Rest", 0, 0, 64, 64, Styl.INK, 8)
	clona.BackgroundTransparency = 0.45
	clona.ZIndex = 4
	clona.Visible = false
	-- Radky vedle obrazku drzi uprostred, i kdyz stitek chybi
	local sirka = w - 88
	local radky = Styl.ram(t, "Lines", 80, 6, sirka, h - 12)
	local pod = Instance.new("UIListLayout")
	pod.VerticalAlignment = Enum.VerticalAlignment.Center
	pod.SortOrder = Enum.SortOrder.LayoutOrder
	pod.Padding = UDim.new(0, 2)
	pod.Parent = radky
	local jmeno = Styl.text(radky, "Title", 0, 0, sirka, 22, 18, nil, Enum.TextXAlignment.Left)
	local ucinek = Styl.text(radky, "Effect", 0, 0, sirka, 19, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local stitek = Styl.ram(radky, "Edge", 0, 0, sirka, 22, Styl.DRAHA, 6)
	local stitekText = Styl.text(stitek, "Text", 7, 1, sirka - 14, 20, 16)
	jmeno.LayoutOrder, ucinek.LayoutOrder, stitek.LayoutOrder = 1, 2, 3
	return { t = t, obtah = obtah, dlazdice = dlazdice, znak = znak, jmeno = jmeno, ucinek = ucinek, stitek = stitek, stitekText = stitekText, clona = clona }
end

-- Jmeno, obrazek a ucinek utoku. Stitek a clonu plni pruh souboje.
-- zivel_ = kterym zivlem zasahne Element Blast tohoto soupere (Boj.zivelUtoku); nil = prvni zivel mazlicka
function KartaUtoku.vzhled(k: Karta, id: string, druh: Druhy.Druh, zivel_: Druhy.Element?)
	local mujZivel = zivel_ or druh.elementy[1]
	local u = Utoky.najit(id)
	k.jmeno.Text = KartaUtoku.jmeno(id)
	Obrazky.nastav(k.znak, if id == "element" then mujZivel else KartaUtoku.znak(id, druh))
	local zivel: Druhy.Element? = if u then u.zivel elseif id == "element" then mujZivel else nil
	if zivel then
		Zivly.karta(k.dlazdice, zivel, 8)
	else
		Zivly.prazdna(k.dlazdice, Styl.VNITREK)
	end
	k.ucinek.Text = if u then u.ucinek elseif id == "element" then Texty.BOJ.zivlem(Druhy.JMENA_ELEMENTU[mujZivel]) else Texty.UTOK_JISTY
	k.t.BackgroundColor3 = Styl.KARTA
end

return KartaUtoku
