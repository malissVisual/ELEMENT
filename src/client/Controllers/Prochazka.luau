--!strict
-- Mazlicci se ve svem habitatu prochazeji (zadani autora 19. 12.). Jen pohled na klientovi:
-- server stavi modely Tvor_<id> ve slozce Habitat_<id> a v atributech slozky rika, kde je podlaha
-- (Podlaha) a jak daleko od stredu se smi chodit (Vybeh). Nic se neposila ani neuklada.
-- Kdyz hrac prijde blizko, mazlicek k nemu dobehne k plotu, zamava a chvili se na nej diva (spici se
-- napred protahne). Potom si zije dal a hrace jen sleduje ocima. Skok pri pozdravu dela Pozdrav, ktery
-- hybe vnitrnim modelem Vzhled vzhledem k vnejsimu (ten se pri tom smi dal otacet).
-- Sam si obcas sedne, protahne se, otrepe nebo usne; dva sousede si hraji na honenou nebo skacou.
-- Vyrazy a pozy kresli client/PohybMazlicka (zij).
-- Kdyz server model postavi znovu (krmeni zvedlo uroven, pribyl soused, vybeh se vylepsil), mazlicek
-- zustane stat tam, kde byl: polohu si pamatujeme podle jmena a novy model se na ni vrati.
-- Atribut Rezie (os.clock(), do kdy) na modelu Tvor_<id>: po tu dobu mazlickem hybe nekdo jiny
-- (Controllers/Krmeni pri krmeni a dorustani), tady jen stoji a dycha.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Sceny = require(script.Parent.Parent.Sceny)

local Prochazka = {}

-- Hra dvou sousedu: napred vyzva, pak honena (v pulce se role vymeni) nebo skakani, nakonec radost
type Hra = { a: Model, b: Model, honena: boolean, od: number, konec: number }

type Chuze = {
	x: number, -- kde mazlicek je (od stredu podlahy)
	z: number,
	cilX: number,
	cilZ: number,
	smer: number, -- kam se diva (uhel kolem Y)
	ceka: number, -- os.clock(), do kdy stoji
	krok: number, -- faze kroku podle ujite vzdalenosti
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
	naklon: number, -- naklon tela pri mazleni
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
local BEH_VEDLE = 9 -- s hracem podel plotu (prani behat)
local TULENI_DAL = 26 -- dal od mazlicka uz postavu nesleduje
local NAVAZAT = 0.6 -- model postaveny znovu do teto doby navaze na polohu predchoziho

local hrac = Players.LocalPlayer
-- Uklizi se v uklidit(): stav drzi kostru a ta dily modelu, slaby klic by sam nezmizel nikdy
local chuze: { [Model]: Chuze } = {}
-- Posledni stav kazdeho mazlicka podle cesty ve svete (ostrov, vybeh, id): prezije vymenu modelu
local pamet: { [string]: Chuze } = {}
local nahoda = Random.new()
-- Kdo si preje behat a s kym (Controllers/Prani): mazlicek bezi podel plotu soubezne s postavou
local behaS: { [Model]: Model } = {}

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
local POLOMER = 1.6 -- kdyz model polomer nema (zalozni vzhled)

-- Kdyz se z pohledu hrace potkaji dve jmenovky, nechame tu blizsi.
-- Poradi se meni jen pri prekryvu. Na vzdalenych ostrovech to resi MaxDistance.
local function jmenovky(kamera: Camera, tvorove: { Model })
	local radky: { { gui: BillboardGui, bod: Vector3 } } = {}
	for _, tvor in tvorove do
		local vzhled = tvor:FindFirstChild("Vzhled")
		local hlava = vzhled and vzhled:FindFirstChild("Head")
		if not hlava or not hlava:IsA("BasePart") then continue end
		local gui = hlava:FindFirstChildOfClass("BillboardGui")
		if not gui then continue end
		local bod, videt = kamera:WorldToViewportPoint(hlava.Position + kamera.CFrame.UpVector * gui.StudsOffset.Y)
		if videt and bod.Z > 0 then
			table.insert(radky, { gui = gui, bod = bod })
		else
			gui.Enabled = true
		end
	end
	table.sort(radky, function(a, b) return a.bod.Z < b.bod.Z end)
	local ohnisko = kamera.ViewportSize.Y / (2 * math.tan(math.rad(kamera.FieldOfView) / 2))
	for i, r in radky do
		local videt = true
		for j = 1, i - 1 do
			local pred = radky[j]
			local rozdilBodu = r.bod - pred.bod
			local meritko = ohnisko / pred.bod.Z
			if pred.gui.Enabled and math.abs(rozdilBodu.X) < math.min(128, 6 * meritko)
				and math.abs(rozdilBodu.Y) < math.min(22, meritko + 4) then
				videt = false
				break
			end
		end
		r.gui.Enabled = videt
	end
end

local function jeNoc(): boolean
	local hodin = Lighting.ClockTime
	return hodin < 6 or hodin >= 18.4
end

-- Dosel, kam chtel: co bude delat, nez zase vyrazi
local function odpocinek(stav: Chuze, ted: number, blizko: boolean)
	local los = nahoda:NextNumber()
	local spanek = if blizko then 0 elseif jeNoc() then 0.75 else 0.14
	local cinnost: string? = nil
	local doba = nahoda:NextNumber(1.2, 4)
	if los < spanek then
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

local function pohnout(model: Model, podlaha: CFrame, vybeh: number, dt: number, ted: number, clovek: Vector3?, sousede: { Model }, poradi: number)
	local stav = chuze[model]
	if not stav and not Prochazka.uplny(model) then
		return -- zbytek modelu teprve prijde
	end
	if not stav or stav.podlaha ~= podlaha then
		local mistne = podlaha:ToObjectSpace(model:GetPivot())
		local _, otoceni = mistne:ToOrientation()
		local polomer = model:GetAttribute("Polomer")
		local novy: Chuze = {
			x = math.clamp(mistne.X, -vybeh, vybeh),
			z = math.clamp(mistne.Z, -vybeh, vybeh),
			cilX = 0,
			cilZ = 0,
			smer = otoceni,
			ceka = ted + nahoda:NextNumber(0.3, 2.5),
			krok = nahoda:NextNumber(0, 6),
			podlaha = podlaha,
			polomer = if typeof(polomer) == "number" then polomer else POLOMER,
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
			naklon = 0,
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
			novy.cinnost = minuly.cinnost
			novy.pozorDo, novy.vyrazi, novy.kPlotu = minuly.pozorDo, minuly.vyrazi, minuly.kPlotu
			novy.pozdravil, novy.uHrace = minuly.pozdravil, minuly.uHrace
			novy.tuli, novy.tuliOd, novy.tuliDo = minuly.tuli, minuly.tuliOd, minuly.tuliDo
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
		stav.pozdravil = math.max(stav.pozdravil, ted - ZNOVU + 8)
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
			if ted - stav.pozdravil > (if prisel then 10 else ZNOVU) then
				stav.pozdravil = ted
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
		if d > odstup + 0.4 and (stav.cilX - stav.x) ^ 2 + (stav.cilZ - stav.z) ^ 2 > 0.5 then
			rychlost = if tuli then BEH else BEH_VEDLE
		else
			diva = hostitel
			nalada = if tuli then "radost" else "hraje" -- vyzyva: pojd behat
		end
	elseif hra then
		local ja = hra.a == model
		local druhy = chuze[if ja then hra.b else hra.a]
		local ubehlo, zbyva = ted - hra.od, hra.konec - ted
		diva = Vector3.new(druhy.x, 0, druhy.z)
		if ubehlo < 1.1 then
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
	elseif ted >= stav.ceka then
		if stav.cinnost == "spi" then
			Pohyb.naladit(model, "protahne", 1.6)
			stav.ceka = ted + 1.6
		else
			rychlost = RYCHLOST
		end
		stav.cinnost = nil
	else
		nalada = stav.cinnost
	end

	if rychlost > 0 then
		local dx, dz = stav.cilX - stav.x, stav.cilZ - stav.z
		local zbyva = math.sqrt(dx * dx + dz * dz)
		if zbyva < 0.25 then
			if stav.kPlotu then
				-- Dobehl k hraci: pozdrav
				stav.kPlotu = false
				Pohyb.naladit(model, if nahoda:NextNumber() < 0.5 then "mava" else "radost", 1.7)
			elseif not hra and not hostitel then
				odpocinek(stav, ted, kHraci ~= nil)
				novyCil(stav, vybeh)
			end
		else
			cilSmer = math.atan2(-dx, -dz)
			-- Jde, az kdyz je skoro otoceny k cili
			if math.abs(rozdil(stav.smer, cilSmer)) < (if rychlost > RYCHLOST then 1.2 else 0.6) then
				local ujde = math.min(zbyva, rychlost * dt)
				stav.x += dx / zbyva * ujde
				stav.z += dz / zbyva * ujde
			end
		end
	elseif diva then
		local dx, dz = diva.X - stav.x, diva.Z - stav.z
		if dx * dx + dz * dz > 1 then
			cilSmer = math.atan2(-dx, -dz)
		end
	end
	-- Mazlicci si nelezou do cesty: kdo je moc blizko jineho, ustoupi a najde si jiny cil
	if not drzi then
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
						novyCil(stav, vybeh)
					end
				end
			end
		end
	end
	local draha = math.sqrt((stav.x - predX)^2 + (stav.z - predZ)^2)
	local u = (ted - stav.skokOd) / SKOK_TRVA
	local nadZemi = if u > 0 and u < 1 and not drzi then 4 * u * (1 - u) * math.clamp(stav.polomer, 0.6, 1.3) else 0
	-- Pri hlazeni se naklani ze strany na stranu a opira se o ruku
	local naklon = 0
	if tuli and hostitel and rychlost == 0 then
		naklon = 0.13 * math.sin((ted - stav.tuliOd) * 6.5)
	end
	if naklon ~= 0 or stav.naklon ~= 0 then
		naklon = stav.naklon + (naklon - stav.naklon) * math.min(1, dt * 10)
		if not tuli and math.abs(naklon) < 0.004 then
			naklon = 0
		end
	end
	if not drzi and (draha > 0 or nadZemi ~= stav.nadZemi or naklon ~= stav.naklon or math.abs(rozdil(stav.smer, cilSmer)) >= 0.01) then
		stav.smer += rozdil(stav.smer, cilSmer) * math.min(1, dt * (if rychlost > RYCHLOST then 9 else OTACENI))
		model:PivotTo(podlaha * CFrame.new(stav.x, nadZemi, stav.z) * CFrame.Angles(0, stav.smer, 0) * CFrame.Angles(0, 0, naklon))
	end
	stav.nadZemi = nadZemi
	stav.naklon = naklon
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
		stav.krok += draha / (1.85 * kostra.krok)
		-- Za hracem otaci hlavu, i kdyz se zrovna venuje necemu jinemu
		local kam: Vector3? = nil
		if kHraci and clovek and not hra and (ted < stav.pozorDo or math.sin(ted * 0.6 + stav.polomer * 9 + poradi) > 0) then
			kam = clovek + Vector3.new(0, 1.5, 0)
		end
		if hostitel and kdo then
			kam = kdo:GetPivot().Position + Vector3.new(0, 1.5, 0)
		end
		Pohyb.zij(kostra, ted, stav.krok, draha > 0.001, vzdalenost, nalada, kam, rychlost > RYCHLOST)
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
		if s and not s.hra and s.kostra and s.cinnost ~= "spi" and ted >= s.pozorDo and model:GetAttribute("Rezie") == nil then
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
	local hra: Hra = { a = a, b = b, honena = honena, od = ted, konec = ted + (if honena then nahoda:NextNumber(7, 10) else 4.6) }
	for _, model in { a, b } do
		local s = chuze[model]
		s.hra = hra
		s.cinnost = nil
		s.cilX, s.cilZ = s.x, s.z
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

-- Nejblizsi mazlicek ve vybehu, ktereho jde pohladit: nehybe jim scena krmeni a stoji do `dosah` studu od mista
-- (vodorovne, od kraje jeho pudorysu). Hleda na vsech ostrovech, ktere jsou videt.
function Prochazka.kPohlazeni(misto: Vector3, dosah: number): Model?
	local ted = os.clock()
	local nej: Model? = nil
	for model, stav in chuze do
		if ted - stav.naposled < 0.5 and stav.kostra and model.Parent then
			local k = model:GetPivot().Position - misto
			local d = math.sqrt(k.X * k.X + k.Z * k.Z) - stav.polomer
			if d < dosah and math.abs(k.Y) < 9 then
				local rezie = model:GetAttribute("Rezie")
				if typeof(rezie) ~= "number" or ted >= rezie then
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
		if stav.cinnost == "spi" then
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
		pohnout(model, podlaha, vybeh, 0, os.clock(), nil, {}, 1)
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
	for klic, stav in pamet do
		if ted - stav.naposled > 5 then
			pamet[klic] = nil -- navazuje se jen do NAVAZAT; kdo jen stoji mimo dohled, svuj stav ma v chuze
		end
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
	local minule = os.clock()
	local dalsi = 0
	local dalsiJmena = 0
	local dalsiPrehled = 0
	local dalsiUklid = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		if ted < dalsi then
			return
		end
		dalsi = ted + 1 / 30
		local dt = math.min(ted - minule, 0.2)
		minule = ted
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
		-- Pri stavbe z nadhledu postava stoji bokem, mazlicci se na ni neohlizeji
		local gui = hrac:FindFirstChildOfClass("PlayerGui")
		local stavba = gui and gui:FindFirstChild("IslandBuilder")
		if stavba and stavba:IsA("ScreenGui") and stavba.Enabled then
			clovek = nil
		end
		if obnovitVybehy or ted >= dalsiPrehled then
			obnovitVybehy = false
			dalsiPrehled = ted + 0.25
			najitVybehy(ostrovy)
		end
		if ted >= dalsiUklid then
			dalsiUklid = ted + 5
			uklidit(ted)
		end
		for _, v in vybehy do
			local daleko = (v.podlaha.Position - oko).Magnitude
			if daleko > DOHLED then
				continue
			end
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
				pohnout(model, v.podlaha, v.pul, dt, ted, clovek, tvorove, i)
			end
			if zkontrolovat and #tvorove > 1 and daleko < 50 then
				jmenovky(kamera, tvorove)
			end
		end
	end)
end

return Prochazka
