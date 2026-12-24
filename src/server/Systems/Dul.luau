--!strict
-- Crystal Mine v jeskyni na konci Farmlandu (prototyp, pravidla a cisla v Shared.Dul, vzhled v Shared.Hora).
-- Hora stoji na kazdem ostrove porad (Ostrovy/Svet). Tady se do ni postavi to, co patri hraci: zavora ve vchodu,
-- dokud nema parcelu Dul.ZONA, potom tezebni bouda s vozikem. Vozik vybira jen majitel, cas a odmenu pocita server.
-- Model "Mine" ma atributy Majitel, Otevreno, Davek a Dalsi (cas serveru, kdy bude dalsi davka, 0 = vozik je plny).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hora = require(ReplicatedStorage.Shared.Hora)
local Pravidla = require(ReplicatedStorage.Shared.Dul)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Dul = {}
local nahoda = Random.new()
local JMENO, STITEK = "Mine", "CrystalMine"
local DOSAH = 12 -- studu od voziku
local OBNOVA = 3 -- sekund mezi kontrolami, jestli neni hotova dalsi davka

-- Ukaze stav voziku: ruda, vyzva a cas dalsi davky
local function ukazatStav(model: Instance, od: number)
	local ted = os.time()
	local davek = Pravidla.hotovo(od, ted)
	local zbyva = Pravidla.zbyva(od, ted)
	model:SetAttribute("Davek", davek)
	model:SetAttribute("Dalsi", if zbyva > 0 then ted + zbyva else 0)
	local stroj = model:FindFirstChild("Works")
	if not stroj then
		return
	end
	for i = 1, Pravidla.ZASOBA do
		local ruda = stroj:FindFirstChild("Ore_" .. i)
		if ruda and ruda:IsA("BasePart") then
			ruda.Transparency = if i <= davek then 0 else 1
		end
	end
	local kotva = model:FindFirstChild("Cart")
	local vyzva = if kotva then kotva:FindFirstChildOfClass("ProximityPrompt") else nil
	if vyzva then
		vyzva.Enabled = davek > 0
	end
end

local function vybrat(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local postava = hrac.Character
	if not data or not data.dul or not ostrov or not postava or not Pravidla.otevreno(data.zony) then
		return
	end
	local vozik = Hora.ram(ostrov.povrch) * Hora.VOZIK
	if (postava:GetPivot().Position - vozik.Position).Magnitude > DOSAH + 6 then
		return
	end
	local ted = os.time()
	local davek = Pravidla.hotovo(data.dul, ted)
	if davek <= 0 then
		return
	end
	local zlato = davek * Pravidla.davka(Tvorove.prijemZaMinutu(data))
	local gemy = 0
	for _ = 1, davek do
		if nahoda:NextNumber() < Pravidla.SANCE_GEMU then
			gemy += 1
		end
	end
	data.dul = Pravidla.poVybrani(data.dul, ted)
	Data.pridatZlato(hrac, zlato)
	if gemy > 0 then
		Data.pridatGemy(hrac, gemy)
	end
	Data.zmeneno(hrac)
	Sit.zprava("Dul"):FireAllClients({ akce = "vybrano", majitel = hrac.UserId, misto = vozik, davek = davek, zlato = zlato, gemy = gemy })
	Tvorove.obnovit(hrac)
end

-- Vola se po kazde zmene ostrova. Model se stavi znovu jen pri otevreni dolu (nebo kdyz zkusebni profil parcelu nema).
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local hrac = ostrov.vlastnik
	local otevreno = Pravidla.otevreno(data.zony)
	if not otevreno then
		data.dul = nil
	elseif not data.dul then
		-- Prave koupena parcela: ve voziku uz ceka prvni davka na uvitanou
		data.dul = os.time() - Pravidla.PERIODA
		Data.zmeneno(hrac)
	end
	local stary = ostrov.obsah:FindFirstChild(JMENO)
	local bylZavreny = stary ~= nil and stary:GetAttribute("Otevreno") == false
	if stary and stary:GetAttribute("Otevreno") == otevreno then
		if data.dul then
			ukazatStav(stary, data.dul)
		end
		return
	end
	if stary then
		stary:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = JMENO
	model.WorldPivot = Hora.ram(ostrov.povrch)
	model:SetAttribute("Majitel", hrac.UserId)
	model:SetAttribute("Otevreno", otevreno)
	model:AddTag(STITEK)
	if not otevreno then
		Hora.zavora(model, ostrov.povrch, Texty.DUL.zavreno)
	else
		Hora.stroj(model, ostrov.povrch, Pravidla.ZASOBA)
		local kotva = Instance.new("Part")
		kotva.Name = "Cart"
		kotva.Anchored, kotva.CanCollide, kotva.CanQuery, kotva.CanTouch = true, false, false, false
		kotva.Transparency = 1
		kotva.Size = Vector3.one
		kotva.CFrame = Hora.ram(ostrov.povrch) * Hora.VOZIK * CFrame.new(0, 1.6, 0)
		local vyzva = Instance.new("ProximityPrompt")
		vyzva.ActionText = Texty.DUL.vybrat
		vyzva.ObjectText = Texty.DUL.jmeno
		vyzva.HoldDuration = 0.3
		vyzva.MaxActivationDistance = DOSAH
		vyzva.RequiresLineOfSight = false
		vyzva:SetAttribute("Majitel", hrac.UserId)
		vyzva:AddTag("OwnerPrompt") -- hostovi se vyzva schova (Controllers/Naradi)
		vyzva.Triggered:Connect(function(kdo: Player)
			if kdo == hrac then
				vybrat(hrac)
			end
		end)
		vyzva.Parent = kotva
		kotva.Parent = model
		if data.dul then
			ukazatStav(model, data.dul)
		end
	end
	model.Parent = ostrov.obsah
	if bylZavreny and otevreno then
		-- Klienti rozhodi prkna a kameny ze zavory, ktera tu prave stala
		Sit.zprava("Dul"):FireAllClients({ akce = "otevreno", majitel = hrac.UserId, misto = ostrov.povrch })
	end
end

-- Jen Studio (zkusebni nabidka): presune hrace pred horu. Zavreny dul za chvili otevre, otevrenemu naplni vozik.
function Dul.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local postava = hrac.Character
	if not RunService:IsStudio() or not data or not ostrov or not postava then
		return
	end
	Presun.na(postava, Hora.predVchodem(ostrov.povrch))
	if Pravidla.otevreno(data.zony) then
		data.dul = os.time() - Pravidla.PERIODA * Pravidla.ZASOBA
		Data.zmeneno(hrac)
		Tvorove.obnovit(hrac)
		return
	end
	task.delay(2.5, function()
		if Data.data(hrac) ~= data then
			return
		end
		for zona = 1, Pravidla.ZONA do
			if not Zony.koupena(data.zony, zona) then
				data.zony[zona] = 0
			end
		end
		Data.zmeneno(hrac)
		Tvorove.obnovit(hrac)
	end)
end

function Dul.start()
	Tvorove.pridatStavitele(postavit)
	task.spawn(function()
		while true do
			task.wait(OBNOVA)
			for _, hrac in Players:GetPlayers() do
				local data = Data.data(hrac)
				local ostrov = Ostrovy.ostrovHrace(hrac)
				local model = if ostrov and ostrov.platny then ostrov.obsah:FindFirstChild(JMENO) else nil
				if data and data.dul and model and model:GetAttribute("Otevreno") then
					ukazatStav(model, data.dul)
				end
			end
		end
	end)
end

return Dul
