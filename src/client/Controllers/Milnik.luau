--!strict
-- Stitek s dalsim velkym milnikem souostrovi (zadani 20. 12.: dlouhodoby postup na ocich, duvod k navratu).
-- Lezi vlevo pod prijmem za minutu a jednim radkem rika, kam hrac miri:
--   Farmland 5/8 plots        dokud neni koupenych vsech 8 parcel Farmlandu
--   Bridge to Blossom 1/3     potom useky mostu k dalsimu ostrovu
--   All islands unlocked      kdyz ma vsechny ostrovy; stitek po chvili zmizi
-- Pod textem je tenky pruh postupu. Kdyz cislo vzroste, stitek poskoci a pruh doroste.
-- Je jen na pohled (zadne tlacitko, klepnuti projde do sveta). Kde stoji a kdy je videt, urcuje Hud.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Obrazky = require(script.Parent.Parent.Obrazky)

local Milnik = {}

local rgb = Color3.fromRGB
local TMAVA = rgb(21, 36, 61)
local ZLATA = rgb(255, 200, 40)
local ZELENA = rgb(96, 224, 120)

Milnik.SIRKA = 216 -- body navrhu; nejdelsi napis ma na nejmensim telefonu (meritko 0,63) 105 px pri pismu 11 px
Milnik.VYSKA = 34
local HOTOVO_TRVA = 10 -- jak dlouho je videt "All islands unlocked" (sekundy)

export type Stav = { zony: { number }, mosty: { number }? }
export type Pomocnici = {
	text: (rodic: Instance, velikost: number, zarovnani: Enum.TextXAlignment?) -> TextLabel,
	zaoblit: (prvek: GuiObject, polomer: number) -> (),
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

-- Milnik podle stavu: etapa (1 parcely, 2 most, 3 hotovo), kolik je hotovo a z kolika, text a obrazek
local function milnik(s: Stav): (number, number, number, string, string)
	local parcel = Milnik.parcel(s.zony)
	if parcel < Zony.NA_OSTROV then
		return 1, parcel, Zony.NA_OSTROV, Texty.milnikParcely(parcel, Zony.NA_OSTROV), "Zamek"
	end
	local cil = cilovyOstrov(s)
	local ostrov = Config.OSTROVY[cil]
	if ostrov then
		local stoji, celkem = Mosty.uklizeno(s.mosty or {}, cil)
		return 2 + cil / 100, stoji, celkem, Texty.milnikMost(ostrov.jmeno, stoji, celkem), "Most"
	end
	return 3, 1, 1, Texty.MILNIK_HOTOVO, "Fajfka"
end

-- Postavi stitek do rodice (plocha HUDu). Vraci ramecek a funkci, ktera ho prepise podle stavu a rekne,
-- jestli ma co ukazat (false = vsechny ostrovy uz chvili odemcene).
function Milnik.postavit(rodic: Frame, p: Pomocnici): (Frame, (s: Stav) -> boolean)
	local ram = Instance.new("Frame")
	ram.Name = "Goal"
	ram.Size = UDim2.fromOffset(Milnik.SIRKA, Milnik.VYSKA)
	ram.BackgroundColor3 = TMAVA
	ram.BackgroundTransparency = 0.12
	ram.Active = false -- jen na pohled
	ram.Visible = false
	ram.Parent = rodic
	p.zaoblit(ram, 11)
	local mera = Instance.new("UIScale")
	mera.Parent = ram
	local obrazek = Obrazky.misto(ram, UDim2.fromOffset(18, Milnik.VYSKA / 2), 24)
	local napis = p.text(ram, 16, Enum.TextXAlignment.Left)
	napis.Name = "Text"
	napis.Position = UDim2.fromOffset(36, 1)
	napis.Size = UDim2.new(1, -40, 0, 23) -- skalovany text: na nejmensim telefonu (meritko 0,63) je radek 14 px a pismo 11 px
	Obrazky.limit(napis, 17) -- na telefonu (meritko 0,66) 11 px
	local pruh = Instance.new("Frame")
	pruh.Name = "Bar"
	pruh.Position = UDim2.fromOffset(36, 25)
	pruh.Size = UDim2.new(1, -46, 0, 4)
	pruh.BackgroundColor3 = rgb(58, 74, 104)
	pruh.BorderSizePixel = 0
	pruh.Parent = ram
	p.zaoblit(pruh, 2)
	local vypln = Instance.new("Frame")
	vypln.Name = "Fill"
	vypln.Size = UDim2.fromScale(0, 1)
	vypln.BackgroundColor3 = ZLATA
	vypln.BorderSizePixel = 0
	vypln.Parent = pruh
	p.zaoblit(vypln, 2)

	local etapaMinule: number? = nil
	local hotovoMinule = 0
	local hotovoOd: number? = nil -- kdy stitek poprve ukazal "All islands unlocked"

	return ram, function(s: Stav): boolean
		local etapa, hotovo, celkem, popis, klic = milnik(s)
		local podil = if celkem > 0 then math.clamp(hotovo / celkem, 0, 1) else 1
		napis.Text = popis
		Obrazky.nastav(obrazek, klic)
		ram:SetAttribute("Stage", math.floor(etapa))
		ram:SetAttribute("Done", hotovo)
		ram:SetAttribute("Total", celkem)
		local minule = etapaMinule
		if minule == nil then
			-- Prvni stav po vstupu do hry: jen nakreslit
			vypln.Size = UDim2.fromScale(podil, 1)
		elseif etapa > minule or (etapa == minule and hotovo > hotovoMinule) then
			-- Postup: stitek poskoci, pruh zezelena a doroste (po zmene etapy zacina zase od nuly)
			if etapa > minule then
				vypln.Size = UDim2.fromScale(0, 1)
			end
			mera.Scale = 1.18
			TweenService:Create(mera, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			vypln.BackgroundColor3 = ZELENA
			TweenService:Create(vypln, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromScale(podil, 1),
				BackgroundColor3 = ZLATA,
			}):Play()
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
