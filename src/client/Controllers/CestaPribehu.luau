--!strict
-- Cesta v hlavicce okna Battle (docs/Dungeony): rada ctverecku spojenych carou. Hotove jsou zelene, patro na rade je
-- zlute a vetsi, zbytek ceka. Posledni ctverec dungeonu ma korunu, u krale jsou v ceste strazci a potom koruny z odvet.
-- Nove vyhrany ctverec pri pristim pohledu poskoci. Nic nerozhoduje, jen kresli postup ze zpravy Stav.
-- CestaPribehu.klic je klic od strazce poskladany z dilu (zadny obrazek): karta krale, odmena a vysledek souboje.
local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)

local CestaPribehu = {}

local rgb = Color3.fromRGB
-- Barva mista: Farmland, Blossom, Frost, kral
CestaPribehu.BARVY = { rgb(96, 190, 104), rgb(240, 138, 186), rgb(112, 200, 240), rgb(245, 132, 62) }

local MALY, VELKY = 32, 42

-- stav = "hotove", "ted" nebo "ceka". Obsah je cislo patra, ikona, nebo hlava mazlicka (druh).
-- znovu = misto je dohrane a prave tenhle souper se opakuje: zeleny ctverec dostane zluty okraj.
export type Uzel = { stav: string, cislo: number?, ikona: string?, druh: string?, znovu: boolean? }

local function kruh(rodic: Instance, prumer: number, barva: Color3): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(prumer, prumer)
	f.BackgroundColor3 = barva
	f.BorderSizePixel = 0
	f.Parent = rodic
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(1, 0)
	roh.Parent = f
	return f
end

-- Klic ve ctverci o strane `velikost`. mam = false je jen sedy obrys stejneho tvaru.
function CestaPribehu.klic(rodic: GuiObject, stred: UDim2, velikost: number, barva: Color3, mam: boolean): Frame
	local f = Instance.new("Frame")
	f.Name = "Key"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = stred
	f.Size = UDim2.fromOffset(velikost, velikost)
	f.BackgroundTransparency = 1
	f.ZIndex = rodic.ZIndex
	f.Parent = rodic
	local kov = if mam then Styl.ZLATA else Styl.TLUMENA:Lerp(Styl.INK, 0.45)
	local function kus(x: number, y: number, w: number, h: number)
		local d = Instance.new("Frame")
		d.BackgroundColor3 = kov
		d.BorderSizePixel = 0
		d.Position = UDim2.fromScale(x, y)
		d.Size = UDim2.fromScale(w, h)
		d.ZIndex = f.ZIndex
		d.Parent = f
		Styl.zaoblit(d, 2)
	end
	kus(0.42, 0.42, 0.56, 0.16)
	kus(0.68, 0.5, 0.11, 0.28)
	kus(0.87, 0.5, 0.11, 0.22)
	local hlava = kruh(f, math.floor(velikost * 0.52), kov)
	hlava.Position = UDim2.fromScale(0.27, 0.5)
	hlava.ZIndex = f.ZIndex + 1
	local kamen = kruh(hlava, math.floor(velikost * 0.24), if mam then barva else Styl.INK)
	kamen.Position = UDim2.fromScale(0.5, 0.5)
	kamen.ZIndex = f.ZIndex + 2
	return f
end

local function ctverec(pruh: Frame, i: number, u: Uzel, strana: number, stred: number)
	local ted = u.stav == "ted"
	local barva = if u.stav == "hotove" then Styl.ZELENA
		elseif ted then (if u.cislo then Styl.VYBER else Styl.VYBRANA)
		else Styl.KARTA
	local f = Styl.ram(pruh, "Floor" .. i, stred, pruh.Size.Y.Offset / 2, strana, strana, barva, 8)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.ZIndex = 3
	local uprostred = UDim2.fromScale(0.5, 0.5)
	if u.druh then
		Obrazky.portretPozdeji(Obrazky.misto(f, uprostred, strana - 4), u.druh, 3)
	elseif u.ikona then
		Obrazky.ikona(f, u.ikona, uprostred, strana - 10)
	elseif u.stav == "hotove" then
		Obrazky.ikona(f, "Potvrdit", uprostred, 20)
	else
		local t = Styl.text(f, "Number", 0, 0, strana, strana, if ted then 24 else 18, if ted then nil else Styl.TLUMENA)
		t.Text = tostring(u.cislo or i)
	end
	if (ted or u.znovu) and not u.cislo then
		Styl.obtah(f, Styl.VYBER, 3) -- koruna by na zlute zanikla
	end
	return f
end

-- Vraci funkci, ktera nakresli cestu. jmeno = o ktere misto jde: podle nej si pamatuje, co uz hrac videl.
function CestaPribehu.postavit(pruh: Frame, sirka: number): (jmeno: string, uzly: { Uzel }) -> ()
	local vyska = pruh.Size.Y.Offset
	local videl: { [string]: number } = {}
	local otisk = ""

	return function(jmeno: string, uzly: { Uzel })
		local casti = { jmeno }
		for i, u in uzly do
			casti[i + 1] = `{u.stav}{u.ikona or ""}{if u.znovu then "+" else ""}`
		end
		local novy = table.concat(casti, "|")
		if novy == otisk then
			return
		end
		otisk = novy
		pruh:ClearAllChildren()

		-- Krajni ctverce lezi presne na okrajich, mezery mezi vsemi jsou stejne
		local strany: { number } = {}
		local celkem = 0
		for i, u in uzly do
			strany[i] = if u.stav == "ted" or not u.cislo then VELKY else MALY
			celkem += strany[i]
		end
		local mezera = (sirka - celkem) / math.max(#uzly - 1, 1)
		local stredy: { number } = {}
		local ramy: { Frame } = {}
		local hotovych = 0
		local x = 0
		for i, u in uzly do
			stredy[i] = x + strany[i] / 2
			ramy[i] = ctverec(pruh, i, u, strany[i], stredy[i])
			x += strany[i] + mezera
			if u.stav == "hotove" and hotovych == i - 1 then
				hotovych = i
			end
		end
		local function cara(nazev: string, kam: number, barva: Color3, vrstva: number)
			Styl.ram(pruh, nazev, stredy[1], vyska / 2 - 2, stredy[kam] - stredy[1], 4, barva).ZIndex = vrstva
		end
		cara("Line", #uzly, Styl.OKRAJ, 1)
		local dalsi = uzly[hotovych + 1]
		local kam = if dalsi and dalsi.stav == "ted" then hotovych + 1 else hotovych
		if kam > 1 then
			cara("Done", kam, Styl.ZELENA, 2)
		end

		local minule = videl[jmeno]
		videl[jmeno] = hotovych
		if minule then
			for i = minule + 1, hotovych do
				Styl.poskocit(ramy[i], 0.6, (i - minule - 1) * 0.15)
			end
		end
	end
end

return CestaPribehu
