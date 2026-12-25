--!strict
-- Mazlicci se ve svem habitatu prochazeji (zadani autora 19. 12.). Jen pohled na klientovi:
-- server stavi modely Tvor_<id> ve slozce Habitat_<id> a v atributech slozky rika, kde je podlaha
-- (Podlaha) a jak daleko od stredu se smi chodit (Vybeh). Nic se neposila ani neuklada.
-- Kdyz hrac prijde blizko, mazlicek k nemu dobehne k plotu, zamava a chvili se na nej diva (spici se
-- napred protahne). Potom si zije dal a hrace jen sleduje ocima. Skok pri pozdravu dela Pozdrav, ktery
-- hybe vnitrnim modelem Vzhled vzhledem k vnejsimu (ten se pri tom smi dal otacet).
-- Sam si obcas sedne, protahne se, otrepe nebo usne; dva sousede si hraji na honenou nebo skacou.
-- Vyrazy a pozy kresli client/PohybMazlicka (zij).
-- Vybaveni vybehu (24. 12., mista dava shared/Vybehy v atributech modelu Home): po nakrmeni bezi k misce, obcas
-- si dojde zakousnout sam nebo strka do hracky, unaveny zivne a jde spat ke dverim domecku. Dva sousede si
-- hracku posilaji. Hracku a misku hybe Controllers/VybehyZivot, malickosti zivlu kresli client/ZivelMazlicka.
-- Kdyz server model postavi znovu (krmeni zvedlo uroven, pribyl soused, vybeh se vylepsil), mazlicek
-- zustane stat tam, kde byl: polohu si pamatujeme podle jmena a novy model se na ni vrati.
-- Vybeh mimo zaber kamery (client/Zaber) zije dal, jen po KROK_MIMO a bez pozy: poloha, hra i krmeni bezi. Jakmile
-- ho kamera zabere, dostane jeste pred vykreslenim spravnou polohu i pozu, bez prolinani z te stare.
-- Atribut Rezie (os.clock(), do kdy) na modelu Tvor_<id>: po tu dobu mazlickem hybe nekdo jiny
-- (Controllers/Krmeni pri krmeni a dorustani), tady jen stoji a dycha.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Jmenovky = require(script.Parent.Parent.Jmenovky)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Sceny = require(script.Parent.Parent.Sceny)
local Zaber = require(script.Parent.Parent.Zaber)
local ZivelMazlicka = require(script.Parent.Parent.ZivelMazlicka)
local DenNoc = require(script.Parent.DenNoc)
local VybehyZivot = require(script.Parent.VybehyZivot)

local Prochazka = {}

-- Hra dvou sousedu: napred vyzva, pak honena (v pulce se role vymeni) nebo skakani, nakonec radost
-- (domov = hraji si s hrackou vybehu: a do ni strka, b ji vraci; kop = kdy a strci priste, 0 = jeste jdou na mista)
type Hra = { a: Model, b: Model, honena: boolean, od: number, konec: number, domov: Model?, kop: number, kopnuto: number, cyklus: number }

-- Kam se mazlicek vypravil. x, z = kde bude stat, smer = kam se tam otoci
type Vec = "miska" | "hracka" | "domecek"
type Navsteva = {
	druh: Vec,
	domov: Model,
	x: number,
	z: number,
	smer: number,
	od: number,
	radost: boolean, -- bezi k misce po nakrmeni
	tam: boolean, -- uz dosel
	konec: number,
	kop: number, -- hracka: kdy strci priste a kolikrat jeste
	kopu: number,
}
type Mista = { domov: Model, veci: { [string]: Vector3 } }

type Chuze = {
	x: number, -- kde mazlicek je (od stredu podlahy)
	z: number,
	cilX: number,
	cilZ: number,
	smer: number, -- kam se diva (uhel kolem Y)
	ceka: number, -- os.clock(), do kdy stoji
	krok: number, -- faze kroku podle ujite vzdalenosti
	rychlost: number, -- jak rychle prave jde; rozchazi se a zastavuje postupne
	toceni: number, -- a jak rychle se otaci (radianu za sekundu)
	kostra: Pohyb.Kostra?,
	podlaha: CFrame, -- podlaha, pro kterou stav plati (po prestavbe habitatu zacina znovu)
	polomer: number, -- polovina pudorysu modelu (server ji dava do atributu Polomer)
	naposled: number, -- os.clock(), kdy se s nim naposled pocitalo
	cinnost: string?, -- co dela, kdyz stoji (nalada z PohybMazlicka)
	pozorDo: number, -- do kdy se venuje hraci
	vyrazi: number, -- kdy se k nemu rozbehne
	kPlotu: boolean, -- prave k nemu bezi
	pozdravil: number, -- kdy se mu venoval naposled
	uHrace: number, -- kdy byl hrac naposled blizko
	hra: Hra?,
	skokOd: number,
	nadZemi: number,
	zzz: number, -- kdy vyleti dalsi "z"
	tuli: Model?, -- postava, ktera ho hladi (Controllers/Prani)
	tuliOd: number,
	tuliDo: number,
	uPlotuDo: number, -- bliz k postave ho plot nepusti: do te doby uz zustane, kde stoji
	naklon: number, -- naklon tela pri mazleni
	navsteva: Navsteva?,
	vybrat: boolean, -- az doodpociva, vybere si, kam pujde
	unaveny: boolean, -- zivnul a chce jit spat domu
	poKrmeni: number, -- kdy po krmeni vyrazi k misce (0 = nekrmil ho nikdo)
	vznosOd: number, -- vzdusny mazlicek se vznesl
	nalada: string?, -- posledni nalada a od kdy trva (plyne i mimo zaber, kdy se poza nekresli)
	naladaOd: number,
	mimo: boolean, -- naposled se pocital bez pozy
}

local RYCHLOST = 2.4 -- studu za sekundu
local OTACENI = 5 -- jak rychle se otaci (vyssi = rychleji)
local BEH = 5 -- k hraci a pri honene
local BLIZKO = 17 -- kdyz je hrac takhle blizko, mazlicek ho pribehne pozdravit (Pozdrav zdravi do 14 studu)
local POZOR = 5.5 -- jak dlouho se mu venuje
local ZNOVU = 35 -- kdyz hrac zustava, prijde se znovu podivat
local SKOK_TRVA = 0.42
local DOHLED_HER = 60 -- dal od kamery si sousede nehraji
local DOHLED = 170 -- dal od kamery se nic nehybe
-- Blizky vybeh se hybe v kazdem snimku, jinak mazlicci cukaji. Dal od kamery (a dal nez 40 studu od postavy)
-- staci kazdy druhy snimek a jeste dal kazdy ctvrty.
local STREDNE, ZDALEKA = 60, 90
local KROK_MIMO = 1 / 6 -- jak casto se pocita vybeh, ktery kamera nezabira
local BEH_VEDLE = 9 -- s hracem podel plotu (prani behat)
local TULENI_DAL = 26 -- dal od mazlicka uz postavu nesleduje
local CESTA_NEJDEL = 9 -- kdyz za tolik sekund k misce nebo hracce nedojde, necha to byt
local VZNOS_TRVA = 1.8
local NAVAZAT = 0.6 -- model postaveny znovu do teto doby navaze na polohu predchoziho

local hrac = Players.LocalPlayer
-- Uklizi se v uklidit(): stav drzi kostru a ta dily modelu, slaby klic by sam nezmizel nikdy
local chuze: { [Model]: Chuze } = {}
-- Posledni stav kazdeho mazlicka podle cesty ve svete (ostrov, vybeh, id): prezije vymenu modelu
local pamet: { [string]: Chuze } = {}
local nahoda = Random.new()
-- Kdo si preje behat a s kym (Controllers/Prani): mazlicek bezi podel plotu soubezne s postavou
local behaS: { [Model]: Model } = {}
-- Vybaveni vybehu podle slozky Habitat_<id>, obnovuje ho najitVybehy
local vybaveni: { [Instance]: Mista } = {}
local MISTA = { miska = "Misto_Miska", hracka = "Misto_Hracka", domecek = "Misto_Domecek" }

-- Nejkratsi rozdil dvou uhlu
local function rozdil(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

local function novyCil(stav: Chuze, vybeh: number)
	stav.cilX = nahoda:NextNumber(-vybeh, vybeh)
	stav.cilZ = nahoda:NextNumber(-vybeh, vybeh - 1.8) -- pred kulisami zadniho plotu
end

-- Odstup dvou mazlicku je soucet jejich polomeru (mlade 0,6 az 0,8 studu, dospely az 2,2).
-- Kridla se smeji trochu prekryt, proto jen 85 %.
local ODSTUP = 0.85
local VEJDE_SE = 1.1 -- do tohoto polomeru se mazlicek vejde do domecku
local POLOMER = 1.6 -- kdyz model polomer nema (zalozni vzhled)

local function jeNoc(): boolean
	return DenNoc.noc() > 0.9
end

-- Kde u veci stat. Miska a hracka: celem k plotu, tlamou u ni. Domecek: zady ve dverich (velky pred nimi).
local function stanoviste(druh: Vec, misto: Vector3, polomer: number, vybeh: number): (number, number)
	local x, z = misto.X, misto.Z
	if druh == "domecek" then
		local dal = 1 + polomer * (if polomer < 1.1 then 0.6 else 0.9)
		x += 1.65 - math.sin(misto.Y) * dal -- stred domecku je 1,65 studu za mistem (shared/Vybehy)
		z += -1.65 - math.cos(misto.Y) * dal
	else
		z += polomer - (if druh == "miska" then 1.4 else 0.6)
	end
	-- Maly mazlicek smi k misce o kousek bliz k plotu, nez kam se bezne chodi
	return math.clamp(x, -vybeh, vybeh), math.clamp(z, -vybeh - 0.7, vybeh - 1.8)
end

-- Vypravi mazlicka k misce, hracce nebo domecku. false = vybeh ji nema nebo je u ni plno.
local function vypravit(model: Model, stav: Chuze, druh: Vec, vybeh: number, sousede: { Model }, ted: number, radost: boolean): boolean
	local slozka = model.Parent
	local v = if slozka then vybaveni[slozka] else nil
	local misto = v and v.veci[druh]
	if not v or not misto or not v.domov.Parent then
		return false
	end
	local x, z = stanoviste(druh, misto, stav.polomer, vybeh)
	for _, soused in sousede do
		local jiny = if soused ~= model then chuze[soused] else nil
		if jiny then
			local mez = ((stav.polomer + jiny.polomer) * ODSTUP) ^ 2
			local jeho = jiny.navsteva
			if (jiny.x - x) ^ 2 + (jiny.z - z) ^ 2 < mez or (jeho and (jeho.x - x) ^ 2 + (jeho.z - z) ^ 2 < mez) then
				return false
			end
		end
	end
	stav.navsteva = {
		druh = druh, domov = v.domov, x = x, z = z, smer = misto.Y, od = ted, radost = radost, tam = false, konec = 0, kop = 0, kopu = 0,
	}
	stav.cilX, stav.cilZ = x, z
	stav.cinnost = nil
	stav.vybrat = false
	return true
end

-- Dosel na misto: jak dlouho tam zustane
local function usaditU(n: Navsteva, ted: number)
	n.tam = true
	if n.druh == "miska" then
		local doba = if n.radost then 4.3 else 3.4
		n.konec = ted + doba
		VybehyZivot.jist(n.domov, doba)
	elseif n.druh == "hracka" then
		n.kop = ted + 0.35
		n.kopu = nahoda:NextInteger(2, 4)
	else
		n.konec = ted + (if jeNoc() then nahoda:NextNumber(20, 36) else nahoda:NextNumber(11, 18))
	end
end

-- Odpocinul si: kam ted
local function vybratCestu(model: Model, stav: Chuze, vybeh: number, sousede: { Model }, ted: number)
	stav.vybrat = false
	if stav.unaveny then
		stav.unaveny = false
		if not vypravit(model, stav, "domecek", vybeh, sousede, ted, false) then
			-- V domecku uz nekdo je: usne tady
			stav.cinnost = "spi"
			stav.ceka = ted + nahoda:NextNumber(10, 22)
		end
		return
	end
	local los = nahoda:NextNumber()
	if los < 0.16 then
		vypravit(model, stav, "miska", vybeh, sousede, ted, false)
	elseif los < 0.38 then
		vypravit(model, stav, "hracka", vybeh, sousede, ted, false)
	end
end

-- Dosel, kam chtel: co bude delat, nez zase vyrazi
local function odpocinek(model: Model, stav: Chuze, ted: number, blizko: boolean)
	stav.vybrat = true
	if stav.kostra and not jeNoc() and nahoda:NextNumber() < 0.15 then
		local kousek = ZivelMazlicka.predvest(model)
		if kousek then
			stav.cinnost = kousek.nalada
			stav.ceka = ted + kousek.doba
			if kousek.vznos then
				stav.vznosOd = ted
			end
			return
		end
	end
	local los = nahoda:NextNumber()
	local slozka = model.Parent
	local v = if slozka then vybaveni[slozka] else nil
	local domecek = v ~= nil and v.veci.domecek ~= nil
	-- S hracem pobliz usne jen doma v domecku
	local spanek = if blizko and not domecek then 0
		elseif jeNoc() then (if blizko then 0.35 else 0.75)
		elseif blizko then 0.05
		else 0.14
	local cinnost: string? = nil
	local doba = nahoda:NextNumber(1.2, 4)
	if los < spanek and domecek then
		cinnost, doba = "ziva", 1.4
		stav.unaveny = true
	elseif los < spanek then
		cinnost, doba = "spi", nahoda:NextNumber(10, 22)
	else
		los = nahoda:NextNumber()
		if los < 0.26 then
			cinnost, doba = "sedi", nahoda:NextNumber(3, 7)
		elseif los < 0.4 then
			cinnost, doba = "protahne", 1.6
		elseif los < 0.52 then
			cinnost, doba = "otrepe", 0.8
		elseif los < 0.66 then
			cinnost, doba = "zvedavy", 2.4
		end
	end
	stav.cinnost = cinnost
	stav.ceka = ted + doba
end

local function zrusitHru(stav: Chuze)
	local hra = stav.hra
	if hra then
		for _, kdo in { hra.a, hra.b } do
			local s = chuze[kdo]
			if s and s.hra == hra then
				s.hra = nil
			end
		end
		stav.hra = nil
	end
end

-- Dorazil model ze serveru cely? Prenos ho nekdy rozdeli do dvou snimku; kdybychom ho usadili driv,
-- pozdejsi dily by zustaly stat na miste ze serveru. Server proto posila pocet dilu v atributu Dilu.
-- Kdo ho nema nebo ceka dele nez sekundu, bere se jako cely.
-- Neuplny model je do te doby mistne pruhledny, at na miste ze serveru neproblikne jeho torzo.
local cele: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local videnOd: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local skryte: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Prochazka.uplny(model: Model): boolean
	if cele[model] then
		return true
	end
	local dilu = model:GetAttribute("Dilu")
	local ted = os.clock()
	local od = videnOd[model]
	if not od then
		videnOd[model] = ted
		od = ted
	end
	if typeof(dilu) == "number" and ted - od < 1 then
		local mam = 0
		for _, prvek in model:GetDescendants() do
			if prvek:IsA("BasePart") then
				mam += 1
			end
		end
		if mam < dilu then
			return false
		end
	end
	cele[model] = true
	if skryte[model] then
		skryte[model] = nil
		for _, prvek in model:GetDescendants() do
			if prvek:IsA("BasePart") then
				prvek.LocalTransparencyModifier = 0
			end
		end
	end
	return true
end

-- Max ma kridla a ocas az 5,4 studu od stredu. Kridla jsou nad plotem, na odstupy proto staci sirka tela s nohama,
-- jinak by se dva do nejmensiho vybehu nevesli.
local POLOMER_NEJVIC = 4.2
local function polomerChuze(model: Model): number?
	local p = model:GetAttribute("Polomer")
	return if typeof(p) == "number" then math.min(p, POLOMER_NEJVIC) else nil
end

-- O kolik se ma mazlicek posunout, aby zadnou casti nepresahl plot, kdyz je natoceny smerem `smer`. Dopredu
-- ma jen hlavu, dozadu dlouhy ocas (atribut Dosah ze serveru), proto na natoceni zalezi. 0, 0 = je uvnitr.
local PLOT = 2 -- od okraje vybehu k vnitrni strane plotu (atribut Vybeh = pul strany - 2,8, plot ma osu pul - 0,5)
local ODTAZENI = 3 -- nejvys studu za sekundu, at od plotu odstoupi a neskoci
local function presah(dosah: Vector3, vybeh: number, x: number, z: number, smer: number): (number, number)
	local s, c = math.sin(smer), math.cos(smer)
	local bokX, bokZ = dosah.X * math.abs(c), dosah.X * math.abs(s)
	-- Osa tela: predek lezi ve smeru (-s, -c), ocas ve smeru (s, c)
	local xMin, xMax = math.min(-s * dosah.Y, s * dosah.Z) - bokX, math.max(-s * dosah.Y, s * dosah.Z) + bokX
	local zMin, zMax = math.min(-c * dosah.Y, c * dosah.Z) - bokZ, math.max(-c * dosah.Y, c * dosah.Z) + bokZ
	local mez = vybeh + PLOT
	local function osa(kde: number, od: number, do_: number): number
		if do_ - od >= 2 * mez then
			return -(od + do_) / 2 - kde -- vetsi nez vybeh: aspon doprostred
		end
		return math.clamp(kde, -mez - od, mez - do_) - kde
	end
	return osa(x, xMin, xMax), osa(z, zMin, zMax)
end

local function pohnout(model: Model, podlaha: CFrame, vybeh: number, dt: number, ted: number, clovek: Vector3?, sousede: { Model }, poradi: number, vidi: boolean)
	local stav = chuze[model]
	if not stav and not Prochazka.uplny(model) then
		return -- zbytek modelu teprve prijde
	end
	-- Dospely ma siroka kridla a ocas: drzi se dal od plotu, at nim neprostrci
	local sirka = polomerChuze(model)
	local celyVybeh = vybeh
	if sirka then
		vybeh = math.max(vybeh - math.max(0, sirka - 1.7), 1)
	end
	if not stav or stav.podlaha ~= podlaha then
		local mistne = podlaha:ToObjectSpace(model:GetPivot())
		local _, otoceni = mistne:ToOrientation()
		local novy: Chuze = {
			x = math.clamp(mistne.X, -vybeh, vybeh),
			z = math.clamp(mistne.Z, -vybeh, vybeh),
			cilX = 0,
			cilZ = 0,
			smer = otoceni,
			ceka = ted + nahoda:NextNumber(0.3, 2.5),
			krok = nahoda:NextNumber(0, 6),
			rychlost = 0,
			toceni = 0,
			podlaha = podlaha,
			polomer = polomerChuze(model) or POLOMER,
			naposled = ted,
			cinnost = nil,
			pozorDo = 0,
			vyrazi = 0,
			kPlotu = false,
			pozdravil = -100,
			uHrace = -100,
			hra = nil,
			skokOd = 0,
			nadZemi = 0,
			zzz = 0,
			tuli = nil,
			tuliOd = 0,
			tuliDo = 0,
			uPlotuDo = 0,
			naklon = 0,
			navsteva = nil,
			vybrat = true,
			unaveny = false,
			poKrmeni = 0,
			vznosOd = -100,
			nalada = nil,
			naladaOd = ted,
			mimo = false,
		}
		novyCil(novy, vybeh)
		-- Server model vymenil: mazlicek navaze tam, kde stal ten predchozi
		local klic = model:GetFullName()
		local minuly = pamet[klic]
		if minuly and minuly ~= stav and ted - minuly.naposled < NAVAZAT then
			novy.x = math.clamp(minuly.x, -vybeh, vybeh)
			novy.z = math.clamp(minuly.z, -vybeh, vybeh)
			novy.smer = minuly.smer
			novy.cilX = math.clamp(minuly.cilX, -vybeh, vybeh)
			novy.cilZ = math.clamp(minuly.cilZ, -vybeh, vybeh - 1.8)
			novy.ceka = minuly.ceka
			novy.krok = minuly.krok
			novy.rychlost, novy.toceni = minuly.rychlost, minuly.toceni
			novy.cinnost = minuly.cinnost
			novy.pozorDo, novy.vyrazi, novy.kPlotu = minuly.pozorDo, minuly.vyrazi, minuly.kPlotu
			novy.pozdravil, novy.uHrace = minuly.pozdravil, minuly.uHrace
			novy.tuli, novy.tuliOd, novy.tuliDo = minuly.tuli, minuly.tuliOd, minuly.tuliDo
			novy.navsteva, novy.vybrat, novy.unaveny = minuly.navsteva, minuly.vybrat, minuly.unaveny
			novy.poKrmeni, novy.vznosOd = minuly.poKrmeni, minuly.vznosOd
			minuly.kostra = nil
			model:PivotTo(podlaha * CFrame.new(novy.x, 0, novy.z) * CFrame.Angles(0, novy.smer, 0))
		end
		pamet[klic] = novy
		chuze[model] = novy
		stav = novy
	end
	stav.naposled = ted
	-- Rezie: mazlickem prave hybe scena krmeni nebo dorustani, tady jen stoji a dycha
	local rezie = model:GetAttribute("Rezie")
	local drzi = typeof(rezie) == "number" and ted < rezie
	if drzi then
		-- Po jidle se jeste oblizne na miste a k plotu hned zase nebezi
		stav.ceka = math.max(stav.ceka, (rezie :: number) + 1.8)
		stav.uHrace = ted
		stav.pozdravil = math.max(stav.pozdravil, ted - ZNOVU + 12)
		stav.navsteva = nil
		stav.unaveny = false
		stav.poKrmeni = (rezie :: number) + 1.1 -- az se oblizne
	elseif stav.poKrmeni > 0 and ted >= stav.poKrmeni then
		-- Hrac prave nasypal: hned k misce a radostne
		stav.poKrmeni = 0
		if ted >= stav.tuliDo and not behaS[model] and not stav.hra and vypravit(model, stav, "miska", vybeh, sousede, ted, true) then
			stav.pozorDo, stav.kPlotu = 0, false
			stav.ceka = ted
			local n = stav.navsteva
			if n then
				VybehyZivot.nasypat(n.domov)
			end
		end
	end
	local predX, predZ = stav.x, stav.z
	local cilSmer = stav.smer
	local kHraci: Vector3? = nil -- hrac blizko, v souradnicich podlahy
	if clovek and not drzi then
		local kde = podlaha:PointToObjectSpace(clovek)
		local dx, dz = kde.X - stav.x, kde.Z - stav.z
		if math.abs(kde.Y) < 12 and dx * dx + dz * dz < BLIZKO * BLIZKO then
			kHraci = kde
			local prisel = ted - stav.uHrace > 1
			stav.uHrace = ted
			local hoduje = stav.navsteva ~= nil and stav.navsteva.radost
			if ted - stav.pozdravil > (if prisel then 10 else ZNOVU) and not hoduje then
				stav.pozdravil = ted
				if stav.navsteva and stav.navsteva.tam and stav.navsteva.druh == "domecek" then
					stav.cinnost = "spi" -- niz se podle toho nejdriv protahne
				end
				stav.navsteva = nil
				stav.unaveny = false
				zrusitHru(stav)
				local spal = stav.cinnost == "spi"
				stav.cinnost = nil
				stav.vyrazi = ted + nahoda:NextNumber(0.05, 0.4)
				if spal then
					Pohyb.naladit(model, "protahne", 1.6)
					stav.vyrazi += 1.6
				end
				stav.pozorDo = stav.vyrazi + POZOR + nahoda:NextNumber(0, 2)
				stav.kPlotu = true
				-- K plotu co nejbliz hraci, sousede vedle sebe; kdyz hrac stoji uvnitr, tri study od nej
				local delka = math.max(0.1, math.sqrt(kde.X * kde.X + kde.Z * kde.Z))
				local vedle = (poradi - (#sousede + 1) / 2) * stav.polomer * 2
				local x, z = kde.X - kde.Z / delka * vedle, kde.Z + kde.X / delka * vedle
				if math.abs(kde.X) < vybeh + 1 and math.abs(kde.Z) < vybeh + 1 then
					local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
					local odstup = math.min(d, 2 + stav.polomer)
					x, z = kde.X - dx / d * odstup, kde.Z - dz / d * odstup
				end
				stav.cilX = math.clamp(x, -vybeh, vybeh)
				stav.cilZ = math.clamp(z, -vybeh, vybeh - 1.8)
			end
		end
	end

	-- Nekdo ho hladi nebo s nim beha podel plotu: jde za jeho postavou, vsechno ostatni pocka
	local tuli = ted < stav.tuliDo and not drzi
	local kdo = if drzi then nil elseif tuli then stav.tuli else behaS[model]
	local hostitel: Vector3? = nil -- postava, za kterou jde, v souradnicich podlahy
	if kdo and kdo.Parent then
		local kde = podlaha:PointToObjectSpace(kdo:GetPivot().Position)
		if math.abs(kde.Y) < 12 and (kde.X - stav.x) ^ 2 + (kde.Z - stav.z) ^ 2 < TULENI_DAL * TULENI_DAL then
			hostitel = kde
			zrusitHru(stav)
			stav.navsteva = nil
			stav.unaveny = false
			stav.cinnost = nil
			stav.kPlotu = false
			stav.pozdravil = ted
			stav.pozorDo = math.max(stav.pozorDo, ted + 0.6)
		end
	end

	local hra = stav.hra
	if hra then
		local druhy = chuze[if hra.a == model then hra.b else hra.a]
		if drzi or ted >= hra.konec or not druhy or druhy.hra ~= hra or druhy.podlaha ~= podlaha then
			zrusitHru(stav)
			hra = nil
			stav.ceka = math.max(stav.ceka, ted + nahoda:NextNumber(0.5, 2))
		end
	end

	local nalada: string? = nil
	local rychlost = 0 -- 0 = stoji
	local diva: Vector3? = nil -- kam se otoci celym telem, v souradnicich podlahy
	local hracka: Vector3? = nil -- na kterou hracku kouka, ve svete
	if drzi then
		stav.cinnost = nil
		stav.kPlotu = false
	elseif hostitel then
		-- Co nejbliz k postave, ale ne do ni. Odstup ma stejny, i kdyz ho plot nepusti dal.
		local dx, dz = hostitel.X - stav.x, hostitel.Z - stav.z
		local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		local odstup = stav.polomer + 1.2
		stav.cilX = math.clamp(hostitel.X - dx / d * odstup, -vybeh, vybeh)
		stav.cilZ = math.clamp(hostitel.Z - dz / d * odstup, -vybeh, vybeh - 1.8)
		if d > odstup + 0.4 and ted >= stav.uPlotuDo and (stav.cilX - stav.x) ^ 2 + (stav.cilZ - stav.z) ^ 2 > 0.5 then
			rychlost = if tuli then BEH else BEH_VEDLE
		else
			diva = hostitel
			nalada = if tuli then "mazli" else "hraje" -- vyzyva: pojd behat
		end
	elseif hra then
		local ja = hra.a == model
		local druhy = chuze[if ja then hra.b else hra.a]
		local ubehlo, zbyva = ted - hra.od, hra.konec - ted
		diva = Vector3.new(druhy.x, 0, druhy.z)
		local domov = hra.domov
		if domov then
			-- Hracka: kazdy na sve misto, potom ji jeden strci a druhy vrati
			local dal = (stav.cilX - stav.x) ^ 2 + (stav.cilZ - stav.z) ^ 2
			nalada = "hraje"
			hracka = VybehyZivot.kdeHracka(domov)
			if hracka then
				diva = podlaha:PointToObjectSpace(hracka)
			end
			if zbyva < 1 then
				nalada = "radost"
				diva = Vector3.new(druhy.x, 0, druhy.z)
			elseif hra.kop == 0 then
				if dal > 0.1 then
					nalada = nil
					rychlost = BEH * 0.8
				elseif ja and ((druhy.cilX - druhy.x) ^ 2 + (druhy.cilZ - druhy.z) ^ 2 < 0.3 or ubehlo > 4) then
					hra.kop = ted + 0.3
				end
			elseif ja then
				if ted >= hra.kop and zbyva > 2.6 then
					hra.kopnuto = ted
					hra.cyklus = VybehyZivot.strcit(domov)
					hra.kop = ted + hra.cyklus
					stav.skokOd = ted
				end
			elseif hra.kopnuto > 0 and ted >= hra.kopnuto + hra.cyklus / 2 and stav.skokOd < hra.kopnuto then
				stav.skokOd = ted
			end
		elseif ubehlo < 1.1 then
			nalada = "hraje"
		elseif zbyva < 1 or not hra.honena then
			-- Skacou proti sobe, jeden po druhem
			nalada = "radost"
			if ted - stav.skokOd > 0.86 and (ubehlo % 0.86 < 0.43) == ja then
				stav.skokOd = ted
			end
		else
			local honi = (ubehlo < (hra.konec - hra.od) / 2) == ja
			rychlost = BEH * (if honi then 0.95 else 1)
			if honi then
				stav.cilX, stav.cilZ = druhy.x, druhy.z
				local dx, dz = druhy.x - stav.x, druhy.z - stav.z
				if dx * dx + dz * dz < ((stav.polomer + druhy.polomer) * 1.1) ^ 2 then
					rychlost = 0 -- ma ho
					if ted - stav.skokOd > 1.2 then
						stav.skokOd = ted
					end
				end
			elseif (stav.cilX - stav.x) ^ 2 + (stav.cilZ - stav.z) ^ 2 < 1 then
				-- Utika tam, kde honici neni
				local nejdal = -1
				for _ = 1, 4 do
					local x, z = nahoda:NextNumber(-vybeh, vybeh), nahoda:NextNumber(-vybeh, vybeh - 1.8)
					local d = (x - druhy.x) ^ 2 + (z - druhy.z) ^ 2
					if d > nejdal then
						nejdal, stav.cilX, stav.cilZ = d, x, z
					end
				end
			end
		end
	elseif ted < stav.pozorDo then
		if not kHraci and ted - stav.uHrace > 1.5 then
			stav.pozorDo = 0 -- hrac odesel
			stav.kPlotu = false
			stav.ceka = ted + nahoda:NextNumber(0.5, 2)
		elseif ted >= stav.vyrazi and stav.kPlotu then
			rychlost = BEH
			if ted > stav.vyrazi + 3 then
				stav.kPlotu = false
			end
		else
			diva = kHraci
		end
		stav.ceka = math.max(stav.ceka, stav.pozorDo)
	elseif stav.navsteva then
		local n = stav.navsteva
		if not n.tam then
			if ted > n.od + CESTA_NEJDEL or not n.domov.Parent then
				stav.navsteva = nil
				novyCil(stav, vybeh)
			else
				rychlost = if n.radost then BEH else RYCHLOST
			end
		elseif ted >= (if n.druh == "hracka" then n.kop else n.konec) and n.kopu <= 0 then
			-- Dojedl, dohral nebo se vyspal
			stav.navsteva = nil
			if n.druh == "domecek" then
				Pohyb.naladit(model, "protahne", 1.6)
				stav.ceka = ted + 1.6
			elseif n.radost then
				Pohyb.naladit(model, "radost", 1.1)
				Pohyb.naladit(model, "oblizne", 1, 1.1)
				stav.skokOd = ted
				stav.ceka = ted + 2.3
			else
				Pohyb.naladit(model, if n.druh == "miska" then "oblizne" else "radost", 1)
				stav.ceka = ted + nahoda:NextNumber(1.1, 2.5)
			end
			novyCil(stav, vybeh)
		else
			cilSmer = n.smer
			if n.druh == "miska" then
				nalada = "ji"
			elseif n.druh == "domecek" then
				nalada = "spi"
			else
				nalada = "hraje"
				hracka = VybehyZivot.kdeHracka(n.domov)
				if ted >= n.kop then
					n.kopu -= 1
					n.kop = ted + VybehyZivot.strcit(n.domov)
					stav.skokOd = ted
				end
			end
		end
	elseif ted >= stav.ceka then
		if stav.cinnost == "spi" then
			Pohyb.naladit(model, "protahne", 1.6)
			stav.ceka = ted + 1.6
			stav.cinnost = nil
		else
			stav.cinnost = nil
			if stav.vybrat then
				vybratCestu(model, stav, vybeh, sousede, ted)
			else
				rychlost = RYCHLOST
			end
		end
	else
		nalada = stav.cinnost
	end

	local sel, ujde = false, 0
	local chce = 0 -- jak rychle prave smi jit
	if rychlost > 0 then
		local dx, dz = stav.cilX - stav.x, stav.cilZ - stav.z
		local zbyva = math.sqrt(dx * dx + dz * dz)
		if zbyva < 0.25 then
			if stav.kPlotu then
				-- Dobehl k hraci: pozdrav
				stav.kPlotu = false
				Pohyb.naladit(model, if nahoda:NextNumber() < 0.5 then "mava" else "radost", 1.7)
			elseif stav.navsteva and not hra and not hostitel then
				usaditU(stav.navsteva, ted)
			elseif not hra and not hostitel then
				odpocinek(model, stav, ted, kHraci ~= nil)
				novyCil(stav, vybeh)
			end
		else
			cilSmer = math.atan2(-dx, -dz)
			-- Jde, az kdyz je skoro otoceny k cili
			if math.abs(rozdil(stav.smer, cilSmer)) < (if rychlost > RYCHLOST then 1.2 else 0.6) then
				chce = math.min(rychlost, 0.3 + zbyva * 3)
				ujde = math.min(zbyva, stav.rychlost * dt)
				stav.x += dx / zbyva * ujde
				stav.z += dz / zbyva * ujde
				sel = true
			end
		end
	elseif diva then
		local dx, dz = diva.X - stav.x, diva.Z - stav.z
		if dx * dx + dz * dz > 1 then
			cilSmer = math.atan2(-dx, -dz)
		end
	end
	stav.rychlost += math.clamp(chce - stav.rychlost, -18 * dt, 3.5 * math.max(rychlost, RYCHLOST) * dt)
	-- Mazlicci si nelezou do cesty: kdo je moc blizko jineho, ustoupi a najde si jiny cil. Kdo ji, spi doma
	-- nebo si hraje s hrackou, ten se nehne a ustoupi jen ten druhy.
	if not drzi and not (stav.navsteva and stav.navsteva.tam) then
		for _, soused in sousede do
			local jiny = if soused ~= model then chuze[soused] else nil
			if jiny and jiny.podlaha == podlaha then
				local dx, dz = stav.x - jiny.x, stav.z - jiny.z
				local d = math.sqrt(dx * dx + dz * dz)
				local ROZESTUP = (stav.polomer + jiny.polomer) * ODSTUP
				if d < ROZESTUP then
					if d < 0.05 then
						dx, dz, d = nahoda:NextNumber(-1, 1), nahoda:NextNumber(-1, 1), 1
					end
					local ustup = math.min(ROZESTUP - d, RYCHLOST * dt)
					if stav.kPlotu and ted > stav.vyrazi + 0.4 and (stav.cilX - stav.x) ^ 2 + (stav.cilZ - stav.z) ^ 2 < 9 then
						stav.cilX, stav.cilZ = stav.x, stav.z -- u plotu uz nekdo stoji: zdravi odsud
					end
					stav.x = math.clamp(stav.x + dx / d * ustup, -vybeh, vybeh)
					stav.z = math.clamp(stav.z + dz / d * ustup, -vybeh, vybeh - 1.8)
					local kCili = math.sqrt((stav.cilX - jiny.x) ^ 2 + (stav.cilZ - jiny.z) ^ 2)
					if kCili < ROZESTUP and not hra and not stav.kPlotu then
						stav.navsteva = nil
						novyCil(stav, vybeh)
					end
				end
			end
		end
	end
	-- Dospely a Max se domeckem neprotahnou, obejdou ho. Male se do nej vejdou a chodi v nem spat.
	local vec = if stav.polomer > VEJDE_SE and not drzi and not stav.navsteva and model.Parent then vybaveni[model.Parent] else nil
	local domecek = if vec then vec.veci.domecek else nil
	if domecek then
		local sx, sz = domecek.X + 1.65, domecek.Z - 1.65 -- stred domecku, viz stanoviste()
		local dx, dz = stav.x - sx, stav.z - sz
		local d, mez = math.sqrt(dx * dx + dz * dz), 1.6 + 0.8 * stav.polomer
		if d < mez and d > 0.05 then
			local ustup = math.min(mez - d, 2 * RYCHLOST * dt)
			stav.x = math.clamp(stav.x + dx / d * ustup, -vybeh, vybeh)
			stav.z = math.clamp(stav.z + dz / d * ustup, -vybeh, vybeh - 1.8)
			if (stav.cilX - sx) ^ 2 + (stav.cilZ - sz) ^ 2 < mez * mez then
				if hostitel or stav.kPlotu then
					-- Hrac stoji za domeckem: bliz k nemu to nejde, mazlicek je u cile a necha se hladit odsud
					stav.cilX, stav.cilZ = stav.x, stav.z
					if hostitel then
						stav.uPlotuDo = if tuli then stav.tuliDo else ted + 0.5
					end
				elseif not hra then
					novyCil(stav, vybeh)
				end
			end
		end
	end
	-- Ocas, hlava ani kridla nesmi pres plot: mazlicek od nej odstoupi. Kdo dal nemuze, je u cile.
	local ven = 0 -- o kolik prave presahuje
	local dosah = model:GetAttribute("Dosah")
	if typeof(dosah) == "Vector3" and not drzi then
		local px, pz = presah(dosah, celyVybeh, stav.x, stav.z, stav.smer)
		ven = math.sqrt(px * px + pz * pz)
		if ven > 0.001 then
			local kus = math.min(1, (ODTAZENI + rychlost) * dt / ven)
			stav.x += px * kus
			stav.z += pz * kus
			if sel and (stav.x - predX) ^ 2 + (stav.z - predZ) ^ 2 < (0.3 * ujde) ^ 2 then
				stav.cilX, stav.cilZ = stav.x, stav.z
				if hostitel then
					stav.uPlotuDo = if tuli then stav.tuliDo else ted + 0.5
				end
			end
		end
	end
	local draha = math.sqrt((stav.x - predX)^2 + (stav.z - predZ)^2)
	local u = (ted - stav.skokOd) / SKOK_TRVA
	local nadZemi = if u > 0 and u < 1 and not drzi then 4 * u * (1 - u) * math.clamp(stav.polomer, 0.6, 1.3) else 0
	local vznos = (ted - stav.vznosOd) / VZNOS_TRVA
	if vznos > 0 and vznos < 1 and not drzi then
		nadZemi += math.sin(vznos * math.pi) * 1.1 + math.sin(vznos * math.pi * 4) * 0.1 * (1 - vznos) * vznos * 4
	end
	-- Pri hlazeni se naklani ze strany na stranu a opira se o ruku
	local naklon = 0
	if tuli and hostitel and rychlost == 0 then
		naklon = 0.07 + 0.09 * math.sin((ted - stav.tuliOd) * 6.5)
	end
	if naklon ~= 0 or stav.naklon ~= 0 then
		naklon = stav.naklon + (naklon - stav.naklon) * math.min(1, dt * 10)
		if not tuli and math.abs(naklon) < 0.004 then
			naklon = 0
		end
	end
	if not drzi and (draha > 0 or nadZemi ~= stav.nadZemi or naklon ~= stav.naklon or math.abs(stav.toceni) > 0.02 or math.abs(rozdil(stav.smer, cilSmer)) >= 0.01) then
		-- Kdo zrovna presahuje plot, od nej nejdriv odstoupi a otaci se pomaleji, at ocasem nemachne ven
		local otaceni = if ven > 0.3 then 1.5 elseif rychlost > RYCHLOST then 9 else OTACENI
		local toci = math.clamp(rozdil(stav.smer, cilSmer) * otaceni, -7, 7)
		stav.toceni += (toci - stav.toceni) * math.min(1, dt * otaceni * 3)
		stav.smer += stav.toceni * dt
		model:PivotTo(podlaha * CFrame.new(stav.x, nadZemi, stav.z) * CFrame.Angles(0, stav.smer, 0) * CFrame.Angles(0, 0, naklon))
	end
	if drzi then
		stav.rychlost, stav.toceni = 0, 0
	end
	stav.nadZemi = nadZemi
	stav.naklon = naklon
	if nalada ~= stav.nalada then
		stav.nalada, stav.naladaOd = nalada, ted
	end
	local kamera = workspace.CurrentCamera
	if not kamera then return end
	local kdeJe = model:GetPivot().Position
	local vzdalenost = (kamera.CFrame.Position - kdeJe).Magnitude
	-- Hrac s oddalenou kamerou stoji u mazlicka: jemne pohyby ma videt taky, proto se pocita i vzdalenost postavy
	local postava = Players.LocalPlayer.Character
	if postava then
		vzdalenost = math.min(vzdalenost, (postava:GetPivot().Position - kdeJe).Magnitude + 12)
	end
	-- Kostra jen zblizka; mazlicek, ktery prave dorusta (atribut Roste), ji dostane i z dalky
	if not stav.kostra and (vzdalenost <= 46 or model:GetAttribute("Roste") ~= nil) then
		stav.kostra = Pohyb.priprav(model)
	end
	local kostra = stav.kostra
	if kostra then
		-- Pri otaceni na miste preslapuje, neklouze
		local tempo = (if dt > 0 then math.min(draha / dt, 12) else 0) + 0.6 * math.abs(stav.toceni) * stav.polomer
		local jde = tempo > 0.35 and not drzi
		local beh = math.clamp((stav.rychlost - RYCHLOST - 0.2) / 2, 0, 1)
		if jde then
			stav.krok += Pohyb.postup(kostra, tempo, dt)
		end
		if not vidi then
			stav.mimo = true
			return
		end
		-- Za hracem otaci hlavu, i kdyz se zrovna venuje necemu jinemu
		local kam: Vector3? = nil
		if kHraci and clovek and not hra and (ted < stav.pozorDo or math.sin(ted * 0.6 + stav.polomer * 9 + poradi) > 0) then
			kam = clovek + Vector3.new(0, 1.5, 0)
		end
		if hracka then
			kam = hracka
		end
		if hostitel and kdo then
			kam = kdo:GetPivot().Position + Vector3.new(0, 1.5, 0)
		end
		local navrat = stav.mimo
		if navrat then
			-- Zpatky v zaberu: rovnou v kroku a v nalade, ktera mezitim bezela
			stav.mimo = false
			kostra.dalsi = 0
			kostra.vPohybu = if jde then 1 else 0
			kostra.nalada, kostra.naladaOd = nalada or "zije", stav.naladaOd
		end
		Pohyb.zij(kostra, ted, stav.krok, jde, vzdalenost, nalada, kam, beh)
		if navrat and kostra.zmena == ted then
			-- Predvadi naladu z Pohyb.naladit (radost, mava): take hned cela, bez prolnuti
			kostra.zmena, kostra.dalsi = 0, 0
			Pohyb.zij(kostra, ted, stav.krok, jde, vzdalenost, nalada, kam, beh)
		end
		if nalada == "spi" and vzdalenost < 40 and ted >= stav.zzz then
			stav.zzz = ted + nahoda:NextNumber(1.3, 1.8)
			local h = kostra.hlava
			Sceny.zzz(h.Position + Vector3.new(0, h.Size.Y * 0.6, 0), math.clamp(h.Size.Y * 0.7, 0.6, 1.1))
		end
	end
end

-- Dva sousede, kteri zrovna nic nedelaji, si zacnou hrat
local dalsiHra: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local function hrat(slozka: Instance, tvorove: { Model }, vybeh: number, ted: number)
	local kdy = dalsiHra[slozka]
	if not kdy then
		dalsiHra[slozka] = ted + nahoda:NextNumber(3, 12)
		return
	elseif ted < kdy then
		return
	end
	dalsiHra[slozka] = ted + nahoda:NextNumber(14, 30)
	local volni: { Model } = {}
	for _, model in tvorove do
		local s = chuze[model]
		if s and not s.hra and not s.navsteva and not s.unaveny and s.poKrmeni == 0 and s.kostra and s.cinnost ~= "spi" and ted >= s.pozorDo and model:GetAttribute("Rezie") == nil then
			table.insert(volni, model)
		end
	end
	if #volni < 2 or jeNoc() then
		return
	end
	local a = table.remove(volni, nahoda:NextInteger(1, #volni)) :: Model
	local b = volni[nahoda:NextInteger(1, #volni)]
	-- Na honenou musi byt misto: velci ve sve ohradce radsi skacou
	local honena = vybeh > (chuze[a].polomer + chuze[b].polomer) * 1.6 and nahoda:NextNumber() < 0.65
	local hra: Hra = {
		a = a, b = b, honena = honena, od = ted, konec = ted + (if honena then nahoda:NextNumber(7, 10) else 4.6),
		domov = nil, kop = 0, kopnuto = 0, cyklus = 0,
	}
	for _, model in { a, b } do
		local s = chuze[model]
		s.hra = hra
		s.cinnost = nil
		s.cilX, s.cilZ = s.x, s.z
	end
	-- Maji hracku a vedle sebe se k ni vejdou: nekdy si ji posilaji
	local v = vybaveni[slozka]
	local misto = v and v.veci.hracka
	if v and misto and nahoda:NextNumber() < 0.45 then
		local sa, sb = chuze[a], chuze[b]
		local ax, az = stanoviste("hracka", misto, sa.polomer, vybeh)
		local _, bz = stanoviste("hracka", misto, sb.polomer, vybeh)
		local bx = ax - math.max(VybehyZivot.dosah(v.domov), (sa.polomer + sb.polomer) * ODSTUP + 0.3)
		if bx >= -vybeh then
			hra.domov = v.domov
			hra.honena = false
			hra.konec = ted + nahoda:NextNumber(11, 14)
			sa.cilX, sa.cilZ = ax, az
			sb.cilX, sb.cilZ = bx, bz
		end
	end
end

-- Neco se povedlo (dorostly soused, nova stavba): kdo je do `dosah` studu, poskoci radosti
function Prochazka.oslava(misto: Vector3, dosah: number, doba: number, krome: Model?)
	local ted = os.clock()
	for model, stav in chuze do
		if model ~= krome and ted - stav.naposled < 1 and (model:GetPivot().Position - misto).Magnitude < dosah then
			local za = nahoda:NextNumber(0, 0.35)
			zrusitHru(stav)
			stav.cinnost = nil
			stav.skokOd = ted + za
			stav.ceka = math.max(stav.ceka, ted + za + doba)
			Pohyb.naladit(model, "radost", doba, za)
		end
	end
end

-- Kde je nejblizsi mazlicek ve vybehu (partak se za nim ohledne)
function Prochazka.nejblizsi(misto: Vector3, dosah: number): Vector3?
	local ted = os.clock()
	local nej: Vector3? = nil
	for model, stav in chuze do
		if ted - stav.naposled < 1 then
			local kde = model:GetPivot().Position
			local d = (kde - misto).Magnitude
			if d < dosah then
				dosah = d
				nej = kde
			end
		end
	end
	return nej
end

local U_PLOTU = 5.8 -- od kraje plochy, po ktere mazlicci chodi: 2,8 k plotu a 3 pred nim
local DAL_OD_PLOTU = 4 -- o kolik dal odtud hrac dosahne

-- Nejblizsi mazlicek ve vybehu, ktereho jde pohladit: nehybe jim scena krmeni a stoji do `dosah` studu od mista
-- (vodorovne, od kraje jeho pudorysu). Hleda na vsech ostrovech, ktere jsou videt. `prednost` (mazlicek s pranim)
-- vyhraje nad blizsim, kdyz je sam v dosahu.
function Prochazka.kPohlazeni(misto: Vector3, dosah: number, prednost: Model?): Model?
	local ted = os.clock()
	local cely = dosah
	local nej: Model? = nil
	for model, stav in chuze do
		if ted - stav.naposled < 0.5 and stav.kostra and model.Parent then
			local k = model:GetPivot().Position - misto
			-- Max je sirsi, nez s jakym polomerem chodi: jinak by na nej z rohu plotu hrac nedosahl
			local telo = model:GetAttribute("Polomer")
			local d = math.sqrt(k.X * k.X + k.Z * k.Z) - (if typeof(telo) == "number" then math.max(telo, stav.polomer) else stav.polomer)
			-- Kdo stoji hned u plotu (i v jeho rohu), dosahne na mazlicka i na druhe strane maleho vybehu
			local vybeh = model.Parent:GetAttribute("Vybeh")
			local m = stav.podlaha:PointToObjectSpace(misto)
			if typeof(vybeh) == "number" and math.max(math.abs(m.X), math.abs(m.Z)) < vybeh + U_PLOTU then
				d -= DAL_OD_PLOTU
			end
			if d < (if model == prednost then cely else dosah) and math.abs(k.Y) < 9 then
				local rezie = model:GetAttribute("Rezie")
				if typeof(rezie) ~= "number" or ted >= rezie then
					if model == prednost then
						return model
					end
					dosah = d
					nej = model
				end
			end
		end
	end
	return nej
end

-- Mazlicka hladi `postava`: dobehne k ni, zavre blahem oci a naklani se k ruce
function Prochazka.pritulit(model: Model, postava: Model, doba: number)
	local stav = chuze[model]
	if stav then
		local ted = os.clock()
		local n = stav.navsteva
		if stav.cinnost == "spi" or (n and n.tam and n.druh == "domecek") then
			Pohyb.naladit(model, "protahne", 0.8)
		end
		stav.tuli = postava
		stav.tuliOd = ted
		stav.tuliDo = ted + doba
		stav.ceka = math.max(stav.ceka, ted + doba + nahoda:NextNumber(0.8, 1.8))
	end
end

-- Kteri mazlicci prave chteji behat a s kterou postavou. Nahradi predchozi seznam.
function Prochazka.behat(kdo: { [Model]: Model })
	behaS = kdo
end

-- Hned ted spocita polohu a postoj jednoho mazlicka (bez chuze). Vola se pro model, ktery server prave
-- postavil znovu, at se na sve misto a do sve velikosti dostane driv, nez ho hrac poprve uvidi.
function Prochazka.hned(model: Model)
	local slozka = model.Parent
	local podlaha = slozka and slozka:GetAttribute("Podlaha")
	local vybeh = slozka and slozka:GetAttribute("Vybeh")
	if typeof(podlaha) == "CFrame" and typeof(vybeh) == "number" and model:IsDescendantOf(workspace) then
		pohnout(model, podlaha, vybeh, 0, os.clock(), nil, {}, 1, true)
	end
end

-- Vrati dily modelu do zakladniho postoje (Controllers/Krmeni si z nej dela kopii)
function Prochazka.vychozi(model: Model)
	local stav = chuze[model]
	local kostra = stav and stav.kostra
	if kostra then
		Pohyb.vychozi(kostra)
	end
end

-- Mazlicek od ted stoji na miste `kde` (ve svete) a odtud se zase prochazi. Vola Controllers/Krmeni,
-- kdyz si mazlicek dosel pro hozenou bobuli: bez toho by po skonceni Rezie skocil zpatky.
function Prochazka.postavit(model: Model, kde: CFrame)
	local stav = chuze[model]
	if not stav then
		model:PivotTo(kde)
		return
	end
	local slozka = model.Parent
	local vybeh = slozka and slozka:GetAttribute("Vybeh")
	local mez = if typeof(vybeh) == "number" then vybeh else math.huge
	local mistne = stav.podlaha:ToObjectSpace(kde)
	local _, otoceni = mistne:ToOrientation()
	stav.x = math.clamp(mistne.X, -mez, mez)
	stav.z = math.clamp(mistne.Z, -mez, mez)
	stav.smer = otoceni
	model:PivotTo(stav.podlaha * CFrame.new(stav.x, 0, stav.z) * CFrame.Angles(0, stav.smer, 0))
end

-- Vybehy na vsech ostrovech a kdo v nich je. Svet se prochazi jen ctyrikrat za sekundu a hned po tom, co
-- pribyl mazlicek; krok prochazky (30krat za sekundu) uz jde jen po hotovem seznamu.
type Vybeh = { slozka: Instance, podlaha: CFrame, pul: number, tvorove: { Model } }
local vybehy: { Vybeh } = {}
local obnovitVybehy = true
local function najitVybehy(ostrovy: Instance)
	table.clear(vybehy)
	for _, ostrov in ostrovy:GetChildren() do
		local obsah = ostrov:FindFirstChild("Obsah")
		if not obsah then
			continue
		end
		for _, slozka in obsah:GetChildren() do
			local podlaha = slozka:GetAttribute("Podlaha")
			local pul = slozka:GetAttribute("Vybeh")
			if typeof(podlaha) ~= "CFrame" or typeof(pul) ~= "number" then
				continue
			end
			local tvorove: { Model } = {}
			for _, model in slozka:GetChildren() do
				if model:IsA("Model") and string.sub(model.Name, 1, 5) == "Tvor_" then
					table.insert(tvorove, model)
				end
			end
			if #tvorove > 0 then
				table.insert(vybehy, { slozka = slozka, podlaha = podlaha, pul = pul, tvorove = tvorove })
				local domov = slozka:FindFirstChild("Home")
				local mam = vybaveni[slozka]
				if domov and domov:IsA("Model") and not (mam and mam.domov == domov) then
					local veci: { [string]: Vector3 } = {}
					for vec, atribut in MISTA do
						local misto = domov:GetAttribute(atribut)
						if typeof(misto) == "Vector3" then
							veci[vec] = misto
						end
					end
					vybaveni[slozka] = { domov = domov, veci = veci }
				end
			end
		end
	end
end

-- Zapomene mazlicky, kteri ze sveta zmizeli (hrac odesel, server model vymenil)
local function uklidit(ted: number)
	for model, stav in chuze do
		if not model:IsDescendantOf(workspace) then
			zrusitHru(stav)
			chuze[model] = nil
		end
	end
	for slozka in vybaveni do
		if not slozka:IsDescendantOf(workspace) then
			vybaveni[slozka] = nil
		end
	end
	for klic, stav in pamet do
		if ted - stav.naposled > 5 then
			pamet[klic] = nil -- navazuje se jen do NAVAZAT; kdo jen stoji mimo dohled, svuj stav ma v chuze
		end
	end
end

-- Vybehy, ktere kamera naposled nezabirala
local mimoZaber: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local clovekTed: Vector3? = nil -- kde stoji hrac (nil = mazlicci se na nej neohlizeji)

local function vZaberu(kamera: Camera, v: Vybeh): boolean
	return Zaber.vidi(kamera, v.podlaha.Position + Vector3.new(0, 3, 0), v.pul * 1.42 + 6)
end

-- Nekdo se tu mazlickovi prave venuje (krmeni, dorustani, hlazeni, beh podel plotu): pocita se vzdy naplno
local function venujeSe(v: Vybeh, ted: number): boolean
	for _, model in v.tvorove do
		local stav = chuze[model]
		local rezie = model:GetAttribute("Rezie")
		if behaS[model] or (stav and ted < stav.tuliDo) or model:GetAttribute("Roste") ~= nil or (typeof(rezie) == "number" and ted < rezie) then
			return true
		end
	end
	return false
end

local function krokVybehu(v: Vybeh, ted: number, daleko: number, vidi: boolean)
	local tvorove = v.tvorove
	-- Koho server od posledniho prehledu odstranil, vypadne hned
	for i = #tvorove, 1, -1 do
		if tvorove[i].Parent ~= v.slozka then
			table.remove(tvorove, i)
		end
	end
	if #tvorove > 1 and daleko < DOHLED_HER then
		hrat(v.slozka, tvorove, v.pul, ted)
	end
	for i, model in tvorove do
		-- Kazdy dostane presne tolik casu, kolik od jeho posledniho kroku ubehlo
		local stav = chuze[model]
		local dt = if stav then math.min(ted - stav.naposled, 0.2) else 0
		pohnout(model, v.podlaha, v.pul, dt, ted, clovekTed, tvorove, i, vidi)
	end
end

function Prochazka.start()
	-- Novy model mazlicka (vymena po krmeni): usadit hned, ne az pri dalsim kroku prochazky
	task.spawn(function()
		local ostrovy = workspace:WaitForChild("Ostrovy", 60)
		if ostrovy then
			ostrovy.DescendantAdded:Connect(function(prvek: Instance)
				if prvek:IsA("Model") and string.sub(prvek.Name, 1, 5) == "Tvor_" then
					obnovitVybehy = true
					task.defer(Prochazka.hned, prvek)
				elseif prvek:IsA("BasePart") then
					-- Dil mazlicka, ktery jeste neni cely: s poslednim dilem ho usadime (jeste pred vykreslenim)
					local rodic = prvek.Parent
					local tvor = if rodic and rodic.Name == "Vzhled" then rodic.Parent else rodic
					if tvor and tvor:IsA("Model") and string.sub(tvor.Name, 1, 5) == "Tvor_" and not cele[tvor] then
						if Prochazka.uplny(tvor) then
							task.defer(Prochazka.hned, tvor)
						else
							prvek.LocalTransparencyModifier = 1
							skryte[tvor] = true
						end
					end
				end
			end)
		end
	end)
	local dalsiJmena = 0
	local dalsiPrehled = 0
	local dalsiUklid = 0
	local snimek = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		snimek += 1
		local ostrovy = workspace:FindFirstChild("Ostrovy")
		local kamera = workspace.CurrentCamera
		if not ostrovy or not kamera then
			return
		end
		local oko = kamera.CFrame.Position
		local zkontrolovat = ted >= dalsiJmena
		if zkontrolovat then dalsiJmena = ted + 0.1 end
		local postava = hrac.Character
		local clovek: Vector3? = if postava then postava:GetPivot().Position else nil
		local stoji = clovek
		-- Pri stavbe z nadhledu postava stoji bokem, mazlicci se na ni neohlizeji
		local gui = hrac:FindFirstChildOfClass("PlayerGui")
		local stavba = gui and gui:FindFirstChild("IslandBuilder")
		if stavba and stavba:IsA("ScreenGui") and stavba.Enabled then
			clovek = nil
		end
		clovekTed = clovek
		if obnovitVybehy or ted >= dalsiPrehled then
			obnovitVybehy = false
			dalsiPrehled = ted + 0.25
			najitVybehy(ostrovy)
		end
		if ted >= dalsiUklid then
			dalsiUklid = ted + 5
			uklidit(ted)
		end
		for i, v in vybehy do
			local daleko = (v.podlaha.Position - oko).Magnitude
			if daleko > DOHLED then
				continue
			end
			local ridce = if daleko < STREDNE or (stoji and (v.podlaha.Position - stoji).Magnitude < 40) then 1
				elseif daleko < ZDALEKA then 2 else 4
			local vidi = vZaberu(kamera, v) or venujeSe(v, ted)
			if vidi then
				if (snimek + i) % ridce ~= 0 and not mimoZaber[v.slozka] then
					continue
				end
				mimoZaber[v.slozka] = nil
			else
				mimoZaber[v.slozka] = true
				local prvni = v.tvorove[1]
				local stav = if prvni then chuze[prvni] else nil
				if stav and ted - stav.naposled < KROK_MIMO then
					continue
				end
			end
			krokVybehu(v, ted, daleko, vidi)
		end
		if zkontrolovat then
			local vsichni: { Model } = {}
			for _, v in vybehy do
				table.move(v.tvorove, 1, #v.tvorove, #vsichni + 1, vsichni)
			end
			Jmenovky.srovnat(kamera, vsichni, clovek)
		end
	end)
	-- Vybeh, ktery kamera prave zabrala, se srovna jeste v tomhle snimku (po vsech kamerach scen)
	RunService:BindToRenderStep("PetsBackInView", Enum.RenderPriority.Camera.Value + 10, function()
		local kamera = workspace.CurrentCamera
		if not kamera or next(mimoZaber) == nil then
			return
		end
		local oko, ted = kamera.CFrame.Position, os.clock()
		for _, v in vybehy do
			if mimoZaber[v.slozka] then
				local daleko = (v.podlaha.Position - oko).Magnitude
				if daleko <= DOHLED and vZaberu(kamera, v) then
					mimoZaber[v.slozka] = nil
					krokVybehu(v, ted, daleko, true)
				end
			end
		end
	end)
end

return Prochazka
