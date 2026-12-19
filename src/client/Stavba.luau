--!strict
-- Kamera sleduje avatara. Pri stavbe se diva na vybrany ostrov a tlacitka
-- promita primo na mista v 3D svete. Klient odesila jen poradova cisla.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Config = require(ReplicatedStorage.Shared.Config)
local Krajina = require(ReplicatedStorage.Shared.Krajina)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)

local Stavba = {}
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local ink = rgb(29, 42, 59)
local list = rgb(30, 144, 103)
local zlata = rgb(255, 201, 88)
local bila = rgb(255, 252, 240)
local modra = rgb(41, 106, 170)
local pole: {number} = {}
local vybrany = 1
local zdroj: number? = nil
local nahled: Model? = nil
local gui: ScreenGui
local hud: ScreenGui
local menu: Frame
local meritkoMenu: UIScale
local rada: TextLabel
local nakup: TextButton
local karty: {TextButton} = {}
local body: {TextButton} = {}
local lihnuti = false
local lihen = 1 -- ze ktere lihne se prave vybira domov
local mamTvora = false
local zony: {number} = {}
local tlacitkaZon: {TextButton} = {}
local lihenStoji = true -- dokud server neposlal stav, nic k postaveni nenabizime
local zahonu = Plodiny.POCET_POLI
local tlLihen: TextButton
local tlZahon: TextButton
local volnaKamera = false -- kameru prave ovlada hrac (vychozi kamera Robloxu)
local prvniPohled = false
local PRVNI_ODDALENI = 38
local NEJVETSI_ODDALENI = 130

local function domov(): CFrame?
	local index = hrac:GetAttribute("Ostrov")
	if typeof(index) ~= "number" then return nil end
	return Rozlozeni.stredOstrova(index) * CFrame.new(0, Config.OSTROV.VYSKA_TRAVY, 0)
end

local function tlacitko(rodic: Instance, napis: string, barva: Color3): TextButton
	local t = Instance.new("TextButton")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	t.Text = napis
	t.TextSize = 18
	t.TextColor3 = bila
	t.BackgroundColor3 = barva
	t.BorderSizePixel = 0
	t.Parent = rodic
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, 12)
	roh.Parent = t
	local obrys = Instance.new("UIStroke")
	obrys.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	obrys.Color = bila
	obrys.Thickness = 2
	obrys.Transparency = 0.25
	obrys.Parent = t
	return t
end

local function uklidit()
	if nahled then
		nahled:Destroy()
		nahled = nil
	end
end

local function indexBodu(i: number): number
	return (vybrany - 1) * Pozemky.POCET + i
end

local function indexZony(i: number): number
	return (vybrany - 1) * Zony.NA_OSTROV + i
end

-- Stav zony. Dokud server zony neposlal, bereme je jako uklizene.
local function stavZony(zona: number): number
	return zony[zona] or 0
end

local function obnovit()
	if not gui.Enabled then return end
	local zaklad = domov()
	if not zaklad then return end
	local pocet = #pole / Pozemky.POCET
	local zamceno = vybrany > pocet
	local ostrov = Config.OSTROVY[vybrany]
	local zlato = hrac:GetAttribute("Zlato") or 0
	if not zamceno then
		uklidit()
	elseif not nahled then
		local model = Krajina.ostrov(zaklad, vybrany, true)
		model.Parent = workspace
		nahled = model
	end
	for i, t in karty do
		local info = Config.OSTROVY[i]
		local pocetDomu = 0
		for j = (i - 1) * Pozemky.POCET + 1, i * Pozemky.POCET do
			if pole[j] and pole[j] >= 0 then pocetDomu += 1 end
		end
		local detail = if i > pocet then Texty.ZAMCENY_OSTROV else Texty.pozice(pocetDomu, Pozemky.POCET)
		t.Text = info.jmeno .. "\n" .. detail
		t.BackgroundColor3 = if i == vybrany then zlata elseif i <= pocet then list else ink
		t.TextColor3 = if i == vybrany then ink else bila
	end
	nakup.Visible = zamceno
	local lzeKoupit = vybrany == pocet + 1 and mamTvora and zlato >= ostrov.cena
	nakup.BackgroundColor3 = if lzeKoupit then list else ink
	nakup.Active = lzeKoupit
	nakup.Text = if vybrany > pocet + 1 then Texty.nejdriv(Config.OSTROVY[vybrany - 1].jmeno)
		elseif not mamTvora then Texty.ZADNY_TVOR else Texty.odemknout(ostrov.cena, zlato)
	-- Budovy na Farmlandu: lihen a dalsi zahon farmy (stavi se az po uklidu prvni zony)
	local prvniUklizena = stavZony(1) == 0
	local cenaZahonu = Config.BUDOVY.ZAHONY[zahonu + 1]
	tlLihen.Visible = vybrany == 1 and not lihenStoji
	tlLihen.Text = if prvniUklizena then Texty.STAVET_LIHEN else Texty.BUDOVA_PO_UKLIDU
	tlLihen.Active = prvniUklizena
	tlLihen.BackgroundColor3 = if prvniUklizena then zlata else ink
	tlLihen.TextColor3 = if prvniUklizena then ink else bila
	tlZahon.Visible = vybrany == 1 and cenaZahonu ~= nil
	if cenaZahonu then
		local lze = prvniUklizena and zlato >= cenaZahonu
		tlZahon.Text = if prvniUklizena then Texty.stavetZahon(cenaZahonu) else Texty.BUDOVA_PO_UKLIDU
		tlZahon.Active = lze
		tlZahon.BackgroundColor3 = if lze then zlata else ink
		tlZahon.TextColor3 = if lze then ink else bila
	end
	-- Zony vybraneho ostrova: na prodej, k uklizeni, nebo hotove
	local volnychMist, neuklizeno, naProdej = 0, false, false
	for i, t in tlacitkaZon do
		local zona = indexZony(i)
		local stav = stavZony(zona)
		t.Visible = not zamceno and stav ~= 0
		if zamceno or stav == 0 then continue end
		if stav == -1 then
			naProdej = true
			local cena = Zony.cena(zona) or 0
			local lze = Zony.lzeKoupit(zony, zona)
			t.Text = if lze then Texty.koupitZonu(cena, zlato) else Texty.ZONA_NEJDRIV
			t.Active = lze and zlato >= cena
			t.BackgroundColor3 = if t.Active then list else ink
			t.BackgroundTransparency = 0.12
		else
			neuklizeno = true
			t.Text = Texty.uklidZonu(Zony.zbyva(stav))
			t.Active = false
			t.BackgroundColor3 = ink
			t.BackgroundTransparency = 0.4
		end
	end
	for i = 1, Pozemky.POCET do
		local id = indexBodu(i)
		if pole[id] == -1 and stavZony(Zony.zona(id)) == 0 then volnychMist += 1 end
	end
	rada.Text = if zamceno then Texty.ZAMCENO elseif zdroj then Texty.PRESUN
		elseif volnychMist == 0 and neuklizeno then Texty.STAVBA_UKLID
		elseif volnychMist == 0 and naProdej then Texty.STAVBA_KOUPIT
		elseif lihnuti then Texty.UMISTENI else Texty.STAVBA
	for i, t in body do
		local id = indexBodu(i)
		local hodnota = pole[id]
		local stavi = not zamceno and (stavZony(Zony.zona(id)) == 0 or (hodnota ~= nil and hodnota >= 0))
		t.Visible = stavi
		if not stavi then continue end
		local prazdny = hodnota == -1
		local cil = hodnota == 0 and (lihnuti or zdroj ~= nil)
		t.Text = if zdroj == id then "✓" elseif prazdny then "+" elseif cil then Texty.ZDE
			elseif hodnota == 0 then Texty.VYBEH else ""
		t.BackgroundColor3 = if zdroj == id then zlata elseif prazdny then list elseif cil then modra else ink
		t.BackgroundTransparency = if hodnota > 0 and zdroj ~= id then 0.92 elseif prazdny then 0.28 else 0.16
		t.TextColor3 = if zdroj == id then ink else bila
	end
end

local function zavrit()
	uklidit()
	zdroj = nil
	lihnuti = false
	gui.Enabled = false
	hud.Enabled = true
	ContextActionService:UnbindAction("IslandBuild")
end

function Stavba.otevrit(vejce: boolean, ktera: number?)
	local stred = domov()
	if not stred or #pole == 0 then return end
	lihnuti = vejce
	lihen = ktera or 1
	zdroj = nil
	local volny = table.find(pole, 0)
	vybrany = 1
	if vejce and volny then
		vybrany = Pozemky.ostrov(volny)
	elseif hrac.Character then
		local misto = hrac.Character:GetPivot().Position
		local nejbliz = math.huge
		for i = 1, #pole / Pozemky.POCET do
			local vzdalenost = (Pozemky.stred(stred, i).Position - misto).Magnitude
			if vzdalenost < nejbliz then
				vybrany = i
				nejbliz = vzdalenost
			end
		end
	end
	hud.Enabled = false
	gui.Enabled = true
	ContextActionService:BindActionAtPriority("IslandBuild", function(_, stav, vstup)
		if stav == Enum.UserInputState.Begin and (vstup.KeyCode == Enum.KeyCode.Q or vstup.KeyCode == Enum.KeyCode.ButtonB) then
			zavrit()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
	obnovit()
end

-- vejce a vejce2: je v prvni a ve druhe lihni vejce?
-- stoji a zahony: ma hrac postavenou lihen a kolik zahonu farmy (nil = stary server, vsechno stoji)
function Stavba.stav(pozemky: {number}, vejce: boolean, tvor: boolean, vejce2: boolean?, noveZony: {number}?, stoji: boolean?, zahony: number?)
	pole = pozemky
	zony = noveZony or {}
	lihenStoji = stoji ~= false
	zahonu = zahony or Plodiny.POCET_POLI
	mamTvora = tvor
	local ceka = if lihen == 2 then vejce2 == true else vejce
	if gui.Enabled and lihnuti and not ceka then
		zavrit()
	else
		obnovit()
	end
end

local function klik(i: number)
	local id = indexBodu(i)
	local hodnota = pole[id]
	if hodnota == nil then return end
	local z = zdroj
	if z then
		if id ~= z and hodnota <= 0 and stavZony(Zony.zona(id)) == 0 then
			Sit.zprava("Presunout"):FireServer(z, id)
		end
		zdroj = nil
	elseif hodnota == -1 then
		Sit.zprava("Postavit"):FireServer(id)
	elseif lihnuti then
		if hodnota == 0 then Sit.zprava("Vylihnout"):FireServer(id, lihen) end
	else
		zdroj = id
	end
	obnovit()
end

-- Hraju prave spolecnou melodii na mole? (stav kola je v atributech modelu Harbor)
local function hrajuPisen(): boolean
	local pristav = workspace:FindFirstChild("Harbor")
	if not pristav or pristav:GetAttribute("Faze") == "" then
		return false
	end
	return pristav:GetAttribute("Vedouci") == hrac.UserId or pristav:GetAttribute("Druhy") == hrac.UserId
end

local function kamera()
	local cam = workspace.CurrentCamera
	local zaklad = domov()
	if not cam or not zaklad then return end
	local okno = cam.ViewportSize
	local pomer = math.max(0.1, okno.X / math.max(okno.Y, 1))
	local cil: Vector3
	local odkud: Vector3
	if gui.Enabled then
		hrac:Move(Vector3.zero, false)
		local stred = Pozemky.stred(zaklad, vybrany)
		local vyska = math.max(116, 94 / pomer)
		cil = (stred * CFrame.new(0, 0, 2)).Position
		odkud = cil + zaklad:VectorToWorldSpace(Vector3.new(0, vyska, -0.42 * vyska))
	elseif hrac:GetAttribute("VPristavu") == true and hrajuPisen() then
		-- Pri spolecne melodii kamera drzi vsechny desky i spoluhrace
		cil = Molo.STRED:PointToWorldSpace(Molo.STRED_DESEK + Vector3.new(0, 0, 9))
		odkud = cil + Vector3.new(0, 54, -37)
	else
		-- Prani autora (19. 12.): pri chuzi je kamera volna. Otaceni a priblizeni ridi hrac
		-- vychozim ovladanim Robloxu (mys, dotyk, ovladac). Pevny pohled zustava jen pri stavbe a melodii.
		local postava = hrac.Character
		if not volnaKamera then
			volnaKamera = true
			local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = 70
			if clovek then
				cam.CameraSubject = clovek
			end
		end
		local koren = postava and postava:FindFirstChild("HumanoidRootPart")
		if not prvniPohled and koren and koren:IsA("BasePart") then
			-- Jednou na zacatku se podivame od brehu na vlastni ostrov a oddalime, at je videt.
			-- Pak si smer i priblizeni urcuje hrac sam.
			prvniPohled = true
			local dovnitr = zaklad:VectorToWorldSpace(Vector3.new(0, 0, 1))
			cam.CFrame = CFrame.lookAt(koren.Position - dovnitr * 30 + Vector3.new(0, 22, 0), koren.Position)
			hrac.CameraMinZoomDistance = PRVNI_ODDALENI
			task.delay(0.3, function()
				hrac.CameraMinZoomDistance = 0.5
			end)
		end
		return
	end
	volnaKamera = false
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 54
	cam.CFrame = CFrame.lookAt(odkud, cil)
	cam.Focus = CFrame.new(cil)
	if not gui.Enabled then return end
	local meritko = math.clamp(math.min((okno.X - 20) / 610, okno.Y / 480), 0.1, 1)
	meritkoMenu.Scale = meritko
	for _, budova in { { t = tlLihen, misto = zaklad, pul = 6.2 }, { t = tlZahon, misto = zaklad * CFrame.new(Plodiny.misto(math.min(zahonu + 1, Plodiny.POCET_POLI))), pul = 4.4 } } do
		local t = budova.t
		if not t.Visible then continue end
		local bod = cam:WorldToViewportPoint(budova.misto.Position)
		local okraj = cam:WorldToViewportPoint((budova.misto * CFrame.new(budova.pul, 0, 0)).Position)
		local sirka = math.max(96, math.abs(okraj.X - bod.X) * 2)
		t.Position = UDim2.fromOffset(bod.X, bod.Y)
		t.Size = UDim2.fromOffset(sirka, sirka * 0.6)
		t.TextSize = math.clamp(sirka * 0.16, 12, 19)
	end
	for i, t in tlacitkaZon do
		if not t.Visible then continue end
		local misto = Zony.stred(zaklad, indexZony(i))
		local bod = cam:WorldToViewportPoint(misto.Position)
		local okraj = cam:WorldToViewportPoint((misto * CFrame.new(34, 0, 0)).Position)
		local dolu = cam:WorldToViewportPoint((misto * CFrame.new(0, 0, 5.5)).Position)
		local sirka = math.abs(okraj.X - bod.X) * 2
		local vyska = math.max(26, math.abs(dolu.Y - bod.Y) * 2)
		t.Position = UDim2.fromOffset(bod.X, bod.Y)
		t.Size = UDim2.fromOffset(sirka, vyska)
		t.TextSize = math.clamp(vyska * 0.42, 11, 24)
	end
	for i, t in body do
		if not t.Visible then continue end
		local misto = Pozemky.poloha(zaklad, indexBodu(i))
		local bod = cam:WorldToViewportPoint(misto.Position)
		local okraj = cam:WorldToViewportPoint((misto * CFrame.new(6.7, 0, 0)).Position)
		local sirka = math.abs(okraj.X - bod.X) * 2
		t.Position = UDim2.fromOffset(bod.X, bod.Y)
		t.Size = UDim2.fromOffset(sirka, sirka * 0.83)
		t.TextSize = if t.Text == "+" then math.clamp(sirka * 0.58, 18, 46) else math.clamp(sirka * 0.24, 9, 21)
	end
end

function Stavba.start(hlavni: ScreenGui)
	hud = hlavni
	gui = Instance.new("ScreenGui")
	gui.Name = "IslandBuilder"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = false
	gui.Parent = hrac:WaitForChild("PlayerGui")
	for i = 1, Pozemky.POCET do
		local t = tlacitko(gui, "+", list)
		t.Name = "Plot_" .. i
		t.Activated:Connect(function() klik(i) end)
		body[i] = t
	end
	for i = 1, Zony.NA_OSTROV do
		local t = tlacitko(gui, "", list)
		t.Name = "Zone_" .. i
		t.AutoButtonColor = false
		t.Activated:Connect(function()
			if t.Active and stavZony(indexZony(i)) == -1 then
				Sit.zprava("Zona"):FireServer(indexZony(i))
			end
		end)
		tlacitkaZon[i] = t
	end
	tlLihen = tlacitko(gui, "", zlata)
	tlLihen.Name = "Hatchery"
	tlLihen.Visible = false
	tlLihen.Activated:Connect(function()
		if tlLihen.Active then Sit.zprava("Budova"):FireServer("lihen") end
	end)
	tlZahon = tlacitko(gui, "", zlata)
	tlZahon.Name = "FarmPlot"
	tlZahon.Visible = false
	tlZahon.Activated:Connect(function()
		if tlZahon.Active then Sit.zprava("Budova"):FireServer("zahon") end
	end)
	hrac.CameraMaxZoomDistance = NEJVETSI_ODDALENI
	menu = Instance.new("Frame")
	menu.Size = UDim2.fromOffset(610, 98)
	menu.AnchorPoint = Vector2.new(0.5, 1)
	menu.Position = UDim2.new(0.5, 0, 1, -12)
	menu.BackgroundColor3 = ink
	menu.Parent = gui
	meritkoMenu = Instance.new("UIScale", menu)
	Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 18)
	rada = Instance.new("TextLabel")
	rada.Size = UDim2.new(1, -16, 0, 30)
	rada.Position = UDim2.fromOffset(8, 3)
	rada.BackgroundTransparency = 1
	rada.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	rada.TextSize = 17
	rada.TextColor3 = bila
	rada.Parent = menu
	for i, info in Config.OSTROVY do
		local t = tlacitko(menu, info.jmeno, list)
		local sirka = 480 / #Config.OSTROVY
		t.Size = UDim2.fromOffset(sirka - 12, 50)
		t.Position = UDim2.fromOffset(6 + sirka * (i - 0.5), 60)
		t.Activated:Connect(function()
			uklidit()
			vybrany = i
			obnovit()
		end)
		karty[i] = t
	end
	local konec = tlacitko(menu, Texty.ZPET, modra)
	konec.Size = UDim2.fromOffset(106, 50)
	konec.Position = UDim2.fromOffset(544, 60)
	konec.Activated:Connect(zavrit)
	nakup = tlacitko(menu, "", list)
	nakup.Size = UDim2.fromOffset(330, 48)
	nakup.Position = UDim2.fromOffset(305, -40)
	nakup.Activated:Connect(function()
		if nakup.Active then Sit.zprava("Odemknout"):FireServer(vybrany) end
	end)
	hrac:GetAttributeChangedSignal("Zlato"):Connect(obnovit)
	hrac.CharacterRemoving:Connect(function()
		if gui.Enabled then zavrit() end
	end)
	RunService:BindToRenderStep("IslandCamera", Enum.RenderPriority.Camera.Value + 1, kamera)
end

return Stavba
