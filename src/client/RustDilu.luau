--!strict
-- Stavba po dilech na miste (24. 12.): kazdy dil se objevi tam, kam patri, jen vyskoci kousek zespodu a doroste.
-- Nic neleti vzduchem. Poradi urcuje `prah` (0 az 1): dil se ukaze, az na nej dojde hotova cast stavby.
-- Pouziva Controllers/Stavebnik na stavbu i na leseni.
--   nova(kusy)                       schova dily, ktere jeste nestoji
--   krok(sada, podil, ted, skocit)   ukaze, na co prisla rada; bez skocit rovnou hotove (prichod pozdeji, dalka)
--   vratit(sada)                     vsechno stoji a je videt
local RustDilu = {}

local VYSKOK = 0.3 -- sekund, nez dil doroste
local ZESPODU = 0.55 -- studu, o ktere vyjede
local PRESAH = 1.7

export type Kus = {
	dil: BasePart,
	cf: CFrame,
	velikost: Vector3,
	prah: number,
	jenUkazat: boolean, -- hybe s nim nekdo jiny (Controllers/Pohyby)
	stav: number, -- 0 = skryty, 1 = prave vyskakuje, 2 = stoji
	od: number,
}
export type Sada = {
	kusy: { Kus },
	dalsi: number,
	rostou: { Kus },
	neserazeno: boolean,
	posledni: Kus?, -- naposledy ukazany dil: tam prave stavebnik pracuje
}

function RustDilu.kus(dil: BasePart, prah: number, jenUkazat: boolean?): Kus
	return { dil = dil, cf = dil.CFrame, velikost = dil.Size, prah = prah, jenUkazat = jenUkazat == true, stav = 0, od = 0 }
end

function RustDilu.nova(kusy: { Kus }): Sada
	for _, k in kusy do
		k.dil.LocalTransparencyModifier = 1
	end
	return { kusy = kusy, dalsi = 1, rostou = {}, neserazeno = true, posledni = nil }
end

function RustDilu.pridat(s: Sada, k: Kus)
	k.dil.LocalTransparencyModifier = 1
	table.insert(s.kusy, k)
	s.neserazeno = true
end

local function podlePrahu(a: Kus, b: Kus): boolean
	return a.prah < b.prah
end

local function stoji(k: Kus)
	k.stav = 2
	if k.dil.Parent and not k.jenUkazat then
		k.dil.Size = k.velikost
		k.dil.CFrame = k.cf
	end
end

-- Vraci, kolik dilu se prave ukazalo
function RustDilu.krok(s: Sada, podil: number, ted: number, skocit: boolean): number
	if s.neserazeno then
		s.neserazeno = false
		table.sort(s.kusy, podlePrahu)
		s.dalsi = 1
	end
	local novych = 0
	while true do
		local k = s.kusy[s.dalsi]
		if not k or k.prah > podil then
			break
		end
		s.dalsi += 1
		if k.stav == 0 then
			k.dil.LocalTransparencyModifier = 0
			if skocit and not k.jenUkazat then
				k.stav = 1
				k.od = ted
				table.insert(s.rostou, k)
			else
				k.stav = 2
			end
			s.posledni = k
			novych += 1
		end
	end
	for i = #s.rostou, 1, -1 do
		local k = s.rostou[i]
		local t = (ted - k.od) / VYSKOK
		if t >= 1 or k.dil.Parent == nil then
			stoji(k)
			s.rostou[i] = s.rostou[#s.rostou]
			s.rostou[#s.rostou] = nil
		else
			local u = t - 1
			local p = 1 + (PRESAH + 1) * u * u * u + PRESAH * u * u -- vyjede pres 1 a usadi se
			k.dil.Size = k.velikost * math.max(0.25 + 0.75 * p, 0.05)
			k.dil.CFrame = k.cf - Vector3.new(0, ZESPODU * (1 - p), 0)
		end
	end
	return novych
end

-- Schovane dily znovu schova: rezim Build pri presunu jine stavby vraci LocalTransparencyModifier na nulu
function RustDilu.dohlednout(s: Sada)
	for i = s.dalsi, #s.kusy do
		local k = s.kusy[i]
		if k.stav == 0 and k.dil.LocalTransparencyModifier < 1 then
			k.dil.LocalTransparencyModifier = 1
		end
	end
end

function RustDilu.vratit(s: Sada)
	for _, k in s.kusy do
		if k.stav == 0 then
			k.dil.LocalTransparencyModifier = 0
			k.stav = 2
		elseif k.stav == 1 then
			stoji(k)
		end
	end
	table.clear(s.rostou)
	s.dalsi = #s.kusy + 1
end

return RustDilu
