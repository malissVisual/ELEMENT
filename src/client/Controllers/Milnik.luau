--!strict
-- Stitek s dalsim velkym milnikem souostrovi (zadani 20. 12.: dlouhodoby postup na ocich, duvod k navratu).
-- Lezi vlevo pod prijmem za minutu a jednim radkem rika, kam hrac miri:
--   First steps 3/8           nez hrac vyhraje prvni souboj (24. 12.); potom "First steps done!" a konfety
--   Farmland 5/8 plots        dokud neni koupenych vsech 8 parcel Farmlandu
--   Bridge to Blossom 1/3     potom useky mostu k dalsimu ostrovu
--   All islands unlocked      kdyz ma vsechny ostrovy; stitek po chvili zmizi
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

local ZLATA = Styl.ZLATA
local ZELENA = Styl.ZELENA

Milnik.SIRKA = 216 -- body navrhu; nejdelsi napis ma na nejmensim telefonu (meritko 0,63) 105 px pri pismu 11 px
Milnik.VYSKA = 34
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
		return 0, n, celkem, Texty.milnikKroky(n, celkem), "Beh"
	end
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
	ram.BackgroundColor3 = Styl.PANEL
	ram.BorderSizePixel = 0
	ram.Active = false -- jen na pohled
	ram.Visible = false
	ram.Parent = rodic
	p.zaoblit(ram, 10)
	Styl.vystupky(ram, Styl.MODRA, Milnik.SIRKA, 4)
	Styl.plastika(ram, Milnik.VYSKA, 4)
	Styl.obtah(ram, Styl.INK, 2)
	local mera = Instance.new("UIScale")
	mera.Parent = ram
	local obrazek = Obrazky.misto(ram, UDim2.fromOffset(18, Milnik.VYSKA / 2 - 2), 24)
	local napis = p.text(ram, 16, Enum.TextXAlignment.Left)
	napis.Name = "Text"
	napis.Position = UDim2.fromOffset(36, 1)
	napis.Size = UDim2.new(1, -40, 0, 23) -- skalovany text: na nejmensim telefonu (meritko 0,63) je radek 14 px a pismo 11 px
	Obrazky.limit(napis, 17) -- na telefonu (meritko 0,66) 11 px
	Styl.obrys(napis, 1.8)
	local pruh = Instance.new("Frame")
	pruh.Name = "Bar"
	pruh.Position = UDim2.fromOffset(36, 23)
	pruh.Size = UDim2.new(1, -46, 0, 6)
	pruh.BackgroundColor3 = Styl.INK
	pruh.BorderSizePixel = 0
	pruh.Parent = ram
	p.zaoblit(pruh, 3)
	local vypln = Instance.new("Frame")
	vypln.Name = "Fill"
	vypln.Size = UDim2.fromScale(0, 1)
	vypln.BackgroundColor3 = ZLATA
	vypln.BorderSizePixel = 0
	vypln.Parent = pruh
	p.zaoblit(vypln, 3)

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

	local function konfety()
		for i = 1, 12 do
			local k = Instance.new("Frame")
			k.Name = "Confetti"
			k.BorderSizePixel = 0
			k.AnchorPoint = Vector2.new(0.5, 0.5)
			k.Size = UDim2.fromOffset(9, 9)
			k.BackgroundColor3 = ({ ZLATA, ZELENA, Styl.AKCENT.Krizeni, Styl.TYRKYS })[(i - 1) % 4 + 1]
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
					mera.Scale = 1.3
					TweenService:Create(mera, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
				slavi -= ubehlo
			end
			if slavi > 0 then
				napis.Text = Texty.MILNIK_KROKY_HOTOVO
				Obrazky.nastav(obrazek, "Fajfka")
				vypln.Size = UDim2.fromScale(1, 1)
				vypln.BackgroundColor3 = ZELENA
				etapaMinule = 0.5 -- az oslava skonci, dalsi milnik poskoci jako po kazde zmene etapy
				return true
			end
		end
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
