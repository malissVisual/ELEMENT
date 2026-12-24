--!strict
-- Dalekohled na vyhlidce v pristavu (24. 12.: at maji i ostatni na co koukat, kdyz nekdo bezi).
-- Hrac se diva z mola na bezce na trati. Kdyz zrovna nikdo nebezi, prejizdi pohled po trati nebo po mori.
-- Klepnuti prepne na dalsiho bezce, krizek, pohyb, skok, smrt nebo 45 sekund pohled ukonci.
-- Kamera, FOV a HUD se vraci vzdy na jednom miste (skoncit), i po chybe. Jen u tohoto hrace.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Nabrezi = require(ReplicatedStorage.Shared.Nabrezi)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Okna = require(script.Parent.Parent.Okna)
local Sceny = require(script.Parent.Parent.Sceny)

local Dalekohled = {}

local hrac = Players.LocalPlayer
local v = Vector3.new
local TEXT = Texty.BLACKWAKE.spyglass
local OKO = Molo.STRED * (Nabrezi.VYHLIDKA + v(0, 11.5, 0)) -- nad strechou vyhlidky, na vsechny trate je volno
local TRVA = 45
local INK, KREM, CERVENA = Color3.fromRGB(28, 29, 53), Color3.fromRGB(255, 245, 215), Color3.fromRGB(232, 72, 72)

type Pohled = {
	od: number,
	gui: ScreenGui,
	napis: TextLabel,
	hud: { ScreenGui }, -- vrstvy, ktere dalekohled schoval
	posledni: CFrame,
	cil: Vector3,
	koho: Player?,
}
local pohled: Pohled? = nil

local function clovek(): Humanoid?
	local postava = hrac.Character
	local h = postava and postava:FindFirstChildOfClass("Humanoid")
	return if h and h.Health > 0 then h else nil
end

local function mistoBezce(p: Player): Vector3?
	local postava = p.Character
	return if p.Parent and p:GetAttribute("OnCourse") == true and postava then postava:GetPivot().Position else nil
end

local function dalsiBezec(po: Player?): Player?
	local bezci: { Player } = {}
	for _, p in Players:GetPlayers() do
		if p ~= hrac and mistoBezce(p) then table.insert(bezci, p) end
	end
	if #bezci == 0 then return nil end
	local i = if po then table.find(bezci, po) or 0 else 0
	return bezci[i % #bezci + 1]
end

local function skoncit(vratit: boolean)
	local p = pohled
	if not p then return end
	pohled = nil
	p.gui:Destroy()
	for _, vrstva in p.hud do vrstva.Enabled = true end
	if vratit then Sceny.vratitKameru() end
end

-- Kulaty vyrez: pruhledny kruh s tak silnym obtahem, ze zakryje zbytek obrazovky
local function maska(): (ScreenGui, TextLabel)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Spyglass"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 39
	local plocha = Instance.new("TextButton")
	plocha.Name = "Next"
	plocha.BackgroundTransparency = 1
	plocha.Size = UDim2.fromScale(1, 1)
	plocha.Text = ""
	plocha.AutoButtonColor = false
	plocha.Parent = gui
	local kruh = Instance.new("Frame")
	kruh.Name = "Lens"
	kruh.AnchorPoint = Vector2.new(0.5, 0.5)
	kruh.Position = UDim2.fromScale(0.5, 0.5)
	kruh.Size = UDim2.fromScale(0.94, 0.94)
	kruh.SizeConstraint = Enum.SizeConstraint.RelativeYY
	kruh.BackgroundTransparency = 1
	kruh.Parent = gui
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0.5, 0)
	roh.Parent = kruh
	local obtah = Instance.new("UIStroke")
	obtah.Color, obtah.Thickness = INK, 2400
	obtah.Parent = kruh
	local napis = Instance.new("TextLabel")
	napis.Name = "Who"
	napis.AnchorPoint = Vector2.new(0.5, 1)
	napis.Position = UDim2.fromScale(0.5, 0.95)
	napis.Size = UDim2.new(0.7, 0, 0, 34)
	napis.BackgroundTransparency = 1
	napis.FontFace = Sceny.FONT
	napis.TextColor3 = KREM
	napis.TextScaled = true
	napis.ZIndex = 3
	napis.Text = ""
	napis.Parent = gui
	local obrys = Instance.new("UIStroke")
	obrys.Color, obrys.Thickness = INK, 3
	obrys.Parent = napis
	local krizek = Instance.new("TextButton")
	krizek.Name = "Close"
	krizek.AnchorPoint = Vector2.new(1, 0)
	krizek.Position = UDim2.new(1, -20, 0, 64)
	krizek.Size = UDim2.fromOffset(56, 56)
	krizek.BackgroundColor3 = CERVENA
	krizek.FontFace = Sceny.FONT
	krizek.TextColor3 = KREM
	krizek.TextSize = 30
	krizek.ZIndex = 4
	krizek.Text = Texty.BLACKWAKE.close
	krizek.Parent = gui
	local rohKrizku = Instance.new("UICorner")
	rohKrizku.CornerRadius = UDim.new(0, 14)
	rohKrizku.Parent = krizek
	local okrajKrizku = Instance.new("UIStroke")
	okrajKrizku.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	okrajKrizku.Color, okrajKrizku.Thickness = INK, 4
	okrajKrizku.Parent = krizek
	plocha.Activated:Connect(function()
		local p = pohled
		if p then p.koho = dalsiBezec(p.koho) end
	end)
	krizek.Activated:Connect(function() skoncit(true) end)
	return gui, napis
end

local function zacit()
	local kamera, h = workspace.CurrentCamera, clovek()
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	if pohled or not kamera or not h or not plocha or h.Sit or hrac:GetAttribute("OnCourse") == true then return end
	if kamera.CameraType ~= Enum.CameraType.Custom or Okna.jeOtevrene() then return end
	local gui, napis = maska()
	gui.Parent = plocha
	local skryt: { ScreenGui } = {}
	for _, jmeno in { "Hud", "EggHunt", "BlackwakeHUD" } do
		local vrstva = plocha:FindFirstChild(jmeno)
		if vrstva and vrstva:IsA("ScreenGui") and vrstva.Enabled then
			vrstva.Enabled = false
			table.insert(skryt, vrstva)
		end
	end
	kamera.CameraType = Enum.CameraType.Scriptable
	pohled = { od = os.clock(), gui = gui, napis = napis, hud = skryt, posledni = kamera.CFrame, cil = v(120, 4, 0), koho = dalsiBezec(nil) }
end

local function snimek(p: Pohled, dt: number)
	local kamera, h = workspace.CurrentCamera, clovek()
	local t = os.clock() - p.od
	-- Kameru si mezitim vzala jina scena: nebrat ji zpatky
	if not kamera or kamera.CameraType ~= Enum.CameraType.Scriptable or (t > 0.1 and (kamera.CFrame.Position - p.posledni.Position).Magnitude > 0.5) then
		if kamera then kamera.FieldOfView = 70 end
		skoncit(false)
		return
	end
	if t > TRVA or not h or hrac:GetAttribute("VPristavu") ~= true or h.Jump or (t > 0.4 and h.MoveDirection.Magnitude > 0.1) then
		skoncit(true)
		return
	end
	local koho = p.koho
	local misto = if koho then mistoBezce(koho) else nil
	if not misto then
		koho = dalsiBezec(nil)
		p.koho = koho
		misto = if koho then mistoBezce(koho) else nil
	end
	local sirka = 13 -- kolik studu kolem cile je videt
	if koho and misto then
		p.napis.Text = TEXT.watching(koho.DisplayName)
	else
		-- Nikdo nebezi: pomalu projet trat tam a zpatky
		local c = Course.find(Lov.state(workspace:GetServerTimeNow()).next) or Course.COURSES[1]
		local w = 1 + (#c.pads - 1) * (0.5 - 0.5 * math.cos(t * 0.22))
		misto = c.pads[math.floor(w)].top:Lerp(c.pads[math.ceil(w)].top, w % 1)
		sirka = 24
		p.napis.Text = TEXT.empty
	end
	p.cil = p.cil:Lerp((misto :: Vector3) + v(0, 1.5, 0), 1 - math.exp(-5 * dt))
	local smer = p.cil - OKO
	local uhel = math.clamp(math.deg(2 * math.atan(sirka / math.max(smer.Magnitude, 1))), 8, 50)
	-- Dalekohled v ruce se trochu houpe
	p.posledni = CFrame.lookAt(OKO, p.cil) * CFrame.Angles(0.0016 * math.sin(t * 1.7), 0.002 * math.sin(t * 1.1), 0)
	kamera.CFrame = p.posledni
	kamera.FieldOfView += (uhel - kamera.FieldOfView) * (1 - math.exp(-6 * dt))
end

function Dalekohled.start()
	local vyzdoba = workspace:WaitForChild("Harbor"):WaitForChild("Decor")
	local tubus = vyzdoba:WaitForChild("Spyglass"):WaitForChild("Tube")
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "LookOut"
	vyzva.ActionText, vyzva.ObjectText = TEXT.action, TEXT.object
	vyzva.HoldDuration = 0
	vyzva.MaxActivationDistance = 9
	vyzva.RequiresLineOfSight = false
	vyzva.Parent = tubus
	vyzva.Triggered:Connect(zacit)
	hrac.CharacterRemoving:Connect(function() skoncit(true) end)
	RunService:BindToRenderStep("HarborSpyglass", Enum.RenderPriority.Camera.Value + 7, function(dt)
		local p = pohled
		if vyzva.Enabled ~= (p == nil) then vyzva.Enabled = p == nil end
		if not p then return end
		local ok, chyba = pcall(snimek, p, dt)
		if not ok then
			warn("[Dalekohled]", chyba)
			skoncit(true)
		end
	end)
end

return Dalekohled
