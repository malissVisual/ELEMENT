--!strict
-- Drobne pohyby jednotlivych kostek v souradnicich Vzhledu. Prochazka a Pozdrav
-- vlastni sve pivoty, proto nikdy nevracime zvire na stare misto ve svete.
local Pohyb = {}
local nahoda = Random.new()
type Kostka = { dil: BasePart, zaklad: CFrame, velikost: Vector3, skupina: string }
export type Kostra = {
	tvor: Model, roste: boolean,
	model: Model, dily: { Kostka }, krk: CFrame, krok: number,
	faze: number, rytmus: number, mrknout: number, zavrene: boolean,
	dalsi: number, vPohybu: number, daleko: boolean,
}

function Pohyb.priprav(tvor: Model): Kostra?
	local model = tvor:FindFirstChild("Vzhled")
	if not model or not model:IsA("Model") then return nil end
	local hlava = model:FindFirstChild("Head")
	local krok = model:GetAttribute("Krok")
	if not hlava or not hlava:IsA("BasePart") or typeof(krok) ~= "number" then return nil end
	local zaklad = model:GetPivot()
	local krk = zaklad:ToObjectSpace(hlava.CFrame) * CFrame.new(0, -2 * krok, 1.6 * krok)
	local dily: { Kostka } = {}
	for _, dil in model:GetChildren() do
		if not dil:IsA("BasePart") then continue end
		local j = dil.Name
		local poloha = zaklad:ToObjectSpace(dil.CFrame)
		local skupina = "hlava"
		if j == "Body" or j == "Chest" or j == "Ruff" or j == "Shell" or j == "Leaf" or j == "Flame" or j == "Spine" then
			-- Stoji s telem. Zapamatujeme si je jen kvuli nafouknuti pri rustu.
			skupina = "telo"
		elseif j == "Tail" then
			skupina = "ocas"
		elseif j == "Wing" or j == "Claw" then
			skupina = if poloha.X < 0 then "leve" else "prave"
		elseif j == "Paw" or j == "Toe" then
			skupina = if poloha.X * poloha.Z > 0 then "krokA" else "krokB"
		end
		table.insert(dily, { dil = dil, zaklad = poloha, velikost = dil.Size, skupina = skupina })
	end
	local druh = model:GetAttribute("Druh")
	return {
		tvor = tvor, roste = false,
		model = model, dily = dily, krk = krk, krok = krok, faze = nahoda:NextNumber(0, 6.28),
		rytmus = (if druh == "zemni" then 1.4 elseif druh == "blesk" then 3.2 else 2.2) * nahoda:NextNumber(0.9, 1.1),
		mrknout = os.clock() + nahoda:NextNumber(0.8, 4), zavrene = false,
		dalsi = 0, vPohybu = 0, daleko = false,
	}
end

local function otoc(bod: CFrame, otoceni: CFrame): CFrame
	return bod * otoceni * bod:Inverse()
end

-- Rust do dalsi faze. Controllers/Krmeni nastavi na novem (vetsim) modelu Tvor_<id> atributy
-- Roste = os.clock(), kdy rust zacne (smi byt v budoucnu), a RosteOd = pomer stare a nove velikosti.
-- Do zacatku ma model starou velikost, pak se kratce smrskne, vyskoci nad plnou velikost a usadi se.
Pohyb.RUST_TRVA = 0.8
Pohyb.RUST_SMRSK = 0.3 -- podil doby, po ktery se smrskava; pak vyskoci
local SMRSK = 0.84 -- na kolik stare velikosti se pred vyskokem stahne
Pohyb.RUST_STAH = SMRSK
local function nafouknuti(u: number, od: number): number
	if u <= 0 then
		return od
	elseif u < Pohyb.RUST_SMRSK then
		local v = u / Pohyb.RUST_SMRSK
		return od * (1 - (1 - SMRSK) * v * (2 - v))
	end
	local v = (u - Pohyb.RUST_SMRSK) / (1 - Pohyb.RUST_SMRSK) - 1
	local zpet = 2.6 -- sila prestreleni (asi 10 % nad plnou velikost)
	local zdola = od * SMRSK
	return zdola + (1 - zdola) * (1 + (zpet + 1) * v * v * v + zpet * v * v)
end

function Pohyb.kresli(k: Kostra, cas: number, fazeKroku: number, jde: boolean, vzdalenost: number)
	local daleko = vzdalenost > 46
	local zacatek = k.tvor:GetAttribute("Roste")
	local meritko = 1
	if typeof(zacatek) == "number" then
		local u = (cas - zacatek) / Pohyb.RUST_TRVA
		if u < 1 then
			local od = k.tvor:GetAttribute("RosteOd")
			meritko = nafouknuti(u, if typeof(od) == "number" then math.clamp(od, 0.4, 1) else 0.78)
			k.roste = true
		else
			k.tvor:SetAttribute("Roste", nil)
			k.tvor:SetAttribute("RosteOd", nil)
		end
	end
	local dorostl = k.roste and meritko == 1 -- posledni snimek vrati presne rozmery
	if dorostl then k.roste = false end
	local meni = meritko ~= 1 or dorostl
	if daleko and k.daleko and not meni then return end
	if not daleko and not meni and cas < k.dalsi then return end
	local uvnitr = not daleko
	k.dalsi = cas + (if vzdalenost < 25 then 1/30 else 1/15)
	k.daleko = daleko
	local t = cas * k.rytmus + k.faze
	local dech = math.sin(t)
	local naklon = math.sin(t * 0.53)
	local s = k.krok
	k.vPohybu += ((if jde then 1 else 0) - k.vPohybu) * 0.48
	local pohyb = k.vPohybu
	local zdvih = math.sin(fazeKroku) * pohyb
	local posun = math.cos(fazeKroku) * pohyb * 1.12 * s
	local mavnuti = 0.058 * dech + 0.19 * zdvih
	local rameno = CFrame.new(3.2 * s, 4 * s, 1 * s)
	local postoj: { [string]: CFrame } = {
		telo = CFrame.identity,
		hlava = CFrame.new(0, (0.18 * dech + 0.26 * math.abs(zdvih)) * s, 0)
			* otoc(k.krk, CFrame.Angles(0.035 * dech, 0.115 * naklon, 0.053 * naklon)),
		ocas = otoc(CFrame.new(0, 3 * s, 4.7 * s), CFrame.Angles(0.06 * dech, 0.21 * math.sin(t + 0.45) + 0.1 * zdvih, 0)),
		prave = otoc(rameno, CFrame.Angles(0, 0, mavnuti)),
		leve = otoc(CFrame.new(-3.2 * s, 4 * s, s), CFrame.Angles(0, 0, -mavnuti)),
		krokA = CFrame.new(0, math.max(0, zdvih) * 0.82 * s, posun),
		krokB = CFrame.new(0, math.max(0, -zdvih) * 0.82 * s, -posun),
	}
	if cas > k.mrknout + 0.14 then k.mrknout = cas + nahoda:NextNumber(2.4, 5.7) end
	local mrka = uvnitr and cas >= k.mrknout
	local zaklad = k.model:GetPivot()
	for _, cast in k.dily do
		local dil = cast.dil
		if not dil.Parent then continue end
		if mrka ~= k.zavrene or meni then
			if dil.Name == "Eye" then
				dil.Size = (if mrka then cast.velikost * Vector3.new(1, 0.16, 1) else cast.velikost) * meritko
			elseif dil.Name == "Iris" or dil.Name == "Shine" then
				dil.LocalTransparencyModifier = if mrka then 1 else 0
			end
		end
		if meni then
			if dil.Name ~= "Eye" then
				dil.Size = cast.velikost * meritko
			end
			local misto = cast.zaklad
			dil.CFrame = zaklad * postoj[cast.skupina] * (misto.Rotation + misto.Position * meritko)
			continue
		end
		if cast.skupina == "telo" then continue end -- telo se samo nehybe, drzi se pivotu modelu
		dil.CFrame = zaklad * (if daleko then CFrame.identity else postoj[cast.skupina]) * cast.zaklad
	end
	k.zavrene = mrka
end

return Pohyb
