--!strict
-- Uklid zon (zadani autora 19. 12.): zonu hrac koupi, uklidi kus po kusu a pak v ni stavi.
-- Kus neporadku uklidi kliknutim kdokoli, kdo u nej stoji: majitel i hrac na navsteve.
-- Pomocnik i majitel za nej dostanou zlato, takze se vyplati zvat hosty i jezdit pomahat.
-- O cene, vzdalenosti, odmene i stavu zony rozhoduje server.
--
-- Tady se take stavi mosty z rozcesti (napad autora N2, pravidla v Shared.Mosty): usek mostu hrac zaplati
-- u cedule a ten hned stoji; po poslednim useku se odemkne ostrov za mostem.
local CollectionService = game:GetService("CollectionService")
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
local Poklady = require(script.Parent.Poklady)
local Partak = require(script.Parent.Partak)
local Tvorove = require(script.Parent.Tvorove)
local Ukoly = require(script.Parent.Ukoly)

local Uklid = {}

local MIN_MEZI_KUSY = 0.25 -- sekund mezi dvema uklizenymi kusy jednoho hrace
local REZERVA_DOSAHU = 4 -- postava se mezi kliknutim a zpravou muze kousek pohnout
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local DOSAH_VYZVY = 8 -- jak blizko ke stredu prekazky musi postava stat
-- Uklid po krocich (zadani autora 24. 12.: "kopu na jedne strane, pak musim prejit na druhou stranu").
-- Prvni krok se dela odkudkoli. Dalsi je vzdy na jine strane: `strany` = o kolik stupnu dal od mista, kde hrac
-- pracoval naposledy. doba = sekund drzeni na jeden krok.
type Postup = { doba: number, strany: { number } }
local POSTUPY: { [string]: Postup } = {
	krumpac = { doba = 1.2, strany = { 180, 90 } }, -- z jedne strany, zezadu a nakonec z boku
	sekera = { doba = 1.5, strany = { 180 } }, -- zasek a protejsi strana, pak strom spadne
	lopata = { doba = 1, strany = { 120, 120 } }, -- tri mista kolem dokola
}
local OD_STREDU = 4.6 -- jak daleko od stredu prekazky lezi misto dalsiho kroku
local DOSAH_KROKU = 4.5 -- k mistu dalsiho kroku musi hrac opravdu prejit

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

local function zacitPraci(kdo: Player, vyzva: ProximityPrompt, nastroj: string, misto: Vector3, doba: number)
	local postava = kdo.Character
	if postava then
		pracuje[kdo] = vyzva
		local zaznam = { vyzva = vyzva, od = os.clock() }
		zacatek[kdo] = zaznam
		-- Pojistka: kdyby pusteni vyzvy neprislo (odchod z dosahu, vypadek), naradi se samo schova
		task.delay(doba + 1.5, function()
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

-- Proc hrac dalsi usek mostu postavit nesmi: text na ceduli. nil = smi.
-- Most se stavi az s prvnim mazlickem a s celym koupenym Farmlandem (napad autora N2: „az odemknu cely
-- Farmland, vyberu si, na ktery ostrov pujdu"); rozestaveny most se dostavi i bez toho.
local function coBraniUseku(data: Data.DataHrace, usek: number): string?
	local cena = Mosty.cena(usek) or 0
	local cil = Mosty.ostrov(usek)
	local popis = Config.OSTROVY[cil]
	if #data.tvorove == 0 then
		return Texty.usekBezTvora(cena)
	end
	if Mosty.uklizeno(data.mosty, cil) == 0 then
		local zbyva = 0
		for zona = 1, Zony.NA_OSTROV do
			if not Zony.koupena(data.zony, zona) then
				zbyva += 1
			end
		end
		if zbyva > 0 then
			return Texty.usekPoFarmlandu(popis.jmeno, zbyva)
		end
	end
	return nil
end

-- Koupe useku mostu (jen vyzvou u cedule). Usek po zaplaceni hned stoji, prkna si klient jen na pohled
-- poklada jedno po druhem (Controllers/MostStavba). Po poslednim useku je ostrov za mostem majitele.
local function postavitUsek(hrac: Player, data: Data.DataHrace, usek: number)
	local cena = Mosty.cena(usek)
	-- Stavi se most ke kazdemu ostrovu, ktery hrac jeste nema: na rozcesti si vybira, kam pujde driv
	if not cena or not Mosty.lzeKoupit(data.mosty, usek, data.zony) or coBraniUseku(data, usek) ~= nil or not Data.pridatZlato(hrac, -cena) then
		return
	end
	data.mosty[usek] = 0
	local cil = Mosty.ostrov(usek)
	local odemceno = Mosty.hotovy(data.mosty, cil) and not Stavby.ma(data.zony, cil)
	if odemceno then
		Zony.datOstrov(data.zony, cil) -- parcely noveho ostrova jsou v cene mostu
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if not ostrov then
		return
	end
	local misto = Mosty.stred(ostrov.povrch, usek).Position
	oslava(misto)
	if odemceno then
		-- Jen na pohled: velky napis nad novym ostrovem a majiteli prulet kamery (Controllers/NovyOstrov)
		Sit.zprava("Odemceno"):FireAllClients({
			majitel = hrac.UserId,
			ostrov = hrac:GetAttribute("Ostrov"),
			cislo = cil,
			povrch = ostrov.povrch,
		})
	else
		oznamit(misto, Texty.USEK_UKLIZEN)
	end
end

local function koupitUsek(hrac: Player, usek: number)
	local data = Tvorove.prijmout(hrac) -- omezovac zprav: vyzva u cedule je zprava od hrace
	if data then
		postavitUsek(hrac, data, usek)
	end
end

-- Uklid jednoho kusu na parcele `index`. Odmena i pomoc hosta jsou stejne. (Do N2 lezely kusy i na mostech.)
local function uklidit(kdo: Player, ostrov: Ostrovy.Ostrov, index: number, kus: number, model: Model)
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
	local pole = data.zony
	local stav = pole[index]
	if not stav or not Zony.lezi(stav, kus) then
		return
	end
	posledni[kdo] = ted
	local novy = Zony.bezKusu(stav, kus)
	pole[index] = novy
	Data.zmeneno(majitel)
	Ukoly.pripsat(kdo, if kdo == majitel then "clear" else "help")
	Partak.xp(kdo, Partak.XP.uklid, "uklid")
	local odmena = Config.ZONY.ODMENA
	Data.pridatZlato(kdo, odmena)
	if kdo ~= majitel then
		Data.pridatZlato(majitel, odmena)
	end
	local zprava: string? = if kdo ~= majitel then Texty.pomohl(kdo.DisplayName, odmena) else Texty.odmena(odmena)
	if novy == 0 then
		zprava = Texty.ZONA_UKLIZENA
		if Zony.uklizenych(data.zony) % Config.ZONY.GEM_ZA == 0 then
			Data.pridatGemy(majitel, Config.GEMY.ZA_ZONU) -- kazda treti uklizena parcela
		end
	end
	zprava = Partak.vykopat(kdo, zprava)
	if zprava then
		oznamit(misto, zprava)
	end
	Budovy.objevit(majitel) -- posledni kus na ruine nebo pred jejimi dvermi: arena nebo chovna se probudi
	Tvorove.obnovit(majitel)
	if kdo ~= majitel then
		Tvorove.obnovit(kdo) -- at pomocnik hned vidi sve zlato ve stavu
	end
end

-- Strom pri skaceni: kopie jde na chvili do sveta a klient (Controllers/Znacky) ji polozi na zem.
-- Pada na stranu od hrace.
local function skacet(vec: Model, kdo: Player)
	local postava = kdo.Character
	if not postava then
		return
	end
	local pata = vec:GetPivot().Position
	local smer = (pata - postava:GetPivot().Position) * Vector3.new(1, 0, 1)
	local kopie = vec:Clone()
	kopie.Name = "FallingTree"
	local zasah = kopie:FindFirstChild("Hit")
	if zasah then
		zasah:Destroy()
	end
	for _, d in kopie:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	kopie:SetAttribute("Smer", if smer.Magnitude > 0.1 then smer.Unit else Vector3.zAxis)
	kopie:AddTag("FallingTree")
	kopie.Parent = workspace
	Debris:AddItem(kopie, 2)
end

-- Misto dalsiho kroku: o `posun` stupnu dal kolem prekazky, nez kde hrac stoji. Kdyz tam nejde stat (plot, voda,
-- sraz, stavba nebo sousedni prekazka), zkusi se nejblizsi strana, kam se dojit da. nil = krok jde delat odkudkoli.
local function dalsiMisto(vec: Model, stred: Vector3, kdo: Player, posun: number): Vector3?
	local postava = kdo.Character
	if not postava then
		return nil
	end
	local od = postava:GetPivot().Position - stred
	local uhel = math.atan2(od.Z, od.X)
	local vynechat: { Instance } = { vec }
	for _, hrac in Players:GetPlayers() do
		if hrac.Character then
			table.insert(vynechat, hrac.Character)
		end
	end
	local paprsek = RaycastParams.new()
	paprsek.FilterDescendantsInstances = vynechat
	paprsek.RespectCanCollide = true
	paprsek.IgnoreWater = false
	local telo = OverlapParams.new()
	telo.FilterDescendantsInstances = vynechat
	telo.RespectCanCollide = true
	for _, oprava in { 0, 30, -30, 60, -60, 85, -85 } do
		local a = uhel + math.rad(posun + oprava)
		local bod = stred + Vector3.new(math.cos(a), 0, math.sin(a)) * OD_STREDU
		local zem = workspace:Raycast(bod + Vector3.new(0, 5, 0), Vector3.new(0, -8, 0), paprsek)
		if zem and zem.Material ~= Enum.Material.Water and math.abs(zem.Position.Y - stred.Y) <= 1.2 then
			local volno = workspace:GetPartBoundsInBox(CFrame.new(zem.Position + Vector3.new(0, 3.2, 0)), Vector3.new(1.8, 4.6, 1.8), telo)
			if #volno == 0 then
				return zem.Position
			end
		end
	end
	return nil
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

-- Jedna prekazka na parcele. biom = ostrov, podle ktereho vypada a jmenuje se.
-- aktivni = misto je koupene a kus jde odklidit: dostane vyzvu k praci.
local function prekazka(rodic: Instance, ostrov: Ostrovy.Ostrov, index: number, kus: number, misto: CFrame, druh: number, biom: number, soused: Vector3?, aktivni: boolean)
	local popis = Prekazky.popis(druh, biom)
	local vec = Prekazky.postavit(rodic, misto, druh, biom, soused)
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
	local postup = POSTUPY[popis.nastroj]
	local kroku = #postup.strany + 1
	local hotovo = 0
	local jePotok = Prekazky.potok(druh, biom)
	vec:SetAttribute("Krok", 0)
	vec:SetAttribute("Kroku", kroku)
	local prace = vyzva(zasah, (Texty.PRACE :: { [string]: string })[popis.nastroj], popis.jmeno, postup.doba, DOSAH_VYZVY)
	prace.Name = "Work"
	prace.PromptButtonHoldBegan:Connect(function(kdo: Player)
		zacitPraci(kdo, prace, popis.nastroj, misto.Position, postup.doba)
	end)
	prace.PromptButtonHoldEnded:Connect(function(kdo: Player)
		skoncitPraci(kdo, prace)
	end)
	prace.Triggered:Connect(function(kdo: Player)
		-- Klient hlasi dodrzeni sam, proto dobu prace overime tady
		local drzel = zacatek[kdo]
		zacatek[kdo] = nil
		skoncitPraci(kdo, prace)
		if not drzel or drzel.vyzva ~= prace or os.clock() - drzel.od < postup.doba - 0.35 - Partak.uspora(kdo, kroku) then
			return
		end
		local postava = kdo.Character
		if not postava or not vec.Parent or (postava:GetPivot().Position - zasah.Position).Magnitude > prace.MaxActivationDistance + REZERVA_DOSAHU then
			return
		end
		if hotovo + 1 >= kroku then
			if popis.nastroj == "sekera" then
				skacet(vec, kdo)
			end
			uklidit(kdo, ostrov, index, kus, vec)
			if not vec.Parent then Poklady.odklizeno(kdo, misto.Position) end -- kus mapy k pokladu (prototyp)
			return
		end
		-- Mezikrok: prekazka se zmensi (strom se nakloni) a prace pokracuje na jine strane
		hotovo += 1
		vec:SetAttribute("Krok", hotovo)
		if popis.nastroj == "sekera" then
			local od = (misto.Position - postava:GetPivot().Position) * Vector3.new(1, 0, 1)
			if od.Magnitude > 0.1 then
				local osa = Vector3.yAxis:Cross(od.Unit)
				vec:PivotTo(CFrame.new(misto.Position) * CFrame.fromAxisAngle(osa, math.rad(7)) * CFrame.new(-misto.Position) * vec:GetPivot())
			end
		elseif not jePotok then
			vec:ScaleTo(1 - 0.42 * hotovo / kroku)
		end
		local kam = dalsiMisto(vec, misto.Position, kdo, postup.strany[hotovo])
		zasah.Size = Vector3.new(2, 2, 2)
		zasah.CFrame = CFrame.new((kam or misto.Position) + Vector3.new(0, 2.5, 0))
		zasah:SetAttribute("Misto", kam) -- klient tam nakresli kruh na zemi
		prace.MaxActivationDistance = if kam then DOSAH_KROKU else DOSAH_VYZVY
		prace.ObjectText = Texty.krokPrace(popis.jmeno, hotovo + 1, kroku)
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
-- most = cedule useku mostu: vyzva rika ostrov a cenu a ma vlastni dosah; uzky = cedule stoji na rozcesti
-- vedle cedule druheho mostu a jeji napis je uzsi, at se oba pri pohledu od schodu neprekryvaji (T47).
type CeduleMostu = { predmet: string, dosah: number, uzky: boolean }
local function cedule(rodic: Instance, misto: CFrame, ostrov: Ostrovy.Ostrov, kupovat: boolean, text: string, akce: string, cena: number, koupe: (kdo: Player) -> (), sirka: number?, most: CeduleMostu?)
	local kul = Krajina.cedule(rodic, misto, sirka)
	if not kupovat then
		-- Zamcenych mist je vic, jejich napis je mensi a vidi se jen zblizka (kamera stoji 30 studu za
		-- postavou: z vetsi dalky by drobne napisy zajizdely pod pruh rady nahore, T47)
		napis(kul, text, UDim2.fromScale(10, 2.4), 4.8, Color3.fromRGB(220, 220, 220)).MaxDistance = 44
		return
	end
	napis(kul, text, if most and most.uzky then UDim2.fromScale(11, 2.5) else UDim2.fromScale(15, 3.4), 5.2, Color3.new(1, 1, 1))
	local nakup = vyzva(kul, akce, if most then most.predmet else Texty.cenaParcely(cena), 0.6, if most then most.dosah else 12)
	nakup.Name = "Buy"
	nakup:SetAttribute("Majitel", ostrov.vlastnik.UserId) -- klient hosta si vyzvu schova
	nakup:AddTag("OwnerPrompt") -- podle stitku ji Controllers/Naradi schova hned, jak hostovi dorazi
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

-- Mosty z rozcesti (napad autora N2): postaveny usek ma mostovku, prvni nepostaveny ceduli s cenou,
-- svitici plosku a provaz, zbytek trasy jen kuly ve vode. Ostrov, ktery hrac jeste nema, je videt
-- jako nepruchozi nahled. Usek se prestavi jen tehdy, kdyz se zmenil jeho podpis.
local function postavitMosty(data: Data.DataHrace, ostrov: Ostrovy.Ostrov, slozka: Instance)
	local povrch = ostrov.povrch
	for o = 2, #Config.OSTROVY do
		local nahled = slozka:FindFirstChild("Preview_" .. o)
		local ma = Stavby.ma(data.zony, o)
		if not ma and not nahled then
			local novy = Krajina.ostrov(povrch, o, true)
			novy.Name = "Preview_" .. o
			novy.Parent = slozka
		elseif ma and nahled then
			nahled:Destroy()
		end
	end
	for usek, ulozeny in data.mosty do
		local cil = Mosty.ostrov(usek)
		-- Most k ostrovu, ktery hrac ma, stoji cely
		local stoji = Stavby.ma(data.zony, cil) or ulozeny == 0
		local poradi = Mosty.poradi(usek)
		local dalsi = not stoji and (poradi == 1 or data.mosty[usek - 1] == 0)
		local brani = if dalsi then coBraniUseku(data, usek) else nil
		local podpis = `{stoji}|{dalsi}|{brani or ""}`
		local jmeno = "Bridge_" .. usek
		local minula = slozka:FindFirstChild(jmeno)
		if minula and minula:GetAttribute("Podpis") == podpis then
			continue
		end
		local prave = minula ~= nil and minula:GetAttribute("Stoji") == false and stoji
		if minula then
			minula:Destroy()
		end
		local model = Instance.new("Model")
		model.Name = jmeno
		model:SetAttribute("Podpis", podpis)
		model:SetAttribute("Stoji", stoji)
		model:SetAttribute("Kupovat", dalsi and brani == nil)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- cely usek dorazi klientovi najednou
		local osa = Mosty.osa(povrch, cil)
		local z0, z1 = Mosty.usek(usek)
		if stoji then
			Krajina.mostUsek(osa, z0, z1, model)
			if prave then
				-- Klient usek po koupi poklada prkno po prknu; cas je pro ty, kterym se model nacte pozdeji
				model:SetAttribute("Stavi", workspace:GetServerTimeNow())
				CollectionService:AddTag(model, "BridgeBuild")
			end
		else
			Krajina.mostKuly(osa, z0, z1, model)
		end
		if dalsi then
			-- Dal je jen voda: hrac nema spadnout z otevreneho konce
			local zabrana = Instance.new("Part")
			zabrana.Name = "Wall"
			zabrana.Anchored = true
			zabrana.Transparency = 1
			zabrana.CanTouch = false
			zabrana.CanQuery = false
			zabrana.CastShadow = false
			zabrana.Size = Vector3.new(Mosty.SIRKA + 3, 60, 1)
			zabrana.CFrame = Mosty.zabrana(povrch, usek) * CFrame.new(0, 24, 0)
			zabrana.Parent = model
			local cena = Mosty.cena(usek) or 0
			local text = brani or Texty.usekNaProdej(cena, Config.OSTROVY[cil].jmeno)
			cedule(model, Mosty.cedule(povrch, usek), ostrov, brani == nil, text, Texty.KOUPIT_USEK, cena, function(kdo: Player)
				koupitUsek(kdo, usek)
			end, 4, {
				predmet = Texty.usekVyzva(Config.OSTROVY[cil].jmeno, cena),
				dosah = Mosty.dosah(usek),
				uzky = Mosty.poradi(usek) == 1,
			})
			-- Svitici ploska jako tlacitko v tycoonu: zelena, kdyz jde usek postavit hned
			local ploska = Instance.new("Part")
			ploska.Name = "Pad"
			ploska.Anchored = true
			ploska.CanCollide = false
			ploska.CanTouch = false
			ploska.CanQuery = false
			ploska.CastShadow = false
			ploska.Material = Enum.Material.Neon
			ploska.Color = if brani == nil then Color3.fromRGB(96, 224, 120) else Color3.fromRGB(150, 150, 150)
			ploska.Transparency = if brani == nil then 0.1 else 0.5
			ploska.Size = Vector3.new(4.4, 0.16, 2.2)
			ploska.CFrame = Mosty.ploska(povrch, usek)
			ploska.Parent = model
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
		if stav == Zony.BEZ_OSTROVA then
			-- Ostrov, ktery hrac nema, je jen nahled: zadny neporadek ani cedule
			local stara = slozka:FindFirstChild(jmeno)
			if stara then
				stara:Destroy() -- zkusebni profil, ktery ostrov uz nema
			end
			continue
		end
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
				prekazka(model, ostrov, zona, kus, Zony.kus(ostrov.povrch, zona, kus), Prekazky.druh(zona, kus), cisloOstrova, soused, stav > 0)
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
	for o = 2, #Config.OSTROVY do
		local jmeno = "Fence_" .. o
		local stary = slozka:FindFirstChild(jmeno)
		local ma = Stavby.ma(data.zony, o)
		if ma and not stary then
			local mezery = { 180 } -- na dalsi ostrovy prichazi most z rozcesti ze strany -Z (plot Farmlandu stavi Svet)
			Ploty.obvod(slozka, Pozemky.stred(ostrov.povrch, o), o, Ploty.OSTROVY[o] or Ploty.OSTROVY[1], mezery).Name = jmeno
		elseif not ma and stary then
			stary:Destroy()
		end
	end
	-- Zony, ktere profil uz nema (pole je kratsi jen u poskozeneho profilu)
	for _, prvek in slozka:GetChildren() do
		local cislo = tonumber(prvek.Name:match("^Zone_(%d+)$"))
		if cislo and cislo > #data.zony then
			prvek:Destroy()
		end
	end
	postavitMosty(data, ostrov, slozka)
end

-- Jen pro zkouseni ve Studiu (system Test): uklidi kus stejnou cestou jako kliknuti,
-- vcetne kontroly vzdalenosti. majitel = na cim ostrove kus lezi.
function Uklid.zkusebne(kdo: Player, majitel: Player, zona: number, kus: number): boolean
	local ostrov = Ostrovy.ostrovHrace(majitel)
	local slozka = ostrov and ostrov.obsah:FindFirstChild("Zones")
	local model = slozka and slozka:FindFirstChild("Zone_" .. zona)
	local vec = model and model:FindFirstChild("Junk_" .. kus)
	if not RunService:IsStudio() or not ostrov or not vec or not vec:IsA("Model") or not vec:FindFirstChild("Hit") then
		return false
	end
	local data = Data.data(majitel)
	if not data then
		return false
	end
	local pred = data.zony[zona]
	uklidit(kdo, ostrov, zona, kus, vec)
	return data.zony[zona] ~= pred
end

-- Jen pro zkouseni ve Studiu: zaplati usek mostu stejnou cestou jako vyzva u cedule
function Uklid.zkusebneUsek(hrac: Player, usek: number): boolean
	local data = Data.data(hrac)
	if not RunService:IsStudio() or not data or data.mosty[usek] ~= -1 then
		return false
	end
	postavitUsek(hrac, data, usek) -- bez omezovace zprav, at zkouska smi koupit vic useku za sebou
	return data.mosty[usek] == 0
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
