--!strict
-- Zivy 3D obrazek stavby: skutecny model ze stejnych stavitelu jako na serveru, ve vybehu bydli mazlicek toho
-- zivlu. Pouziva ho karta vybrane stavby (client/Stavba) a okno Build (client/OknoStavby), kdyz nema obrazky.
-- Modul nic neposila a sam nic nehybe: kdo nahled vlastni, vola hybatNahled(), jen kdyz je videt.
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
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Zivly = require(script.Parent.Zivly)

local KartaStavby = {}

local HLINA = Color3.fromRGB(92, 62, 42) -- deska zahonu (stejna jako v Systems/Farma)
local SKLON = 0.42 -- jak vysoko nad stavbou kamera stoji (vyska ku vzdalenosti)
local VYKYV = 0.5 -- o kolik radianu se pohled na zive karte kyva do stran
local KLID = 0.32 -- pohled na karte, ktera se zrovna nehybe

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
	holy: boolean?, -- bez obrazku zivlu za stavbou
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

-- Podle ceho se pozna, ze nahled uz ukazuje tuhle stavbu
function KartaStavby.klic(typ: string, element: string?, uroven: number): string
	local klic = `{typ}:{element or ""}:{uroven}`
	if element == "socha" then
		local podoba = socha()
		klic ..= if podoba then `:{podoba.druh}:{podoba.faze}:{podoba.zlata}` else ""
	end
	return klic
end

-- Ukaze stavbu. Vraci true, kdyz se kvuli tomu stavel novy model (drahsi krok, staci jeden za snimek).
function KartaStavby.ukaz(n: Nahled, typ: string, element: string?, uroven: number, pomer: number): boolean
	local klic = KartaStavby.klic(typ, element, uroven)
	local novy = klic ~= n.klic
	if novy then
		n.klic = klic
		if not n.holy then
			podlozit(n.pohled.Parent :: GuiObject, typ, element)
		end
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

return KartaStavby
