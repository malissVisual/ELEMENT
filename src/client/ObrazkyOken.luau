--!strict
-- Obrazky noveho vzhledu oken (25. 12., client/Desky a client/OknoStavby). Jedine misto s jejich cisly.
-- Zdroj je v builds/navrh-ui/nahrat, sklada je builds/navrh-ui/zdroj/obrazky.py. Dokud je cislo prazdne (""),
-- okno misto desky kresli obycejny ram a misto obrazku stavby jeji zivy 3D model.
local ObrazkyOken = {}

ObrazkyOken.DESKA = "rbxassetid://133203360122756" -- deska.png, napr. "rbxassetid://123"
local VELKE_1 = "rbxassetid://75730826488969" -- stavby_velke_1.png (Fire, Water)
local VELKE_2 = "rbxassetid://111802650566125" -- stavby_velke_2.png (Earth, Air)
local VELKE_3 = "rbxassetid://133161366443886" -- stavby_velke_3.png (dojo, farma, arena, chovna)
local MALE = "rbxassetid://126605608168249" -- stavby_male.png

-- Deska je bila, ma seriznuty levy horni a pravy dolni roh (REZ px) a barvi se pres ImageColor3
ObrazkyOken.REZ = 32
ObrazkyOken.STRED = Rect.new(36, 36, 60, 60)

-- Vyrez z atlasu. od, vyska = ktera cast ctvercoveho snimku stavby to je (0 az 1), zbytek je prazdny.
export type Vyrez = { id: string, kde: Vector2, velikost: Vector2, od: number, vyska: number }

local function habitat(id: string, y: number): Vyrez
	return { id = id, kde = Vector2.new(4, y), velikost = Vector2.new(752, 500), od = 0.195, vyska = 0.665 }
end
local function ctverec(id: string, strana: number, sloupec: number, radek: number): Vyrez
	return { id = id, kde = Vector2.new(sloupec * strana + 4, radek * strana + 4), velikost = Vector2.new(strana - 8, strana - 8), od = 0, vyska = 1 }
end

-- Klic: u habitatu zivel, jinak typ stavby
ObrazkyOken.VELKE = {
	Ohen = habitat(VELKE_1, 4), Voda = habitat(VELKE_1, 512), Zeme = habitat(VELKE_2, 4), Vzduch = habitat(VELKE_2, 512),
	dojo = ctverec(VELKE_3, 512, 0, 0), zahon = ctverec(VELKE_3, 512, 1, 0),
	arena = ctverec(VELKE_3, 512, 0, 1), chovna = ctverec(VELKE_3, 512, 1, 1),
} :: { [string]: Vyrez }
ObrazkyOken.MALE = {
	Ohen = ctverec(MALE, 256, 0, 0), Voda = ctverec(MALE, 256, 1, 0), Zeme = ctverec(MALE, 256, 2, 0), Vzduch = ctverec(MALE, 256, 3, 0),
	dojo = ctverec(MALE, 256, 0, 1), zahon = ctverec(MALE, 256, 1, 1), arena = ctverec(MALE, 256, 2, 1), chovna = ctverec(MALE, 256, 3, 1),
	ozdoba = ctverec(MALE, 256, 0, 2),
} :: { [string]: Vyrez }

return ObrazkyOken
