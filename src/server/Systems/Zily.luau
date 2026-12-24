--!strict
-- Krystalove zily v jeskyni Crystal Mine (zadani autora 24. 12.): majitel je kope krumpacem, uder - pauza - uder
-- (Systems/Kopani). Kolik daji a kdy dorostou, urcuje Shared.Dul, modely jsou v Shared.Jeskyne.
-- Casy dorusteni jsou v profilu (data.zily), takze je odchod ze hry nezrychli. Rozdelana zila (udery) se nepamatuje.
-- Zlata zila da trikrat tolik. Po vytezeni obcas vyleti krystalovy netopyr: kdo ho chytne, ma krystaly navic.
--
-- Model "Cave" v obsahu ostrova (jen s otevrenym dolem): stitek CrystalCave, atribut Majitel (UserId), pivot = Hora.ram.
--   Vein_1 az Vein_6   stitek CrystalVein, atributy Majitel, Poradi, Stav ("plna" | "vzacna" | "prazdna"),
--                      Kroku a Krok (udery, cte Controllers/Znacky), Doroste (cas serveru, jen u prazdne),
--                      Nova (prave dorostla: klient ji necha vyrust)
--   CrystalBat         neviditelny dil, kde netopyr prave je, stitek CrystalBat, atribut Majitel
--   Altar              oltar treninku (Systems/Trenink)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hora = require(ReplicatedStorage.Shared.Hora)
local Jeskyne = require(ReplicatedStorage.Shared.Jeskyne)
local Pravidla = require(ReplicatedStorage.Shared.Dul)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Kopani = require(script.Parent.Kopani)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Zily = {}
local JMENO = "Cave"
local OBNOVA = 2 -- sekund mezi kontrolami, jestli neco nedorostlo
local DOSAH = 8 -- studu od zily
local REZERVA = 5 -- postava se mezi stisknutim a zpravou pohne
local nahoda = Random.new()

-- Kolik uderu uz ma ktera zila. Kdo odejde ze hry, zmizi i odtud.
local udery: { [Player]: { [number]: number } } = {}

local function stavZily(data: Data.DataHrace, i: number, ted: number): string
	local cas = data.zily[i]
	return if cas > ted then "prazdna" elseif Pravidla.jeVzacna(i, cas) then "vzacna" else "plna"
end

local function pridatKrystaly(hrac: Player, data: Data.DataHrace, kolik: number)
	data.krystaly += kolik
	Data.zmeneno(hrac)
	Tvorove.poslatStav(hrac)
end

local function chytit(hrac: Player, dil: BasePart)
	local data = Data.data(hrac)
	local postava = hrac.Character
	if not data or not postava or not dil.Parent then
		return
	end
	if (postava:GetPivot().Position - dil.Position).Magnitude > Pravidla.NETOPYR.dosah + REZERVA then
		return
	end
	local misto = dil.Position
	dil:Destroy()
	pridatKrystaly(hrac, data, Pravidla.NETOPYR.krystalu)
	Sit.zprava("Zily"):FireAllClients({ akce = "chycen", majitel = hrac.UserId, misto = misto, kolik = Pravidla.NETOPYR.krystalu })
end

-- Netopyr preletuje mezi hrady. Kdyz ho hrac nechytne, po poslednim skoku zmizi.
local function vypustit(hrac: Player, jeskyne: Instance, povrch: CFrame)
	if jeskyne:FindFirstChild("CrystalBat") then
		return
	end
	local kde = nahoda:NextInteger(1, Jeskyne.HRAD)
	local dil = Instance.new("Part")
	dil.Name = "CrystalBat"
	dil.Anchored, dil.CanCollide, dil.CanQuery, dil.CanTouch = true, false, false, false
	dil.Transparency = 1
	dil.Size = Vector3.one
	dil.CFrame = CFrame.new(Jeskyne.hrad(povrch, kde))
	dil:SetAttribute("Majitel", hrac.UserId)
	dil:AddTag("CrystalBat")
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "CatchBat"
	vyzva.ActionText = Texty.JESKYNE.chytit
	vyzva.ObjectText = Texty.JESKYNE.netopyr
	vyzva.HoldDuration = 0
	vyzva.MaxActivationDistance = Pravidla.NETOPYR.dosah
	vyzva.RequiresLineOfSight = false
	vyzva:SetAttribute("Majitel", hrac.UserId)
	vyzva:AddTag("OwnerPrompt") -- hostovi se vyzva schova (Controllers/Naradi)
	vyzva.Triggered:Connect(function(kdo: Player)
		if kdo == hrac then
			chytit(hrac, dil)
		end
	end)
	vyzva.Parent = dil
	dil.Parent = jeskyne
	Sit.zprava("Zily"):FireAllClients({ akce = "netopyr", majitel = hrac.UserId, misto = dil.Position })
	task.spawn(function()
		for _ = 1, Pravidla.NETOPYR.skoku do
			task.wait(Pravidla.NETOPYR.ceka)
			if not dil.Parent then
				return -- chyceny, nebo zmizel s ostrovem
			end
			kde = (kde - 1 + nahoda:NextInteger(1, Jeskyne.HRAD - 1)) % Jeskyne.HRAD + 1
			dil.CFrame = CFrame.new(Jeskyne.hrad(povrch, kde))
		end
		task.wait(Pravidla.NETOPYR.ceka)
		if dil.Parent then
			Sit.zprava("Zily"):FireAllClients({ akce = "utekl", majitel = hrac.UserId, misto = dil.Position })
			dil:Destroy()
		end
	end)
end

local srovnat: (hrac: Player, data: Data.DataHrace, jeskyne: Instance, povrch: CFrame, i: number) -> ()

local function uder(hrac: Player, jeskyne: Instance, povrch: CFrame, i: number)
	local data = Data.data(hrac)
	local model = jeskyne:FindFirstChild("Vein_" .. i)
	local ted = os.time()
	if not data or not model or not jeskyne.Parent or not Pravidla.otevreno(data.zony) or data.zily[i] > ted then
		return
	end
	local moje = udery[hrac] or {}
	udery[hrac] = moje
	local krok = (moje[i] or 0) + 1
	local stav = stavZily(data, i, ted)
	local vzacna = stav == "vzacna"
	local misto = Jeskyne.pata(povrch, i) + Vector3.new(0, 2, 0)
	if krok < Pravidla.zila(i).uderu then
		moje[i] = krok
		model:SetAttribute("Krok", krok)
		for k = krok * 2 - 1, krok * 2 do
			local kus = model:FindFirstChild("Shard_" .. k)
			if kus then
				kus:Destroy()
			end
		end
		Sit.zprava("Zily"):FireAllClients({ akce = "uder", majitel = hrac.UserId, misto = misto, poradi = i, vzacna = vzacna })
		return
	end
	moje[i] = nil
	local kolik = Pravidla.krystalu(i, data.zily[i])
	data.zily[i] = ted + Pravidla.zila(i).doroste
	pridatKrystaly(hrac, data, kolik)
	srovnat(hrac, data, jeskyne, povrch, i)
	Sit.zprava("Zily"):FireAllClients({ akce = "vytezeno", majitel = hrac.UserId, misto = misto, poradi = i, vzacna = vzacna, kolik = kolik })
	if nahoda:NextNumber() < Pravidla.NETOPYR.sance then
		task.delay(1.2, function()
			if jeskyne.Parent and Data.data(hrac) == data then
				vypustit(hrac, jeskyne, povrch)
			end
		end)
	end
end

-- Postavi zilu v tom stavu, v jakem ma byt. Kdyz se nic nezmenilo, necha ji byt.
function srovnat(hrac: Player, data: Data.DataHrace, jeskyne: Instance, povrch: CFrame, i: number)
	local ted = os.time()
	local stav = stavZily(data, i, ted)
	local stara = jeskyne:FindFirstChild("Vein_" .. i)
	if stara and stara:GetAttribute("Stav") == stav then
		return
	end
	local dorostla = stara ~= nil and stav ~= "prazdna"
	if stara then
		stara:Destroy()
	end
	local krok = 0
	local moje = udery[hrac]
	if moje and moje[i] then
		if stav == "prazdna" then
			moje[i] = nil
		else
			krok = moje[i]
		end
	end
	local slozka = Instance.new("Folder") -- model se do sveta da az cely, at ho klient nedostane po kusech
	local model = Jeskyne.zila(slozka, povrch, i, stav, krok)
	model:SetAttribute("Majitel", hrac.UserId)
	model:SetAttribute("Poradi", i)
	model:SetAttribute("Stav", stav)
	if stav == "prazdna" then
		model:SetAttribute("Doroste", data.zily[i])
	else
		model:SetAttribute("Kroku", Pravidla.zila(i).uderu)
		model:SetAttribute("Krok", krok)
		if dorostla then
			model:SetAttribute("Nova", true)
		end
		local pata = Jeskyne.pata(povrch, i)
		local zasah = Instance.new("Part")
		zasah.Name = "Hit"
		zasah.Anchored, zasah.CanCollide, zasah.CanQuery, zasah.CanTouch = true, false, false, false
		zasah.Transparency = 1
		zasah.Size = Vector3.one * 2
		zasah.CFrame = CFrame.new(pata + Vector3.new(0, 2, 0))
		zasah:SetAttribute("Nastroj", "krumpac")
		zasah:AddTag(Prekazky.STITEK)
		local vyzva = Kopani.vyzva(zasah, {
			akce = Texty.PRACE.krumpac,
			predmet = if stav == "vzacna" then Texty.JESKYNE.zlataZila else Texty.JESKYNE.zila,
			dosah = DOSAH,
			stred = pata,
			nastroj = function(): string
				return "krumpac"
			end,
			smi = function(kdo: Player): boolean
				return kdo == hrac
			end,
			uder = function(kdo: Player)
				uder(kdo, jeskyne, povrch, i)
			end,
		})
		vyzva:SetAttribute("Majitel", hrac.UserId)
		vyzva:AddTag("OwnerPrompt") -- hostovi se vyzva schova (Controllers/Naradi)
		zasah.Parent = model
	end
	model:AddTag("CrystalVein")
	model.Parent = jeskyne
	slozka:Destroy()
end

-- Vola se po kazde zmene ostrova. Jeskyne se postavi, jakmile hrac koupi parcelu pred ni.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local hrac = ostrov.vlastnik
	local jeskyne = ostrov.obsah:FindFirstChild(JMENO)
	if not Pravidla.otevreno(data.zony) then
		if jeskyne then
			jeskyne:Destroy()
		end
		return
	end
	if jeskyne then
		for i in Pravidla.ZILY do
			srovnat(hrac, data, jeskyne, ostrov.povrch, i)
		end
		return
	end
	local nova = Instance.new("Model")
	nova.Name = JMENO
	nova.WorldPivot = Hora.ram(ostrov.povrch)
	nova:SetAttribute("Majitel", hrac.UserId)
	nova:AddTag("CrystalCave")
	Jeskyne.oltar(nova, ostrov.povrch, Texty.TRENINK.jmeno)
	for i in Pravidla.ZILY do
		srovnat(hrac, data, nova, ostrov.povrch, i)
	end
	nova.Parent = ostrov.obsah
end

-- Jen Studio (zkusebni nabidka): 60 krystalu, otevreny dul, vsechny zily plne (prvni zlata) a netopyr
function Zily.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local postava = hrac.Character
	if not RunService:IsStudio() or not data or not ostrov or not postava then
		return
	end
	for zona = 1, Pravidla.ZONA do
		if not Zony.koupena(data.zony, zona) then
			data.zony[zona] = 0
		end
	end
	data.krystaly += 60
	udery[hrac] = nil
	local stara = ostrov.obsah:FindFirstChild(JMENO)
	if stara then
		stara:Destroy() -- rozkopane zily se postavi znovu cele
	end
	data.zily = Pravidla.nacistZily(nil, 0)
	local cas = os.time() - 60
	while not Pravidla.jeVzacna(1, cas) do
		cas -= 1
	end
	data.zily[1] = cas
	Data.zmeneno(hrac)
	Presun.na(postava, Hora.predVchodem(ostrov.povrch))
	Tvorove.obnovit(hrac)
	task.delay(4, function()
		local jeskyne = ostrov.obsah:FindFirstChild(JMENO)
		if jeskyne and Data.data(hrac) == data then
			vypustit(hrac, jeskyne, ostrov.povrch)
		end
	end)
end

function Zily.start()
	Tvorove.pridatStavitele(postavit)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		udery[hrac] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(OBNOVA)
			for _, hrac in Players:GetPlayers() do
				local data = Data.data(hrac)
				local ostrov = Ostrovy.ostrovHrace(hrac)
				local jeskyne = if ostrov and ostrov.platny then ostrov.obsah:FindFirstChild(JMENO) else nil
				if data and ostrov and jeskyne then
					for i in Pravidla.ZILY do
						srovnat(hrac, data, jeskyne, ostrov.povrch, i)
					end
				end
			end
		end
	end)
end

return Zily
