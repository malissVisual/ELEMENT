--!strict
-- Studs styl (prani autora, 19. 12.): klasicke vystupky Robloxu na hranatych dilech z plastu.
-- Vystupky kresli engine sam (SurfaceType.Studs), ale jen na kvadrech. Kulate plochy proto
-- skladame z rovnych pruhu (Studs.kruh), aby mely vystupky i ostrovy a molo.
local Studs = {}

local STRANY = { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" }

-- Hranaty dil z plastu s vystupky. jenBoky = horni strana zustane hladka (napr. pod napisem).
function Studs.povrch(dil: BasePart, jenBoky: boolean?)
	dil.Material = Enum.Material.Plastic
	for _, strana in STRANY do
		local hladka = jenBoky and strana == "TopSurface"
		(dil :: any)[strana] = if hladka then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
	end
end

-- Novy ukotveny kvadr s vystupky
function Studs.dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	Studs.povrch(p)
	p.Parent = rodic
	return p
end

-- Kruhova deska z rovnych pruhu. stred = stred kruhu, spodek a vrch jsou vysky vzhledem k nemu.
-- Delky pruhu jsou cela suda cisla, takze vystupky sousednich pruhu na sebe navazuji.
function Studs.kruh(
	rodic: Instance,
	jmeno: string,
	stred: CFrame,
	polomer: number,
	spodek: number,
	vrch: number,
	barva: Color3,
	sirka: number?
): Model
	local w = sirka or 4
	local vyska = vrch - spodek
	local model = Instance.new("Model")
	model.Name = jmeno
	local pocet = math.ceil(polomer / w)
	for i = -pocet, pocet - 1 do
		local x = (i + 0.5) * w
		if math.abs(x) < polomer then
			local pul = math.floor(math.sqrt(polomer * polomer - x * x) + 0.5)
			if pul >= 1 then
				Studs.dil(model, "Strip", stred * CFrame.new(x, spodek + vyska / 2, 0), Vector3.new(w, vyska, pul * 2), barva)
			end
		end
	end
	model.WorldPivot = stred
	model.Parent = rodic
	return model
end

return Studs
