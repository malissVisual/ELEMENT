--!strict
-- Okno Nests: nahore vrsek veze s trema hnizdy pod oblohou, pod kazdym hnizdem jeho karta (cas, Hatch!, vejce
-- z obchodu, nebo cena odemceni) a dole rychlost hnizd za gemy. Vejce se kyvou, poslednich deset sekund se
-- klepou a hotove poskakuje. O gemech se mluvi az s otevrenou jeskyni (client/Gemy). Balicky gemu za Robuxy
-- se ukazou, az budou mit v Config id: karta rychlosti jim pak uvolni treti sloupec.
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
local Zivly = require(script.Parent.Zivly)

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
local W, H = 744, 184 -- jeviste
local SLOUPEC, SLOUPEC_KROK = 240, 252 -- karta pod hnizdem a vzdalenost dvou karet
local VLEVO = 8 -- okraj obsahu okna
local KROK = 12.5 -- vzdalenost hnizd ve scene
local VEJCE = 1.2 -- kolikrat je vejce v okne vetsi nez ve hnizde na vezi (autor 24. 12.: vetsi vejce)
local PRUH_W = SLOUPEC - 24
-- Rimsu a zubky ma vez vlastni (jedna terasa pod vsemi hnizdy), z nahledu hnizda zustane jen miska
local RIMSA: { [string]: boolean } = { Ledge = true, Merlon = true, Moss = true, Ivy = true }
local hex = Color3.fromHex

type Karta = {
	jmeno: TextLabel,
	cas: TextLabel,
	pruh: Frame,
	vypln: Frame,
	akce: Styl.Tlacitko,
	duvod: TextLabel, -- proc hnizdo jeste nejde odemknout
	zamek: Frame,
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
	-- Utraci se vzdycky jen jedna mena: s jeskyni gemy, predtim zlato
	local penize = Styl.cip(panel, "Wallet", 574, -16, 122, 40, Styl.VNITREK, "Zlato", 19)
	local mena = (penize.Parent :: Frame):FindFirstChild("Art") :: Frame

	local obloha = Styl.ram(panel, "TowerTop", VLEVO, 36, W, H, nil, 10)
	obloha.ClipsDescendants = true
	Zivly.jeviste(obloha, "Vzduch", 10)
	-- Jeviste je ctyrikrat sirsi nez vysoke: s beznym zornym uhlem by se krajni hnizda a vejce naklanela a natahovala.
	-- Proto kamera stoji daleko a uhel ma uzky. Kazde hnizdo je presne nad svou kartou, nahore je misto na poskok.
	local pohled, kamera = Scenka.pohled(obloha, 7)
	pohled.ZIndex = 2
	local dalka = KROK * H / SLOUPEC_KROK / 2 / math.tan(math.rad(kamera.FieldOfView / 2))
	local cil = Vector3.new(0, 3.1, 0)
	kamera.CFrame = CFrame.lookAt(cil + Vector3.new(0, 0.36, -1).Unit * dalka, cil)
	-- Terasa na vrsku veze pres celou sirku, vzadu nizka zidka se zubky
	for i = -5, 5 do
		Scenka.kvadr(pohled, "Floor", i * 4, -1, -0.5, 4, 2, 11, if i % 2 == 0 then hex("C79A63") else hex("B98B56"))
		Scenka.kvadr(pohled, "Wall", i * 4, 0.45, 4.4, 4, 0.9, 1.2, hex("C08F58"))
		if i % 2 == 0 then
			Scenka.kvadr(pohled, "Merlon", i * 4, 1.4, 4.4, 2.4, 1, 1.2, hex("DDB57C"))
		end
	end

	local karty: { Karta } = {}
	for n = 1, HNIZD do
		local x = (n - 1) * SLOUPEC_KROK
		local ram = Styl.ram(panel, "Nest" .. n, VLEVO + x, 232, SLOUPEC, 84, Styl.KARTA, 10)
		local jmeno = Styl.text(ram, "Name", 12, 8, 136, 24, 19, nil, Enum.TextXAlignment.Left)
		local cas = Styl.text(ram, "Time", 152, 8, 76, 24, 19, nil, Enum.TextXAlignment.Right)
		local pruh = Styl.ram(ram, "Progress", 12, 50, PRUH_W, 12, Styl.DRAHA, 6)
		local vypln = Styl.ram(pruh, "Fill", 0, 0, 0, 12, Styl.ZELENA, 6)
		local duvod = Styl.text(ram, "Reason", 12, 44, PRUH_W, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
		local akce = Styl.tlacitko(ram, "Action", 12, 36, PRUH_W, 40, Styl.ZELENA, 19, "Gemy", 24)
		local zamek = Obrazky.ikona(obloha, "Zamek", UDim2.fromOffset(x + SLOUPEC / 2, 116), 64)
		zamek.ZIndex = 4
		local k: Karta = {
			jmeno = jmeno, cas = cas, pruh = pruh, vypln = vypln, akce = akce, duvod = duvod, zamek = zamek,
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
		end)
	end

	-- co = "Z" zamcene (hola terasa), "P" prazdne hnizdo, jinak id druhu
	local function scena(n: number, k: Karta, co: string)
		if k.klic == co then
			return
		end
		k.klic = co
		k.vejce = nil
		k.zmena = os.clock()
		if k.model then
			k.model:Destroy()
			k.model = nil
		end
		if co == "Z" then
			return
		end
		local model = Hrad.nahledHnizda(if co ~= "P" then Druhy.najit(co) else nil, true)
		for _, dil in model:GetChildren() do
			if RIMSA[dil.Name] then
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
	end

	-- Rychlost hnizd
	local rychlost = Styl.ram(panel, "Speed", VLEVO, 328, W, 64, Styl.KARTA, 10)
	local presypatko = Obrazky.ikona(rychlost, "Cas", UDim2.fromOffset(32, 32), 40)
	Styl.text(rychlost, "Title", 60, 8, 180, 24, 19, nil, Enum.TextXAlignment.Left).Text = Texty.RYCHLA_HNIZDA
	local dilky: { Frame } = {}
	for i = 1, #Config.HRAD.RYCHLOST do
		dilky[i] = Styl.ram(rychlost, "Level" .. i, 60 + (i - 1) * 34, 42, 28, 8, Styl.DRAHA, 4)
	end
	local nasobek = Styl.text(rychlost, "Speedup", 168, 34, 92, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local duvodRychlosti = Styl.text(rychlost, "Reason", 0, 20, 224, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)
	local zrychlit = Styl.tlacitko(rychlost, "Upgrade", 0, 12, PRUH_W, 40, Styl.VYLEPSENI, 19, "Gemy", 24)
	local videnaRychlost: number? = nil
	prst(zrychlit.t, function()
		Sit.zprava("Vylepsit"):FireServer("hnizdo")
	end)

	-- Balicky gemu za Robuxy ve tretim sloupci. Ukaze se jen ten, ktery ma v Config id a Roblox ho prodava.
	local kreslit: () -> ()
	local naProdej: { TextButton } = {}
	local balicku = 0
	for _, balicek in Config.GEMY.BALICKY do
		balicku += if balicek.id ~= 0 then 1 else 0
	end
	local poradi = 0
	for _, balicek in Config.GEMY.BALICKY do
		if balicek.id == 0 then
			continue
		end
		local sirka = (SLOUPEC - (balicku - 1) * 8) // balicku
		local b = Styl.tlacitko(panel, "Pack" .. balicek.gemy, VLEVO + 2 * SLOUPEC_KROK + poradi * (sirka + 8), 328, sirka, 64, Styl.ZELENA, 19, "Gemy", 22)
		poradi += 1
		b.t.Visible = false
		b.napis.Text = tostring(balicek.gemy)
		b.obsah.Position = UDim2.fromOffset(0, -11)
		local cena = Styl.text(b.t, "Price", 4, 36, sirka - 8, 22, 16)
		prst(b.t, function()
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, balicek.id)
		end)
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(balicek.id, Enum.InfoType.Product)
			end)
			if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
				cena.Text = Texty.cenaPassu(info.PriceInRobux)
				table.insert(naProdej, b.t)
				kreslit()
			end
		end)
	end

	function kreslit()
		if not okno.jeOtevrene() then
			return
		end
		local mam, jeskyne = sluzby.gemy(), Gemy.videt()
		penize.Text = Styl.zasoba(if jeskyne then mam else sluzby.zlato())
		Obrazky.nastav(mena, if jeskyne then "Gemy" else "Zlato")
		local prodej = jeskyne and #naProdej > 0
		for _, t in naProdej do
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
			local ceka = druh ~= nil and not hotove
			k.pruh.Visible = ceka
			k.akce.t.Visible = not ceka
			k.cas.Text, k.duvod.Text = "", ""
			k.jmeno.TextColor3 = Styl.TEXT
			k.akce.napis.TextColor3 = Styl.TEXT
			local znak = k.akce.znak :: Frame
			znak.Visible = zamceno
			if ceka and v and druh then
				if k.druh ~= druh.id then
					k.druh = druh.id
					k.nejvic = 0
				end
				k.nejvic = math.max(k.nejvic, v.zbyva)
				local podil = math.clamp(1 - v.zbyva / math.max(1, v.cas or k.nejvic), 0, 1)
				k.vypln.Size = UDim2.fromOffset(PRUH_W * podil, 12)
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
				k.rezim = "odemknout"
				local proc = if zaJeskyni then Texty.JESKYNE_NEJDRIV elseif not dalsi then Texty.hnizdoNejdriv(n - 1) elseif not cena then Texty.HNIZDO_ZAMCENE else nil
				k.akce.t.Visible = proc == nil
				if proc then
					-- Koupit zatim nejde: misto mrtveho tlacitka jen duvod
					k.jmeno.Text = Texty.hnizdoCislo(n)
					k.duvod.Text = proc
				elseif cena then
					local dost = penez >= cena
					k.jmeno.Text = Texty.hnizdoOdemknout(n)
					Obrazky.nastav(znak, if jeskyne then "Gemy" else "Zlato")
					k.akce.napis.Text = Styl.sCarkami(cena)
					k.akce.napis.TextColor3 = if dost then Styl.TEXT else Styl.CHYBI
					Styl.zapnout(k.akce, dost, Styl.VYLEPSENI)
				end
			else
				k.rezim = "obchod"
				k.jmeno.Text = Texty.HNIZDO_PRAZDNE
				k.jmeno.TextColor3 = Styl.TLUMENA
				k.akce.napis.Text = Texty.HNIZDO_DO_OBCHODU
				Styl.zapnout(k.akce, true, Styl.MODRA)
			end
		end
		local uroven = sluzby.rychlost()
		for i, d in dilky do
			d.BackgroundColor3 = if i <= uroven then Styl.ZELENA else Styl.DRAHA
		end
		if videnaRychlost and uroven > videnaRychlost and dilky[uroven] then
			Styl.poskocit(dilky[uroven], 2)
			Styl.poskocit(presypatko, 1.5)
		end
		videnaRychlost = uroven
		local ted, dalsi = Config.HRAD.RYCHLOST[uroven], Config.HRAD.RYCHLOST[uroven + 1]
		local function kolikrat(r: { nasobek: number }?): number
			return math.floor((1 / (if r then r.nasobek else 1)) * 10 + 0.5) / 10
		end
		nasobek.Text = Texty.hnizdaRychleji(kolikrat(ted), if dalsi then kolikrat(dalsi) else nil)
		-- Tlacitko lici s tlacitky ve tretim sloupci. S balicky gemu karta konci o sloupec driv.
		local sirka = if prodej then SLOUPEC_KROK + SLOUPEC else W
		local koupit = dalsi == nil or jeskyne
		local dost = dalsi ~= nil and jeskyne and mam >= dalsi.gemy
		rychlost.Size = UDim2.fromOffset(sirka, 64)
		zrychlit.t.Visible = koupit
		if zrychlit.t.Position.X.Offset ~= sirka - 12 - PRUH_W then
			zrychlit.t.Position = UDim2.fromOffset(sirka - 12 - PRUH_W, 12)
		end;
		(zrychlit.znak :: Frame).Visible = dalsi ~= nil
		zrychlit.napis.Text = if dalsi then tostring(dalsi.gemy) else Texty.VYLEPSENI_MAX
		zrychlit.napis.TextColor3 = if dalsi and not dost then Styl.CHYBI else Styl.TEXT
		Styl.zapnout(zrychlit, dost, Styl.VYLEPSENI)
		duvodRychlosti.Position = UDim2.fromOffset((if koupit then sirka - 24 - PRUH_W else sirka - 12) - 224, 20)
		duvodRychlosti.Text = if not koupit then Texty.JESKYNE_RADA elseif dalsi and not dost and not prodej then Texty.GEMY_RADA else ""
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
		for n, k in karty do
			local v = sluzby.vejce(n)
			local hotove = v ~= nil and v.zbyva <= 0 and k.vejce ~= nil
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
