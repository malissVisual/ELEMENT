--!strict
-- Zive scenky na kartach Captain's Board (24. 12.): co ukol chce, predvede hracuv vlastni mazlicek.
-- Jeviste v radku ukolu je 150 x 68, kamera proto stoji blizko a vsechno je v jedne rade (X zhruba -5 az 5).
-- Kamera je na strane -Z (viz Scenka), kladne X je na obrazovce VLEVO: mazlicek stoji vlevo, rekvizita vpravo.
-- Otoceni s kladnym uhlem kouka doprava, se zapornym doleva.
-- Kresli jen Controllers/Ukoly, a jen kdyz je okno otevrene.
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Zivly = require(script.Parent.Zivly)

local ScenyUkolu = {}

export type Tvor = { druh: string, faze: number }
export type Hybat = (t: number, hotovo: boolean) -> () -- hotovo = odmena ceka, mazlicek jasa
type Jeviste = { ram: GuiObject, pohled: ViewportFrame, druhy: Tvor }
type Hra = (t: number) -> (CFrame, Pohyb.Poza) -- kde je hlavni mazlicek a co dela

local hex = Color3.fromHex
local kvadr = Scenka.kvadr
local VLEVO = 2.1 -- kde mazlicek stoji

local function kde(x: number, y: number, uhel: number): CFrame
	return CFrame.new(x, y, 0) * CFrame.Angles(0, uhel, 0)
end

local function oblouk(u: number): number
	return math.sin(math.clamp(u, 0, 1) * math.pi)
end

-- Kamen, do ktereho se busi: pri uderu se otrese a zmensi, na konci se objevi novy
local function kamen(j: Jeviste, x: number): (c: number) -> ()
	local dily = {
		{ p = kvadr(j.pohled, "Rock", x, 0.8, 0.2, 2, 1.6, 1.7, hex("8F99AE")), y = 0.8 },
		{ p = kvadr(j.pohled, "Rock", x + 0.9, 0.45, -0.5, 1, 0.9, 1, hex("A5AEC0")), y = 0.45 },
		{ p = kvadr(j.pohled, "Moss", x - 0.3, 1.65, 0.2, 1.2, 0.25, 1.1, hex("6CC453")), y = 1.65 },
	}
	local velikosti: { Vector3 } = {}
	for i, d in dily do
		velikosti[i] = d.p.Size
	end
	return function(c: number)
		-- Tri udery po 0,9 s, potom kamen znovu vyroste
		local uderu = math.clamp(math.floor(c / 0.9 + 0.5), 0, 3)
		local m = if c < 3.1 then 1 - uderu * 0.3 else math.clamp((c - 3.1) / 0.5, 0.1, 1)
		local odUderu = c - (uderu - 0.5) * 0.9
		local otres = if uderu > 0 and odUderu < 0.3 then math.sin(odUderu * 60) * 0.14 * (1 - odUderu / 0.3) else 0
		for i, d in dily do
			d.p.Size = velikosti[i] * m
			d.p.CFrame = CFrame.new(d.p.Position.X, d.y * m, d.p.Position.Z) * CFrame.Angles(0, 0, otres)
		end
	end
end

local function druhyTvor(j: Jeviste): (cf: CFrame, poza: Pohyb.Poza) -> ()
	local h = Scenka.tvor(j.pohled, j.druhy.druh, j.druhy.faze, 1.9 + 0.2 * j.druhy.faze)
	return function(cf: CFrame, poza: Pohyb.Poza)
		if h then
			Scenka.hrej(h, cf, poza)
		end
	end
end

local SCENY: { [string]: (j: Jeviste) -> Hra } = {
	-- Mince padaji z nebe, mazlicek po nich skace
	coins = function(j)
		local mince: { Part } = {}
		for i = 1, 4 do
			mince[i] = kvadr(j.pohled, "Coin", 0, -9, 0, 0.9, 0.9, 0.25, if i % 2 == 0 then hex("FFDF4B") else hex("FFC23A"))
		end
		return function(t)
			for i, m in mince do
				local u = (t * 0.45 + i * 0.27) % 1
				m.CFrame = CFrame.new(1 - i * 1.25, 4 - 3.5 * u * (0.4 + 0.6 * u), 0.2) * CFrame.Angles(0, t * 4 + i, 0)
			end
			return kde(VLEVO, 0.5 * math.abs(math.sin(t * 5)), 0.35), Pohyb.nalada("radost", t)
		end
	end,
	-- Rada plodin se vlni a po jedne vyskakuje
	harvest = function(j)
		kvadr(j.pohled, "Soil", -1.9, 0.1, 0, 6, 0.3, 2.2, hex("7A4E30"))
		local plody: { { x: number, stonek: Part, plod: Part } } = {}
		for i = 1, 4 do
			local x = 1.6 - i * 1.4
			plody[i] = {
				x = x,
				stonek = kvadr(j.pohled, "Stem", x, 0.6, 0, 0.3, 0.8, 0.3, hex("4FA84E")),
				plod = kvadr(j.pohled, "Fruit", x, 1.3, 0, 0.9, 0.9, 0.9, if i % 2 == 0 then hex("FFB03A") else hex("EA5460")),
			}
		end
		return function(t)
			for i, p in plody do
				local c = (t - i * 0.5) % 3.4
				local skok = if c < 0.6 then oblouk(c / 0.6) * 1.5 else 0
				local naklon = math.sin(t * 2 + i) * 0.1
				p.stonek.CFrame = CFrame.new(p.x, 0.6, 0) * CFrame.Angles(0, 0, naklon)
				p.plod.CFrame = CFrame.new(p.x, 1.3 + skok, 0) * CFrame.Angles(0, skok * 2, naklon)
			end
			return kde(VLEVO + 0.6, 0, 0.5), Pohyb.nalada("hraje", t)
		end
	end,
	-- Bobule prileti obloukem primo do pusy
	feed = function(j)
		local bobule = kvadr(j.pohled, "Berry", 0, 0, 0, 0.8, 0.8, 0.8, hex("EA5460"))
		local list = kvadr(j.pohled, "Leaf", 0, 0, 0, 0.5, 0.2, 0.5, hex("4FA84E"))
		return function(t)
			local c = t % 2.6
			local u = math.clamp(c / 0.9, 0, 1)
			local x, y = -4.6 + (VLEVO + 3.8) * u, 0.8 + 0.5 * u + 2 * oblouk(u)
			local misto = if u < 1 then CFrame.new(x, y, -0.6) * CFrame.Angles(0, t * 3, 0) else CFrame.new(0, -9, 0)
			bobule.CFrame = misto
			list.CFrame = misto * CFrame.new(0, 0.5, 0)
			return kde(VLEVO, 0, 0.75), Pohyb.nalada(if c < 0.9 then "ceka" elseif c < 2 then "zvyka" else "oblizne", if c < 2 then c else c - 2)
		end
	end,
	-- Tri vypady proti kameni
	clear = function(j)
		local busit = kamen(j, -1.9)
		return function(t)
			local c = t % 4
			busit(c)
			local uder = if c < 2.7 then oblouk((c % 0.9) / 0.9) else 0
			return kde(VLEVO - 2.2 * uder, 0.7 * uder, 0.9), Pohyb.nalada(if c < 2.7 then "hraje" else "radost", t)
		end
	end,
	-- Vejce se klepe a mazlicek ho netrpelive hlida
	hatch = function(j)
		kvadr(j.pohled, "Nest", -1.8, 0.25, 0, 2.6, 0.5, 2.2, hex("9A6B3E"))
		local vejce = Scenka.vejce(j.pohled, j.druhy.druh, 2.4)
		return function(t)
			local naklon, skok = Scenka.kyvani(t, 1.9)
			if vejce then
				vejce:PivotTo(CFrame.new(-1.8, 0.45 + skok * 0.7, 0) * CFrame.Angles(0, 0, naklon))
			end
			return kde(VLEVO, 0, 0.7), Pohyb.nalada(if t % 5 < 3 then "zvedavy" else "ceka", t)
		end
	end,
	-- Mazlicek plave ke skale s hnizdem
	nest = function(j)
		kvadr(j.pohled, "Rock", -2.6, 0.4, 0.4, 3, 1.5, 2.6, hex("8F99AE"))
		kvadr(j.pohled, "Nest", -2.6, 1.3, 0.2, 2, 0.4, 1.8, hex("9A6B3E"))
		local vejce = Scenka.vejce(j.pohled, j.druhy.druh, 1.7)
		local vlny: { Part } = {}
		for i = 1, 5 do
			vlny[i] = kvadr(j.pohled, "Wave", 0, 0, 0, 1.6, 0.12, 0.4, hex("CFF6FF"))
		end
		return function(t)
			for i, v in vlny do
				v.CFrame = CFrame.new(6 - (t * 0.8 + i * 2.6) % 12, 0.06, -1.6 + i % 2 * 0.8)
			end
			if vejce then
				vejce:PivotTo(CFrame.new(-2.6, 1.45, 0.2) * CFrame.Angles(0, 0, 0.06 * math.sin(t * 3)))
			end
			local u = 0.5 - 0.5 * math.cos(t * 0.9)
			return kde(3.6 - 2.6 * u, -0.5 + 0.15 * math.sin(t * 3), 0.9), Pohyb.nalada("hraje", t)
		end
	end,
	-- Na souperi se stridaji ve rvani
	win = function(j)
		local souper = druhyTvor(j)
		return function(t)
			local c = t % 3.6
			local mujVypad = if c < 0.8 then oblouk(c / 0.8) else 0
			local jehoVypad = if c > 1.8 and c < 2.6 then oblouk((c - 1.8) / 0.8) else 0
			souper(kde(-VLEVO + jehoVypad, 0.3 * jehoVypad, -0.95), Pohyb.nalada(if jehoVypad > 0 then "rev" elseif c > 0.4 and c < 1.2 then "bolest" else "klid", if jehoVypad > 0 then c - 1.8 elseif c > 0.4 and c < 1.2 then c - 0.4 else t))
			return kde(VLEVO - mujVypad, 0.3 * mujVypad, 0.95),
				Pohyb.nalada(if mujVypad > 0 then "rev" elseif c > 2.2 and c < 3 then "bolest" else "klid", if mujVypad > 0 then c elseif c > 2.2 and c < 3 then c - 2.2 else t)
		end
	end,
	-- Dva mazlicci a srdicka
	breed = function(j)
		local druhy = druhyTvor(j)
		local srdce: { Frame } = {}
		for i = 1, 3 do
			local f = Obrazky.ikona(j.ram, "Krizeni", UDim2.new(), 24)
			f.ZIndex = 3
			srdce[i] = f
		end
		return function(t)
			for i, f in srdce do
				local u = (t * 0.4 + i / 3) % 1
				local m = 4 + 22 * oblouk(u)
				f.Position = UDim2.fromScale(0.5 + 0.05 * math.sin(t * 2 + i * 2), 0.62 - 0.5 * u)
				f.Size = UDim2.fromOffset(m, m)
			end
			local bliz = 0.25 * math.sin(t * 1.6)
			druhy(kde(-1.5 + bliz, 0, -0.75), Pohyb.nalada("radost", t + 0.4))
			return kde(1.5 - bliz, 0, 0.75), Pohyb.nalada("radost", t)
		end
	end,
	-- Navsteva: u cizi chaloupky mava kamarad
	visit = function(j)
		kvadr(j.pohled, "Wall", -3.2, 0.9, 1.6, 2.6, 1.8, 2, hex("FFE9C2"))
		kvadr(j.pohled, "Roof", -3.2, 2, 1.6, 3.2, 0.5, 2.6, hex("EA5460"))
		kvadr(j.pohled, "Roof", -3.2, 2.45, 1.6, 2, 0.45, 2, hex("D9444F"))
		kvadr(j.pohled, "Door", -3.2, 0.65, 0.55, 0.8, 1.2, 0.15, hex("7A4326"))
		local hostitel = druhyTvor(j)
		return function(t)
			local c = t % 6
			local u = math.clamp(c / 1.8, 0, 1)
			hostitel(kde(-1.2, 0, -0.35), Pohyb.nalada("mava", t))
			return kde(6 - 3.6 * u, if u < 1 then 0.3 * math.abs(math.sin(t * 9)) else 0, if u < 1 then 1.2 else 0.5), Pohyb.nalada(if u < 1 then "klid" else "mava", t)
		end
	end,
	-- Na jeden kamen jsou dva
	help = function(j)
		local busit = kamen(j, 0)
		local pomocnik = druhyTvor(j)
		return function(t)
			local c = t % 4
			busit(c)
			local uder = if c < 2.7 then oblouk((c % 0.9) / 0.9) else 0
			local poza = if c < 2.7 then "hraje" else "radost"
			pomocnik(kde(-3 + 1.2 * uder, 0.6 * uder, -0.9), Pohyb.nalada(poza, t + 0.3))
			return kde(3 - 1.2 * uder, 0.6 * uder, 0.9), Pohyb.nalada(poza, t)
		end
	end,
	-- Skace po plosinach k vejci
	hunt = function(j)
		local X = { 4, 1.6, -0.8 }
		for i, x in X do
			kvadr(j.pohled, "Pad", x, 0.1 + i * 0.12, 0, 1.7, 0.4, 1.7, if i % 2 == 0 then hex("FFC23A") else hex("F98928"))
		end
		kvadr(j.pohled, "Pad", -3.5, 0.6, 0, 2.2, 0.4, 2, hex("9F4F2A"))
		local vejce = Scenka.vejce(j.pohled, j.druhy.druh, 1.7)
		return function(t)
			if vejce then
				vejce:PivotTo(CFrame.new(-3.5, 0.8 + 0.15 * math.abs(math.sin(t * 3)), 0) * CFrame.Angles(0, t, 0))
			end
			local c = t % 3.6
			local krok = math.clamp(math.floor(c / 0.9), 0, 2)
			local u = math.clamp((c - krok * 0.9) / 0.5, 0, 1)
			local od, kam = X[math.max(krok, 1)], X[krok + 1]
			local dole = 0.3 + 0.12 * (krok + 1)
			if krok == 0 then
				od = 6.4
			end
			return kde(od + (kam - od) * u, dole + 0.7 * oblouk(u), if c > 2.8 then 0.5 else 1.1), Pohyb.nalada(if u < 1 then "leti" else "radost", t)
		end
	end,
}

local MORE: { [string]: boolean } = { nest = true, hunt = true }
-- Pozadi podle ukolu, ostatni maji oblohu
local ZIVLY: { [string]: string } = { win = "Ohen", harvest = "Zeme", feed = "Zeme", clear = "Zeme", help = "Zeme" }

-- Postavi scenku ukolu do ramu (stary obsah jeviste zahodi) a vrati funkci, ktera ji rozhybe
function ScenyUkolu.postavit(ram: GuiObject, ukol: string, hrdina: Tvor, druhy: Tvor): Hybat
	for _, prvek in ram:GetChildren() do
		if prvek:IsA("ViewportFrame") or prvek.Name == "Art" then
			prvek:Destroy()
		end
	end
	local pohled, kamera = Scenka.pohled(ram, 22)
	local stred = Vector3.new(0, 1.6, 0)
	kamera.CFrame = CFrame.lookAt(stred + Vector3.new(0, 0.2, -1).Unit * (2.25 / math.tan(math.rad(11))), stred)
	Zivly.jeviste(ram, ZIVLY[ukol] or "Vzduch", 10)
	kvadr(pohled, "Ground", 0, -0.5, 4, 34, 1, 14, if MORE[ukol] then hex("3FA9E0") elseif ukol == "win" then hex("E2C27E") else hex("6CC453"))
	for i = -2, 2 do
		if not MORE[ukol] and i ~= 0 then
			kvadr(pohled, "Bush", i * 3.4, 0.5, 6.5, 2.4, 1.2 + i % 2 * 0.7, 1.6, if ukol == "win" then hex("A5AEC0") else hex("4C9E3C"))
		end
	end
	local hra = (SCENY[ukol] or SCENY.coins)({ ram = ram, pohled = pohled, druhy = druhy })
	-- Na plosinach stoji vys a jeste skace: velky mazlicek by mel hlavu za hornim okrajem
	local vyska = 1.9 + 0.25 * hrdina.faze
	local herec = Scenka.tvor(pohled, hrdina.druh, hrdina.faze, if ukol == "hunt" then math.min(vyska, 2.2) else vyska)
	return function(t: number, hotovo: boolean)
		local misto, poza = hra(t)
		if herec then
			if hotovo then
				-- Splneno: necha prace a jasa smerem k hraci
				misto = CFrame.new(misto.Position.X, math.max(misto.Position.Y, 0) + 0.45 * math.abs(math.sin(t * 6)), 0) * CFrame.Angles(0, 0.2 * math.sin(t * 3), 0)
				poza = Pohyb.nalada("radost", t)
			end
			Scenka.hrej(herec, misto, poza)
		end
	end
end

return ScenyUkolu
