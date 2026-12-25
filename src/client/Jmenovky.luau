--!strict
-- Cedulky mazlicku ve vybehu ("Junior Bloomtail · Lv 6"). Na obrazovce jich smi byt jen tolik, kolik se da
-- precist: jen u hrace, nikdy pres sebe, pres jmenovku partaka ani pres bublinu s pranim. Kdyz se dve
-- potkaji, zustane ta u blizsiho mazlicka.

local CollectionService = game:GetService("CollectionService")

local Jmenovky = {}

-- Znacka na cedulkach, kterym mazlicci ve vybehu uhybaji (jmenovka partaka, bublina s pranim)
Jmenovky.PREDNOST = "PetTagFirst"

local DOSAH = 24 -- studu od postavy: dal uz jmeno nikoho nezajima
local NEJVIC = 4
local MEZERA = 6 -- px mezi cedulkami
local NAVRAT = 12 -- schovana se vrati, az kdyz ma o tolik px vic mista (jinak by na hrane blikala)
local PISMO = 5.6 -- px na znak pri velikosti textu 14

type Obdelnik = { x: number, y: number, w: number, h: number }

local function prekryv(a: Obdelnik, b: Obdelnik, mezera: number): boolean
	return math.abs(a.x - b.x) < (a.w + b.w) / 2 + mezera and math.abs(a.y - b.y) < (a.h + b.h) / 2 + mezera
end

-- Stred tabule na obrazovce
local function kde(kamera: Camera, gui: BillboardGui): Vector3?
	local nese = gui.Adornee or gui.Parent
	if not nese or not nese:IsA("BasePart") then
		return nil
	end
	local bod, videt = kamera:WorldToViewportPoint(nese.Position + kamera.CFrame:VectorToWorldSpace(gui.StudsOffset) + gui.StudsOffsetWorldSpace)
	return if videt and bod.Z > 0 then bod else nil
end

function Jmenovky.srovnat(kamera: Camera, tvorove: { Model }, postava: Vector3?)
	local obsazeno: { Obdelnik } = {}
	for _, gui in CollectionService:GetTagged(Jmenovky.PREDNOST) do
		if gui:IsA("BillboardGui") and gui.Enabled then
			local bod = kde(kamera, gui)
			if bod and bod.Z <= gui.MaxDistance then
				local w, h = gui.Size.X.Offset, gui.Size.Y.Offset
				local deska = gui:FindFirstChild("Plate")
				if deska and deska:IsA("GuiObject") and deska.AbsoluteSize.X > 0 then
					w = deska.AbsoluteSize.X
				end
				table.insert(obsazeno, { x = bod.X, y = bod.Y - gui.SizeOffset.Y * h, w = w, h = h })
			end
		end
	end
	local radky: { { gui: BillboardGui, dal: number, misto: Obdelnik } } = {}
	for _, tvor in tvorove do
		local vzhled = tvor:FindFirstChild("Vzhled")
		local hlava = vzhled and vzhled:FindFirstChild("Head")
		local gui = hlava and hlava:FindFirstChild("PetTag")
		if not gui or not gui:IsA("BillboardGui") or not hlava:IsA("BasePart") then
			continue
		end
		local dal = if postava then ((tvor:GetPivot().Position - postava) * Vector3.new(1, 0, 1)).Magnitude else math.huge
		-- Schovany model (scena lihnuti) jeste jmeno nema
		local bod = if dal <= DOSAH and hlava.LocalTransparencyModifier < 0.5 then kde(kamera, gui) else nil
		if bod then
			local znaku = gui:GetAttribute("Znaku")
			local w = (if typeof(znaku) == "number" then znaku else 20) * PISMO + 18
			-- Videna ma malou vyhodu, at se dve stejne daleke nestridaji
			table.insert(radky, { gui = gui, dal = dal - (if gui.Enabled then 1.5 else 0), misto = { x = bod.X, y = bod.Y, w = w, h = gui.Size.Y.Offset } })
		else
			gui.Enabled = false
		end
	end
	table.sort(radky, function(a, b) return a.dal < b.dal end)
	local videt = 0
	for _, r in radky do
		local volno = videt < NEJVIC
		for _, o in obsazeno do
			if not volno or prekryv(r.misto, o, if r.gui.Enabled then MEZERA else NAVRAT) then
				volno = false
				break
			end
		end
		r.gui.Enabled = volno
		if volno then
			videt += 1
			table.insert(obsazeno, r.misto)
		end
	end
end

return Jmenovky
