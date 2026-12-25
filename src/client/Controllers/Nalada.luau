--!strict
-- Nalada sveta (24. 12.: lepsi celkova atmosfera). JEDINY klientsky skript, ktery pise do Lighting, oparu, zare,
-- dobarveni (Grading), slunecnich paprsku, mraku a barvy vody. Ostatni sem jen hlasi, co se deje, a vrstvy se
-- skladaji v pevnem poradi, takze se neprepisuji navzajem:
--   1. hodina  Controllers/DenNoc rika, kolik je, vzhled k ni ma Shared.Obloha,
--   2. pocasi  Nalada.pocasi (Controllers/PocasiSveta): vlastni hodina a lehky nadech,
--   3. misto   podle kamery: Farmland zlaty, Blossom ruzovy, Frost chladny, volne more s pristavem, jeskyne,
--   4. scena   Nalada.scena, napr. trat lovu (Controllers/TrateNalada).
-- Kazda vrstva ma vahu 0 az 1, ktera se meni plynule. Kdyz se nic nemeni, nic se nepocita ani nezapisuje.
-- Vlastni ColorCorrectionEffect (Blackwake) se k tomu jen prinasobi v obraze, hodnoty odsud nemeni.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Obloha = require(ReplicatedStorage.Shared.Obloha)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Kvalita = require(script.Parent.Parent.Kvalita)
local DenNoc = require(script.Parent.DenNoc)

local Nalada = {}

local v, rgb = Vector3.new, Color3.fromRGB
local hrac = Players.LocalPlayer

local PREHLED = 0.25 -- jak casto se zjistuje, kde kamera je
local PRECHOD_MISTA = 2.4 -- sekund z jednoho mista do druheho
local PRECHOD_JESKYNE = 1 -- za rohem je tma hned
local PRECHOD_POCASI = 4
local NEJRYCHLEJI = 1.8 -- hodin za sekundu, kdyz se nebe dohani (pocasi, zkouska)
local KROK_SLUNCE = 0.003 -- o kolik hodin se slunce pohne naraz: 0,05 stupne neni na stinech videt
local KROK_SLUNCE_SLABY = 0.008
local KROK_BAREV = 0.01

local MISTA: { [string]: Obloha.Uprava } = {
	farma = {
		krat = { slunce = v(1, 0.985, 0.94), opar = v(1.03, 1, 0.95), nadech = v(1, 0.994, 0.972) },
		plus = { sytost = 0.02, oslneni = 0.06, paprsky = 0.02 },
	},
	blossom = {
		krat = {
			opar = v(1.14, 0.93, 0.99), dalka = v(1.22, 0.93, 1.02), venku = v(1.05, 0.97, 1.02), okoli = v(1.05, 0.96, 1.02),
			nadech = v(1, 0.98, 0.99), mraky = v(1, 0.95, 0.98), kostky = v(1, 0.93, 0.97), voda = v(1.25, 1, 1),
		},
		plus = { hustota = 0.045, zakal = 0.5, kontrast = -0.02, zare = 0.05 },
	},
	-- Snih je bily: bez nizsi expozice by na nem zmizely vystupky
	frost = {
		krat = {
			opar = v(0.95, 1.02, 1.05), dalka = v(0.88, 1.03, 1.12), slunce = v(0.95, 0.985, 1.06), venku = v(0.95, 1, 1.06),
			nadech = v(0.972, 0.992, 1), voda = v(0.9, 1.06, 1.03),
		},
		plus = { hustota = 0.05, zakal = 0.6, sytost = -0.05, kontrast = 0.02, zare = 0.07, expozice = -0.07, odlesk = 0.1 },
	},
	more = {
		krat = { opar = v(0.98, 1.01, 1.02) },
		plus = { hustota = -0.02, zakal = 0.2, paprsky = 0.02, odlesk = 0.08 },
	},
	-- Uvnitr hory nerozhoduje hodina. OutdoorAmbient zustava, takze vchodem je videt normalni den.
	jeskyne = {
		barvy = { okoli = rgb(80, 70, 122), stin = rgb(18, 12, 40), opar = rgb(78, 64, 120), dalka = rgb(44, 36, 82), nadech = rgb(240, 236, 255) },
		cisla = { difuze = 0.3, expozice = 0.08, sytost = 0.16, kontrast = 0.1, zare = 0.6, prah = 1.25, oslneni = 0, paprsky = 0, odlesk = 0.2 },
	},
}

type Pocasi = { hodina: number?, uprava: Obloha.Uprava }
local POCASI: { [string]: Pocasi } = {
	golden = {
		hodina = 16.9,
		uprava = { krat = { nadech = v(1, 0.985, 0.93), opar = v(1, 1.03, 0.9), venku = v(1.05, 1, 0.9) }, plus = { sytost = 0.03, svetlost = 0.01, paprsky = 0.04 } },
	},
	rainbow = { uprava = { krat = { nadech = v(0.985, 1, 0.965) }, plus = { sytost = 0.03 } } },
	stars = { hodina = 18.8, uprava = { plus = { pokryti = -0.2, svetlost = 0.015, zare = 0.05 } } },
}

type Scena = { uprava: Obloha.Uprava, vaha: number }

local vzhled = Obloha.novy()
local hodina = 14.5
local vahyMist: { [string]: number } = { farma = 0, blossom = 0, frost = 0, more = 0, jeskyne = 0 }
local cileMist: { [string]: number } = { farma = 0, blossom = 0, frost = 0, more = 1, jeskyne = 0 }
local vahyPocasi: { [string]: number } = { golden = 0, rainbow = 0, stars = 0 }
local jakePocasi: string? = nil
local sceny: { [string]: Scena } = {}
local zmena = true -- nektera vaha se pohnula, vzhled se musi slozit znovu

-- Jak moc je kamera na miste (0 az 1): farma, blossom, frost, more (i pristav), jeskyne
function Nalada.misto(jmeno: string): number
	return vahyMist[jmeno] or 0
end

-- Vzhled, ktery je prave na obloze (jen ke cteni): kostkove mraky, trpyt na hladine
function Nalada.vzhled(): Obloha.Vzhled
	return vzhled
end

-- Udalost pocasi, nil = konec
function Nalada.pocasi(druh: string?)
	jakePocasi = if druh and POCASI[druh] then druh else nil
end

-- Vrstva sceny. Vahu si vede volajici, klidne kazdy snimek; 0 = scena skoncila.
function Nalada.scena(jmeno: string, uprava: Obloha.Uprava, vaha: number)
	local s = sceny[jmeno]
	local w = if vaha < 0.004 then 0 else math.min(vaha, 1)
	if not s then
		if w > 0 then
			sceny[jmeno] = { uprava = uprava, vaha = w }
			zmena = true
		end
		return
	end
	if math.abs(s.vaha - w) > 0.003 or (w == 0) ~= (s.vaha == 0) or s.uprava ~= uprava then
		s.uprava, s.vaha = uprava, w
		zmena = true
	end
end

---------------------------------------------------------------------------------------------------
-- Kde kamera je
---------------------------------------------------------------------------------------------------

local function hladce(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

local paprsek = RaycastParams.new()
paprsek.FilterType = Enum.RaycastFilterType.Exclude
paprsek.IgnoreWater = true

-- Jak hluboko v jeskyni hory kamera je (0 = venku). Obrys.vJeskyni zna jen pudorys hory, takze rozhoduje jeste
-- skala nad hlavou: na vrcholu a na ubocich zadna neni.
local function vJeskyni(povrch: CFrame, oko: Vector3): number
	local m = povrch:PointToObjectSpace(oko)
	if m.Y < 0 or m.Y > 45 or not Obrys.vJeskyni(m.X, m.Z) then
		return 0
	end
	local _, hloubka = Obrys.kHore(m.X, m.Z)
	local postava = hrac.Character
	paprsek.FilterDescendantsInstances = if postava then { postava } else {}
	if not workspace:Raycast(oko, v(0, 45, 0), paprsek) then
		return 0
	end
	return hladce((hloubka - 1) / 8)
end

local OSTROVY = { "farma", "blossom", "frost" } -- poradi v Config.OSTROVY

local function kdeJsem(oko: Vector3)
	local farma, blossom, frost = 0, 0, 0
	local domov: CFrame? = nil
	local nejblizDomov = math.huge
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	for _, model in if ostrovy then ostrovy:GetChildren() else {} do
		if not model:IsA("Model") then
			continue
		end
		-- Model ostrova ma pivot ve stredu na urovni travy (Svet.postavitOstrov)
		local povrch = model:GetPivot()
		for i in Config.OSTROVY do
			local stred = if i == 1 then povrch.Position else Pozemky.stred(povrch, i).Position
			local dal = v(stred.X - oko.X, 0, stred.Z - oko.Z).Magnitude
			local kraj = if i == 1 then Obrys.S_PLAZI else Obrys.DALSI + Obrys.PLAZ_DALSICH
			if i > 1 then
				-- Poloostrov se zriceninou patri k ostrovu
				local mistni = Pozemky.stred(povrch, i):PointToObjectSpace(oko)
				dal = math.min(dal, Obrys.kPoloostrovu(i, mistni.X, mistni.Z) + kraj - Obrys.ZRICENINA.polomer)
			end
			local w = 1 - hladce((dal - kraj + 12) / 45)
			local jmeno = OSTROVY[i]
			if jmeno == "farma" then
				farma = math.max(farma, w)
				if dal < nejblizDomov then
					nejblizDomov, domov = dal, povrch
				end
			elseif jmeno == "blossom" then
				blossom = math.max(blossom, w)
			elseif jmeno == "frost" then
				frost = math.max(frost, w)
			end
		end
	end
	-- Na mostech se nalady deli, dohromady davaji nejvys jednu
	local soucet = math.max(1, farma + blossom + frost)
	cileMist.farma, cileMist.blossom, cileMist.frost = farma / soucet, blossom / soucet, frost / soucet
	cileMist.more = math.clamp(1 - farma - blossom - frost, 0, 1)
	cileMist.jeskyne = if domov and nejblizDomov < 170 then vJeskyni(domov, oko) else 0
end

---------------------------------------------------------------------------------------------------
-- Zapis
---------------------------------------------------------------------------------------------------

type Nebe = { opar: Atmosphere, barvy: ColorCorrectionEffect, zare: BloomEffect, paprsky: SunRaysEffect, mraky: Clouds? }

local function slozit()
	Obloha.podle(hodina, vzhled)
	for druh, w in vahyPocasi do
		Obloha.upravit(vzhled, POCASI[druh].uprava, w)
	end
	for jmeno, w in vahyMist do
		if jmeno ~= "jeskyne" then
			Obloha.upravit(vzhled, MISTA[jmeno], w)
		end
	end
	Obloha.upravit(vzhled, MISTA.jeskyne, vahyMist.jeskyne) -- prebije ostrov, na kterem hora stoji
	for _, s in sceny do
		Obloha.upravit(vzhled, s.uprava, s.vaha)
	end
end

local function zapsat(nebe: Nebe)
	local b, c = vzhled.barvy, vzhled.cisla
	Lighting.Ambient, Lighting.OutdoorAmbient = b.okoli, b.venku
	Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = b.slunce, b.stin
	Lighting.Brightness, Lighting.ExposureCompensation = c.jas, c.expozice
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = c.difuze, c.odlesk
	Lighting.ShadowSoftness = c.mekkost
	local opar = nebe.opar
	opar.Color, opar.Decay = b.opar, b.dalka
	opar.Density, opar.Offset, opar.Haze, opar.Glare = c.hustota, c.odsazeni, c.zakal, c.oslneni
	local barvy = nebe.barvy
	barvy.TintColor = b.nadech
	barvy.Saturation, barvy.Contrast, barvy.Brightness = math.clamp(c.sytost, -0.3, 0.24), c.kontrast, c.svetlost
	nebe.zare.Intensity, nebe.zare.Threshold = c.zare, c.prah
	local sviti = c.paprsky > 0.005 and Kvalita.uroven() > 3
	if nebe.paprsky.Enabled ~= sviti then
		nebe.paprsky.Enabled = sviti
	end
	nebe.paprsky.Intensity = math.max(0, c.paprsky)
	local mraky = nebe.mraky
	if mraky then
		mraky.Color = b.mraky
		mraky.Cover, mraky.Density = math.clamp(c.pokryti, 0, 1), math.clamp(c.plnost, 0, 1)
	end
	workspace.Terrain.WaterColor = b.voda
end

-- Posune vahy k cilum. Vraci, jestli se nektera hnula.
local function posunout(vahy: { [string]: number }, cil: (string) -> number, dt: number, doba: (string) -> number): boolean
	local hnulo = false
	for jmeno, w in vahy do
		local kam = cil(jmeno)
		if w ~= kam then
			local krok = dt / doba(jmeno)
			vahy[jmeno] = if math.abs(kam - w) <= krok then kam else w + math.sign(kam - w) * krok
			hnulo = true
		end
	end
	return hnulo
end

local function cilMista(jmeno: string): number
	return cileMist[jmeno]
end
local function dobaMista(jmeno: string): number
	return if jmeno == "jeskyne" then PRECHOD_JESKYNE else PRECHOD_MISTA
end
local function cilPocasi(jmeno: string): number
	return if jakePocasi == jmeno then 1 else 0
end
local function dobaPocasi(_: string): number
	return PRECHOD_POCASI
end

-- Nejkratsi cesta po ciferniku
local function rozdilHodin(kam: number, od: number): number
	return (kam - od + 12) % 24 - 12
end

local function najitNebe(): Nebe?
	local opar = Lighting:WaitForChild("Atmosphere", 20)
	local barvy = Lighting:WaitForChild("Grading", 20)
	local zare = Lighting:WaitForChild("Bloom", 20)
	local paprsky = Lighting:WaitForChild("SunRays", 20)
	if opar and opar:IsA("Atmosphere") and barvy and barvy:IsA("ColorCorrectionEffect")
		and zare and zare:IsA("BloomEffect") and paprsky and paprsky:IsA("SunRaysEffect") then
		return { opar = opar, barvy = barvy, zare = zare, paprsky = paprsky, mraky = workspace.Terrain:FindFirstChildOfClass("Clouds") }
	end
	return nil
end

function Nalada.start()
	local nalezene = najitNebe()
	if not nalezene then
		warn("[Nalada] Nebe ze serveru chybi, zustava, jak je")
		return
	end
	local nebe: Nebe = nalezene
	hodina = DenNoc.hodina(workspace:GetServerTimeNow())
	local slunce, barev = -1, -1 -- pro kterou hodinu stoji slunce a jsou slozene barvy
	local odPrehledu = PREHLED
	local prvni = true

	RunService.PreRender:Connect(function(dt: number)
		dt = math.min(dt, 0.1)
		local kamera = workspace.CurrentCamera
		odPrehledu += dt
		if odPrehledu >= PREHLED and kamera then
			odPrehledu = 0
			kdeJsem(kamera.CFrame.Position)
			if prvni then
				prvni = false
				for jmeno, w in cileMist do
					vahyMist[jmeno] = w
				end
				zmena = true
			end
		end

		local druh = jakePocasi
		local chce = (if druh then POCASI[druh].hodina else nil) or DenNoc.hodina(workspace:GetServerTimeNow())
		local rozdil = rozdilHodin(chce, hodina)
		if rozdil ~= 0 then
			-- Zblizka jede slunce presne podle rozvrhu, velky skok (pocasi) dozene a zpomali
			local krok = math.clamp(math.abs(rozdil) * 2.5, 0.02, NEJRYCHLEJI) * dt
			hodina = (hodina + math.clamp(rozdil, -krok, krok)) % 24
		end
		local jemnost = if Kvalita.uroven() > 4 then KROK_SLUNCE else KROK_SLUNCE_SLABY
		if slunce < 0 or math.abs(rozdilHodin(hodina, slunce)) >= jemnost then
			slunce = hodina
			Lighting.ClockTime = hodina
		end

		if posunout(vahyMist, cilMista, dt, dobaMista) then
			zmena = true
		end
		if posunout(vahyPocasi, cilPocasi, dt, dobaPocasi) then
			zmena = true
		end
		if zmena or barev < 0 or math.abs(rozdilHodin(hodina, barev)) >= KROK_BAREV then
			zmena = false
			barev = hodina
			slozit()
			zapsat(nebe)
		end
	end)
end

return Nalada
