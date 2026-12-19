--!strict
-- Zvuky hlavnich cinnosti. Jen na klientovi: poslouchame stav ze serveru a porovnavame ho s minulym.
-- Zvuky jsou z knihovny Roblox (Pro Sound Effects) a stare zvuky Roblox.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sit = require(ReplicatedStorage.Shared.Sit)

local hrac = Players.LocalPlayer

type Popis = { zvuk: string, hlasitost: number, rychlost: number }

local ZVUKY: { [string]: Popis } = {
	klik = { zvuk = "rbxassetid://12221976", hlasitost = 0.35, rychlost = 1 },
	zlato = { zvuk = "rbxassetid://9113849492", hlasitost = 0.5, rychlost = 1.15 },
	lihnuti = { zvuk = "rbxassetid://9116394545", hlasitost = 0.7, rychlost = 1 },
	level = { zvuk = "rbxassetid://9116394876", hlasitost = 0.6, rychlost = 1.3 },
	stavba = { zvuk = "rbxassetid://9120914507", hlasitost = 0.5, rychlost = 0.8 },
	sklizen = { zvuk = "rbxassetid://9120914507", hlasitost = 0.4, rychlost = 1.5 },
	vyhra = { zvuk = "rbxassetid://9114898840", hlasitost = 0.6, rychlost = 1 },
	prohra = { zvuk = "rbxassetid://9120914507", hlasitost = 0.5, rychlost = 0.5 },
}

type Stav = {
	habitaty: { { uroven: number, zlato: number } },
	zony: { number }?,
	lihenStoji: boolean?,
	zahonu: number?,
	tvorove: { { id: number, druh: string, level: number, xp: number } },
	nasbirano: number,
	jidlo: number,
}

local Zvuky = {}

local prehravace: { [string]: AudioPlayer } = {}

function Zvuky.hrat(jmeno: string)
	local prehravac = prehravace[jmeno]
	if prehravac then
		prehravac.TimePosition = 0
		prehravac:Play()
	end
end

-- Soucet urovni habitatu: stoupne po stavbe noveho habitatu i po vylepseni
local function urovni(habitaty: { { uroven: number, zlato: number } }): number
	local n = 0
	for _, h in habitaty do
		n += h.uroven
	end
	return n
end

-- Zlato, ktere ceka v pokladnach habitatu
local function pokladny(stav: Stav): number
	local n = stav.nasbirano
	for _, h in stav.habitaty do
		n += h.zlato
	end
	return n
end

-- Soucet stavu zon: po uklizeni kusu klesne, po koupi zony stoupne
local function soucet(seznam: { number }?): number
	local n = 0
	for _, polozka in seznam or {} do
		n += polozka
	end
	return n
end

function Zvuky.start()
	local gui = hrac:WaitForChild("PlayerGui")
	local slozka = Instance.new("Folder")
	slozka.Name = "Sounds"
	slozka.Parent = gui
	local vystup = Instance.new("AudioDeviceOutput")
	vystup.Parent = slozka
	for jmeno, popis in ZVUKY do
		local prehravac = Instance.new("AudioPlayer")
		prehravac.Name = jmeno
		prehravac.Asset = popis.zvuk
		prehravac.Volume = popis.hlasitost
		prehravac.PlaybackSpeed = popis.rychlost
		prehravac.Parent = slozka
		local drat = Instance.new("Wire")
		drat.SourceInstance = prehravac
		drat.TargetInstance = vystup
		drat.Parent = prehravac
		prehravace[jmeno] = prehravac
	end

	-- Klik na kazde tlacitko v rozhrani hry
	local function pripojit(prvek: Instance)
		if prvek:IsA("GuiButton") then
			prvek.Activated:Connect(function()
				Zvuky.hrat("klik")
			end)
		end
	end
	for _, jmeno in { "Hud", "Harbor", "Sails", "IslandBuilder" } do
		task.spawn(function()
			local okno = gui:WaitForChild(jmeno, 30)
			if okno then
				for _, prvek in okno:GetDescendants() do
					pripojit(prvek)
				end
				okno.DescendantAdded:Connect(pripojit)
			end
		end)
	end

	-- Zmeny stavu: nejvyraznejsi udalost vyhrava, at nehraje vic zvuku pres sebe
	local minuly: Stav? = nil
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		local stary = minuly
		minuly = novy
		if not stary then
			return
		end
		local levely: { [number]: number } = {}
		for _, tvor in stary.tvorove do
			levely[tvor.id] = tvor.level
		end
		local povyseni = false
		for _, tvor in novy.tvorove do
			local predtim = levely[tvor.id]
			if predtim and tvor.level > predtim then
				povyseni = true
			end
		end
		if #novy.tvorove > #stary.tvorove then
			Zvuky.hrat("lihnuti")
		elseif povyseni then
			Zvuky.hrat("level")
		elseif urovni(novy.habitaty) > urovni(stary.habitaty)
			or (novy.zahonu or 0) > (stary.zahonu or 0)
			or (novy.lihenStoji == true and stary.lihenStoji == false)
		then
			Zvuky.hrat("stavba")
		elseif soucet(novy.zony) < soucet(stary.zony) then
			Zvuky.hrat("sklizen") -- uklizeny kus neporadku (i kdyz ho uklidil host)
		elseif novy.jidlo > stary.jidlo then
			Zvuky.hrat("sklizen")
		elseif pokladny(stary) >= 1 and pokladny(novy) <= pokladny(stary) - 1 then
			Zvuky.hrat("zlato")
		end
	end)

	Sit.zprava("Souboj").OnClientEvent:Connect(function(zprava: { konec: string? })
		if zprava.konec == "vyhra" then
			Zvuky.hrat("vyhra")
		elseif zprava.konec == "prohra" then
			Zvuky.hrat("prohra")
		end
	end)
end

return Zvuky
