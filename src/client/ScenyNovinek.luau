--!strict
-- Zive scenky okna What's new: kazda novinka ma podle sve ikony (shared/Novinky) malou ukazku. Na jevisti
-- je vzdy jen jedna, pri zmene se stara zahodi. Okno vola hybat(t) jen otevrene.
-- Kamera je na strane -Z (viz Scenka), kladne X je na obrazovce VLEVO.
local Biom = require(script.Parent.Biom)
local Lodka = require(script.Parent.Lodka)
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)

local ScenyNovinek = {}

type Hybat = (t: number) -> () -- t = sekundy od zacatku scenky
type Jeviste = { ram: GuiObject, pohled: ViewportFrame, kamera: Camera }

local hex = Color3.fromHex
local kvadr = Scenka.kvadr

local function kameraNa(j: Jeviste, y: number, pulVysky: number)
	local stred = Vector3.new(0, y, 0)
	j.kamera.CFrame = CFrame.lookAt(stred + Vector3.new(0, 0.2, -1).Unit * (pulVysky / math.tan(math.rad(j.kamera.FieldOfView / 2))), stred)
end

local function krajina(j: Jeviste, zivly: { string }): Hybat
	local b = Biom.postavit(j.pohled, zivly)
	Scenka.prechod(j.ram, b.nahore, b.dole)
	return b.hybat
end

local function tvor(j: Jeviste, id: string, faze: number, vyska: number): (kde: CFrame, poza: Pohyb.Poza) -> ()
	local h = Scenka.tvor(j.pohled, id, faze, vyska)
	return function(kde: CFrame, poza: Pohyb.Poza)
		if h then
			Scenka.hrej(h, kde, poza)
		end
	end
end

local function natoceny(x: number, y: number, z: number, uhel: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, uhel, 0)
end

local SCENY: { [string]: (j: Jeviste) -> Hybat } = {
	-- Vejce se kyve cim dal vic a vyskoci z nej mazlicek
	vejce = function(j)
		kameraNa(j, 1.7, 3)
		local zem = krajina(j, { "Zeme", "Voda" })
		local vejce = Scenka.vejce(j.pohled, "led", 3)
		local mlade = tvor(j, "led", 1, 2.7)
		return function(t: number)
			zem(t)
			local c = t % 6
			local sila = math.clamp(c / 2.6, 0, 1)
			if vejce then
				vejce:PivotTo(CFrame.new(0, if c < 2.6 then math.abs(math.sin(c * 9)) * 0.35 * sila else -40, 0) * CFrame.Angles(0, 0, math.sin(c * 26) * 0.16 * sila))
			end
			local u = c - 2.6
			mlade(CFrame.new(0, if u < 0 then -40 elseif u < 0.6 then math.sin(u / 0.6 * math.pi) * 1.2 else 0, 0), Pohyb.nalada(if u < 2 then "radost" else "mava", math.max(u, 0)))
		end
	end,
	-- Dva mazlicci se k sobe naklaneji a stoupaji srdicka
	laska = function(j)
		kameraNa(j, 1.8, 3.2)
		local zem = krajina(j, { "Ohen", "Voda" })
		local a, b = tvor(j, "ohnivy", 2, 2.4), tvor(j, "vodni", 2, 2.4)
		local srdce: { Frame } = {}
		for i = 1, 4 do
			local f = Obrazky.ikona(j.ram, "Krizeni", UDim2.new(), 34)
			f.ZIndex = 3
			srdce[i] = f
		end
		return function(t: number)
			zem(t)
			local bliz = 0.25 * math.sin(t * 1.6)
			a(natoceny(1.6 - bliz, 0, 0, 0.75), Pohyb.nalada("radost", t))
			b(natoceny(-1.6 + bliz, 0, 0, -0.75), Pohyb.nalada("radost", t + 0.4))
			for i, f in srdce do
				local u = (t * 0.35 + i * 0.25) % 1
				f.Position = UDim2.fromScale(0.5 + 0.07 * math.sin(t * 2 + i * 2), 0.5 - u * 0.42)
				f.Size = UDim2.fromOffset(36 * math.sin(u * math.pi) + 2, 36 * math.sin(u * math.pi) + 2)
			end
		end
	end,
	-- Plachetnice s vlajkou
	more = function(j)
		Scenka.prechod(j.ram, Lodka.NAHORE, Lodka.DOLE)
		local lod = Lodka.postavit(j.pohled, j.kamera, "blesk")
		lod.vlajka("slunce-vlna-hvezda")
		return lod.hybat
	end,
	-- Parta mazlicku si hraje
	parta = function(j)
		kameraNa(j, 1.8, 3.2)
		local zem = krajina(j, { "Zeme" })
		local a, b, c = tvor(j, "priroda", 3, 2.9), tvor(j, "ohnivy", 1, 1.6), tvor(j, "vzdusny", 2, 2)
		return function(t: number)
			zem(t)
			local poza, skok, otoceni = Pohyb.predstaveni(t)
			a(CFrame.new(0.2, skok * 3, 1.2) * CFrame.Angles(0, otoceni, 0), poza)
			b(natoceny(2, 0.3 * math.abs(math.sin(t * 5)), -0.8, 0.3), Pohyb.nalada("hraje", t))
			c(natoceny(-2, 0, -0.5, -0.35), Pohyb.nalada(if t % 7 < 3.5 then "sedi" else "mava", t))
		end
	end,
	-- Domecek se sklada z kostek
	stavba = function(j)
		kameraNa(j, 2, 3.4)
		local zem = krajina(j, { "Zeme", "Vzduch" })
		local dilky: { { p: Part, y: number } } = {}
		local function dilek(x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3)
			table.insert(dilky, { p = kvadr(j.pohled, "Block", x, y, z, sx, sy, sz, barva), y = y })
		end
		dilek(0.9, 0.2, 1, 3.6, 0.4, 3, hex("B98A5A"))
		dilek(0.9, 1.2, 1, 3, 1.6, 2.4, hex("FFE9C2"))
		dilek(1.5, 0.9, -0.3, 0.8, 1.2, 0.25, hex("7A4326"))
		dilek(0.2, 1.3, -0.3, 0.7, 0.7, 0.25, hex("7AD4FF"))
		dilek(0.9, 2.3, 1, 3.8, 0.6, 3.2, hex("EA5460"))
		dilek(0.9, 2.9, 1, 2.6, 0.6, 2.4, hex("D9444F"))
		dilek(0.1, 3.5, 1.2, 0.6, 0.9, 0.6, hex("8FA6BA"))
		local dilen = tvor(j, "zemni", 2, 2)
		return function(t: number)
			zem(t)
			local c = t % 7
			for i, d in dilky do
				local u = math.clamp((c - i * 0.35) / 0.32, 0, 1)
				local x, z = d.p.Position.X, d.p.Position.Z
				d.p.CFrame = CFrame.new(x, d.y + (1 - u * u) * 7 + (if c > 6.6 then (c - 6.6) * 20 else 0), z)
			end
			dilen(natoceny(-2, 0, -0.4, -0.4), Pohyb.nalada(if c > 3.2 then "radost" else "ceka", t))
		end
	end,
	-- Zahon roste a mazlicek ochutnava
	farma = function(j)
		kameraNa(j, 1.7, 3.1)
		local zem = krajina(j, { "Zeme", "Zeme" })
		kvadr(j.pohled, "Soil", 1.1, 0.12, 0, 3.6, 0.3, 2.8, hex("7A4E30"))
		local rostliny: { { stonek: Part, plod: Part, x: number, z: number } } = {}
		for i = 0, 5 do
			local x, z = 2.2 - i % 3 * 1.1, -0.7 + i // 3 * 1.4
			rostliny[i + 1] = {
				stonek = kvadr(j.pohled, "Stem", x, 0.5, z, 0.3, 0.6, 0.3, hex("4FA84E")),
				plod = kvadr(j.pohled, "Fruit", x, 1, z, 0.6, 0.6, 0.6, if i % 2 == 0 then hex("EA5460") else hex("FFB03A")),
				x = x, z = z,
			}
		end
		local jedlik = tvor(j, "priroda", 2, 2.4)
		return function(t: number)
			zem(t)
			local c = t % 5
			for i, r in rostliny do
				local u = math.clamp((c - i * 0.18) / 1.6, 0.02, 1)
				if c > 4.4 then
					u = math.max(0.02, 1 - (c - 4.4) / 0.4)
				end
				r.stonek.Size = Vector3.new(0.3, 0.9 * u, 0.3)
				r.stonek.CFrame = CFrame.new(r.x, 0.27 + 0.45 * u, r.z)
				local v = 0.08 + 0.55 * u
				r.plod.Size = Vector3.new(v, v, v)
				r.plod.CFrame = CFrame.new(r.x, 0.27 + 0.9 * u + v / 2, r.z) * CFrame.Angles(0, t + i, 0)
			end
			jedlik(natoceny(-1.9, 0, -0.2, -0.7), Pohyb.nalada(if c > 3 then "zvyka" else "ceka", t))
		end
	end,
	-- Souboj: stridave vypady
	souboj = function(j)
		kameraNa(j, 1.8, 3.3)
		local zem = krajina(j, { "Ohen" })
		local a, b = tvor(j, "lava", 3, 2.7), tvor(j, "blesk", 3, 2.7)
		return function(t: number)
			zem(t)
			local c = t % 4
			local vypadA = if c < 0.8 then math.sin(c / 0.8 * math.pi) else 0
			local vypadB = if c > 2 and c < 2.8 then math.sin((c - 2) / 0.8 * math.pi) else 0
			a(natoceny(1.9 - 0.9 * vypadA, 0.3 * vypadA, 0, 0.95), Pohyb.nalada(if c < 0.8 then "rev" elseif c > 2.4 and c < 3.2 then "bolest" else "klid", if c < 0.8 then c elseif c > 2.4 then c - 2.4 else t))
			b(natoceny(-1.9 + 0.9 * vypadB, 0.3 * vypadB, 0, -0.95), Pohyb.nalada(if c > 2 and c < 2.8 then "rev" elseif c > 0.4 and c < 1.2 then "bolest" else "klid", if c > 2 then c - 2 elseif c > 0.4 then c - 0.4 else t))
		end
	end,
	-- Vecer s hvezdami a lucernou
	vecer = function(j)
		kameraNa(j, 2, 3.3)
		Scenka.prechod(j.ram, hex("2A2660"), hex("F08A5A"))
		kvadr(j.pohled, "Ground", 0, -0.5, 2.5, 16, 1, 14, hex("4E8A5C"))
		kvadr(j.pohled, "Hill", 3.6, 0.6, 7, 5, 1.6, 2, hex("3B6E58"))
		local hvezdy: { Part } = {}
		for i = 1, 10 do
			local h = kvadr(j.pohled, "Star", 4.6 - i * 0.92, 3.4 + (i * 1.7) % 2.4, 9, 0.16, 0.16, 0.1, hex("FFF6C9"))
			h.FrontSurface = Enum.SurfaceType.Smooth
			hvezdy[i] = h
		end
		local slunce = kvadr(j.pohled, "Sun", -2.4, 1.2, 9.5, 2, 2, 0.4, hex("FFC75A"))
		kvadr(j.pohled, "Post", 2, 1.1, 0.6, 0.3, 2.2, 0.3, hex("7A4326"))
		local svetlo = kvadr(j.pohled, "Lantern", 2, 2.5, 0.6, 0.8, 0.8, 0.8, hex("FFD85A"))
		kvadr(j.pohled, "Roof", 2, 3, 0.6, 1.1, 0.25, 1.1, hex("7A4326"))
		local ospalec = tvor(j, "vodni", 2, 2.5)
		return function(t: number)
			slunce.CFrame = CFrame.new(-2.4, 1.6 - 0.5 * ((t * 0.1) % 1), 9.5)
			svetlo.Color = hex("FFB03A"):Lerp(hex("FFF0A0"), 0.5 + 0.5 * math.sin(t * 5) * math.sin(t * 2.3))
			for i, h in hvezdy do
				local v = 0.1 + 0.1 * math.abs(math.sin(t * 1.4 + i))
				h.Size = Vector3.new(v, v, 0.1)
			end
			local c = t % 8
			ospalec(natoceny(-0.8, 0, 0, 0.2), Pohyb.nalada(if c < 4 then "sedi" elseif c < 5.3 then "ziva" else "spi", if c < 4 then t elseif c < 5.3 then c - 4 else t))
		end
	end,
	-- Truhla se otevira
	poklad = function(j)
		kameraNa(j, 1.6, 3)
		local zem = krajina(j, { "Voda" })
		local drevo, zlato = hex("9A5B34"), hex("FFC93A")
		kvadr(j.pohled, "Chest", 1.1, 0.6, 0.4, 2.4, 1.2, 1.6, drevo)
		kvadr(j.pohled, "Band", 1.1, 0.6, -0.42, 0.4, 1.2, 0.1, zlato)
		local poklad = kvadr(j.pohled, "Gold", 1.1, 1.2, 0.4, 2, 0.4, 1.2, zlato)
		local viko = kvadr(j.pohled, "Lid", 1.1, 1.5, 0.4, 2.5, 0.6, 1.7, hex("B56B3C"))
		local mince: { Frame } = {}
		for i = 1, 4 do
			local f = Obrazky.ikona(j.ram, if i == 4 then "Gemy" else "Zlato", UDim2.new(), 30)
			f.ZIndex = 3
			mince[i] = f
		end
		local hledac = tvor(j, "pisek", 2, 2.3)
		return function(t: number)
			zem(t)
			local c = t % 5
			local u = if c < 1 then 0 elseif c < 4.5 then Scenka.pruzne((c - 1) / 0.4) else 1 - (c - 4.5) / 0.5
			viko.CFrame = CFrame.new(1.1, 1.2, 1.25) * CFrame.Angles(1.5 * u, 0, 0) * CFrame.new(0, 0.3, -0.85)
			poklad.CFrame = CFrame.new(1.1, 1 + 0.35 * u, 0.4)
			for i, f in mince do
				local let = (c - 1.2 - i * 0.12) / 1.3
				f.Visible = let > 0 and let < 1
				f.Position = UDim2.fromScale(0.34 + (i - 2.5) * 0.13 * let, 0.55 - 0.42 * math.sin(math.clamp(let, 0, 1) * math.pi))
			end
			hledac(natoceny(-1.8, 0, 0, -0.7), Pohyb.nalada(if c > 1 then "radost" else "zvedavy", t))
		end
	end,
}

local PODLE_IKONY: { [string]: string } = {
	Hnizdo = "vejce", Hrad = "vejce", Krizeni = "laska", Pristav = "more", Plachty = "more",
	Build = "stavba", Zeme = "stavba", Obchod = "stavba", Most = "stavba", Farma = "farma", bobule = "farma", susenka = "farma", kukurice = "farma",
	Dojo = "souboj", Souboj = "souboj", Koruna = "souboj", Arena = "souboj", Passy = "vecer", Hvezda = "vecer", Cas = "vecer", hvezda = "vecer",
	Najit = "poklad", Zlato = "poklad", Gemy = "poklad",
}

-- Prestavi jeviste na scenku k ikone (neznama ikona = parta mazlicku). Vraci funkci, ktera ji rozhybe.
function ScenyNovinek.postavit(ram: GuiObject, ikona: string): Hybat
	for _, prvek in ram:GetChildren() do
		if prvek:IsA("ViewportFrame") or prvek.Name == "Art" then
			prvek:Destroy()
		end
	end
	local pohled, kamera = Scenka.pohled(ram, 22)
	return SCENY[PODLE_IKONY[ikona] or "parta"]({ ram = ram, pohled = pohled, kamera = kamera })
end

return ScenyNovinek
