--!strict
-- Kousek ostrova podle zivlu do scenek v oknech (Collection Book, What's new): sopka a lava, plaz
-- s vodopadem, louka se stromem, mraky s letajicim kamenem. Krizenec stoji na pulce kazdeho ze svych
-- zivlu. Kamera je na strane -Z (viz Scenka), kladne X je proto na obrazovce VLEVO.
-- Nic se tu nehybe samo: okno vola hybat(t), jen kdyz je scena videt.
local Scenka = require(script.Parent.Scenka)

local Biom = {}

export type Biom = {
	model: Model,
	nahore: Color3, -- barvy oblohy pro Scenka.prechod
	dole: Color3,
	hybat: (t: number) -> (),
}
type Pohyb = (t: number) -> ()

local hex = Color3.fromHex
local kvadr = Scenka.kvadr

local OBLOHA: { [string]: { Color3 } } = {
	Ohen = { hex("FFC27A"), hex("E8583A") },
	Voda = { hex("B4ECFF"), hex("3F9BE4") },
	Zeme = { hex("D8F5B4"), hex("6DBA62") },
	Vzduch = { hex("F0FAFF"), hex("8DBFEF") },
}
local CASTIC = 8 -- na celou scenu

-- Dekorace jedne strany (s = 1 vlevo na obrazovce, -1 vpravo). hlavni = velka kulisa vzadu
local STAVBY: { [string]: (m: Model, s: number, hlavni: boolean, pohyby: { Pohyb }) -> () } = {
	Ohen = function(m, s, hlavni, pohyby)
		local skala, tmava, lava = hex("5C4450"), hex("48343F"), hex("FF8A2B")
		if hlavni then
			kvadr(m, "Volcano", s * 3.4, 0.8, 6.6, 4.4, 1.6, 3, tmava)
			kvadr(m, "Volcano", s * 3.4, 2.2, 6.6, 3.2, 1.2, 2.4, skala)
			kvadr(m, "Volcano", s * 3.4, 3.3, 6.6, 2, 1, 1.8, tmava)
			local vrch = kvadr(m, "Lava", s * 3.4, 3.9, 6.6, 1.3, 0.4, 1.3, lava)
			kvadr(m, "Lava", s * 3.1, 2.6, 5.3, 0.6, 2.4, 0.3, lava)
			table.insert(pohyby, function(t: number)
				vrch.Size = Vector3.new(1.3, 0.4 + 0.25 * math.abs(math.sin(t * 2.2)), 1.3)
			end)
		else
			kvadr(m, "Rock", s * 3.3, 0.6, 5, 1.8, 1.2, 1.6, skala)
			kvadr(m, "Rock", s * 4.2, 0.4, 3.8, 1, 0.8, 1, tmava)
		end
		local louze = kvadr(m, "Pool", s * 2.5, 0.03, 1.2, 1.4, 0.1, 1.8, lava)
		kvadr(m, "Pebble", s * 2, 0.15, -0.6, 0.5, 0.3, 0.5, skala)
		table.insert(pohyby, function(t: number)
			louze.Color = lava:Lerp(hex("FFD24A"), 0.5 + 0.5 * math.sin(t * 2.6 + s))
		end)
	end,
	Voda = function(m, s, hlavni, pohyby)
		local kamen, voda, pena = hex("8FA6BA"), hex("3FA9F0"), hex("E8FAFF")
		if hlavni then
			kvadr(m, "Cliff", s * 3.5, 1.7, 7, 4.2, 3.4, 2.4, kamen)
			kvadr(m, "Grass", s * 3.5, 3.6, 7, 4.2, 0.5, 2.4, hex("7CC86A"))
			kvadr(m, "Fall", s * 3, 1.8, 5.7, 1.6, 3.5, 0.3, voda)
			for i = 1, 3 do
				local pruh = kvadr(m, "Foam", s * (2.4 + i * 0.3), 1, 5.5, 0.2, 0.8, 0.2, pena)
				table.insert(pohyby, function(t: number)
					pruh.CFrame = CFrame.new(s * (2.3 + i * 0.36), 3.2 - (t * 1.7 + i * 0.9) % 2.8, 5.5)
				end)
			end
			kvadr(m, "Pool", s * 3, 0.05, 4.2, 3, 0.12, 2.8, voda)
		else
			kvadr(m, "Rock", s * 3.6, 0.5, 5.4, 1.8, 1, 1.6, kamen)
			kvadr(m, "Reed", s * 2.8, 0.9, 5.2, 0.25, 1.8, 0.25, hex("58A860"))
			kvadr(m, "Reed", s * 3.2, 0.7, 4.6, 0.25, 1.4, 0.25, hex("6DBB6C"))
		end
		local louze = kvadr(m, "Pool", s * 2.6, 0.03, 0.9, 1.7, 0.1, 2.4, voda)
		kvadr(m, "Shell", s * 1.9, 0.14, -0.9, 0.45, 0.28, 0.4, hex("FF9FB6"))
		table.insert(pohyby, function(t: number)
			louze.Size = Vector3.new(1.7 + 0.14 * math.sin(t * 1.9), 0.1, 2.4 + 0.14 * math.cos(t * 1.9))
		end)
	end,
	Zeme = function(m, s, hlavni, pohyby)
		local kmen, list, svetly = hex("8A5A34"), hex("4FA84E"), hex("78C95C")
		if hlavni then
			kvadr(m, "Trunk", s * 3.2, 1.1, 5.8, 0.8, 2.2, 0.8, kmen)
			local koruna = Instance.new("Model")
			koruna.Name = "Crown"
			koruna.Parent = m
			kvadr(koruna, "Leaves", s * 3.2, 2.9, 5.8, 3.2, 1.6, 2.6, list)
			kvadr(koruna, "Leaves", s * 3.2, 4.1, 5.8, 2, 1, 1.8, svetly)
			koruna.WorldPivot = CFrame.new(s * 3.2, 2, 5.8)
			table.insert(pohyby, function(t: number)
				koruna:PivotTo(CFrame.new(s * 3.2, 2, 5.8) * CFrame.Angles(0, 0, 0.035 * math.sin(t * 1.3)))
			end)
		else
			kvadr(m, "Hill", s * 3.8, 0.6, 7, 4, 1.2, 2.2, svetly)
			kvadr(m, "Bush", s * 3.2, 0.5, 4.6, 1.4, 1, 1.2, list)
		end
		kvadr(m, "Stem", s * 2.6, 0.35, 1.4, 0.35, 0.7, 0.35, hex("FFF0D6"))
		kvadr(m, "Cap", s * 2.6, 0.85, 1.4, 1, 0.4, 1, hex("E8574E"))
		kvadr(m, "Flower", s * 2, 0.25, -0.4, 0.16, 0.5, 0.16, list)
		kvadr(m, "Petal", s * 2, 0.55, -0.4, 0.42, 0.2, 0.42, hex("FFDF4B"))
	end,
	Vzduch = function(m, s, hlavni, pohyby)
		local mrak, stin = hex("FFFFFF"), hex("D5EAFA")
		if hlavni then
			local ostrov = Instance.new("Model")
			ostrov.Name = "SkyRock"
			ostrov.Parent = m
			kvadr(ostrov, "Rock", s * 3.2, 2.2, 6.4, 1.6, 0.9, 1.4, hex("A7B3C4"))
			kvadr(ostrov, "Rock", s * 3.2, 2.9, 6.4, 2.8, 0.7, 2.2, hex("BCC8D6"))
			kvadr(ostrov, "Grass", s * 3.2, 3.4, 6.4, 3, 0.4, 2.4, hex("8ED67A"))
			kvadr(ostrov, "Trunk", s * 3.5, 3.9, 6.4, 0.3, 0.8, 0.3, hex("8A5A34"))
			kvadr(ostrov, "Leaves", s * 3.5, 4.5, 6.4, 1.1, 0.8, 1.1, hex("FFB3D1"))
			ostrov.WorldPivot = CFrame.identity
			table.insert(pohyby, function(t: number)
				ostrov:PivotTo(CFrame.new(0, 0.2 * math.sin(t * 1.1), 0))
			end)
		else
			local oblak = Instance.new("Model")
			oblak.Name = "Cloud"
			oblak.Parent = m
			kvadr(oblak, "Puff", s * 3.2, 3, 7, 2.6, 0.8, 1.2, mrak)
			kvadr(oblak, "Puff", s * 3, 3.5, 7, 1.4, 0.7, 1, mrak)
			oblak.WorldPivot = CFrame.identity
			table.insert(pohyby, function(t: number)
				oblak:PivotTo(CFrame.new(0.5 * math.sin(t * 0.5), 0, 0))
			end)
		end
		kvadr(m, "Puff", s * 2.8, 0.3, 1.3, 1.6, 0.6, 1.4, mrak)
		kvadr(m, "Puff", s * 2.3, 0.18, -0.2, 0.9, 0.36, 0.8, stin)
	end,
}
local ZEM: { [string]: { Color3 } } = {
	Ohen = { hex("5A424C"), hex("6B4E55") },
	Voda = { hex("F4DFA6"), hex("E6CB8A") },
	Zeme = { hex("7CC95E"), hex("8A6440") },
	Vzduch = { hex("F4FBFF"), hex("CFE4F6") },
}
local BARVY_CASTIC: { [string]: { Color3 } } = {
	Ohen = { hex("FFB03A"), hex("FF6B2E") },
	Voda = { hex("C9F3FF"), hex("7FD0FF") },
	Zeme = { hex("8BD35F"), hex("FFD35C") },
	Vzduch = { hex("FFFFFF"), hex("DDF1FF") },
}

-- Kde je castice i v case t a jak je velka
local function draha(zivel: string, i: number, t: number, s: number): (Vector3, number)
	local faze = (t * 0.22 + i * 0.37) % 1
	local x = s * (0.7 + (i * 1.31) % 3)
	local z = 1.5 + (i * 0.83) % 3
	local vidna = math.sin(faze * math.pi)
	if zivel == "Ohen" then
		return Vector3.new(x + 0.25 * math.sin(t * 2 + i), faze * 4.6, z), 0.2 * vidna
	elseif zivel == "Voda" then
		return Vector3.new(x + 0.18 * math.sin(t * 3 + i * 2), faze * 3.4, z), 0.26 * vidna
	elseif zivel == "Zeme" then
		return Vector3.new(x + 0.6 * math.sin(t * 1.4 + i), 4.6 * (1 - faze), z), 0.24 * math.min(1, vidna * 2)
	end
	return Vector3.new(x + s * (faze - 0.5) * 2.4, 1 + (i * 0.9) % 3, z + 2), 0.42 * vidna
end

function Biom.postavit(rodic: Instance, elementy: { string }): Biom
	local m = Instance.new("Model")
	m.Name = "Biome"
	local pohyby: { Pohyb } = {}
	local prvni, druhy = elementy[1], elementy[2] or elementy[1]
	for _, s in { 1, -1 } do
		local zivel = if s == 1 then prvni else druhy
		local zem = ZEM[zivel] or ZEM.Zeme
		kvadr(m, "Ground", s * 4, -0.5, 2.5, 8, 1, 14, zem[1])
		kvadr(m, "Edge", s * 4, -1.4, 2.6, 8, 0.8, 14, zem[2])
		local postav = STAVBY[zivel] or STAVBY.Zeme
		postav(m, s, s == 1 or druhy ~= prvni, pohyby)
	end
	local castice: { { dil: Part, zivel: string, s: number } } = {}
	for i = 1, CASTIC do
		local s = if i % 2 == 0 then 1 else -1
		local zivel = if s == 1 then prvni else druhy
		local barvy = BARVY_CASTIC[zivel] or BARVY_CASTIC.Zeme
		local dil = kvadr(m, "Mote", 0, -3, 0, 0.1, 0.1, 0.1, barvy[1 + (i // 2) % 2])
		dil.TopSurface = Enum.SurfaceType.Smooth
		castice[i] = { dil = dil, zivel = zivel, s = s }
	end
	m.Parent = rodic
	local a, b = OBLOHA[prvni] or OBLOHA.Zeme, OBLOHA[druhy] or OBLOHA.Zeme
	return {
		model = m,
		nahore = a[1]:Lerp(b[1], 0.5),
		dole = a[2]:Lerp(b[2], 0.5),
		hybat = function(t: number)
			for _, f in pohyby do
				f(t)
			end
			for i, c in castice do
				local kde, velikost = draha(c.zivel, i, t, c.s)
				local v = math.max(velikost, 0.05)
				c.dil.Size = Vector3.new(v, v, v)
				c.dil.CFrame = CFrame.new(kde) * CFrame.Angles(t + i, t * 0.7, 0)
			end
		end,
	}
end

return Biom
