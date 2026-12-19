--!strict
-- Verejny pristav uprostred more: kde lezi molo, hraci desky a kde hraci vystupuji.
-- Ciste vypocty, takze server i klient dostanou stejny vysledek.
local Config = require(script.Parent.Config)

local Molo = {}

Molo.POLOMER = 38 -- polomer drevene plochy
-- Stred horni plochy mola. Varhany stoji u zadniho okraje (+Z), predni cast je volna.
Molo.STRED = CFrame.new(0, Config.MORE.HLADINA + Config.OSTROV.VYSKA_TRAVY, 0)

export type Deska = { id: string, jmeno: string, znak: string, misto: Vector3, ton: number }

Molo.VELIKOST_DESKY = 9
-- Ctyri desky ve ctverci (stredy 14 studu od sebe). Vpredu slunce a vlna, vzadu musle a hvezda.
-- Kamera na mole se diva smerem +Z, takze +X je na obrazovce vlevo.
Molo.STRED_DESEK = Vector3.new(0, 0, 2)
Molo.DESKY = {
	{ id = "slunce", jmeno = "Sun", znak = "☀️", misto = Vector3.new(7, 0, -5), ton = 1 },
	{ id = "vlna", jmeno = "Wave", znak = "🌊", misto = Vector3.new(-7, 0, -5), ton = 1.125 },
	{ id = "musle", jmeno = "Shell", znak = "🐚", misto = Vector3.new(7, 0, 9), ton = 1.25 },
	{ id = "hvezda", jmeno = "Star", znak = "⭐", misto = Vector3.new(-7, 0, 9), ton = 1.5 },
} :: { Deska }

Molo.DELKA_MELODIE = 3

function Molo.deska(id: string): Deska?
	for _, deska in Molo.DESKY do
		if deska.id == id then
			return deska
		end
	end
	return nil
end

-- Na ktere desce bod lezi (pocita se vnitrek desky, ne jeji okraj)
function Molo.deskaNa(bod: Vector3): string?
	local mistni = Molo.STRED:PointToObjectSpace(bod)
	local pul = Molo.VELIKOST_DESKY / 2 - 0.9
	for _, deska in Molo.DESKY do
		if math.abs(mistni.X - deska.misto.X) <= pul and math.abs(mistni.Z - deska.misto.Z) <= pul then
			return deska.id
		end
	end
	return nil
end

-- Melodie je rada tri znaku, dva stejne nejdou po sobe. Uklada se jako "slunce-vlna-musle".
function Molo.klic(rada: { string }): string
	return table.concat(rada, "-")
end

function Molo.rada(klic: string): { string }?
	local rada = string.split(klic, "-")
	if #rada ~= Molo.DELKA_MELODIE then
		return nil
	end
	for i, id in rada do
		if not Molo.deska(id) or rada[i - 1] == id then
			return nil
		end
	end
	return rada
end

-- Vsech 36 melodii v pevnem poradi (podle prvniho znaku, pak druheho a tretiho)
function Molo.vsechny(): { string }
	local seznam = {}
	for _, a in Molo.DESKY do
		for _, b in Molo.DESKY do
			for _, c in Molo.DESKY do
				if a.id ~= b.id and b.id ~= c.id then
					table.insert(seznam, Molo.klic({ a.id, b.id, c.id }))
				end
			end
		end
	end
	return seznam
end

-- "☀️ 🌊 🐚" (chybejici znaky jako tecky)
function Molo.znaky(rada: { string }): string
	local casti = {}
	for i = 1, Molo.DELKA_MELODIE do
		local deska = rada[i] and Molo.deska(rada[i])
		casti[i] = if deska then deska.znak else "·"
	end
	return table.concat(casti, "  ")
end

-- Kde hrac vystoupi: kazdy ostrov ma vlastni misto na prednim okraji, celem k varhanam
function Molo.vystup(indexOstrova: number, pocetOstrovu: number): CFrame
	local podil = if pocetOstrovu > 1 then (indexOstrova - 1) / (pocetOstrovu - 1) else 0.5
	local uhel = math.rad(-70 + 140 * podil)
	local bod = Molo.STRED * CFrame.new(math.sin(uhel) * 28, 0, -math.cos(uhel) * 28)
	return CFrame.lookAt(bod.Position, Vector3.new(Molo.STRED.X, bod.Y, Molo.STRED.Z + 30))
end

-- Je bod na mole? (podle vodorovne vzdalenosti od stredu)
function Molo.jeNaMole(bod: Vector3): boolean
	local stred = Molo.STRED.Position
	local dx, dz = bod.X - stred.X, bod.Z - stred.Z
	return dx * dx + dz * dz <= (Molo.POLOMER + 3) ^ 2
end

return Molo
