--!strict
-- Pohyby ozdob (zadani autora 20. 12.: vizualni stranka). Ozdoby stavi server a stoji nehybne,
-- tady se jen mistne hybou: vetrnik v Air habitatu se toci, ohynky poskakuji, krystaly pulzuji,
-- plameny v arene hori, srdce nad hnizdem chovny se vznaseji,
-- vodotrysk tryska, lekniny a kvety u plotu se kyvaji, oblacky nad plotem se vznaseji a lucerny blikaji.
-- Nic se nevytvari ani neposila na server, kolize a klikani zustavaji, jak je server nastavil.
--
-- Rozpocet: nejvys 60 dilu najednou (nejblizsi do 70 studu od postavy) a jedno spojeni (PreRender).
-- Seznam se obnovuje jednou za 2 s. Puvodni CFrame, velikost, barvu a jas si pamatujeme a pohyb
-- pocitame vzdy od nich. Kdyz dil vypadne ze seznamu, vrati se do puvodniho stavu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)

local DenNoc = require(script.Parent.DenNoc)

local Pohyby = {}

local hrac = Players.LocalPlayer

local DOSAH = 70 -- dal od postavy se nic nehybe
local NEJVIC = 60 -- kolik dilu se hybe najednou
local PREHLED = 2 -- jak casto se seznam dilu obnovi (sekundy)
local NAD_PLOTEM = 2.8 -- oblacek aspon tak vysoko nad podlahou habitatu visi nad plotem (ty na zemi stoji)
local BILA = Color3.new(1, 1, 1)
local DVE_PI = math.pi * 2

-- Ozdoby habitatu (Krajina.ozdobyHabitatu): prime deti modelu Home. Sada HomeKit ma stejna jmena
-- o uroven hloub ve vlastnim modelu, mazlicci take, tech se to netyka.
local V_HABITATU: { [string]: string } = {
	Blade = "vetrnik",
	Hub = "vetrnik",
	Flame = "plamen",
	Crystal = "krystal",
	Jet = "proud",
	Spray = "trist",
	Lily = "leknin",
	Cloud = "oblak",
}
-- Ozdoby ostrova (Shared.Ozdoby): prime deti Dekorace a modelu dalsich ostrovu
local NA_OSTROVE: { [string]: string } = {
	Bloom = "kvet",
	Lamp = "lampa",
}

type Zaznam = {
	dil: BasePart,
	druh: string,
	cf: CFrame, -- puvodni stav, od ktereho se pohyb pocita
	velikost: Vector3,
	barva: Color3,
	svetlo: PointLight?,
	jas: number,
	dosah: number,
	faze: number,
	prehled: number, -- cislo prehledu, ve kterem byl dil naposled vybran
}

type Kandidat = {
	dil: BasePart,
	druh: string,
	faze: number,
	dal: number,
}

local zaznamy: { [BasePart]: Zaznam } = {}
local kandidati: { Kandidat } = {}
local cisloPrehledu = 0
local odPrehledu = PREHLED
local bezi = false

local function kandidat(dil: BasePart, druh: string, faze: number, kde: Vector3)
	local dal = (dil.Position - kde).Magnitude
	if dal <= DOSAH then
		table.insert(kandidati, { dil = dil, druh = druh, faze = faze, dal = dal })
	end
end

local function ozdobyOstrova(zdroj: Instance, kde: Vector3)
	for _, d in zdroj:GetChildren() do
		local druh = NA_OSTROVE[d.Name]
		if druh and d:IsA("BasePart") then
			local p = d :: BasePart
			-- Kazdy kvet a lucerna maji vlastni fazi podle mista, at se nehybou vsechny stejne
			kandidat(p, druh, (p.Position.X * 0.37 + p.Position.Z * 0.61) % DVE_PI, kde)
		end
	end
end

local function ozdobyHabitatu(domov: Instance, kde: Vector3)
	local zaklad = domov:FindFirstChild("Base")
	if not zaklad or not zaklad:IsA("BasePart") then
		return
	end
	local stred = (zaklad :: BasePart).Position
	if (stred - kde).Magnitude > DOSAH + 20 then
		return
	end
	local fazeDomu = (stred.X * 0.13 + stred.Z * 0.29) % DVE_PI
	local poradi = 0
	for _, d in domov:GetChildren() do
		local druh = V_HABITATU[d.Name]
		if druh and d:IsA("BasePart") then
			local p = d :: BasePart
			if druh == "oblak" and p.Position.Y - stred.Y < NAD_PLOTEM then
				continue
			end
			poradi += 1
			-- Lopatky a stred vetrniku se musi tocit spolu, stejne tak proud a trist vodotrysku
			local spolu = druh == "vetrnik" or druh == "proud" or druh == "trist"
			kandidat(p, druh, if spolu then fazeDomu else fazeDomu + poradi * 1.7, kde)
		end
	end
end

-- Budovy hrace (20. 12.): plameny v miskach areny, srdce na lucerne chovny a stav chovny
-- (Chovna.obsadit): srdce nad hnizdem se vznaseji, jiskry kolem hotoveho vejce poskakuji.
local function ozdobyBudovy(budova: Instance, kde: Vector3)
	if not budova:IsA("Model") then
		return
	end
	local stred = (budova :: Model):GetPivot().Position
	if (stred - kde).Magnitude > DOSAH + 20 then
		return
	end
	local faze = (stred.X * 0.17 + stred.Z * 0.23) % DVE_PI
	if budova.Name == "Arena" then
		local poradi = 0
		for _, d in budova:GetChildren() do
			if d.Name == "ArenaFlame" and d:IsA("BasePart") then
				poradi += 1
				kandidat(d :: BasePart, "plamen", faze + poradi * 1.7, kde)
			end
		end
		return
	end
	-- Chovna: svitici srdce na lucerne jen pulzuje
	for _, d in budova:GetChildren() do
		if d.Name == "Heart" and d:IsA("BasePart") and (d :: BasePart).Material == Enum.Material.Neon then
			kandidat(d :: BasePart, "krystal", faze, kde)
		end
	end
	local stav = budova:FindFirstChild("State")
	if not stav then
		return
	end
	local srdci, jisker = 0, 0
	for _, d in stav:GetChildren() do
		if not d:IsA("BasePart") then
			continue
		end
		if d.Name == "Heart" then
			-- Srdce je ze tri dilu za sebou, vsechny tri se musi hybat spolu
			kandidat(d :: BasePart, "srdce", faze + math.floor(srdci / 3) * 2.1, kde)
			srdci += 1
		elseif d.Name == "Sparkle" then
			jisker += 1
			kandidat(d :: BasePart, "jiskra", faze + jisker * 1.6, kde)
		end
	end
end

-- Vrati dil do stavu, ve kterem ho postavil server
local function vratit(z: Zaznam)
	if not z.dil:IsDescendantOf(workspace) then
		return
	end
	if z.druh == "lampa" then
		local svetlo = z.svetlo
		if svetlo and svetlo.Parent == z.dil then
			svetlo.Brightness = z.jas
			svetlo.Range = z.dosah
		end
		return
	end
	z.dil.CFrame = z.cf
	z.dil.Size = z.velikost
	z.dil.Color = z.barva
end

local function prehled(kde: Vector3)
	cisloPrehledu += 1
	table.clear(kandidati)
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if ostrovy then
		local nejdelsi = Pozemky.NEJDAL
		for _, model in ostrovy:GetChildren() do
			if not model:IsA("Model") then
				continue
			end
			-- Model ostrova ma pivot ve stredu na urovni travy (Svet.postavitOstrov)
			local povrch = (model :: Model):GetPivot()
			if (povrch.Position - kde).Magnitude > nejdelsi + Obrys.S_PLAZI + DOSAH then
				continue
			end
			-- Kvety a lucerny: domovsky ostrov je ma v Dekorace, dalsi ostrovy ve svem modelu
			local dalsi = model:FindFirstChild("Islands")
			for i, popis in Config.OSTROVY do
				local zdroj: Instance? = nil
				if i == 1 then
					zdroj = model:FindFirstChild("Dekorace")
				elseif dalsi then
					zdroj = dalsi:FindFirstChild(popis.jmeno)
				end
				if zdroj then
					local stred = Pozemky.stred(povrch, i)
					if (stred.Position - kde).Magnitude <= Obrys.S_PLAZI + DOSAH then
						ozdobyOstrova(zdroj, kde)
					end
				end
			end
			-- Habitaty hrace: Obsah.Habitat_<id>.Home
			local obsah = model:FindFirstChild("Obsah")
			if obsah then
				for _, slozka in obsah:GetChildren() do
					if string.sub(slozka.Name, 1, 8) == "Habitat_" then
						local domov = slozka:FindFirstChild("Home")
						if domov then
							ozdobyHabitatu(domov, kde)
						end
					elseif slozka.Name == "Arena" or slozka.Name == "BreedingDen" then
						ozdobyBudovy(slozka, kde)
					end
				end
			end
		end
	end
	-- Kdyz je jich moc, hybou se ty nejblizsi
	if #kandidati > NEJVIC then
		table.sort(kandidati, function(a: Kandidat, b: Kandidat): boolean
			return a.dal < b.dal
		end)
	end
	for i = 1, math.min(#kandidati, NEJVIC) do
		local k = kandidati[i]
		local z = zaznamy[k.dil]
		if z then
			z.prehled = cisloPrehledu
		else
			local dil = k.dil
			local svetlo: PointLight? = nil
			if k.druh == "lampa" then
				svetlo = dil:FindFirstChildOfClass("PointLight")
			end
			zaznamy[dil] = {
				dil = dil,
				druh = k.druh,
				cf = dil.CFrame,
				velikost = dil.Size,
				barva = dil.Color,
				svetlo = svetlo,
				jas = if svetlo then svetlo.Brightness else 0,
				dosah = if svetlo then svetlo.Range else 0,
				faze = k.faze,
				prehled = cisloPrehledu,
			}
		end
	end
	table.clear(kandidati)
	-- Co v tomhle prehledu vybrano nebylo (je daleko, nebo se neveslo), vrati se na misto
	for dil, z in zaznamy do
		if z.prehled ~= cisloPrehledu then
			vratit(z)
			zaznamy[dil] = nil
		end
	end
end

local function hybat(z: Zaznam, ted: number)
	local dil = z.dil
	local druh = z.druh
	local f = z.faze
	if druh == "vetrnik" then
		-- Lopatky i stred se toci kolem sve mistni osy Z, vsechny o stejny uhel
		dil.CFrame = z.cf * CFrame.Angles(0, 0, (ted * 1.6 + f) % DVE_PI)
	elseif druh == "plamen" then
		-- Ohynek roste a klesa od sve spodni hrany, poskakuje a natace se
		local m = 1 + 0.16 * math.sin(ted * 9 + f) + 0.06 * math.sin(ted * 23 + f * 2)
		local skok = 0.1 + 0.1 * math.sin(ted * 5.5 + f * 3)
		-- Pri souboji (v arene stoji podoby bojovniku, model Fight) hori ohne vys a divoceji
		local rodic = dil.Parent
		if rodic and rodic.Name == "Arena" and rodic:FindFirstChild("Fight") then
			local vys = m * (1.65 + 0.3 * math.sin(ted * 14 + f))
			m *= 1.12
			dil.Size = Vector3.new(z.velikost.X * m, z.velikost.Y * vys, z.velikost.Z * m)
			dil.CFrame = z.cf * CFrame.new(0, skok + z.velikost.Y * (vys - 1) / 2, 0) * CFrame.Angles(0, 0.6 * math.sin(ted * 5 + f), 0)
			return
		end
		dil.Size = z.velikost * m
		dil.CFrame = z.cf * CFrame.new(0, skok + z.velikost.Y * (m - 1) / 2, 0) * CFrame.Angles(0, 0.35 * math.sin(ted * 3 + f), 0)
	elseif druh == "krystal" then
		local s = math.sin(ted * 1.5 + f)
		dil.Size = z.velikost * (1 + 0.04 * s)
		dil.Color = z.barva:Lerp(BILA, 0.09 * (1 + s))
	elseif druh == "proud" then
		-- Proud vodotrysku se natahuje nahoru, spodek zustava na kameni
		local m = 1 + 0.12 * math.sin(ted * 4 + f)
		dil.Size = Vector3.new(z.velikost.X, z.velikost.Y * m, z.velikost.Z)
		dil.CFrame = z.cf * CFrame.new(0, z.velikost.Y * (m - 1) / 2, 0)
	elseif druh == "trist" then
		-- Trist lezi na vrsku proudu (proud je vysoky 2 a trist siroka 1,2 v meritku kulisy) a rozsiruje se
		local vyskaProudu = z.velikost.X / 1.2 * 2
		local sirka = 1 + 0.18 * math.sin(ted * 4 + f + 1.2)
		dil.Size = Vector3.new(z.velikost.X * sirka, z.velikost.Y, z.velikost.Z * sirka)
		dil.CFrame = z.cf * CFrame.new(0, vyskaProudu * 0.12 * math.sin(ted * 4 + f), 0)
	elseif druh == "leknin" then
		dil.CFrame = z.cf * CFrame.Angles(0.05 * math.sin(ted * 1.3 + f), 0, 0.05 * math.sin(ted * 1.7 + f * 1.3))
	elseif druh == "oblak" then
		-- Jen kousek, at oblacek nenarazi do lopatky vetrniku ani do hvezdicky nad sebou
		dil.CFrame = z.cf + Vector3.new(0, 0.14 * math.sin(ted * 0.9 + f), 0)
	elseif druh == "srdce" then
		-- Srdce nad hnizdem chovny stoupa a klesa; velikost se nemeni, at drzi tvar ze tri dilu
		dil.CFrame = z.cf + Vector3.new(0, 0.32 * math.sin(ted * 1.7 + f), 0)
	elseif druh == "jiskra" then
		local s = math.sin(ted * 5 + f)
		dil.Size = z.velikost * (1 + 0.3 * s)
		dil.CFrame = z.cf + Vector3.new(0, 0.28 * math.sin(ted * 2.6 + f), 0)
	elseif druh == "kvet" then
		dil.CFrame = z.cf * CFrame.Angles(0.12 * math.sin(ted * 1.4 + f), 0, 0.1 * math.sin(ted * 1.1 + f * 1.7))
	elseif druh == "lampa" then
		local svetlo = z.svetlo
		if svetlo then
			-- Vecer sviti lucerny silneji a dal (DenNoc.noc)
			local noc = DenNoc.noc()
			svetlo.Brightness = z.jas * (1 + 1.4 * noc) * (1 + 0.14 * math.sin(ted * 1.9 + f) + 0.05 * math.sin(ted * 6.3 + f * 2))
			svetlo.Range = z.dosah * (1 + 0.8 * noc)
		end
	end
end

local function uklid()
	for dil, z in zaznamy do
		vratit(z)
		zaznamy[dil] = nil
	end
	odPrehledu = PREHLED -- az se postava vrati, rozhledne se hned
end

local function krok(dt: number)
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if not koren or not koren:IsA("BasePart") then
		-- Bez postavy se nic nehybe a vsechno stoji, jak to postavil server
		if next(zaznamy) ~= nil then
			uklid()
		end
		return
	end
	odPrehledu += math.min(dt, 0.1)
	if odPrehledu >= PREHLED then
		odPrehledu = 0
		prehled((koren :: BasePart).Position)
	end
	local ted = os.clock()
	for dil, z in zaznamy do
		-- Habitat se pri zmene stavi cely znovu, stary dil mezitim zmizi
		if dil:IsDescendantOf(workspace) then
			hybat(z, ted)
		else
			zaznamy[dil] = nil
		end
	end
end

function Pohyby.start()
	if bezi then
		return
	end
	bezi = true
	RunService.PreRender:Connect(krok)
end

return Pohyby
