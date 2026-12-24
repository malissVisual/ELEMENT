--!strict
-- Prisery na Farmlandu (zadani autora 24. 12.: "neco na Farmlandu utoci a basic mobs, na ktere utocis").
-- Pravidla, cisla a chuze jsou v Shared.Prisery. Tady server vede vlny, zivoty, rany a odmeny.
-- Kazda prisera je neviditelna kotva ve Workspace.Monsters s atributy Majitel, Druh, Zivoty, Plne, Stav a Od,
-- vzhled a pohyb mezi kroky dela klient (Controllers/Prisery). Zpravy "Prisery":
--   klient -> server: ("sek", id prisery) nebo ("okno", otevrene)
--   server -> klient: { akce = "vlna" | "rana" | "zahojeno" | "omdlel" | "vzdaly" | "vypad" | "zasah" | "smrt", ... }
-- Partak hrace (Systems/Partak) na priseru vyrazi sam: "vypad" ukaze skok, zasah prijde o Pravidla.VYPAD pozdeji.
-- Cas do dalsi vlny bezi jen majiteli, ktery je doma na Farmlandu, ma mazlicka a hybe se.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Dvur = require(ReplicatedStorage.Shared.Dvur)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pravidla = require(ReplicatedStorage.Shared.Prisery)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Partak = require(script.Parent.Partak)
local Tvorove = require(script.Parent.Tvorove)

local Prisery = {}

local KROK = 0.1
local OBNOVA_PREKAZEK = 1.5 -- jak casto se znovu precte, co na ostrove stoji
local NECINNY = 25 -- sekund bez pohybu: cas vlny stoji a prisery neutoci
local ZPOZDENI_RANY = 0.2 -- mec dopadne po naprahu
local REZERVA = 4 -- studu navic kvuli zpozdeni site
local VODOROVNE = Vector3.new(1, 0, 1)

type Prisera = {
	id: number,
	druh: Pravidla.Druh,
	telo: Pravidla.Telo,
	zivoty: number,
	kotva: Part,
	stav: string, -- "hlina" | "leze" | "jde" | "naprah" | "ceka" | "zahrabava"
	od: number,
	dalsiRana: number,
	stoji: number, -- kdy zacala cekat u dvora
	hozX: number, hozZ: number, hozDo: number,
}
type Hra = {
	prekazky: { Pravidla.Prekazka },
	prekazkyOd: number,
	seznam: { Prisera },
	poradi: number,
	zbyva: number, -- sekund do dalsi vlny
	rany: number,
	ranaOd: number,
	partakOd: number,
	sekOd: number,
	okno: boolean,
	kde: Vector3,
	hnulOd: number,
}

local hry: { [Player]: Hra } = {}
local slozka: Folder
local nahoda = Random.new()
local cislo = 0

local function koren(hrac: Player): BasePart?
	local postava = hrac.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	local r = postava and postava:FindFirstChild("HumanoidRootPart")
	return if clovek and clovek.Health > 0 and r and r:IsA("BasePart") then r else nil
end

local function poslat(hrac: Player, z: { [string]: any })
	Sit.zprava("Prisery"):FireClient(hrac, z)
end

-- Zasah a smrt vidi i navsteva
local function poslatOkoli(kde: Vector3, z: { [string]: any })
	for _, hrac in Players:GetPlayers() do
		local r = koren(hrac)
		if r and (r.Position - kde).Magnitude < 160 then
			poslat(hrac, z)
		end
	end
end

local function nova(hrac: Player): Hra
	return {
		prekazky = {}, prekazkyOd = 0, seznam = {}, poradi = 0, zbyva = Pravidla.PRVNI, rany = 0, ranaOd = 0,
		partakOd = 0, sekOd = 0, okno = false, kde = Vector3.zero, hnulOd = os.clock(),
	}
end

local function nastavStav(p: Prisera, stav: string, ted: number)
	p.stav, p.od = stav, ted
	p.kotva:SetAttribute("Stav", stav)
	p.kotva:SetAttribute("Od", workspace:GetServerTimeNow())
end

local function umistit(p: Prisera, povrch: CFrame, kamX: number, kamZ: number)
	local t = p.telo
	local kde = Vector3.new(t.x, Obrys.vyska(1, t.x, t.z), t.z)
	local smer = Vector3.new(kamX - t.x, 0, kamZ - t.z)
	p.kotva.CFrame = povrch * (if smer.Magnitude > 0.1 then CFrame.lookAt(kde, kde + smer) else CFrame.new(kde))
end

local function uklidit(h: Hra)
	for _, p in h.seznam do
		p.kotva:Destroy()
	end
	table.clear(h.seznam)
end

local function vyradit(h: Hra, p: Prisera)
	local i = table.find(h.seznam, p)
	if i then
		table.remove(h.seznam, i)
	end
	p.kotva:Destroy()
end

local function pridat(hrac: Player, h: Hra, povrch: CFrame, index: number, x: number, z: number, ted: number): Prisera
	local druh = Pravidla.DRUHY[index]
	cislo += 1
	local kotva = Instance.new("Part")
	kotva.Name = "Monster_" .. cislo
	kotva.Anchored, kotva.CanCollide, kotva.CanQuery, kotva.CanTouch = true, false, false, false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva:SetAttribute("Id", cislo)
	kotva:SetAttribute("Majitel", hrac.UserId)
	kotva:SetAttribute("Druh", druh.id)
	kotva:SetAttribute("Zivoty", druh.zivoty)
	kotva:SetAttribute("Plne", druh.zivoty)
	local p: Prisera = {
		id = cislo, druh = druh, telo = { x = x, z = z, strana = 0, stranaDo = 0 }, zivoty = druh.zivoty, kotva = kotva,
		stav = "hlina", od = ted, dalsiRana = 0, stoji = 0, hozX = 0, hozZ = 0, hozDo = 0,
	}
	nastavStav(p, "hlina", ted)
	umistit(p, povrch, 0, -40)
	table.insert(h.seznam, p)
	kotva.Parent = slozka
	return p
end

local function vlna(hrac: Player, data: Data.DataHrace, h: Hra, povrch: CFrame, ja: Vector3, ted: number)
	h.poradi += 1
	h.zbyva = nahoda:NextInteger(Pravidla.MEZI[1], Pravidla.MEZI[2])
	h.prekazky, h.prekazkyOd = Pravidla.prekazky(data), ted
	local tela: { Pravidla.Telo } = {}
	for _, p in h.seznam do
		table.insert(tela, p.telo)
	end
	local pridano = 0
	for _, index in Pravidla.vlna(h.poradi, nahoda) do
		if #h.seznam >= Pravidla.NEJVYS then
			break
		end
		local x, z = Pravidla.vylez(h.prekazky, ja.X, ja.Z, Pravidla.DRUHY[index].polomer, tela, nahoda)
		if x and z then
			table.insert(tela, pridat(hrac, h, povrch, index, x, z, ted).telo)
			pridano += 1
		end
	end
	if pridano > 0 then
		poslat(hrac, { akce = "vlna", pocet = pridano, prvni = h.poradi == 1 })
	end
end

local function bojuje(ostrov: Ostrovy.Ostrov): boolean
	local arena = ostrov.obsah:FindFirstChild("Arena")
	return arena ~= nil and arena:FindFirstChild(Arena.JMENO_SOUBOJE) ~= nil
end

local function zemrela(hrac: Player, data: Data.DataHrace, h: Hra, p: Prisera)
	local kde = p.kotva.Position
	local zlato = Pravidla.odmena(p.druh, Tvorove.prijemZaMinutu(data))
	local jidlo = if nahoda:NextNumber() < p.druh.jidlo then Pravidla.JIDLO else 0
	vyradit(h, p)
	if not Data.pridatZlato(hrac, zlato) then
		zlato = 0
	end
	data.jidlo += jidlo
	Data.zmeneno(hrac)
	poslatOkoli(kde, { akce = "smrt", id = p.id, druh = p.druh.id, kde = kde, zlato = zlato, jidlo = jidlo })
	Tvorove.obnovit(hrac)
end

-- Rana do prisery. od = odkud prisla (mistni souradnice), kvuli odhozeni. zivel = utocil partak, a cim.
local function zasah(hrac: Player, h: Hra, p: Prisera, kolik: number, krit: boolean, od: Vector3?, zivel: string?)
	local data = Data.data(hrac)
	if not data or p.zivoty <= 0 or p.stav == "hlina" or p.stav == "zahrabava" then
		return
	end
	p.zivoty -= kolik
	p.kotva:SetAttribute("Zivoty", math.max(0, p.zivoty))
	poslatOkoli(p.kotva.Position, { akce = "zasah", id = p.id, kolik = kolik, krit = krit, zivel = zivel })
	if p.zivoty <= 0 then
		zemrela(hrac, data, h, p)
	elseif od and p.druh.odhozeni > 0 then
		local smer = (Vector3.new(p.telo.x, 0, p.telo.z) - od) * VODOROVNE
		if smer.Magnitude > 0.05 then
			p.hozX, p.hozZ, p.hozDo = smer.Unit.X * p.druh.odhozeni, smer.Unit.Z * p.druh.odhozeni, os.clock() + 0.18
		end
		if p.stav == "naprah" then -- rana ji prerusi
			nastavStav(p, "jde", os.clock())
			p.dalsiRana = os.clock() + 0.7
		end
	end
end

-- Hrac svihl mecem. Klient posila jen, na koho mel namireno, dosah a tempo hlida server.
local function sek(kdo: Player, id: unknown)
	local r = koren(kdo)
	local postava = kdo.Character
	if typeof(id) ~= "number" or not r or not postava then
		return
	end
	for hrac, h in hry do
		for _, p in h.seznam do
			if p.id == id then
				local moje = hry[kdo]
				local ted = os.clock()
				if not moje or ted - moje.sekOd < Pravidla.PAUZA_MECE - 0.06 then
					return
				end
				local daleko = ((r.Position - p.kotva.Position) * VODOROVNE).Magnitude
				if daleko > Pravidla.DOSAH_MECE + p.druh.polomer + REZERVA then
					return
				end
				moje.sekOd, moje.hnulOd = ted, ted
				postava:SetAttribute("PraceCil", p.kotva.Position)
				postava:SetAttribute("Nastroj", "mec")
				postava:SetAttribute("Kop", ((postava:GetAttribute("Kop") :: number?) or 0) + 1)
				local ostrov = Ostrovy.ostrovHrace(hrac)
				if not ostrov then
					return
				end
				local od = ostrov.povrch:PointToObjectSpace(r.Position)
				local krit = nahoda:NextNumber() < Pravidla.KRIT.SANCE
				local staty = Partak.staty(kdo)
				local sila = Pravidla.MEC + (if staty then staty.mec else 0)
				task.delay(ZPOZDENI_RANY, function()
					if table.find(h.seznam, p) then
						zasah(hrac, h, p, sila * (if krit then Pravidla.KRIT.NASOBEK else 1), krit, od, nil)
					end
				end)
				return
			end
		end
	end
end

-- Partak vyrazi na nejblizsi priseru u sveho pana. Plati i pro partaka hrace, ktery je tu na navsteve.
local function vypad(hrac: Player, h: Hra, povrch: CFrame, kdo: Player, ted: number)
	local jeho, r = hry[kdo], koren(kdo)
	local druh = Druhy.najit(tostring(kdo:GetAttribute("PartakDruh")))
	if not jeho or not r or not druh or ted - jeho.partakOd < Pravidla.PAUZA_PARTAKA or kdo:GetAttribute("OnCourse") == true then
		return
	end
	local ja = povrch:PointToObjectSpace(r.Position)
	local nejbliz: Prisera?, dal = nil, Pravidla.DOSAH_PARTAKA
	for _, p in h.seznam do
		local d = ((Vector3.new(p.telo.x, 0, p.telo.z) - ja) * VODOROVNE).Magnitude
		if d < dal and p.stav ~= "hlina" and p.stav ~= "leze" and p.stav ~= "zahrabava" then
			nejbliz, dal = p, d
		end
	end
	local staty = if nejbliz then Partak.staty(kdo) else nil
	if not nejbliz or not staty then
		return
	end
	jeho.partakOd = ted
	local cil = nejbliz
	local zivel = druh.elementy[nahoda:NextInteger(1, #druh.elementy)]
	poslatOkoli(cil.kotva.Position, { akce = "vypad", id = cil.id, kdo = kdo.UserId })
	task.delay(Pravidla.VYPAD, function()
		if table.find(h.seznam, cil) then
			zasah(hrac, h, cil, staty.kousnuti, false, nil, zivel)
		end
	end)
end

local function rana(hrac: Player, h: Hra, povrch: CFrame, p: Prisera, ted: number)
	local srdci = Pravidla.srdci(hrac:GetAttribute("PartakLevel"))
	h.rany = math.min(h.rany, srdci - 1) + 1 -- kdo poslal partaka domu zraneny, omdli az dalsi ranou
	h.ranaOd = ted
	local postava = hrac.Character
	if h.rany < srdci or not postava then
		poslat(hrac, { akce = "rana", ran = h.rany, kde = p.kotva.Position })
		return
	end
	-- Omdli: probudi se ve dvore u veze, o nic neprijde a prisery se zahrabou
	h.rany = 0
	for _, d in h.seznam do
		nastavStav(d, "zahrabava", ted)
	end
	poslat(hrac, { akce = "omdlel" })
	task.delay(0.45, function()
		if hrac.Character == postava and postava.Parent then
			local stred = Vector3.new((Dvur.X0 + Dvur.X1) / 2, 3.5, (Dvur.Z0 + Dvur.Z1) / 2)
			Presun.na(postava, povrch * CFrame.lookAt(stred, stred + Vector3.xAxis))
		end
	end)
end

local function krokPrisery(hrac: Player, h: Hra, povrch: CFrame, p: Prisera, ja: Vector3?, utoci: boolean, ted: number)
	local t, druh = p.telo, p.druh
	local vek = ted - p.od
	if p.stav == "hlina" then
		if vek > Pravidla.VAROVANI then
			nastavStav(p, "leze", ted)
		end
		return
	elseif p.stav == "leze" then
		if vek > Pravidla.LEZE then
			nastavStav(p, "jde", ted)
		end
		return
	elseif p.stav == "zahrabava" then
		if vek > Pravidla.ZAHRABAVA then
			vyradit(h, p)
		end
		return
	end
	if ted < p.hozDo then
		Pravidla.odhodit(h.prekazky, t, p.hozX * KROK, p.hozZ * KROK, druh.polomer)
	end
	if not ja or not utoci then
		-- Hrac ma otevrene okno nebo je pryc: chvili ceka a pak to vzda (ve dvore to vzda hned, viz krok)
		if p.stav ~= "ceka" then
			p.stoji = ted
			nastavStav(p, "ceka", ted)
		elseif ted - p.stoji > Pravidla.CEKA then
			nastavStav(p, "zahrabava", ted)
		end
		return
	end
	if p.stav == "ceka" then
		nastavStav(p, "jde", ted)
	end
	local dx, dz = ja.X - t.x, ja.Z - t.z
	local daleko = math.sqrt(dx * dx + dz * dz)
	local naDosah = daleko < druh.dosah and math.abs(ja.Y - 3 - Obrys.vyska(1, t.x, t.z)) < 6
	if p.stav == "naprah" then
		if vek >= druh.naprah then
			if daleko < druh.dosah + 0.8 and naDosah and ted - h.ranaOd > Pravidla.NEZRANITELNY then
				rana(hrac, h, povrch, p, ted)
			end
			if p.stav == "naprah" then
				nastavStav(p, "jde", ted)
				p.dalsiRana = ted + druh.pauza
			end
		end
		return
	end
	if naDosah then
		if ted > p.dalsiRana and ted > p.hozDo then
			umistit(p, povrch, ja.X, ja.Z)
			nastavStav(p, "naprah", ted)
			return
		end
	elseif ted > p.hozDo then
		Pravidla.krok(h.prekazky, t, ja.X, ja.Z, druh.rychlost, KROK, druh.polomer, ted)
	end
	-- Prisery se nemackaji do jedne
	for _, d in h.seznam do
		local ox, oz = t.x - d.telo.x, t.z - d.telo.z
		local od = math.sqrt(ox * ox + oz * oz)
		local mezera = druh.polomer + d.druh.polomer
		if d ~= p and od < mezera and od > 0.01 then
			Pravidla.odhodit(h.prekazky, t, ox / od * 0.25, oz / od * 0.25, druh.polomer)
		end
	end
	umistit(p, povrch, ja.X, ja.Z)
end

local function krok()
	local ted = os.clock()
	for _, hrac in Players:GetPlayers() do
		local h = hry[hrac]
		local data = Data.data(hrac)
		local ostrov = Ostrovy.ostrovHrace(hrac)
		if not h or not data or not ostrov or not ostrov.platny then
			continue
		end
		local r = koren(hrac)
		local povrch = ostrov.povrch
		local ja = if r then povrch:PointToObjectSpace(r.Position) else nil
		-- V jeskyni je hrac v bezpeci: prisery do hory nechodi (Prisery.volno) a jen by staly pred skalou
		local doma = ja ~= nil and Obrys.uvnitr(1, ja.X, ja.Z, -2) and not Obrys.vJeskyni(ja.X, ja.Z) and ja.Y > -4 and ja.Y < 60
		if ja and (ja - h.kde).Magnitude > 1 then
			h.kde, h.hnulOd = ja, ted
		end
		local clovek = hrac.Character and hrac.Character:FindFirstChildOfClass("Humanoid")
		local volny = doma and not h.okno and not bojuje(ostrov) and hrac:GetAttribute("OnCourse") ~= true and clovek ~= nil and not clovek.Sit
			and ted - h.hnulOd < NECINNY
		if h.rany > 0 and ted - h.ranaOd > Pravidla.LECENI then
			h.rany -= 1
			h.ranaOd = ted
			poslat(hrac, { akce = "zahojeno", ran = h.rany })
		end
		if volny and ja and data.startHotov and #data.tvorove > 0 and #h.seznam == 0 then
			h.zbyva -= KROK
			if h.zbyva <= 0 then
				if Dvur.bezpeci(ja) then
					h.zbyva = 5 -- pocka, az vyjde z dvora
				else
					vlna(hrac, data, h, povrch, ja, ted)
				end
			end
		end
		if #h.seznam == 0 then
			continue
		end
		if ted - h.prekazkyOd > OBNOVA_PREKAZEK then
			h.prekazky, h.prekazkyOd = Pravidla.prekazky(data), ted
		end
		local vDvore = ja ~= nil and Dvur.bezpeci(ja)
		local utoci = volny and not vDvore
		-- Hrac vbehl do dvora: vsechny to hned vzdaji a zahrabou se (autor 24. 12.)
		if vDvore then
			local vzdaly = false
			for _, p in h.seznam do
				if p.stav ~= "zahrabava" then
					nastavStav(p, "zahrabava", ted)
					vzdaly = true
				end
			end
			if vzdaly then
				poslat(hrac, { akce = "vzdaly" })
			end
		end
		for _, p in table.clone(h.seznam) do
			if table.find(h.seznam, p) then
				krokPrisery(hrac, h, povrch, p, if doma then ja else nil, utoci, ted)
			end
		end
		if utoci then
			for _, kdo in Players:GetPlayers() do
				if #h.seznam > 0 then
					vypad(hrac, h, povrch, kdo, ted)
				end
			end
		end
	end
end

-- Jen Studio (zkusebni nabidka): dalsi vlna hned. Kdo stoji ve dvore nebo jinde, presune se na cestu.
function Prisery.zkusebne(hrac: Player)
	local h, data, ostrov, postava = hry[hrac], Data.data(hrac), Ostrovy.ostrovHrace(hrac), hrac.Character
	if not RunService:IsStudio() or not h or not data or not ostrov or not postava then
		return
	end
	uklidit(h)
	h.poradi = math.max(h.poradi, 2)
	h.hnulOd, h.okno = os.clock(), false
	local ja = ostrov.povrch:PointToObjectSpace(postava:GetPivot().Position)
	if Dvur.bezpeci(ja) or not Obrys.uvnitr(1, ja.X, ja.Z, 4) then
		ja = Vector3.new(0, 3.5, -22)
		Presun.na(postava, ostrov.povrch * CFrame.new(ja) * CFrame.Angles(0, math.pi, 0))
	end
	vlna(hrac, data, h, ostrov.povrch, ja, os.clock())
end

function Prisery.init()
	slozka = Instance.new("Folder")
	slozka.Name = "Monsters"
	slozka.Parent = workspace
end

function Prisery.start()
	if not Config.PROTOTYP.PRISERY then
		return
	end
	Ostrovy.poPrirazeni(function(hrac: Player)
		hry[hrac] = nova(hrac)
	end)
	Ostrovy.predUvolnenim(function(hrac: Player)
		local h = hry[hrac]
		if h then
			uklidit(h)
			hry[hrac] = nil
		end
	end)
	Sit.zprava("Prisery").OnServerEvent:Connect(function(hrac: Player, co: unknown, hodnota: unknown)
		if co == "sek" then
			sek(hrac, hodnota)
		elseif co == "okno" and hry[hrac] then
			hry[hrac].okno = hodnota == true
		end
	end)
	task.spawn(function()
		while true do
			task.wait(KROK)
			krok()
		end
	end)
end

return Prisery
