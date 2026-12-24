--!strict
-- Zony (zadani autora 19. 12.): ostrov je rozdeleny na zony plne neporadku.
-- Zonu hrac nejdriv koupi, potom uklidi kus po kusu a teprve v uklizene zone stavi vybehy.
-- Ciste vypocty bez instanci, pouziva je server i klient.
--
-- Od 20. 12. jsou zony parcely (zadani autora: maly start u hradu na kraji, zbytek ostrova ke koupi):
-- ostrov ma ctyri rady napric a v kazde rade parcelu vpravo a vlevo od cesty. Poradi na ostrove:
--   1 = start vpravo od hradu (zdarma, prekazky jen vedle hradu a u brehu, travnik za nim volny), 2 = vlevo od hradu, 3 a 4 = druha rada, 5 a 6 = treti, 7 a 8 = ctvrta.
-- Liche parcely lezi vpravo (+X), sude vlevo. Stred ostrova (cesta od clunu k mostu) k zadne nepatri.
--
-- Profil `zony` ma jedno cislo na zonu (osm zon na ostrov, v poradi vyse):
--   -1 = zona jeste neni koupena
--    0 = uklizeno, da se stavet
--   >0 = koupeno, bity rikaji, ktere kusy neporadku jeste lezi (bit k-1 = kus k)
--   -2 = zona lezi na ostrove, ktery hrac nema
-- Pole ma od 20. 12. vzdy parcely vsech ostrovu (znacka profilu `ostrovy`): hrac si na rozcesti vybira,
-- ke kteremu ostrovu postavi most driv, takze muze mit Frost bez Blossomu. Starsi profil mel jen parcely
-- ostrovu, ktere hrac ma, a ty sly vzdy popořadě (delka 8, 16 nebo 24).
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Pozemky = require(script.Parent.Pozemky)
local Prekazky = require(script.Parent.Prekazky)

local Zony = {}

Zony.NA_OSTROV = Config.ZONY.NA_OSTROV
Zony.STARE_NA_OSTROV = 3 -- profily pred parcelami mely tri pruhy na ostrov
Zony.KUSU = Config.ZONY.KUSU
Zony.PLNA = 2 ^ Config.ZONY.KUSU - 1 -- vsechny kusy na miste
Zony.BEZ_OSTROVA = -2 -- zona na ostrove, ktery hrac nema

-- Ostrov, na kterem zona lezi
function Zony.ostrov(zona: number): number
	return math.ceil(zona / Zony.NA_OSTROV)
end

-- Cena zony. Zony dalsich ostrovu jsou v cene ostrova, proto nil.
function Zony.cena(zona: number): number?
	return Config.ZONY.CENY[zona]
end

-- Je zona cela uklizena?
function Zony.uklizena(zony: { number }, zona: number): boolean
	return zony[zona] == 0
end

-- Patri zona hraci? Stavet se da i v neuklizene zone, jen ne pres lezici kus neporadku (viz Stavby.lze).
function Zony.koupena(zony: { number }, zona: number): boolean
	local stav = zony[zona]
	return stav ~= nil and stav >= 0
end

function Zony.lezi(stav: number, kus: number): boolean
	return stav > 0 and bit32.band(stav, bit32.lshift(1, kus - 1)) ~= 0
end

function Zony.zbyva(stav: number): number
	local n = 0
	for kus = 1, Zony.KUSU do
		if Zony.lezi(stav, kus) then
			n += 1
		end
	end
	return n
end

-- Stav zony po uklizeni jednoho kusu
function Zony.bezKusu(stav: number, kus: number): number
	return if Zony.lezi(stav, kus) then stav - bit32.lshift(1, kus - 1) else stav
end

-- Smi hrac zonu koupit? Kupuje se popořadě a jen zony s cenou.
function Zony.lzeKoupit(zony: { number }, zona: number): boolean
	return zony[zona] == -1 and Zony.cena(zona) ~= nil and (zona == 1 or zony[zona - 1] ~= -1)
end

-- Novy hrac: prvni zona je jeho (neuklizena), dalsi si koupi. Dalsi ostrovy jeste nema.
function Zony.nove(): { number }
	local zony = {}
	for zona = 1, #Config.OSTROVY * Zony.NA_OSTROV do
		zony[zona] = if zona > Zony.NA_OSTROV then Zony.BEZ_OSTROVA elseif Zony.cena(zona) == 0 then Zony.PLNA else -1
	end
	return zony
end

-- Ma hrac ostrov? Ostrovy nejdou popořadě: po Farmlandu si hrac vybira, takze se pta na kazdy zvlast.
function Zony.ma(zony: { number }, ostrov: number): boolean
	local stav = zony[(ostrov - 1) * Zony.NA_OSTROV + 1]
	return stav ~= nil and stav ~= Zony.BEZ_OSTROVA
end

-- Kolik ostrovu hrac ma (vcetne domovskeho)
function Zony.ostrovu(zony: { number }): number
	local pocet = 0
	for ostrov = 1, #Config.OSTROVY do
		if Zony.ma(zony, ostrov) then
			pocet += 1
		end
	end
	return pocet
end

-- Novy ostrov prinese koupene, ale neuklizene zony
function Zony.datOstrov(zony: { number }, ostrov: number)
	for zona = (ostrov - 1) * Zony.NA_OSTROV + 1, ostrov * Zony.NA_OSTROV do
		zony[zona] = Zony.PLNA
	end
end

-- Mnozina prvnich `pocet` ostrovu (stare profily, kde ostrovy sly popořadě)
function Zony.prvnich(pocet: number): { boolean }
	local ma: { boolean } = {}
	for ostrov = 1, #Config.OSTROVY do
		ma[ostrov] = ostrov == 1 or ostrov <= pocet
	end
	return ma
end

-- Je to pole zon z doby pred parcelami (tri pruhy na ostrov)? Delky 3, 6, 9 proti dnesnim 8, 16, 24.
function Zony.jsouStare(ulozene: { any }): boolean
	return #ulozene % Zony.NA_OSTROV ~= 0 and #ulozene % Zony.STARE_NA_OSTROV == 0
end

-- Je to platny stav zony ostrova, ktery hrac ma?
local function platnyStav(hodnota: any): boolean
	return typeof(hodnota) == "number" and hodnota % 1 == 0 and hodnota >= -1 and hodnota <= Zony.PLNA
end

-- Ktere ostrovy hrac ma podle ulozeneho pole zon. Vraci ma[ostrov] pro vsechny ostrovy, domovsky je vzdy jeho.
-- znacka = profil ma znacku `ostrovy`, tedy pole se vsemi ostrovy a s -2 u tech, ktere nema.
-- Profil bez znacky mel ostrovy popořadě a rozhoduje delka pole (3, 6, 9 pruhu nebo 8, 16, 24 parcel).
-- Poskozeny profil se znackou: ostrov je hrace, kdyz ma aspon jednu platnou parcelu (o koupeny ostrov
-- hrac neprijde); kdyz jsou vsechny -2 nebo nesmysl, ostrov nema.
function Zony.maVProfilu(ulozene: any, znacka: boolean): { boolean }
	if typeof(ulozene) ~= "table" then
		return Zony.prvnich(1)
	end
	local stare = Zony.jsouStare(ulozene)
	local ma = Zony.prvnich(math.floor(#ulozene / (if stare then Zony.STARE_NA_OSTROV else Zony.NA_OSTROV)))
	if znacka and not stare then
		for ostrov = 2, #Config.OSTROVY do
			if ma[ostrov] then
				ma[ostrov] = false
				for zona = (ostrov - 1) * Zony.NA_OSTROV + 1, ostrov * Zony.NA_OSTROV do
					if platnyStav(ulozene[zona]) then
						ma[ostrov] = true
						break
					end
				end
			end
		end
	end
	return ma
end

-- Prevod starych pruhu na parcely. Pruh 1 lezel od spawnu po stred ostrova (dnes prvni dve rady),
-- pruh 2 a 3 za stredem (dnes treti a ctvrta rada). Parcela zdedi stav sveho pruhu, o nic koupeneho hrac neprijde.
function Zony.zeStarych(ulozene: { any }): { any }
	local nove = {}
	for o = 1, math.floor(#ulozene / Zony.STARE_NA_OSTROV) do
		local a, b, c = ulozene[o * 3 - 2], ulozene[o * 3 - 1], ulozene[o * 3]
		for _, stav in { a, a, a, a, b, b, c, c } do
			table.insert(nove, stav)
		end
	end
	return nove
end

-- Nacte zony z ulozeneho profilu. Profil ulozeny pred zonami (bez pole `zony`) ma vsechno uklizene,
-- at stary hrac o nic neprijde. ma = ktere ostrovy hrac ma (Zony.maVProfilu). zastaveno[zona] = v zone stoji stavba
-- ze stareho profilu s pevnymi pozemky, takova zona je vzdy uklizena.
-- Vraci vzdy parcely vsech ostrovu: ostrov, ktery hrac nema, je ma na BEZ_OSTROVA.
function Zony.nacist(ulozene: any, ma: { boolean }, zastaveno: { [number]: boolean }): { number }
	local zony: { number } = {}
	local stare = typeof(ulozene) ~= "table"
	if not stare and Zony.jsouStare(ulozene) then
		ulozene = Zony.zeStarych(ulozene)
	end
	for zona = 1, #Config.OSTROVY * Zony.NA_OSTROV do
		if not ma[Zony.ostrov(zona)] then
			zony[zona] = Zony.BEZ_OSTROVA
			continue
		end
		local hodnota = if stare then 0 else ulozene[zona]
		local cena = Zony.cena(zona)
		-- Chybejici nebo poskozena hodnota: parcela, ktera neco stoji, zustane na prodej
		local stav = if cena and cena > 0 then -1 else Zony.PLNA
		if platnyStav(hodnota) then
			stav = hodnota
		end
		if stav == -1 and (cena == nil or cena == 0) then
			stav = Zony.PLNA -- zona zdarma a zony koupeneho ostrova nemohou byt zamcene
		end
		if zastaveno[zona] then
			stav = 0
		end
		zony[zona] = stav
	end
	return zony
end

-- Rozlozeni parcel na ostrove (mistni souradnice: stred ostrova 0, -Z clun a hrad, +Z most, +X vpravo).
-- Rady jsou 1,2x dal nez ve svete 1 (tam -4, 15, 34 a -10, 9, 28), stejne jako cely ostrov (Obrys.MERITKO):
-- prepoctena stavba stareho profilu tak zustane ve sve parcele.
local RADY = { -5, 18, 41 } -- z, kde zacina druha, treti a ctvrta rada na domovskem ostrove
local RADY_DALSI = { -12, 11, 34 } -- dalsi ostrovy jsou mensi a kulate
local U_CESTY = 8 -- parcela zacina takhle daleko od stredu cesty
-- Vpravo od mola (parcela 2) je v rohu vez s dvorem, parcela zacina az za nimi (Config.HRAD.KONEC).
-- Startovni parcela 1 je vlevo. Prekazky ma na pevnych mistech ve dvou shlucich bliz k molu, travnik dal je volny.
local START_KUSY = {
	Vector2.new(16, -50), Vector2.new(29, -47), Vector2.new(42, -33), Vector2.new(22.5, -43.5),
	Vector2.new(35.5, -40), Vector2.new(16, -43.5), Vector2.new(22.5, -50), Vector2.new(29, -40.5),
}
local OD_BREHU = 5 -- prekazky a stred parcely nesahaji az na okraj travy
-- Stred prekazky je od okraje travy jeste o tolik dal (mereno ke stredu ostrova): prekazka je siroka
-- az 8 studu a v pruhu u brehu stoji plot, stromy a jejich ozdoby. Drive jimi prekazky prochazely.
-- Na kulatych ostrovech jsou parcely mensi a stromy stoji na znamych mistech (Obrys.STROMY_DALSICH):
-- tam staci mensi odstup od brehu a prekazka se vyhne primo stromum (kmeni i korune).
local OD_STROMU = 4.5
local OD_STROMU_DALSI = 2.5
local U_KMENE = 7

-- Smi na miste x, z ostrova lezet stred prekazky? (dost daleko od plotu, stromu a jejich ozdob)
local function mimoStromy(ostrov: number, x: number, z: number): boolean
	if ostrov == 1 then
		return Obrys.uvnitr(1, x, z, OD_BREHU + OD_STROMU)
	end
	if not Obrys.uvnitr(ostrov, x, z, OD_BREHU + OD_STROMU_DALSI) then
		return false
	end
	local r = Obrys.DALSI - Obrys.KMEN_OD_OKRAJE
	for _, stupne in Obrys.STROMY_DALSICH do
		local uhel = math.rad(stupne)
		local dx, dz = x + r * math.sin(uhel), z + r * math.cos(uhel)
		if dx * dx + dz * dz < U_KMENE * U_KMENE then
			return false
		end
	end
	return true
end

local function rady(ostrov: number): { number }
	return if ostrov == 1 then RADY else RADY_DALSI
end
Zony.rady = rady -- pro ozdoby u cesty (lucerny stoji mezi cedulemi parcel)

-- Rada (0 az 3) a strana (1 vpravo, -1 vlevo) parcely
function Zony.rada(zona: number): (number, number)
	local p = (zona - 1) % Zony.NA_OSTROV + 1
	return math.ceil(p / 2) - 1, if p % 2 == 1 then 1 else -1
end

-- Zona, do ktere patri misto na ostrove (x, z = mistni souradnice od stredu ostrova)
function Zony.zonaMista(ostrov: number, x: number, z: number): number
	local r = rady(ostrov)
	local rada = if z < r[1] then 0 elseif z < r[2] then 1 elseif z < r[3] then 2 else 3
	return (ostrov - 1) * Zony.NA_OSTROV + rada * 2 + (if x >= 0 then 1 else 2)
end

-- Jak daleko od cesty saha trava na dane strane ostrova (okraj = o kolik bliz nez breh)
local function sirka(ostrov: number, strana: number, z: number, okraj: number): number
	local x = 0
	while x < Obrys.NEJVETSI and Obrys.uvnitr(ostrov, strana * (x + 1), z, okraj) do
		x += 1
	end
	return x
end

-- Obdelnik parcely: vnitrni hrana u cesty a rozsah v ose z, oriznuty tam, kde je ostrov jeste dost siroky.
-- Vnejsi hrana sleduje breh. Zavisi jen na tvaru ostrova, proto se pocita jednou.
type Obdelnik = { ostrov: number, strana: number, uvnitr: number, z0: number, z1: number }
local obdelniky: { [number]: Obdelnik } = {}

local function obdelnik(zona: number): Obdelnik
	local hotovy = obdelniky[zona]
	if hotovy then
		return hotovy
	end
	local ostrov = Zony.ostrov(zona)
	local rada, strana = Zony.rada(zona)
	local uvnitr = U_CESTY
	local r = rady(ostrov)
	local z0 = if zona == 2 then Config.HRAD.KONEC elseif rada == 0 then -Obrys.NEJVETSI else r[rada]
	local z1 = r[rada + 1] or Obrys.NEJVETSI
	while z0 < z1 and sirka(ostrov, strana, z0, OD_BREHU) < uvnitr + 10 do
		z0 += 1
	end
	while z1 > z0 and sirka(ostrov, strana, z1, OD_BREHU) < uvnitr + 10 do
		z1 -= 1
	end
	local novy: Obdelnik = { ostrov = ostrov, strana = strana, uvnitr = uvnitr, z0 = z0, z1 = z1 }
	obdelniky[zona] = novy
	return novy
end

-- Pro plot kolem parcely: ostrov, strana, vnitrni hrana a rozsah v ose z
function Zony.parcela(zona: number): (number, number, number, number, number)
	local o = obdelnik(zona)
	return o.ostrov, o.strana, o.uvnitr, o.z0, o.z1
end

-- Stred parcely a jeji rozmery v mistnich souradnicich ostrova (pro tlacitko v rezimu stavby)
function Zony.stredMista(zona: number): (number, number, number, number)
	local o = obdelnik(zona)
	local z = (o.z0 + o.z1) / 2
	local vnejsi = sirka(o.ostrov, o.strana, z, OD_BREHU)
	return o.strana * (o.uvnitr + vnejsi) / 2, z, vnejsi - o.uvnitr, o.z1 - o.z0
end

-- Stred zony na povrchu ostrova. domov = povrch domovskeho ostrova.
function Zony.stred(domov: CFrame, zona: number): CFrame
	local x, z = Zony.stredMista(zona)
	local ostrov = Zony.ostrov(zona)
	return Pozemky.stred(domov, ostrov) * CFrame.new(x, Obrys.vyska(ostrov, x, z), z)
end

-- Kde stoji cedule parcely: u cesty a celem k ni, at k ni hrac dojde. 
function Zony.cedule(domov: CFrame, zona: number): CFrame
	local o = obdelnik(zona)
	local rada = Zony.rada(zona)
	local x = o.strana * (U_CESTY - 1.2)
	local z = if rada == 0 and o.ostrov == 1 then rady(1)[1] - 12 else (o.z0 + o.z1) / 2
	return Pozemky.stred(domov, o.ostrov) * CFrame.new(x, Obrys.vyska(o.ostrov, x, z), z) * CFrame.Angles(0, -o.strana * math.pi / 2, 0)
end

-- Kde v parcele lezi prekazky: podil sirky (od cesty k brehu) a hloubky parcely
local MISTA = {
	Vector2.new(0.12, 0.24),
	Vector2.new(0.5, 0.18),
	Vector2.new(0.88, 0.3),
	Vector2.new(0.2, 0.76),
	Vector2.new(0.58, 0.8),
	Vector2.new(0.9, 0.7),
}

local ROZESTUP = 8 -- kusy v parcele maji byt aspon takhle daleko od sebe (kus zabira 6 studu)
local VEDLE = 5.2 -- druzka lezi takhle blizko vedle sveho kusu
local rozmisteni: { [number]: { Vector2 } } = {}

-- Kusy 7 a 8: co nejbliz ke svemu kusu, ale do zadneho jineho nezasahuji a nelezi pres hranu terasy
local function pridatDruzky(zona: number, o: Obdelnik, volna: { Vector2 }, mista: { Vector2 })
	local function rovne(bod: Vector2): boolean
		local y = Obrys.vyska(o.ostrov, o.strana * bod.X, bod.Y)
		for _, d in { Vector2.new(3, 3), Vector2.new(-3, 3), Vector2.new(3, -3), Vector2.new(-3, -3) } do
			if math.abs(Obrys.vyska(o.ostrov, o.strana * (bod.X + d.X), bod.Y + d.Y) - y) > 0.1 then
				return false
			end
		end
		return true
	end
	for kus = 7, Zony.KUSU do
		local k = mista[Prekazky.druzka(zona, kus) or 1]
		local rozestup = VEDLE
		local nejlepsi: Vector2? = nil
		while not nejlepsi and rozestup > 0 do
			local nejbliz = math.huge
			for _, bod in volna do
				local daleko = (bod - k).Magnitude
				if daleko < nejbliz and rovne(bod) then
					local volno = true
					for _, jiny in mista do
						if (bod - jiny).Magnitude < rozestup then
							volno = false
							break
						end
					end
					if volno then
						nejlepsi, nejbliz = bod, daleko
					end
				end
			end
			rozestup -= 1
		end
		mista[kus] = nejlepsi or k
	end
end

-- Mista vsech kusu parcely. Kazdy kus chce na sve misto z MISTA; kde je parcela uzka nebo melka,
-- posune se na nejblizsi volne misto dost daleko od ostatnich. Pocita se jednou, vysledek je vzdy stejny.
local function mistaKusu(zona: number): { Vector2 }
	local hotova = rozmisteni[zona]
	if hotova then
		return hotova
	end
	local o = obdelnik(zona)
	local okraj = if o.z1 - o.z0 < 16 then 2.5 else 4
	local zOd, zDo = o.z0 + okraj, o.z1 - okraj
	if zona == 1 then
		rozmisteni[zona] = START_KUSY
		return START_KUSY
	end
	local volna: { Vector2 } = {}
	local z = zOd
	while z <= zDo do
		local vnejsi = sirka(o.ostrov, o.strana, z, OD_BREHU)
		local x = o.uvnitr + okraj
		while x <= vnejsi - 1 do
			if mimoStromy(o.ostrov, o.strana * x, z) then
				table.insert(volna, Vector2.new(x, z))
			end
			x += 1.5
		end
		z += 1.5
	end
	local mista: { Vector2 } = {}
	for kus = 1, #MISTA do
		local podil = MISTA[(kus - 1) % #MISTA + 1]
		local cz = zOd + podil.Y * math.max(0, zDo - zOd)
		local vnejsi = sirka(o.ostrov, o.strana, cz, OD_BREHU)
		local cil = Vector2.new(o.uvnitr + okraj + podil.X * math.max(0, vnejsi - 1 - o.uvnitr - okraj), cz)
		local nejlepsi = cil
		local rozestup = ROZESTUP
		while rozestup >= 0 do
			local nejbliz = math.huge
			for _, bod in volna do
				local vzdalenost = (bod - cil).Magnitude
				if vzdalenost < nejbliz then
					local volno = true
					for _, jiny in mista do
						if (bod - jiny).Magnitude < rozestup then
							volno = false
							break
						end
					end
					if volno then
						nejbliz = vzdalenost
						nejlepsi = bod
					end
				end
			end
			if nejbliz < math.huge then
				break
			end
			rozestup -= 1 -- parcela je mala: kusy budou bliz u sebe
		end
		mista[kus] = nejlepsi
	end
	pridatDruzky(zona, o, volna, mista)
	rozmisteni[zona] = mista
	return mista
end

-- Kus neporadku v mistnich souradnicich sveho ostrova (stejne jako mista staveb)
function Zony.mistoKusu(zona: number, kus: number): (number, number)
	local o = obdelnik(zona)
	local misto = mistaKusu(zona)[(kus - 1) % Zony.KUSU + 1]
	return o.strana * misto.X, misto.Y
end

function Zony.kus(domov: CFrame, zona: number, kus: number): CFrame
	local x, z = Zony.mistoKusu(zona, kus)
	local ostrov = Zony.ostrov(zona)
	return Pozemky.stred(domov, ostrov) * CFrame.new(x, Obrys.vyska(ostrov, x, z), z) * CFrame.Angles(0, (zona * 7 + kus * 3) % 6, 0)
end

-- Za kolikatou uklizenou parcelu je gem: parcel je vic nez byvalo pruhu, gemu ma zustat stejne
function Zony.uklizenych(zony: { number }): number
	local n = 0
	for _, stav in zony do
		if stav == 0 then
			n += 1
		end
	end
	return n
end

return Zony
