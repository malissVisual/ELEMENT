--!strict
-- Uklid zon (zadani autora 19. 12.): zonu hrac koupi, uklidi kus po kusu a pak v ni stavi.
-- Kus neporadku uklidi kliknutim kdokoli, kdo u nej stoji: majitel i hrac na navsteve.
-- Pomocnik i majitel za nej dostanou zlato, takze se vyplati zvat hosty i jezdit pomahat.
-- O cene, vzdalenosti, odmene i stavu zony rozhoduje server.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Krajina = require(ReplicatedStorage.Shared.Krajina)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Uklid = {}

local MIN_MEZI_KUSY = 0.25 -- sekund mezi dvema uklizenymi kusy jednoho hrace
local REZERVA_DOSAHU = 4 -- postava se mezi kliknutim a zpravou muze kousek pohnout
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local posledni: { [Player]: number } = {}

local function napis(rodic: BasePart, text: string, velikost: UDim2, vyska: number, barva: Color3): BillboardGui
	local tabule = Instance.new("BillboardGui")
	tabule.Size = velikost
	tabule.StudsOffset = Vector3.new(0, vyska, 0)
	tabule.MaxDistance = 110
	tabule.Parent = rodic
	local popis = Instance.new("TextLabel")
	popis.Size = UDim2.fromScale(1, 1)
	popis.BackgroundTransparency = 1
	popis.FontFace = FONT
	popis.TextScaled = true
	popis.TextColor3 = barva
	popis.Text = text
	popis.Parent = tabule
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Parent = popis
	return tabule
end

-- Kratky napis nad mistem, kde se neco stalo. Vidi ho vsichni okolo.
local function oznamit(misto: Vector3, text: string)
	local kotva = Instance.new("Part")
	kotva.Name = "Reward"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.Position = misto + Vector3.new(0, 6, 0)
	napis(kotva, text, UDim2.fromScale(16, 2.2), 0, Color3.fromRGB(255, 221, 120))
	kotva.Parent = workspace
	Debris:AddItem(kotva, 1.8)
end

local function koupit(hrac: Player, zona: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(zona) ~= "number" or zona % 1 ~= 0 or zona < 1 or zona > #data.zony then
		return
	end
	local cena = Zony.cena(zona)
	if not cena or not Zony.lzeKoupit(data.zony, zona) or not Data.pridatZlato(hrac, -cena) then
		return
	end
	data.zony[zona] = Zony.PLNA
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function uklidit(kdo: Player, ostrov: Ostrovy.Ostrov, zona: number, kus: number, model: Model)
	local majitel = ostrov.vlastnik
	local data = Data.data(majitel)
	if not ostrov.platny or not data or not Data.data(kdo) then
		return
	end
	local ted = os.clock()
	local minule = posledni[kdo]
	if minule and ted - minule < MIN_MEZI_KUSY then
		return
	end
	local postava = kdo.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not clovek or clovek.Health <= 0 then
		return
	end
	local misto = model:GetPivot().Position
	if (postava:GetPivot().Position - misto).Magnitude > Config.ZONY.DOSAH + REZERVA_DOSAHU then
		return
	end
	local stav = data.zony[zona]
	if not stav or not Zony.lezi(stav, kus) then
		return
	end
	posledni[kdo] = ted
	local novy = Zony.bezKusu(stav, kus)
	data.zony[zona] = novy
	Data.zmeneno(majitel)
	local odmena = Config.ZONY.ODMENA
	Data.pridatZlato(kdo, odmena)
	if kdo ~= majitel then
		Data.pridatZlato(majitel, odmena)
	end
	if novy == 0 then
		Data.pridatGemy(majitel, Config.GEMY.ZA_ZONU) -- cela zona uklizena
	end
	oznamit(misto, if novy == 0 then Texty.ZONA_UKLIZENA
		elseif kdo ~= majitel then Texty.pomohl(kdo.DisplayName, odmena)
		else Texty.odmena(odmena))
	Tvorove.obnovit(majitel)
	if kdo ~= majitel then
		Tvorove.obnovit(kdo) -- at pomocnik hned vidi sve zlato ve stavu
	end
end

-- Neporadek a cedule na ostrove. Zona se prestavi jen tehdy, kdyz se jeji stav zmenil.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local slozka = ostrov.obsah:FindFirstChild("Zones")
	if not slozka then
		local nova = Instance.new("Folder")
		nova.Name = "Zones"
		nova.Parent = ostrov.obsah
		slozka = nova
	end
	assert(slozka)
	for zona, stav in data.zony do
		local jmeno = "Zone_" .. zona
		local minula = slozka:FindFirstChild(jmeno)
		if minula then
			if minula:GetAttribute("Stav") == stav then
				continue
			end
			minula:Destroy()
		end
		if stav == 0 then
			continue
		end
		local model = Instance.new("Folder")
		model.Name = jmeno
		model:SetAttribute("Stav", stav)
		for kus = 1, Zony.KUSU do
			if stav == -1 or Zony.lezi(stav, kus) then
				local vec = Krajina.neporadek(model, Zony.kus(ostrov.povrch, zona, kus), (zona + kus) % 6 + 1)
				vec.Name = "Junk_" .. kus
				local hlavni = vec.PrimaryPart
				if stav > 0 and hlavni then
					-- Neviditelny kvadr kolem kusu: na tenke prkno by se mysi ani prstem neslo trefit
					local zasah = Instance.new("Part")
					zasah.Name = "Hit"
					zasah.Anchored = true
					zasah.CanCollide = false
					zasah.CanTouch = false
					zasah.Transparency = 1
					zasah.Size = Vector3.new(8, 6, 8)
					zasah.CFrame = Zony.kus(ostrov.povrch, zona, kus) * CFrame.new(0, 3, 0)
					zasah.Parent = vec
					local klik = Instance.new("ClickDetector")
					klik.MaxActivationDistance = Config.ZONY.DOSAH
					klik.Parent = vec
					klik.MouseClick:Connect(function(kdo: Player)
						uklidit(kdo, ostrov, zona, kus, vec)
					end)
					napis(hlavni, Texty.ZNACKA_UKLIDU, UDim2.fromScale(3, 3), 5, Color3.new(1, 1, 1)).MaxDistance = 80
				end
			end
		end
		if stav == -1 then
			local kul = Krajina.cedule(model, Zony.stred(ostrov.povrch, zona))
			local cena = Zony.cena(zona) or 0
			napis(kul, Texty.zonaNaProdej(cena), UDim2.fromScale(15, 3.4), 5.2, Color3.new(1, 1, 1))
		end
		model.Parent = slozka
	end
	-- Zony, ktere profil uz nema (zkusebni profil s mene ostrovy)
	for _, prvek in slozka:GetChildren() do
		local cislo = tonumber(prvek.Name:match("^Zone_(%d+)$"))
		if cislo and cislo > #data.zony then
			prvek:Destroy()
		end
	end
end

-- Jen pro zkouseni ve Studiu (system Test): uklidi kus stejnou cestou jako kliknuti,
-- vcetne kontroly vzdalenosti. majitel = na cim ostrove kus lezi.
function Uklid.zkusebne(kdo: Player, majitel: Player, zona: number, kus: number): boolean
	local ostrov = Ostrovy.ostrovHrace(majitel)
	local slozka = ostrov and ostrov.obsah:FindFirstChild("Zones")
	local model = slozka and slozka:FindFirstChild("Zone_" .. zona)
	local vec = model and model:FindFirstChild("Junk_" .. kus)
	if not RunService:IsStudio() or not ostrov or not vec or not vec:IsA("Model") or not vec:FindFirstChildOfClass("ClickDetector") then
		return false
	end
	local data = Data.data(majitel)
	local pred = data and data.zony[zona]
	uklidit(kdo, ostrov, zona, kus, vec)
	return data ~= nil and data.zony[zona] ~= pred
end

function Uklid.start()
	Tvorove.pridatStavitele(postavit)
	Sit.zprava("Zona").OnServerEvent:Connect(koupit)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		posledni[hrac] = nil
	end)
	-- Kdo uz ma nactena data i ostrov, dostane neporadek hned
	for _, hrac in Players:GetPlayers() do
		if Data.data(hrac) then
			Tvorove.obnovit(hrac)
		end
	end
end

return Uklid
