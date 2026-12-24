--!strict
-- Okno Nests podle navrhu z Figmy (24. 12.): vrsek veze s trema hnizdy vedle sebe pod oblohou, kde pluji
-- mraky. Vejce se kyvou, poslednich deset sekund se klepou a hotove poskakuje a zari. Dole je rychlost
-- hnizd za gemy (az s otevrenou jeskyni, client/Gemy) a balicky
-- gemu za Robuxy (balicek bez id se neukaze, misto nich je rada, kde gemy brat).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gemy = require(script.Parent.Gemy)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local OknoHnizda = {}

export type Vejce = { druh: string, zbyva: number, cas: number? }
export type Sluzby = {
	vejce: (hnizdo: number) -> Vejce?, -- zbyva = sekundy prave ted (i zlomky)
	pocetHnizd: () -> number,
	koupenoHnizd: () -> number,
	rychlost: () -> number, -- uroven rychlosti hnizd
	gemy: () -> number,
	zlato: () -> number,
	vybratMisto: (hnizdo: number) -> (),
	obchod: () -> (),
}

local HNIZD = 3
local W, H = 732, 246 -- jeviste
local KROK = 11 -- vzdalenost hnizd ve scene
local VEJCE = 1.2 -- kolikrat je vejce v okne vetsi nez ve hnizde na vezi (autor 24. 12.: vetsi vejce)
local DILY_HNIZDA: { [string]: boolean } = { NestBase = true, Hnizdo = true, Rim = true, Twig = true }
local hex = Color3.fromHex
local BARVA = Styl.AKCENT.Hrad
local BARVA_GEMU = hex("2E9CC8")

type Karta = {
	ram: Frame,
	obtah: UIStroke,
	podklad: string, -- cim je karta prave obarvena
	jmeno: TextLabel,
	pruh: Frame,
	vypln: Frame,
	cas: TextLabel,
	akce: Styl.Tlacitko,
	zamek: Frame,
	zare: Frame,
	model: Model?,
	klic: string,
	vejce: PVInstance?,
	vychozi: CFrame,
	rezim: string,
	druh: string,
	nejvic: number,
	zmena: number, -- kdy se v hnizde neco zmenilo (nove vejce prileti shora)
}

function OknoHnizda.postavit(sluzby: Sluzby): () -> ()
	local okno = Okna.nove("Hrad", "Nests", "Hrad", Texty.HRAD, 176)
	local panel, prst = okno.panel, okno.prst
	local gemy = Styl.cip(panel, "Gems", 446, -16, 120, 40, Styl.VNITREK, "Gemy", 19)
	local zlato = Styl.cip(panel, "Gold", 574, -16, 120, 40, Styl.VNITREK, "Zlato", 19)

	local obloha = Styl.ram(panel, "TowerTop", 14, 56, W, H, nil, 16)
	obloha.BackgroundTransparency = 0
	obloha.ClipsDescendants = true
	Styl.obtah(obloha, BARVA:Lerp(Styl.PANEL, 0.25), 3)
	Scenka.prechod(obloha, hex("4A94D0"), hex("A9D3E8"))
	local mraky: { { f: Frame, rychlost: number, od: number, y: number } } = {}
	for i, m in { { 90, 26, 34 }, { 130, 9, 66 }, { 70, 18, 96 }, { 110, 13, 18 } } do
		local f = Styl.ram(obloha, "Cloud", 0, m[3], m[1], 20, Color3.new(1, 1, 1), 10)
		f.BackgroundTransparency = 0.25
		Styl.ram(f, "Puff", m[1] * 0.25, -12, m[1] * 0.42, 24, Color3.new(1, 1, 1), 12).BackgroundTransparency = 0.25
		mraky[i] = { f = f, rychlost = m[2], od = i * 211, y = m[3] }
	end
	local pohled, kamera = Scenka.pohled(obloha, 24)
	pohled.ZIndex = 2
	-- Zed veze pres celou sirku
	for i = -4, 4 do
		Scenka.kvadr(pohled, "Wall", i * 4.4, -4.9, 2.6, 4.4, 6, 3, if i % 2 == 0 then hex("C79A63") else hex("B98B56"))
		if i % 2 == 0 then
			Scenka.kvadr(pohled, "Merlon", i * 4.4, -1.5, 3, 2.6, 1.2, 1.6, hex("DDB57C"))
		end
	end

	local karty: { Karta } = {}
	local X = { 34, 268, 502 }
	for n = 1, HNIZD do
		local zare = Styl.ram(obloha, "Glow", X[n] + 98, 78, 150, 150, Styl.ZLATA, 75)
		zare.AnchorPoint = Vector2.new(0.5, 0.5)
		zare.BackgroundTransparency = 1
		local ram = Styl.ram(obloha, "Nest" .. n, X[n], 166, 196, 76, nil, 13) -- kostka pod hnizdem v barve vejce
		ram.BackgroundTransparency = 0
		ram.ZIndex = 3
		local obtah = Styl.obtah(ram, Styl.INK, 2)
		local jmeno = Styl.text(ram, "Name", 8, 2, 180, 27, 21)
		Styl.obrys(jmeno, 2.2)
		local pruh = Styl.ram(ram, "Progress", 12, 35, 172, 32, Styl.INK, 10)
		Styl.obtah(pruh, Styl.INK, 2)
		local vypln = Styl.ram(pruh, "Fill", 0, 0, 0, 32, Styl.MODRA, 10)
		Styl.okraj(vypln, 32, 6)
		local cas = Styl.text(pruh, "Time", 0, 2, 172, 28, 20)
		cas.ZIndex = 2
		Styl.obrys(cas, 2)
		local akce = Styl.tlacitko(ram, "Action", 12, 29, 172, 42, Styl.ZELENA, 19, "Gemy", 22)
		local zamek = Obrazky.ikona(obloha, "Zamek", UDim2.fromOffset(X[n] + 98, 100), 50)
		zamek.ZIndex = 4
		local k: Karta = {
			ram = ram, obtah = obtah, podklad = "", jmeno = jmeno, pruh = pruh, vypln = vypln, cas = cas, akce = akce, zamek = zamek, zare = zare,
			model = nil, klic = "", vejce = nil, vychozi = CFrame.identity, rezim = "", druh = "", nejvic = 0, zmena = 0,
		}
		karty[n] = k
		prst(akce.t, function()
			if k.rezim == "lihnout" then
				local v = sluzby.vejce(n)
				if v and v.zbyva <= 0 then
					sluzby.vybratMisto(n)
				end
			elseif k.rezim == "obchod" then
				sluzby.obchod()
			elseif k.rezim == "odemknout" then
				Sit.zprava("Vylepsit"):FireServer("hrad")
			end
		end, -1) -- nahoru: dole by plochu pro prst orizla obloha
	end

	-- co = "Z" zamcene (hola rimsa), "P" prazdne hnizdo, jinak id druhu
	local kameraHotova = false
	local function scena(n: number, k: Karta, co: string)
		if k.klic == co then
			return
		end
		k.klic = co
		k.vejce = nil
		k.zmena = os.clock()
		if k.model then
			k.model:Destroy()
		end
		local model = Hrad.nahledHnizda(if co ~= "Z" and co ~= "P" then Druhy.najit(co) else nil, true)
		for _, dil in model:GetDescendants() do
			if co == "Z" and (DILY_HNIZDA[dil.Name] or string.sub(dil.Name, 1, 8) == "Crystal_") then
				dil:Destroy()
			end
		end
		model:PivotTo(CFrame.new((2 - n) * KROK, 0, 0))
		for _, dil in model:GetDescendants() do
			if string.sub(dil.Name, 1, 5) == "Vejce" and dil:IsA("PVInstance") and not k.vejce then
				if dil:IsA("Model") then
					dil:ScaleTo(dil:GetScale() * VEJCE)
				end
				k.vejce = dil
				k.vychozi = dil:GetPivot()
			end
		end
		model.Parent = pohled
		k.model = model
		if not kameraHotova then
			-- Tri hnizda vedle sebe pres sirku tri karet (234 bodu na jedno). Miska konci tesne nad kartou.
			kameraHotova = true
			local vyskaZaberu = KROK * H / 234
			local dalka = vyskaZaberu / 2 / math.tan(math.rad(kamera.FieldOfView / 2))
			local cil = Vector3.new(0, 1.8, 0)
			kamera.CFrame = CFrame.lookAt(cil + Vector3.new(0, 0.42, -1).Unit * dalka, cil)
		end
	end

	-- Rychlost hnizd
	-- Spodni karta s dlazdici obrazku vlevo
	local function spodni(jmeno: string, x: number, sirka: number, barva: Color3): (Frame, Frame)
		local f = Styl.ram(panel, jmeno, x, 312, sirka, 76, nil, 14)
		f.BackgroundTransparency = 0
		Scenka.prechod(f, Styl.KARTA:Lerp(barva, 0.55), Styl.VNITREK:Lerp(barva, 0.18))
		Styl.obtah(f, Styl.INK, 2)
		local dlazdice = Styl.ram(f, "Tile", 10, 11, 52, 54, barva, 12)
		Styl.plastika(dlazdice, 54, 5)
		Styl.obtah(dlazdice, Styl.INK, 2)
		return f, dlazdice
	end
	local rychlost, dlazdiceCasu = spodni("Speed", 14, 420, BARVA)
	local presypatko = Obrazky.ikona(dlazdiceCasu, "Cas", UDim2.fromOffset(26, 25), 38)
	local titul = Styl.text(rychlost, "Title", 74, 9, 186, 28, 21, nil, Enum.TextXAlignment.Left)
	Styl.obrys(titul, 2.2)
	titul.Text = Texty.RYCHLA_HNIZDA
	local dilky: { Frame } = {}
	for i = 1, #Config.HRAD.RYCHLOST do
		dilky[i] = Styl.ram(rychlost, "Level" .. i, 75 + (i - 1) * 35, 45, 29, 15, Styl.INK, 5)
		Styl.obtah(dilky[i], Styl.INK, 2)
	end
	local procenta = Styl.text(rychlost, "Percent", 181, 39, 84, 27, 18, nil, Enum.TextXAlignment.Left)
	Styl.obrys(procenta, 1.8)
	local zrychlit = Styl.tlacitko(rychlost, "Upgrade", 270, 13, 140, 50, Styl.ZELENA, 18, "Gemy", 24)
	local videnaRychlost: number? = nil
	prst(zrychlit.t, function()
		Sit.zprava("Vylepsit"):FireServer("hnizdo")
	end, 1)

	-- Gemy: balicky za Robuxy, nebo rada kde je vzit
	local vpravo, dlazdiceGemu = spodni("GemPacks", 444, 302, BARVA_GEMU)
	local balicku = 0
	for _, balicek in Config.GEMY.BALICKY do
		if balicek.id ~= 0 then
			balicku += 1
		end
	end
	local radaZnak = Obrazky.ikona(dlazdiceGemu, "Gemy", UDim2.fromOffset(26, 25), 40)
	local rada = Styl.text(vpravo, "Tip", 74, 8, 220, 60, 16, nil, Enum.TextXAlignment.Left)
	rada.TextWrapped = true
	local tlacitkaBalicku: { TextButton } = {}
	if balicku > 0 then
		local sirka = (302 - 16 - (balicku - 1) * 6) / balicku
		local poradi = 0
		for _, balicek in Config.GEMY.BALICKY do
			if balicek.id == 0 then
				continue
			end
			local b = Styl.tlacitko(vpravo, "Pack" .. balicek.gemy, 8 + poradi * (sirka + 6), 10, sirka, 56, Styl.VYLEPSENI, 16)
			poradi += 1
			table.insert(tlacitkaBalicku, b.t)
			b.napis.Text = "..."
			Styl.zapnout(b, false, Styl.VYLEPSENI)
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(balicek.id, Enum.InfoType.Product)
				end)
				local jde = ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number"
				b.napis.Text = if jde then Texty.balicekGemu(balicek.gemy, (info :: any).PriceInRobux) else Texty.PASS_NEDOSTUPNY
				Styl.zapnout(b, jde, Styl.VYLEPSENI)
			end)
			prst(b.t, function()
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, balicek.id)
			end, 1)
		end
	end

	local function kreslit()
		if not okno.jeOtevrene() then
			return
		end
		local mam, jeskyne = sluzby.gemy(), Gemy.videt()
		gemy.Text = Styl.sCarkami(mam)
		zlato.Text = Styl.kratce(sluzby.zlato())
		-- Bez otevrene jeskyne se o gemech nemluvi: druhe hnizdo je za zlato a zbytek rekne, kam jit
		local prodej = jeskyne and balicku > 0
		dlazdiceGemu.Visible, rada.Visible = not prodej, not prodej
		rada.Text = if jeskyne then Texty.GEMY_RADA else Texty.JESKYNE_RADA
		Obrazky.nastav(radaZnak, if jeskyne then "Gemy" else "Zamek")
		for _, t in tlacitkaBalicku do
			t.Visible = prodej
		end
		local hnizd = sluzby.pocetHnizd()
		for n, k in karty do
			local v = sluzby.vejce(n)
			local zamceno = n > hnizd
			local druh = if v and not zamceno then Druhy.najit(v.druh) else nil
			local hotove = druh ~= nil and v ~= nil and v.zbyva <= 0
			scena(n, k, if zamceno then "Z" elseif druh then druh.id else "P")
			k.zamek.Visible = zamceno
			local podklad = if zamceno then "zamek" elseif druh then druh.id else "prazdne"
			if podklad ~= k.podklad then
				k.podklad = podklad
				local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else BARVA
				local sila = if druh then 1 elseif zamceno then 0 else 0.7
				Scenka.prechod(k.ram, Styl.KARTA:Lerp(barva, 0.8 * sila), Styl.VNITREK:Lerp(barva, 0.3 * sila))
			end
			k.obtah.Color = if hotove then Styl.ZLATA else Styl.INK
			k.obtah.Thickness = if hotove then 3 else 2
			local ceka = druh ~= nil and not hotove
			k.pruh.Visible = ceka
			k.akce.t.Visible = not ceka
			local znak = k.akce.znak :: Frame
			znak.Visible = zamceno
			if ceka and v and druh then
				if k.druh ~= druh.id then
					k.druh = druh.id
					k.nejvic = 0
				end
				k.nejvic = math.max(k.nejvic, v.zbyva)
				local podil = math.clamp(1 - v.zbyva / math.max(1, v.cas or k.nejvic), 0, 1)
				k.vypln.Size = UDim2.fromOffset(172 * podil, 32)
				k.vypln.Visible = podil > 0.06
				k.vypln.BackgroundColor3 = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
				k.cas.Text = Texty.casLihnuti(math.ceil(v.zbyva))
				k.jmeno.Text = druh.jmeno
			elseif druh then
				k.rezim = "lihnout"
				k.jmeno.Text = druh.jmeno
				k.akce.napis.Text = Texty.VYLIHNOUT
				Styl.zapnout(k.akce, true, Styl.ZELENA)
			elseif zamceno then
				local kolikate = sluzby.koupenoHnizd() + n - hnizd
				local cena: number? = Config.HRAD.CENA_HNIZDA[kolikate]
				local zaJeskyni = cena ~= nil and not jeskyne and kolikate > 1
				local dalsi = n == hnizd + 1
				local penez = mam
				if cena and not jeskyne then
					cena, penez = Config.HRAD.HNIZDO_ZLATO, sluzby.zlato()
				end
				znak.Visible = not zaJeskyni
				Obrazky.nastav(znak, if jeskyne then "Gemy" else "Zlato")
				k.rezim = "odemknout"
				k.jmeno.Text = if dalsi then Texty.hnizdoCislo(n) else Texty.hnizdoNejdriv(n - 1)
				k.akce.napis.Text = if zaJeskyni then Texty.JESKYNE_NEJDRIV elseif cena then `{Texty.HNIZDO_ODEMKNOUT}  {cena}` else Texty.HNIZDO_ZAMCENE
				Styl.zapnout(k.akce, dalsi and not zaJeskyni and cena ~= nil and penez >= cena, Styl.ZELENA)
			else
				k.rezim = "obchod"
				k.jmeno.Text = Texty.HNIZDO_PRAZDNE
				k.akce.napis.Text = Texty.HNIZDO_DO_OBCHODU
				Styl.zapnout(k.akce, true, Styl.VYLEPSENI)
			end
		end
		local uroven = sluzby.rychlost()
		for i, d in dilky do
			d.BackgroundColor3 = if i <= uroven then Styl.ZLATA else Styl.INK
		end
		if videnaRychlost and uroven > videnaRychlost and dilky[uroven] then
			Styl.poskocit(dilky[uroven], 2)
			Styl.poskocit(presypatko, 1.5)
		end
		videnaRychlost = uroven
		local ted, dalsi = Config.HRAD.RYCHLOST[uroven], Config.HRAD.RYCHLOST[uroven + 1]
		procenta.Text = Texty.hnizdaRychleji(math.floor((1 / (if ted then ted.nasobek else 1)) * 10 + 0.5) / 10)
		zrychlit.napis.Text = if dalsi and not jeskyne then Texty.JESKYNE_NEJDRIV elseif dalsi then `{Texty.VYLEPSIT}  {dalsi.gemy}` else Texty.VYLEPSENI_MAX;
		(zrychlit.znak :: Frame).Visible = dalsi ~= nil and jeskyne
		Styl.zapnout(zrychlit, dalsi ~= nil and jeskyne and mam >= dalsi.gemy, Styl.ZELENA)
	end

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			kreslit()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not okno.jeOtevrene() then
			return
		end
		local t = os.clock()
		presypatko.Rotation = if t % 4 > 3.4 then (t % 4 - 3.4) / 0.6 * 180 else 0
		for _, m in mraky do
			m.f.Position = UDim2.fromOffset((m.od + t * m.rychlost) % (W + 200) - 150, m.y)
		end
		for n, k in karty do
			local v = sluzby.vejce(n)
			local hotove = v ~= nil and v.zbyva <= 0 and k.vejce ~= nil
			k.zare.BackgroundTransparency = if hotove then 0.55 + 0.2 * math.sin(t * 5) else 1
			k.zare.Size = UDim2.fromOffset(150 + 14 * math.sin(t * 5), 150 + 14 * math.sin(t * 5))
			if k.zamek.Visible then
				k.zamek.Rotation = math.sin(t * 2 + n) * 5
			end
			if not v or not k.vejce then
				continue
			end
			local prilet = 1 - Scenka.pruzne((t - k.zmena) / 0.4)
			local kyv, skok = 0, 0
			if hotove then
				local faze = (t * 1.1 + n * 0.3) % 1
				skok = if faze < 0.4 then math.sin(faze / 0.4 * math.pi) * 0.6 else 0
				kyv = math.sin(t * 9) * 0.09
			elseif v.zbyva <= 10 then
				kyv = math.sin(t * 13) * 0.14
				skok = math.abs(math.sin(t * 6)) * 0.2
			else
				local naklon, poskok = Scenka.kyvani(t + n * 1.3, 4.3)
				kyv, skok = naklon, poskok * 0.4
			end
			k.vejce:PivotTo(k.vychozi * CFrame.new(0, skok + prilet * 4, 0) * CFrame.Angles(0, 0, kyv))
		end
	end)
	return kreslit
end

return OknoHnizda
