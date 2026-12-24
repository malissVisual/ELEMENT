--!strict
-- Leseni a vsechno kolem staveniste (zadani autora 24. 12.): koliky s provazem, sloupky, lavky, zebrik, cedule
-- s kladivem a u rekonstrukce plachty a cihly pristi urovne. Dily jen postavi a rekne, kdy se ktery ma ukazat
-- (prah pro client/RustDilu); rust a uklid ridi Controllers/Stavebnik. Nic nekoliduje.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)
local RustDilu = require(script.Parent.RustDilu)

local Leseni = {}

local rgb = Color3.fromRGB
local DREVO = rgb(178, 128, 78)
local DREVO_TMAVE = rgb(142, 98, 60)
local PRKNO = rgb(206, 164, 108)
local PROVAZ = rgb(236, 224, 196)
local ZLUTA = rgb(246, 196, 62)
local TMAVA = rgb(44, 48, 62)
local PLACHTA = rgb(92, 138, 190)
local PLACHTA_SVETLA = rgb(226, 230, 236)
local OCEL = rgb(150, 160, 176)

Leseni.PATRO = 3.2 -- vyska jednoho patra
Leseni.LAVKA = 1.05 -- stred lavky za zadni stenou
Leseni.HLOUBKA = 1.75 -- kam az leseni za zadni stenu saha
local SLOUPEK = 0.3

export type Popis = {
	zem: CFrame, -- stred stavby na zemi, leseni stoji za stranou +Z
	px: number, -- polovina delky a hloubky steny, u ktere leseni stoji
	pz: number,
	vyska: number,
	nova: boolean,
	pudorys: CFrame, -- stred celeho pudorysu, -Z = predek
	pul: number, -- jeho polovina
	cihly: number?, -- rekonstrukce habitatu: polovina pudorysu pristi urovne
	barva: Color3,
}
export type Vysledek = {
	kusy: { RustDilu.Kus },
	patra: { { y: number, prah: number } }, -- vyska prken nad zemi a kdy uz drzi
	zebrikX: number,
}

function Leseni.postavit(rodic: Instance, p: Popis): Vysledek
	local kusy: { RustDilu.Kus } = {}
	local function dil(jmeno: string, cf: CFrame, sx: number, sy: number, sz: number, barva: Color3, prah: number): Part
		local d = Studs.dil(rodic, jmeno, cf, Vector3.new(sx, sy, sz), barva)
		d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = false, false, false, false
		table.insert(kusy, RustDilu.kus(d, prah))
		return d
	end
	local zem, px, pz = p.zem, p.px, p.pz

	-- Obrys zakladu: ctyri koliky a provaz (jen nova stavba, rekonstruovana uz stoji)
	if p.nova then
		local s = p.pul - 0.15
		for i, roh in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			dil("Stake", p.pudorys * CFrame.new(roh[1] * s, 0.6, roh[2] * s), 0.35, 1.2, 0.35, DREVO, 0)
			dil("StakeCap", p.pudorys * CFrame.new(roh[1] * s, 1.28, roh[2] * s), 0.45, 0.2, 0.45, ZLUTA, 0)
			local podel = i % 2 == 1
			dil("Rope", p.pudorys * CFrame.new(if podel then 0 else roh[1] * s, 0.85, if podel then roh[2] * s else 0),
				if podel then s * 2 else 0.12, 0.12, if podel then 0.12 else s * 2, PROVAZ, 0)
		end
	end

	-- Cedule s kladivem vlevo vpredu
	local cedule = p.pudorys * CFrame.new(-(p.pul - 1.2), 0, -(p.pul + 0.9))
	dil("SignPost", cedule * CFrame.new(0, 0.7, 0.1), 0.3, 1.4, 0.3, DREVO_TMAVE, 0)
	dil("SignBoard", cedule * CFrame.new(0, 2, 0), 1.9, 1.5, 0.3, ZLUTA, 0)
	dil("SignHandle", cedule * CFrame.new(0, 1.95, -0.2) * CFrame.Angles(0, 0, math.rad(-40)), 0.2, 1.05, 0.12, DREVO_TMAVE, 0)
	dil("SignHammer", cedule * CFrame.new(0, 1.95, -0.22) * CFrame.Angles(0, 0, math.rad(-40)) * CFrame.new(0, 0.42, 0), 0.74, 0.32, 0.14, TMAVA, 0)

	-- Leseni za zadni stenou. U nove stavby roste kousek pred ni, rekonstrukce ho ma cele hned na zacatku.
	local pater = math.clamp(math.floor((p.vyska + 0.8) / Leseni.PATRO), 1, 3)
	local z1, z2 = pz + 0.4, pz + Leseni.HLOUBKA
	local useku = math.max(1, math.ceil(px * 2 / 7.5))
	local krok = (px * 2 - SLOUPEK) / useku
	local zebrikX = px - math.min(1.6, px * 0.45)
	local patra: { { y: number, prah: number } } = {}
	local function kdy(patro: number, poradi: number): number
		if p.nova then
			return math.max(0.02, (patro - 1) * Leseni.PATRO / math.max(p.vyska, 1) * 0.8 - 0.05) + poradi * 0.004
		end
		return 0.012 + (patro - 1) * 0.05 + poradi * 0.003
	end
	for patro = 1, pater do
		local dole = (patro - 1) * Leseni.PATRO
		local n = 0
		for i = 0, useku do
			local x = -px + SLOUPEK / 2 + i * krok
			for _, z in { z1, z2 } do
				n += 1
				dil("Pole", zem * CFrame.new(x, dole + Leseni.PATRO / 2, z), SLOUPEK, Leseni.PATRO, SLOUPEK, if i % 2 == 0 then DREVO else DREVO_TMAVE, kdy(patro, n))
			end
		end
		local y = dole + Leseni.PATRO
		for i = 1, useku do
			n += 1
			dil("Plank", zem * CFrame.new(-px + SLOUPEK / 2 + (i - 0.5) * krok, y, (z1 + z2) / 2), krok + 0.3, 0.2, z2 - z1 + 0.3, if i % 2 == 0 then PRKNO else PRKNO:Lerp(DREVO, 0.3), kdy(patro, n))
		end
		table.insert(patra, { y = y + 0.1, prah = kdy(patro, n) + 0.02 })
		-- Zavetrovani napric krajnim polem
		local delka = math.sqrt(krok * krok + Leseni.PATRO * Leseni.PATRO)
		local sklon = math.atan2(Leseni.PATRO, krok) * (if patro % 2 == 0 then -1 else 1)
		dil("Brace", zem * CFrame.new(-px + SLOUPEK / 2 + krok / 2, dole + Leseni.PATRO / 2, z2 + 0.2) * CFrame.Angles(0, 0, sklon), delka, 0.18, 0.18, DREVO_TMAVE, kdy(patro, n + 1))
		-- Zebrik
		for _, s in { -0.45, 0.45 } do
			dil("LadderRail", zem * CFrame.new(zebrikX + s, dole + Leseni.PATRO / 2 + 0.2, z2 + 0.45), 0.18, Leseni.PATRO + 0.4, 0.2, PRKNO, kdy(patro, n + 2))
		end
		for i = 1, 3 do
			dil("Rung", zem * CFrame.new(zebrikX, dole + (i - 0.4) * Leseni.PATRO / 3, z2 + 0.45), 0.8, 0.16, 0.24, DREVO, kdy(patro, n + 2 + i))
		end
	end

	if not p.nova then
		-- Plachty: na leseni a jedna natazena pres zadni cast stavby
		local vrch = pater * Leseni.PATRO
		for patro = 1, pater do
			for i = 1, useku do
				if (i + patro) % 2 == 0 or useku == 1 then
					local y = (patro - 0.5) * Leseni.PATRO + 0.15
					dil("Tarp", zem * CFrame.new(-px + SLOUPEK / 2 + (i - 0.5) * krok, y, z1 - 0.22), krok - 0.4, Leseni.PATRO - 0.7, 0.14,
						if patro % 2 == 0 then PLACHTA_SVETLA else PLACHTA, 0.09 + (patro * useku + i) * 0.006)
				end
			end
		end
		local delka, sirka = math.clamp(pz * 0.9, 1.6, 5), math.clamp(px * 0.9, 2.4, 8)
		local nahore = math.max(vrch, math.min(p.vyska, vrch + 3)) + 0.35 -- strecha stavby nesmi plachtou prolezt
		local pres = zem * CFrame.new(-px * 0.35, nahore, z1) * CFrame.Angles(math.rad(-6), 0, 0)
		dil("Cover", pres * CFrame.new(0, 0, -delka / 2), sirka, 0.16, delka, PLACHTA, 0.16)
		dil("CoverStripe", pres * CFrame.new(0, 0.03, -delka / 2), sirka * 0.3, 0.16, delka + 0.04, PLACHTA_SVETLA, 0.17)
		dil("CoverPlank", pres * CFrame.new(0, 0.2, -delka * 0.75), sirka + 0.8, 0.2, 0.6, PRKNO, 0.18)
		for _, s in { -0.5, 0.5 } do
			local x = -px * 0.35 + s * sirka
			dil("CoverPole", zem * CFrame.new(x, nahore / 2 - 0.2, z1 - delka + 0.2), 0.22, nahore - 0.4, 0.22, DREVO, 0.15)
			if nahore - vrch > 0.6 then
				dil("CoverPole", zem * CFrame.new(x, (nahore + vrch) / 2, z1 - 0.1), 0.22, nahore - vrch, 0.22, DREVO, 0.15)
			end
		end
		-- Cihly pristi urovne: habitatu roste novy obrys, u domku farmy se rovna hromadka
		local svetla = p.barva:Lerp(Color3.new(1, 1, 1), 0.25)
		local mista: { CFrame } = {}
		local r = p.cihly
		if r then
			local h = r - 0.55
			local naStranu = math.max(3, math.floor(h * 2 / 3.1))
			for strana = 0, 3 do
				for i = 0, naStranu - 1 do
					local x = -h + (i + 0.5) * h * 2 / naStranu
					if strana > 0 or math.abs(x) > 3.4 then -- vpredu zustava branka
						table.insert(mista, p.pudorys * CFrame.Angles(0, strana * math.pi / 2, 0) * CFrame.new(x, 0.4, -h))
					end
				end
			end
		else
			for i = 0, 7 do
				table.insert(mista, zem * CFrame.new(-px - 0.9, 0.3 + math.floor(i / 3) * 0.6, -pz + 0.5 + (i % 3) * 1.1 + math.floor(i / 3) * 0.35) * CFrame.Angles(0, math.pi / 2, 0))
			end
		end
		for i, cf in mista do
			local prah = 0.2 + 0.72 * i / #mista
			if r then
				dil("NewBrick", cf, 1.7, 0.8, 0.8, if i % 2 == 0 then p.barva else svetla, prah)
			else
				dil("NewBrick", cf, 0.95, 0.56, 0.7, if i % 2 == 0 then p.barva else svetla, prah)
			end
		end
		dil("Bucket", p.pudorys * CFrame.new(-(p.pul - 2.9), 0.45, -(p.pul + 0.9)), 0.8, 0.9, 0.8, OCEL, 0.03)
	end
	return { kusy = kusy, patra = patra, zebrikX = zebrikX }
end

return Leseni
