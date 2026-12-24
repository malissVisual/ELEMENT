--!strict
-- Zivot farem ve svete (24. 12.: "vice zivota do toho"). Server stavi farmu po fazich (Systems/Farma), tady se
-- mezi fazemi rostliny plynule zvetsuji a kyvaji ve vetru, zrale poskakuji a sviti, domku se toci vetrnik,
-- kouri se z komina, vecer sviti okna a po poli chodi slepice (client/ZivaFarma). Pri sklizni plody vyskoci
-- z domku i z pole a doleti k hraci; kdo stoji opodal, vidi letet plody k majiteli ostrova.
-- Vzacna uroda (Shared.Plodiny.VZACNE) se ohlasi, jakmile se na poli objevi.
-- O nicem nerozhoduje a nic neposila.
--
-- Rozpocet: nejvys FAREM nejblizsich farem do DOSAH studu, slepice a koure jen u PODROBNYCH do BLIZKO studu,
-- vzdalenejsi se hybou jen kazdy treti snimek. Farma mimo zaber kamery (client/Zaber) stoji, dokud se na ni nic
-- nedeje. Jedno spojeni PreRender, vsechny posuny snimku jednim BulkMoveTo, nejvys LETU leticich plodu.
--
-- Co farme rika server: Uroda_<n> ma atributy Stav ("dyne:3", "dyne:4:zlata"), Do (cas dozrani) a Cas (doba rustu).
-- Domek po dobu stavby hybe Controllers/Vystavba (atributy Efekt a EfektHotov na Dum_<n>), do te doby stoji.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local DenNoc = require(script.Parent.DenNoc)
local Efekty = require(script.Parent.Efekty)
local Zvuky = require(script.Parent.Zvuky)
local Zaber = require(script.Parent.Parent.Zaber)
local ZivaFarma = require(script.Parent.Parent.ZivaFarma)

local Farmy = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB

local DOSAH = 100
local FAREM = 8
local BLIZKO = 55
local PODROBNYCH = 4
local PREHLED = 0.5
local POLOMER = 15 -- koule kolem farmy i s domkem a kourem
local KLID = 0.6 -- jak dlouho po objeveni se domek jeste nehybe (Vystavba si nejdriv zapise jeho dily)
local LETU = 24 -- kolik plodu smi letet naraz
local KOLIK: { [string]: number } = { bobule = 4, meloun = 4, dyne = 5, kukurice = 6, hvezda = 7 }
Farmy.DOLET = 1.05 -- za jak dlouho od sklizne doleti posledni plod k hraci

type Farma = {
	klic: string,
	ostrov: Instance,
	zahon: BasePart,
	misto: CFrame,
	strana: number, -- strana pozemku (roste s urovni)
	uroda: Instance,
	dum: Instance,
	stav: string,
	id: string,
	faze: number,
	vzacna: string?,
	rostliny: { ZivaFarma.Rostlina },
	spinavy: boolean, -- pribyly nebo zmizely dily rostlin
	spojeni: { RBXScriptConnection },
	zmena: number, -- kdy zacala faze (rostlina povyskoci)
	videnOd: number,
	domek: ZivaFarma.Domek?,
	kotva: Part?,
	jiskry: ParticleEmitter?,
	svetlo: PointLight?,
	utrzeno: number, -- kdy hrac sklidil, nez to potvrdil server (0 = nic)
	skryta: boolean,
	dal: number,
	prehled: number,
	novy: boolean, -- pribyly slepice a koure, jeste nestoji na miste
	mimo: boolean, -- naposled ji kamera nezabirala
}

local farmy: { [string]: Farma } = {}
local sklizeno: { [string]: number } = {} -- kdy se na farme naposled prehrala sklizen
local davka = ZivaFarma.davka()
local cisloPrehledu = 0
local odPrehledu = PREHLED
local slozka: Folder
local nahoda = Random.new()

type Let = { model: Model, od: number, start: Vector3, bod: Vector3, cil: () -> Vector3?, konec: ((Vector3) -> ())?, toceni: number, ceka: number }
local lety: { Let } = {}

---------------------------------------------------------------------------------------------------
-- Zapis farmy
---------------------------------------------------------------------------------------------------

local function precist(stav: string): (string, number, string?)
	local id, faze, vzacna = string.match(stav, "^(%a+):(%d+):?(%a*)$")
	return id or "", tonumber(faze) or 0, if vzacna and vzacna ~= "" then vzacna else nil
end

local function vratitRostliny(f: Farma)
	for _, r in f.rostliny do
		ZivaFarma.vratit(r.s)
	end
	f.rostliny = {}
end

local function zrusit(f: Farma)
	farmy[f.klic] = nil
	for _, s in f.spojeni do
		s:Disconnect()
	end
	vratitRostliny(f)
	if f.domek then
		ZivaFarma.zrusit(f.domek)
	end
	if f.kotva then
		f.kotva:Destroy()
	end
end

local function stavUrody(uroda: Instance): string
	local stav = uroda:GetAttribute("Stav")
	return if typeof(stav) == "string" then stav else ""
end

local function zapsat(klic: string, ostrov: Instance, zahon: BasePart, uroda: Instance, dum: Instance): Farma
	local stav = stavUrody(uroda)
	local id, faze, vzacna = precist(stav)
	local f: Farma = {
		klic = klic, ostrov = ostrov, zahon = zahon, uroda = uroda, dum = dum,
		misto = zahon.CFrame * CFrame.new(0, -Uroda.VRCH_ZAHONU / 2, 0), strana = math.round(zahon.Size.X + 0.2),
		stav = stav, id = id, faze = faze, vzacna = vzacna,
		rostliny = {}, spinavy = true, spojeni = {}, zmena = -10, videnOd = os.clock(),
		domek = nil, kotva = nil, jiskry = nil, svetlo = nil, utrzeno = 0, skryta = false, dal = 0, prehled = 0, novy = false, mimo = false,
	}
	local function zmenit(d: Instance)
		if d:IsA("BasePart") then
			f.spinavy = true
		end
	end
	table.insert(f.spojeni, uroda.ChildAdded:Connect(zmenit))
	table.insert(f.spojeni, uroda.ChildRemoved:Connect(zmenit))
	farmy[klic] = f
	return f
end

-- Jiskry nad zralou urodou a svetlo z domku (vecer) nebo ze zlate urody
local function ozdobit(f: Farma, noc: number, podrobne: boolean)
	local zrala = f.faze >= Uroda.ZRALA and f.utrzeno == 0
	local zlata = f.vzacna == "zlata"
	local chce = podrobne and not f.skryta and (zrala or f.vzacna ~= nil or noc > 0.05)
	if chce and not f.kotva then
		local dil = Instance.new("Part")
		dil.Name = "FarmGlow"
		dil.Anchored, dil.CanCollide, dil.CanTouch, dil.CanQuery, dil.CastShadow = true, false, false, false, false
		dil.Transparency = 1
		local plan = Uroda.plan(f.strana)
		dil.Size = Vector3.new(f.strana - 1.6, 1.6, plan.delka - 0.8)
		dil.CFrame = f.misto * CFrame.new(0, 2.2, plan.stredZ)
		local jiskry = Instance.new("ParticleEmitter")
		jiskry.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		jiskry.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
		jiskry.Lifetime = NumberRange.new(0.7, 1.2)
		jiskry.Speed = NumberRange.new(0.4, 1.2)
		jiskry.EmissionDirection = Enum.NormalId.Top
		jiskry.RotSpeed = NumberRange.new(-90, 90)
		jiskry.LightEmission = 0.8
		jiskry.Enabled = false
		jiskry.Parent = dil
		local svetlo = Instance.new("PointLight")
		svetlo.Shadows = false
		svetlo.Range = 15
		svetlo.Brightness = 0
		svetlo.Parent = dil
		dil.Parent = slozka
		f.kotva, f.jiskry, f.svetlo = dil, jiskry, svetlo
	end
	local jiskry, svetlo = f.jiskry, f.svetlo
	if jiskry and svetlo then
		jiskry.Enabled = chce and (zrala or f.vzacna ~= nil)
		jiskry.Rate = if zlata then 14 elseif f.vzacna then 8 else 4
		jiskry.Color = ColorSequence.new(if zlata then rgb(255, 214, 80) else rgb(255, 250, 200))
		svetlo.Color = if zlata then rgb(255, 206, 80) else rgb(255, 196, 110)
		svetlo.Brightness = if not chce then 0 elseif zlata then 1.2 + 0.4 * noc else 1.3 * noc
	end
end

---------------------------------------------------------------------------------------------------
-- Sklizen
---------------------------------------------------------------------------------------------------

-- Kde ma postava hrace hrud, kdyz stoji bliz nez 90 studu od farmy
local function hrud(kdo: Player?, od: Vector3): Vector3?
	local postava = kdo and kdo.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if koren and koren:IsA("BasePart") and (koren.Position - od).Magnitude < 90 then
		return koren.Position
	end
	return nil
end

-- Plody vyskoci a doleti ke `komu`. dolet = zavola se pro kazdy plod, ktery k nemu doletel.
local function vyhodit(f: Farma, komu: Player?, kolik: number?, dolet: ((Vector3) -> ())?): number
	local ted = os.clock()
	sklizeno[f.klic] = ted
	local pocet = kolik or (KOLIK[f.id] or 4) + (if f.vzacna then 3 else 0)
	pocet = math.min(pocet, LETU - #lety)
	local stred = f.misto.Position
	local plan = Uroda.plan(f.strana)
	for i = 1, pocet do
		local model = ZivaFarma.plod(f.id, false, f.vzacna)
		model:ScaleTo(if f.vzacna == "obri" then 0.95 else 0.7)
		-- Strida se: ze dveri domku a z radku na poli
		local mista = Uroda.mistaRostlin(f.vzacna, f.strana)
		local kde = mista[(i - 1) % #mista + 1]
		local start = if i % 2 == 1 then f.misto * CFrame.new(plan.dx - 0.7, 1.4, plan.domekOd) else f.misto * CFrame.new(kde.X, 1.6, kde.Z)
		local uhel = (i / pocet) * 2 * math.pi + nahoda:NextNumber(-0.3, 0.3)
		local bod = f.misto * CFrame.new(math.cos(uhel) * 2.9, 1.2, plan.predek + 0.7 + math.sin(uhel) * 1.9)
		model:PivotTo(start)
		model.Parent = slozka
		table.insert(lety, {
			model = model, od = ted, start = start.Position, bod = bod.Position,
			cil = function(): Vector3?
				return hrud(komu, stred)
			end,
			konec = dolet, toceni = nahoda:NextNumber(3, 7) * (if i % 2 == 0 then 1 else -1),
			ceka = 0.4 + (i - 1) * (0.35 / math.max(1, pocet - 1)),
		})
	end
	if f.domek then
		ZivaFarma.radost(f.domek, ted, 1.6)
	end
	local plodina = Plodiny.najit(f.id)
	Efekty.castice(stred + Vector3.new(0, 2, 0), {
		barva = if f.vzacna == "zlata" then rgb(255, 206, 70) elseif plodina then plodina.barva else rgb(255, 255, 255),
		pocet = if f.vzacna then 34 else 16, velikost = 0.7, rychlost = NumberRange.new(9, 16),
		zivot = NumberRange.new(0.5, 0.9), rozptyl = 55, tiha = 30,
	})
	return pocet
end

-- Hrac sklidil farmu n (Controllers/Sber): plody vyleti hned, na potvrzeni serveru se neceka. kolik = nejvys
-- tolik plodu. Vraci false, kdyz farma neni blizko a nic neleti.
function Farmy.sklidit(cisloOstrova: number, n: number, kolik: number?, dolet: (Vector3) -> ()): boolean
	local f = farmy[`{cisloOstrova}/{n}`]
	if not f or f.id == "" or not hrud(hrac, f.misto.Position) then
		return false
	end
	f.utrzeno = os.clock()
	return vyhodit(f, hrac, kolik, dolet) > 0
end

local function krokLetu(ted: number)
	for i = #lety, 1, -1 do
		local l = lety[i]
		local t = ted - l.od
		if t < 0 then
			continue
		end
		local kde: Vector3
		local hotovo = false
		if t < l.ceka then
			-- Vyskoci obloukem na zem a jeste jednou poskoci
			local u = math.min(t / 0.34, 1)
			local vyska = if t < 0.34 then math.sin(u * math.pi) * 3.6 else math.abs(math.sin((t - 0.34) * 9)) * 0.6
			kde = l.start:Lerp(l.bod, u) + Vector3.new(0, vyska, 0)
		else
			local cil = l.cil()
			local u = math.min((t - l.ceka) / 0.3, 1)
			if cil then
				kde = l.bod:Lerp(cil, u * u) + Vector3.new(0, math.sin(u * math.pi) * 1.6, 0)
			else
				kde = l.bod + Vector3.new(0, u * 2, 0) -- neni ke komu letet
			end
			hotovo = u >= 1
			if hotovo and cil and l.konec then
				l.konec(cil)
			end
		end
		if hotovo then
			l.model:Destroy()
			table.remove(lety, i)
		else
			l.model:PivotTo(CFrame.new(kde) * CFrame.Angles(0, t * l.toceni, 0.25 * math.sin(t * 9)))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Snimek
---------------------------------------------------------------------------------------------------

local function prohlednout(oko: Vector3)
	cisloPrehledu += 1
	local kandidati: { { klic: string, ostrov: Instance, zahon: BasePart, uroda: Instance, dum: Instance, dal: number } } = {}
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	for _, ostrov in if ostrovy then ostrovy:GetChildren() else {} do
		local cislo = string.match(ostrov.Name, "^Ostrov_(%d+)$")
		local obsah = ostrov:FindFirstChild("Obsah")
		local farma = obsah and obsah:FindFirstChild("Farma")
		if not cislo or not farma then
			continue
		end
		for n = 1, Plodiny.POCET_POLI do
			local zahon, uroda, dum = farma:FindFirstChild("Zahon_" .. n), farma:FindFirstChild("Uroda_" .. n), farma:FindFirstChild("Dum_" .. n)
			if zahon and zahon:IsA("BasePart") and uroda and dum then
				local dal = (zahon.Position - oko).Magnitude
				if dal < DOSAH then
					table.insert(kandidati, { klic = `{cislo}/{n}`, ostrov = ostrov, zahon = zahon, uroda = uroda, dum = dum, dal = dal })
				end
			end
		end
	end
	table.sort(kandidati, function(a, b)
		return a.dal < b.dal
	end)
	for i = 1, math.min(#kandidati, FAREM) do
		local k = kandidati[i]
		local f = farmy[k.klic]
		if f and (f.uroda ~= k.uroda or f.dum ~= k.dum or f.zahon ~= k.zahon) then
			zrusit(f) -- server farmu postavil znovu (vylepseni, presun)
			f = nil :: any
		end
		local ted = f or zapsat(k.klic, k.ostrov, k.zahon, k.uroda, k.dum)
		ted.dal = k.dal
		ted.prehled = cisloPrehledu
		-- Domek se zacne hybat, az ho Vystavba dostavi
		local stavi = k.dum:GetAttribute("Efekt") ~= nil and k.dum:GetAttribute("EfektHotov") ~= true
		if not ted.domek and not stavi and os.clock() - ted.videnOd > KLID then
			local uroven = k.dum:GetAttribute("Uroven")
			ted.domek = ZivaFarma.domek(k.dum, ted.misto, if typeof(uroven) == "number" then uroven else 1, ted.strana)
		end
		local domek = ted.domek
		if domek then
			if i <= PODROBNYCH and k.dal < BLIZKO then
				if #domek.slepice == 0 then
					ted.novy = true
				end
				ZivaFarma.podrobne(domek, slozka)
			else
				ZivaFarma.zjednodusit(domek)
			end
		end
	end
	for _, f in farmy do
		if f.prehled ~= cisloPrehledu then
			zrusit(f)
		end
	end
end

-- Na poli se poprve ukazal obri nebo zlaty plod
local function ohlasit(f: Farma)
	local vzacna = f.vzacna
	local plodina = Plodiny.najit(f.id)
	if not vzacna or not plodina or f.dal > BLIZKO then
		return
	end
	local nad = f.misto.Position + Vector3.new(0, 6, 0)
	Efekty.cislo(nad, Texty.vzacnaPlodina(vzacna, plodina.jmeno), if vzacna == "zlata" then rgb(255, 214, 92) else rgb(180, 255, 140), 13, 3)
	Efekty.castice(f.misto.Position + Vector3.new(0, 2.5, 0), {
		barva = if vzacna == "zlata" then rgb(255, 206, 70) else plodina.barva, pocet = 30, velikost = 0.9,
		rychlost = NumberRange.new(8, 15), zivot = NumberRange.new(0.6, 1.1), rozptyl = 60, tiha = 22,
	})
	if f.domek then
		ZivaFarma.radost(f.domek, os.clock(), 2)
	end
	if f.ostrov:GetAttribute("VlastnikId") == hrac.UserId then
		Zvuky.hrat("vzacna")
	end
end

local function krokFarmy(f: Farma, ted: number, dt: number, noc: number)
	f.novy = false
	local stav = stavUrody(f.uroda)
	if stav ~= f.stav then
		local staraId, staraFaze, staraVzacna = f.id, f.faze, f.vzacna
		if staraFaze >= Uroda.ZRALA and ted - (sklizeno[f.klic] or -10) > 4 then
			-- Sklizeno jinak nez klepnutim na farmu (okno, Collect All, cizi ostrov)
			local majitel = f.ostrov:GetAttribute("VlastnikId")
			vyhodit(f, if typeof(majitel) == "number" then Players:GetPlayerByUserId(majitel) else nil, nil, nil)
		end
		f.stav = stav
		f.id, f.faze, f.vzacna = precist(stav)
		f.spinavy = true
		f.utrzeno = 0
		f.zmena = ted
		if f.vzacna and staraId == f.id and staraVzacna == nil then
			ohlasit(f)
		end
	end
	if f.spinavy then
		f.spinavy = false
		vratitRostliny(f)
		f.rostliny = ZivaFarma.rostliny(f.uroda, f.misto, f.vzacna, f.strana)
	end
	local skryta = f.zahon.LocalTransparencyModifier > 0.5 -- hrac farmu prave prenasi
	f.skryta = skryta
	local domek = f.domek
	if domek then
		ZivaFarma.skryt(domek, skryta)
	end
	local mera = 1
	if f.id ~= "" then
		if f.faze < Uroda.ZRALA then
			local do_, cas = f.uroda:GetAttribute("Do"), f.uroda:GetAttribute("Cas")
			if typeof(do_) == "number" and typeof(cas) == "number" and cas > 0 then
				mera = Uroda.mera(f.id, f.faze, 1 - (do_ - workspace:GetServerTimeNow()) / cas, f.vzacna, f.strana)
			end
		end
		local u = (ted - f.zmena) / 0.45
		if u < 1 then
			mera *= 0.7 + 0.3 * ZivaFarma.pruzne(u)
		end
		if f.utrzeno > 0 then
			if ted - f.utrzeno > 2.5 then
				f.utrzeno = 0 -- server sklizen nepotvrdil, uroda se vrati
			else
				mera *= math.clamp(1 - (ted - f.utrzeno) / 0.16, 0.02, 1)
			end
		end
		ZivaFarma.krokRostlin(f.rostliny, ted, mera, f.faze >= Uroda.ZRALA and f.utrzeno == 0, davka)
	end
	if domek then
		local vrch: number? = nil
		if f.vzacna == "obri" and f.utrzeno == 0 then
			vrch = Uroda.VRCH_ZAHONU + Uroda.HREBEN + Uroda.vyska(f.id, f.faze, f.vzacna, f.strana) * mera
		end
		ZivaFarma.krokDomku(domek, ted, dt, noc, true, vrch, davka)
	end
	ozdobit(f, noc, domek ~= nil and #domek.slepice > 0)
end

-- Nic se na farme nedeje (sklizen, nova faze, radost), jen se kyve ve vetru
local function vKlidu(f: Farma, ted: number): boolean
	local domek = f.domek
	return not f.spinavy and not f.novy and f.utrzeno == 0 and ted - f.zmena > 0.5 and (domek == nil or ted > domek.raduje)
		and stavUrody(f.uroda) == f.stav
end

-- Smi se farma hybat jen kazdy treti snimek? Ne, kdyz je blizko postave nebo kamere, nebo se na ni neco deje.
-- Pohyby se pocitaji z casu, takze se tim nezpomali (slepice a koure ma jen farma do BLIZKO).
local function zdaleka(f: Farma, oko: Vector3): boolean
	return f.dal > BLIZKO and (f.misto.Position - oko).Magnitude > BLIZKO
end

function Farmy.start()
	slozka = Instance.new("Folder")
	slozka.Name = "FarmLife"
	slozka.Parent = workspace
	local snimek = 0
	RunService.PreRender:Connect(function(dt: number)
		dt = math.min(dt, 0.1)
		local ted = os.clock()
		odPrehledu += dt
		if odPrehledu >= PREHLED then
			odPrehledu = 0
			local postava = hrac.Character
			local kamera = workspace.CurrentCamera
			if postava then
				prohlednout(postava:GetPivot().Position)
			elseif kamera then
				prohlednout(kamera.CFrame.Position)
			end
		end
		local noc = DenNoc.noc()
		snimek += 1
		local pohled = workspace.CurrentCamera
		local oko = if pohled then pohled.CFrame.Position else Vector3.zero
		local poradi = 0
		for _, f in farmy do
			poradi += 1
			if f.uroda:IsDescendantOf(workspace) then
				local klid = vKlidu(f, ted)
				if klid and pohled and not Zaber.vidi(pohled, f.misto.Position + Vector3.new(0, 3, 0), POLOMER) then
					f.mimo = true
				elseif f.mimo or not klid or (snimek + poradi) % 3 == 0 or not zdaleka(f, oko) then
					f.mimo = false -- po navratu do zaberu se srovna hned, velikost i vitr se pocitaji z casu
					krokFarmy(f, ted, dt, noc)
				end
			else
				zrusit(f)
				odPrehledu = PREHLED -- farma se prave stavi znovu: zapsat hned v dalsim snimku
			end
		end
		krokLetu(ted)
		ZivaFarma.provest(davka, true)
	end)
end

return Farmy
