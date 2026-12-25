--!strict
-- Ukazka utoku na cvicnem panakovi (24. 12.): v okne Training Dojo hrac utok uvidi driv, nez ho koupi.
-- V okenku stoji zmenseny vnitrek skutecneho doja (Shared.Dojo) a mazlicek vybrany utok opakuje dokola
-- stejnymi pohyby jako v arene (client/UtokShow). Cisla u panaka jsou skutecna sila bez vyhody zivlu.
-- `predvest` pouziva i scena po nauceni (Controllers/Dojo), aby se kupovany a predvedeny utok nelisily.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Budova = require(ReplicatedStorage.Shared.Dojo)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local UtokEfekt = require(script.Parent.UtokEfekt)
local UtokShow = require(script.Parent.UtokShow)

local UkazkaUtoku = {}

export type Udalosti = {
	zasah: (i: number) -> (),
	horeni: () -> (),
	omraceni: () -> (),
	leceni: () -> (),
	stit: () -> (),
	posila: () -> (),
}
export type Ukazka = {
	ukaz: (druhId: string, faze: number, level: number, utok: string, uroven: number, trenink: Trenink.Stupne?) -> (),
	krok: (dt: number) -> (),
	zastavit: () -> (),
}

local PANAK_VYSKA, PANAK_POLOMER = 3.95, 0.9

-- Panak jako cil utoku; stoji = jeho misto na zinence
function UkazkaUtoku.panak(stoji: CFrame): UtokShow.Strana
	return { zem = stoji.Position, stred = (stoji * CFrame.new(0, 2.1, 0)).Position, vyska = PANAK_VYSKA, polomer = PANAK_POLOMER }
end

function UkazkaUtoku.barva(id: string, druh: Druhy.Druh): (Color3, Druhy.Element?)
	local u = Utoky.najit(id)
	local zivel: Druhy.Element? = if u then u.zivel elseif id == "element" then druh.elementy[1] else nil
	return if zivel then Druhy.BARVY_ELEMENTU[zivel]:Lerp(Color3.new(1, 1, 1), 0.2) else UtokEfekt.OBECNA, zivel
end

-- Jeden utok od rozbehu po ucinky. Vraci false, kdyz ukazka mezitim skoncila.
function UkazkaUtoku.predvest(id: string, k: UtokShow.Kontext, co: Udalosti): boolean
	local u = Utoky.najit(id)
	local pocet = if u then #u.zasahy else 1
	k.nalada("rev", 0.8)
	for i = 1, pocet do
		if not UtokShow.naraz(id, k, i, pocet) then
			return false
		end
		UtokShow.dopad(id, k, 1)
		co.zasah(i)
	end
	if not u then
		return true
	end
	if pocet == 0 and not u.stit and not UtokShow.podpora(id, k) then
		return false
	end
	if u.horeni then
		if not UtokShow.cekat(k.h, 0.4) then
			return false
		end
		co.horeni()
	end
	if u.omraceni then
		if not UtokShow.cekat(k.h, 0.2) then
			return false
		end
		co.omraceni()
	end
	if u.leceni then
		k.nalada("radost", 0.7)
		co.leceni()
	end
	if u.stit then
		if not UtokShow.cekat(k.h, 0.3) then
			return false
		end
		if id == "stone_guard" then
			UtokShow.zdi(k.h, k.od)
			if not UtokShow.cekat(k.h, 0.35) then
				return false
			end
		end
		co.stit()
	end
	if u.posila then
		k.nalada("rev", 0.7)
		co.posila()
	end
	return true
end

-- Cisla utoku pro mazlicka dane sily (stejne vypocty jako Utoky.provest, bez rozptylu a vyhody zivlu)
export type Cisla = { rana: number, horeni: number, leceni: number, stit: number, omraceni: number, posila: number }
function UkazkaUtoku.cisla(id: string, druh: Druhy.Druh, level: number, uroven: number, trenink: Trenink.Stupne?): Cisla
	local ja = Boj.bojovnik(druh, level, nil, trenink)
	local c: Cisla = { rana = 0, horeni = 0, leceni = 0, stit = 0, omraceni = 0, posila = 0 }
	local u = Utoky.najit(id)
	if not u then
		c.rana = ja.sila * (if id == "element" then 1.25 else 1)
		return c
	end
	local k = Utoky.nasobekUrovne(uroven)
	for _, zasah in u.zasahy do
		c.rana += ja.sila * zasah * k
	end
	c.horeni = ja.sila * (u.horeni or 0) * k
	c.leceni = ja.maxZivoty * (u.leceni or 0) * k
	c.stit = if u.stit then math.min(0.85, u.stit * (1 + (k - 1) / 2)) else 0
	c.omraceni = (u.omraceni or 0) * (1 + (k - 1) * 0.6)
	c.posila = if u.posila then 1 + (u.posila - 1) * k else 0
	return c
end

-- rodic = ramecek s pevnou velikosti (Styl.ram). Nic nebezi, dokud okno nevola krok.
function UkazkaUtoku.nova(rodic: Frame): Ukazka
	local W, H = rodic.Size.X.Offset, rodic.Size.Y.Offset
	local FOV = 57
	local pohled, kamera = Scenka.pohled(rodic, FOV)
	-- Cely panak i s hlavou je v zaberu a oba stoji nad stitkem se jmenem mazlicka (Controllers/Dojo)
	local zaklad = CFrame.lookAt(Vector3.new(-6.3, 3.5, 0.8), Vector3.new(0, 2, 0.1))
	kamera.CFrame = zaklad
	local napisy = Styl.ram(rodic, "Numbers", 0, 0, W, H)
	napisy.ZIndex = 3

	local stoji, panakStoji = Budova.MAZLICEK * CFrame.new(0, 0, -1.4), Budova.PANAK -- mazlicek bliz, at je v okenku velky
	local panak: Model? = nil
	local herec: Scenka.Herec? = nil
	local kdo = "" -- druh a faze, ktere prave stoji v okenku
	local h: UtokShow.Hodiny? = nil
	local pohyby: { { od: number, trva: number, jak: (t: number) -> CFrame } } = {}
	local nalada, naladaOd, naladaTrva = "klid", 0, 0
	local uder, otres = -10, 0
	local bublina: Part? = nil
	local bublinaOd = 0

	-- Cislo nebo slovo nad mistem ve scene. Okenko ma vlastni kameru, proto se poloha pocita rucne.
	local function napis(kde: Vector3, popis: string, barva: Color3)
		local p = zaklad:PointToObjectSpace(kde)
		local f = H / 2 / math.tan(math.rad(FOV / 2)) / math.max(-p.Z, 0.1)
		Styl.vyletet(napisy, math.clamp(W / 2 + p.X * f, 40, W - 40), math.clamp(H / 2 - p.Y * f, 34, H - 20), popis, barva)
	end
	local function sundatBublinu()
		if bublina then
			bublina:Destroy()
			bublina = nil
		end
	end
	local function zastavit()
		local stare = h
		if stare then
			stare.konec = true -- kostky uklidi UtokShow, smycka ukazky skonci sama
			h = nil
		end
		sundatBublinu()
		table.clear(pohyby)
		nalada, naladaTrva, otres, uder = "klid", 0, 0, -10
	end

	local function ukaz(druhId: string, faze: number, level: number, utok: string, uroven: number, trenink: Trenink.Stupne?)
		zastavit()
		if not panak then
			-- Dojo se do okenka postavi az pri prvnim otevreni
			local model = Budova.postavit(pohled, CFrame.identity)
			local nalezeny = model:FindFirstChild("Dummy")
			panak = if nalezeny and nalezeny:IsA("Model") then nalezeny else nil
		end
		local klic = `{druhId}:{faze}`
		if klic ~= kdo then
			if herec then
				herec.model:Destroy()
			end
			herec = Scenka.tvor(pohled, druhId, faze, 2.3 + 0.25 * faze)
			kdo = klic
		end
		local druh, tvor = Druhy.najit(druhId), herec
		if not druh or not tvor then
			return
		end
		local hodiny: UtokShow.Hodiny = { cas = 0, tempo = 1, pospech = 1, stop = 0, konec = false, rodic = pohled }
		h = hodiny
		local od: UtokShow.Strana = { zem = stoji.Position, stred = stoji.Position + Vector3.new(0, tvor.vyska / 2, 0), vyska = tvor.vyska, polomer = tvor.polomer }
		local cil = UkazkaUtoku.panak(panakStoji)
		local barva, zivel = UkazkaUtoku.barva(utok, druh)
		local mezera = (od.zem - cil.zem).Magnitude
		local k: UtokShow.Kontext = {
			h = hodiny, od = od, kam = cil, barva = barva, zivel = zivel,
			skok = math.max(0.8, mezera - od.polomer - cil.polomer + 0.25),
			pohyb = function(trva: number, jak: (t: number) -> CFrame)
				table.insert(pohyby, { od = hodiny.cas, trva = trva, jak = jak })
			end,
			nalada = function(co: string, trva: number)
				nalada, naladaOd, naladaTrva = co, hodiny.cas, trva
			end,
			otres = function(sila: number)
				otres = math.min(1, math.max(otres, sila))
			end,
		}
		local cisla = UkazkaUtoku.cisla(utok, druh, level, uroven, trenink)
		local u = Utoky.najit(utok)
		local hlavaPanaka = cil.zem + Vector3.new(0, 3.2, 0)
		local hlava = od.zem + Vector3.new(0, od.vyska + 0.2, 0)
		local celkem = 0
		for _, zasah in if u then u.zasahy else { 1 } do
			celkem += zasah
		end
		local nasobek, strana = 1, 1
		local function zasah(kolik: number)
			uder = hodiny.cas
			strana = -strana -- rychle rany po sobe: cisla vedle sebe, ne pres sebe
			napis(hlavaPanaka + zaklad.RightVector * 0.55 * strana - Vector3.new(0, 0.5, 0), `-{math.max(1, math.floor(kolik))}`, Styl.BILA)
		end
		local co: Udalosti = {
			zasah = function(i: number)
				local dil = if u then u.zasahy[i] / math.max(celkem, 0.01) else 1
				zasah(cisla.rana * dil * nasobek)
			end,
			horeni = function()
				for _ = 1, Utoky.HORI_TAHU do
					if hodiny.konec then
						return
					end
					UtokShow.strepy(hodiny, cil.stred, cil.zem.Y, { Color3.fromRGB(255, 92, 40), Color3.fromRGB(255, 196, 80) }, 6, 0.4, 3, true)
					zasah(cisla.horeni)
					UtokShow.cekat(hodiny, 0.6)
				end
			end,
			omraceni = function()
				napis(hlavaPanaka, Texty.UTOK_OMRACEN, Styl.BILA)
			end,
			leceni = function()
				UtokShow.krizky(hodiny, od)
				napis(hlava, `+{math.floor(cisla.leceni)}`, UtokEfekt.LECENI)
			end,
			stit = function()
				sundatBublinu()
				local p = Instance.new("Part")
				p.Name = "Shield"
				p.Anchored = true
				p.Shape = Enum.PartType.Ball
				p.Material = Enum.Material.SmoothPlastic
				p.Color = UtokEfekt.STIT
				p.Transparency = 0.62
				p.Size = Vector3.one * 0.1
				p.CFrame = CFrame.new(od.stred)
				p.Parent = pohled
				bublina, bublinaOd = p, hodiny.cas
				napis(hlava, `-{math.floor(cisla.stit * 100 + 0.5)}%`, UtokEfekt.STIT)
			end,
			posila = function()
				UtokShow.vlna(hodiny, od.zem, UtokEfekt.POSILA, 2.6)
				napis(hlava, Texty.BOJ.posila, UtokEfekt.POSILA)
			end,
		}
		task.spawn(function()
			while UtokShow.cekat(hodiny, 0.45) do
				nasobek = 1
				if not UkazkaUtoku.predvest(utok, k, co) then
					return
				end
				if u and u.posila then
					-- Posila je videt az na pristim uderu
					nasobek = cisla.posila
					cisla.rana = UkazkaUtoku.cisla("zakladni", druh, level, 1, trenink).rana
					if not UtokShow.cekat(hodiny, 0.7) or not UtokShow.naraz("zakladni", k, 1, 1) then
						return
					end
					UtokShow.dopad("zakladni", k, 1.5)
					zasah(cisla.rana * nasobek)
				end
				if not UtokShow.cekat(hodiny, 1.5) then
					return
				end
				sundatBublinu()
			end
		end)
	end

	local function krok(dt: number)
		local hodiny, tvor = h, herec
		if not hodiny or not tvor then
			return
		end
		hodiny.cas += math.min(dt, 0.1)
		local ted = hodiny.cas
		local cf = stoji * CFrame.new(0, 0.03 + 0.03 * math.sin(ted * 3.2), 0)
		for i = #pohyby, 1, -1 do
			local p = pohyby[i]
			local t = (ted - p.od) / p.trva
			if t >= 1 then
				table.remove(pohyby, i)
			elseif t >= 0 then
				cf *= p.jak(t)
			end
		end
		local t = ted - naladaOd
		Scenka.hrej(tvor, cf, if t < naladaTrva then Pohyb.nalada(nalada, t) else Pohyb.nalada("klid", ted))
		if panak then
			local d = ted - uder
			panak:PivotTo(panakStoji * (if d < 0.9 then CFrame.Angles(0.4 * math.exp(-4 * d) * math.cos(d * 16), 0, 0) else CFrame.identity))
		end
		if bublina then
			local velikost = (math.max(tvor.vyska, tvor.polomer * 2) * 1.25 + 0.5) * Scenka.pruzne((ted - bublinaOd) / 0.3)
			bublina.Size = Vector3.one * math.max(velikost, 0.1)
			bublina.CFrame = CFrame.new((cf * CFrame.new(0, tvor.vyska / 2, 0)).Position)
		end
		otres = math.max(0, otres - dt * 3)
		local sila = if GuiService.ReducedMotionEnabled then 0 else otres * 0.12
		kamera.CFrame = zaklad * CFrame.new(math.sin(ted * 61) * sila, math.sin(ted * 47) * sila, 0)
	end

	return { ukaz = ukaz, krok = krok, zastavit = zastavit }
end

return UkazkaUtoku
