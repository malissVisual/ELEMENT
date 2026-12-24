--!strict
-- Polarni zare nad ledovou horou Frostu (24. 12.: vice zivota). Dva vlnici se zavoje z paprsku (Beam),
-- pres den jen naznak, vecer (DenNoc) hori naplno. Je videt uz z Farmlandu, takze Frost laka z dalky.
-- Vznika jen na klientovi a jen u skupiny ostrovu, u ktere hrac je: jeden neviditelny dil, 28 paprsku.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Zaber = require(script.Parent.Parent.Zaber)
local DenNoc = require(script.Parent.DenNoc)
local Pobrezi = require(script.Parent.Pobrezi)

local Polarka = {}

local rgb = Color3.fromRGB

local FROST = 3
local HORA = 85 -- stred ledove hory od stredu ostrova (Shared.Dominanty.ledovaHora)
local PAPRSKU = 14 -- v jednom zavoji
local SIRKA = 9
local DOHLED = 420 -- dal od kamery se nekresli
local KROK = 1 / 30
local KROK_DEN = 1 / 12 -- ve dne je zavoj jen naznak, pomalejsi krok na nem neni poznat
-- Koule kolem obou zavoju (vzhledem ke kotve): kdyz ji kamera nezabira, nic se nehybe
local STRED = Vector3.new(0, 76, 18)
local POLOMER = 82

-- spodek a vrch nad travou, posun za horu, barvy odspodu nahoru, rychlost vlneni
local ZAVOJE = {
	{ spodek = 46, vrch = 84, z = 4, dole = rgb(110, 255, 190), nahore = rgb(120, 140, 255), rychlost = 0.5 },
	{ spodek = 58, vrch = 104, z = 26, dole = rgb(90, 226, 255), nahore = rgb(214, 120, 255), rychlost = -0.36 },
}

type Paprsek = { dole: Attachment, nahore: Attachment, beam: Beam, x: number, zavoj: number }

local kotva: Part? = nil
local paprsky: { Paprsek } = {}
local model: Model? = nil

local function zrusit()
	if kotva then
		kotva:Destroy()
		kotva = nil
	end
	table.clear(paprsky)
	model = nil
end

local function postavit(m: Model)
	local p = Instance.new("Part")
	p.Name = "Aurora"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = Pozemky.stred(m:GetPivot(), FROST) * CFrame.new(0, 0, HORA)
	for z, zavoj in ZAVOJE do
		for i = 1, PAPRSKU do
			local dole, nahore = Instance.new("Attachment"), Instance.new("Attachment")
			dole.Parent, nahore.Parent = p, p
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = dole, nahore
			b.Width0, b.Width1 = SIRKA, SIRKA * 1.25
			b.FaceCamera = true
			b.Segments = 12 -- pruhlednost se pocita jen v bodech deleni; s jednim dilkem by zavoj nebyl videt
			b.LightEmission, b.LightInfluence = 0.7, 0
			b.Color = ColorSequence.new(zavoj.dole, zavoj.nahore)
			b.Parent = p
			table.insert(paprsky, { dole = dole, nahore = nahore, beam = b, x = (i - (PAPRSKU + 1) / 2) * SIRKA * 0.92, zavoj = z })
		end
	end
	p.Parent = workspace
	kotva = p
	model = m
end

local function vlnit(ted: number)
	for _, b in paprsky do
		local z = ZAVOJE[b.zavoj]
		local f = b.x * 0.055 + ted * z.rychlost
		local hloubka = z.z + 9 * math.sin(f) + 4 * math.sin(f * 2.3 + 1)
		local vys = 5 * math.sin(f * 1.4 + 2)
		b.dole.Position = Vector3.new(b.x, z.spodek + vys, hloubka)
		b.nahore.Position = Vector3.new(b.x * 1.12, z.vrch + vys * 1.6, hloubka + 6)
	end
end

-- Pruhlednost: na obou koncich se zavoj ztraci, uprostred je podle vecera
local function jas(noc: number)
	local stred = 0.88 - 0.26 * noc
	for _, b in paprsky do
		b.beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.18, stred),
			NumberSequenceKeypoint.new(0.45, stred + 0.08),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
end

function Polarka.start()
	local odPrehledu = 1
	local minulyJas = -1
	while true do
		local dt = task.wait(if not kotva then 0.5 elseif DenNoc.noc() > 0.05 then KROK else KROK_DEN)
		local kamera = workspace.CurrentCamera
		if not kamera then
			continue
		end
		odPrehledu += dt
		if odPrehledu >= 1 then
			odPrehledu = 0
			local oko = kamera.CFrame.Position
			local m: Model? = Pobrezi.nejblizsi(oko)[1]
			if m and (not Pobrezi.stoji(m, FROST) or (Pozemky.stred(m:GetPivot(), FROST).Position - oko).Magnitude > DOHLED) then
				m = nil
			end
			if m ~= model or (kotva ~= nil and kotva.Parent == nil) then
				zrusit()
				if m then
					postavit(m)
					minulyJas = -1
				end
			end
		end
		local k = kotva
		if k and Zaber.vidi(kamera, k.CFrame * STRED, POLOMER) then
			vlnit(os.clock())
			local noc = math.floor(DenNoc.noc() * 20 + 0.5) / 20
			if noc ~= minulyJas then
				minulyJas = noc
				jas(noc)
			end
		end
	end
end

return Polarka
