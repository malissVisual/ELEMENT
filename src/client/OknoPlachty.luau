--!strict
-- Okno Sails (24. 12.): vlevo plachetnice s vybranou vlajkou, vpravo 36 vzoru po devitkach podle prvniho
-- znaku. Klepnuti na vzor ho jen ukaze na lodi. Tlacitkem jde vyhrany vzor vyvesit a chybejici oznacit
-- jako pristi cil. O vsem rozhoduje server (Systems/Pisen, zprava Plachta), okno cte atributy hrace.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FlagKit = require(ReplicatedStorage.Shared.FlagKit)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Tvary = require(ReplicatedStorage.Shared.Tvary)
local Lodka = require(script.Parent.Lodka)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local OknoPlachty = {}

local hrac = Players.LocalPlayer
local hex = Color3.fromHex
local BILA = Color3.new(1, 1, 1)
-- Kazda stranka vzoru ma svou barvu (slunce, vlna, musle, hvezda)
local BARVY = { slunce = hex("E39A2D"), vlna = hex("3E95DC"), musle = hex("DE7396"), hvezda = hex("8E63D0") } :: { [string]: Color3 }
local BUNKA_W, BUNKA_H = 124, 60

-- Vyhrane vzory hrace
function OknoPlachty.mam(): { string }
	local seznam = string.split(tostring(hrac:GetAttribute("Melodie") or ""), ";")
	return if seznam[1] == "" then {} else seznam
end

-- Postavi okno "Plachty" (otevira ho Controllers/Pisen pres Okna.otevrit)
function OknoPlachty.postavit()
	local okno = Okna.nove("Plachty", "SailsWindow", "Plachty", Texty.PLACHTY, 166)
	local panel = okno.panel
	local vsechny = Molo.vsechny()
	local stranka = Molo.DESKY[1].id
	local vybrany = vsechny[1]

	-- Postup sbirky
	local postup = Styl.ram(panel, "Progress", 196, -14, 494, 36, Styl.VNITREK, 11)
	Styl.obtah(postup, Styl.OKRAJ, 2)
	local pocet = Styl.text(postup, "Count", 12, 4, 116, 28, 19, Styl.TEXT, Enum.TextXAlignment.Left)
	Styl.obrys(pocet, 2)
	local zlab = Styl.ram(postup, "Track", 136, 11, 346, 14, Styl.DRAHA, 7)
	local vypln = Styl.ram(zlab, "Fill", 0, 0, 0, 14, Styl.ZLATA, 7)

	-- Lod
	local scena = Styl.ram(panel, "Ship", 16, 60, 330, 326, Color3.new(1, 1, 1), 12)
	scena.ClipsDescendants = true
	Zivly.jeviste(scena, "Vzduch", 12)
	Zivly.ramJeviste(scena)
	local pohled, kamera = Scenka.pohled(scena, 24)
	local lod: Lodka.Lodka? = nil -- postavi se az s prvnim otevrenim
	local stav = Styl.ram(scena, "Status", 10, 286, 310, 32, Styl.DRAHA, 10)
	stav.BackgroundTransparency = 0.2
	stav.ZIndex = 4
	local stavText = Styl.text(stav, "Text", 8, 3, 294, 26, 17)

	type Bunka = { t: TextButton, pohled: ViewportFrame, okraj: UIStroke, znacka: Frame, znak: Frame, klic: string }
	local bunky: { Bunka } = {}
	local zalozky: { [string]: Styl.Tlacitko } = {}
	local prekreslit: () -> ()

	for i, deska in Molo.DESKY do
		local z = Styl.tlacitko(panel, "Tab_" .. deska.id, 358 + (i - 1) * 98, 58, 92, 44, Styl.KARTA, 18)
		zalozky[deska.id] = z
		okno.prst(z.t, function()
			stranka = deska.id
			prekreslit()
		end, -1)
	end
	for i = 1, 9 do
		local t = Instance.new("TextButton")
		t.Name = "Cell_" .. i
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.Position = UDim2.fromOffset(358 + (i - 1) % 3 * (BUNKA_W + 7), 110 + (i - 1) // 3 * (BUNKA_H + 7))
		t.Size = UDim2.fromOffset(BUNKA_W, BUNKA_H)
		t.Parent = panel
		Styl.zaoblit(t, 11)
		local okraj = Styl.obtah(t, Styl.OKRAJ, 2)
		local mala, kameraMala = Scenka.pohled(t, 20)
		-- Jen latka vlajky, bez stozaru
		kameraMala.CFrame = CFrame.lookAt(Vector3.new(-2.8, 5.39, -9.4), Vector3.new(-2.8, 5.39, 0))
		local znacka = Styl.ram(t, "Mark", BUNKA_W - 30, -6, 34, 34, Styl.DRAHA, 17)
		znacka.ZIndex = 4
		Styl.obtah(znacka, Styl.OKRAJ, 2)
		local b: Bunka = { t = t, pohled = mala, okraj = okraj, znacka = znacka, znak = Obrazky.misto(znacka, UDim2.fromOffset(17, 17), 24), klic = "" }
		bunky[i] = b
		okno.prst(t, function()
			if b.klic ~= "" then
				vybrany = b.klic
				prekreslit()
			end
		end)
	end
	local akce = Styl.tlacitko(panel, "Action", 358, 318, 386, 66, Styl.ZELENA, 24, "Plachty", 40)
	okno.prst(akce.t, function()
		Sit.zprava("Plachta"):FireServer(if table.find(OknoPlachty.mam(), vybrany) then "vzor" else "cil", vybrany)
	end)

	local function vlajkaDoBunky(b: Bunka, klic: string)
		if b.klic == klic then
			return
		end
		b.klic = klic
		local stara = b.pohled:FindFirstChildOfClass("Model")
		if stara then
			stara:Destroy()
		end
		local vlajka = Tvary.elipsoidy(FlagKit.create(klic, CFrame.identity))
		if vlajka then
			vlajka.Parent = b.pohled
		end
	end

	prekreslit = function()
		if not okno.jeOtevrene() then
			return
		end
		local mam = OknoPlachty.mam()
		local vzor, cil = hrac:GetAttribute("Vzor"), hrac:GetAttribute("Cil")
		pocet.Text = Texty.plachty(#mam, #vsechny)
		vypln.Size = UDim2.fromScale(math.clamp(#mam / #vsechny, 0, 1), 1)
		for _, deska in Molo.DESKY do
			local n = 0
			for _, klic in mam do
				if string.split(klic, "-")[1] == deska.id then
					n += 1
				end
			end
			local z = zalozky[deska.id]
			z.napis.Text = `{deska.znak} {n}/9`
			local barva = BARVY[deska.id] or Styl.ZALOZKA
			z.t.BackgroundColor3 = if deska.id == stranka then barva else Styl.KARTA:Lerp(barva, 0.25)
			z.obtah.Color = if deska.id == stranka then Styl.VYBER else Styl.OKRAJ
		end
		local i = 0
		for _, klic in vsechny do
			local b = bunky[i + 1]
			if not b or string.split(klic, "-")[1] ~= stranka then
				continue
			end
			i += 1
			local moje = table.find(mam, klic) ~= nil
			vlajkaDoBunky(b, klic)
			-- Vyhrany vzor sviti v barve stranky, chybejici je jen tmavy obrys
			local barva = BARVY[stranka] or Styl.ZALOZKA
			if moje then
				Scenka.prechod(b.t, barva:Lerp(BILA, 0.2), barva:Lerp(Styl.VNITREK, 0.25))
			else
				Scenka.prechod(b.t, Styl.KARTA:Lerp(barva, 0.22), Styl.VNITREK:Lerp(barva, 0.08))
			end
			b.pohled.ImageColor3 = if moje then Color3.new(1, 1, 1) else hex("4A5A78")
			b.okraj.Color = if klic == vybrany then Styl.VYBER else Styl.OKRAJ
			b.okraj.Thickness = if klic == vybrany then 3 else 2
			b.znacka.Visible = not moje or klic == vzor
			b.znacka.BackgroundColor3 = if klic == vzor then Styl.ZELENA elseif klic == cil then Styl.CERVENA else Styl.DRAHA
			Obrazky.nastav(b.znak, if klic == vzor then "Fajfka" elseif klic == cil then "Najit" else "Zamek")
		end

		local moje = table.find(mam, vybrany) ~= nil
		if lod then
			lod.vlajka(vybrany)
		end
		stavText.Text = if vybrany == vzor then Texty.PLACHTY_VLAJKA
			elseif moje then Texty.PLACHTY_MAM
			elseif vybrany == cil then Texty.PLACHTY_NAPOVEDA
			else Texty.PLACHTY_CHYBI
		stavText.TextColor3 = if moje then Styl.ZLATA else Styl.TEXT
		akce.napis.Text = if vybrany == vzor then Texty.PLACHTY_VLAJE
			elseif moje then Texty.PLACHTY_VYBER
			elseif vybrany == cil then Texty.PLACHTY_CIL_ZRUSIT
			else Texty.PLACHTY_CIL
		if akce.znak then
			Obrazky.nastav(akce.znak, if moje then "Plachty" else "Najit")
		end
		Styl.zapnout(akce, vybrany ~= vzor, if moje then Styl.ZELENA elseif vybrany == cil then Styl.CERVENA else Styl.MODRA)
	end

	okno.poZmene(function(otevrene: boolean)
		if not otevrene then
			return
		end
		if not lod then
			lod = Lodka.postavit(pohled, kamera, "vodni")
		end
		-- Otevre se na vlajce, ktera prave vlaje, jinak na cili nebo na prvnim vzoru
		local vzor, cil = hrac:GetAttribute("Vzor"), hrac:GetAttribute("Cil")
		for _, klic in { vzor, cil, vsechny[1] } :: { any } do
			if typeof(klic) == "string" and Molo.rada(klic) then
				vybrany = klic
				break
			end
		end
		stranka = string.split(vybrany, "-")[1]
		prekreslit()
	end)
	for _, atribut in { "Melodie", "Vzor", "Cil" } do
		hrac:GetAttributeChangedSignal(atribut):Connect(function()
			prekreslit()
		end)
	end

	local minule = 0
	RunService.RenderStepped:Connect(function()
		local ted = os.clock()
		if lod and okno.jeOtevrene() and ted - minule >= 1 / 31 then
			minule = ted
			lod.hybat(ted)
		end
	end)
end

return OknoPlachty
