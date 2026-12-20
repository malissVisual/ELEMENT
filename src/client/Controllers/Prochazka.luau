--!strict
-- Mazlicci se ve svem habitatu prochazeji (zadani autora 19. 12.). Jen pohled na klientovi:
-- server stavi modely Tvor_<id> ve slozce Habitat_<id> a v atributech slozky rika, kde je podlaha
-- (Podlaha) a jak daleko od stredu se smi chodit (Vybeh). Nic se neposila ani neuklada.
-- Kdyz hrac prijde blizko, mazlicek se zastavi, otoci se k nemu a chvili stoji. Pak ho muze pozdravit
-- Pozdrav, ktery hybe vnitrnim modelem Vzhled vzhledem k vnejsimu (ten se pri tom smi dal otacet).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Pohyb = require(script.Parent.Parent.PohybMazlicka)

local Prochazka = {}

type Chuze = {
	x: number, -- kde mazlicek je (od stredu podlahy)
	z: number,
	cilX: number,
	cilZ: number,
	smer: number, -- kam se diva (uhel kolem Y)
	ceka: number, -- os.clock(), do kdy stoji
	krok: number, -- faze kroku podle ujite vzdalenosti
	kostra: Pohyb.Kostra?,
	podlaha: CFrame, -- podlaha, pro kterou stav plati (po prestavbe habitatu zacina znovu)
	polomer: number, -- polovina pudorysu modelu (server ji dava do atributu Polomer)
}

local RYCHLOST = 2.4 -- studu za sekundu
local OTACENI = 5 -- jak rychle se otaci (vyssi = rychleji)
local BLIZKO = 17 -- kdyz je hrac takhle blizko, mazlicek se zastavi (Pozdrav zdravi do 14 studu)
local STOJI = 2.2 -- jak dlouho po odchodu hrace jeste stoji (pozdrav trva 1,65 s)
local DOHLED = 170 -- dal od kamery se nic nehybe

local hrac = Players.LocalPlayer
local chuze: { [Model]: Chuze } = setmetatable({}, { __mode = "k" }) :: any
local nahoda = Random.new()

-- Nejkratsi rozdil dvou uhlu
local function rozdil(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

local function novyCil(stav: Chuze, vybeh: number)
	stav.cilX = nahoda:NextNumber(-vybeh, vybeh)
	stav.cilZ = nahoda:NextNumber(-vybeh, vybeh - 1.8) -- pred kulisami zadniho plotu
end

-- Odstup dvou mazlicku je soucet jejich polomeru (mlade 0,6 az 0,8 studu, dospely az 2,2).
-- Kridla se smeji trochu prekryt, proto jen 85 %.
local ODSTUP = 0.85
local POLOMER = 1.6 -- kdyz model polomer nema (zalozni vzhled)

-- Kdyz se z pohledu hrace potkaji dve jmenovky, nechame tu blizsi.
-- Poradi se meni jen pri prekryvu. Na vzdalenych ostrovech to resi MaxDistance.
local function jmenovky(kamera: Camera, tvorove: { Model })
	local radky: { { gui: BillboardGui, bod: Vector3 } } = {}
	for _, tvor in tvorove do
		local vzhled = tvor:FindFirstChild("Vzhled")
		local hlava = vzhled and vzhled:FindFirstChild("Head")
		if not hlava or not hlava:IsA("BasePart") then continue end
		local gui = hlava:FindFirstChildOfClass("BillboardGui")
		if not gui then continue end
		local bod, videt = kamera:WorldToViewportPoint(hlava.Position + kamera.CFrame.UpVector * gui.StudsOffset.Y)
		if videt and bod.Z > 0 then
			table.insert(radky, { gui = gui, bod = bod })
		else
			gui.Enabled = true
		end
	end
	table.sort(radky, function(a, b) return a.bod.Z < b.bod.Z end)
	local ohnisko = kamera.ViewportSize.Y / (2 * math.tan(math.rad(kamera.FieldOfView) / 2))
	for i, r in radky do
		local videt = true
		for j = 1, i - 1 do
			local pred = radky[j]
			local rozdilBodu = r.bod - pred.bod
			local meritko = ohnisko / pred.bod.Z
			if pred.gui.Enabled and math.abs(rozdilBodu.X) < math.min(128, 6 * meritko)
				and math.abs(rozdilBodu.Y) < math.min(22, meritko + 4) then
				videt = false
				break
			end
		end
		r.gui.Enabled = videt
	end
end

local function pohnout(model: Model, podlaha: CFrame, vybeh: number, dt: number, ted: number, clovek: Vector3?, sousede: { Model })
	local stav = chuze[model]
	if not stav or stav.podlaha ~= podlaha then
		local start = podlaha:PointToObjectSpace(model:GetPivot().Position)
		local polomer = model:GetAttribute("Polomer")
		local novy: Chuze = {
			x = math.clamp(start.X, -vybeh, vybeh),
			z = math.clamp(start.Z, -vybeh, vybeh),
			cilX = 0,
			cilZ = 0,
			smer = 0,
			ceka = ted + nahoda:NextNumber(0.3, 2.5),
			krok = nahoda:NextNumber(0, 6),
			podlaha = podlaha,
			polomer = if typeof(polomer) == "number" then polomer else POLOMER,
		}
		novyCil(novy, vybeh)
		chuze[model] = novy
		stav = novy
	end
	local predX, predZ = stav.x, stav.z
	local cilSmer = stav.smer
	local uHrace = false
	if clovek then
		local kde = podlaha:PointToObjectSpace(clovek)
		local dx, dz = kde.X - stav.x, kde.Z - stav.z
		if math.abs(kde.Y) < 12 and dx * dx + dz * dz < BLIZKO * BLIZKO then
			uHrace = true
			stav.ceka = math.max(stav.ceka, ted + STOJI)
			-- Otoci se celem k hraci: Pozdrav zdravi jen toho, kdo stoji pred mazlickem
			if dx * dx + dz * dz > 1 then
				cilSmer = math.atan2(-dx, -dz)
			end
		end
	end
	if not uHrace and ted >= stav.ceka then
		local dx, dz = stav.cilX - stav.x, stav.cilZ - stav.z
		local zbyva = math.sqrt(dx * dx + dz * dz)
		if zbyva < 0.25 then
			stav.ceka = ted + nahoda:NextNumber(1.2, 4.5)
			novyCil(stav, vybeh)
		else
			cilSmer = math.atan2(-dx, -dz)
			-- Jde, az kdyz je skoro otoceny k cili
			if math.abs(rozdil(stav.smer, cilSmer)) < 0.6 then
				local ujde = math.min(zbyva, RYCHLOST * dt)
				stav.x += dx / zbyva * ujde
				stav.z += dz / zbyva * ujde
			end
		end
	end
	-- Mazlicci si nelezou do cesty: kdo je moc blizko jineho, ustoupi a najde si jiny cil
	if not uHrace then
		for _, soused in sousede do
			local jiny = if soused ~= model then chuze[soused] else nil
			if jiny and jiny.podlaha == podlaha then
				local dx, dz = stav.x - jiny.x, stav.z - jiny.z
				local d = math.sqrt(dx * dx + dz * dz)
				local ROZESTUP = (stav.polomer + jiny.polomer) * ODSTUP
				if d < ROZESTUP then
					if d < 0.05 then
						dx, dz, d = nahoda:NextNumber(-1, 1), nahoda:NextNumber(-1, 1), 1
					end
					local ustup = math.min(ROZESTUP - d, RYCHLOST * dt)
					stav.x = math.clamp(stav.x + dx / d * ustup, -vybeh, vybeh)
					stav.z = math.clamp(stav.z + dz / d * ustup, -vybeh, vybeh - 1.8)
					local kCili = math.sqrt((stav.cilX - jiny.x) ^ 2 + (stav.cilZ - jiny.z) ^ 2)
					if kCili < ROZESTUP then
						novyCil(stav, vybeh)
					end
				end
			end
		end
	end
	local draha = math.sqrt((stav.x - predX)^2 + (stav.z - predZ)^2)
	if draha > 0 or math.abs(rozdil(stav.smer, cilSmer)) >= 0.01 then
		stav.smer += rozdil(stav.smer, cilSmer) * math.min(1, dt * OTACENI)
		model:PivotTo(podlaha * CFrame.new(stav.x, 0, stav.z) * CFrame.Angles(0, stav.smer, 0))
	end
	local kamera = workspace.CurrentCamera
	if not kamera then return end
	local kdeJe = model:GetPivot().Position
	local vzdalenost = (kamera.CFrame.Position - kdeJe).Magnitude
	-- Hrac s oddalenou kamerou stoji u mazlicka: jemne pohyby ma videt taky, proto se pocita i vzdalenost postavy
	local postava = Players.LocalPlayer.Character
	if postava then
		vzdalenost = math.min(vzdalenost, (postava:GetPivot().Position - kdeJe).Magnitude + 12)
	end
	if not stav.kostra and vzdalenost <= 46 then
		stav.kostra = Pohyb.priprav(model)
	end
	local kostra = stav.kostra
	if kostra then
		stav.krok += draha / (1.85 * kostra.krok)
		Pohyb.kresli(kostra, ted, stav.krok, draha > 0.001, vzdalenost)
	end
end

function Prochazka.start()
	local minule = os.clock()
	local dalsi = 0
	local dalsiJmena = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		if ted < dalsi then
			return
		end
		dalsi = ted + 1 / 30
		local dt = math.min(ted - minule, 0.2)
		minule = ted
		local ostrovy = workspace:FindFirstChild("Ostrovy")
		local kamera = workspace.CurrentCamera
		if not ostrovy or not kamera then
			return
		end
		local oko = kamera.CFrame.Position
		local zkontrolovat = ted >= dalsiJmena
		if zkontrolovat then dalsiJmena = ted + 0.1 end
		local postava = hrac.Character
		local clovek: Vector3? = if postava then postava:GetPivot().Position else nil
		-- Pri stavbe z nadhledu postava stoji bokem, mazlicci se na ni neohlizeji
		local gui = hrac:FindFirstChildOfClass("PlayerGui")
		local stavba = gui and gui:FindFirstChild("IslandBuilder")
		if stavba and stavba:IsA("ScreenGui") and stavba.Enabled then
			clovek = nil
		end
		for _, ostrov in ostrovy:GetChildren() do
			local obsah = ostrov:FindFirstChild("Obsah")
			if not obsah then
				continue
			end
			for _, slozka in obsah:GetChildren() do
				local podlaha = slozka:GetAttribute("Podlaha")
				local vybeh = slozka:GetAttribute("Vybeh")
				if typeof(podlaha) ~= "CFrame" or typeof(vybeh) ~= "number" then
					continue
				end
				if (podlaha.Position - oko).Magnitude > DOHLED then
					continue
				end
				local tvorove: { Model } = {}
				for _, model in slozka:GetChildren() do
					if model:IsA("Model") and string.sub(model.Name, 1, 5) == "Tvor_" then
						table.insert(tvorove, model)
					end
				end
				for _, model in tvorove do
					pohnout(model, podlaha, vybeh, dt, ted, clovek, tvorove)
				end
				if zkontrolovat and #tvorove > 1 and (podlaha.Position - oko).Magnitude < 50 then
					jmenovky(kamera, tvorove)
				end
			end
		end
	end)
end

return Prochazka
