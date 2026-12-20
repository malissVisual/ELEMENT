--!strict
-- Pisen dvou brehu (pokus S2): dva hraci, nebo hrac a vodni kolo, slozi kroky po deskach melodii o trech znacich.
-- Prvni hrac urci dva znaky, druhy je zopakuje a prida treti, prvni pak zahraje vsechny tri.
-- Poradi, role, ucastniky i dokonceni drzi server. Krok se pocita podle skutecne polohy postavy.
-- Stav kola je v atributech modelu Harbor, takze ho vidi vsichni vcetne tech, kdo prisli pozdeji.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Molo = require(ReplicatedStorage.Shared.Molo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Pisen = {}

local KERAMIKA = Color3.fromRGB(246, 232, 198)
local MED = Color3.fromRGB(57, 142, 137)
local KORAL = Color3.fromRGB(237, 101, 75)

local TAH_KOLA = 1.1 -- sekundy mezi znaky, ktere hraje vodni kolo
local CEKANI = 10 -- po teto necinnosti muze spoluhrac nechat dohrat kolo
local KONEC_NECINNOSTI = 60 -- po teto necinnosti kolo skonci bez zapisu
local UKAZAT_VYSLEDEK = 8 -- jak dlouho zustane hotova melodie na tabuli
local NAPOVEDA_PO = 3 -- po kolika sekundach se rozsviti okraj dalsi spravne desky
local KOLO_NEJDELE = 180 -- cele kolo smi trvat nejvys tolik sekund (molo je spolecne)
local PREDNOST = 5 -- tolik sekund po konci kola maji prednost hraci, kteri v nem nebyli
local PAUZA_VLAJKY = 1 -- nejkratsi doba mezi dvema zmenami vzoru (prestavuje se clun i vlajka)
-- Hlasy: 1 = vedouci, 2 = druhy hrac, 3 = vodni kolo, 0 = tlumene klapnuti (spatna deska)

type Faze = "volba" | "odpoved" | "zaver" | "hotovo"
type Kolo = {
	vedouci: Player?, -- nil = odesel, jeho cast dohraje vodni kolo
	druhy: Player?, -- nil = odpovida vodni kolo
	faze: Faze,
	rada: { string },
	krok: number, -- kolik znaku uz v teto fazi zaznelo
	naposled: number, -- os.clock() posledniho postupu
	koloHraje: boolean, -- tuhle fazi hraje vodni kolo
	dalsiTah: number, -- kdy kolo zahraje dalsi znak
	stoji: string?, -- deska, na ktere hrajici hrac prave stoji (dalsi krok az po opusteni)
	dohral: { [Player]: boolean }, -- kdo svou cast zahral vlastnimi kroky
	zacatek: number, -- os.clock() zacatku kola
	zastoupen: Player?, -- za koho na zadost spoluhrace dohrava kolo (o zapis neprijde, dokud je na mole)
}

local pristav: Model
local kolo: Kolo? = nil
local cisloKola = 0
local cisloTonu = 0
local minuleRole: { vedouci: Player?, druhy: Player? } = {}
local uvolneno = 0 -- os.clock(), kdy skoncilo posledni kolo
local zmenaVlajky: { [Player]: number } = {}
local svitici: { [string]: number } = {} -- deska -> cislo posledniho rozsviceni
local napoveda: string? = nil

local function poloha(hrac: Player): Vector3?
	local postava = hrac.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not clovek or clovek.Health <= 0 or hrac.Parent ~= Players then
		return nil
	end
	return postava:GetPivot().Position
end

local function naMole(hrac: Player?): boolean
	local bod = hrac and poloha(hrac)
	return bod ~= nil and Molo.jeNaMole(bod)
end

local function herec(k: Kolo): Player?
	if k.koloHraje or k.faze == "hotovo" then
		return nil
	end
	return if k.faze == "odpoved" then k.druhy else k.vedouci
end

-- Zapise stav kola do atributu (klient podle nich kresli panel, kameru a zvuk)
-- noviVzor a dohrali (seznamy UserId) se meni jen na zacatku a na konci kola.
local function ukazat(noviVzor: string?, dohrali: string?)
	local k = kolo
	local hraje = k and herec(k)
	pristav:SetAttribute("Kolo", cisloKola)
	pristav:SetAttribute("Faze", if k then k.faze else "")
	pristav:SetAttribute("Rada", if k then table.concat(k.rada, ",") else "")
	pristav:SetAttribute("Krok", if k then k.krok else 0)
	pristav:SetAttribute("Vedouci", if k and k.vedouci then k.vedouci.UserId else 0)
	pristav:SetAttribute("Druhy", if k and k.druhy then k.druhy.UserId else 0)
	pristav:SetAttribute("Hraje", if hraje then hraje.UserId elseif k and k.koloHraje and k.faze ~= "hotovo" then -1 else 0)
	pristav:SetAttribute("Ceka", false)
	if noviVzor then
		pristav:SetAttribute("NovyVzor", noviVzor)
	end
	if dohrali then
		pristav:SetAttribute("Dohral", dohrali)
	end
	local tabule = pristav:FindFirstChild("Board")
	local napis = tabule and tabule:FindFirstChild("Rada", true)
	if napis and napis:IsA("TextLabel") then
		napis.Text = Molo.znaky(if k then k.rada else {})
	end
end

-- Rozsviti desku a rekne klientum, at zahraji ton
local function zaznit(id: string, hlas: number)
	cisloTonu += 1
	pristav:SetAttribute("Ton", `{cisloTonu}|{id}|{hlas}`)
	if hlas == 0 then
		return
	end
	local deska = pristav:FindFirstChild("Plate_" .. id)
	if not deska or not deska:IsA("BasePart") then
		return
	end
	local moje = cisloTonu
	svitici[id] = moje
	deska.Color = KORAL
	deska.Material = Enum.Material.Neon
	task.delay(0.7, function()
		if svitici[id] == moje then
			deska.Color = KERAMIKA
			deska.Material = Enum.Material.SmoothPlastic
		end
	end)
end

local function ukazatNapovedu(id: string?)
	if napoveda == id then
		return
	end
	for _, deska in Molo.DESKY do
		local okraj = pristav:FindFirstChild("Edge_" .. deska.id)
		if okraj and okraj:IsA("BasePart") then
			okraj.Color = if deska.id == id then KORAL else MED
			okraj.Material = if deska.id == id then Enum.Material.Neon else Enum.Material.Metal
		end
	end
	napoveda = id
end

local function zrusit()
	local k = kolo
	if k and k.faze ~= "hotovo" then
		-- Kolo skoncilo bez melodie: i tak si pamatujeme, kdo hral, kvuli prednosti pro ostatni
		minuleRole = { vedouci = k.vedouci, druhy = k.druhy }
		uvolneno = os.clock()
	end
	kolo = nil
	ukazatNapovedu(nil)
	ukazat()
end

-- Co o melodiich hrace vidi klient (vlajka, okno Sails, panel na mole)
local function ukazatHrace(hrac: Player, data: Data.DataHrace)
	hrac:SetAttribute("Vzor", data.vzor)
	hrac:SetAttribute("Cil", data.cil)
	hrac:SetAttribute("Melodie", table.concat(data.melodie, ";"))
	hrac:SetAttribute("Melodii", #data.melodie)
end
Pisen.ukazatHrace = ukazatHrace

-- Zapise dokoncenou melodii hraci. Vraci true, kdyz ji jeste nemel.
local function zapsat(hrac: Player, klic: string): boolean
	local data = Data.data(hrac)
	if not data or hrac.Parent ~= Players then
		return false
	end
	local nova = table.find(data.melodie, klic) == nil
	if nova then
		table.insert(data.melodie, klic)
		if data.vzor == "" then
			data.vzor = klic
		end
		if data.cil == klic then
			data.cil = ""
		end
		Data.zmeneno(hrac)
	end
	ukazatHrace(hrac, data)
	return nova
end

-- Vyber vzoru na vlajku (jen z dohranych melodii) a pristiho cile (jen z chybejicich)
local function plachta(hrac: Player, co: unknown, klic: unknown)
	local data = Tvorove.prijmout(hrac)
	-- Nejdelsi klic melodie ma 20 znaku; delsi text se ani nezacne delit
	if not data or typeof(klic) ~= "string" or #klic > 32 or not Molo.rada(klic) then
		return
	end
	local mam = table.find(data.melodie, klic) ~= nil
	if co == "vzor" and mam and data.vzor ~= klic then
		local ted = os.clock()
		if ted - (zmenaVlajky[hrac] or 0) < PAUZA_VLAJKY then
			return
		end
		zmenaVlajky[hrac] = ted
		data.vzor = klic
	elseif co == "cil" and not mam then
		data.cil = if data.cil == klic then "" else klic
	else
		return
	end
	Data.zmeneno(hrac)
	ukazatHrace(hrac, data)
end

local function dokoncit(k: Kolo)
	local klic = Molo.klic(k.rada)
	local novi = {}
	local dohrali = {}
	for hrac in k.dohral do
		table.insert(dohrali, tostring(hrac.UserId))
		if zapsat(hrac, klic) then
			table.insert(novi, tostring(hrac.UserId))
		end
	end
	minuleRole = { vedouci = k.vedouci, druhy = k.druhy }
	uvolneno = os.clock()
	k.faze = "hotovo"
	k.koloHraje = false
	k.naposled = os.clock()
	ukazatNapovedu(nil)
	ukazat(table.concat(novi, ","), table.concat(dohrali, ","))
end

-- Prejde do dalsi faze a urci, jestli ji hraje hrac, nebo kolo
local function dalsiFaze(k: Kolo)
	local ted = os.clock()
	k.faze = if k.faze == "volba" then "odpoved" else "zaver"
	k.krok = 0
	k.naposled = ted
	k.dalsiTah = ted + TAH_KOLA
	local hraje = if k.faze == "odpoved" then k.druhy else k.vedouci
	k.zastoupen = nil
	k.koloHraje = hraje == nil
	local bod = hraje and poloha(hraje)
	k.stoji = bod and Molo.deskaNa(bod)
	ukazatNapovedu(nil)
	ukazat()
end

-- Dalsi znak, ktery ma ted zaznit (nil = hrac si vybira sam)
local function ocekavany(k: Kolo): string?
	if k.faze == "odpoved" and k.krok < 2 then
		return k.rada[k.krok + 1]
	elseif k.faze == "zaver" then
		return k.rada[k.krok + 1]
	end
	return nil
end

-- Zahraje jeden znak (hrac krokem, kolo tahem). Vraci false, kdyz znak do melodie nepatri.
local function zahrat(k: Kolo, id: string, hlas: number, kdo: Player?): boolean
	if k.faze == "volba" then
		if k.rada[#k.rada] == id then
			return false
		end
		table.insert(k.rada, id)
		zaznit(id, hlas)
		if #k.rada == 2 then
			dalsiFaze(k)
			return true
		end
	elseif k.faze == "odpoved" then
		local chci = ocekavany(k)
		if (chci and chci ~= id) or (not chci and k.rada[2] == id) then
			return false
		end
		k.krok += 1
		zaznit(id, hlas)
		if not chci then
			table.insert(k.rada, id)
			local komu = kdo or k.zastoupen
			if komu and naMole(komu) then
				k.dohral[komu] = true
			end
			dalsiFaze(k)
			return true
		end
	elseif k.faze == "zaver" then
		if ocekavany(k) ~= id then
			return false
		end
		k.krok += 1
		zaznit(id, hlas)
		if k.krok == Molo.DELKA_MELODIE then
			local komu = kdo or k.zastoupen
			if komu and naMole(komu) then
				k.dohral[komu] = true
			end
			dokoncit(k)
			return true
		end
	else
		return false
	end
	k.naposled = os.clock()
	ukazat()
	return true
end

-- Tah vodniho kola: zopakuje, co uz zaznelo. Kde je volba, vybere nahodne,
-- treti znak ale prednostne tak, aby hraci vznikla melodie, kterou jeste nema.
local function tahKola(k: Kolo)
	local id = ocekavany(k)
	if not id then
		local posledni = k.rada[#k.rada]
		local moznosti = {}
		local nove = {}
		local hrac = k.vedouci or k.druhy
		local data = if hrac and #k.rada == 2 then Data.data(hrac) else nil
		for _, deska in Molo.DESKY do
			if deska.id ~= posledni then
				table.insert(moznosti, deska.id)
				local klic = data and Molo.klic({ k.rada[1], k.rada[2], deska.id })
				if data and klic == data.cil then
					-- Hrac si tenhle konec vybral jako cil
					nove = { deska.id }
					break
				elseif data and klic and not table.find(data.melodie, klic) then
					table.insert(nove, deska.id)
				end
			end
		end
		if #nove > 0 then
			moznosti = nove
		end
		id = moznosti[math.random(#moznosti)]
	end
	k.dalsiTah = os.clock() + TAH_KOLA
	zahrat(k, id, 3, nil)
end

local function tik()
	local k = kolo
	if not k then
		return
	end
	local ted = os.clock()
	if k.faze == "hotovo" then
		if ted - k.naposled >= UKAZAT_VYSLEDEK then
			zrusit()
		end
		return
	end
	if ted - k.zacatek >= KOLO_NEJDELE then
		zrusit() -- molo je spolecne: jedno kolo ho nesmi drzet donekonecna
		return
	end
	-- Kdo odesel z mola nebo ze hry, toho cast prevezme kolo
	local odesel = false
	if k.vedouci and not naMole(k.vedouci) then
		k.vedouci = nil
		odesel = true
	end
	if k.druhy and not naMole(k.druhy) then
		k.druhy = nil
		odesel = true
	end
	if not k.vedouci and k.druhy and k.faze == "volba" then
		-- Vedouci odesel driv, nez urcil zacatek: vedeni prevezme druhy hrac, zahrany znak zustava
		k.vedouci, k.druhy = k.druhy, nil
		k.naposled = ted
		local bod = k.vedouci and poloha(k.vedouci)
		k.stoji = bod and Molo.deskaNa(bod)
	end
	if not k.vedouci and not k.druhy then
		zrusit()
		return
	end
	if odesel then
		-- At ostatni hned vidi uvolnene misto (Join) a kdo ted hraje
		ukazat()
	end
	if not k.koloHraje and not herec(k) then
		k.koloHraje = true
		k.dalsiTah = ted + TAH_KOLA
		ukazat()
	end
	if k.koloHraje then
		if ted >= k.dalsiTah then
			tahKola(k)
		end
		return
	end
	local hraje = herec(k)
	local bod = hraje and poloha(hraje)
	if not hraje or not bod then
		return
	end
	local deska = Molo.deskaNa(bod)
	if deska ~= k.stoji then
		k.stoji = deska
		if deska and not zahrat(k, deska, if hraje == k.vedouci then 1 else 2, hraje) then
			zaznit(deska, 0)
		end
		if kolo ~= k or k.faze == "hotovo" then
			return
		end
	end
	local ticho = ted - k.naposled
	if ticho >= KONEC_NECINNOSTI then
		zrusit()
		return
	end
	ukazatNapovedu(if ticho >= NAPOVEDA_PO then ocekavany(k) else nil)
	local ceka = ticho >= CEKANI and k.vedouci ~= nil and k.druhy ~= nil
	if pristav:GetAttribute("Ceka") ~= ceka then
		pristav:SetAttribute("Ceka", ceka)
	end
end

local function noveKolo(vedouci: Player, druhy: Player?)
	local ted = os.clock()
	cisloKola += 1
	local bod = poloha(vedouci)
	kolo = {
		vedouci = vedouci,
		druhy = druhy,
		faze = "volba",
		rada = {},
		krok = 0,
		naposled = ted,
		koloHraje = false,
		dalsiTah = ted + TAH_KOLA,
		stoji = bod and Molo.deskaNa(bod),
		dohral = {},
		zacatek = ted,
	}
	-- Cil vedouciho vidi i spoluhrac, ktery vybira konec
	local data = Data.data(vedouci)
	pristav:SetAttribute("Cil", if data then data.cil else "")
	ukazatNapovedu(nil)
	ukazat("", "")
end

local function zprava(hrac: Player, co: unknown)
	if not Tvorove.prijmout(hrac) or not naMole(hrac) then
		return
	end
	local k = kolo
	if co == "hrat" then
		if k and k.faze ~= "hotovo" then
			return
		end
		-- Kdo prave dohral, necha chvili prednost hracum, kteri na mole cekaji
		local minuly = minuleRole
		if (minuly.vedouci == hrac or minuly.druhy == hrac) and os.clock() - uvolneno < PREDNOST then
			for _, jiny in Players:GetPlayers() do
				if jiny ~= minuly.vedouci and jiny ~= minuly.druhy and naMole(jiny) then
					return
				end
			end
		end
		-- Again prohodi role: kdo minule odpovidal, ted zacina
		if k and minuly.vedouci == hrac and minuly.druhy and naMole(minuly.druhy) then
			noveKolo(minuly.druhy, hrac)
		elseif k and minuly.druhy == hrac and minuly.vedouci and naMole(minuly.vedouci) then
			noveKolo(hrac, minuly.vedouci)
		else
			noveKolo(hrac, nil)
		end
	elseif co == "pridat" then
		if k and k.faze == "volba" and not k.druhy and k.vedouci ~= hrac then
			k.druhy = hrac
			ukazat()
		end
	elseif co == "kolo" then
		-- Spoluhrac prestal hrat: druhy ucastnik muze nechat jeho cast dohrat kolo
		if not k or k.faze == "hotovo" or k.koloHraje then
			return
		end
		local hraje = herec(k)
		local ucastnik = hrac == k.vedouci or hrac == k.druhy
		if ucastnik and hraje ~= hrac and os.clock() - k.naposled >= CEKANI then
			k.zastoupen = hraje
			k.koloHraje = true
			k.dalsiTah = os.clock() + 0.5
			ukazatNapovedu(nil)
			ukazat()
		end
	end
end

function Pisen.init()
	Data.poNacteni(ukazatHrace)
end

function Pisen.start()
	Players.PlayerRemoving:Connect(function(hrac)
		zmenaVlajky[hrac] = nil
		-- Role z minuleho kola nedrzi hrace, ktery odesel
		if minuleRole.vedouci == hrac then
			minuleRole.vedouci = nil
		end
		if minuleRole.druhy == hrac then
			minuleRole.druhy = nil
		end
	end)
	pristav = workspace:WaitForChild("Harbor") :: Model
	ukazat("", "")
	Sit.zprava("Pisen").OnServerEvent:Connect(zprava)
	Sit.zprava("Plachta").OnServerEvent:Connect(plachta)
	local naposled = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		if ted - naposled >= 0.1 then
			naposled = ted
			tik()
		end
	end)
end

return Pisen
