--!strict
-- Karty liste Build se zivou 3D stavbou (24. 12., navrh ve Figme "Build bar"). Kazda karta ma malou scenku:
-- skutecny model stavby ze stejnych stavitelu jako na serveru, ve vybehu bydli mazlicek toho zivlu.
-- Pod ni jmeno a radek s cenou, Built nebo zamkem, v rohu cas stavby. Vybrana karta se zvedne a ma zlaty okraj.
-- Modul nic neposila a sam nic nehybe: Stavba.luau vola hybat(), jen kdyz je lista videt.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Chovna = require(ReplicatedStorage.Shared.Chovna)
local Config = require(ReplicatedStorage.Shared.Config)
local DekoraceModel = require(ReplicatedStorage.Shared.DekoraceModel)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krajina = require(ReplicatedStorage.Shared.Krajina)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Ploty = require(ReplicatedStorage.Shared.Ploty)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local KartaStavby = {}

local HLINA = Color3.fromRGB(92, 62, 42) -- deska zahonu (stejna jako v Systems/Farma)
local STIN = Color3.fromRGB(14, 20, 36) -- neobjevena stavba je jen obrys
local BILA = Color3.new(1, 1, 1)
local SKLON = 0.42 -- jak vysoko nad stavbou kamera stoji (vyska ku vzdalenosti)
local VYKYV = 0.5 -- o kolik radianu se pohled na zive karte kyva do stran
local KLID = 0.32 -- pohled na karte, ktera se zrovna nehybe
local ZDVIH = 6 -- o kolik bodu se zvedne vybrana karta
-- Karta je Styl.KARTA, barvu do ni dava jen obrazek nahore. Rozmery v bodech navrhu.
local OKRAJ = 4 -- kolem obrazku
local PATA = 46 -- jmeno a cena pod obrazkem

------------------------------------------------------------------------
-- Modely staveb
------------------------------------------------------------------------

-- Stavba je tu jen na pohled: bez kolizi, svetel a napisu. Stitky a atributy z ni mizi, at si ji ostatni
-- ovladace (pohyb ozdob, rust staveb) nepletou se skutecnou stavbou. kolik = pruhlednost navic.
local function jenVzhled(model: Model, kolik: number)
	local pryc: { Instance } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			d.Transparency = 1 - (1 - d.Transparency) * (1 - kolik)
		elseif d:IsA("Decal") then
			d.Transparency = 1 - (1 - d.Transparency) * (1 - kolik)
		elseif d:IsA("LayerCollector") or d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Sound")
			or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("LuaSourceContainer") then
			table.insert(pryc, d)
		end
		for jmeno in d:GetAttributes() do
			d:SetAttribute(jmeno, nil)
		end
		for _, stitek in d:GetTags() do
			d:RemoveTag(stitek)
		end
	end
	for _, d in pryc do
		d:Destroy()
	end
end

-- Podoba sochy: nejlepsi mazlicek hrace (atributy z Systems/Navstevy). nil = jeste zadneho nema.
local function socha(): DekoraceModel.Socha?
	local druh, level = Players.LocalPlayer:GetAttribute("NejDruh"), Players.LocalPlayer:GetAttribute("NejLevel")
	if typeof(druh) == "string" and typeof(level) == "number" then
		return { druh = druh, faze = Druhy.faze(level), zlata = level >= Config.TVOROVE.MAX_LEVEL }
	end
	return nil
end

-- Model stavby od stejnych stavitelu jako na serveru, takze vypada presne jako ta, ktera na ostrove vyroste.
-- uroven = uroven vybehu nebo farmy, ostatni stavby ji nemaji. U ozdoby je `element` id druhu (Shared.Dekorace).
function KartaStavby.model(typ: string, element: string?, uroven: number, misto: CFrame, pruhlednost: number, strana: number?): Model
	local model = Instance.new("Model")
	model.Name = "BuildPreview"
	if typ == "habitat" then
		local vzor: Stavby.Habitat = { id = 0, element = element or "Zeme", uroven = uroven, o = 1, x = 0, z = 0, zlato = 0 }
		Krajina.habitat(model, misto, vzor, "")
	elseif typ == "zahon" then
		-- Bez strany se ukaze farma, jaka na teto urovni ma byt
		local s = strana or Stavby.strana("zahon", uroven)
		Studs.dil(model, "Bed", misto * CFrame.new(0, Uroda.VRCH_ZAHONU / 2, 0), Vector3.new(s - 0.2, Uroda.VRCH_ZAHONU, s - 0.2), HLINA)
		Ploty.ohrada(model, misto, s, 3, Ploty.FARMY[table.find(Stavby.FARMY, s) or 1])
		Uroda.radky(model, misto, 0, s)
		Uroda.domek(model, misto, uroven, s)
	elseif typ == "arena" then
		Arena.postavit(model, misto)
	elseif typ == "dojo" then
		(require(ReplicatedStorage.Shared.Dojo) :: any).postavit(model, misto)
	elseif typ == "ozdoba" then
		DekoraceModel.postavit(model, misto, element or "", if element == "socha" then socha() else nil)
	else
		Chovna.postavit(model, misto)
	end
	jenVzhled(model, pruhlednost)
	model.WorldPivot = misto
	return model
end

------------------------------------------------------------------------
-- Scenka se stavbou
------------------------------------------------------------------------

-- Obrazek zivlu za stavbou: vybeh ma svuj, ostatni stavby podle toho, k cemu jsou
local ZIVLY: { [string]: string } = { zahon = "Zeme", arena = "Ohen", dojo = "Ohen", chovna = "Voda" }
local function podlozit(rodic: GuiObject, typ: string, element: string?)
	Zivly.karta(rodic, if typ == "habitat" then element or "Zeme" else ZIVLY[typ] or "Vzduch", 8)
end

export type Nahled = {
	pohled: ViewportFrame,
	kamera: Camera,
	model: Model?,
	herec: Scenka.Herec?,
	klic: string,
	pomer: number, -- sirka ku vysce, pro kterou je kamera spocitana
	stred: Vector3,
	rozmery: Vector3,
	dalka: number,
	podlaha: number, -- jak vysoko stoji mazlicek
	uhel: number,
}

function KartaStavby.nahled(rodic: GuiObject): Nahled
	local pohled, kamera = Scenka.pohled(rodic, 20)
	return {
		pohled = pohled, kamera = kamera, model = nil, herec = nil, klic = "", pomer = 0,
		stred = Vector3.zero, rozmery = Vector3.one, dalka = 30, podlaha = 0, uhel = KLID,
	}
end

local function smerKamery(uhel: number): Vector3
	return CFrame.Angles(0, uhel, 0) * Vector3.new(0, SKLON, -1).Unit
end

local function zamerit(n: Nahled)
	n.kamera.CFrame = CFrame.lookAt(n.stred + smerKamery(n.uhel) * n.dalka, n.stred)
end

-- Kamera tak daleko, aby se stavba vesla do ramecku z kazde strany, na kterou se pohled vykyvne
local function spocitatDalku(n: Nahled)
	local tangens = math.tan(math.rad(n.kamera.FieldOfView / 2))
	local dalka = 1
	for _, uhel in { -VYKYV, 0, VYKYV } do
		local osy = CFrame.lookAt(Vector3.zero, -smerKamery(uhel))
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local roh = osy:VectorToObjectSpace(n.rozmery * Vector3.new(x, y, z) / 2)
					dalka = math.max(dalka, roh.Z + math.max(math.abs(roh.X) / (tangens * n.pomer), math.abs(roh.Y) / tangens))
				end
			end
		end
	end
	n.dalka = dalka * 0.94 -- rohy pudorysu smi za kraj, stavba je pak vetsi
end

local function mazlicekZivlu(element: string): string?
	for _, id in Druhy.PORADI do
		local druh = Druhy.najit(id)
		if druh and #druh.elementy == 1 and druh.elementy[1] == element then
			return id
		end
	end
	return nil
end

-- Ukaze stavbu. Vraci true, kdyz se kvuli tomu stavel novy model (drahsi krok, staci jeden za snimek).
function KartaStavby.ukaz(n: Nahled, typ: string, element: string?, uroven: number, pomer: number): boolean
	local klic = `{typ}:{element or ""}:{uroven}`
	if element == "socha" then
		local podoba = socha()
		klic ..= if podoba then `:{podoba.druh}:{podoba.faze}:{podoba.zlata}` else ""
	end
	local novy = klic ~= n.klic
	if novy then
		n.klic = klic
		podlozit(n.pohled.Parent :: GuiObject, typ, element)
		if n.model then
			n.model:Destroy()
		end
		if n.herec then
			n.herec.model:Destroy()
			n.herec = nil
		end
		local model = KartaStavby.model(typ, element, uroven, CFrame.identity, 0)
		if typ == "zahon" then
			-- Na poli uz neco roste: nejlepsi plodina teto urovne
			local plodina = Plodiny.odemyka(uroven) or Plodiny.SEZNAM[1]
			Uroda.osadit(model, CFrame.identity, plodina, 4, nil, Stavby.strana("zahon", uroven))
		end
		local stred, rozmery = model:GetBoundingBox()
		n.stred, n.rozmery = stred.Position, rozmery
		if typ == "habitat" then
			local id = mazlicekZivlu(element or "Zeme")
			n.herec = if id then Scenka.tvor(n.pohled, id, 2, 4.6 + uroven * 0.5) else nil
			n.podlaha = 0.5
		end
		model.Parent = n.pohled
		n.model = model
	end
	if novy or math.abs(pomer - n.pomer) > 0.01 then
		n.pomer = pomer
		spocitatDalku(n)
		zamerit(n)
	end
	return novy
end

-- t = cas, sila = 0 stoji, 1 kyve se, 2 hrac na ni ukazuje (mazlicek se raduje)
function KartaStavby.hybatNahled(n: Nahled, t: number, sila: number)
	if not n.model then
		return
	end
	local cil = if sila > 0 then math.sin(t * (if sila > 1 then 1.7 else 0.8)) * VYKYV else KLID
	if math.abs(cil - n.uhel) > 0.002 then
		n.uhel += (cil - n.uhel) * 0.2
		zamerit(n)
	end
	local herec = n.herec
	if herec and sila > 0 then
		local poza, skok, otoceni = Pohyb.predstaveni(t)
		if sila > 1 then
			poza, skok, otoceni = Pohyb.nalada("radost", t), 0.12 * math.abs(math.sin(t * 6)), 0
		end
		Scenka.hrej(herec, CFrame.new(0, n.podlaha + skok * herec.vyska, 0.4) * CFrame.Angles(0, otoceni, 0), poza)
	end
end

------------------------------------------------------------------------
-- Karta
------------------------------------------------------------------------

export type Karta = {
	t: TextButton,
	typ: string,
	element: string?,
	nahled: Nahled,
	okno: Frame,
	jmeno: TextLabel,
	cena: Frame,
	cenaZnak: Frame,
	cenaText: TextLabel,
	cas: Frame, -- stitek s dobou stavby v levem hornim rohu
	casText: TextLabel,
	obtah: UIStroke,
	stred: Vector2, -- stred karty v liste (body navrhu)
	muze: boolean,
	duvod: string?, -- proc na kartu ted klepnout nejde
	vybrana: boolean,
	najeto: boolean,
	zvednuto: number, -- 0 az 1
	tresOd: number,
	faze: number,
}

-- cena: cislo = zlato (0 = Free), nil = misto ceny je popis. znak = obrazek ve stitku.
export type Podoba = {
	cena: number?,
	popis: string?,
	znak: string?,
	cas: number?, -- sekundy, nez bude nova stavba hotova (nil nebo 0 = stoji hned)
	malo: boolean?, -- hrac na ni nema
	muze: boolean,
	duvod: string?,
	vybrana: boolean?,
	doporucena: boolean?, -- zivel, ktery vejce potrebuje: zeleny okraj
	skryta: boolean?, -- hrac stavbu jeste neobjevil: jen tmavy obrys
}

local pocet = 0

function KartaStavby.nova(rodic: Instance, jmeno: string, typ: string, element: string?, nazev: string): Karta
	pocet += 1
	local t = Instance.new("TextButton")
	t.Name = jmeno
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Text = ""
	t.AutoButtonColor = false
	t.BorderSizePixel = 0
	t.BackgroundColor3 = Styl.KARTA
	t.ZIndex = 4
	t.Visible = false
	t.Parent = rodic
	Styl.zaoblit(t, Styl.ROH)
	local obtah = Styl.obtah(t, Styl.OKRAJ, 3, true)
	local okno = Styl.ram(t, "Preview", OKRAJ, OKRAJ, 100, 60, Styl.VNITREK, 8)
	local nahled = KartaStavby.nahled(okno)
	podlozit(okno, typ, element) -- model vznikne az v otevrene liste
	local popis = Styl.text(t, "Name", 0, 0, 100, 22, 17)
	popis.Text = nazev
	local cena = Styl.ram(t, "State", 0, 0, 100, 20)
	Styl.rada(cena, 4)
	local cenaZnak = Styl.znak(cena, "Zlato", 18, 1)
	local cenaText = Styl.volnyText(cena, "Value", 20, 17, nil, 2)
	-- Doba stavby: maly stitek v rohu obrazku
	local cas = Styl.ram(t, "BuildTime", OKRAJ + 4, OKRAJ + 4, 58, 20, Styl.DRAHA, 6)
	cas.BackgroundTransparency = 0.15
	cas.ZIndex = 3
	cas.Visible = false
	Styl.rada(cas, 3)
	Styl.znak(cas, "Cas", 15, 1)
	local casText = Styl.volnyText(cas, "Value", 20, 15, Styl.TEXT, 2)
	local k: Karta = {
		t = t, typ = typ, element = element, nahled = nahled, okno = okno, jmeno = popis,
		cena = cena, cenaZnak = cenaZnak, cenaText = cenaText, cas = cas, casText = casText,
		obtah = obtah, stred = Vector2.zero, muze = false, duvod = nil,
		vybrana = false, najeto = false, zvednuto = 0, tresOd = 0, faze = pocet * 1.3,
	}
	t.MouseEnter:Connect(function()
		k.najeto = true
	end)
	t.MouseLeave:Connect(function()
		k.najeto = false
	end)
	t.SelectionGained:Connect(function()
		k.najeto = true
	end)
	t.SelectionLost:Connect(function()
		k.najeto = false
	end)
	return k
end

local function umistit(k: Karta, doStrany: number)
	k.t.Position = UDim2.fromOffset(k.stred.X + doStrany, k.stred.Y - ZDVIH * k.zvednuto)
end

-- Obrazek stavby nahore, pod nim jmeno a radek s cenou. x, y = stred karty.
function KartaStavby.rozlozit(k: Karta, x: number, y: number, w: number, h: number)
	k.stred = Vector2.new(x, y)
	k.t.Size = UDim2.fromOffset(w, h)
	umistit(k, 0)
	k.okno.Size = UDim2.fromOffset(w - 2 * OKRAJ, h - OKRAJ - PATA)
	k.jmeno.Position = UDim2.fromOffset(OKRAJ, h - PATA + 2)
	k.jmeno.Size = UDim2.fromOffset(w - 2 * OKRAJ, 22)
	k.cena.Position = UDim2.fromOffset(OKRAJ, h - PATA + 23)
	k.cena.Size = UDim2.fromOffset(w - 2 * OKRAJ, 20)
end

function KartaStavby.nastav(k: Karta, p: Podoba)
	k.muze = p.muze
	k.duvod = p.duvod
	-- Tlacitko zustava aktivni i zamcene: s Active = false by klepnuti nic neudelalo a hrac by se nedozvedel proc
	if p.vybrana and not k.vybrana then
		Styl.poskocit(k.t, 1.06)
	end
	k.vybrana = p.vybrana == true
	k.obtah.Color = if k.vybrana then Styl.VYBER elseif p.doporucena then Styl.ZELENA else Styl.OKRAJ
	local doba = p.cas or 0
	k.cas.Visible = doba > 0 and not p.skryta
	k.casText.Text = Texty.STAVBA_UI.cas(doba)
	-- Karta, na kterou ted nejde klepnout, ustoupi do pozadi. Neobjevena stavba je jen obrys.
	local jasna = p.muze or k.vybrana
	k.jmeno.TextColor3 = if jasna then Styl.TEXT else Styl.TLUMENA
	k.nahled.pohled.ImageColor3 = if p.skryta then STIN elseif jasna then BILA else BILA:Lerp(Styl.INK, 0.35)
	local obrazek = k.okno:FindFirstChild("ElementArt")
	if obrazek and obrazek:IsA("ImageLabel") then
		obrazek.ImageColor3 = if p.skryta then Styl.VYPNUTA else BILA:Lerp(Styl.INK, if jasna then 0.15 else 0.55)
	end
	local cena = p.cena
	local znak = p.znak or (if cena and cena > 0 then "Zlato" else nil)
	k.cenaZnak.Visible = znak ~= nil
	if znak then
		Obrazky.nastav(k.cenaZnak, znak)
	end
	k.cenaText.Text = if cena and cena > 0 then Styl.sCarkami(cena) else (p.popis or "")
	k.cenaText.TextColor3 = if p.malo then Styl.CHYBI elseif cena and jasna then Styl.TEXT else Styl.TLUMENA
end

-- Hrac klepl na kartu, ktera ted nejde: uhne do stran
function KartaStavby.odmitnout(k: Karta)
	k.tresOd = os.clock()
end

-- Jeden krok karty. ziva = smi se pohybovat sama (na telefonu jen jedna karta naraz).
-- stavet = smi se ted postavit chybejici model. Vraci true, kdyz se stavel.
function KartaStavby.hybat(k: Karta, dt: number, ziva: boolean, stavet: boolean): boolean
	local t = os.clock()
	local v = k.okno.Size
	local pomer = v.X.Offset / math.max(v.Y.Offset, 1)
	local stavelo = false
	if k.nahled.model == nil then
		if stavet then
			stavelo = KartaStavby.ukaz(k.nahled, k.typ, k.element, 1, pomer)
			KartaStavby.hybatNahled(k.nahled, t + k.faze, 1)
		end
	else
		KartaStavby.ukaz(k.nahled, k.typ, k.element, 1, pomer)
	end
	local pozor = k.vybrana or k.najeto
	KartaStavby.hybatNahled(k.nahled, t + k.faze, if pozor then 2 elseif ziva then 1 else 0)
	local cil = if k.vybrana then 1 elseif k.najeto and k.muze then 0.5 else 0
	local tres = t - k.tresOd
	if math.abs(cil - k.zvednuto) > 0.01 then
		k.zvednuto += (cil - k.zvednuto) * (1 - math.exp(-dt * 16))
		umistit(k, 0)
	elseif k.zvednuto ~= cil then
		k.zvednuto = cil
		umistit(k, 0)
	end
	if tres < 0.45 then
		umistit(k, if tres < 0.35 then math.sin(tres * 50) * 5 * (1 - tres / 0.35) else 0)
	end
	return stavelo
end

return KartaStavby
