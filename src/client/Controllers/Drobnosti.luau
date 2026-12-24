--!strict
-- Drobnosti, diky kterym svet reaguje (zadani autora 20. 12.: vizualni stranka). Vsechno je jen mistni:
--   1. mince nad plnym habitatem se otaci, pohupuje a jednou za par sekund zajiskri,
--   2. praporky na provazech parcel, na hrade a na vitaci brane se trepotaji ve vetru,
--   3. pod nohama bezici postavy se zveda prach v barve povrchu a pri vstupu do vody vyletnou kapky.
--
-- Podle ceho se dily poznavaji:
--   mince     Ostrov_<i>.Obsah.Habitat_<id>.Coin (Krajina.mince: Hlavni, Mark a neviditelny Hit).
--             Hybe se cely model, ClickDetector je na modelu, takze klik sedi dal.
--   praporky  Obsah.Zones.<parcela>.Flag (Ploty.cara, rohove kuly provazu),
--             Obsah.Lihen.Pennant a Flag se dvema FlagTip (Hrad.luau), Dekorace.GateFlag (Prijezd.luau).
--             Vsechny jsou postavene delkou podel sve osy X a zerd maji u zaporneho konce,
--             kolem te hrany se nataceji.
--   povrch    paprsek dolu z postavy, barva dilu pod nohama (u terenu barva materialu).
--
-- S Controllers/Pohyby (Blade, Hub, Flame, Crystal, Jet, Spray, Lily, Cloud, Bloom, Lamp)
-- a Controllers/Vejce (Vejce_<n>, Egg) se nepotka: jina jmena, zadny spolecny dil.
--
-- Rozpocet: jedno spojeni PreRender, nejvys 80 hybanych dilu (nejblizsi do 70 studu od postavy),
-- seznam se obnovuje jednou za 2 s. Puvodni CFrame si pamatujeme a pohyb pocitame vzdy od nej.
-- Nove instance: slozka workspace.Details se dvema neviditelnymi dily a tremi emittery
-- (prach a kapky pod nohama, jiskra mince). Emittery jsou vypnute a jen se z nich vola Emit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Vitr = require(script.Parent.Vitr)

local Drobnosti = {}

local hrac = Players.LocalPlayer

local DOSAH = 70 -- dal od postavy se nic nehybe
local NEJVIC = 80 -- kolik dilu se hybe najednou
local PREHLED = 2 -- jak casto se seznam obnovi (sekundy)
local POHUP = 0.3 -- o kolik studu se mince zveda a klesa
local KONEC_PRAPORKU = 0.3 -- o kolik studu se vychyli volny konec praporku
local KROK = 0.26 -- nejkratsi doba mezi dvema oblacky prachu (necele 4 za sekundu)
local BILA = Color3.new(1, 1, 1)
local ZLATA = Color3.fromRGB(255, 226, 120)
local PISEK = Color3.fromRGB(226, 204, 150)

type Zaznam = {
	koren: Instance, -- model Coin nebo dil praporku
	mince: boolean,
	osa: CFrame, -- stred mince, nebo hrana praporku u zerdi
	dily: { BasePart },
	puvodni: { CFrame }, -- jak dily postavil server
	mista: { CFrame }, -- dily vzhledem k ose
	cile: { CFrame }, -- pracovni pole pro BulkMoveTo
	podpis: number, -- pocet potomku mince nebo spicek praporku pri zapisu
	faze: number,
	rozkmit: number, -- praporek: nejvetsi natoceni v radianech
	zablesk: number, -- mince: kdy priste zajiskri (os.clock)
	hybeSe: boolean,
	prehled: number, -- cislo prehledu, ve kterem byl zaznam naposled vybran
}

type Kandidat = {
	koren: Instance,
	mince: boolean,
	daleko: number,
	spicky: { BasePart }?,
}

local zaznamy: { [Instance]: Zaznam } = {}
local kandidati: { Kandidat } = {}
local cisloPrehledu = 0
local odPrehledu = PREHLED

local slozka: Folder? = nil
local podNohama: BasePart? = nil
local prach: ParticleEmitter? = nil
local kapky: ParticleEmitter? = nil
local uMince: BasePart? = nil
local jiskra: ParticleEmitter? = nil

local paprsek = RaycastParams.new()
paprsek.FilterType = Enum.RaycastFilterType.Exclude
paprsek.RespectCanCollide = true -- jen to, po cem se da chodit (ne kvetiny a ploty)
paprsek.IgnoreWater = true
local posledniPostava: Model? = nil
local plaval = false
local odKroku = 0

local function vratit(z: Zaznam)
	if z.hybeSe then
		z.hybeSe = false
		if z.koren:IsDescendantOf(workspace) then
			workspace:BulkMoveTo(z.dily, z.puvodni, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

local function uklid()
	for _, z in zaznamy do
		vratit(z)
	end
	table.clear(zaznamy)
	odPrehledu = PREHLED -- az se postava vrati, rozhledne se hned
end

local function neviditelny(jmeno: string, velikost: Vector3): Part
	local kam = slozka
	if not kam or not kam:IsDescendantOf(workspace) then
		local nova = Instance.new("Folder")
		nova.Name = "Details"
		nova.Parent = workspace
		slozka = nova
		kam = nova
	end
	local dil = Instance.new("Part")
	dil.Name = jmeno
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.CastShadow = false
	dil.Transparency = 1
	dil.Size = velikost
	dil.Parent = kam
	return dil
end

local function mizeni(od: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, od),
		NumberSequenceKeypoint.new(0.6, od),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- Dil pod nohama s prachem a kapkami (vznikne az pri prvnim kroku)
local function nohy(): (BasePart, ParticleEmitter, ParticleEmitter)
	local dil = podNohama
	local p, k = prach, kapky
	if dil and p and k and dil:IsDescendantOf(workspace) then
		return dil, p, k
	end
	local novy = neviditelny("Steps", Vector3.new(2, 0.2, 2))
	local novyPrach = Instance.new("ParticleEmitter")
	novyPrach.Name = "Dust"
	novyPrach.Enabled = false
	novyPrach.Texture = "rbxasset://textures/particles/smoke_main.dds"
	novyPrach.EmissionDirection = Enum.NormalId.Top
	novyPrach.SpreadAngle = Vector2.new(60, 60)
	novyPrach.Speed = NumberRange.new(1, 2.5)
	novyPrach.Lifetime = NumberRange.new(0.4, 0.7)
	novyPrach.Drag = 2
	novyPrach.Acceleration = Vector3.new(0, 1, 0)
	novyPrach.Rotation = NumberRange.new(0, 360)
	novyPrach.RotSpeed = NumberRange.new(-60, 60)
	novyPrach.LightEmission = 0
	novyPrach.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.4) })
	novyPrach.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	novyPrach.Parent = novy
	local noveKapky = Instance.new("ParticleEmitter")
	noveKapky.Name = "Splash"
	noveKapky.Enabled = false
	noveKapky.EmissionDirection = Enum.NormalId.Top
	noveKapky.SpreadAngle = Vector2.new(55, 55)
	noveKapky.Speed = NumberRange.new(9, 14)
	noveKapky.Lifetime = NumberRange.new(0.45, 0.75)
	noveKapky.Acceleration = Vector3.new(0, -45, 0)
	noveKapky.LightEmission = 0.3
	noveKapky.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.15) })
	noveKapky.Transparency = mizeni(0.1)
	noveKapky.Parent = novy
	podNohama, prach, kapky = novy, novyPrach, noveKapky
	return novy, novyPrach, noveKapky
end

local function zajiskrit(kde: Vector3)
	local dil = uMince
	local e = jiskra
	if not dil or not e or not dil:IsDescendantOf(workspace) then
		local novy = neviditelny("Glint", Vector3.new(2, 2, 2))
		local nova = Instance.new("ParticleEmitter")
		nova.Name = "Glint"
		nova.Enabled = false
		nova.SpreadAngle = Vector2.new(180, 180)
		nova.Speed = NumberRange.new(3, 6)
		nova.Lifetime = NumberRange.new(0.4, 0.7)
		nova.Drag = 3
		nova.Rotation = NumberRange.new(0, 360)
		nova.LightEmission = 0.9
		nova.Color = ColorSequence.new(ZLATA, BILA)
		nova.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		nova.Transparency = mizeni(0)
		nova.Parent = novy
		uMince, jiskra = novy, nova
		dil, e = novy, nova
	end
	dil.CFrame = CFrame.new(kde)
	e:Emit(5)
end

-- Zapise minci nebo praporek, nebo obnovi zaznam. Vraci, kolik dilu zaznam hybe (0 = nic).
local function zapsat(k: Kandidat, zbyva: number): number
	local koren = k.koren
	local podpis = if k.mince then #koren:GetDescendants() elseif k.spicky then #k.spicky else 0
	local stary = zaznamy[koren]
	if stary then
		if stary.podpis == podpis and #stary.dily <= zbyva then
			stary.prehled = cisloPrehledu
			return #stary.dily
		end
		vratit(stary) -- dily jsou zpatky na miste, zapiseme je znovu
		zaznamy[koren] = nil
	end
	local dily: { BasePart } = {}
	local osa: CFrame
	local rozkmit = 0
	local faze: number
	if k.mince then
		for _, prvek in koren:GetDescendants() do
			if prvek:IsA("BasePart") then
				table.insert(dily, prvek)
			end
		end
		local zasah = koren:FindFirstChild("Hit")
		local stred = if zasah and zasah:IsA("BasePart") then zasah else dily[1]
		if not stred then
			return 0
		end
		osa = CFrame.new(stred.Position) -- svisla osa stredem mince
		faze = (stred.Position.X * 0.31 + stred.Position.Z * 0.23) % (2 * math.pi)
	else
		if not koren:IsA("BasePart") or koren.Size.X <= koren.Size.Z then
			return 0 -- neznamy tvar: praporek ma byt deska dlouha podel X
		end
		table.insert(dily, koren)
		local delka = koren.Size.X
		if k.spicky then
			for _, spicka in k.spicky do
				table.insert(dily, spicka)
				delka = math.max(delka, koren.Size.X + spicka.Size.X)
			end
		end
		osa = koren.CFrame * CFrame.new(-koren.Size.X / 2, 0, 0)
		rozkmit = math.min(0.25, KONEC_PRAPORKU / delka)
		faze = koren.Position.X * 0.35 + koren.Position.Z * 0.27
	end
	if #dily == 0 or #dily > zbyva then
		return 0
	end
	local puvodni: { CFrame } = {}
	local mista: { CFrame } = {}
	local naopak = osa:Inverse()
	for i, dil in dily do
		if not dil.Anchored then
			return 0
		end
		puvodni[i] = dil.CFrame
		mista[i] = naopak * dil.CFrame
	end
	zaznamy[koren] = {
		koren = koren,
		mince = k.mince,
		osa = osa,
		dily = dily,
		puvodni = puvodni,
		mista = mista,
		cile = table.create(#dily, osa),
		podpis = podpis,
		faze = faze,
		rozkmit = rozkmit,
		zablesk = os.clock() + 1 + faze % 3,
		hybeSe = false,
		prehled = cisloPrehledu,
	}
	return #dily
end

local function prehled(kde: Vector3)
	cisloPrehledu += 1
	table.clear(kandidati)
	local function pridat(koren: Instance, mince: boolean, misto: Vector3, spicky: { BasePart }?)
		local daleko = (misto - kde).Magnitude
		if daleko <= DOSAH then
			table.insert(kandidati, { koren = koren, mince = mince, daleko = daleko, spicky = spicky })
		end
	end
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if ostrovy then
		local nejdelsi = Pozemky.NEJDAL
		for _, model in ostrovy:GetChildren() do
			if not model:IsA("Model") then
				continue
			end
			-- Habitaty a parcely dalsich ostrovu hrace jsou take v Obsah domovskeho ostrova
			if ((model :: Model):GetPivot().Position - kde).Magnitude > nejdelsi + Obrys.S_PLAZI + DOSAH then
				continue
			end
			local dekorace = model:FindFirstChild("Dekorace")
			if dekorace then
				for _, dil in dekorace:GetChildren() do
					if dil.Name == "GateFlag" and dil:IsA("BasePart") then
						pridat(dil, false, dil.Position)
					end
				end
			end
			local obsah = model:FindFirstChild("Obsah")
			if not obsah then
				continue
			end
			for _, cast in obsah:GetChildren() do
				if cast.Name == "Zones" then
					for _, parcela in cast:GetChildren() do
						for _, dil in parcela:GetChildren() do
							if dil.Name == "Flag" and dil:IsA("BasePart") then
								pridat(dil, false, dil.Position)
							end
						end
					end
				elseif cast.Name == "Lihen" then
					local vlajky: { BasePart } = {}
					local vsechnySpicky: { BasePart } = {}
					for _, dil in cast:GetChildren() do
						if not dil:IsA("BasePart") then
							continue
						end
						if dil.Name == "Pennant" then
							pridat(dil, false, dil.Position)
						elseif dil.Name == "Flag" then
							table.insert(vlajky, dil)
						elseif dil.Name == "FlagTip" then
							table.insert(vsechnySpicky, dil)
						end
					end
					-- Velka vlajka ma dve spicky hned za volnym koncem, hybou se s ni
					for _, vlajka in vlajky do
						local spicky: { BasePart } = {}
						for _, spicka in vsechnySpicky do
							if (spicka.Position - vlajka.Position).Magnitude < vlajka.Size.X then
								table.insert(spicky, spicka)
							end
						end
						pridat(vlajka, false, vlajka.Position, spicky)
					end
				elseif string.sub(cast.Name, 1, 8) == "Habitat_" then
					local mince = cast:FindFirstChild("Coin")
					if mince and mince:IsA("Model") then
						pridat(mince, true, mince:GetPivot().Position)
					end
				end
			end
		end
	end
	table.sort(kandidati, function(a: Kandidat, b: Kandidat)
		return a.daleko < b.daleko
	end)
	local dilu = 0
	for _, k in kandidati do
		if dilu >= NEJVIC then
			break
		end
		dilu += zapsat(k, NEJVIC - dilu)
	end
	for koren, z in zaznamy do
		if z.prehled ~= cisloPrehledu then
			vratit(z)
			zaznamy[koren] = nil
		end
	end
end

-- Barva prachu podle toho, po cem postava bezi
local function barvaPovrchu(vysledek: RaycastResult): Color3
	local dil = vysledek.Instance
	if dil:IsA("Terrain") then
		if vysledek.Material == Enum.Material.Sand then
			return PISEK
		end
		local ok, barva = pcall(function(): Color3
			return (dil :: Terrain):GetMaterialColor(vysledek.Material)
		end)
		return if ok then barva else PISEK
	end
	return dil.Color
end

local function kroky(postava: Model, koren: BasePart, dt: number)
	local clovek = postava:FindFirstChildOfClass("Humanoid")
	if not clovek then
		return
	end
	local plave = clovek:GetState() == Enum.HumanoidStateType.Swimming
	if postava ~= posledniPostava then
		-- Nova postava: zadne kapky za to, ze se objevila ve vode
		posledniPostava = postava
		paprsek.FilterDescendantsInstances = { postava }
		plaval = plave
	end
	if plave and not plaval then
		local dil, _, k = nohy()
		dil.CFrame = CFrame.new(koren.Position.X, Config.MORE.HLADINA + 0.2, koren.Position.Z)
		k.Color = ColorSequence.new(workspace.Terrain.WaterColor:Lerp(BILA, 0.65))
		k:Emit(16)
	end
	plaval = plave
	odKroku += dt
	if plave or odKroku < KROK or clovek.FloorMaterial == Enum.Material.Air or clovek.MoveDirection.Magnitude < 0.1 then
		return
	end
	local rychlost = koren.AssemblyLinearVelocity
	if rychlost.X * rychlost.X + rychlost.Z * rychlost.Z < 25 then
		return -- tlaci se do zdi nebo se sotva hybe
	end
	odKroku = 0
	local vysledek = workspace:Raycast(koren.Position, Vector3.new(0, -7, 0), paprsek)
	if not vysledek or vysledek.Position.Y < Config.MORE.HLADINA - 0.2 then
		return -- ve vzduchu, nebo brodi melkou vodou po dne
	end
	local dil, p = nohy()
	dil.CFrame = CFrame.new(vysledek.Position + Vector3.new(0, 0.15, 0))
	p.Color = ColorSequence.new(barvaPovrchu(vysledek):Lerp(BILA, 0.3))
	p:Emit(2)
end

local function krok(dt: number)
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if not postava or not koren or not koren:IsA("BasePart") then
		-- Bez postavy se nic nehybe a vsechno stoji, jak to postavil server
		if next(zaznamy) ~= nil then
			uklid()
		end
		return
	end
	dt = math.min(dt, 0.1)
	kroky(postava, koren, dt)
	odPrehledu += dt
	if odPrehledu >= PREHLED then
		odPrehledu = 0
		prehled(koren.Position)
	end
	local ted = os.clock()
	local casVetru = workspace:GetServerTimeNow() % 10000
	for kus, z in zaznamy do
		-- Mince po vybrani zmizi, parcela po koupi ztrati provaz, hrad se stavi znovu
		if not kus:IsDescendantOf(workspace) then
			zaznamy[kus] = nil
			continue
		end
		local novy: CFrame
		if z.mince then
			local zdvih = POHUP * math.sin(ted * 1.7 + z.faze)
			novy = z.osa * CFrame.new(0, zdvih, 0) * CFrame.Angles(0, ted * 1.2 + z.faze, 0)
			if ted >= z.zablesk then
				z.zablesk = ted + 3 + z.faze % 2
				zajiskrit(novy.Position)
			end
		else
			local vitr = 0.6 * math.sin(ted * 5.2 + z.faze) + 0.4 * math.sin(ted * 8.7 + z.faze * 1.9)
			vitr *= 0.5 + 0.6 * Vitr.sila(z.osa.X, z.osa.Z, casVetru) -- vlaje podle stejneho poryvu jako trava a koruny
			novy = z.osa * CFrame.Angles(0, z.rozkmit * vitr, 0)
		end
		local cile = z.cile
		for i, misto in z.mista do
			cile[i] = novy * misto
		end
		workspace:BulkMoveTo(z.dily, cile, Enum.BulkMoveMode.FireCFrameChanged)
		z.hybeSe = true
	end
end

function Drobnosti.start()
	RunService.PreRender:Connect(krok)
end

return Drobnosti
