--!strict
-- Ziva vejce (zadani autora 20. 12.: vizualni stranka). Vejce stavi server a stoji nehybne,
-- tady se jen mistne hybou:
--   1. vejce v hnizde na hrade se obcas zakyva; cim bliz vylihnuti, tim casteji a vic,
--      poslednich 10 s se kyva porad a kratce poskakuje,
--   2. hotove vejce poskakuje a drzi se kolem nej par jisker, at je z ostrova videt, ze ma hrac jit do Castle,
--   3. vejce na stojanech u startu se pomalu vznaseji a otaceji, kazde s jinou fazi,
--   4. hotove vejce v hnizde chovny poskakuje a trese se stejne jako hotove vejce na hrade
--      (jiskry a zare ma od serveru, Chovna.obsadit; tady se k nemu dalsi nepridavaji),
--   5. vejce na skalce v mori (Systems/Skalky) se kolebe a sviti, kdyz si ho hrac muze vzit. Jestli muze,
--      rika vyzva u hnizda: zapina ji a vypina Controllers/Skalky.
-- Vejce v naruci hrace (CarriedEgg) se tu nehyba.
--
-- Podle ceho se vejce poznava:
--   hnizdo  Ostrov_<i>.Obsah.Lihen.Vejce_<n> (model ze sady, nebo jeden dil u druhu bez modelu)
--   stav    atribut Sviti_<n> modelu Lihen (Hrad.postup): pocet rozsvicenych kamenu 0 az 8
--           (hnizda 2 a 3: 0 az 4), o jedna vic = vejce je hotove. Plati pro ostrovy vsech hracu.
--   cas     jen na vlastnim ostrove: zprava Stav (lihen, lihen2, lihen3 maji zbyva v sekundach)
--   stojan  Ostrov_<i>.Obsah.StartEggs.Stand_<druh>.Egg (vyzva je na stojanu, ten se nehyba)
--   skalka  EggRocks.Rock_<id>.Egg (stitek EggRock, vyzva je v dilu Nest)
--   chovna  Ostrov_<i>.Obsah.BreedingDen.State.Egg (je tam jen hotove vejce; chovna muze stat i na dalsim ostrove hrace)
--
-- Rozpocet: jedno spojeni PreRender a jedno na zpravu Stav. Hybe se jen do 90 studu od postavy.
-- Puvodni CFrame kazdeho dilu si pamatujeme a pohyb pocitame vzdy od nej, cele vejce se hybe
-- jako jeden kus. Nejvetsi posun vrsku vejce je 0,6 studu. Na hotove vejce pripada jeden
-- neviditelny dil s jednim ParticleEmitterem (Rate 5) ve slozce workspace.EggSparks.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Skalky)
local Sit = require(ReplicatedStorage.Shared.Sit)

local Vejce = {}

local hrac = Players.LocalPlayer

local DOSAH = 90 -- dal od postavy se nic nehybe
local PREHLED = 1 -- jak casto se seznam vajec obnovi (sekundy)
local HNIZD = 3
local POSLEDNICH = 10 -- sekund pred vylihnutim se vejce kyva porad
local NEJVIC_NAKLON = 0.2 -- radiany, pojistka pro velmi nizke vejce
local ZLATA = Color3.fromRGB(255, 226, 120)

type StavLihne = { druh: string, zbyva: number }
type Stav = { lihen: StavLihne?, lihen2: StavLihne?, lihen3: StavLihne? }

type Zaznam = {
	koren: Instance, -- Vejce_<n> v hrade nebo Egg na stojanu
	stojan: boolean,
	chovna: boolean, -- hotove vejce v hnizde chovny
	vyzva: ProximityPrompt?, -- jen vejce na skalce: zapnuta = hrac si ho muze vzit
	barva: Color3, -- jiskry a zare
	n: number, -- cislo hnizda, u stojanu poradi
	vlastni: boolean, -- vejce na ostrove tohoto hrace
	sviti: number, -- atribut Sviti_<n>, -1 = neznamy
	pivot: CFrame, -- spodek vejce, kolem nej se kyva
	vyska: number,
	dily: { BasePart },
	puvodni: { CFrame }, -- jak dily postavil server
	mista: { CFrame }, -- dily vzhledem k pivotu
	cile: { CFrame }, -- pracovni pole pro BulkMoveTo
	potomku: number, -- kolik potomku mel koren pri zapisu
	faze: number,
	cyklus: number, -- plynule pocitadlo zakyvani a skoku
	hybeSe: boolean,
	jiskry: BasePart?,
}

local zaznamy: { [Instance]: Zaznam } = {}
local konce: { [number]: number } = {} -- os.clock(), kdy se vylihne vejce v hnizde n na vlastnim ostrove
local odPrehledu = PREHLED
local slozka: Folder? = nil

local function vratit(z: Zaznam)
	if z.hybeSe then
		z.hybeSe = false
		if z.koren:IsDescendantOf(workspace) then
			workspace:BulkMoveTo(z.dily, z.puvodni, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

local function zhasnout(z: Zaznam)
	local j = z.jiskry
	if j then
		z.jiskry = nil
		j:Destroy()
	end
end

local function zapomenout(z: Zaznam)
	vratit(z)
	zhasnout(z)
	zaznamy[z.koren] = nil
end

local function uklid()
	for _, z in zaznamy do
		vratit(z)
		zhasnout(z)
	end
	table.clear(zaznamy)
	odPrehledu = PREHLED -- az se postava vrati, rozhledne se hned
end

-- Zapise vejce, nebo obnovi zaznam. Dily, ktere dorazily ze serveru pozdeji, pozna podle poctu potomku.
local function zapsat(koren: Instance, stojan: boolean, n: number, vlastni: boolean, sviti: number, chovna: boolean?, vyzva: ProximityPrompt?, barva: Color3?)
	local potomci = koren:GetDescendants()
	local stary = zaznamy[koren]
	if stary then
		if stary.potomku == #potomci then
			stary.vlastni = vlastni
			stary.sviti = sviti
			return
		end
		zapomenout(stary) -- dily jsou zpatky na miste, zapiseme je znovu
	end
	local dily: { BasePart } = {}
	if koren:IsA("BasePart") then
		table.insert(dily, koren)
	end
	for _, prvek in potomci do
		if prvek:IsA("BasePart") then
			table.insert(dily, prvek)
		end
	end
	if #dily == 0 then
		return
	end
	local pivot: CFrame
	local vyska: number
	if koren:IsA("Model") then
		pivot = koren:GetPivot() -- sada ma pivot na spodku vejce
		vyska = koren:GetExtentsSize().Y
	elseif koren:IsA("BasePart") then
		pivot = koren.CFrame * CFrame.new(0, -koren.Size.Y / 2, 0)
		vyska = koren.Size.Y
	else
		return
	end
	local puvodni: { CFrame } = {}
	local mista: { CFrame } = {}
	local naopak = pivot:Inverse()
	for i, dil in dily do
		if not dil.Anchored then
			return -- volny dil ridi fyzika, takove vejce nechame byt
		end
		puvodni[i] = dil.CFrame
		mista[i] = naopak * dil.CFrame
	end
	zaznamy[koren] = {
		koren = koren,
		stojan = stojan,
		chovna = chovna == true,
		vyzva = vyzva,
		barva = barva or ZLATA,
		n = n,
		vlastni = vlastni,
		sviti = sviti,
		pivot = pivot,
		vyska = math.max(vyska, 1),
		dily = dily,
		puvodni = puvodni,
		mista = mista,
		cile = table.create(#dily, pivot),
		potomku = #potomci,
		faze = n * 2.4 + (if stojan then 0.7 else 0),
		cyklus = n * 0.37,
		hybeSe = false,
		jiskry = nil,
	}
end

-- Vejce na skalkach v mori. Klient je dostane se skalkou (Atomic), vyzva visi v dilu Nest.
local function prehledSkalek(kde: Vector3)
	for _, skalka in CollectionService:GetTagged(Pravidla.STITEK) do
		local vejce = skalka:FindFirstChild("Egg")
		local hnizdo = skalka:FindFirstChild("Nest")
		local vyzva = hnizdo and hnizdo:FindFirstChildOfClass("ProximityPrompt")
		if vejce and vejce:IsA("Model") and vyzva and skalka:IsDescendantOf(workspace) and (vejce:GetPivot().Position - kde).Magnitude <= DOSAH then
			local barva = Druhy.BARVY_ELEMENTU[skalka:GetAttribute("Zivel") :: any]
			zapsat(vejce, false, HNIZD + 2, false, -1, false, vyzva, if barva then barva:Lerp(Color3.new(1, 1, 1), 0.35) else nil)
		end
	end
end

local function prehled(kde: Vector3)
	prehledSkalek(kde)
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if not ostrovy then
		return
	end
	local muj = hrac:GetAttribute("Ostrov")
	local jmenoMeho = if typeof(muj) == "number" then "Ostrov_" .. muj else ""
	for _, model in ostrovy:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local obsah = model:FindFirstChild("Obsah")
		if not obsah then
			continue
		end
		local vlastni = model.Name == jmenoMeho
		-- Chovna muze stat i na dalsim ostrove hrace, proto se meri vzdalenost primo k ni
		local chovna = obsah:FindFirstChild("BreedingDen")
		local stavChovny = chovna and chovna:FindFirstChild("State")
		local vejceChovny = stavChovny and stavChovny:FindFirstChild("Egg")
		if vejceChovny and vejceChovny:IsA("Model") and ((vejceChovny :: Model):GetPivot().Position - kde).Magnitude <= DOSAH then
			zapsat(vejceChovny, false, HNIZD + 1, vlastni, -1, true)
		end
		-- Hrad i stojany stoji na domovskem ostrove do 60 studu od jeho stredu
		if ((model :: Model):GetPivot().Position - kde).Magnitude > DOSAH + 80 then
			continue
		end
		local lihen = obsah:FindFirstChild("Lihen")
		if lihen and lihen:IsA("Model") then
			for n = 1, HNIZD do
				local vejce = lihen:FindFirstChild("Vejce_" .. n)
				if vejce then
					local sviti = lihen:GetAttribute("Sviti_" .. n)
					zapsat(vejce, false, n, vlastni, if typeof(sviti) == "number" then sviti else -1)
				end
			end
		end
		local start = obsah:FindFirstChild("StartEggs")
		if start then
			for i, stojan in start:GetChildren() do
				local vejce = stojan:FindFirstChild("Egg")
				if vejce and vejce:IsA("Model") then
					zapsat(vejce, true, i, vlastni, -1)
				end
			end
		end
	end
end

-- Jiskry kolem hotoveho vejce: jeden neviditelny dil velky jako vejce a jeden emitter
local function rozsvitit(z: Zaznam)
	if z.jiskry then
		return
	end
	local kam = slozka
	if not kam or not kam:IsDescendantOf(workspace) then
		local nova = Instance.new("Folder")
		nova.Name = "EggSparks"
		nova.Parent = workspace
		slozka = nova
		kam = nova
	end
	local dil = Instance.new("Part")
	dil.Name = "Sparks"
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.CastShadow = false
	dil.Transparency = 1
	dil.Size = Vector3.new(z.vyska * 0.8, z.vyska, z.vyska * 0.8)
	dil.CFrame = z.pivot * CFrame.new(0, z.vyska * 0.55, 0)
	local velikost = z.vyska * 0.12
	local e = Instance.new("ParticleEmitter")
	e.Rate = 5
	e.Lifetime = NumberRange.new(0.9, 1.4)
	e.Speed = NumberRange.new(1, 2.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 2, 0)
	e.Drag = 1
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.LightEmission = 0.8
	e.Color = ColorSequence.new(z.barva)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.25, velikost),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = dil
	if z.vyzva then
		-- Na skalce neni lucerna: vejce sviti samo, pohasina a rozsvecuje se v krok()
		local svetlo = Instance.new("PointLight")
		svetlo.Color = z.barva
		svetlo.Range = 14
		svetlo.Shadows = false
		svetlo.Parent = dil
	end
	dil.Parent = kam
	z.jiskry = dil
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
	local kde = (koren :: BasePart).Position
	dt = math.min(dt, 0.1)
	odPrehledu += dt
	if odPrehledu >= PREHLED then
		odPrehledu = 0
		prehled(kde)
	end
	local ted = os.clock()
	for vejce, z in zaznamy do
		-- Hrad se pri zmene vejce stavi cely znovu a stojany po vyberu zmizi
		if not vejce:IsDescendantOf(workspace) then
			zhasnout(z)
			zaznamy[vejce] = nil
			continue
		end
		if (z.pivot.Position - kde).Magnitude > DOSAH then
			vratit(z)
			zhasnout(z)
			continue
		end

		local zdvih = 0 -- studu nahoru
		local vrch = 0 -- o kolik studu se vychyli vrsek vejce
		local otoceni = 0
		local hotovo = false
		if z.stojan then
			zdvih = 0.3 + 0.25 * math.sin(ted * 1.3 + z.faze)
			otoceni = ted * 0.6 + z.faze
		elseif z.vyzva then
			-- Skalka: kolebe se ze strany na stranu, jednou za 3 s poskoci. Vybrane hnizdo stoji.
			hotovo = z.vyzva.Enabled
			if hotovo then
				z.cyklus += dt / 3
				local f = z.cyklus % 1
				zdvih = if f < 0.16 then 0.9 * math.sin(f / 0.16 * math.pi) else 0
				vrch = (if f < 0.3 then 0.24 else 0.5) * math.sin(ted * 4.4 + z.faze)
			end
		else
			local kamenu = if z.n == 1 then 8 else 4
			local konec = if z.vlastni and not z.chovna then konce[z.n] else nil
			local zbyva = if konec then konec - ted else nil
			hotovo = z.chovna or z.sviti > kamenu or (zbyva ~= nil and zbyva <= 0)
			if hotovo then
				-- Hotove: skok kazdych 0,9 s a drobne trepani
				z.cyklus += dt / 0.9
				local f = z.cyklus % 1
				local skok = if f < 0.45 then math.sin(f / 0.45 * math.pi) else 0
				zdvih = 0.42 * skok
				vrch = 0.22 * (0.4 + 0.6 * skok) * math.sin(ted * 9 + z.faze)
			elseif zbyva ~= nil and zbyva <= POSLEDNICH then
				-- Poslednich 10 s: kyva se porad a kratce poskoci
				z.cyklus += dt / 1.1
				local f = z.cyklus % 1
				zdvih = if f < 0.3 then 0.3 * math.sin(f / 0.3 * math.pi) else 0
				vrch = 0.42 * math.sin(ted * 13 + z.faze)
			else
				-- Lihne se: zakyvani dlouhe 1,1 s, na zacatku jednou za 5,5 s, pred koncem za 1,8 s
				local podil = math.clamp(z.sviti / kamenu, 0, 1)
				local perioda = 5.5 - 3.7 * podil
				z.cyklus += dt / perioda
				local f = (z.cyklus % 1) * perioda
				if f < 1.1 then
					vrch = (0.14 + 0.2 * podil) * math.sin(f / 1.1 * math.pi) * math.sin(f * 14)
				end
			end
		end

		if hotovo and not z.chovna then
			rozsvitit(z)
			local svetlo = if z.vyzva and z.jiskry then z.jiskry:FindFirstChildOfClass("PointLight") else nil
			if svetlo then
				svetlo.Brightness = 1.6 + 0.7 * math.sin(ted * 2.6)
			end
		else
			zhasnout(z)
		end
		if zdvih == 0 and vrch == 0 and otoceni == 0 then
			vratit(z) -- mezi zakyvanimi vejce stoji presne tam, kam ho dal server
			continue
		end
		local naklon = math.clamp(vrch / z.vyska, -NEJVIC_NAKLON, NEJVIC_NAKLON)
		local novy = z.pivot
			* CFrame.new(0, zdvih, 0)
			* CFrame.Angles(0, otoceni, 0)
			* CFrame.Angles(naklon * math.cos(z.faze), 0, naklon * math.sin(z.faze))
		local cile = z.cile
		for i, misto in z.mista do
			cile[i] = novy * misto
		end
		workspace:BulkMoveTo(z.dily, cile, Enum.BulkMoveMode.FireCFrameChanged)
		z.hybeSe = true
	end
end

function Vejce.start()
	RunService.PreRender:Connect(krok)
	-- Cas do vylihnuti zna klient jen pro vlastni hnizda. Zprava prichazi pri kazde zmene stavu,
	-- mezi zpravami se cas dopocitava z hodin. WaitForChild nesmi zdrzet ostatni ovladace.
	task.spawn(function()
		Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
			if typeof(novy) ~= "table" then
				return
			end
			local ted = os.clock()
			for n = 1, HNIZD do
				local lihen: StavLihne? = if n == 1 then novy.lihen elseif n == 2 then novy.lihen2 else novy.lihen3
				if lihen and typeof(lihen.zbyva) == "number" then
					konce[n] = ted + lihen.zbyva
				else
					konce[n] = nil
				end
			end
		end)
	end)
end

return Vejce
