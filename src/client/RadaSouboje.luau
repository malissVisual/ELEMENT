--!strict
-- Rada po prohranem souboji (24. 12.): co by hracovi opravdu pomohlo. Drive dostal mazlicek na nejvyssi
-- urovni radu "nakrm ho". Tady se z pravidel (Shared.Boj, Druhy, Utoky) odhadne, kolikrat dele vydrzi mazlicek
-- nez souper, a vybere se prvni vec, ktera to zmeni:
--   0. v tymu je volne misto nebo lepsi tym na soupere staci     -> dopln ho, vylihni dalsiho, Best team
--   1. zivlovy utok souper odolava a jinak je mazlicek dost silny -> pouzij Strike
--   2. dorust o uroven dve staci                                  -> nakrm ho
--   3. doma uz je mazlicek, ktery na soupere staci                -> vezmi toho
--   4. dorust staci, jen to bude delsi                            -> nakrm ho
--   5. mazlicek nema vyhodu zivlu a novy utok to nezachrani       -> ktery zivel (a druh) vzit
--   6. jeste muze rust a priblizi ho to                           -> nakrm ho
--   7. jinak utok z Training Dojo, ktery pomuze nejvic, nebo silnejsi krizenec
-- Od bodu 1 dal se pocita jen ten, kdo padl posledni, proti souperi, ktery ho porazil.
-- Odhad (prepis do Pythonu, 24. 12., 1300 dvojic mazlicek a etapa): pomer 0,9 odpovida asi 40 % vyher,
-- 1,0 asi 70 %, 1,1 asi 85 %. Cisla souboje se tu jen ctou, nic se neposila serveru.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Gemy = require(script.Parent.Gemy)

local RadaSouboje = {}

export type Naucene = { id: string, uroven: number }
export type Tvor = { id: number, druh: string, level: number, utoky: { [string]: number }?, sloty: { string }?, trenink: Trenink.Stupne? }
export type Rada = {
	co: "strike" | "krmit" | "rust" | "jiny" | "zivel" | "krizit" | "utok" | "znovu" | "doplnit" | "vylihnout" | "tym",
	druh: string, -- koho se rada tyka (portret)
	level: number, -- krmit: cilova uroven (rust: jeste nestaci, ale priblizi ho), jiny: uroven mazlicka
	zivly: { Druhy.Element }, -- zivly, ktere souperi ublizi nejvic
	utok: string?,
	uroven: number, -- uroven utoku po nauceni nebo vylepseni
}

local STACI = 1 -- pomer, od ktereho souboj spis vyjde
local VSECHNY: { Druhy.Element } = { "Voda", "Ohen", "Zeme", "Vzduch" }

local function nasobek(u: Utoky.Utok, druhA: Druhy.Druh, druhO: Druhy.Druh): number
	if u.zivel then
		return Boj.nasobekElementu({ u.zivel }, druhO.elementy)
	end
	return if u.vsechny then Boj.nasobekElementu(druhA.elementy, druhO.elementy) else 1
end

-- Poskozeni jednoho pouziti v nasobcich sily, vcetne horeni
local function sila(u: Utoky.Utok): number
	local soucet = Utoky.HORI_TAHU * (u.horeni or 0)
	for _, z in u.zasahy do
		soucet += z
	end
	return soucet
end

-- Kolikrat dele vydrzi mazlicek nez souper (vic nez 1 = spis vyhraje)
local function pomer(druh: Druhy.Druh, level: number, utoky: { Naucene }, souper: Boj.Bojovnik, patro: number, trenink: Trenink.Stupne?): number
	local jehoDruh = Druhy.najit(souper.druh)
	if not jehoDruh then
		return 0
	end
	local ja = Boj.bojovnik(druh, level, nil, trenink)
	-- Souper stridave dava zakladni a zivlovy utok, obcas svuj zvlastni
	local jeho = souper.sila * (1 + 1.25 * Boj.nasobekElementu(jehoDruh.elementy, druh.elementy)) / 2
	local idZvlastni = if Utoky.zapnuto() then Utoky.soupere(patro) else nil
	local zvlastni = if idZvlastni then Utoky.najit(idZvlastni) else nil
	if zvlastni then
		local dal = sila(zvlastni) * (if zvlastni.vsechny then 1 else 0.75) * nasobek(zvlastni, jehoDruh, druh) * souper.sila
		jeho += (dal - jeho) / (zvlastni.ceka + 1 / Utoky.SANCE_SOUPERE)
	end
	-- Mazlicek dava lepsi ze dvou vrozenych utoku a mezi nimi nabite naucene
	local zaklad = ja.sila * math.max(1, 1.25 * Boj.nasobekElementu(druh.elementy, jehoDruh.elementy))
	local dal, dostane = zaklad, jeho
	local function vydrz(d: number, j: number): number
		return (ja.maxZivoty / math.max(j, 1)) / (souper.maxZivoty / math.max(d, 1))
	end
	for _, n in utoky do
		local u = Utoky.najit(n.id)
		if not u then
			continue
		end
		local k = Utoky.nasobekUrovne(n.uroven)
		local casto = 1 / (u.ceka + 1)
		local rana = sila(u) * k * nasobek(u, druh, jehoDruh) * ja.sila
		if u.posila then
			rana += (u.posila - 1) * k * zaklad
		end
		local usetri = 0
		if u.stit then
			usetri += math.min(0.85, u.stit * (1 + (k - 1) / 2)) * jeho
		end
		if u.omraceni then
			usetri += u.omraceni * (1 + (k - 1) * 0.6) * jeho
		end
		if u.leceni then
			usetri += u.leceni * k * ja.maxZivoty
		end
		local d2, j2 = dal + (rana - zaklad) * casto, math.max(dostane - usetri * casto, jeho * 0.2)
		if vydrz(d2, j2) > vydrz(dal, dostane) then
			dal, dostane = d2, j2
		end
	end
	return vydrz(dal, dostane)
end

local function nauceneTvora(tvor: Tvor): { Naucene }
	local seznam: { Naucene } = {}
	if Utoky.zapnuto() then
		for _, n in Utoky.doSouboje(tvor.utoky, tvor.sloty) do
			table.insert(seznam, { id = n.id, uroven = n.uroven })
		end
	end
	return seznam
end

-- Utok, jehoz nauceni nebo vylepseni pomuze nejvic. Vraci ho, jeho novou uroven a pomer s nim.
local function nejlepsiUtok(druh: Druhy.Druh, level: number, utoky: { Naucene }, souper: Boj.Bojovnik, patro: number, trenink: Trenink.Stupne?): (string?, number, number)
	local vybrany: string? = nil
	local uroven, nejvic = 0, 0
	if not Utoky.zapnuto() then
		return nil, 0, 0
	end
	for _, u in Utoky.proDruh(druh) do
		local ostatni: { Naucene } = {}
		local ma = 0
		for _, n in utoky do
			if n.id == u.id then
				ma = n.uroven
			else
				table.insert(ostatni, n)
			end
		end
		local cena = Utoky.cena(u, ma + 1)
		if not cena or level < cena.level or (cena.gemy > 0 and not Gemy.videt()) then -- treti uroven az s jeskyni
			continue
		end
		-- S plnymi sloty novy utok nektery ze starych nahradi: zkusi se misto kazdeho
		local plno = #ostatni >= Utoky.SLOTU
		for misto = 1, if plno then #ostatni else 1 do
			local pokus = table.clone(ostatni)
			if plno then
				table.remove(pokus, misto)
			end
			table.insert(pokus, { id = u.id, uroven = ma + 1 })
			local p = pomer(druh, level, pokus, souper, patro, trenink)
			if p > nejvic then
				vybrany, uroven, nejvic = u.id, ma + 1, p
			end
		end
	end
	return vybrany, uroven, nejvic
end

-- ja, souper = stav ze zpravy Souboj. odolal = posledni zivlovy utok mel nevyhodu.
-- patro = 0, kdyz ho porazil pomocnik bez zvlastniho utoku. tvorove = mazlicci hrace, tym = id tech, kteri bojovali,
-- v poradi nastupu (posledni prave prohral), souperi = cely tym soupere.
function RadaSouboje.vybrat(ja: Utoky.Bojovnik, souper: Boj.Bojovnik, patro: number, odolal: boolean, tvorove: { Tvor }, tym: { number }, souperi: { Boj.Bojovnik }): Rada
	local bojoval = tym[#tym] or 0
	local MAX = Config.TVOROVE.MAX_LEVEL
	local zivly: { Druhy.Element } = {}
	local druh, jehoDruh = Druhy.najit(ja.druh), Druhy.najit(souper.druh)
	local function rada(co: any, id: string, level: number?, utok: string?, uroven: number?): Rada
		return { co = co, druh = id, level = level or ja.level, zivly = zivly, utok = utok, uroven = uroven or 1 }
	end
	if not druh or not jehoDruh then
		return rada("znovu", ja.druh)
	end
	for _, zivel in VSECHNY do
		if Boj.nasobekElementu({ zivel }, jehoDruh.elementy) > 1 then
			table.insert(zivly, zivel)
		end
	end
	local utoky: { Naucene } = {}
	for _, n in ja.utoky or {} do
		table.insert(utoky, { id = n.id, uroven = n.uroven })
	end
	local trenink: Trenink.Stupne? = nil
	for _, tvor in tvorove do
		if tvor.id == bojoval then
			trenink = tvor.trenink
		end
	end
	local ted = pomer(druh, ja.level, utoky, souper, patro, trenink)
	if odolal and ted >= STACI then
		return rada("strike", druh.id)
	end
	-- Volne misto v tymu pomuze nejvic. Prvni zkouska (jediny souper) ma jit s jednim mazlickem.
	if #tym > 0 and #tym < Boj.TYM and #souperi > 1 then
		local volny: Tvor? = nil
		for _, tvor in tvorove do
			if not table.find(tym, tvor.id) and Druhy.najit(tvor.druh) and (not volny or tvor.level > volny.level) then
				volny = tvor
			end
		end
		if volny then
			return rada("doplnit", volny.druh, volny.level)
		elseif #souperi > #tym then
			return rada("vylihnout", druh.id)
		end
	end
	-- Odhad tymu nezna utoky z doja: komu je mazlicek naucil, tomu by mohl poradit slabsi trojici
	local vycviceny = false
	for _, tvor in tvorove do
		if table.find(tym, tvor.id) and #nauceneTvora(tvor) > 0 then
			vycviceny = true
		end
	end
	local nejlepsi, odhad = Boj.nejlepsiTym(tvorove, souperi)
	if not vycviceny and odhad >= 0 and table.concat(nejlepsi, ",") ~= table.concat(tym, ",") then
		return rada("tym", druh.id)
	end

	local cil: number? = nil
	for level = ja.level + 1, MAX do
		if pomer(druh, level, utoky, souper, patro, trenink) >= STACI then
			cil = level
			break
		end
	end
	if cil and cil - ja.level <= 2 then
		return rada("krmit", druh.id, cil)
	end
	local jiny: Tvor? = nil
	local jeho = math.max(ted, STACI)
	for _, tvor in tvorove do
		local d = Druhy.najit(tvor.druh)
		if d and not table.find(tym, tvor.id) then
			local p = pomer(d, tvor.level, nauceneTvora(tvor), souper, patro, tvor.trenink)
			if p > jeho then
				jiny, jeho = tvor, p
			end
		end
	end
	if jiny then
		return rada("jiny", jiny.druh, jiny.level)
	end
	if cil then
		return rada("krmit", druh.id, cil)
	end

	-- Nejlepsi druh na nejvyssi urovni: krizenec, a kdyz staci zakladni druh s vyhodou, tak ten
	local krizenec, silaKrizence = "", 0
	local zakladni, silaZakladniho = "", 0
	for _, id in Druhy.PORADI do
		local d = Druhy.najit(id)
		if d and id ~= druh.id and Boj.nasobekElementu(d.elementy, jehoDruh.elementy) > 1 then
			local p = pomer(d, MAX, {}, souper, patro)
			if #d.elementy > 1 and p > silaKrizence then
				krizenec, silaKrizence = id, p
			elseif #d.elementy == 1 and p > silaZakladniho then
				zakladni, silaZakladniho = id, p
			end
		end
	end
	-- Druh, ktery ma hrac uz doma, neposilat znovu lihnout: staci ho vychovat
	local function poridit(co: any, id: string): Rada
		local d = Druhy.najit(id)
		local mam: Tvor? = nil
		for _, tvor in tvorove do
			if tvor.druh == id and tvor.id ~= bojoval and (not mam or tvor.level > mam.level) then
				mam = tvor
			end
		end
		if not mam or not d then
			return rada(co, id)
		elseif mam.level >= MAX then
			return if table.find(tym, mam.id) then rada(co, id) else rada("jiny", id, mam.level)
		end
		for level = mam.level + 1, MAX do
			if pomer(d, level, nauceneTvora(mam), souper, patro, mam.trenink) >= STACI then
				return rada("krmit", id, level)
			end
		end
		return rada("rust", id, MAX)
	end
	local utok, uroven, sUtokem = nejlepsiUtok(druh, ja.level, utoky, souper, patro, trenink)
	local nejlip = math.max(ted, sUtokem)
	if nejlip < 0.95 and Boj.nasobekElementu(druh.elementy, jehoDruh.elementy) <= 1 then
		if silaZakladniho >= STACI then
			return poridit("zivel", zakladni)
		elseif krizenec ~= "" and silaKrizence > nejlip then
			return poridit("krizit", krizenec)
		end
	end
	if ja.level < MAX then
		local dospely = pomer(druh, MAX, utoky, souper, patro, trenink)
		if dospely >= 0.8 and dospely >= sUtokem then
			return rada("rust", druh.id, MAX)
		end
	end
	if utok and sUtokem > ted and sUtokem >= silaKrizence * 0.8 then
		return rada("utok", druh.id, nil, utok, uroven)
	elseif krizenec ~= "" and silaKrizence > ted * 1.05 then
		return poridit("krizit", krizenec)
	elseif utok and sUtokem > ted then
		return rada("utok", druh.id, nil, utok, uroven)
	elseif ja.level < MAX then
		return rada("rust", druh.id, ja.level + 1)
	end
	return rada("znovu", druh.id)
end

return RadaSouboje
