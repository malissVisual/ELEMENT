--!strict
-- Plachetnice s vlajkou do scenek v oknech (Sails, What's new). Plove doleva po obrazovce, takze vlajka
-- vlaje za ni doprava. Vlajka je stejny vzor z FlagKit jako na skutecnem clunu, latka se vlni po dilech.
-- Kamera je na strane -Z (viz Scenka), kladne X je na obrazovce VLEVO.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlagKit = require(ReplicatedStorage.Shared.FlagKit)
local Tvary = require(ReplicatedStorage.Shared.Tvary)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)

local Lodka = {}

export type Lodka = {
	vlajka: (klic: string) -> (), -- vytahne jinou vlajku (klic melodie "slunce-vlna-musle")
	hybat: (t: number) -> (),
}
type Kus = { dil: BasePart, misto: CFrame, latka: number } -- latka = jak daleko od stozaru (0 = nevlaje)

local hex = Color3.fromHex
local PALUBA = 1.1
local STOZAR = CFrame.new(1.1, PALUBA - 0.2, 0.2)
Lodka.NAHORE = hex("BDEBFF")
Lodka.DOLE = hex("4DA8EA")

function Lodka.postavit(pohled: ViewportFrame, kamera: Camera, posadka: string): Lodka
	local kvadr = Scenka.kvadr
	local stred = Vector3.new(-0.3, 3.9, 0)
	kamera.CFrame = CFrame.lookAt(stred + Vector3.new(0, 0.14, -1).Unit * (6.4 / math.tan(math.rad(kamera.FieldOfView / 2))), stred)

	local vlny: { Part } = {}
	for i = 1, 6 do
		vlny[i] = kvadr(pohled, "Wave", 0, -1, 8 - i * 2.2, 26, 2, 2.2, if i % 2 == 0 then hex("2F8FDB") else hex("3FA3EC"))
	end
	local peny: { Part } = {}
	for i = 1, 5 do
		peny[i] = kvadr(pohled, "Foam", 0, 0, -1.6 - (i % 3) * 0.8, 1.1, 0.2, 0.5, hex("EAFBFF"))
	end
	local mraky: { Part } = {}
	for i = 1, 3 do
		mraky[i] = kvadr(pohled, "Cloud", 0, 6 + i * 1.1, 12, 3.4, 1, 1, hex("FFFFFF"))
	end

	local kusy: { Kus } = {}
	local function dil(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3)
		local p = kvadr(pohled, jmeno, x, y, z, sx, sy, sz, barva)
		table.insert(kusy, { dil = p, misto = p.CFrame, latka = 0 })
	end
	local drevo, tmave, zlato = hex("A9643A"), hex("7A4326"), hex("FFC04A")
	dil("Keel", 0, -0.1, 0, 6.4, 0.8, 2.2, tmave)
	dil("Hull", 0, 0.55, 0, 8, 0.8, 2.8, drevo)
	dil("Bow", 4.4, 0.9, 0, 1.2, 0.8, 1.8, drevo)
	dil("Stern", -3.9, 1.3, 0, 1.4, 1.4, 2.8, drevo)
	dil("Trim", 0, 1, -1.45, 8, 0.2, 0.2, zlato)
	dil("Trim", -3.9, 2.05, 0, 1.6, 0.2, 3, zlato)
	dil("Window", -3.9, 1.35, -1.45, 0.6, 0.6, 0.15, hex("FFE48A"))
	dil("ForeMast", 3.2, 2.6, 0.3, 0.3, 4, 0.3, tmave)
	for i = 0, 3 do
		dil("Sail", 3.2, 2.2 + i * 0.7, 0, 2.3 - i * 0.25, 0.7, 0.25, if i % 2 == 0 then hex("FFF3D8") else hex("EA5460"))
	end
	local pevnych = #kusy
	local herec = Scenka.tvor(pohled, posadka, 2, 2.2)

	local model: Model? = nil
	local klicVlajky = ""
	local vytazenaOd = 0
	return {
		vlajka = function(klic: string)
			if klic == klicVlajky then
				return
			end
			klicVlajky = klic
			vytazenaOd = os.clock()
			if model then
				model:Destroy()
			end
			for i = #kusy, pevnych + 1, -1 do
				table.remove(kusy, i)
			end
			local nova = Tvary.elipsoidy(FlagKit.create(klic, CFrame.identity, 0.95))
			model = nova
			if not nova then
				return
			end
			for _, p in nova:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(kusy, { dil = p, misto = p.CFrame, latka = math.max(0, -p.Position.X - 0.3) })
				end
			end
			nova.Parent = pohled
		end,
		hybat = function(t: number)
			local lod = CFrame.new(0, 0.18 * math.sin(t * 1.5), 0) * CFrame.Angles(0, 0, 0.035 * math.sin(t * 1.1))
			-- Nova vlajka vyjede po stozaru nahoru
			local dolu = (1 - Scenka.pruzne((os.clock() - vytazenaOd) / 0.5)) * 1.6
			for i, k in kusy do
				if i <= pevnych then
					k.dil.CFrame = lod * k.misto
				elseif k.latka > 0 then
					local vlna = math.sin(t * 5 - k.latka * 1.3) * 0.09 * k.latka
					k.dil.CFrame = lod * STOZAR * CFrame.new(0, vlna * 0.5 - dolu, vlna) * k.misto
				else
					k.dil.CFrame = lod * STOZAR * k.misto
				end
			end
			for i, v in vlny do
				v.CFrame = CFrame.new(0.5 * math.sin(t * 0.9 + i), -1.05 + 0.16 * math.sin(t * 1.6 + i * 1.2), 8 - i * 2.2)
			end
			for i, p in peny do
				local u = (t * 0.22 + i * 0.2) % 1
				p.CFrame = CFrame.new(6.5 - u * 13, 0.05 + 0.1 * math.sin(t * 2 + i), -1.7 - (i % 3) * 0.8)
			end
			for i, m in mraky do
				local u = (t * 0.02 + i * 0.36) % 1
				m.CFrame = CFrame.new(11 - u * 22, 5.4 + i * 1.3, 12)
			end
			if herec then
				local poza = Pohyb.nalada(if t % 9 < 2 then "mava" elseif t % 9 > 6.5 then "radost" else "klid", t)
				Scenka.hrej(herec, lod * CFrame.new(-1.7, PALUBA - 0.15, -0.3) * CFrame.Angles(0, -0.35, 0), poza)
			end
		end,
	}
end

return Lodka
