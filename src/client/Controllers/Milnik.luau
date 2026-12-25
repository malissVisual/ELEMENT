--!strict
-- Stitek s dalsim velkym milnikem souostrovi (zadani 20. 12.: dlouhodoby postup na ocich, duvod k navratu).
-- Lezi vlevo pod prijmem za minutu a jednim radkem rika, kam hrac miri, vpravo je pocet:
--   First steps 3 / 8           nez hrac vyhraje prvni souboj (24. 12.); potom "First steps done!" a konfety
--   Farmland plots 5 / 8        dokud neni koupenych vsech 8 parcel Farmlandu
--   Bridge to Blossom 1 / 3     potom useky mostu k dalsimu ostrovu
--   All islands unlocked        kdyz ma vsechny ostrovy; stitek po chvili zmizi
-- Pod textem je tenky pruh postupu. Kdyz cislo vzroste, stitek poskoci a pruh doroste.
-- Je jen na pohled (zadne tlacitko, klepnuti projde do sveta). Kde stoji a kdy je videt, urcuje Hud.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)

local Milnik = {}

local ZELENA = Styl.ZELENA

Milnik.SIRKA = 276 -- body navrhu, stejne jako karta ukolu (client/HudRada), na jejimz miste stoji
Milnik.VYSKA = 46
local KROKY_TRVA = 6 -- jak dlouho je na ocich "First steps done!"
local HOTOVO_TRVA = 10 -- jak dlouho je videt "All islands unlocked" (sekundy)

export type Stav = {
	zony: { number },
	mosty: { number }?,
	startHotov: boolean?,
	habitaty: { any },
	zahony: { any },
	tvorove: { { level: number, xp: number } },
	arena: any,
	patro: number,
}
-- Kolik parcel Farmlandu hrac koupil
function Milnik.parcel(zony: { number }): number
	local n = 0
	for zona = 1, Zony.NA_OSTROV do
		if Zony.koupena(zony, zona) then
			n += 1
		end
	end
	return n
end

-- Ostrov, ke kteremu hrac stavi dalsi most (cislo v Config.OSTROVY; kdyz ma vsechny, 0). Ostrovy nejdou
-- popořadě: je to most, ktery hrac uz stavi, jinak nejlevnejsi (Mosty.cil), stejne jako v radach Hud.
local function cilovyOstrov(s: Stav): number
	return Mosty.cil(s.mosty or {}, s.zony) -- 0 = hrac ma vsechny ostrovy
end

-- Prvni kroky nove hry. Pocitaji se z toho, co na ostrove uz je, takze se nic noveho neuklada.
local function kroky(s: Stav): (number, number)
	local nakrmeny, junior = false, false
	for _, tvor in s.tvorove do
		nakrmeny = nakrmeny or tvor.level > 1 or tvor.xp > 0
		junior = junior or tvor.level >= Druhy.LEVEL_KRIZENI
	end
	local hotove = {
		s.startHotov ~= false, -- vejce na vezi
		#s.habitaty > 0,
		Stavenist.maFarmu(s.zahony),
		#s.tvorove > 0,
		nakrmeny,
		junior,
		s.arena ~= nil,
		s.patro > 0,
	}
	local n = 0
	for _, ano in hotove do
		n += if ano then 1 else 0
	end
	return n, #hotove
end

-- Milnik podle stavu: etapa (0 prvni kroky, 1 parcely, 2 most, 3 hotovo), kolik je hotovo a z kolika, text a obrazek
local function milnik(s: Stav): (number, number, number, string, string)
	local parcel = Milnik.parcel(s.zony)
	if s.patro == 0 and parcel < Zony.NA_OSTROV then
		local n, celkem = kroky(s)
		return 0, n, celkem, Texty.MILNIK_KROKY, "Beh"
	end
	if parcel < Zony.NA_OSTROV then
		return 1, parcel, Zony.NA_OSTROV, Texty.MILNIK_PARCELY, "Zamek"
	end
	local cil = cilovyOstrov(s)
	local ostrov = Config.OSTROVY[cil]
	if ostrov then
		local stoji, celkem = Mosty.uklizeno(s.mosty or {}, cil)
		return 2 + cil / 100, stoji, celkem, Texty.milnikMost(ostrov.jmeno), "Most"
	end
	return 3, 1, 1, Texty.MILNIK_HOTOVO, "Fajfka"
end

-- Postavi stitek do rodice (plocha HUDu). Vraci ramecek a funkci, ktera ho prepise podle stavu a rekne,
-- jestli ma co ukazat (false = vsechny ostrovy uz chvili odemcene).
function Milnik.postavit(rodic: Frame): (Frame, (s: Stav) -> boolean)
	-- 276 x 46: obrazek 30 vlevo, text a pocet v jednom radku, pod nimi pruh
	local ram = Styl.ram(rodic, "Goal", 0, 0, Milnik.SIRKA, Milnik.VYSKA, nil, Styl.ROH)
	Styl.podlozka(ram)
	ram.Active = false -- jen na pohled
	ram.Visible = false
	Styl.stin(ram)
	local mera = Instance.new("UIScale")
	mera.Parent = ram
	local obrazek = Obrazky.misto(ram, UDim2.fromOffset(25, 23), 30)
	local napis = Styl.text(ram, "Text", 48, 7, 174, 20, 16, nil, Enum.TextXAlignment.Left)
	local pocet = Styl.text(ram, "Count", 226, 7, 38, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)
	local pruh = Styl.ram(ram, "Bar", 48, 32, 216, 5, Styl.DRAHA, 2)
	local vypln = Styl.ram(pruh, "Fill", 0, 0, 0, 5, ZELENA, 2)
	vypln.Size = UDim2.fromScale(0, 1)

	local etapaMinule: number? = nil
	local hotovoMinule = 0
	local slavi = 0 -- kolik sekund jeste ma byt videt "First steps done!"
	local minuly = os.clock()
	local hotovoOd: number? = nil -- kdy stitek poprve ukazal "All islands unlocked"

	-- Stitek je opravdu na ocich (HUD pri souboji a scenach mizi)
	local function videt(): boolean
		local vrstva = ram:FindFirstAncestorWhichIsA("ScreenGui")
		return ram.Visible and rodic.Visible and vrstva ~= nil and vrstva.Enabled
	end

	-- Bez poctu ma veta celou sirku
	local function ukazatText(popis: string, kolik: string)
		napis.Text, pocet.Text = popis, kolik
		napis.Size = UDim2.fromOffset(if kolik == "" then 216 else 174, 20)
	end

	local function konfety()
		for i = 1, 12 do
			local k = Instance.new("Frame")
			k.Name = "Confetti"
			k.BorderSizePixel = 0
			k.AnchorPoint = Vector2.new(0.5, 0.5)
			k.Size = UDim2.fromOffset(9, 9)
			k.BackgroundColor3 = ({ Styl.ZLATA, ZELENA, Styl.AKCENT.Krizeni, Styl.TYRKYS })[(i - 1) % 4 + 1]
			k.Position = UDim2.fromScale(0.5, 0.5)
			k.ZIndex = 5
			k.Parent = ram
			local uhel = i / 12 * 2 * math.pi
			TweenService:Create(k, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, math.cos(uhel) * 135, 0.5, math.sin(uhel) * 58),
				Rotation = 200,
				BackgroundTransparency = 1,
			}):Play()
			task.delay(1, k.Destroy, k)
		end
	end

	return ram, function(s: Stav): boolean
		local ted = os.clock()
		local ubehlo = math.min(ted - minuly, 0.5)
		minuly = ted
		local etapa, hotovo, celkem, popis, klic = milnik(s)
		if etapaMinule == 0 and etapa > 0 and s.patro > 0 then
			slavi = KROKY_TRVA
		end
		ram:SetAttribute("Party", slavi > 0)
		if slavi > 0 then
			-- Prvni souboj je vyhrany: stitek pocka, az se HUD vrati, a teprve pak ukaze dalsi cil
			if videt() then
				if slavi == KROKY_TRVA then
					konfety()
					mera.Scale = 1.15
					TweenService:Create(mera, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
				slavi -= ubehlo
			end
			if slavi > 0 then
				ukazatText(Texty.MILNIK_KROKY_HOTOVO, "")
				Obrazky.nastav(obrazek, "Fajfka")
				vypln.Size = UDim2.fromScale(1, 1)
				etapaMinule = 0.5 -- az oslava skonci, dalsi milnik poskoci jako po kazde zmene etapy
				return true
			end
		end
		local podil = if celkem > 0 then math.clamp(hotovo / celkem, 0, 1) else 1
		ukazatText(popis, if etapa < 3 then `{hotovo} / {celkem}` else "")
		Obrazky.nastav(obrazek, klic)
		ram:SetAttribute("Stage", math.floor(etapa))
		ram:SetAttribute("Done", hotovo)
		ram:SetAttribute("Total", celkem)
		local minule = etapaMinule
		if minule == nil then
			-- Prvni stav po vstupu do hry: jen nakreslit
			vypln.Size = UDim2.fromScale(podil, 1)
		elseif etapa > minule or (etapa == minule and hotovo > hotovoMinule) then
			-- Postup: stitek poskoci a pruh doroste (po zmene etapy zacina zase od nuly)
			if etapa > minule then
				vypln.Size = UDim2.fromScale(0, 1)
			end
			mera.Scale = 1.1
			TweenService:Create(mera, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(vypln, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(podil, 1) }):Play()
			ram:SetAttribute("Bumped", (ram:GetAttribute("Bumped") or 0) + 1) -- pro kontrolu v Play
		elseif etapa ~= minule or hotovo ~= hotovoMinule then
			vypln.Size = UDim2.fromScale(podil, 1) -- zkusebni profil se vratil zpet
		end
		etapaMinule = etapa
		hotovoMinule = hotovo
		if etapa < 3 then
			hotovoOd = nil
			return true
		end
		local od = hotovoOd or os.clock()
		hotovoOd = od
		return os.clock() - od < HOTOVO_TRVA
	end
end

return Milnik
