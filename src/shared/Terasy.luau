--!strict
-- Kopec na konci Farmlandu (napad autora N3, 20. 12.): dve terasy se skalni stenou, kamenne schody
-- v ceste uprostred a vrchol s mistem pro rozcesti. Tvar a vysky urcuje Shared.Obrys (TERASY, SCHODY,
-- VRCHOL, Obrys.vyska), tady se podle nich stavi dily. Vola to Systems/Ostrovy/Svet pri stavbe ostrova.
--   Rock     telo terasy ze skaly (koliduje, chodi se po nem)
--   Grass    travnata cepice terasy, 1 stud silna
--   GrassEdge   prvni dva study cepice u hrany, svetlejsi: shora (rezim stavby) je hrana terasy poznat
--   WallShade   tmavsi pruh travy tesne pod stenou (Obrys.POD_HRANOU): stin steny shora, stavba ho smi zakryt
--   Step     kamenny stupen schodu (0,5 studu vysoky, chodi se po nem bez skoku)
--   Ledge, LedgeMoss, LedgeBush, Vine   zarostle rimsy na stene a na bocni a zadni skale: jen na pohled,
--                nekoliduji. Na predni stene lezi az nad plotem stavby (NAD_PLOTEM), ktera u ni stoji zady.
-- Bastu vrcholu s plosinou rozcesti stavi Krajina.rozcesti (ForkBase, ForkDeck), tady jsou jen schody k ni.
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Studs = require(script.Parent.Studs)

local Terasy = {}
local rgb = Color3.fromRGB

local SKALA = rgb(124, 118, 110)
local SKALA_TMAVA = rgb(104, 98, 92)
local TRAVA = rgb(88, 176, 72)
local TRAVA_LEM = rgb(134, 208, 98) -- svetly lem na hrane terasy
local TRAVA_STIN = rgb(62, 138, 56) -- stin pod stenou
local LEM = 2 -- hloubka svetleho lemu (jeden radek dilu cepice)
-- Stavba smi stat zady u steny terasy (T46). Plot vybehu ma kuly 2,8 studu vysoke: rimsy a sliky predni
-- steny proto zacinaji az nad nim, jinak by prochazely plotem.
local NAD_PLOTEM = 2.9
local STUPEN = { rgb(168, 160, 148), rgb(150, 142, 132) }
local MECH = rgb(96, 164, 76)
local KER = rgb(70, 148, 60)
local KER_SVETLY = rgb(104, 184, 80)
local KVET = { rgb(255, 221, 120), rgb(255, 150, 170), rgb(255, 255, 255) }
local CEPICE = 1 -- tloustka travnate vrstvy na terase

local function ozdoba(p: BasePart): BasePart
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Lezi misto ve vyrezu schodu terasy `t`?
local function veVyrezu(t: { z: number, vyska: number }, x: number, z: number): boolean
	return math.abs(x) < Obrys.SCHODY.pul and z < t.z + Obrys.SCHODY.delka
end

-- Schody: stupne pres celou sirku vyrezu, kazdy saha od zeme pod schody az po svuj vrch
local function schody(rodic: Instance, povrch: CFrame, z0: number, delka: number, stupnu: number, odVysky: number, doVysky: number)
	local hloubka = delka / stupnu
	local sirka = Obrys.SCHODY.pul * 2
	for i = 1, stupnu do
		local vrch = odVysky + (doVysky - odVysky) * i / stupnu
		local spodek = odVysky - 0.5
		local cf = povrch * CFrame.new(0, (vrch + spodek) / 2, z0 + (i - 0.5) * hloubka)
		Studs.dil(rodic, "Step", cf, Vector3.new(sirka, vrch - spodek, hloubka), STUPEN[i % 2 + 1])
	end
end

-- Zarostle rimsy na stene terasy: skalni vystupky s mechem, kerem nebo kvetem a previsle sliky.
-- Vycnivaji nejvys Obrys.POD_HRANOU pred stenu a lezi v pasu nad plotem (NAD_PLOTEM) tesne pod hranou.
local function rimsy(rodic: Instance, povrch: CFrame, t: { z: number, vyska: number }, spodek: number, nahoda: Random)
	local vyskaSteny = t.vyska - spodek
	for _, strana in { -1, 1 } do
		local x = 9 + nahoda:NextNumber(0, 3)
		local poradi = 0
		while Obrys.uvnitr(1, strana * (x + 3), t.z + 2, 3) and Obrys.uvnitr(1, strana * (x + 3), t.z - 3, 3) do
			poradi += 1
			local sirka = nahoda:NextNumber(2.4, 4.4)
			local y = spodek + math.max(NAD_PLOTEM + 0.35, vyskaSteny - nahoda:NextNumber(0.55, 0.75))
			local ven = nahoda:NextNumber(0.6, 0.95)
			local cf = povrch * CFrame.new(strana * x, y, t.z - ven / 2)
			ozdoba(Studs.dil(rodic, "Ledge", cf, Vector3.new(sirka, 0.7, ven), if poradi % 2 == 0 then SKALA_TMAVA else SKALA))
			ozdoba(Studs.dil(rodic, "LedgeMoss", cf * CFrame.new(0, 0.45, 0), Vector3.new(sirka - 0.4, 0.2, ven), MECH)).CastShadow = false
			if poradi % 3 == 1 then
				ozdoba(Studs.dil(rodic, "LedgeBush", cf * CFrame.new(nahoda:NextNumber(-0.6, 0.6), 0.95, 0), Vector3.new(1.3, 0.8, ven), if poradi % 2 == 0 then KER else KER_SVETLY)).CastShadow = false
			elseif poradi % 3 == 2 then
				ozdoba(Studs.dil(rodic, "LedgeBush", cf * CFrame.new(nahoda:NextNumber(-0.8, 0.8), 0.75, 0), Vector3.new(0.5, 0.4, 0.5), KVET[poradi % #KVET + 1])).CastShadow = false
			end
			-- Slik visi z hrany terasy pres stenu, vedle rimsy
			local delka = math.min(nahoda:NextNumber(0.6, 1.4), vyskaSteny - NAD_PLOTEM)
			local vx = strana * (x + sirka / 2 + nahoda:NextNumber(1.2, 2.6))
			ozdoba(Studs.dil(rodic, "Vine", povrch * CFrame.new(vx, t.vyska - delka / 2 + 0.05, t.z - 0.15), Vector3.new(nahoda:NextNumber(0.7, 1.3), delka, 0.3), if poradi % 2 == 0 then KER_SVETLY else MECH)).CastShadow = false
			x += sirka + nahoda:NextNumber(6, 10)
		end
	end
end

-- Stin pod stenou terasy: tenky tmavsi pruh na zemi nizsi roviny, kde se stejne nestavi. Ve vyrezu schodu neni.
local function stin(rodic: Instance, povrch: CFrame, t: { z: number, vyska: number }, spodek: number)
	local hloubka = Obrys.POD_HRANOU
	for i = -math.ceil(Obrys.NEJVETSI / 4), math.ceil(Obrys.NEJVETSI / 4) - 1 do
		local x = (i + 0.5) * 4
		if math.abs(x) >= Obrys.SCHODY.pul and Obrys.uvnitr(1, x, t.z - hloubka / 2, 0) and not Obrys.vHore(x, t.z, 0) then
			local p = ozdoba(Studs.dil(rodic, "WallShade", povrch * CFrame.new(x, spodek + 0.04, t.z - hloubka / 2), Vector3.new(4, 0.08, hloubka), TRAVA_STIN))
			p.CastShadow = false
		end
	end
end

-- Zadni skala kopce (nad plazi za posledni terasou) je videt z mostu a z dalsich ostrovu: par zarostlych
-- rims a sliku i tam. konec(x) = kde skala ve sloupci x konci (nil = sloupec tam skalu nema).
local function rimsyZadni(rodic: Instance, povrch: CFrame, vyska: number, konec: (x: number) -> number?, nahoda: Random)
	local poradi = 0
	for i = -math.ceil(Obrys.NEJVETSI / 4), math.ceil(Obrys.NEJVETSI / 4) - 1 do
		local x = (i + 0.5) * 4
		local z = konec(x)
		-- Nahodu bereme vzdy, at vynechany sloupec neposune ostatni. U basty vrcholu a mostu je volno.
		local chci = nahoda:NextNumber() < 0.6
		local sirka = nahoda:NextNumber(2.2, 3.4)
		local y = nahoda:NextNumber(1.2, vyska - 1.6)
		local ven = nahoda:NextNumber(0.6, 0.95)
		local delka = nahoda:NextNumber(1.4, vyska * 0.5)
		local sirkaSliku = nahoda:NextNumber(0.7, 1.3)
		if not z or not chci or math.abs(x) < Obrys.VRCHOL.pul + 6 or Obrys.vHore(x, z, 2) then -- ve skale hory nic neroste
			continue
		end
		poradi += 1
		local cf = povrch * CFrame.new(x, y, z + ven / 2)
		ozdoba(Studs.dil(rodic, "Ledge", cf, Vector3.new(sirka, 0.7, ven), if poradi % 2 == 0 then SKALA_TMAVA else SKALA))
		ozdoba(Studs.dil(rodic, "LedgeMoss", cf * CFrame.new(0, 0.45, 0), Vector3.new(sirka - 0.4, 0.2, ven), MECH)).CastShadow = false
		if poradi % 3 == 1 then
			ozdoba(Studs.dil(rodic, "LedgeBush", cf * CFrame.new(0, 0.95, 0), Vector3.new(1.3, 0.8, ven), if poradi % 2 == 0 then KER else KER_SVETLY)).CastShadow = false
		elseif poradi % 3 == 2 then
			ozdoba(Studs.dil(rodic, "LedgeBush", cf * CFrame.new(0.4, 0.75, 0), Vector3.new(0.5, 0.4, 0.5), KVET[poradi % #KVET + 1])).CastShadow = false
		end
		if poradi % 2 == 1 then
			-- Slik visi z hrany pres skalu, ve stejnem sloupci vedle rimsy
			local vx = x + (if poradi % 4 == 1 then -1 else 1) * (2 - sirkaSliku / 2)
			ozdoba(Studs.dil(rodic, "Vine", povrch * CFrame.new(vx, vyska - delka / 2 + 0.05, z + 0.15), Vector3.new(sirkaSliku, delka, 0.3), if poradi % 4 == 1 then KER_SVETLY else KER)).CastShadow = false
		end
	end
end

-- Bocni skala kopce (nad plazi po stranach teras) je videt z plaze, z mola a ze sousednich ostrovu.
-- Telo terasy je ze sloupcu sirokych 4 study, kazdy konci tam, kde ostrov. Vnejsi bok sloupce je proto
-- videt od konce sousedniho sloupce (dal od stredu) po jeho vlastni konec: tam patri rimsy a sliky.
-- t = terasa, dole = vyska zeme pod jejim telem, strop = z, od ktereho nad ni stoji dalsi terasa
-- (slik tam nema hranu, ze ktere by visel), konec(x) = kde telo terasy ve sloupci x konci.
local function rimsyBocni(rodic: Instance, povrch: CFrame, t: { z: number, vyska: number }, dole: number, strop: number?, konec: (x: number) -> number?, nahoda: Random)
	local poradi = 0
	for _, strana in { -1, 1 } do
		for i = 3, math.ceil(Obrys.NEJVETSI / 4) do
			local x = strana * (i + 0.5) * 4
			local z1 = konec(x)
			if not z1 then
				continue
			end
			local bok = x + strana * 2
			local z = (konec(x + strana * 4) or t.z) + nahoda:NextNumber(0.4, 2.2)
			while z + 2.2 <= z1 - 0.3 do
				poradi += 1
				local delka = math.min(nahoda:NextNumber(2.2, 3.6), z1 - 0.3 - z)
				if Obrys.vHore(bok, z + delka, 2) then
					break -- dal uz je skala hory
				end
				local ven = nahoda:NextNumber(0.6, 0.95)
				local y = dole + nahoda:NextNumber(0.8, t.vyska - dole - 1.5)
				local cf = povrch * CFrame.new(bok + strana * ven / 2, y, z + delka / 2)
				ozdoba(Studs.dil(rodic, "Ledge", cf, Vector3.new(ven, 0.7, delka), if poradi % 2 == 0 then SKALA_TMAVA else SKALA))
				ozdoba(Studs.dil(rodic, "LedgeMoss", cf * CFrame.new(0, 0.45, 0), Vector3.new(ven, 0.2, delka - 0.4), MECH)).CastShadow = false
				if poradi % 3 == 1 then
					ozdoba(Studs.dil(rodic, "LedgeBush", cf * CFrame.new(0, 0.95, 0), Vector3.new(ven, 0.8, 1.3), if poradi % 2 == 0 then KER else KER_SVETLY)).CastShadow = false
				elseif poradi % 3 == 2 then
					ozdoba(Studs.dil(rodic, "LedgeBush", cf * CFrame.new(0, 0.75, 0.4), Vector3.new(0.5, 0.4, 0.5), KVET[poradi % #KVET + 1])).CastShadow = false
				end
				-- Slik visi z hrany terasy pres bok skaly, hned za rimsou
				local sirka = nahoda:NextNumber(0.7, 1.3)
				local visi = nahoda:NextNumber(1.2, (t.vyska - dole) * 0.55)
				local vz = z + delka + nahoda:NextNumber(0.5, 1.2) + sirka / 2
				if poradi % 2 == 1 and vz + sirka / 2 <= z1 - 0.2 and (not strop or vz + sirka / 2 < strop) then
					ozdoba(Studs.dil(rodic, "Vine", povrch * CFrame.new(bok + strana * 0.15, t.vyska - visi / 2 + 0.05, vz), Vector3.new(0.3, visi, sirka), if poradi % 4 == 1 then KER_SVETLY else KER)).CastShadow = false
				end
				z += delka + nahoda:NextNumber(4, 8)
			end
		end
	end
end

-- Postavi kopec ostrova. povrch = stred travy na jejim povrchu (jako Svet.postavitOstrov).
function Terasy.postavit(rodic: Instance, povrch: CFrame, index: number): Model
	local model = Instance.new("Model")
	model.Name = "Terasy"
	local nahoda = Random.new(7000 + index)
	local dosah = Obrys.NEJVETSI + Obrys.PLAZ + 2
	-- Mriz Studs.obrys ma radky po dvou studech na sudych z. Hrana na lichem z dostane mriz posunutou o 1.
	local function vrstva(jmeno: string, z0: number, uvnitr: (x: number, z: number) -> boolean, spodek: number, vrch: number, barva: Color3)
		local posun = z0 % 2
		Studs.obrys(model, jmeno, povrch * CFrame.new(0, 0, posun), function(x: number, z: number): boolean
			return uvnitr(x, z + posun)
		end, dosah, spodek, vrch, barva)
	end
	-- Dily terasy jsou kvadry 4 x 2 study a ptaji se na svuj stred. Aby pokryly kazde misto travy
	-- (Obrys.vyska tam pocita s terasou), sahaji o PRESAH dal nez trava: terasa konci skalou nad plazi.
	local PRESAH = 2.5
	local podPlazi = Config.OSTROV.VYSKA_PLAZE - Config.OSTROV.VYSKA_TRAVY - 2
	local spodek = 0
	for i, t in Obrys.TERASY do
		local dalsi = Obrys.TERASY[i + 1]
		-- Prvni telo stoji na plazi (u brehu presahuje travu), dalsi na tele nizsi terasy
		local telo = if i == 1 then podPlazi else spodek - CEPICE
		-- Telo saha i pod vyssi terasu (ta na nem stoji), cepice jen tam, kde je videt
		vrstva("Rock", t.z, function(x: number, z: number): boolean
			return z >= t.z and Obrys.uvnitr(1, x, z, -PRESAH) and not veVyrezu(t, x, z)
		end, telo, t.vyska - CEPICE, if i % 2 == 1 then SKALA else SKALA_TMAVA)
		vrstva("Grass", t.z, function(x: number, z: number): boolean
			return z >= t.z + LEM and (not dalsi or z < dalsi.z + 1) and Obrys.uvnitr(1, x, z, -PRESAH) and not veVyrezu(t, x, z)
		end, t.vyska - CEPICE, t.vyska, TRAVA)
		-- Prvni radek cepice u hrany je svetlejsi a pod stenou lezi stin: z nadhledu je videt, kde terasa konci
		vrstva("GrassEdge", t.z, function(x: number, z: number): boolean
			return z >= t.z and z < t.z + LEM and Obrys.uvnitr(1, x, z, -PRESAH) and not veVyrezu(t, x, z)
		end, t.vyska - CEPICE, t.vyska, TRAVA_LEM)
		stin(model, povrch, t, spodek)
		schody(model, povrch, t.z, Obrys.SCHODY.delka, Obrys.SCHODY.stupnu, spodek, t.vyska)
		rimsy(model, povrch, t, spodek, nahoda)
		spodek = t.vyska
	end
	-- Zadni skala: telo teras konci tam, kde ostrov (s presahem nad plaz). Vlastni nahoda, at rimsy vpredu zustanou.
	local horni = Obrys.TERASY[#Obrys.TERASY]
	rimsyZadni(model, povrch, horni.vyska, function(x: number): number?
		local z = horni.z
		if not Obrys.uvnitr(1, x, z + 1, -PRESAH) then
			return nil
		end
		while Obrys.uvnitr(1, x, z + 1, -PRESAH) do
			z += 2
		end
		return z
	end, Random.new(7100 + index))
	-- Boky kopce a zadni cela sloupcu nizsich teras (konci driv, nez zacina dalsi terasa): vlastni nahoda
	local function konecTela(t: { z: number, vyska: number }, x: number): number?
		local z = t.z
		if not Obrys.uvnitr(1, x, z + 1, -PRESAH) then
			return nil
		end
		while Obrys.uvnitr(1, x, z + 1, -PRESAH) do
			z += 2
		end
		return z
	end
	for i, t in Obrys.TERASY do
		local dalsi = Obrys.TERASY[i + 1]
		local dole = if i == 1 then 0 else Obrys.TERASY[i - 1].vyska
		if dalsi and i == 1 then
			rimsyZadni(model, povrch, t.vyska, function(x: number): number?
				local z = konecTela(t, x)
				return if z and z < dalsi.z then z else nil
			end, Random.new(7200 + index))
		end
		rimsyBocni(model, povrch, t, dole, if dalsi then dalsi.z else nil, function(x: number): number?
			return konecTela(t, x)
		end, Random.new(7300 + 10 * i + index))
	end
	-- Schody na vrchol: konci pod prednim okrajem plosiny rozcesti (Krajina.rozcesti)
	local vr = Obrys.VRCHOL
	schody(model, povrch, vr.schody, vr.hrana - vr.schody, vr.stupnu, spodek, vr.vyska)
	model.WorldPivot = povrch
	model.Parent = rodic
	return model
end

return Terasy
