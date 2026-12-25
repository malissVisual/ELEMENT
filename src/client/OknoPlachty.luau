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
local BUNKA_W, BUNKA_H, MEZERA = 128, 69, 8
-- Vlajka, kterou hrac jeste nema, je ztmavena; pristi cil o neco min
local TMAVA, CIL = Color3.fromHex("4A5A78"), Color3.fromHex("9AA6C4")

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

	-- Kolik plachet uz hrac ma: nad pravym sloupcem, vedle krizku
	local pocet = Styl.text(panel, "Count", 632, -7, 60, 22, 19, Styl.TEXT, Enum.TextXAlignment.Right)
	local zlab = Styl.ram(panel, "Track", 344, -1, 276, 10, Styl.KARTA, 5)
	local vypln = Styl.ram(zlab, "Fill", 0, 0, 0, 10, Styl.ZELENA, 5)

	-- Vlevo lod s vybranou vlajkou
	local scena = Styl.ram(panel, "Ship", 16, 48, 316, 336, Styl.BILA, 10)
	scena.ClipsDescendants = true
	Zivly.jeviste(scena, "Vzduch", 10)
	local pohled, kamera = Scenka.pohled(scena, 24)
	local lod: Lodka.Lodka? = nil -- postavi se az s prvnim otevrenim

	type Bunka = { t: TextButton, pohled: ViewportFrame, okraj: UIStroke, znak: Frame, klic: string }
	local bunky: { Bunka } = {}
	local zalozky: { [string]: Styl.Tlacitko } = {}
	local prekreslit: () -> ()

	for i, deska in Molo.DESKY do
		local z = Styl.tlacitko(panel, "Tab_" .. deska.id, 344 + (i - 1) * 102, 48, 94, 32, Styl.KARTA, 16)
		zalozky[deska.id] = z
		okno.prst(z.t, function()
			stranka = deska.id
			-- Vybrany vzor je vzdy na otevrene strance, tlacitko dole nemluvi o necem, co neni videt
			if string.split(vybrany, "-")[1] ~= stranka then
				for _, klic in vsechny do
					if string.split(klic, "-")[1] == stranka then
						vybrany = klic
						break
					end
				end
			end
			prekreslit()
		end, -1)
	end
	for i = 1, 9 do
		local t = Instance.new("TextButton")
		t.Name = "Cell_" .. i
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.Position = UDim2.fromOffset(344 + (i - 1) % 3 * (BUNKA_W + MEZERA), 92 + (i - 1) // 3 * (BUNKA_H + MEZERA))
		t.Size = UDim2.fromOffset(BUNKA_W, BUNKA_H)
		t.Parent = panel
		Styl.zaoblit(t, 10)
		local okraj = Styl.obtah(t, Styl.OKRAJ, 3, true)
		local mala, kameraMala = Scenka.pohled(t, 20)
		-- Jen latka vlajky, bez stozaru
		kameraMala.CFrame = CFrame.lookAt(Vector3.new(-2.8, 5.39, -10.4), Vector3.new(-2.8, 5.39, 0))
		-- Zamek, cil nebo fajfka lezi uvnitr karty vpravo nahore
		local znak = Obrazky.misto(t, UDim2.fromOffset(BUNKA_W - 16, 16), 22)
		znak.ZIndex = 4
		local b: Bunka = { t = t, pohled = mala, okraj = okraj, znak = znak, klic = "" }
		bunky[i] = b
		okno.prst(t, function()
			if b.klic ~= "" then
				vybrany = b.klic
				prekreslit()
			end
		end)
	end
	-- Dole vlevo proc a jak, vpravo jedina akce
	local stavText = Styl.text(panel, "Status", 344, 328, 188, 56, 16, Styl.TEXT, Enum.TextXAlignment.Left)
	stavText.TextWrapped = true
	local akce = Styl.tlacitko(panel, "Action", 544, 328, 200, 56, Styl.ZELENA, 26)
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
		pocet.Text = `{#mam} / {#vsechny}`
		vypln.Size = UDim2.fromScale(math.clamp(#mam / #vsechny, 0, 1), 1)
		for _, deska in Molo.DESKY do
			local n = 0
			for _, klic in mam do
				if string.split(klic, "-")[1] == deska.id then
					n += 1
				end
			end
			local z = zalozky[deska.id]
			z.napis.Text = `{deska.jmeno} {n}/9`
			z.t.BackgroundColor3 = if deska.id == stranka then Styl.ZALOZKA else Styl.KARTA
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
			b.t.BackgroundColor3 = if moje then Styl.KARTA else Styl.VNITREK
			b.pohled.ImageColor3 = if moje then Styl.BILA elseif klic == cil then CIL else TMAVA
			b.okraj.Color = if klic == vybrany then Styl.VYBER else Styl.OKRAJ
			b.znak.Visible = not moje or klic == vzor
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
		akce.napis.Text = if vybrany == vzor then Texty.PLACHTY_VLAJE
			elseif moje then Texty.PLACHTY_VYBER
			elseif vybrany == cil then Texty.PLACHTY_CIL_ZRUSIT
			else Texty.PLACHTY_CIL
		Styl.zapnout(akce, vybrany ~= vzor, if vybrany == cil and not moje then Styl.MODRA else Styl.ZELENA)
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
