--!strict
-- Rybareni (prototyp 24. 12., Config.PROTOTYP.RYBARENI): druhy ryb, mista u vody a pravidla zaberu.
-- Ciste vypocty bez instanci. Co se chytilo, kdy ryba zabere a co za ni hrac dostane, rozhoduje
-- Systems/Rybareni. Klient (Controllers/Rybareni) jen kresli a posila "nahodil", "sekl", "vytahl" a "dost".
-- Ryby jsou jidlo navic: kdo chyta bez prestavky, ma asi polovinu jidla jedne farmy s Berries (75 za minutu).
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Molo = require(script.Parent.Molo)
local Prijezd = require(script.Parent.Prijezd)
local Rozlozeni = require(script.Parent.Rozlozeni)

local Ryby = {}

export type Doba = "den" | "zapad" | "vecer"
export type Ryba = {
	id: string,
	jmeno: string,
	vzacnost: number, -- 1 az 4 jako Krizeni.STUPNE
	vaha: number,
	jidlo: number,
	zlato: number?,
	cm: { number }, -- nejmensi a nejvetsi delka
	tah: number, -- kolik sekund se musi tahat
	kde: string?, -- "pristav" nebo "domov", nil = vsude
	doba: { [string]: boolean }?, -- nil = porad
	pocasi: string?, -- jen za tohoto pocasi (Shared.Pocasi)
	tretka: boolean?, -- neni to ryba: bez velikosti a bez rekordu
}

Ryby.SEZNAM = {
	{ id = "sardinka", jmeno = "Silver Sardine", vzacnost = 1, vaha = 40, jidlo = 5, cm = { 9, 22 }, tah = 1.3 },
	{ id = "makrela", jmeno = "Harbor Mackerel", vzacnost = 1, vaha = 34, jidlo = 6, cm = { 18, 40 }, tah = 1.5, kde = "pristav" },
	{ id = "platys", jmeno = "Sandy Flounder", vzacnost = 1, vaha = 34, jidlo = 6, cm = { 16, 38 }, tah = 1.5, kde = "domov" },
	{ id = "klaun", jmeno = "Clownfish", vzacnost = 2, vaha = 12, jidlo = 10, cm = { 8, 17 }, tah = 1.8, kde = "pristav" },
	{ id = "fugu", jmeno = "Pufferfish", vzacnost = 2, vaha = 12, jidlo = 10, cm = { 14, 44 }, tah = 1.9, kde = "domov" },
	{ id = "chnapal", jmeno = "Sunset Snapper", vzacnost = 3, vaha = 9, jidlo = 20, cm = { 30, 72 }, tah = 2.4, doba = { zapad = true } },
	{ id = "uhor", jmeno = "Moon Eel", vzacnost = 3, vaha = 9, jidlo = 20, cm = { 48, 118 }, tah = 2.5, doba = { vecer = true } },
	{ id = "duhovka", jmeno = "Rainbow Trout", vzacnost = 3, vaha = 10, jidlo = 20, cm = { 28, 76 }, tah = 2.4, pocasi = "rainbow" },
	{ id = "zlatakoi", jmeno = "Golden Koi", vzacnost = 4, vaha = 6, jidlo = 25, zlato = 15, cm = { 34, 88 }, tah = 2.9, pocasi = "golden" },
	{ id = "hvezdice", jmeno = "Starfin", vzacnost = 4, vaha = 6, jidlo = 35, cm = { 30, 80 }, tah = 2.9, pocasi = "stars" },
	{ id = "mecoun", jmeno = "Baby Swordfish", vzacnost = 4, vaha = 1.2, jidlo = 40, cm = { 90, 165 }, tah = 3.2 },
	{ id = "bota", jmeno = "Old Boot", vzacnost = 1, vaha = 4, jidlo = 0, zlato = 2, cm = { 0, 0 }, tah = 2, tretka = true },
	{ id = "lahev", jmeno = "Message in a Bottle", vzacnost = 3, vaha = 1.5, jidlo = 0, cm = { 0, 0 }, tah = 1.6, tretka = true },
} :: { Ryba }

Ryby.HOD = 0.8 -- nez splavek dopadne na vodu
Ryby.CEKANI = { 3, 8 } -- sekund od dopadu do zaberu
Ryby.OKNO = 1.2 -- jak dlouho drzi zaber na obrazovce hrace
Ryby.REZERVA = 0.4 -- o kolik dele ho server jeste uzna (zpozdeni zpravy)
Ryby.PLASENI = 2 -- kdo zatahne moc brzy, ceka jeste aspon tolik
Ryby.LIMIT_TAHU = 7 -- sekund navic na vytazeni, pak ryba utece
Ryby.TAH_OD = 0.8 -- driv nez po teto casti doby tahu ryba na brehu byt nemuze
Ryby.UKAZKA = 3 -- hrac drzi ulovek, pak sam nahodi znovu
Ryby.MARNYCH = 3 -- tolik zaberu za sebou bez reakce a hrac prut slozi
Ryby.DOHLED = 180 -- dal se o rybarich nic neposila
Ryby.DOSAH_VYZVY = 7 -- jak blizko k mistu musi hrac prijit
Ryby.DOSAH = 4 -- dal od mista uz nerybari
Ryby.SPOLU = { 1, 0.7, 0.6 } -- nasobek cekani podle poctu rybaru u stejne vody
Ryby.BONUS = 0.06 -- sance, ze ryba spolkla par minci
Ryby.BONUS_ZLATO = { 5, 15 }
Ryby.LAHEV_ZLATO = 15 -- lahev bez kousku mapy
Ryby.LAHEV_ZNOVU = 3600 -- sekund mezi dvema kousky mapy z lahve jednoho hrace

local podleId: { [string]: Ryba } = {}
for _, r in Ryby.SEZNAM do
	podleId[r.id] = r
end

function Ryby.najit(id: unknown): Ryba?
	return if typeof(id) == "string" then podleId[id] else nil
end

---------------------------------------------------------------------------------------------------
-- Mista u vody
---------------------------------------------------------------------------------------------------

-- sed = kde hrac sedi: poloha na prknech (nohy), celem k vode. splavek = bod na hladine.
export type Misto = { id: string, skupina: string, kde: string, sed: CFrame, splavek: Vector3 }

Ryby.MISTA = {} :: { Misto }
local mista: { [string]: Misto } = {}

local function pridat(id: string, skupina: string, kde: string, bod: Vector3, splavek: Vector3)
	local rovne = Vector3.new(splavek.X, bod.Y, splavek.Z)
	local m: Misto = {
		id = id, skupina = skupina, kde = kde, sed = CFrame.lookAt(bod, rovne),
		splavek = Vector3.new(splavek.X, Config.MORE.HLADINA, splavek.Z),
	}
	table.insert(Ryby.MISTA, m)
	mista[id] = m
end

-- Pristav: volny kout okraje mezi bednami u vodniho kola a levou vezi, po obou stranach kulu se snurou.
-- Brany trati, kapitanovy lode i cluny hracu jsou jinde. Hraci sedi na lemu mola (o 0,4 niz nez prkna).
Ryby.UHEL_PRISTAVU = math.rad(-48.2)
for i, stupne in { -16.2, -10.2, -4.2, 4.2, 10.2, 16.2 } do
	local uhel = Ryby.UHEL_PRISTAVU + math.rad(stupne)
	local smer = Vector3.new(math.sin(uhel), 0, math.cos(uhel))
	pridat(`p{i}`, "p", "pristav", (Molo.STRED * CFrame.new(smer * 38.8 + Vector3.new(0, -0.4, 0))).Position, (Molo.STRED * CFrame.new(smer * 48.5)).Position)
end

-- Zacatek mola u clunu na ostrove o (na povrchu travy, -Z miri k mori)
function Ryby.uMolaDoma(o: number): CFrame
	return Rozlozeni.stredOstrova(o) * CFrame.new(0, Config.OSTROV.VYSKA_TRAVY, Prijezd.ZACATEK)
end

-- Doma: leva hrana mola u clunu (splavek vedle zade clunu) a hlava mola mezi clunem a lodkou (Shared.Prijezd)
for o = 1, Rozlozeni.POCET_OSTROVU do
	local molo = Ryby.uMolaDoma(o)
	pridat(`o{o}_1`, `o{o}`, "domov", (molo * CFrame.new(-2.1, 0.2, -9.9)).Position, (molo * CFrame.new(-12.5, 0, -18)).Position)
	pridat(`o{o}_2`, `o{o}`, "domov", (molo * CFrame.new(6.6, 0.2, -12.4)).Position, (molo * CFrame.new(8.4, 0, -22)).Position)
end

function Ryby.misto(id: unknown): Misto?
	return if typeof(id) == "string" then mista[id] else nil
end

---------------------------------------------------------------------------------------------------
-- Co zabere
---------------------------------------------------------------------------------------------------

-- Denni doba stejne jako client/Controllers/DenNoc (cyklus 1200 s, zapad a vecer v jeho druhe pulce)
function Ryby.doba(ted: number): Doba
	if RunService:IsStudio() then
		local zkouska = workspace:GetAttribute("DobaTed")
		if zkouska == "den" or zkouska == "zapad" or zkouska == "vecer" then
			return zkouska :: Doba
		end
	end
	local u = ted % 1200
	return if u >= 1000 and u < 1080 then "zapad" elseif u >= 1080 and u < 1190 then "vecer" else "den"
end

function Ryby.vylosovat(kde: string, doba: Doba, pocasi: string?, nahoda: Random): Ryba
	local smi: { Ryba } = {}
	local celkem = 0
	for _, r in Ryby.SEZNAM do
		if (r.kde == nil or r.kde == kde) and (r.doba == nil or r.doba[doba]) and (r.pocasi == nil or r.pocasi == pocasi) then
			table.insert(smi, r)
			celkem += r.vaha
		end
	end
	local los = nahoda:NextNumber() * celkem
	for _, r in smi do
		los -= r.vaha
		if los < 0 then
			return r
		end
	end
	return smi[1]
end

-- Velke kusy jsou vzacnejsi nez male
function Ryby.delka(r: Ryba, nahoda: Random): number
	local u = nahoda:NextNumber()
	return math.floor(r.cm[1] + (r.cm[2] - r.cm[1]) * u ^ 1.7 + 0.5)
end

function Ryby.cekani(rybaru: number, nahoda: Random): number
	return nahoda:NextNumber(Ryby.CEKANI[1], Ryby.CEKANI[2]) * Ryby.SPOLU[math.clamp(rybaru, 1, #Ryby.SPOLU)]
end

return Ryby
