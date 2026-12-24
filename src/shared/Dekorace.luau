--!strict
-- Ozdoby ostrova (prototyp, Config.PROTOTYP.OZDOBY): druhy, ceny a stropy. Hrac je kupuje v Build a stavi
-- kamkoli jako jine stavby (pravidla mista ma Shared.Stavby, typ "ozdoba"). Vzhled je v Shared.DekoraceModel.
-- Profil: `ozdoby` je seznam polozek v poradi koupe. o = 0 znamena, ze ozdoba lezi v zasobe: hrac ji zaplatil
-- a postavi ji znovu zadarmo. Z profilu nikdy nemizi, takze jeji poradi je zaroven jeji cislo.
local Dekorace = {}

export type Ozdoba = { id: string, o: number, x: number, z: number, r: number? }

export type Druh = {
	id: string,
	jmeno: string, -- na karte v Build
	popis: string, -- na karte vybrane ozdoby
	strana: number, -- strana pudorysu
	vyska: number, -- za jakou vysku jde ozdobu mysi chytit
	zlato: number?, -- cena prvni; kazda dalsi stejna je o RUST drazsi
	gemy: number?, -- cena v gemech misto zlata
	nejvic: number, -- kolik jich hrac smi mit (velke a svitici mene, kvuli vykonu)
	barva: Color3, -- karta v Build
}

Dekorace.STROP = 30 -- ozdob na hrace celkem, i se zasobou
Dekorace.RUST = 0.35

local rgb = Color3.fromRGB
-- Poradi je poradi karet v Build. Poradove cislo druhu je "uroven" stavby v Stavby.strana.
Dekorace.SEZNAM = {
	{ id = "kvetiny", jmeno = "Flowers", popis = "Butterflies love it.", strana = 4, vyska = 3, zlato = 40, nejvic = 10, barva = rgb(206, 92, 140) },
	{ id = "lampa", jmeno = "Lamp", popis = "Lights up every evening.", strana = 3, vyska = 7, zlato = 60, nejvic = 12, barva = rgb(196, 140, 52) },
	{ id = "trpaslik", jmeno = "Gnome", popis = "Poke him. He likes it!", strana = 3, vyska = 4, zlato = 75, nejvic = 6, barva = rgb(196, 70, 62) },
	{ id = "lavicka", jmeno = "Bench", popis = "A seat for two and a little bird.", strana = 5, vyska = 4, zlato = 90, nejvic = 8, barva = rgb(150, 100, 62) },
	{ id = "piknik", jmeno = "Picnic", popis = "Sit down and share a cake.", strana = 7, vyska = 3, zlato = 140, nejvic = 4, barva = rgb(214, 84, 76) },
	{ id = "ohniste", jmeno = "Campfire", popis = "Blow on it and the fire roars!", strana = 5, vyska = 4, zlato = 160, nejvic = 4, barva = rgb(226, 116, 48) },
	{ id = "houpacka", jmeno = "Swing", popis = "Hop on and swing high.", strana = 7, vyska = 8, zlato = 220, nejvic = 4, barva = rgb(64, 140, 190) },
	{ id = "oblouk", jmeno = "Arch", popis = "Walk under the waving flags.", strana = 8, vyska = 9, zlato = 260, nejvic = 4, barva = rgb(70, 150, 96) },
	{ id = "balon", jmeno = "Balloon", popis = "It pulls on its rope in the wind.", strana = 6, vyska = 13, zlato = 420, nejvic = 3, barva = rgb(224, 90, 90) },
	{ id = "kasna", jmeno = "Fountain", popis = "Toss a coin and make a wish.", strana = 8, vyska = 7, zlato = 650, nejvic = 2, barva = rgb(58, 132, 196) },
	{ id = "socha", jmeno = "Statue", popis = "Always shows your best pet.", strana = 6, vyska = 8, gemy = 5, nejvic = 1, barva = rgb(120, 128, 144) },
	{ id = "strom", jmeno = "Glow Tree", popis = "Lanterns glow in it at night.", strana = 7, vyska = 12, gemy = 8, nejvic = 3, barva = rgb(126, 92, 190) },
} :: { Druh }

local podleId: { [string]: number } = {}
for i, d in Dekorace.SEZNAM do
	podleId[d.id] = i
end

function Dekorace.index(id: unknown): number?
	return if typeof(id) == "string" then podleId[id] else nil
end

function Dekorace.najit(id: unknown): Druh?
	local i = Dekorace.index(id)
	return if i then Dekorace.SEZNAM[i] else nil
end

-- Kolik ozdob druhu hrac ma a poradi prvni z nich, ktera lezi v zasobe (nil = zadna)
function Dekorace.kolik(seznam: { Ozdoba }?, id: string): (number, number?)
	local pocet, vZasobe = 0, nil :: number?
	for i, m in seznam or {} do
		if m.id == id then
			pocet += 1
			if m.o == 0 and not vZasobe then
				vZasobe = i
			end
		end
	end
	return pocet, vZasobe
end

-- Cena dalsi ozdoby druhu (0 = ma ji v zasobe) a jestli se plati v gemech. nil = dalsi uz mit nesmi.
function Dekorace.cena(seznam: { Ozdoba }?, id: string): (number?, boolean)
	local d = Dekorace.najit(id)
	if not d then
		return nil, false
	end
	local pocet, vZasobe = Dekorace.kolik(seznam, id)
	if vZasobe then
		return 0, false
	elseif pocet >= d.nejvic or #(seznam or {}) >= Dekorace.STROP then
		return nil, false
	end
	local nasobek = 1 + Dekorace.RUST * pocet
	local gemy = d.gemy
	if gemy then
		return math.ceil(gemy * nasobek), true
	end
	return math.round((d.zlato or 0) * nasobek / 5) * 5, false
end

return Dekorace
