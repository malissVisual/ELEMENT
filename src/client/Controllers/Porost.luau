--!strict
-- Porost Farmlandu ve svete (pravidla Shared.Porost, stav a odmeny Systems/Porost).
-- Trsy stavi klient jen na ostrove, u ktereho hrac prave je, v jedne slozce workspace.Overgrowth a bez stinu.
-- Pocet trsu je vzdy stejny, dily v nich ubiraji podle client/Kvalita: cely ostrov ma pri nejlepsi kvalite 840
-- malych dilu, pri nejhorsi nejvys 280. Zmena kvality plati pro trsy postavene po ni.
-- S nicim nekoliduji a mys ani paprsek je nevidi. Co jeste roste, cte z atributu nosice v obsahu ostrova.
-- Cely ostrov vyroste po davkach (client/Davky), at se obraz pri prichodu nezasekne.
--
-- Vyzva Cut visi na nejblizsim trsu koupene parcely, na klavese E jako vsechno ostatni (autor 25. 12.). Jakmile je
-- v dosahu jina vyzva (prekazka, dvere, farma), ustoupi ji. Kdo kope prekazku, poseka trsy v dosahu zaroven s ni.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pravidla = require(ReplicatedStorage.Shared.Porost)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zelen = require(ReplicatedStorage.Shared.Zelen)
local Davky = require(script.Parent.Parent.Davky)
local Kvalita = require(script.Parent.Parent.Kvalita)
local Okna = require(script.Parent.Parent.Okna)
local Sceny = require(script.Parent.Parent.Sceny)
local Stavba = require(script.Parent.Parent.Stavba)
local Naradi = require(script.Parent.Naradi)
local Zvuky = require(script.Parent.Zvuky)

local Porost = {}

local rgb = Color3.fromRGB
local hrac = Players.LocalPlayer

local PREHLED = 0.15
local DOHLED = 150 -- dal od stredu ostrova se porost nestavi (stejne jako Controllers/Louka)

local TRAVA = rgb(70, 146, 62)
local TRAVA_SVETLA = rgb(112, 178, 78)
local KER = rgb(58, 124, 58)
local KER_SVETLY = rgb(86, 154, 70)
local KAPRADI = rgb(82, 150, 92)
local KURA = rgb(112, 84, 58)
local REZ_DREVA = rgb(206, 170, 118)
local LIANA = rgb(66, 134, 58)

type Kus = { model: Model, misto: Vector3, zona: number, i: number, x: number, z: number }

local slozka: Folder? = nil
local ostrov: Model? = nil
local kusy: { [number]: Kus } = {} -- klic = zona * 100 + i
local cil: Kus? = nil

---------------------------------------------------------------------------------------------------
-- Vzhled
---------------------------------------------------------------------------------------------------

local TRAVY = Zelen.odstiny(TRAVA, TRAVA_SVETLA)
local KERE = Zelen.odstiny(KER, KER_SVETLY)
local KAPRADINY = Zelen.odstiny(KAPRADI, rgb(110, 176, 108))
local BOBULE = { rgb(226, 70, 76), rgb(255, 221, 120), rgb(186, 150, 246) }

local function postavit(misto: CFrame, druh: number, los: number): Model
	local m = Instance.new("Model")
	m.Name = "Growth"
	m.WorldPivot = misto * CFrame.Angles(0, los % 4 * math.pi / 2, 0)
	local nahoda = Random.new(los)
	local podil = Kvalita.podil()
	local jemne = podil >= Zelen.HRUBE
	local function poloz(_: string, cf: CFrame, velikost: Vector3, barva: Color3)
		local p = Studs.dil(m, "Leaf", cf, velikost, barva)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
	end
	local v = los % 3 * 0.25 -- mala ruznost vysky
	if druh == 1 then
		Zelen.trava(poloz, m.WorldPivot, 2.6 + v, TRAVY, nahoda, podil)
	elseif druh == 2 then
		Zelen.ker(poloz, "Leaf", m.WorldPivot, 1.5 + v * 0.4, KERE, nahoda, 6, podil)
		for i = if jemne then 1 else 2, 2 do
			poloz("Berry", m.WorldPivot * CFrame.Angles(0, i * 2.4 + los, 0) * CFrame.new(0, 1.5 + i * 0.3, -1.35), Vector3.one * 0.45, BOBULE[los % #BOBULE + 1])
		end
	elseif druh == 3 then
		Zelen.kapradi(poloz, m.WorldPivot, 1.9 + v, KAPRADINY, nahoda, podil)
	else -- parez s lianou
		local cf = m.WorldPivot
		poloz("Stump", cf * CFrame.new(0, 0.55 + v / 2, 0), Vector3.new(1.8, 1.1 + v, 1.8), KURA)
		poloz("Cut", cf * CFrame.new(0, 1.15 + v, 0), Vector3.new(1.5, 0.15, 1.5), REZ_DREVA)
		poloz("Vine", cf * CFrame.new(0.95, 0.65 + v / 2, 0.2), Vector3.new(0.3, 1.3 + v, 0.6), LIANA)
		if jemne then
			poloz("Stump", cf * CFrame.new(0, 0.45 + v / 2, 0) * CFrame.Angles(0, math.pi / 4, 0), Vector3.new(1.75, 0.9 + v, 1.75), KURA:Lerp(Color3.new(0, 0, 0), 0.15))
			poloz("Cut", cf * CFrame.new(0, 1.2 + v, 0), Vector3.new(0.7, 0.15, 0.7), REZ_DREVA:Lerp(KURA, 0.35))
			Zelen.trava(poloz, cf * CFrame.new(-1.3, 0, -0.8), 1.3, TRAVY, nahoda, podil)
		end
	end
	return m
end

local function listi(misto: Vector3, druh: number)
	Sceny.castice("CutLeaves", misto + Vector3.new(0, 1, 0), {
		barva = if druh == 4 then REZ_DREVA else TRAVA_SVETLA,
		barva2 = if druh == 4 then KURA else KER,
		pocet = 14,
		velikost = 0.6,
		rychlost = NumberRange.new(7, 14),
		zivot = NumberRange.new(0.5, 0.95),
		rozptyl = 65,
		tiha = 26,
	})
end

local function napis(misto: Vector3, text: string)
	local kotva = Sceny.kotva(workspace, "TrimReward", misto + Vector3.new(0, 3, 0), 1.8)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(7, 0.9)
	tabule.MaxDistance = 90
	tabule.Parent = kotva
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = Sceny.FONT
	t.TextScaled = true
	t.TextColor3 = Sceny.ZLATA
	t.TextStrokeColor3 = Sceny.TMAVA
	t.TextStrokeTransparency = 0.15
	t.Text = text
	t.Parent = tabule
	TweenService:Create(tabule, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 2, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 1.2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

---------------------------------------------------------------------------------------------------
-- Co na ostrove roste
---------------------------------------------------------------------------------------------------

local function nejblizsiOstrov(kde: Vector3): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local nej: Model? = nil
	local nejDal = DOHLED
	for _, m in if ostrovy then ostrovy:GetChildren() else {} do
		if m:IsA("Model") then
			local d = m:GetPivot().Position - kde
			local daleko = Vector3.new(d.X, 0, d.Z).Magnitude
			if daleko < nejDal then
				nejDal = daleko
				nej = m
			end
		end
	end
	return nej
end

local function nosicOstrova(m: Model): Instance?
	local obsah = m:FindFirstChild("Obsah")
	return obsah and obsah:FindFirstChild(Pravidla.JMENO)
end

local function uklidit()
	if slozka then
		slozka:Destroy()
	end
	slozka = nil
	ostrov = nil
	cil = nil
	table.clear(kusy)
end

-- Srovna trsy se stavem ze serveru. Posekany trs odleti jako listi, novy ostrov se postavi bez efektu.
local function srovnat(m: Model, nosic: Instance, dech: () -> ())
	local kam = slozka
	if not kam then
		return
	end
	local povrch = m:GetPivot()
	local posekano = false
	for zona = 1, Pravidla.PARCEL do
		local stav = nosic:GetAttribute("P" .. zona)
		if typeof(stav) ~= "number" then
			continue
		end
		for i, t in Pravidla.trsy(zona) do
			local klic = zona * 100 + i
			local kus = kusy[klic]
			if Pravidla.roste(stav, i) then
				if not kus then
					local misto = povrch * CFrame.new(t.x, Obrys.vyska(1, t.x, t.z), t.z)
					local model = postavit(misto, t.druh, t.otoceni)
					model.Parent = kam
					kusy[klic] = { model = model, misto = misto.Position, zona = zona, i = i, x = t.x, z = t.z }
					dech()
				end
			elseif kus then
				kusy[klic] = nil
				if cil == kus then
					cil = nil
				end
				kus.model:Destroy()
				listi(kus.misto, t.druh)
				posekano = true
			end
		end
	end
	if posekano then
		Zvuky.hrat("plod", 1.1 + math.random() * 0.3)
	end
end

-- Trsy pod nahledem stavby se schovaji: stavba je pri polozeni odklidi (Shared.Porost), v nahledu proto nemaji
-- trcet skrz ni. Kdyz hrac pokladani zrusi, vrati se.
local function podNahledem()
	local o, x, z, strana = Stavba.nahled()
	for _, kus in kusy do
		local pul = strana / 2 + 1
		local kam = if o == 1 and math.abs(kus.x - x) < pul and math.abs(kus.z - z) < pul then nil else slozka
		if kus.model.Parent ~= kam then
			kus.model.Parent = kam
		end
	end
end

-- Nejblizsi trs v dosahu, ktery se smi sekat (koupena parcela, stejna terasa)
local function vybrat(kde: Vector3, povrch: CFrame, nosic: Instance): Kus?
	local muze = nosic:GetAttribute("Muze")
	if typeof(muze) ~= "number" then
		return nil
	end
	local nej: Kus? = nil
	local nejDal = Pravidla.DOSAH
	local ja = povrch:PointToObjectSpace(kde)
	local zeme = povrch.Y + Obrys.vyska(1, ja.X, ja.Z)
	if math.abs(kde.Y - zeme) > 9 then
		return nil -- hrac je na strese nebo ve skoku vysoko nad travou
	end
	for _, kus in kusy do
		if Pravidla.roste(muze, kus.zona) then
			local d = kus.misto - kde
			local daleko = Vector3.new(d.X, 0, d.Z).Magnitude
			if daleko <= nejDal and math.abs(kus.misto.Y - zeme) < 2 then
				nejDal = daleko
				nej = kus
			end
		end
	end
	return nej
end

---------------------------------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------------------------------

local function koren(): BasePart?
	local postava = hrac.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	local k = postava and postava:FindFirstChild("HumanoidRootPart")
	return if clovek and clovek.Health > 0 and k and k:IsA("BasePart") then k else nil
end

function Porost.start()
	if not Config.PROTOTYP.POROST then
		return
	end
	local kotva = Sceny.kotva(workspace, "TrimSpot", Vector3.zero)
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "Trim"
	vyzva.ActionText = Texty.PRACE.srp
	vyzva.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow -- jinak by pri stejne klavese zakryla vyzvu vedle
	vyzva.HoldDuration = 0
	vyzva.MaxActivationDistance = Pravidla.DOSAH + 6 -- dosah hlida vybrat
	vyzva.RequiresLineOfSight = false
	vyzva.Enabled = false
	vyzva.Parent = kotva

	local jine: { [ProximityPrompt]: boolean } = {}
	ProximityPromptService.PromptShown:Connect(function(p: ProximityPrompt)
		-- Hlazeni mazlicka je na jine klavese, tomu ustupovat nemusi
		if p ~= vyzva and p.KeyboardKeyCode == vyzva.KeyboardKeyCode then
			jine[p] = true
			vyzva.Enabled = false
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(p: ProximityPrompt)
		jine[p] = nil
	end)
	local function ustoupit(): boolean
		for p in jine do
			if p.Enabled and p:IsDescendantOf(game) then
				return true
			end
			jine[p] = nil -- zanikla nebo zhasla bez PromptHidden
		end
		return false
	end

	local posledni = 0
	local function seknout(priPraci: boolean): boolean
		local ted = os.clock()
		if not cil or ted - posledni < Pravidla.MEZI_SEKY then
			return false
		end
		posledni = ted
		Sit.zprava("Porost"):FireServer(priPraci)
		return true
	end
	vyzva.Triggered:Connect(function()
		local kus = cil
		local postava = hrac.Character
		if kus and postava and seknout(false) then
			Naradi.svihnout(postava, "srp", kus.misto)
		end
	end)
	-- Uder do prekazky nebo hromady poseka i trsy kolem hrace. Stejne tak E u budovy: k trsum tesne u ni
	-- by se jinak hrac nedostal, protoze klavesu ma jeji vyzva (z 80 trsu asi 5).
	ProximityPromptService.PromptTriggered:Connect(function(jina: ProximityPrompt)
		if jina ~= vyzva and jina.KeyboardKeyCode == vyzva.KeyboardKeyCode then
			seknout(true)
		end
	end)
	Sit.zprava("Porost").OnClientEvent:Connect(function(misto: any, zlato: any, cela: any)
		if typeof(misto) == "Vector3" and typeof(zlato) == "number" then
			napis(misto, if cela == true then Texty.porostPosekan(zlato) else Texty.odmena(zlato))
			Zvuky.hrat("zlato")
		end
	end)

	while true do
		local k = koren()
		local m = if k then nejblizsiOstrov(k.Position) else ostrov
		if m ~= ostrov then
			uklidit()
		end
		local nosic = if m then nosicOstrova(m) else nil
		if m and nosic then
			if not slozka then
				local nova = Instance.new("Folder")
				nova.Name = Pravidla.JMENO
				nova.Parent = workspace
				slozka = nova
				ostrov = m
			end
			local model, udaje = m, nosic
			Davky.postavit(function(dech)
				srovnat(model, udaje, dech)
			end)
		elseif slozka then
			uklidit() -- majitel odesel
		end
		podNahledem()
		local smi = k ~= nil and nosic ~= nil and not Stavba.poklada() and not Okna.jeOtevrene() and not Sceny.beziFilm()
			and hrac:GetAttribute("OnCourse") ~= true
		cil = if smi and k and m and nosic then vybrat(k.Position, m:GetPivot(), nosic) else nil
		if cil then
			kotva.Position = cil.misto + Vector3.new(0, 1.5, 0)
		end
		vyzva.Enabled = cil ~= nil and not ustoupit()
		task.wait(PREHLED)
	end
end

return Porost
