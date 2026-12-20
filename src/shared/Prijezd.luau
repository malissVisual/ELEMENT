--!strict
-- Prijezd na domovsky ostrov (zadani autora 20. 12.: vizualni stranka). U mista, kde se hrac objevi,
-- vede od dlazdene cesty drevene molo pres plaz do vody, u jeho hlavy je privazana lodka a nad
-- brankou v plotu stoji vitaci brana. Po prknech mola se chodi, vsechno ostatni je jen na pohled:
-- nekoliduje a nejde zasahnout mysi ani paprskem. O nicem nerozhoduje.
--
-- Souradnice jsou mistni jako v Obrysu: -Z miri ke clunu a pristavu, +X doprava pri pohledu od spawnu.
-- Clun hrace (Vlajky) kotvi napric na ose 7 studu za plazi, molo konci tesne pred jeho bokem.
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Ploty = require(script.Parent.Ploty)
local Studs = require(script.Parent.Studs)

local Prijezd = {}
local rgb = Color3.fromRGB

-- Molo zacina tam, kde konci dlazdena cesta (Svet: 4 study pred spawnem smerem k vode)
Prijezd.ZACATEK = -(Config.OSTROV.SPAWN_OD_STREDU + 4)
Prijezd.POSUN_BRANY = 1.6 -- o kolik stoji sloupy brany pred kuly plotu smerem k vode
-- Spodek tramu brany nad travou. Pri 10,6 zakryval tram v uvodnim pohledu horni okraj jmenovek
-- vajec na stojanech (iPhone 16: 5,9 px z 17, Play 20. 12.). O stud vys je nad nimi s rezervou.
Prijezd.VYSKA_TRAMU = 11.6

local DREVO = rgb(120, 84, 56)
local DREVO_TMAVE = rgb(96, 66, 46)
local FOSNY = rgb(196, 134, 70)
local TRAM = rgb(150, 100, 62)
local STRISKA = rgb(96, 60, 44)
local PROVAZ = rgb(232, 208, 150)
local ZARE = rgb(255, 215, 136)
local TRUP = rgb(138, 71, 48)
local LEM = rgb(25, 55, 86)
local PALUBA = rgb(255, 231, 176)
local SEDACKA = rgb(32, 150, 141)

local function ozdoba(p: BasePart)
	p.CanCollide = false
	p.CanQuery = false
end

-- Kvadr s vystupky. x a z = stred vzhledem k mistu, y0 a y1 = spodek a vrch nad nim.
local function kvadr(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3): Part
	local p = Studs.dil(rodic, jmeno, m * CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(sx, y1 - y0, sz), barva)
	p.CanTouch = false
	return p
end

-- Hladky tenky dil (provaz) mezi dvema body
local function lano(rodic: Instance, jmeno: string, a: Vector3, b: Vector3)
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.Size = Vector3.new(0.2, 0.2, (b - a).Magnitude)
	p.CFrame = CFrame.lookAt(a:Lerp(b, 0.5), b)
	p.Color = PROVAZ
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = false
	p.CanTouch = false
	ozdoba(p)
	p.Parent = rodic
end

-- Molo (13 dilu): lavka od cesty k vode, hlava mola doprava, kuly, lucerna a bedna.
-- m = zacatek mola na povrchu travy. Prkna maji vrch 0,2 nad travou a 1,2 nad plazi.
local function molo(rodic: Instance, m: CFrame)
	kvadr(rodic, "Pier", m, 0, -6.5, -0.2, 0.2, 5, 13, FOSNY)
	kvadr(rodic, "Pier", m, 5.5, -11, -0.2, 0.2, 6, 4, FOSNY)
	ozdoba(kvadr(rodic, "PierEdge", m, -2.7, -6.5, -0.3, 0.35, 0.4, 13, DREVO))
	ozdoba(kvadr(rodic, "PierEdge", m, 2.7, -4.5, -0.3, 0.35, 0.4, 9, DREVO))
	ozdoba(kvadr(rodic, "Pile", m, -3.4, -3, -8, 1.8, 1, 1, DREVO_TMAVE))
	ozdoba(kvadr(rodic, "Pile", m, -3.4, -8, -8, 1.8, 1, 1, DREVO_TMAVE))
	ozdoba(kvadr(rodic, "Pile", m, -3.4, -12.5, -8, 1.8, 1, 1, DREVO_TMAVE))
	ozdoba(kvadr(rodic, "Pile", m, 3.4, -3, -8, 1.8, 1, 1, DREVO_TMAVE))
	ozdoba(kvadr(rodic, "Pile", m, 3.4, -8, -8, 1.8, 1, 1, DREVO_TMAVE))
	ozdoba(kvadr(rodic, "Pile", m, 9, -9.5, -8, 1.8, 1, 1, DREVO_TMAVE))
	ozdoba(kvadr(rodic, "Pile", m, 9, -12.5, -8, 1.8, 1, 1, DREVO_TMAVE))
	ozdoba(kvadr(rodic, "Crate", m, 7, -10.2, 0.2, 2.2, 2, 2, TRAM))

	-- Lucerna na poslednim kulu. Jmeno Lamp: klient ji nechava blikat jako lucerny u cesty.
	local lampa = Instance.new("Part")
	lampa.Name = "Lamp"
	lampa.Anchored = true
	lampa.Size = Vector3.new(0.8, 0.8, 0.8)
	lampa.CFrame = m * CFrame.new(-3.4, 2.2, -12.5)
	lampa.Color = ZARE
	lampa.Material = Enum.Material.Neon
	lampa.CastShadow = false
	lampa.CanTouch = false
	ozdoba(lampa)
	local zare = Instance.new("PointLight")
	zare.Color = rgb(255, 214, 150)
	zare.Range = 12
	zare.Brightness = 0.9
	zare.Shadows = false
	zare.Parent = lampa
	lampa.Parent = rodic
end

-- Lodka (11 dilu) privazana ke kulu na hlave mola. m = stred lodky na hladine, prid miri k mori (-Z).
local function lodka(rodic: Instance, m: CFrame, kul: Vector3)
	ozdoba(kvadr(rodic, "BoatHull", m, 0, 0.2, -0.5, 0.6, 2.6, 4.4, TRUP))
	ozdoba(kvadr(rodic, "BoatBow", m, 0, -2.5, -0.3, 0.7, 1.8, 1, TRUP))
	ozdoba(kvadr(rodic, "BoatStern", m, 0, 2.6, -0.4, 0.9, 2.6, 0.4, TRUP))
	ozdoba(kvadr(rodic, "BoatRail", m, -1.3, 0.2, 0.6, 0.9, 0.3, 4.4, LEM))
	ozdoba(kvadr(rodic, "BoatRail", m, 1.3, 0.2, 0.6, 0.9, 0.3, 4.4, LEM))
	ozdoba(kvadr(rodic, "BoatFloor", m, 0, 0.2, 0.6, 0.7, 2, 4, PALUBA))
	ozdoba(kvadr(rodic, "BoatSeat", m, 0, -0.8, 0.7, 0.95, 2.3, 0.7, SEDACKA))
	ozdoba(kvadr(rodic, "BoatSeat", m, 0, 1.2, 0.7, 0.95, 2.3, 0.7, SEDACKA))
	ozdoba(kvadr(rodic, "Oar", m, -0.6, 0.2, 0.95, 1.2, 0.25, 3.6, FOSNY))
	ozdoba(kvadr(rodic, "Oar", m, 0.6, 0.2, 0.95, 1.2, 0.25, 3.6, FOSNY))
	lano(rodic, "BoatRope", kul, (m * CFrame.new(-1.3, 0.9, -1.6)).Position)
end

-- Kde stoji krajni kul plotu u branky ke clunu (stejny vypocet jako Ploty.obvod). strana = -1 nebo 1.
local function kulBranky(strana: number): Vector2
	local r0 = Obrys.polomer(1, 0, -1) - Ploty.OD_BREHU
	local uhel = math.pi + strana * Ploty.PUL_BRANKY / r0
	local sx, sz = math.sin(uhel), math.cos(uhel)
	local r = Obrys.polomer(1, sx, sz) - Ploty.OD_BREHU
	return Vector2.new(sx * r, sz * r)
end

-- Vitaci brana (10 dilu): dva sloupy tesne pred krajnimi kuly plotu, tram se striskou a dva praporky.
-- Stoji sikmo jako branka v plotu a je sirsi nez ona, pruchod nezuzuje. Visici prkno tu neni:
-- v uvodnim pohledu zakryvalo jmenovky vajec na stojanech a branu hradu (Play 20. 12.).
-- Vsechny vysky nad sloupy se odvozuji od spodku tramu (Prijezd.VYSKA_TRAMU).
local function brana(rodic: Instance, povrch: CFrame)
	local a, b = kulBranky(1), kulBranky(-1)
	if a.X > b.X then
		a, b = b, a
	end
	local stred = (a + b) / 2
	local smer = (b - a).Unit
	local pul = (b - a).Magnitude / 2 + 0.6 -- sloupy stoji o kousek dal od osy nez kuly plotu
	-- Mistni X vede od leveho kulu k pravemu, mistni -Z k vode
	local ram = povrch * CFrame.fromMatrix(Vector3.new(stred.X, 0, stred.Y), Vector3.new(smer.X, 0, smer.Y), Vector3.yAxis)
	local z = -Prijezd.POSUN_BRANY
	local spodek = Prijezd.VYSKA_TRAMU
	local vrch = spodek + 1 -- vrch tramu a sloupu
	for _, s in { -1, 1 } do
		local x = s * pul
		ozdoba(kvadr(rodic, "GateBase", ram, x, z, -1.4, 0.8, 1.8, 1.8, DREVO_TMAVE))
		ozdoba(kvadr(rodic, "GatePost", ram, x, z, 0.8, vrch, 1.2, 1.2, DREVO))
		ozdoba(kvadr(rodic, "GateFlagPole", ram, x, z, vrch + 0.4, vrch + 2.2, 0.3, 0.3, DREVO))
		ozdoba(kvadr(rodic, "GateFlag", ram, x + 0.85, z, vrch + 1.3, vrch + 2.2, 1.4, 0.16, Ploty.PRAPOREK))
	end
	ozdoba(kvadr(rodic, "GateBeam", ram, 0, z, spodek, vrch, 2 * pul + 3, 1.4, TRAM))
	ozdoba(kvadr(rodic, "GateRoof", ram, 0, z, vrch, vrch + 0.4, 2 * pul + 4.4, 2.4, STRISKA))
end

-- Postavi prijezd do modelu dekoraci domovskeho ostrova. povrch = stred travy na jejim povrchu.
function Prijezd.postavit(rodic: Instance, povrch: CFrame)
	local zacatek = povrch * CFrame.new(0, 0, Prijezd.ZACATEK)
	molo(rodic, zacatek)
	local hladina = -Config.OSTROV.VYSKA_TRAVY
	local kul = (zacatek * CFrame.new(9, 1.5, -12.5)).Position
	lodka(rodic, zacatek * CFrame.new(11.4, hladina, -12.3), kul)
	brana(rodic, povrch)
end

return Prijezd
