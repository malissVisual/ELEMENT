--!strict
-- Jemne pixely na prekazkach (zadani autora 24. 12.: "jeste vic pixelovatejsi, furt ve studs stylu").
-- Prekazka ze serveru je z velkych kostek s vystupky. Zblizka ji klient oblepi malymi kostkami ve trech odstinech
-- teze barvy: listi se rozcucha, kamen ma hrany a skvrny, kura prouzky, hlina hrudky. Dily jsou jen mistni, ukotvene
-- a bez kolizi, delaji se po nekolika prekazkach a po davkach (client/Davky) a z dalky zase zmizi, takze telefon
-- nezatizi.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Davky = require(script.Parent.Parent.Davky)

local Pixely = {}

local DOHLED = 58 -- studu od postavy
local NEJVIC = 26 -- prekazek naraz
local NA_PREKAZKU = 64 -- pixelu
local ZA_KROK = 2 -- novych prekazek za jeden prehled

-- Jak se dil oblepi: list = kostky trci ven, kura = svisle prouzky, jinak ploche skvrny
local LISTI = { Crown = true, Tip = true, Weed = true, Bush = true, Leaf = true, Blossom = true, Petals = true, Snow = true, Moss = true, Vine = true, Grass = true }
local VYNECHAT = { Wild = true, Rim = true, Hit = true, Ice = false, Water = true, Shine = true, Hole = true, Ore = true, Coin = true, Fruit = true, Lock = true, Band = true }
local STROMY = { sekera = true }

type Zaznam = { slozka: Folder, krok: any, meritko: number }
local hotove: { [Model]: Zaznam } = {}

local function pixel(slozka: Folder, cf: CFrame, velikost: Vector3, barva: Color3)
	local p = Instance.new("Part")
	p.Name = "Pixel"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Parent = slozka
end

local BILA, CERNA = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local function odstin(barva: Color3, i: number): Color3
	local k = i % 4
	return if k == 0 then barva:Lerp(BILA, 0.2) elseif k == 1 then barva:Lerp(CERNA, 0.18) elseif k == 2 then barva:Lerp(BILA, 0.09) else barva:Lerp(CERNA, 0.09)
end

-- Pet viditelnych sten: ctyri boky a vrch. Vraci stred steny (-Z ven) a jeji rozmery.
local STENY = { CFrame.identity, CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, -math.pi / 2, 0), CFrame.Angles(math.pi / 2, 0, 0) }
local function stena(dil: BasePart, i: number): (CFrame, number, number)
	local v = dil.Size
	local cf = dil.CFrame * STENY[i]
	if i == 5 then
		return cf * CFrame.new(0, 0, -v.Y / 2), v.X, v.Z
	elseif i % 2 == 0 then
		return cf * CFrame.new(0, 0, -v.X / 2), v.Z, v.Y
	end
	return cf * CFrame.new(0, 0, -v.Z / 2), v.X, v.Y
end

-- Jako math.clamp, ale kdyz se pixel na stenu nevejde, zustane uprostred
local function dovnitr(h: number, stena: number, pixelu: number): number
	local m = math.max(0, (stena - pixelu) / 2)
	return math.clamp(h, -m, m)
end

local function namrizce(h: number, bunka: number): number
	return (math.floor(h / bunka) + 0.5) * bunka
end

-- Vrati nil, kdyz prekazka behem prace zmizela nebo se pohnula (uder): priste se zkusi znovu
local function oblepit(model: Model, dech: () -> ()): Folder?
	local slozka = Instance.new("Folder")
	slozka.Name = "Pixels"
	local stala = model:GetPivot()
	local misto = stala.Position
	local nahoda = Random.new(math.floor(math.abs(misto.X) * 13 + math.abs(misto.Z) * 29))
	local dily: { BasePart } = {}
	local plocha = 0
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Transparency < 0.5 and d.Material ~= Enum.Material.Neon and not VYNECHAT[d.Name] and math.max(d.Size.X, d.Size.Z) >= 1.4 then
			table.insert(dily, d)
			plocha += d.Size.X * d.Size.Y + d.Size.Z * d.Size.Y + d.Size.X * d.Size.Z
		end
	end
	local hit = model:FindFirstChild("Hit")
	local strom = hit ~= nil and STROMY[hit:GetAttribute("Nastroj") :: any] == true
	for _, d in dily do
		local jeho = d.Size.X * d.Size.Y + d.Size.Z * d.Size.Y + d.Size.X * d.Size.Z
		local pocet = math.clamp(math.floor(NA_PREKAZKU * jeho / math.max(plocha, 1)), 3, 34)
		local listi = LISTI[d.Name] == true
		dech()
		for i = 1, pocet do
			local s = (i - 1) % 5 + 1
			local cf, sirka, vyska = stena(d, s)
			local x = nahoda:NextNumber(-0.5, 0.5) * sirka
			local y = nahoda:NextNumber(-0.5, 0.5) * vyska
			if listi then
				-- Kostky listi trci z kraju: obrys koruny je zubaty
				if i % 3 ~= 0 then
					if nahoda:NextNumber() < 0.5 then
						x = math.sign(x) * sirka / 2
					else
						y = math.sign(y) * vyska / 2
					end
				end
				local k = if i % 4 == 0 then 1 else 0.6
				pixel(slozka, cf * CFrame.new(namrizce(x, 0.5), namrizce(y, 0.5), -k * 0.12), Vector3.one * k, odstin(d.Color, i))
			elseif strom and d.Name == "Hlavni" and s < 5 then
				local delka = math.min(vyska, 0.6 + nahoda:NextNumber() * 1.2)
				pixel(slozka, cf * CFrame.new(dovnitr(namrizce(x, 0.4), sirka, 0.3), dovnitr(y, vyska, delka), 0), Vector3.new(0.3, delka, 0.14), odstin(d.Color, i))
			else
				-- Kamen, hlina, drevo: shluky dvou az tri skvrn na mrizce, u horni hrany svetle
				local bunka = 0.5
				local barva = if s < 5 and y > vyska * 0.3 then d.Color:Lerp(BILA, 0.24) else odstin(d.Color, i)
				local vys = math.min(bunka, vyska)
				local dlouhy = if i % 3 == 0 and sirka > 1.6 then 1 else bunka
				pixel(slozka, cf * CFrame.new(dovnitr(namrizce(x, bunka), sirka, dlouhy), dovnitr(namrizce(y, bunka), vyska, vys), 0), Vector3.new(dlouhy, vys, 0.12 + (i % 3) * 0.05), barva)
			end
		end
	end
	if not model:IsDescendantOf(workspace) or model:GetPivot() ~= stala then
		slozka:Destroy()
		return nil
	end
	slozka.Parent = workspace
	return slozka
end

local function pryc(model: Model)
	local z = hotove[model]
	if z then
		hotove[model] = nil
		z.slozka:Destroy()
	end
end

local function prehled(dech: () -> ())
	local postava = Players.LocalPlayer.Character
	if not postava then
		return
	end
	local ja = postava:GetPivot().Position
	local blizko: { { model: Model, daleko: number } } = {}
	for _, m in CollectionService:GetTagged(Prekazky.STITEK_MODELU) do
		if m:IsA("Model") and m:IsDescendantOf(workspace) then
			local daleko = (m:GetPivot().Position - ja).Magnitude
			if daleko < DOHLED then
				table.insert(blizko, { model = m, daleko = daleko })
			end
		end
	end
	table.sort(blizko, function(a, b)
		return a.daleko < b.daleko
	end)
	local chci: { [Model]: boolean } = {}
	for i = 1, math.min(NEJVIC, #blizko) do
		chci[blizko[i].model] = true
	end
	for model, z in hotove do
		if not chci[model] or z.krok ~= model:GetAttribute("Krok") or math.abs(z.meritko - model:GetScale()) > 0.001 then
			pryc(model)
		end
	end
	local novych = 0
	for i = 1, math.min(NEJVIC, #blizko) do
		local m = blizko[i].model
		-- Hned po uderu se prekazka trese (Controllers/Naradi), pixely pockaji, az se ustali
		if not hotove[m] and m:FindFirstChild("Hlavni") then
			local krok, meritko = m:GetAttribute("Krok"), m:GetScale()
			local slozka = oblepit(m, dech)
			if slozka then
				hotove[m] = { slozka = slozka, krok = krok, meritko = meritko }
			end
			novych += 1
			if novych >= ZA_KROK then
				break
			end
		end
	end
end

function Pixely.start()
	CollectionService:GetInstanceRemovedSignal(Prekazky.STITEK_MODELU):Connect(function(m)
		if m:IsA("Model") then
			pryc(m)
		end
	end)
	while true do
		Davky.postavit(prehled)
		task.wait(0.12)
	end
end

return Pixely
