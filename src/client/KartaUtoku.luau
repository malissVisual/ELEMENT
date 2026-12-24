--!strict
-- Karta utoku: stejna v souboji (client/PruhSouboje) i v Training Dojo (Controllers/Dojo), at hrac v doju
-- kupuje presne to, na co pak v souboji klepe. Barva podle zivlu, obrazek, kratky ucinek a dole stitek.
-- Karta je ukotvena za stred, aby pri poskoceni rostla na vsechny strany.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)

local KartaUtoku = {}

export type Karta = {
	t: TextButton,
	obtah: UIStroke,
	znak: Frame,
	jmeno: TextLabel,
	zivel: Frame,
	ucinek: TextLabel,
	stitek: Frame,
	stitekText: TextLabel,
	clona: Frame, -- ztmaveni karty, ktera se nabiji
	clonaText: TextLabel,
}

KartaUtoku.W, KartaUtoku.H = 184, 106 -- karta v souboji
KartaUtoku.MALA_W, KartaUtoku.MALA_H = 128, 82 -- karta v doju

function KartaUtoku.jmeno(id: string?): string
	local u = if id then Utoky.najit(id) else nil
	return if u then u.jmeno elseif id == "element" then Texty.UTOK_ELEMENT else Texty.UTOK_ZAKLADNI
end

-- Obrazek utoku: zivlovy ma znak prvniho zivlu mazlicka
function KartaUtoku.znak(id: string, druh: Druhy.Druh): string
	local u = Utoky.najit(id)
	return if u then u.znak elseif id == "element" then druh.elementy[1] else "Souboj"
end

function KartaUtoku.barva(id: string, druh: Druhy.Druh, muj: Druhy.Element?): Color3
	local u = Utoky.najit(id)
	local zivel: Druhy.Element? = if u then u.zivel elseif id == "element" then muj or druh.elementy[1] else nil
	return if zivel then Styl.KARTA:Lerp(Druhy.BARVY_ELEMENTU[zivel], 0.28) else Styl.KARTA -- zivel jen naznaci, jinak ho rekne obrazek
end

-- mala = karta do mrizky v doju
function KartaUtoku.nova(rodic: Instance, jmenoKarty: string, mala: boolean): Karta
	local w, h = if mala then KartaUtoku.MALA_W else KartaUtoku.W, if mala then KartaUtoku.MALA_H else KartaUtoku.H
	local t = Instance.new("TextButton")
	t.Name = jmenoKarty
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromOffset(w, h)
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = rodic
	Styl.zaoblit(t, if mala then 11 else 14)
	Styl.okraj(t, h, if mala then 4 else 5)
	local obtah = Styl.obtah(t, Styl.INK, 3)
	local jmeno: TextLabel, ucinek: TextLabel, stitekText: TextLabel
	local zivel: Frame, znak: Frame, stitek: Frame
	if mala then
		jmeno = Styl.text(t, "Title", 7, 2, w - 14, 21, 16, nil, Enum.TextXAlignment.Left)
		zivel = Obrazky.misto(t, UDim2.fromOffset(w - 14, 40), 20)
		znak = Obrazky.misto(t, UDim2.fromOffset(22, 40), 32)
		ucinek = Styl.text(t, "Effect", 41, 22, w - 66, 36, 15, Color3.fromHex("FFF6C8"), Enum.TextXAlignment.Left)
		stitek = Styl.ram(t, "Edge", 5, 57, w - 10, 20, Styl.INK, 7)
		stitekText = Styl.text(stitek, "Text", 3, 1, w - 16, 18, 15)
	else
		jmeno = Styl.text(t, "Title", 10, 4, w - 42, 24, 18, nil, Enum.TextXAlignment.Left)
		zivel = Obrazky.misto(t, UDim2.fromOffset(w - 18, 17), 22)
		znak = Obrazky.misto(t, UDim2.fromOffset(32, 50), 42)
		ucinek = Styl.text(t, "Effect", 60, 30, w - 68, 40, 17, Color3.fromHex("FFF6C8"), Enum.TextXAlignment.Left)
		stitek = Styl.ram(t, "Edge", 7, 73, w - 14, 24, Styl.INK, 8)
		stitekText = Styl.text(stitek, "Text", 4, 1, w - 22, 22, 15)
	end
	ucinek.TextWrapped = true
	local clona = Styl.ram(t, "Rest", 0, 0, w, h, Styl.INK, if mala then 11 else 14)
	clona.BackgroundTransparency = 0.3
	clona.ZIndex = 4
	clona.Visible = false
	local clonaText = Styl.text(clona, "Text", 6, h / 2 - 19, w - 12, 34, if mala then 16 else 18, Styl.ZLATA)
	return { t = t, obtah = obtah, znak = znak, jmeno = jmeno, zivel = zivel, ucinek = ucinek, stitek = stitek, stitekText = stitekText, clona = clona, clonaText = clonaText }
end

-- Jmeno, obrazek, ucinek a barva utoku. Stitek a clonu si plni okno samo.
-- zivel_ = kterym zivlem zasahne Element Blast tohoto soupere (Boj.zivelUtoku); nil = prvni zivel mazlicka
function KartaUtoku.vzhled(k: Karta, id: string, druh: Druhy.Druh, zivel_: Druhy.Element?)
	local mujZivel = zivel_ or druh.elementy[1]
	local u = Utoky.najit(id)
	k.jmeno.Text = KartaUtoku.jmeno(id)
	Obrazky.nastav(k.znak, if id == "element" then mujZivel else KartaUtoku.znak(id, druh))
	local zivel = if u then u.zivel else nil
	k.zivel.Visible = zivel ~= nil
	if zivel then
		Obrazky.nastav(k.zivel, zivel)
	end
	k.ucinek.Text = if u then u.ucinek elseif id == "element" then Texty.BOJ.zivlem(Druhy.JMENA_ELEMENTU[mujZivel]) else Texty.UTOK_JISTY
	k.t.BackgroundColor3 = KartaUtoku.barva(id, druh, mujZivel)
end

return KartaUtoku
