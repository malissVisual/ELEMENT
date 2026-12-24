--!strict
-- Co z hlavni obrazovky uz hrac vidi (24. 12.: novy hrac nema byt zavaleny). Tlacitka a okna se objevuji po
-- jednom, kdyz je hrac potrebuje. Kdo vstoupi do hry s mazlickem (kazdy starsi profil), ma hned vsechno.
-- Pocita se ze zpravy Stav, do profilu se nic neuklada. Co se jednou ukazalo, do konce navstevy nezmizi.
--   Hud, HudLista      dlazdice dole a tlacitko Harbor
--   VRSTVY             cele vrstvy jinych modulu (denni ukoly, lov, pocasi): dokud neprijdou na radu, jsou vypnute
--   Controllers/Odemykani   mala oslava u noveho tlacitka
-- Okna se timhle nezamykaji: kdo k nim prijde ve svete (nastenka, clun, arena), otevre je i bez tlacitka.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Okna = require(script.Parent.Okna)
local Sceny = require(script.Parent.Sceny)

local Odemceni = {}

type Stav = {
	startHotov: boolean?,
	habitaty: { any },
	zahony: { any },
	tvorove: { { level: number } },
	arena: any,
	patro: number,
	zony: { number },
}
type Vec = {
	jmeno: string,
	kdy: (s: Stav) -> boolean,
	tise: boolean?, -- jen prestane prekazet, zadna oslava
	kdekoli: boolean?, -- i v pristavu a na navsteve
}

local ROZESTUP = 6 -- sekund mezi dvema novinkami
local KROK = 0.25
local BLIZKO = 45 -- studu: jiny hrac je tak blizko, ze ma smysl ho pozdravit

local hrac = Players.LocalPlayer

local function nejvyssi(s: Stav): number
	local level = 0
	for _, tvor in s.tvorove do
		level = math.max(level, tvor.level)
	end
	return level
end

local function nekdoBlizko(): boolean
	local ja = hrac.Character
	if not ja then
		return false
	end
	local kde = ja:GetPivot().Position
	for _, jiny in Players:GetPlayers() do
		local postava = if jiny ~= hrac then jiny.Character else nil
		if postava and (postava:GetPivot().Position - kde).Magnitude < BLIZKO then
			return true
		end
	end
	return false
end

local function vPristavu(): boolean
	return hrac:GetAttribute("VPristavu") == true
end

-- V tomhle poradi se veci objevuji. Kdyz jich splni podminku vic naraz, jdou po jedne.
local VECI: { Vec } = {
	{ jmeno = "Build", kdy = function(s) return s.startHotov ~= false end },
	{ jmeno = "Hrad", kdy = function(s) return #s.habitaty > 0 or #s.tvorove > 0 end },
	{ jmeno = "Farma", kdy = function(s) return Stavenist.maFarmu(s.zahony) end },
	{ jmeno = "Sbirka", kdy = function(s) return #s.tvorove > 0 end },
	{ jmeno = "Pocasi", kdy = function(s) return #s.tvorove > 0 end, tise = true },
	{ jmeno = "Obchod", kdy = function(s) return nejvyssi(s) >= 2 end },
	{ jmeno = "Ukoly", kdy = function(s) return nejvyssi(s) >= 3 end },
	{ jmeno = "Souboj", kdy = function(s) return s.arena ~= nil or nejvyssi(s) >= Druhy.LEVEL_KRIZENI end },
	{ jmeno = "Pristav", kdy = function(s) return s.patro > 0 or nejvyssi(s) >= Druhy.LEVEL_KRIZENI or vPristavu() end, kdekoli = true },
	{ jmeno = "Pozdravy", kdy = function(s) return s.patro > 0 or vPristavu() or nekdoBlizko() end, kdekoli = true },
	{ jmeno = "Passy", kdy = function(s) return s.patro > 0 end },
	{ jmeno = "Novinky", kdy = function(s) return s.patro > 0 end },
}

-- Vrstva v PlayerGui -> vec, se kterou se smi poprve ukazat
local VRSTVY: { [string]: string } = {
	DailyButton = "Ukoly",
	WhatsNewButton = "Novinky",
	EggHunt = "Pristav",
	CaptainArrives = "Pristav",
	WorldWeather = "Pocasi",
}

local stav: Stav? = nil
local ma: { [string]: boolean } = {}
local posluchaci: { (jmeno: string, slavit: boolean) -> () } = {}
local novacek = false -- hrac jeste nezvedl zadnemu mazlickovi uroven
local dalsi = 0 -- kdy smi prijit dalsi novinka

local function vrstva(gui: Instance)
	local vec = VRSTVY[gui.Name]
	if vec and gui:IsA("ScreenGui") then
		gui.Enabled = ma[vec] == true
	end
end

local function pustit(jmeno: string, slavit: boolean)
	if ma[jmeno] then
		return
	end
	ma[jmeno] = true
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	if plocha then
		for nazev, vec in VRSTVY do
			local gui = if vec == jmeno then plocha:FindFirstChild(nazev) else nil
			if gui then
				vrstva(gui)
			end
		end
	end
	for _, f in posluchaci do
		task.spawn(f, jmeno, slavit)
	end
end

local function vsechno()
	for _, vec in VECI do
		pustit(vec.jmeno, false)
	end
end

-- Ukazalo se uz tlacitko? Nez prijde prvni Stav, neni videt nic.
function Odemceni.ma(jmeno: string): boolean
	return ma[jmeno] == true
end

-- Rada nahore na dlazdici prave ukazuje: at je videt, i kdyby na ni jeste nebyla rada
function Odemceni.potrebuje(jmeno: string)
	if stav and not ma[jmeno] then
		pustit(jmeno, true)
	end
end

-- Prvni kroky: hrac si jeste neprosel cele kolecko vejce, vybeh, farma, krmeni. Konci
-- prvnim povysenim mazlicka (autor 24. 12.: ukazat zacatek a pak nechat hrace volne hrat). Potom sipky vedou
-- jen k ukolu, ktery si hrac sam vybere v seznamu (client/HudRada).
function Odemceni.prvniKroky(): boolean
	return novacek
end

-- f se zavola u kazde veci, ktera se od ted ukaze. slavit = false: hrac ji ma odedavna.
function Odemceni.poZmene(f: (jmeno: string, slavit: boolean) -> ())
	table.insert(posluchaci, f)
end

Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
	local prvni = stav == nil
	stav = novy
	-- Kdo uz hraje, nesmi o nic prijit. Tri mazlicci nebo druhy ostrov = zkusebni profil prepnuty za behu.
	local hraje = (prvni and #novy.tvorove > 0) or novy.patro > 1 or #novy.tvorove > 2 or Zony.ostrovu(novy.zony) > 1
	if prvni then
		novacek = true
	end
	if hraje then
		vsechno()
	end
	if novy.patro > 0 or nejvyssi(novy) >= 2 then
		novacek = false -- tlacitka se novemu hraci dal objevuji po jednom
	end
end)

task.spawn(function()
	local plocha = hrac:WaitForChild("PlayerGui")
	plocha.ChildAdded:Connect(vrstva)
	for _, gui in plocha:GetChildren() do
		vrstva(gui)
	end
end)

local od = 0
RunService.Heartbeat:Connect(function(dt: number)
	od += dt
	local s = stav
	if od < KROK or not s then
		return
	end
	od = 0
	if Sceny.beziFilm() then
		return -- film si vrstvy schoval sam a po sobe je vrati
	end
	local ted = os.clock()
	local volno = ted >= dalsi and Okna.volno()
	for _, vec in VECI do
		if ma[vec.jmeno] or not vec.kdy(s) then
			continue
		elseif vec.tise then
			pustit(vec.jmeno, false)
		elseif volno or (vec.kdekoli and ted >= dalsi and not Okna.jeOtevrene()) then
			dalsi = ted + ROZESTUP
			pustit(vec.jmeno, not (vec.jmeno == "Pristav" and vPristavu())) -- v pristavu je na miste Harbor tlacitko Home
			break
		end
	end
end)

return Odemceni
