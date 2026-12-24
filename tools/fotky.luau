-- Fotoscény pro galerii a vydani. Spousti se v Play na klientovi (execute_luau) s nazvem sceny:
--   require(RS.Shared.Fotky).scena("parta"). Stavi jen mistni kopie skutecnych modelu ze hry do workspace.Fotky,
--   schova HUD a jmenovky a vrati navrh kamery. "konec" vse vrati.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local hrac = Players.LocalPlayer
local Pets = require(RS.Shared.StudsPets)
local Vajicko = require(RS.Shared.Vajicko)
local Druhy = require(RS.Shared.Druhy)
local Pohyb = require(hrac.PlayerScripts:FindFirstChild("PohybMazlicka", true))

local function uklid()
	local stare = workspace:FindFirstChild("Fotky")
	if stare then stare:Destroy() end
end
local function hud(ma)
	for _, g in hrac.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			if not ma and g.Enabled then g:SetAttribute("Foto", true) g.Enabled = false
			elseif ma and g:GetAttribute("Foto") then g.Enabled = true g:SetAttribute("Foto", nil) end
		end
	end
	for _, b in workspace:GetDescendants() do
		if b:IsA("BillboardGui") or b:IsA("ProximityPrompt") then
			if not ma and b.Enabled then b:SetAttribute("Foto", true) b.Enabled = false
			elseif ma and b:GetAttribute("Foto") then b.Enabled = true b:SetAttribute("Foto", nil) end
		end
	end
end
local slozka
local drzet: RBXScriptConnection? = nil
local function kde(x, y, z, smer) -- smer ve stupnich, 0 = celem k +X
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(-90 + smer), 0)
end
local function pet(druh, faze, krok, cf, poza)
	local m = Pets.create(druh, cf, krok, faze)
	m.Parent = slozka
	Pohyb.poza(Pohyb.figurka(m), cf, poza)
	for _, d in m:GetChildren() do if d:IsA("BasePart") and d.Size.Y > 0.15 then d.CastShadow = true end end
	return m
end
local function kostka(misto, velikost, barva, neon)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.Size, p.Color = true, false, velikost, barva
	p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
	p.CFrame = misto
	p.Parent = slozka
	return p
end
local nahoda = Random.new(7)
-- Zmrazeny vybuch kosticek: smer a rozptyl jako u skutecneho uderu
local function kostky(stred, barvy, pocet, od, dosah, velikost, neon)
	for i = 1, pocet do
		local s = nahoda:NextNumber(velikost * 0.5, velikost)
		local v = nahoda:NextUnitVector()
		kostka(CFrame.new(stred + Vector3.new(v.X, math.abs(v.Y) * 0.9, v.Z) * nahoda:NextNumber(od, dosah)) * CFrame.Angles(nahoda:NextNumber(0, 6), nahoda:NextNumber(0, 6), 0),
			Vector3.one * s, barvy[i % #barvy + 1], neon)
	end
end
local function svetlo(misto, barva, jas, dosah)
	local p = kostka(CFrame.new(misto), Vector3.one * 0.1, barva)
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = barva, jas, dosah, true
	l.Parent = p
end
local H = Color3.fromHex
local OHEN = { H("FFD23E"), H("FF8A1E"), H("FF4B1E"), H("FFF3B0") }
local KONFETY = { H("FFD23E"), H("FF5E8A"), H("49C6FF"), H("6EE36B"), H("B47BFF") }
local PRACH = { H("F4E3B2"), H("E8D08A"), H("FFFFFF") }

local S = { pet = pet, kde = kde, kostka = kostka, kostky = kostky, svetlo = svetlo, H = H,
	OHEN = OHEN, KONFETY = KONFETY, PRACH = PRACH, SCENY = {} }
local SCENY = S.SCENY

-- Ohnisko a rozostrene pozadi. Kameru samotnou nastavi screen_capture.
function S.kamera(a: Vector3, b: Vector3, fov: number, ostre: number?): string
	local kam = workspace.CurrentCamera
	local dof = game.Lighting:FindFirstChild("FotoDof") or Instance.new("DepthOfFieldEffect")
	dof.Name = "FotoDof"
	dof.FocusDistance = (a - b).Magnitude
	dof.InFocusRadius = ostre or 9
	dof.FarIntensity = 0.28
	dof.NearIntensity = 0.1
	dof.Parent = game.Lighting
	if drzet then drzet:Disconnect() end
	-- Rizeni hry si jmenovky a ohnisko vraci samo, proto je drzime kazdy snimek
	drzet = game:GetService("RunService").RenderStepped:Connect(function()
		kam.FieldOfView = fov
		for _, b2 in S.jmenovky do b2.Enabled = false end
	end)
	return string.format("[%.1f, %.1f, %.1f]  [%.1f, %.1f, %.1f]", a.X, a.Y, a.Z, b.X, b.Y, b.Z)
end
function S.zacit()
	uklid()
	slozka = Instance.new("Folder")
	slozka.Name = "Fotky"
	slozka.Parent = workspace
	hud(false)
	S.jmenovky = {}
	for _, b in workspace:GetDescendants() do
		if b:IsA("BillboardGui") then table.insert(S.jmenovky, b) end
	end
end
function S.konec()
	uklid()
	if drzet then drzet:Disconnect() drzet = nil end
	workspace.CurrentCamera.FieldOfView = 70
	local dof = game.Lighting:FindFirstChild("FotoDof")
	if dof then dof:Destroy() end
	hud(true)
end
function S.scena(jmeno: string): string
	S.zacit()
	return S.kamera(SCENY[jmeno]())
end

-- Parta bezi od veze na hrace
function SCENY.parta()
	local y = 2
	pet("ohnivy", 3, 0.3, kde(355, y + 2.3, 0.6, 3) * CFrame.Angles(0.14, 0, 0.05), { hlava = Vector3.new(9, 0, 5), pusa = 1, kridla = 38, krok = 0.9, ocas = 14 })
	pet("vodni", 2, 0.25, kde(357.4, y + 0.5, -5.6, 12), { hlava = Vector3.new(4, -6, -11), oci = "stesti", pusa = 0.85, kridla = 26, krok = 2.2 })
	pet("zemni", 3, 0.27, kde(357, y, 6.8, -12), { hlava = Vector3.new(5, 6, 8), pusa = 0.8, krok = 0.4 })
	pet("vzdusny", 2, 0.24, kde(353, y + 7.2, -4.8, 8) * CFrame.Angles(0.15, 0, -0.2), { hlava = Vector3.new(-6, 0, 8), oci = "stesti", pusa = 0.7, kridla = 44 })
	pet("blesk", 1, 0.23, kde(361, y + 1, 3, -4) * CFrame.Angles(0.1, 0, 0), { hlava = Vector3.new(8, 4, 13), oci = "stesti", pusa = 1, kridla = 40, krok = 1.4 })
	pet("para", 1, 0.23, kde(362, y, -1.9, 8), { hlava = Vector3.new(6, 0, -13), pusa = 0.75, krok = 2.8, ocas = -20 })
	pet("led", 3, 0.25, kde(350, y, 9, -20), { hlava = Vector3.new(14, 0, -5), pusa = 1, kridla = 34 })
	pet("priroda", 2, 0.25, kde(352, y + 0.5, -9.4, 16), { hlava = Vector3.new(4, 8, 10), pusa = 0.7, krok = 1 })
	pet("lava", 2, 0.22, kde(350, y + 7.4, 5.6, -8) * CFrame.Angles(0.15, 0, 0.2), { hlava = Vector3.new(6, 0, -8), pusa = 1, tlapkaL = 0.8, tlapkaP = 0.9 })
	kostky(Vector3.new(354, y, 0), PRACH, 34, 2, 6, 0.55)
	return Vector3.new(377, 3.6, -0.7), Vector3.new(356, 6.4, -0.1), 45, 12
end
-- Cindrake plive ohen na krale
function SCENY.souboj()
	local c = Vector3.new(379, 2.3, 21)
	local ja = CFrame.lookAt(c + Vector3.new(-2, 1.3, -5.2), c + Vector3.new(-2, 1.3, 6))
	local kral = CFrame.lookAt(c + Vector3.new(0.5, 0.1, 5.6), c + Vector3.new(0.5, 0.1, -6))
	pet("ohnivy", 3, 0.24, ja * CFrame.Angles(0.1, -0.5, 0), { hlava = Vector3.new(3, -14, 4), pusa = 1, kridla = 42, tlapkaL = 0.7, tlapkaP = 0.5, telo = 8, ocas = 20 })
	pet("lava", 3, 0.36, kral * CFrame.Angles(0.12, 0.62, 0.06), { hlava = Vector3.new(4, 16, 6), pusa = 0.9, oci = "mrk", kridla = -4, telo = 6 })
	local od, kam = c + Vector3.new(-3, 3.7, -3.2), c + Vector3.new(-1.6, 3.2, 2)
	local n = Random.new(3)
	for i = 0, 10 do
		local u = i / 10
		local r = 0.25 + 0.6 * u
		kostka(CFrame.new(od:Lerp(kam, u) + n:NextUnitVector() * 0.25 * u) * CFrame.Angles(i, i * 2, i), Vector3.one * r, OHEN[(i % 3) + 1], true)
		kostka(CFrame.new(od:Lerp(kam, u) + n:NextUnitVector() * (0.4 + r)) * CFrame.Angles(i * 3, i, 0), Vector3.one * r * 0.4, OHEN[4 - (i % 2)], true)
	end
	kostky(kam, OHEN, 24, 0.8, 2.6, 0.4, true)
	kostky(c + Vector3.new(-2, 0, -4.6), PRACH, 14, 1.4, 3, 0.4)
	return Vector3.new(364.6, 4.4, 20.4), Vector3.new(379, 5.5, 21.4), 48, 10
end
-- Vejce na vezi prave prasklo, za nim more
function SCENY.lihnuti()
	local h = Vector3.new(326.3, 26.2, 0)
	for _, d in workspace.Ostrovy.Ostrov_1.Obsah.Lihen:GetChildren() do
		if d.Name:find("Vejce_1") then d.Parent = nil end
	end
	pet("blesk", 1, 0.27, kde(h.X, h.Y + 1, h.Z, 6) * CFrame.Angles(0.05, 0, 0.06), { hlava = Vector3.new(8, 0, 9), oci = "stesti", pusa = 1, kridla = 48, tlapkaL = 1, tlapkaP = 0.9, telo = 10 })
	local skorapka = { H("E8B93C"), H("F0D9A0"), H("7A4FD0") }
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		kostka(CFrame.new(h + Vector3.new(math.cos(a) * 1.7, 0.2 + (i % 3) * 0.2, math.sin(a) * 1.7)) * CFrame.Angles(0, -a, 0.25), Vector3.new(0.35, 0.8 + (i % 3) * 0.35, 0.66), skorapka[i % 3 + 1])
	end
	kostky(h + Vector3.new(0, 1.8, 0), skorapka, 16, 2.6, 5, 0.6)
	kostky(h + Vector3.new(0, 2.6, 0), KONFETY, 50, 3.2, 8, 0.32)
	return h + Vector3.new(14, 5.4, -3.5), h + Vector3.new(0, 2.6, 0), 42, 6
end
-- Zephyrl kopl panaka v Dojo (Dojo musi stat: Zkouska "dojo")
function SCENY.dojo()
	local panak = workspace.Ostrovy.Ostrov_1.Obsah.TrainingDojo.Dummy
	if not panak:GetAttribute("P") then panak:SetAttribute("P", panak:GetPivot()) end
	local n = Vector3.new(373.7, 2.7, 42)
	panak:PivotTo(CFrame.new(n) * CFrame.Angles(0.42, 0, 0) * CFrame.new(-n) * panak:GetAttribute("P"))
	pet("vzdusny", 3, 0.21, CFrame.lookAt(n + Vector3.new(-1.6, 1.4, -3), n + Vector3.new(-4.4, 1.4, 1)) * CFrame.Angles(0.16, 0, -0.1), { hlava = Vector3.new(4, 0, 6), pusa = 1, kridla = 46, tlapkaL = 1, tlapkaP = 0.6, ocas = 10 })
	pet("vodni", 1, 0.17, CFrame.lookAt(n + Vector3.new(-2, -0.1, 5), n + Vector3.new(-9, -0.1, 2)), { hlava = Vector3.new(8, 0, 12), oci = "stesti", pusa = 1, tlapkaP = 1, tlapkaL = 0.8, telo = 10 })
	kostky(n + Vector3.new(-1.4, 1.9, -0.6), { H("FFFFFF"), H("FFB02E"), H("49B4FF") }, 26, 0.8, 2.6, 0.32)
	return Vector3.new(360.4, 5, 41), n + Vector3.new(0, 1.9, 0), 36, 8
end
-- Farma s obrimi dynemi a hladovou partou (hezky v duhovem pocasi: Zkouska "pocasi" "rainbow")
function SCENY.farma()
	local U, P = require(RS.Shared.Uroda), require(RS.Shared.Plodiny)
	local misto = CFrame.new(357, 2, 0.5) * CFrame.Angles(0, math.rad(-90), 0)
	kostka(misto * CFrame.new(0, 0.2, 0.6), Vector3.new(8, 0.4, 9), H("8A5A36"))
	U.radky(slozka, misto, 2)
	U.domek(slozka, misto, 3)
	U.osadit(slozka, misto, P.najit("dyne"), 4)
	pet("para", 2, 0.2, kde(363.4, 2.7, 4, -14), { hlava = Vector3.new(6, 0, 12), oci = "stesti", pusa = 1, tlapkaP = 1, tlapkaL = 0.7, telo = 10 })
	pet("priroda", 2, 0.2, kde(363, 2, -3.6, 14), { hlava = Vector3.new(4, 0, -9), pusa = 1, tlapkaL = 0.8 })
	pet("zemni", 1, 0.2, kde(366, 2, 0.6, 2), { hlava = Vector3.new(14, 0, 8), pusa = 1, telo = 6 })
	return Vector3.new(376, 5.4, 1), Vector3.new(358, 5, 0.4), 45, 10
end
return S
