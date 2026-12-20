--!strict
-- Hnizda s vejci na skalkach v mori (napad autora N7): co vidi hrac. Skalky stavi server
-- (Systems/Skalky) ve stavu "hnizdo je plne". Cekani na dalsi vejce ma ale kazdy hrac svoje, proto
-- si tenhle skript podle zpravy Stav u kazde nactene skalky sam prepise napis (odpocet), schova
-- vejce v hnizde, ktere uz vybral, a vypne vyzvu, kdyz by server vejce stejne nevydal.
-- O vydani vejce rozhoduje jen server.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pravidla = require(ReplicatedStorage.Shared.Skalky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Skalky = {}

type Stav = { skalky: { [string]: number }?, nese: string?, startHotov: boolean? }

local hrac = Players.LocalPlayer
local zbyva: { [string]: number } = {} -- sekund do noveho vejce podle zivlu v okamziku prijmu
local prijato = os.clock()
local nesu = false
local zacatek = false -- hrac jeste nema za sebou prvni vejce
local videt: { [Model]: boolean } = {} -- je vejce v hnizde skalky prave videt

local function zbyvaTed(zivel: string): number
	return math.max(0, (zbyva[zivel] or 0) - (os.clock() - prijato))
end

local function ukazatVejce(skalka: Model, ano: boolean)
	if videt[skalka] == ano then
		return
	end
	videt[skalka] = ano
	local vejce = skalka:FindFirstChild("Egg")
	if not vejce then
		return
	end
	for _, p in vejce:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if ano then 0 else 1
		end
	end
end

local function obnovit(skalka: Model)
	local zivel = skalka:GetAttribute("Zivel")
	local kotva = skalka:FindFirstChild("Nest")
	if typeof(zivel) ~= "string" or not kotva then
		return
	end
	local ceka = zbyvaTed(zivel)
	local plne = ceka <= 0
	local smi = plne and not nesu and not zacatek
	local vyzva = kotva:FindFirstChildOfClass("ProximityPrompt")
	if vyzva and vyzva.Enabled ~= smi then
		vyzva.Enabled = smi
	end
	local tabule = kotva:FindFirstChild("Label")
	local info = tabule and tabule:FindFirstChild("Info")
	if info and info:IsA("TextLabel") then
		local text = if not plne then Texty.skalkaCeka(Pravidla.cas(ceka))
			elseif zacatek then Texty.SKALKA_ZACATEK
			elseif nesu then Texty.SKALKA_NESES
			else Texty.SKALKA_HOTOVO
		if info.Text ~= text then
			info.Text = text
		end
	end
	ukazatVejce(skalka, plne)
end

local function obnovitVse()
	for _, skalka in CollectionService:GetTagged(Pravidla.STITEK) do
		if skalka:IsA("Model") and skalka:IsDescendantOf(workspace) then
			obnovit(skalka)
		end
	end
end

function Skalky.start()
	local dostal = false
	Sit.zprava("Stav").OnClientEvent:Connect(function(stav: Stav)
		dostal = true
		prijato = os.clock()
		zbyva = if typeof(stav.skalky) == "table" then stav.skalky else {}
		nesu = stav.nese ~= nil and stav.nese ~= ""
		zacatek = stav.startHotov == false
		obnovitVse()
	end)
	CollectionService:GetInstanceAddedSignal(Pravidla.STITEK):Connect(function(skalka: Instance)
		if skalka:IsA("Model") then
			-- Skalka se prave nacetla (streamovani): jeji dily maji vychozi pruhlednost
			videt[skalka] = nil
			task.defer(obnovit, skalka)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(Pravidla.STITEK):Connect(function(skalka: Instance)
		if skalka:IsA("Model") then
			videt[skalka] = nil
		end
	end)
	-- Kdyby prvni Stav prisel driv, nez se tenhle skript pripojil, vyzada si ho znovu
	task.delay(4, function()
		if not dostal and hrac.Parent then
			Sit.zprava("ChciStav"):FireServer()
		end
	end)
	-- Odpocet staci po sekundach, bezi jen pro nactene skalky
	while true do
		task.wait(1)
		obnovitVse()
	end
end

return Skalky
