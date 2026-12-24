--!strict
-- Male pixelove znacky a staticke portrety ze stejnych dilu jako na ostrove.
local Shared = game:GetService("ReplicatedStorage").Shared
local StudsPets = require(Shared.StudsPets)
local Pohyb = require(script.Parent.PohybMazlicka)
local Druhy = require(Shared.Druhy)
local Studs = require(Shared.Studs)
local Vajicko = require(Shared.Vajicko)

local Obrazky = {}
local barvy: {[string]: Color3} = {
	["#"] = Color3.fromHex("142039"), w = Color3.fromHex("FFF9DF"), s = Color3.fromHex("99B6D7"),
	k = Color3.fromHex("435783"), c = Color3.fromHex("7AF4FF"), b = Color3.fromHex("359AFF"),
	r = Color3.fromHex("FF5961"), p = Color3.fromHex("B52956"), y = Color3.fromHex("FFDF4B"),
	o = Color3.fromHex("F98928"), a = Color3.fromHex("9F4F2A"), l = Color3.fromHex("B4F455"),
	g = Color3.fromHex("45BF64"), d = Color3.fromHex("167754"),
	u = Color3.fromHex("B078FF"), v = Color3.fromHex("7A4AD0"), n = Color3.fromHex("3A475E"),
}
-- Mrizka 12 x 12. Tecka je pruhledna, lomitko zacina dalsi radek.
local vzory: {[string]: string} = {
	Build = "...####/..#wwww##/.#wwsswww#/..##kkssss#/...#y#sss##/..#yo##k#ss#/..#oa#..#ss#/.#yo#....##/#yoa#/#oa#/#aa#/.##",
	Obchod = "..########/.#rrwwrrww#/.#rrwwrrww#/#rrrwwrrwww#/#rrrwwrrwww#/#pppssppsss#/.#yaaaayya#/.#y#bb#ya#/.#y#bb#ya#/.#y####yy#/.#ooooooo#/.#########",
	Farma = ".......####/.####.#llg#/.#llg#llgg#/.#glgggg##/..###dg#/#....#g#..#/.##..#g#.##/...##aa##/.##ooaooa##/#oaoaaaaooa#/#aaaaaaaaaa#/..########",
	Sbirka = "...##..##/..#ww##ww#/..#ww##ww#/.#.ss##ss.#/#ww##..##ww#/#ww#.##.#ww#/.ss#wwww#ss#/.##wwwwww##/.#wwwwwwww#/.#wwwsswww#/..#ss##ss#/...##..##",
	Souboj = ".........###/........#ww#/.......#wcs#/......#wcs#/..##.#wcs#/..#y#wcs#/...#yss#/....#yy#/...#a#yy#/..#a#.##/.#y#/.##",
	Passy = "....####/...#wyyw#/...#yyyy#/###yyyyyy###/#wyyywyyyyy#/.#ywwwyyyy#/..#yyyyyo#/..#yyyyyo#/.#yyyoooyo#/.#yoo##oyo#/.#o##..##o#/..#......#",
	Krizeni = "/..###..###/.#rrr##rrr#/#rwwrrrrrrr#/#rwrrrrrrrp#/#rrrrrrrrrp#/.#rrrrrrrp#/..#rrrrrp#/...#rrrp#/....#rp#/.....##",
	-- Stavby a most (20. 12.): brana se zkrizenymi meci, domek se srdcem, lavka s provazem nad vodou
	Arena = "#s#.#ss#.#s#/#ss#ssss#ss#/#ssssssssss#/#s#kkkkkk#s#/#s#wkkkkw#s#/#s#kwkkwk#s#/#s#kkwwkk#s#/#s#kkwwkk#s#/#s#kykkyk#s#/#s#akkkka#s#/#k#kkkkkk#k#/############",
	Chovna = ".....#/....#o#/...#ooo#/..#ooaoo#/.#ooaaaoo#/###########/.#wwwwwww#/.#wrrwrrw#/.#wrrrrrw#/.#wwrrrww#/.#wwwrwww#/.#########",
	Most = "/##........##/#a#......#a#/#ay#....#ya#/#a#yy..yy#a#/#a#..yy..#a#/#a########a#/#oaoaoaoaoa#/#oaoaoaoaoa#/############/.cc.bcc.bcc/bbcbbbbcbbbb",
	Hrad = ".....#rrr/.....#pp/....#b#/.#.#bcb#..#/#b##www#.#b#/#cb#wkw##bc#/#ww#wkw#www#/#skwwwwwsks#/#ssww##wwss#/#swssaassws#/#ssssaassss#/############",
	Zlato = "....####/..##wyyy##/.#wwyyyyyo#/.#wyooooyo#/#wyooyyyooo#/#yyoywwyooo#/#yyoyyyyooo#/#yyoyyyyooo#/.#yoooooyo#/.#oyyyyyoa#/..##oooa##/....####",
	Gemy = "...######/..#ccwwcc#/.#cwwccwwc#/#cwwccccwwc#/#bbbbwwbbbb#/.#bbccccbb#/.#kbccccbk#/..#kbccbk#/...#kbbk#/....#kk#/.....##",
	bobule = "......###/..###.#lg#/.#llg#lg#/..#ggdg##/.##rr#rrr#/#rwwrr#rwr#/#rwrrr#rrrp#/#rrrrpp#rrp#/#rrrppp#pp#/.#pppp#p##/..####",
	meloun = ".....##/....#rr#/...#rwr#/...#rrkr#/..#rkrrr#/.#rrrrrrr#/.#rrkrrkrr#/#rkrrrrrrrr#/#wwwwwwwwww#/.#llllllll#/..#gggggg#/...######",
	dyne = "......##/.....#gg#/....#dg#/..##oaao##/.#oyyooyyo#/#oyoyyyoyoo#/#oyoyyyoyoo#/#oyoyyooyoo#/#oooyyooyoa#/.#aooooaoa#/..##aaa##/....###",
	kukurice = "......##/.....#yy#/....#yoyy#/....#yyoy#/.##.#oyyy#/#ll##yyoy##/#lgl#oyy#lg#/.#lg#yy#lg#/..#lggg#gg#/...#dggg##/....#dd#/.....##",
	hvezda = ".....##/....#uu#/....#uu#/.####uu####/.#uuwuuuuu#/..#uwuuuv#/...#uuuuv#/...#uuuuv#/..#uuvvuuv#/..#uv##vuv#/..##....##",
	-- Vybava farmy (24. 12.): postrikovac, pytel s hlinou a klickem, strasak
	Kropeni = "..c..c..c/c..c..c..c/.c..##..c/...#ss#/..######/..#wssk#/...#ss#/...#ss#/...#ss#/..#sskk#/.#kkkkkk#/.########",
	Puda = "....##..##/...#ll##lg#/...#lgggg#/....#gg#/.....#g#/.##########/#oaaoaaaoao#/#aaoaaoaaaa#/#aoaaaaaoaa#/#aaaaoaaaaa#/.##########",
	Strasak = "....####/...#oooo#/..########/...#kyyk#/...#yyyy#/.####rr####/#yyrrrrrryy#/.###rrrr###/...#rrrr#/....#aa#/....#aa#/....####",
	Pristav = ".....#rrr/....##/....#w##/...#ww#r#/..#www#rr#/.#wwws#rrr#/.#sss#pppp#/.....#/#yyyyyyyyyy#/.#oaaaaaoo#/..#aaaaaa#/.ccbbccbbcc",
	Domu = ".....##/....#rr#..##/...#rrrr##a#/..#rrwwrr#a#/.#rrwyywrr#/#rrwyyyywrr#/.##yybbww##/..#yyssww#/..#yaawww#/..#yaowww#/..#yaawss#/..########",
	Plachty = ".#####/..#y#rr###/..#y#rrrwr##/..#y#rrwww#/..#y#rrrwr#/..#y#rrrrrr#/..#y###rrr##/..#y#..###/..#y#/..#y#/..#o#/..###",
	Hnizdo = ".....##/....#ww#/...#wwws#/..#wwwwss#/..#wwwwss#/..#wwwsss#/#.#wwssss#.#/#yo#ssss#oy#/.#yoyooyoy#/.#aaooyoaa#/..#aaaaaa#/...######",
	Zamek = "....####/...#wwww#/..#ws##ws#/..#ws..ss#/..#ss..ss#/.##########/.#wyyyyyyo#/.#yyy##yyo#/.#yyy##yyo#/.#yyyyyyyo#/.#ooooooo#/..#######",
	Cas = ".##########/.#yyyyyyyo#/..#wwwwws#/..#cyyyys#/...#cyys#/....#ys#/....#yc#/...#cyws#/..#wwyyws#/..#yyyyys#/.#yooooooo#/.##########",
	Ohen = ".....##/.....#r#/....#rr#/.#..#rrr#/.#r#rryr#./.#rrryyr#r#/#rrryywrrr#/#rryywwyrr#/#pryywwyrp#/.#pyyyyrp#/..#pooop#/...#####",
	Voda = ".....##/....#cc#/....#cc#/...#cccb#/..#cwwcbb#/..#cwccbb#/.#bwcccbbk#/.#bcccbbbk#/.#bbbbbbkk#/..#bbbbkk#/...#kkk#/....###",
	Zeme = "........###/.....###ll#/...##llllg#/..#lllllgg#/.#lllldggg#/.#llldgggg#/.#lldgggg#/..#dgggg#/.#d####/.#d#/..#",
	-- Okno My Pets (20. 12.): otevrena kniha sbirky a zamerovac "najdi mazlicka"
	Kniha = "/.####.####/#wwww#wwww#/#wssw#wkkw#/#wwww#wwww#/#wssw#wssw#/#wwww#wwww#/#wssw#wssw#/#wwww#wwww#/#bbbb#bbbb#/.####r####/.....#r#/......#",
	-- Pruh pribehu v okne Battle: fajfka vyhrane etapy a koruna krale
	Fajfka = "/..........##/.........#w#/........#ww#/.......#ww#/.##...#ww#/#w#..#ww#/#ww##ww#/.#wwww#/..#ww#/...##",
	Koruna = "//.#...##...#/#y#.#yy#.#y#/#yy##yy##yy#/#yyyyyyyyyy#/#yyoyrryoyy#/#yyyyyyyyyy#/#oooooooooo#/.##########",
	Najit = ".....##/.....##/...######/..#wwwwww#/..#w####w#/###w#rr#w###/###w#rr#w###/..#w####w#/..#wwwwww#/...######/.....##/.....##",
	Vzduch = "//....####/...#wwww#/..#wwwwww##/.#wwwwwwwww#/#wwwwwwwwww#/#wccccccccc#/.#ssssssss#/..########",
}
-- Utoky a Training Dojo (24. 12.)
vzory.Lek = "....####/....#ll#/....#lg#/#####lg#####/#llllllllll#/#lggggggggd#/#####lg#####/....#lg#/....#gd#/....####"
vzory.Stit = ".##########/#wwwwwwwwww#/#wbbbbccccw#/#wbbbbccccw#/#wbbbbccccw#/#wbbbbccccw#/#wbbbbccccw#/.#wbbbcccw#/..#wbbccw#/...#wbcw#/....#ww#/.....##"
vzory.Meteor = ".........#o#/.......#oyo#/.....##oyo#/...##ooyo#/..#aaaoyo#/.#awaaaoo#/#awaaaaao#/#aaaakaaa#/#aakaaaaa#/#aaaaakaa#/.#aaaaaa#/..######"
vzory.Kombo = "....##...##/...#w#..#w#/..#wc#.#wc#/..#wc#.#wc#/.#wc#.#wc#/.#wc#.#wc#/#wc#.#wc#/#wc#.#wc#/#c#..#c#/##...##"
vzory.Omraceni = "......#####/.....#yyy#/....#yyy#/...#yyy#/..#yyyy###/.#yyyyyyy#/.####yyy#/....#yy#/...#yy#/...#y#/..#y#/..##"
vzory.Posila = ".....##/....#oo#/...#oyyo#/..#oyyyyo#/.#oyyyyyyo#/#oooyyyyooo#/####oyyo####/...#oyyo#/...#oyyo#/...######/...#oyyo#/...######"
vzory.Dojo = "############/#rrrrrrrrrr#/.##########/..#r#..#r#/.##########/.#pppppppp#/.##########/..#r#..#r#/..#r#..#r#/..#r#..#r#/..#r#..#r#/..###..###"
vzory.Plamen = vzory.Ohen
-- Prani mazlicku (24. 12.): bota v behu a nota
vzory.Beh = "/...###/..#rrr#/..#rrrr##/s.#rrwrr###/..#rrrwrrrr#/ss#rrrrrrrr#/..#wwwwwwww#/s.#ssssssss#/..##########"
vzory.Tanec = "....########/....#uuuuuu#/....#u####u#/....#u#..#u#/....#u#..#u#/....#u#..#u#/.####u#.##u#/#uuuuu##uuu#/#uwuuu##uwu#/#uuuu#.#uuu#/.####...###"
-- Hlavni obrazovka (24. 12.): krumpac k rade o uklidu a sipka nad dlazdici, kterou rada chce otevrit
vzory.Krumpac = "..######/.#wssssk##/..####assk#/......#oask#/.....#oa#sk#/....#oa#.#k#/...#oa#..#k#/..#oa#...##/.#oa#/#oa#/#a#/.#"
vzory.Sipka = "...######/...#yyyy#/...#yyyy#/...#yyyy#/####yyyy####/#yyyyyyyyyy#/.#yyyyyyyy#/..#yyyyyy#/...#yyyy#/....#yy#/.....##"
-- Kolo pozdravu (24. 12.): mavajici ruka, hlasna trouba, postava na zemi, dve ruce pri placnuti
vzory.Mavani = "....#.#.#/c..#w#w#w#/.c.#w#w#w#/c..#w#w#w#/.#.#wwwww#c/#w##wwwww#./#ww#wwwww#c/.#wwwwwww#/..#wwwwws#/...#wwwss#/...#rrrr#/...######"
vzory.Jasot = "........##.y/......##o#/...###ooo#.y/####ooyoo#/#ww#oyyoo#yy/#ww#oyyoo#/#ww#ooooo#yy/####ooooo#/.#s###ooo#.y/.#s#..##o#/.#ss#...##.y/..##"
vzory.Sednout = "...###/..#yyy#/..#yyy#/..#yyy#/...###/..#bbb#/..#bbbb#/..#bbb#b#/..#bbb#####/..#kkkkkkk#/..#kkkkk#ww#/...########"
vzory.Petka = "..y...y...y/...y.....y/.##......##/#ww##..##cc#/#wwww##cccc#/.#wwww#cccc#/.#wwww#ccc#/..#www#ccc#/..#wws#ccb#/..#rr##.#b#/.#rrr#.#bbb#/.#####.#####"
-- Rybareni (24. 12.): ryba, ktera kouka doleva
vzory.Ryba = "/...####/..#oooo#..##/.#yyyyyy##o#/#wyyoyyyyoo#/#kyyyoyyyoo#/#yyyoyyyyoo#/.#yyyyyy##o#/..#aaaa#..##/...####"
-- Hvezda urovne, kterou dum farmy jeste nema (stejny tvar jako Passy, jen seda)
local seda = string.gsub(vzory.Passy, "[wyo]", "n")
vzory.HvezdaNe = seda
-- Koruna zlate knihy, dokud sbirka neni cela
local sedaKoruna = string.gsub(vzory.Koruna, "[yor]", "n")
vzory.KorunaNe = sedaKoruna

function Obrazky.misto(rodic: GuiObject, pozice: UDim2, velikost: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Art"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = pozice
	f.Size = UDim2.fromOffset(velikost, velikost)
	f.BackgroundTransparency = 1
	f.ZIndex = rodic.ZIndex + 1
	f.Parent = rodic
	return f
end

-- Spojime sousedni pixely do obdelniku, i pres vice radku.
function Obrazky.nastav(f: Frame, klic: string)
	if f:GetAttribute("Icon") == klic then return end
	f:ClearAllChildren()
	f:SetAttribute("Icon", klic)
	local minule: {[string]: Frame} = {}
	for y, radek in string.split(vzory[klic] or vzory.Zamek, "/") do
		local ted: {[string]: Frame} = {}
		local x = 1
		while x <= #radek do
			local znak = string.sub(radek, x, x)
			local konec = x + 1
			while string.sub(radek, konec, konec) == znak do
				konec += 1
			end
			if znak ~= "." then
				local id = `{znak}{x}-{konec}`
				local dil = minule[id]
				if dil then
					dil.Size += UDim2.fromScale(0, 1/12)
				else
					dil = Instance.new("Frame")
					dil.BorderSizePixel = 0
					dil.BackgroundColor3 = barvy[znak]
					dil.Position = UDim2.fromScale((x - 1)/12, (y - 1)/12)
					dil.Size = UDim2.fromScale((konec - x)/12, 1/12)
					dil.ZIndex = f.ZIndex
					dil.Parent = f
				end
				ted[id] = dil
			end
			x = konec
		end
		minule = ted
	end
end

function Obrazky.ikona(rodic: GuiObject, klic: string, pozice: UDim2, velikost: number): Frame
	local f = Obrazky.misto(rodic, pozice, velikost)
	Obrazky.nastav(f, klic)
	return f
end

function Obrazky.limit(t: TextLabel | TextButton, velikost: number)
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = velikost
	limit.Parent = t
end

-- Text zustava na tlacitku, vcetne zmen cen a dostupnosti.
function Obrazky.vedle(t: TextButton, klic: string, velikost: number): Frame
	local f = Obrazky.ikona(t, klic, UDim2.new(0, 7 + velikost/2, 0.5, 0), velikost)
	local napis = Instance.new("TextLabel")
	napis.Name = "Caption"
	napis.BackgroundTransparency = 1
	napis.Position = UDim2.fromOffset(velikost + 10, 4)
	napis.Size = UDim2.new(1, -velikost - 16, 1, -8)
	napis.FontFace = t.FontFace
	napis.ZIndex = t.ZIndex + 1
	Obrazky.limit(napis, t.TextSize)
	napis.Parent = t
	local function aktualizuj()
		napis.Text = t.Text
		napis.TextColor3 = t.TextColor3
	end
	t.TextTransparency = 1
	t:GetPropertyChangedSignal("Text"):Connect(aktualizuj)
	t:GetPropertyChangedSignal("TextColor3"):Connect(aktualizuj)
	aktualizuj()
	return f
end

-- Kamera je u -Z, kde maji tvorove oblicej. Do ctverce se musi vejit
-- vsech osm rohu obalky, vcetne ocasu a vysokych usi.
-- faze (jen u mazlicka): 1 mlade, 2 junior, 3 dospely. Bez udani junior.
function Obrazky.portret(f: Frame, id: string, vejce: boolean, faze: number?)
	local klic = if vejce then "egg_" .. id elseif faze and faze ~= StudsPets.JUNIOR then id .. "_" .. faze else id
	if f:GetAttribute("Icon") == klic then return end
	local druhVejce = if vejce then Druhy.najit(id) else nil
	local model: Model? = if vejce then (if druhVejce then Vajicko.postavit(druhVejce, CFrame.identity, 1) else nil)
		else StudsPets.create(id, CFrame.identity, 0.25, faze)
	if not model then
		Obrazky.nastav(f, "Zamek")
		return
	end
	if not vejce then
		local figurka = Pohyb.figurka(model)
		if figurka then
			local cislo = faze or 2
			for i = 1, #id do
				cislo += string.byte(id, i)
			end
			Pohyb.poza(figurka, CFrame.identity, Pohyb.kartickova(cislo))
		end
	end
	f:ClearAllChildren()
	f:SetAttribute("Icon", klic)
	local pohled = Instance.new("ViewportFrame")
	pohled.BackgroundTransparency = 1
	pohled.Size = UDim2.fromScale(1, 1)
	pohled.Active = false
	pohled.Ambient = Color3.fromRGB(178, 185, 204)
	pohled.LightColor = Color3.fromRGB(255, 246, 220)
	pohled.LightDirection = Vector3.new(0.45, -0.75, 0.65)
	pohled.ZIndex = f.ZIndex
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 24
	local stred, rozmery = model:GetBoundingBox()
	local smer = Vector3.new(-0.31, 0.22, -1).Unit
	local osy = CFrame.lookAt(Vector3.zero, -smer)
	local vzdalenost = 0
	local tangens = math.tan(math.rad(kamera.FieldOfView / 2))
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				local roh = osy:VectorToObjectSpace(stred:VectorToWorldSpace(rozmery * Vector3.new(x, y, z) / 2))
				vzdalenost = math.max(vzdalenost, roh.Z + math.max(math.abs(roh.X), math.abs(roh.Y)) / tangens)
			end
		end
	end
	kamera.CFrame = CFrame.lookAt(stred.Position + smer * vzdalenost, stred.Position)
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera
	model.Parent = pohled
	pohled.Parent = f
end

export type Scena = {
	ukaz: (id: string, faze: number, barva: Color3) -> (),
	tocit: (uhel: number, skok: number) -> (), -- uhel = 0.6 za sekundu od otevreni, skok = vyskok v nasobku vysky mazlicka
}

-- Mazlicek na podstavci s vystupky (jeviste okna My Pets). Vyplni cely ramecek f, pomer = jeho sirka / vyska.
-- Otaci se model, ne kamera, takze svetlo zustava zepredu. Kdo scenu vlastni, vola tocit jen pri otevrenem okne.
function Obrazky.scena(f: GuiObject, pomer: number): Scena
	local pohled = Instance.new("ViewportFrame")
	pohled.Name = "Stage3D"
	pohled.BackgroundTransparency = 1
	pohled.Size = UDim2.fromScale(1, 1)
	pohled.Active = false
	pohled.Ambient = Color3.fromRGB(178, 185, 204)
	pohled.LightColor = Color3.fromRGB(255, 246, 220)
	pohled.LightDirection = Vector3.new(0.45, -0.75, 0.65)
	pohled.ZIndex = f.ZIndex
	pohled.Parent = f
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 26
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera

	local klic = ""
	local model: Model? = nil
	local podstavec: Model? = nil
	local figurka: Pohyb.Figurka? = nil
	local vyska = 1

	local function ukaz(id: string, faze: number, barva: Color3)
		local novy = `{id}:{faze}`
		if novy == klic then
			return
		end
		klic = novy
		if model then
			model:Destroy()
			model = nil
		end
		if podstavec then
			podstavec:Destroy()
			podstavec = nil
		end
		local zvire = StudsPets.create(id, CFrame.identity, 0.25, faze)
		if not zvire then
			return
		end
		model = zvire
		figurka = Pohyb.figurka(zvire)
		-- Mazlicek se toci kolem pocatku: zajima nas nejvzdalenejsi roh, ne jen sirka
		local stred, rozmery = zvire:GetBoundingBox()
		local r = 0
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local roh = stred:PointToWorldSpace(Vector3.new(rozmery.X * x / 2, 0, rozmery.Z * z / 2))
				r = math.max(r, math.sqrt(roh.X * roh.X + roh.Z * roh.Z))
			end
		end
		vyska = stred.Position.Y + rozmery.Y / 2
		local sokl = vyska * 0.2
		local p = Instance.new("Model")
		p.Name = "Pedestal"
		local sirka, hloubka = r * 1.9, r * 1.6
		Studs.dil(p, "Top", CFrame.new(0, -sokl * 0.35, 0), Vector3.new(sirka, sokl * 0.7, hloubka), barva)
		Studs.dil(p, "Base", CFrame.new(0, -sokl * 0.85, 0), Vector3.new(sirka * 1.08, sokl * 0.3, hloubka * 1.08), barva:Lerp(Color3.new(0, 0, 0), 0.45))
		local vystupek = sirka / 9
		for i = -1.5, 1.5 do
			Studs.dil(p, "Stud", CFrame.new(i * sirka / 4.3, vystupek * 0.2, -hloubka / 2 + vystupek * 0.7), Vector3.new(vystupek, vystupek * 0.4, vystupek), barva:Lerp(Color3.new(1, 1, 1), 0.3))
		end
		p.Parent = pohled
		podstavec = p
		zvire.Parent = pohled

		local tangens = math.tan(math.rad(kamera.FieldOfView / 2))
		local dalka = math.max((vyska + sokl) / 2 * 1.2 / tangens, r * 1.1 / (tangens * pomer)) + r
		local kam = Vector3.new(0, (vyska - sokl) / 2 + vyska * 0.04, 0)
		kamera.CFrame = CFrame.lookAt(kam + Vector3.new(-0.16, 0.2, -1).Unit * dalka, kam)
	end

	return {
		ukaz = ukaz,
		tocit = function(uhel: number, skok: number)
			if model then
				if figurka then
					local p, vyskok, otoceni = Pohyb.predstaveni(uhel / 0.6)
					Pohyb.poza(figurka, CFrame.new(0, (skok + vyskok) * vyska, 0) * CFrame.Angles(0, otoceni, 0), p)
				else
					model:PivotTo(CFrame.new(0, skok * vyska, 0) * CFrame.Angles(0, uhel, 0))
				end
			end
		end,
	}
end

return Obrazky
