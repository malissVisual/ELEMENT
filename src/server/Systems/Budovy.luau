--!strict
-- Budovy (zadani autora 19. 12.): po uklidu prvni zony si hrac postavi lihen a zahony farmy.
-- Stavi se v rezimu Build. Lihen je zdarma (bez ni nejde koupit prvni vejce), zahony stoji zlato.
-- O cene a poradi rozhoduje server. Stary profil ma vsechno postavene (viz Data.opravit).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Budovy = {}

local PISEK = Color3.fromRGB(226, 205, 150)

local function postavit(hrac: Player, co: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or not Zony.uklizena(data.zony, 1) then
		return -- stavi se az po uklidu prvni zony
	end
	if co == "lihen" then
		if data.lihenStoji or not Data.pridatZlato(hrac, -Config.BUDOVY.LIHEN) then
			return
		end
		data.lihenStoji = true
	elseif co == "zahon" then
		local cena = Config.BUDOVY.ZAHONY[data.zahonu + 1]
		if not cena or data.zahonu >= Plodiny.POCET_POLI then
			return
		end
		-- Hrac bez mazlicka a bez vejce si musi nechat zlato na prvni vejce.
		-- Neplati pro toho, kdo ma prvni vejce zdarma jeste pred sebou nebo v naruci.
		if #data.tvorove == 0 and not data.lihen and not data.lihen2 and data.startHotov and data.nese == "" and data.zlato - cena < Druhy.MIN_CENA then
			return
		end
		if not Data.pridatZlato(hrac, -cena) then
			return
		end
		data.zahonu += 1
	else
		return
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Misto, kde budova bude stat: svetla deska s napisem. Je videt az po uklidu prvni zony.
local function staveniste(rodic: Instance, misto: CFrame, strana: number, text: string)
	local deska = Studs.dil(rodic, "Site", misto * CFrame.new(0, 0.1, 0), Vector3.new(strana, 0.2, strana), PISEK)
	deska.Transparency = 0.35
	deska.CanCollide = false
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(12, 2.6)
	tabule.StudsOffset = Vector3.new(0, 4, 0)
	tabule.MaxDistance = 110
	tabule.Parent = deska
	local popis = Instance.new("TextLabel")
	popis.Size = UDim2.fromScale(1, 1)
	popis.BackgroundTransparency = 1
	popis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	popis.TextScaled = true
	popis.TextColor3 = Color3.new(1, 1, 1)
	popis.Text = text
	popis.Parent = tabule
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Parent = popis
end

local function staveniste_ostrova(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local minula = ostrov.obsah:FindFirstChild("Sites")
	if minula then
		minula:Destroy()
	end
	if not Zony.uklizena(data.zony, 1) then
		return
	end
	local slozka = Instance.new("Folder")
	slozka.Name = "Sites"
	if not data.lihenStoji then
		staveniste(slozka, ostrov.povrch, Hrad.PUDORYS, Texty.STAVENISTE_LIHNE)
	end
	if data.zahonu < Plodiny.POCET_POLI then
		staveniste(slozka, ostrov.povrch * CFrame.new(Plodiny.misto(data.zahonu + 1)), 8, Texty.STAVENISTE_ZAHONU)
	end
	slozka.Parent = ostrov.obsah
end

function Budovy.start()
	assert(#Config.BUDOVY.ZAHONY == Plodiny.POCET_POLI, "Config.BUDOVY.ZAHONY musi mit cenu pro kazdy zahon")
	Tvorove.pridatStavitele(staveniste_ostrova)
	Sit.zprava("Budova").OnServerEvent:Connect(postavit)
end

return Budovy
