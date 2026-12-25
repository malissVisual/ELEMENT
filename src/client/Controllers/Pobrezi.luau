--!strict
-- Pobrezi (24. 12.: vice zivota). More koncilo ostrou hranou u pisku. Kolem ostrova proto lezi svetla
-- melcina a bily okraj peny z dilu s vystupky, pena u hrace se pomalu nadechuje jako priboj.
-- U Frostu je misto peny ledova triste.
--
-- Dily vznikaji jen na klientovi (server ani ostatni o nich nevi) a jen u nejblizsich ostrovu: cela
-- skupina, u ktere hrac je (Farmland, Blossom, Frost), a domovske ostrovy dvou nejblizsich sousedu.
-- To je asi 450 stojicich dilu. S nicim nekoliduji a nejdou zasahnout mysi ani paprskem.
-- Hybe se nejvys 60 pruhu peny patnactkrat za sekundu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Studs = require(ReplicatedStorage.Shared.Studs)

local Pobrezi = {}

local rgb = Color3.fromRGB

local SKUPIN = 3 -- kolik nejblizsich domovskych ostrovu ma pobrezi
local PREHLED = 0.5
local DALEKO = 240 -- kdyz je kamera od vsech ostrovu dal (pristav), pobrezi se nemeni
local DRZET = 40 -- o kolik studu musi byt jiny ostrov bliz, aby nahradil ten, ktery pobrezi uz ma
local PENA = 2 -- o kolik studu saha pena za pisek
local MELCINA = 6.5 -- a melcina
local DOSAH_VLN = 170 -- dal od kamery se pena nehybe
local DOSAH_PRUHU = 80 -- a pruh, jehoz okraj je od ni dal nez tolik studu (zmena velikosti dilu je draha)
local NEJVIC_VLN = 60
local ROZKMIT = 0.8 -- o kolik studu se okraj peny vysouva a zasouva
local KROK_VLN = 1 / 15

-- Podle poradi ostrova: pena a melcina
local BARVY = {
	{ rgb(246, 252, 255), rgb(92, 214, 224) },
	{ rgb(255, 240, 246), rgb(120, 214, 228) },
	{ rgb(226, 244, 255), rgb(140, 214, 246) },
}

type Pruh = { dil: Part, cf: CFrame, velikost: Vector3, faze: number }
type Kruh = { ostrov: string, slozka: Folder, stred: Vector3, pena: { Pruh } }

local kruhy: { [string]: Kruh } = {}
local vlni: { Pruh } = {}

-- Stoji ostrov i ve skupine hrace? Dalsi ostrovy jsou bud postavene (Islands), nebo nahled (Zones).
function Pobrezi.stoji(model: Instance, i: number): boolean
	if i == 1 then
		return true
	end
	local dalsi = model:FindFirstChild("Islands")
	if dalsi and dalsi:FindFirstChild(Config.OSTROVY[i].jmeno) then
		return true
	end
	local obsah = model:FindFirstChild("Obsah")
	local zony = obsah and obsah:FindFirstChild("Zones")
	return zony ~= nil and zony:FindFirstChild("Preview_" .. i) ~= nil
end

-- Domovske ostrovy podle vzdalenosti od kamery, nejblizsi prvni, a vzdalenost toho prvniho.
-- drzet = ostrovy, ktere maji pri podobne vzdalenosti prednost (at se na pomezi nestridaji)
function Pobrezi.nejblizsi(oko: Vector3, drzet: { [string]: boolean }?): ({ Model }, number)
	local seznam: { Model } = {}
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if ostrovy then
		for _, m in ostrovy:GetChildren() do
			if m:IsA("Model") then
				table.insert(seznam, m)
			end
		end
	end
	local daleko: { [Model]: number } = {}
	local nejmene = math.huge
	for _, m in seznam do
		-- Meri se k nejblizsimu z ostrovu skupiny, at na Blossomu nevyhraje soused
		local povrch = m:GetPivot()
		local nej = math.huge
		for i in Config.OSTROVY do
			nej = math.min(nej, (Pozemky.stred(povrch, i).Position - oko).Magnitude)
		end
		nejmene = math.min(nejmene, nej)
		daleko[m] = if drzet and drzet[m.Name] then nej - DRZET else nej
	end
	table.sort(seznam, function(a: Model, b: Model): boolean
		return daleko[a] < daleko[b]
	end)
	return seznam, nejmene
end

local function postavit(model: Model, i: number): Kruh
	local slozka = Instance.new("Folder")
	slozka.Name = "Shoreline"
	local povrch = Pozemky.stred(model:GetPivot(), i)
	local hladina = CFrame.new(0, -Config.OSTROV.VYSKA_TRAVY, 0) -- hladina pod travou
	local barvy = BARVY[i] or BARVY[1]
	local function deska(jmeno: string, dal: number, posunX: number, vrch: number, barva: Color3): Model
		local dosah = (if i == 1 then Obrys.NEJVETSI + Obrys.PLAZ else Obrys.ZRICENINA.dal + Obrys.ZRICENINA.polomer) + dal + 4
		return Studs.obrys(slozka, jmeno, povrch * hladina * CFrame.new(posunX, 0, 0), function(x: number, z: number): boolean
			local mx = x + posunX
			-- U mola a privazaneho clunu je hlubsi voda: melcina by prosla trupem lodi
			local za = if i == 1 and z < 0 and math.abs(mx) < 20 then math.min(dal, PENA) else dal
			return mx * mx + z * z <= (Obrys.breh(i, mx, z) + za) ^ 2 or Obrys.kPoloostrovu(i, mx, z) <= Obrys.ZRICENINA.polomer + za
		end, dosah, -0.3, vrch, barva)
	end
	-- Pruhy melciny jsou proti pene posunute o pul dilu, at jejich boky nelezi v jedne rovine
	local melcina = deska("Shallow", MELCINA, 2, 0.06, barvy[2])
	local pena = deska("Foam", PENA, 0, 0.16, barvy[1])
	local pruhy: { Pruh } = {}
	for _, m in { melcina, pena } do
		for _, p in m:GetChildren() do
			if p:IsA("Part") then
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
				p.CastShadow = false
				if m == melcina then
					p.Transparency = 0.35
				else
					local x = povrch:PointToObjectSpace(p.Position).X
					table.insert(pruhy, { dil = p, cf = p.CFrame, velikost = p.Size, faze = x * 0.11 })
				end
			end
		end
	end
	slozka.Parent = workspace
	return { ostrov = model.Name, slozka = slozka, stred = povrch.Position, pena = pruhy }
end

local function prehled(oko: Vector3)
	local chci: { [string]: { model: Model, i: number } } = {}
	local chybi: string? = nil
	local mam: { [string]: boolean } = {}
	for _, k in kruhy do
		mam[k.ostrov] = true
	end
	local ostrovy, nejmene = Pobrezi.nejblizsi(oko, mam)
	-- Uprostred pristavu jsou vsechny ostrovy stejne daleko: pri kazdem otoceni kamery by se jedno
	-- pobrezi zbouralo a jine postavilo
	if nejmene > DALEKO then
		table.clear(vlni)
		return
	end
	for poradi, model in ostrovy do
		if poradi > SKUPIN then
			break
		end
		for i in Config.OSTROVY do
			if i == 1 or (poradi == 1 and Pobrezi.stoji(model, i)) then
				local klic = `{model.Name}_{i}`
				chci[klic] = { model = model, i = i }
				if not kruhy[klic] and not chybi then
					chybi = klic -- jeden ostrov za prehled, at se snimek nezasekne
				end
			end
		end
	end
	for klic, k in kruhy do
		if not chci[klic] then
			k.slozka:Destroy()
			kruhy[klic] = nil
		end
	end
	if chybi then
		local c = chci[chybi]
		kruhy[chybi] = postavit(c.model, c.i)
	end
	-- Hybe se jen pena ostrovu, u ktereho kamera je
	table.clear(vlni)
	local nejbliz = DOSAH_VLN
	local vybrany: Kruh? = nil
	for _, k in kruhy do
		local d = (k.stred - oko).Magnitude
		if d < nejbliz then
			nejbliz = d
			vybrany = k
		end
	end
	if vybrany then
		-- Pruh ma okraj na dvou brezich; hybe se, jen kdyz je kamera aspon k jednomu blizko
		for _, p in vybrany.pena do
			local m = p.cf:PointToObjectSpace(oko)
			local kBrehu = math.abs(math.abs(m.Z) - p.velikost.Z / 2)
			if m.X * m.X + kBrehu * kBrehu < DOSAH_PRUHU * DOSAH_PRUHU then
				table.insert(vlni, p)
				if #vlni >= NEJVIC_VLN then
					break
				end
			end
		end
	end
end

local function vlny()
	local ted = os.clock()
	for _, p in vlni do
		-- Pruh vede pres cely ostrov, natazenim se tedy pohne okraj na obou brezich a prostredek lezi v pisku
		local a = ROZKMIT * math.sin(ted * 1.25 + p.faze) + 0.25 * math.sin(ted * 2.1 + p.faze * 3)
		p.dil.Size = Vector3.new(p.velikost.X, p.velikost.Y, math.max(0.4, p.velikost.Z + 2 * a))
		p.dil.CFrame = p.cf
	end
end

function Pobrezi.start()
	local odPrehledu = PREHLED
	while true do
		local dt = task.wait(KROK_VLN)
		local kamera = workspace.CurrentCamera
		if not kamera then
			continue
		end
		odPrehledu += dt
		if odPrehledu >= PREHLED then
			odPrehledu = 0
			prehled(kamera.CFrame.Position)
		end
		vlny()
	end
end

return Pobrezi
