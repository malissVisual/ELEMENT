--!strict
-- Uklid zon (zadani autora 19. 12.): zonu hrac koupi, uklidi kus po kusu a pak v ni stavi.
-- Kus neporadku uklidi kliknutim kdokoli, kdo u nej stoji: majitel i hrac na navsteve.
-- Pomocnik i majitel za nej dostanou zlato, takze se vyplati zvat hosty i jezdit pomahat.
-- O cene, vzdalenosti, odmene i stavu zony rozhoduje server.
--
-- Stejnou mechanikou se uklizi i zastavene mosty (zadani autora 20. 12., pravidla v Shared.Mosty):
-- usek mostu je jako mala parcela s cedulkou, po uklizeni posledniho useku se odemkne ostrov za mostem.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Krajina = require(ReplicatedStorage.Shared.Krajina)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Ploty = require(ReplicatedStorage.Shared.Ploty)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Budovy = require(script.Parent.Budovy)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Uklid = {}

local MIN_MEZI_KUSY = 0.25 -- sekund mezi dvema uklizenymi kusy jednoho hrace
local REZERVA_DOSAHU = 4 -- postava se mezi kliknutim a zpravou muze kousek pohnout
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local DOBA_PRACE = 2.2 -- jak dlouho hrac drzi vyzvu, nez prekazku odklidi (naradi stihne dva az tri udery)
local DOSAH_VYZVY = 8 -- jak blizko ke stredu prekazky musi postava stat

local posledni: { [Player]: number } = {}
-- Kdo prave pracuje na ktere prekazce. Postava ma po tu dobu atributy Nastroj a PraceCil,
-- podle nich klient (Controllers/Naradi) vytahne naradi a hraje animaci. Jen vzhled.
local pracuje: { [Player]: ProximityPrompt } = {}
-- Na cem a odkdy hrac naposledy zacal drzet. O dobe prace rozhoduje server. Zaznam zustava i po pusteni:
-- HoldEnded muze prijit pred Triggered, podle nej overime, ze drzel dost dlouho.
local zacatek: { [Player]: { vyzva: ProximityPrompt, od: number } } = {}

local function skoncitPraci(kdo: Player, vyzva: ProximityPrompt?)
	if vyzva and pracuje[kdo] ~= vyzva then
		return
	end
	pracuje[kdo] = nil
	local postava = kdo.Character
	if postava then
		postava:SetAttribute("Nastroj", nil)
		postava:SetAttribute("PraceCil", nil)
	end
end

local function zacitPraci(kdo: Player, vyzva: ProximityPrompt, nastroj: string, misto: Vector3)
	local postava = kdo.Character
	if postava then
		pracuje[kdo] = vyzva
		local zaznam = { vyzva = vyzva, od = os.clock() }
		zacatek[kdo] = zaznam
		-- Pojistka: kdyby pusteni vyzvy neprislo (odchod z dosahu, vypadek), naradi se samo schova
		task.delay(DOBA_PRACE + 1.5, function()
			if zacatek[kdo] == zaznam and pracuje[kdo] == vyzva then
				skoncitPraci(kdo, vyzva)
			end
		end)
		postava:SetAttribute("PraceCil", misto)
		postava:SetAttribute("Nastroj", nastroj)
	end
end

local function vyzva(rodic: Instance, akce: string, co: string, drzet: number, dosah: number): ProximityPrompt
	local nova = Instance.new("ProximityPrompt")
	nova.ActionText = akce
	nova.ObjectText = co
	nova.HoldDuration = drzet
	nova.MaxActivationDistance = dosah
	nova.RequiresLineOfSight = false
	nova.Parent = rodic
	return nova
end

local function napis(rodic: BasePart, text: string, velikost: UDim2, vyska: number, barva: Color3): BillboardGui
	local tabule = Instance.new("BillboardGui")
	tabule.Size = velikost
	tabule.StudsOffset = Vector3.new(0, vyska, 0)
	tabule.MaxDistance = 110
	tabule.Parent = rodic
	local popis = Instance.new("TextLabel")
	popis.Size = UDim2.fromScale(1, 1)
	popis.BackgroundTransparency = 1
	popis.FontFace = FONT
	popis.TextScaled = true
	popis.TextColor3 = barva
	popis.Text = text
	popis.Parent = tabule
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Parent = popis
	return tabule
end

-- Kratky napis nad mistem, kde se neco stalo. Vidi ho vsichni okolo.
local function oznamit(misto: Vector3, text: string)
	local kotva = Instance.new("Part")
	kotva.Name = "Reward"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.Position = misto + Vector3.new(0, 6, 0)
	napis(kotva, text, UDim2.fromScale(16, 2.2), 0, Color3.fromRGB(255, 221, 120))
	kotva.Parent = workspace
	Debris:AddItem(kotva, 1.8)
end

-- Konfety nad prave koupenou parcelou. Vidi je vsichni okolo.
local function oslava(misto: Vector3)
	local kotva = Instance.new("Part")
	kotva.Name = "Confetti"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.new(14, 1, 14)
	kotva.Position = misto + Vector3.new(0, 9, 0)
	local barvy = { Color3.fromRGB(255, 221, 120), Color3.fromRGB(255, 120, 150), Color3.fromRGB(120, 226, 255), Color3.fromRGB(150, 230, 120) }
	local zdroje: { ParticleEmitter } = {}
	for _, barva in barvy do
		local konfety = Instance.new("ParticleEmitter")
		konfety.Color = ColorSequence.new(barva)
		konfety.Size = NumberSequence.new(0.7)
		konfety.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) })
		konfety.Lifetime = NumberRange.new(1.4, 2.2)
		konfety.Speed = NumberRange.new(6, 14)
		konfety.SpreadAngle = Vector2.new(180, 180)
		konfety.Acceleration = Vector3.new(0, -14, 0)
		konfety.Rotation = NumberRange.new(0, 360)
		konfety.RotSpeed = NumberRange.new(-220, 220)
		konfety.Rate = 45
		konfety.LightEmission = 0.3
		konfety.EmissionDirection = Enum.NormalId.Top
		konfety.Parent = kotva
		table.insert(zdroje, konfety)
	end
	kotva.Parent = workspace
	task.delay(0.7, function()
		for _, konfety in zdroje do
			konfety.Enabled = false
		end
	end)
	Debris:AddItem(kotva, 3.5)
end

local function koupit(hrac: Player, zona: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(zona) ~= "number" or zona % 1 ~= 0 or zona < 1 or zona > #data.zony then
		return
	end
	local cena = Zony.cena(zona)
	if not cena or not Zony.lzeKoupit(data.zony, zona) or not Data.pridatZlato(hrac, -cena) then
		return
	end
	data.zony[zona] = Zony.PLNA
	Data.zmeneno(hrac)
	Budovy.objevit(hrac) -- ruina, na ktere nic nelezi, se probudi uz koupi parcely
	Tvorove.obnovit(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if ostrov then
		oslava(Zony.stred(ostrov.povrch, zona).Position)
	end
end

-- Kolik ostrovu hrac ma (kazdy ostrov prinasi Zony.NA_OSTROV parcel)
local function ostrovuHrace(data: Data.DataHrace): number
	return math.floor(#data.zony / Zony.NA_OSTROV)
end

-- Koupe useku mostu (jen vyzvou u cedule). Plati, co drive hlidala koupe ostrova: hrac ma mazlicka
-- a ostrovy jdou popořadě; useky se kupuji po jednom a az po uklizeni predchoziho.
local function koupitUsek(hrac: Player, usek: number)
	local data = Tvorove.prijmout(hrac)
	if not data then
		return
	end
	local cena = Mosty.cena(usek)
	if not cena or #data.tvorove == 0 or not Mosty.lzeKoupit(data.mosty, usek, ostrovuHrace(data)) or not Data.pridatZlato(hrac, -cena) then
		return
	end
	data.mosty[usek] = Mosty.PLNA
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if ostrov then
		oslava(Mosty.stred(ostrov.povrch, usek).Position)
	end
end

-- Kde kus lezi: na parcele (pole data.zony) nebo na useku mostu (pole data.mosty).
-- Uklid, odmena i pomoc hosta jsou pro oboje stejne.
type Kde = "zony" | "mosty"

local function uklidit(kdo: Player, ostrov: Ostrovy.Ostrov, kde: Kde, index: number, kus: number, model: Model)
	local majitel = ostrov.vlastnik
	local data = Data.data(majitel)
	if not ostrov.platny or not data or not Data.data(kdo) then
		return
	end
	local ted = os.clock()
	local minule = posledni[kdo]
	if minule and ted - minule < MIN_MEZI_KUSY then
		return
	end
	local postava = kdo.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not clovek or clovek.Health <= 0 then
		return
	end
	local misto = model:GetPivot().Position
	if (postava:GetPivot().Position - misto).Magnitude > DOSAH_VYZVY + REZERVA_DOSAHU then
		return
	end
	local pole = if kde == "mosty" then data.mosty else data.zony
	local stav = pole[index]
	if not stav or not Zony.lezi(stav, kus) then
		return
	end
	posledni[kdo] = ted
	local novy = Zony.bezKusu(stav, kus)
	pole[index] = novy
	Data.zmeneno(majitel)
	local odmena = Config.ZONY.ODMENA
	Data.pridatZlato(kdo, odmena)
	if kdo ~= majitel then
		Data.pridatZlato(majitel, odmena)
	end
	local zprava: string? = if kdo ~= majitel then Texty.pomohl(kdo.DisplayName, odmena) else Texty.odmena(odmena)
	if kde == "zony" then
		if novy == 0 then
			zprava = Texty.ZONA_UKLIZENA
			if Zony.uklizenych(data.zony) % Config.ZONY.GEM_ZA == 0 then
				Data.pridatGemy(majitel, Config.GEMY.ZA_ZONU) -- kazda treti uklizena parcela
			end
		end
	elseif novy == 0 then
		zprava = Texty.USEK_UKLIZEN
		-- Posledni usek: ostrov za mostem je majitele, stejne jako by ho drive koupil (pribudou jeho parcely)
		local cil = Mosty.ostrov(index)
		if Mosty.hotovy(data.mosty, cil) and ostrovuHrace(data) == cil - 1 then
			Zony.pridatOstrov(data.zony)
			oslava(misto)
			-- Jen na pohled: velky napis nad novym ostrovem a majiteli prulet kamery (Controllers/NovyOstrov).
			-- Nahrazuje maly napis nad poslednim kusem.
			zprava = nil
			Sit.zprava("Odemceno"):FireAllClients({
				majitel = majitel.UserId,
				ostrov = majitel:GetAttribute("Ostrov"),
				cislo = cil,
				povrch = ostrov.povrch,
			})
		end
	end
	if zprava then
		oznamit(misto, zprava)
	end
	if kde == "zony" then
		Budovy.objevit(majitel) -- posledni kus na ruine nebo pred jejimi dvermi: arena nebo chovna se probudi
	end
	Tvorove.obnovit(majitel)
	if kdo ~= majitel then
		Tvorove.obnovit(kdo) -- at pomocnik hned vidi sve zlato ve stavu
	end
end

-- Potok tece k druhemu kusu potoka v teze parcele (kdyz tam je), at dva kusy tvori jeden tok.
-- Zavisi jen na druzich kusu, ne na tom, jestli soused jeste lezi: potok vypada po kazdem postaveni stejne.
local function sousedPotoka(povrch: CFrame, zona: number, kus: number, cisloOstrova: number): Vector3?
	if not Prekazky.potok(Prekazky.druh(zona, kus), cisloOstrova) then
		return nil
	end
	for jiny = 1, Zony.KUSU do
		if jiny ~= kus and Prekazky.potok(Prekazky.druh(zona, jiny), cisloOstrova) then
			return Zony.kus(povrch, zona, jiny).Position
		end
	end
	return nil
end

-- Jedna prekazka na parcele nebo na moste. biom = ostrov, podle ktereho vypada a jmenuje se.
-- aktivni = misto je koupene a kus jde odklidit: dostane vyzvu k praci.
local function prekazka(rodic: Instance, ostrov: Ostrovy.Ostrov, kde: Kde, index: number, kus: number, misto: CFrame, druh: number, biom: number, soused: Vector3?, aktivni: boolean)
	local popis = Prekazky.popis(druh, biom)
	local vec = Prekazky.postavit(rodic, misto, druh, biom, soused, kde == "mosty")
	vec.Name = "Junk_" .. kus
	if not aktivni or not vec.PrimaryPart then
		return
	end
	-- Neviditelny kvadr uprostred prekazky nese vyzvu: hrac k ni prijde a drzi E (na dotyku prst),
	-- postava mezitim pracuje naradim. Uklid se zapocita az po dodrzeni.
	local zasah = Instance.new("Part")
	zasah.Name = "Hit"
	zasah.Anchored = true
	zasah.CanCollide = false
	zasah.CanTouch = false
	zasah.CanQuery = false
	zasah.Transparency = 1
	zasah.Size = Vector3.new(2, 2, 2)
	zasah.CFrame = misto * CFrame.new(0, 2.5, 0)
	zasah:SetAttribute("Nastroj", popis.nastroj)
	zasah:AddTag(Prekazky.STITEK)
	zasah.Parent = vec
	local prace = vyzva(zasah, (Texty.PRACE :: { [string]: string })[popis.nastroj], popis.jmeno, DOBA_PRACE, DOSAH_VYZVY)
	prace.Name = "Work"
	prace.PromptButtonHoldBegan:Connect(function(kdo: Player)
		zacitPraci(kdo, prace, popis.nastroj, misto.Position)
	end)
	prace.PromptButtonHoldEnded:Connect(function(kdo: Player)
		skoncitPraci(kdo, prace)
	end)
	prace.Triggered:Connect(function(kdo: Player)
		-- Klient hlasi dodrzeni sam, proto dobu prace overime tady
		local drzel = zacatek[kdo]
		zacatek[kdo] = nil
		skoncitPraci(kdo, prace)
		if drzel and drzel.vyzva == prace and os.clock() - drzel.od >= DOBA_PRACE - 0.35 then
			uklidit(kdo, ostrov, kde, index, kus, vec)
		end
	end)
	prace.Destroying:Connect(function()
		for kdo, jeho in pracuje do
			if jeho == prace then
				skoncitPraci(kdo, prace)
			end
		end
	end)
end

-- Cedule s cenou u parcely nebo useku mostu. kupovat = da se koupit hned: velky napis a vyzva,
-- jinak maly napis, ktery se vidi jen zblizka. Kupuje jen majitel ostrova.
local function cedule(rodic: Instance, misto: CFrame, ostrov: Ostrovy.Ostrov, kupovat: boolean, text: string, akce: string, cena: number, koupe: (kdo: Player) -> (), sirka: number?)
	local kul = Krajina.cedule(rodic, misto, sirka)
	if not kupovat then
		-- Zamcenych mist je vic, jejich napis je mensi a vidi se jen zblizka
		napis(kul, text, UDim2.fromScale(10, 2.4), 4.8, Color3.fromRGB(220, 220, 220)).MaxDistance = 55
		return
	end
	napis(kul, text, UDim2.fromScale(15, 3.4), 5.2, Color3.new(1, 1, 1))
	local nakup = vyzva(kul, akce, Texty.cenaParcely(cena), 0.6, 12)
	nakup.Name = "Buy"
	nakup:SetAttribute("Majitel", ostrov.vlastnik.UserId) -- klient hosta si vyzvu schova
	nakup.Triggered:Connect(function(kdo: Player)
		if kdo == ostrov.vlastnik then
			koupe(kdo)
		end
	end)
end

-- Stoji uz misto (parcela nebo usek mostu) tak, jak ma? Kdyz jen ubyly kusy, zbytek nechame stat,
-- at druhemu hraci nezmizi vyzva pod rukama. Vraci true, kdyz neni co stavet.
local function zustava(slozka: Instance, jmeno: string, stav: number, kupovat: boolean, kusu: number): boolean
	local minula = slozka:FindFirstChild(jmeno)
	if minula then
		local minuly = minula:GetAttribute("Stav")
		if minuly == stav and minula:GetAttribute("Kupovat") == kupovat then
			return true
		end
		if typeof(minuly) == "number" and minuly > 0 and stav > 0 and bit32.band(stav, bit32.bnot(minuly)) == 0 then
			for kus = 1, kusu do
				local vec = minula:FindFirstChild("Junk_" .. kus)
				if vec and not Zony.lezi(stav, kus) then
					vec:Destroy()
				end
			end
			minula:SetAttribute("Stav", stav)
			return true
		end
		minula:Destroy()
	end
	return stav == 0
end

-- Mosty: mostovka stoji k ostrovum, ktere hrac ma, a k prvnimu dalsimu; ten je za mostem videt jako
-- nepruchozi nahled. Useky mostu k dalsimu ostrovu jsou zavalene, dokud je hrac nekoupi a neuklidi.
local function postavitMosty(data: Data.DataHrace, ostrov: Ostrovy.Ostrov, slozka: Instance)
	local ostrovu = ostrovuHrace(data)
	for o = 2, #Config.OSTROVY do
		local mostovka = slozka:FindFirstChild("Deck_" .. o)
		if o <= ostrovu + 1 and not mostovka then
			local nova = Instance.new("Model")
			nova.Name = "Deck_" .. o
			Krajina.most(ostrov.povrch, o, nova)
			nova.Parent = slozka
		elseif o > ostrovu + 1 and mostovka then
			mostovka:Destroy()
		end
		local nahled = slozka:FindFirstChild("Preview_" .. o)
		if o == ostrovu + 1 and not nahled then
			local novy = Krajina.ostrov(ostrov.povrch, o, true)
			novy.Name = "Preview_" .. o
			novy.Parent = slozka
		elseif o ~= ostrovu + 1 and nahled then
			nahled:Destroy()
		end
	end
	local povrch = ostrov.povrch
	for usek, ulozeny in data.mosty do
		local cil = Mosty.ostrov(usek)
		-- Most k ostrovu, ktery hrac ma, je cisty; most az za dalsim ostrovem jeste nestoji
		local stav = if cil == ostrovu + 1 then ulozeny else 0
		local kupovat = stav == -1 and #data.tvorove > 0 and Mosty.lzeKoupit(data.mosty, usek, ostrovu)
		local jmeno = "Bridge_" .. usek
		if zustava(slozka, jmeno, stav, kupovat, Mosty.KUSU) then
			continue
		end
		local model = Instance.new("Folder")
		model.Name = jmeno
		model:SetAttribute("Stav", stav)
		model:SetAttribute("Kupovat", kupovat)
		for kus = 1, Mosty.KUSU do
			if stav == -1 or Zony.lezi(stav, kus) then
				prekazka(model, ostrov, "mosty", usek, kus, Mosty.kus(povrch, usek, kus), Mosty.druh(usek, kus), cil, nil, stav > 0)
			end
		end
		-- Dal se neprojde: nekoupeny usek je zavreny cely (ani z plaze a z vody se na nej neda vylezt),
		-- koupeny ma zed az na konci
		local zabrana = Instance.new("Part")
		zabrana.Name = "Wall"
		zabrana.Anchored = true
		zabrana.Transparency = 1
		zabrana.CanTouch = false
		zabrana.CanQuery = false
		zabrana.CastShadow = false
		local stredZabrany, delka = Mosty.zabrana(povrch, usek, stav > 0)
		zabrana.Size = Vector3.new(Mosty.SIRKA + 3, 60, delka)
		zabrana.CFrame = stredZabrany * CFrame.new(0, 24, 0)
		zabrana.Parent = model
		if stav == -1 then
			local cena = Mosty.cena(usek) or 0
			local poradi = Mosty.poradi(usek)
			local text = if kupovat then Texty.usekNaProdej(cena, Config.OSTROVY[cil].jmeno)
				elseif poradi == 1 and #data.tvorove == 0 then Texty.usekBezTvora(cena)
				else Texty.usekZamceny(cena)
			local misto = Mosty.cedule(povrch, usek)
			cedule(model, misto, ostrov, kupovat, text, Texty.KOUPIT_USEK, cena, function(kdo: Player)
				koupitUsek(kdo, usek)
			end, 4)
			-- Provaz s praporky pres most, stejny jako kolem parcely na prodej
			local pres, pul = Mosty.provaz(povrch, usek)
			Ploty.cara(model, pres, { Vector2.new(-pul, 0), Vector2.new(pul, 0) }, Ploty.PROVAZ, false, false, { true, true })
		end
		model.Parent = slozka
	end
end

-- Neporadek a cedule na ostrove. Zona se prestavi jen tehdy, kdyz se jeji stav zmenil.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local slozka = ostrov.obsah:FindFirstChild("Zones")
	if not slozka then
		local nova = Instance.new("Folder")
		nova.Name = "Zones"
		nova.Parent = ostrov.obsah
		slozka = nova
	end
	assert(slozka)
	for zona, stav in data.zony do
		local jmeno = "Zone_" .. zona
		-- Koupit jde jen dalsi parcela v poradi: ta ma u cedule vyzvu, ostatni jsou jen ohrazene
		local kupovat = stav == -1 and Zony.lzeKoupit(data.zony, zona)
		if zustava(slozka, jmeno, stav, kupovat, Zony.KUSU) then
			continue
		end
		local model = Instance.new("Folder")
		model.Name = jmeno
		model:SetAttribute("Stav", stav)
		model:SetAttribute("Kupovat", kupovat)
		local cisloOstrova = Zony.ostrov(zona)
		for kus = 1, Zony.KUSU do
			if stav == -1 or Zony.lezi(stav, kus) then
				local soused = sousedPotoka(ostrov.povrch, zona, kus, cisloOstrova)
				prekazka(model, ostrov, "zony", zona, kus, Zony.kus(ostrov.povrch, zona, kus), Prekazky.druh(zona, kus), cisloOstrova, soused, stav > 0)
			end
		end
		if stav == -1 then
			-- Parcela na prodej: provaz s praporky v rozich a cedule s cenou u cesty.
			-- Majitel k ceduli prijde a koupi ji vyzvou.
			local cena = Zony.cena(zona) or 0
			local text = if kupovat then Texty.zonaNaProdej(cena) else Texty.zonaZamcena(cena)
			-- Parcela s neobjevenou ruinou to ma na ceduli: hrac vi, proc si ji koupit (N8)
			for _, typ in Stavby.TYPY_RUIN do
				if Stavby.zonaRuiny(data :: any, typ) == zona then
					text = Texty.zonaSRuinou(cena, kupovat)
				end
			end
			cedule(model, Zony.cedule(ostrov.povrch, zona), ostrov, kupovat, text, Texty.KOUPIT_PARCELU, cena, function(kdo: Player)
				koupit(kdo, zona)
			end)
			local _, strana, uvnitr, z0, z1 = Zony.parcela(zona)
			Ploty.parcela(model, Pozemky.stred(ostrov.povrch, cisloOstrova), cisloOstrova, z0 + 0.75, z1 - 0.75, strana, uvnitr, Ploty.PROVAZ)
		end
		model.Parent = slozka
	end
	-- Plot kolem dalsich ostrovu hrace (domovsky ho ma od zacatku ze Svet.postavitOstrov)
	local ostrovu = ostrovuHrace(data)
	for o = 2, #Config.OSTROVY do
		local jmeno = "Fence_" .. o
		local stary = slozka:FindFirstChild(jmeno)
		if o <= ostrovu and not stary then
			local mezery = if o < #Config.OSTROVY then { 0, 180 } else { 180 } -- mosty
			Ploty.obvod(slozka, Pozemky.stred(ostrov.povrch, o), o, Ploty.OSTROVY[o] or Ploty.OSTROVY[1], mezery).Name = jmeno
		elseif o > ostrovu and stary then
			stary:Destroy()
		end
	end
	-- Zony, ktere profil uz nema (zkusebni profil s mene ostrovy)
	for _, prvek in slozka:GetChildren() do
		local cislo = tonumber(prvek.Name:match("^Zone_(%d+)$"))
		if cislo and cislo > #data.zony then
			prvek:Destroy()
		end
	end
	postavitMosty(data, ostrov, slozka)
end

-- Jen pro zkouseni ve Studiu (system Test): uklidi kus stejnou cestou jako kliknuti,
-- vcetne kontroly vzdalenosti. majitel = na cim ostrove kus lezi. naMoste = `zona` je cislo useku mostu.
function Uklid.zkusebne(kdo: Player, majitel: Player, zona: number, kus: number, naMoste: boolean?): boolean
	local ostrov = Ostrovy.ostrovHrace(majitel)
	local slozka = ostrov and ostrov.obsah:FindFirstChild("Zones")
	local model = slozka and slozka:FindFirstChild((if naMoste then "Bridge_" else "Zone_") .. zona)
	local vec = model and model:FindFirstChild("Junk_" .. kus)
	if not RunService:IsStudio() or not ostrov or not vec or not vec:IsA("Model") or not vec:FindFirstChild("Hit") then
		return false
	end
	local data = Data.data(majitel)
	if not data then
		return false
	end
	local kde: Kde = if naMoste then "mosty" else "zony"
	local pole = if naMoste then data.mosty else data.zony
	local pred = pole[zona]
	uklidit(kdo, ostrov, kde, zona, kus, vec)
	return pole[zona] ~= pred
end

function Uklid.start()
	Tvorove.pridatStavitele(postavit)
	Sit.zprava("Zona").OnServerEvent:Connect(koupit)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		posledni[hrac] = nil
		pracuje[hrac] = nil
		zacatek[hrac] = nil
	end)
	-- Kdo uz ma nactena data i ostrov, dostane neporadek hned
	for _, hrac in Players:GetPlayers() do
		if Data.data(hrac) then
			Tvorove.obnovit(hrac)
		end
	end
end

return Uklid
