--!strict
-- Stavebnice voxelovych mazlicku (predloha autora 24. 12.: hranate detaily, vrstvene peri, kazda faze jina stavba).
-- Podoba se pise v kostickach: celo k -Z, x = 0 stred, y = 0 zem. Cisla se na mrizku StudsPets prevedou az
-- v P.hotovo, takze si kazda faze voli vlastni vysku. Dily smi byt natocene: uhly { ry, rx, rz } ve stupnich,
-- nejdriv rz, pak rx, pak ry. Pero roste od korene ve smeru sve osy Y: { 0, 0, 0 } nahoru, rx = 90 dozadu,
-- rz = -90 doprava (+X), ry otoci smer kolem svisle osy.
--
-- Jmeno dilu urcuje, s cim se hybe (client/PohybMazlicka): Wing kridlo podle strany, Tail ocas, Paw a Toe tlapky
-- ctyrnohych, Noha nohy dvounozcu, Body Chest Belly Ruff Shell Leaf Spine Stripe Glow telo, ostatni hlava.
-- Povinne jsou Head (kloub krku, jmenovka) a Body; klouby kridel a ocasu se pocitaji z nejvyssiho dilu Body.
-- Eye pri mrknuti splaskne, Iris a Shine zmizi, nejnizsi Beak je celist.
local PetiStavba = {}

export type Uhly = { number }
export type Dil = {
	jmeno: string, rgb: number,
	x: number, y: number, z: number, -- stred
	sx: number, sy: number, sz: number,
	ry: number, rx: number, rz: number,
	sviti: boolean?,
}
export type Dily = { Dil }

-- Kvadr zadany stredem spodku (pred natocenim); natoceni je kolem stredu dilu
function PetiStavba.kvadr(d: Dily, jmeno: string, rgb: number, x: number, y: number, z: number, sx: number, sy: number, sz: number, uhly: Uhly?, sviti: boolean?)
	local u = uhly or { 0, 0, 0 }
	table.insert(d, {
		jmeno = jmeno, rgb = rgb, x = x, y = y + sy / 2, z = z, sx = sx, sy = sy, sz = sz,
		ry = u[1], rx = u[2], rz = u[3], sviti = sviti,
	})
end

-- Bod v osach natoceneho dilu prevedeny do os modelu
function PetiStavba.smer(uhly: Uhly, x: number, y: number, z: number): (number, number, number)
	local ry, rx, rz = math.rad(uhly[1]), math.rad(uhly[2]), math.rad(uhly[3])
	x, y = x * math.cos(rz) - y * math.sin(rz), x * math.sin(rz) + y * math.cos(rz)
	y, z = y * math.cos(rx) - z * math.sin(rx), y * math.sin(rx) + z * math.cos(rx)
	x, z = x * math.cos(ry) + z * math.sin(ry), z * math.cos(ry) - x * math.sin(ry)
	return x, y, z
end

-- Pero (i roh, ostruha, chlup) z clanku { delka, barva, sviti } od korene ke spicce.
-- zuzeni = o kolik je kazdy dalsi clanek uzsi, mezera = odstup posledniho clanku (odletujici kosticka).
export type Clanek = { any }
function PetiStavba.pero(d: Dily, jmeno: string, x: number, y: number, z: number, uhly: Uhly, sirka: number, tloustka: number, clanky: { Clanek }, zuzeni: number?, mezera: number?)
	local kde = 0
	for i, c in clanky do
		local delka = c[1] :: number
		if i == #clanky and mezera then
			kde += mezera
		end
		local uzsi = 1 - (zuzeni or 0.1) * (i - 1)
		local presah = if i < #clanky then 0.4 else 0 -- clanky do sebe kousek zajedou, at pri otoceni neni skvira
		local ox, oy, oz = PetiStavba.smer(uhly, 0, kde + (delka + presah) / 2, 0)
		table.insert(d, {
			jmeno = jmeno, rgb = c[2] :: number, x = x + ox, y = y + oy, z = z + oz,
			sx = sirka * uzsi, sy = delka + presah, sz = tloustka * uzsi,
			ry = uhly[1], rx = uhly[2], rz = uhly[3], sviti = c[3] :: boolean?,
		})
		kde += delka
	end
end

-- Druha strana tela: zkopiruje zrcadlove vsechno od dilu `od` (vychozi 1)
function PetiStavba.zrcadlit(d: Dily, od: number?)
	for i = od or 1, #d do
		local a = d[i]
		table.insert(d, {
			jmeno = a.jmeno, rgb = a.rgb, x = -a.x, y = a.y, z = a.z, sx = a.sx, sy = a.sy, sz = a.sz,
			ry = -a.ry, rx = a.rx, rz = -a.rz, sviti = a.sviti,
		})
	end
end

-- Otoci hotovou cast (kridlo, prst) od dilu `od` kolem svisle osy v bode x, z
function PetiStavba.pootocit(d: Dily, od: number, x: number, z: number, uhel: number)
	local c, s = math.cos(math.rad(uhel)), math.sin(math.rad(uhel))
	for i = od, #d do
		local a = d[i]
		local dx, dz = a.x - x, a.z - z
		a.x, a.z = x + dx * c + dz * s, z + dz * c - dx * s
		a.ry += uhel
	end
end

-- Zvetsi hotovou cast (hlavu, kridlo) od dilu `od` kolem bodu x, y, z
function PetiStavba.zvetsit(d: Dily, od: number, x: number, y: number, z: number, kolik: number)
	for i = od, #d do
		local a = d[i]
		a.x, a.y, a.z = x + (a.x - x) * kolik, y + (a.y - y) * kolik, z + (a.z - z) * kolik
		a.sx, a.sy, a.sz = a.sx * kolik, a.sy * kolik, a.sz * kolik
	end
end

-- Zaobleny kus: vrstvy { barva, y, vyska, z, sirka, hloubka } s uriznutymi rohy
function PetiStavba.vrstvy(d: Dily, jmeno: string, x: number, roh: number, seznam: { { number } })
	for _, v in seznam do
		PetiStavba.kvadr(d, jmeno, v[1], x, v[2], v[4], v[5], v[3], v[6] - 2 * roh)
		if roh > 0 then
			PetiStavba.kvadr(d, jmeno, v[1], x, v[2] + 0.12, v[4], v[5] - 2 * roh, v[3] - 0.24, v[6])
		end
	end
end

-- Vejir per mezi dvema krajnimi: kazda hodnota jde plynule od prvniho k poslednimu peru.
-- `clanky` vrati clanky i-teho pera, `navic` jeho delku neresi. Pera se stridave predkladaji pres sebe.
export type Vejir = {
	pocet: number, od: { number }, po: { number }, -- koren x, y, z
	uhelOd: Uhly, uhelPo: Uhly,
	sirka: number, tloustka: number, zuzeni: number?,
	clanky: (i: number, u: number) -> { Clanek },
}
function PetiStavba.vejir(d: Dily, jmeno: string, v: Vejir)
	for i = 1, v.pocet do
		local u = if v.pocet > 1 then (i - 1) / (v.pocet - 1) else 0
		local function mezi(a: { number }, b: { number }, k: number): number
			return a[k] + (b[k] - a[k]) * u
		end
		PetiStavba.pero(d, jmeno, mezi(v.od, v.po, 1), mezi(v.od, v.po, 2), mezi(v.od, v.po, 3) + (i % 2) * 0.55,
			{ mezi(v.uhelOd, v.uhelPo, 1), mezi(v.uhelOd, v.uhelPo, 2), mezi(v.uhelOd, v.uhelPo, 3) },
			v.sirka, v.tloustka, v.clanky(i, u), v.zuzeni)
	end
end

-- Rada supin nebo per vedle sebe na hrudi (z < 0) nebo na zadech (z > 0). Krajni jsou vys a bliz k telu, takze
-- rady nad sebou davaji stupnity limec do spice. sklon > 0 = spodek pera odstava od tela.
export type Rada = { pocet: number, y: number, z: number, sirka: number, vyska: number, tloustka: number, zvednuti: number, dozadu: number, sklon: number? }
function PetiStavba.rada(d: Dily, jmeno: string, rgb: number, r: Rada)
	for i = 1, r.pocet do
		local o = i - (r.pocet + 1) / 2
		local a = math.abs(o)
		local ven = if r.z < 0 then -1 else 1
		local vic = if i % 2 == 0 then 0.18 else 0
		PetiStavba.kvadr(d, jmeno, rgb, o * r.sirka, r.y + a * r.zvednuti, r.z + ven * (vic - a * a * r.dozadu), r.sirka + 0.1, r.vyska, r.tloustka, { ven * o * 7, -ven * (r.sklon or 0), 0 })
	end
end

-- Hranate oko: tmavy ctverec a bily odlesk v hornim rohu. tvar = rovina obliceje
function PetiStavba.oci(d: Dily, x: number, y: number, tvar: number, sirka: number, vyska: number, odlesk: number, barva: number?)
	for _, strana in { -1, 1 } do
		PetiStavba.kvadr(d, "Eye", barva or 0x181A28, strana * x, y, tvar, sirka, vyska, 0.9)
		PetiStavba.kvadr(d, "Shine", 0xFFFFFF, strana * x - sirka * 0.17, y + vyska * 0.88 - odlesk, tvar - 0.4, odlesk, odlesk, 0.5)
	end
end

-- Ptaci pazour: kotnik a prsty do vejire, kazdy ma clanek a spicku zahnutou k zemi. Jedna noha, druhou da zrcadlit.
export type Pazour = { x: number, z: number, prst: number, sirka: number, rozevreni: number, barva: number, spicka: number, vzadu: boolean? }
function PetiStavba.pazour(d: Dily, p: Pazour)
	local w = p.sirka
	local od = #d + 1
	PetiStavba.kvadr(d, "Noha", p.barva, p.x, w * 0.55, p.z, w * 1.5, w * 1.05, w * 1.5)
	local smery = { -p.rozevreni, 0, p.rozevreni }
	if p.vzadu then
		table.insert(smery, 180)
	end
	for i, uhel in smery do
		local delka = p.prst * (if i == 2 then 1.12 elseif i == 4 then 0.6 else 1)
		local prvni = #d + 1
		PetiStavba.kvadr(d, "Noha", p.barva, p.x, w * 0.42 + i * 0.05, p.z - w * 0.4 - delka / 2, w, w * 0.72, delka, { 0, -7, 0 })
		PetiStavba.kvadr(d, "Noha", p.spicka, p.x, 0, p.z - w * 0.4 - delka - w * 0.3, w * 0.94, w * 0.95, w * 0.85)
		PetiStavba.pootocit(d, prvni, p.x, p.z, uhel)
	end
	return od
end

-- Stejne kosticky tesne vedle sebe spoji do jedne (jen rovne dily stejneho jmena, barvy a prurezu)
function PetiStavba.sloucit(d: Dily)
	local function stejne(a: number, b: number): boolean
		return math.abs(a - b) < 0.01
	end
	local i = 1
	while i <= #d do
		local a = d[i]
		local j = i + 1
		while j <= #d do
			local b = d[j]
			local spojeno = false
			if a.jmeno == b.jmeno and a.rgb == b.rgb and a.sviti == b.sviti and a.ry == 0 and a.rx == 0 and a.rz == 0 and b.ry == 0 and b.rx == 0 and b.rz == 0 then
				local yz, xz, xy = stejne(a.y, b.y) and stejne(a.sy, b.sy), stejne(a.x, b.x) and stejne(a.sx, b.sx), stejne(a.z, b.z) and stejne(a.sz, b.sz)
				if yz and xy and math.abs(a.x - b.x) <= (a.sx + b.sx) / 2 + 0.01 then
					local od, po = math.min(a.x - a.sx / 2, b.x - b.sx / 2), math.max(a.x + a.sx / 2, b.x + b.sx / 2)
					a.x, a.sx, spojeno = (od + po) / 2, po - od, true
				elseif xz and xy and math.abs(a.y - b.y) <= (a.sy + b.sy) / 2 + 0.01 then
					local od, po = math.min(a.y - a.sy / 2, b.y - b.sy / 2), math.max(a.y + a.sy / 2, b.y + b.sy / 2)
					a.y, a.sy, spojeno = (od + po) / 2, po - od, true
				elseif yz and xz and math.abs(a.z - b.z) <= (a.sz + b.sz) / 2 + 0.01 then
					local od, po = math.min(a.z - a.sz / 2, b.z - b.sz / 2), math.max(a.z + a.sz / 2, b.z + b.sz / 2)
					a.z, a.sz, spojeno = (od + po) / 2, po - od, true
				end
			end
			if spojeno then
				table.remove(d, j)
				j = i + 1
			else
				j += 1
			end
		end
		i += 1
	end
end

-- Dve prekryte plochy ve stejne rovine by blikaly. Pozdejsi dil se o kousek zvetsi; resi i pera natocena stejne.
local ROVINA, ODLEPIT = 0.07, 0.16 -- v kostickach
function PetiStavba.odlepit(d: Dily)
	for _ = 1, 4 do
		local zmena = false
		for i = 2, #d do
			local a = d[i]
			local va = { a.sx, a.sy, a.sz }
			local uhly = { a.ry, a.rx, a.rz }
			-- Osy dilu v osach modelu: rozdil stredu se podle nich prevede do os dilu
			local osy: { { number } } = {}
			for osa = 1, 3 do
				local x, y, z = PetiStavba.smer(uhly, if osa == 1 then 1 else 0, if osa == 2 then 1 else 0, if osa == 3 then 1 else 0)
				osy[osa] = { x, y, z }
			end
			for j = 1, i - 1 do
				local b = d[j]
				if a.ry ~= b.ry or a.rx ~= b.rx or a.rz ~= b.rz then
					continue
				end
				local vb = { b.sx, b.sy, b.sz }
				local posun: { number } = {}
				for osa = 1, 3 do
					local o = osy[osa]
					posun[osa] = (a.x - b.x) * o[1] + (a.y - b.y) * o[2] + (a.z - b.z) * o[3]
				end
				local function prekryv(osa: number): boolean
					return (va[osa] + vb[osa]) / 2 - math.abs(posun[osa]) > 0.03
				end
				for osa = 1, 3 do
					if prekryv(osa % 3 + 1) and prekryv((osa + 1) % 3 + 1) then
						local nahore, dole = posun[osa] + (va[osa] - vb[osa]) / 2, posun[osa] - (va[osa] - vb[osa]) / 2
						if math.abs(nahore) < ROVINA or math.abs(dole) < ROVINA then
							va[osa] += ODLEPIT
							zmena = true
						end
					end
				end
			end
			a.sx, a.sy, a.sz = va[1], va[2], va[3]
		end
		if not zmena then
			break
		end
	end
end

-- Dokonci podobu: spoji, co jde, odlepi plochy, zvedne ji na zem a prevede kosticky na mrizku StudsPets.
-- vyska = vyska modelu v mrizce (ve studech = vyska * StudsPets.KROK[faze]) od zeme po `vrch` kosticek
function PetiStavba.hotovo(d: Dily, vrch: number, vyska: number): Dily
	PetiStavba.sloucit(d)
	PetiStavba.odlepit(d)
	local k = vyska / vrch
	for _, a in d do
		-- Pod zem nic nesmi: rovny dil, ktery odlepeni posunulo dolu, se zase zvedne
		if a.ry == 0 and a.rx == 0 and a.rz == 0 and a.y - a.sy / 2 < 0 then
			a.y = a.sy / 2
		end
		a.x, a.y, a.z = a.x * k, a.y * k, a.z * k
		a.sx, a.sy, a.sz = a.sx * k, a.sy * k, a.sz * k
	end
	return d
end

return PetiStavba
