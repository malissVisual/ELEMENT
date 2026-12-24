--!strict
-- Rybareni (prototyp, Config.PROTOTYP.RYBARENI). U volneho mista u vody (Shared.Ryby.MISTA) se objevi vyzva Fish.
-- Kdo rybari, rika atribut hrace Rybari; co se deje, posila Systems/Rybareni. Tenhle klient z toho kresli
-- vsechny rybare v dohledu (posed, prut, splavek, rybu a kartu s ulovkem) a svemu hraci tlacitko:
--   ceka     nic, driv zatahnout znamena cekat dal,
--   zaber    jedno klepnuti (tlacitko, E, X na ovladaci, mysi kdekoli),
--   tah      drzet nebo rychle klepat, oboji plni tlacitko stejne.
-- Konci krokem, skokem, otevrenim okna, scenou s kamerou, plavbou, trati a smrti; pak se posle "dost".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Ryby = require(ReplicatedStorage.Shared.Ryby)
local RybyModel = require(ReplicatedStorage.Shared.RybyModel)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Odemceni = require(script.Parent.Parent.Odemceni)
local Okna = require(script.Parent.Parent.Okna)
local PozaPostavy = require(script.Parent.Parent.PozaPostavy)
local RybarskePozy = require(script.Parent.Parent.RybarskePozy)
local RybarskyPanel = require(script.Parent.Parent.RybarskyPanel)
local RybarskyPrut = require(script.Parent.Parent.RybarskyPrut)
local Sceny = require(script.Parent.Parent.Sceny)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local Zaber = require(script.Parent.Parent.Zaber)
local Partak = require(script.Parent.Partak)
local Zvuky = require(script.Parent.Zvuky)

local Rybareni = {}

type Rybar = {
	misto: Ryby.Misto,
	sedOd: number,
	konec: number?, -- kdy zacal vstavat
	faze: RybarskePozy.Faze,
	od: number,
	dopadl: boolean, -- hozeny splavek uz lezi na vode
	doba: number, -- jak dlouho se tahne
	velka: boolean,
	postup: number, -- 0 az 1, jak blizko je ryba u brehu
	skub: number, -- kdy naposled trhl prutem naprazdno
	utekla: number, -- kdy naposled ryba utekla
	kruh: number, -- kdy naposled sly kruhy na vode
	plave: Vector3, -- kde je splavek
	prut: RybarskyPrut.Prut?,
	vykricnik: BillboardGui?,
	ryba: RybyModel.Model3D?,
	ulovek: any,
	karta: BillboardGui?,
	ukazano: boolean, -- ryba uz doletela do rukou
}

local ja = Players.LocalPlayer
local T = Texty.RYBARENI
local DOHLED = 130
local LET = 0.9 -- sekund, nez ryba doleti k hraci
local PENA, VODA = Color3.fromRGB(244, 252, 255), Color3.fromRGB(150, 222, 250)
local VODOROVNE = Vector3.new(1, 0, 1)
local TUKNUTI = 0.3 -- jedno klepnuti tahne jeste takhle dlouho
local SKORO = 0.95 -- plnych tlacitek je driv nez doba tahu, server si nechava rezervu (Ryby.TAH_OD)

local rybari: { [Player]: Rybar } = {}
local smycka: RBXScriptConnection? = nil
local slozka: Folder
local panel: RybarskyPanel.Panel
local vstupy: InputContext

-- Stav vlastniho rybareni
local odesel = false -- skoncil jsem tady, server o tom jeste nemusi vedet
local toci: Humanoid? = nil -- komu jsem vypnul otaceni za pohybem
local drzi: { [string]: boolean } = {}
local tuk = -math.huge
local poslano = "" -- na co uz server od nas slysel ("sekl", "vytahl")
local brzyDo, tikOd = 0, 0

---------------------------------------------------------------------------------------------------
-- Voda
---------------------------------------------------------------------------------------------------

local function kruh(misto: Vector3, az: number, doba: number)
	local p = Sceny.kotva(slozka, "Ripple", misto + Vector3.new(0, 0.14, 0), doba + 0.1)
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.SmoothPlastic
	p.Color = PENA
	p.CastShadow = false
	p.Transparency = 0.4
	p.Size = Vector3.new(0.08, 0.6, 0.6)
	p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, 0, math.pi / 2)
	TweenService:Create(p, TweenInfo.new(doba, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, az, az), Transparency = 1 }):Play()
end

local function cakni(misto: Vector3, sila: number)
	Sceny.castice("FishSplash", misto + Vector3.new(0, 0.2, 0), {
		barva = PENA, barva2 = VODA, pocet = math.floor(10 + 10 * sila), velikost = 0.45 * sila,
		rychlost = NumberRange.new(5, 8 + 5 * sila), zivot = NumberRange.new(0.4, 0.8), rozptyl = 34, tiha = 26,
	})
	kruh(misto, 3.5 * sila, 0.9)
end

---------------------------------------------------------------------------------------------------
-- Napisy ve svete
---------------------------------------------------------------------------------------------------

local function popisek(rodic: Instance, y: number, vyska: number, barva: Color3, text: string): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(0.04, y)
	t.Size = UDim2.fromScale(0.92, vyska)
	t.FontFace = Sceny.FONT
	t.TextScaled = true
	t.TextColor3 = barva
	t.TextStrokeColor3 = Sceny.TMAVA
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = rodic
	return t
end

local function novyVykricnik(p: RybarskyPrut.Prut): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = "Bite"
	g.Size = UDim2.fromScale(2.6, 2.6)
	g.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	g.MaxDistance = 110
	g.LightInfluence = 0
	g.AlwaysOnTop = true
	g.Enabled = false
	popisek(g, 0, 1, Styl.CERVENA, "!")
	g.Adornee = p.dily[6]
	g.Parent = p.slozka
	return g
end

-- Kdo co chytil: jmeno hrace, ryba v barve vzacnosti, velikost a co je na ni zvlastni
local function novaKarta(kdo: Player, r: Rybar, kde: BasePart): BillboardGui?
	local z = r.ulovek
	local ryba = Ryby.najit(z.ryba)
	if not ryba then
		return nil
	end
	local stupen = Krizeni.STUPNE[ryba.vzacnost]
	local g = Instance.new("BillboardGui")
	g.Name = "CatchCard"
	g.Size = UDim2.fromScale(7, 2.7)
	g.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	g.MaxDistance = 90
	g.LightInfluence = 0
	g.Adornee = kde
	local popis = if ryba.id == "bota" then T.bota
		elseif z.mapa then T.mapa
		elseif ryba.id == "lahev" then T.zlato(z.zlato)
		else `{T.delka(z.cm)}  {stupen.jmeno}`
	local navic = if z.nej then T.nej elseif z.rekord then T.rekord elseif z.prvni then T.prvni else nil
	popisek(g, 0, 0.25, if navic then Sceny.ZLATA else Styl.BILA, navic or T.chytil(kdo.DisplayName))
	popisek(g, 0.26, 0.42, if ryba.id == "bota" then Styl.BILA else stupen.barva:Lerp(Sceny.BILA, 0.2), ryba.jmeno)
	popisek(g, 0.7, 0.28, Styl.BILA, popis)
	g.Parent = slozka
	return g
end

---------------------------------------------------------------------------------------------------
-- Rybari
---------------------------------------------------------------------------------------------------

local function ziva(postava: Model?): (Humanoid?, BasePart?)
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if clovek and clovek.Health > 0 and koren and koren:IsA("BasePart") then
		return clovek, koren
	end
	return nil, nil
end

local function uklidRybu(r: Rybar)
	if r.ryba then
		r.ryba.model:Destroy()
		r.ryba = nil
	end
	if r.karta then
		r.karta:Destroy()
		r.karta = nil
	end
end

local function uklid(kdo: Player)
	local r = rybari[kdo]
	if r then
		rybari[kdo] = nil
		uklidRybu(r)
		if r.prut then
			r.prut.slozka:Destroy() -- i s vykricnikem
		end
	end
end

-- Vlastni postava se zase otaci za pohybem a tlacitka patri zpatky hre
local function uvolnit()
	if toci then
		toci.AutoRotate = true
		toci = nil
	end
	table.clear(drzi)
	vstupy.Enabled = false
	panel.videt(false)
end

local function vstat(kdo: Player)
	local r = rybari[kdo]
	if r and not r.konec then
		r.konec = os.clock()
	end
	if kdo == ja then
		uvolnit()
	end
end

-- Rybarim prave ted ja?
local function moje(): Rybar?
	local r = rybari[ja]
	return if r and not r.konec then r else nil
end

local function dost()
	if moje() then
		odesel = true
		Sit.zprava("Rybareni"):FireServer("dost")
		vstat(ja)
	end
end

local function posadit(misto: Ryby.Misto)
	local postava = ja.Character
	local clovek, koren = ziva(postava)
	if not postava or not clovek or not koren then
		return
	end
	-- R6 nema HipHeight, stoji na nohou
	local noha = postava:FindFirstChild("Right Leg")
	local vyska = clovek.HipHeight + koren.Size.Y / 2 + (if noha and noha:IsA("BasePart") then noha.Size.Y else 0)
	clovek.AutoRotate = false
	toci = clovek
	koren.AssemblyLinearVelocity = Vector3.zero
	koren.CFrame = misto.sed * CFrame.new(0, vyska + 0.05, 0)
	poslano = ""
	tuk, brzyDo = -math.huge, 0
	table.clear(drzi)
	vstupy.Enabled = true
	panel.misto()
	panel.plnit(0)
	panel.videt(true)
end

local krok: (dt: number) -> ()

local function rybar(kdo: Player, id: unknown): Rybar?
	local misto = Ryby.misto(id)
	local r = rybari[kdo]
	if not misto then
		return nil
	elseif r and not r.konec and r.misto == misto then
		return r
	end
	uklid(kdo)
	local ted = os.clock()
	local novy: Rybar = {
		misto = misto, sedOd = ted, konec = nil, faze = "ceka", od = ted, dopadl = true, doba = 1, velka = false, postup = 0,
		skub = -math.huge, utekla = -math.huge, kruh = ted, plave = misto.splavek, prut = nil, vykricnik = nil, ryba = nil,
		ulovek = nil, karta = nil, ukazano = false,
	}
	rybari[kdo] = novy
	if kdo == ja then
		posadit(misto)
	end
	if not smycka then
		smycka = RunService.PreSimulation:Connect(krok)
	end
	return novy
end

local function nastavFazi(r: Rybar, faze: RybarskePozy.Faze)
	r.faze, r.od = faze, os.clock()
	if faze ~= "ulovek" then
		uklidRybu(r)
	end
end

-- Ryba je v rukou: karta, jiskry, partak a zvuk
local function ukazat(kdo: Player, r: Rybar, model: RybyModel.Model3D)
	r.ukazano = true
	local ryba = Ryby.najit(r.ulovek.ryba)
	if not ryba then
		return
	end
	r.karta = novaKarta(kdo, r, model.dily[1])
	local vzacna = ryba.vzacnost >= 3
	Sceny.castice("CatchSparks", model.dily[1].Position, {
		barva = Krizeni.STUPNE[ryba.vzacnost].barva, barva2 = if vzacna then Sceny.ZLATA else PENA, pocet = if vzacna then 34 else 14, velikost = 0.5,
		rychlost = NumberRange.new(5, if vzacna then 13 else 8), zivot = NumberRange.new(0.4, 0.8), rozptyl = 180, tiha = 14, brzda = 2,
	})
	Partak.zopakovat(kdo, "jasa", 2)
	if kdo == ja then
		if ryba.id == "bota" then
			Zvuky.hrat("prohra", 1.7)
		elseif vzacna then
			Zvuky.hrat("vzacna")
		else
			Zvuky.hrat("plod", 1.2)
		end
	elseif ryba.vzacnost >= 4 then
		Zvuky.hrat("vzacna", 0.9) -- u sousedu slavi cely breh
	end
end

-- Jeden snimek jednoho rybare. blizko = kamera ho zabira.
local function kreslit(kdo: Player, r: Rybar, postava: Model, koren: BasePart, ted: number)
	local prut = r.prut
	if not prut then
		prut = RybarskyPrut.novy(slozka, r.misto.splavek)
		r.prut = prut
		r.vykricnik = novyVykricnik(prut)
	end
	local cas = ted - r.od
	local u = if r.faze == "hod" then cas / Ryby.HOD else cas
	local vaha = Sceny.hladce((ted - r.sedOd) / 0.25)
	if r.konec then
		vaha = math.min(vaha, 1 - Sceny.hladce((ted - r.konec) / 0.25))
	end
	local skub = math.max(0, 1 - (ted - math.max(r.skub, r.utekla)) / 0.35)
	local poza, zdvih, ohyb = RybarskePozy.poza(postava, r.faze, ted - r.sedOd, u, skub)
	PozaPostavy.nastavit(postava, poza, vaha, false)

	-- Smer k vode urcuje misto, ne postava: ta se jeste muze dotacet
	local smer = r.misto.sed.LookVector
	local hlava = postava:FindFirstChild("Head")
	local dlan = PozaPostavy.dlan(postava) or koren.Position + smer
	local voda = r.misto.splavek
	local prohnuti = 1.6
	if r.faze == "ulovek" then
		-- Prut lezi na prknech vedle, splavek visi u spicky
		local vedle = (r.misto.sed * CFrame.new(1.6, 0.4, 0.4)).Position
		RybarskyPrut.splavek(prut, RybarskyPrut.drzet(prut, vedle, smer, zdvih, 0) - Vector3.new(0, 0.5, 0), CFrame.identity)
		local ryba = r.ryba
		if ryba then
			local stred = if hlava and hlava:IsA("BasePart") then hlava.Position else koren.Position + Vector3.new(0, 1.5, 0)
			local drzet = Vector3.new(stred.X, dlan.Y + 0.55, stred.Z) + smer * 1.9
			local napric = CFrame.lookAt(Vector3.zero, r.misto.sed.RightVector)
			if cas < LET then
				local k = cas / LET
				local kde = r.plave:Lerp(drzet, k) + Vector3.new(0, 5.5 * math.sin(math.pi * k), 0)
				RybyModel.pohnout(ryba, CFrame.new(kde) * napric * CFrame.Angles((1 - k) * 7, 0, 0), 0.6 * math.sin(ted * 30))
			else
				if not r.ukazano and not r.konec then
					ukazat(kdo, r, ryba)
				end
				local klid = math.max(0.15, 1 - (cas - LET) / 1.4) -- ryba sebou prestava mrskat
				RybyModel.pohnout(ryba, CFrame.new(drzet) * napric * CFrame.Angles(0, 0, 0.16 * klid * math.sin(ted * 19)), 0.55 * klid * math.sin(ted * 23))
			end
		end
		RybarskyPrut.kreslit(prut, false, 0)
		return
	end

	local spicka = RybarskyPrut.drzet(prut, dlan, smer, zdvih, ohyb)
	local naklon = CFrame.Angles(0.12 * math.sin(ted * 1.7), 0, 0.12 * math.cos(ted * 1.3))
	local kde = voda + Vector3.new(0, 0.07 * math.sin(ted * 2.1), 0)
	if r.faze == "hod" then
		if u < 0.5 then
			kde = spicka - Vector3.new(0, 0.6, 0)
			r.plave = kde
			prohnuti = 0
		elseif u < 1 then
			local k = (u - 0.5) / 0.5
			kde = r.plave:Lerp(voda, k) + Vector3.new(0, 3.2 * math.sin(math.pi * k), 0)
			prohnuti = 0.4
		elseif not r.dopadl then
			r.dopadl = true
			cakni(voda, 0.8)
			if kdo == ja then
				Zvuky.hrat("uderSlaby", 1.5)
			end
		end
		if u >= 1 then
			r.faze, r.od, r.plave = "ceka", ted, voda
		end
	elseif r.faze == "ceka" then
		-- Po uteku se splavek vraci z mista, kam ho ryba dotahla
		r.plave = r.plave:Lerp(voda, 0.06)
		kde = Vector3.new(r.plave.X, kde.Y, r.plave.Z)
		if ted - r.kruh > 2.4 then
			r.kruh = ted
			kruh(kde, 2.2, 1.6)
		end
	elseif r.faze == "zaber" then
		kde = voda - Vector3.new(0, 0.5 + 0.18 * math.sin(ted * 26), 0)
		naklon = CFrame.Angles(0.5 * math.sin(ted * 21), 0, 0.5 * math.cos(ted * 17))
		r.plave = kde
		prohnuti = 0.2
		if ted - r.kruh > 0.3 then
			r.kruh = ted
			kruh(voda, 3.4, 0.7)
		end
	else -- tah: ryba klickuje a blizi se
		local u_ = if kdo == ja then r.postup else math.min(0.95, cas / r.doba)
		local breh = r.misto.sed.Position + smer * 3.5
		local cil = voda:Lerp(Vector3.new(breh.X, voda.Y, breh.Z), u_ * 0.8)
		cil += r.misto.sed.RightVector * (1.5 * (1 - u_ * 0.6) * math.sin(ted * (if r.velka then 5.5 else 4)))
		r.plave = r.plave:Lerp(cil, 0.25)
		kde = r.plave - Vector3.new(0, 0.3 + 0.15 * math.sin(ted * 23), 0)
		naklon = CFrame.Angles(0.6 * math.sin(ted * 19), 0, 0.6 * math.cos(ted * 15))
		prohnuti = 0
		if ted - r.kruh > (if r.velka then 0.22 else 0.35) then
			r.kruh = ted
			kruh(Vector3.new(kde.X, voda.Y, kde.Z), if r.velka then 4.5 else 3, 0.7)
		end
	end
	RybarskyPrut.splavek(prut, kde, naklon)
	RybarskyPrut.kreslit(prut, vaha > 0.3, prohnuti)
end

---------------------------------------------------------------------------------------------------
-- Vlastni hrac
---------------------------------------------------------------------------------------------------

local function vrstvaVidet(jmeno: string): boolean
	local plocha = ja:FindFirstChildOfClass("PlayerGui")
	local gui = plocha and plocha:FindFirstChild(jmeno)
	return gui ~= nil and gui:IsA("ScreenGui") and gui.Enabled
end

-- Stejne podminky jako kolo pozdravu, navic zadne okno HUDu a zadna trat
local function povoleno(): boolean
	local clovek = ziva(ja.Character)
	local kamera = workspace.CurrentCamera
	local plocha = ja:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	local okno = hud and hud:FindFirstChild("Okno", true)
	return clovek ~= nil and not clovek.Sit and kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
		and vrstvaVidet("Hud") and not (okno and okno:IsA("GuiObject") and okno.Visible)
		and not vrstvaVidet("IslandBuilder") and not vrstvaVidet("FightBar") and not vrstvaVidet("BlackwakeCapture")
		and not Okna.jeOtevrene() and not Stavba.poklada()
		and typeof(ja:GetAttribute("PanelVybehu")) ~= "Rect" and ja:GetAttribute("OnCourse") ~= true
end

local function stisk(odkud: string)
	local r = moje()
	if not r or UserInputService:GetFocusedTextBox() then
		return
	end
	drzi[odkud] = true
	local ted = os.clock()
	if r.faze == "zaber" then
		if poslano ~= "sekl" then
			poslano = "sekl"
			Zvuky.hrat("uder", 1.2)
			r.skub = ted
			Sit.zprava("Rybareni"):FireServer("sekl")
		end
	elseif r.faze == "tah" then
		tuk = ted
	elseif r.faze == "ceka" and odkud ~= "mys" and ted > brzyDo and ted - r.od > 0.3 then
		-- Mysi se pri cekani taky otaci kamera nebo klika jinam, ta ryby neplasi
		brzyDo = ted + 1.1
		Sit.zprava("Rybareni"):FireServer("sekl")
	end
end

local function pusteni(odkud: string)
	drzi[odkud] = nil
end

local function kolik(skupina: string): number
	local n = 0
	for _, r in rybari do
		if r.misto.skupina == skupina and not r.konec then
			n += 1
		end
	end
	return n
end

local function popisUlovku(z: any): string
	local casti: { string } = {}
	if z.jidlo > 0 then
		table.insert(casti, T.jidlo(z.jidlo))
	end
	if z.zlato > 0 then
		table.insert(casti, T.zlato(z.zlato))
	end
	return if #casti > 0 then table.concat(casti, "  ") else T.mapa
end

local function mujKrok(r: Rybar, clovek: Humanoid, dt: number, ted: number)
	if ted - r.sedOd > 0.4 and (clovek.MoveDirection.Magnitude > 0.1 or clovek.Jump) then
		dost()
		return
	end
	if r.faze == "zaber" then
		panel.ukazat(T.zaber, Styl.ZLATA, "", Styl.BILA)
	elseif r.faze == "tah" then
		local tahne = next(drzi) ~= nil or ted - tuk < TUKNUTI
		r.postup = math.clamp(r.postup + dt * (if tahne then 1 / (r.doba * SKORO) else -0.18), 0, 1)
		panel.plnit(r.postup)
		panel.ukazat(if r.velka then T.velka else T.drz, Styl.VNITREK, "", Styl.BILA)
		if tahne and ted > tikOd then
			tikOd = ted + 0.15
			Zvuky.hrat("klik", 0.8 + 0.7 * r.postup)
		end
		if r.postup >= 1 and poslano ~= "vytahl" then
			poslano = "vytahl"
			Sit.zprava("Rybareni"):FireServer("vytahl")
		end
	elseif r.faze == "ulovek" then
		local ryba = Ryby.najit(r.ulovek.ryba)
		if ryba and r.ukazano then
			local popis = if ryba.tretka then ryba.jmeno else `{ryba.jmeno}, {T.delka(r.ulovek.cm)}`
			panel.ukazat(popisUlovku(r.ulovek), Styl.ZELENA, popis, Krizeni.STUPNE[ryba.vzacnost].barva:Lerp(Sceny.BILA, 0.3))
		end
	else
		local brzy = ted - r.skub < 1.1
		local utekla = ted - r.utekla < 1.6
		panel.ukazat(
			if brzy then T.brzy elseif utekla then T.utekla else T.ceka,
			if brzy or utekla then Styl.VYPNUTA else Styl.MODRA,
			if kolik(r.misto.skupina) > 1 then T.spolu elseif ted - r.sedOd < 9 then T.odejit else "",
			Styl.BILA
		)
	end
end

---------------------------------------------------------------------------------------------------
-- Smycka
---------------------------------------------------------------------------------------------------

-- Pred fyzikou: animace uz klouby nastavila. Bezi jen, kdyz nekdo rybari.
krok = function(dt: number)
	local ted = os.clock()
	local kamera = workspace.CurrentCamera
	for kdo, r in rybari do
		local postava = kdo.Character
		local clovek, koren = ziva(postava)
		if r.konec and ted - r.konec > 0.25 then
			uklid(kdo)
			continue
		end
		if not postava or not clovek or not koren then
			if kdo == ja then
				uvolnit()
			end
			uklid(kdo) -- server mezitim atribut smaze; streamovana postava se vrati s dalsi zpravou
			continue
		end
		-- Zprava muze predbehnout konec: bez atributu uz nikdo nerybari
		if not r.konec and ted - r.sedOd > 1.5 and kdo:GetAttribute("Rybari") == nil then
			vstat(kdo)
		end
		if kdo == ja and not r.konec then
			mujKrok(r, clovek, dt, ted)
		end
		-- Postava, ktera na sve misto teprve dorazi, se nekresli. Mimo zaber nic nehybat, jen drzet cas.
		local videt = kamera ~= nil and (koren.Position - kamera.CFrame.Position).Magnitude < DOHLED
			and ((koren.Position - r.misto.sed.Position) * VODOROVNE).Magnitude < 6
			and (kdo == ja or Zaber.vidi(kamera, r.misto.sed.Position:Lerp(r.misto.splavek, 0.5), 11))
		if videt then
			kreslit(kdo, r, postava, koren, ted)
		end
		if r.vykricnik then
			r.vykricnik.Enabled = r.faze == "zaber" and videt
		end
	end
	if next(rybari) == nil and smycka then
		smycka:Disconnect()
		smycka = nil
	end
end

local function zprava(z: any)
	if typeof(z) ~= "table" or typeof(z.hrac) ~= "Instance" or not z.hrac:IsA("Player") then
		return
	end
	local kdo: Player = z.hrac
	if kdo == ja and odesel then
		return -- opozdena zprava po tom, co hrac odesel od vody
	end
	local r = rybar(kdo, z.misto or kdo:GetAttribute("Rybari"))
	if not r then
		return
	end
	local ted = os.clock()
	if z.akce == "hod" then
		nastavFazi(r, "hod")
		r.dopadl, r.ukazano = false, false
		if kdo == ja then
			poslano = ""
			panel.plnit(0)
		end
	elseif z.akce == "zaber" then
		nastavFazi(r, "zaber")
		Partak.zaraduj(kdo, 1)
		cakni(r.misto.splavek, 0.9)
		if kdo == ja then
			poslano = ""
			table.clear(drzi) -- kdo tlacitko drzi uz predem, musi klepnout znovu
			panel.poskocit()
			Zvuky.hrat("level", 1.45)
		end
	elseif z.akce == "tah" and typeof(z.doba) == "number" then
		nastavFazi(r, "tah")
		r.doba, r.velka, r.postup = z.doba, z.velka == true, 0.06
		if kdo == ja then
			poslano = ""
		end
	elseif z.akce == "brzy" then
		r.skub = ted
		if kdo == ja then
			Zvuky.hrat("uderSlaby", 0.9)
		end
	elseif z.akce == "utekla" then
		nastavFazi(r, "ceka")
		r.utekla = ted
		cakni(r.plave * VODOROVNE + Vector3.new(0, r.misto.splavek.Y, 0), 1.2)
		if kdo == ja then
			poslano = ""
			panel.plnit(0)
			Zvuky.hrat("prohra", 1.5)
		end
	elseif z.akce == "ulovek" and typeof(z.ryba) == "string" then
		nastavFazi(r, "ulovek")
		uklidRybu(r)
		r.ulovek, r.ukazano = z, false
		local druh = Ryby.najit(z.ryba)
		local krokModelu = 1
		if druh and typeof(z.cm) == "number" and druh.cm[2] > druh.cm[1] then
			krokModelu = 0.8 + 0.6 * (z.cm - druh.cm[1]) / (druh.cm[2] - druh.cm[1])
		end
		r.ryba = RybyModel.postavit(slozka, z.ryba, CFrame.new(r.plave), krokModelu)
		cakni(r.plave * VODOROVNE + Vector3.new(0, r.misto.splavek.Y, 0), 1.7)
		if kdo == ja then
			panel.plnit(0)
			panel.ukazat("", Styl.ZELENA, "", Styl.BILA)
			Zvuky.hrat("uderSlaby", 1.2)
		end
	end
end

local function atribut(kdo: Player)
	local id = kdo:GetAttribute("Rybari")
	if id == nil then
		if kdo == ja then
			odesel = false
		end
		vstat(kdo)
	elseif not (kdo == ja and odesel) then
		rybar(kdo, id)
	end
end

---------------------------------------------------------------------------------------------------

local function pripravVstupy()
	vstupy = Instance.new("InputContext")
	vstupy.Name = "FishingInput"
	vstupy.Enabled = false
	local function akce(jmeno: string, odkud: string): InputAction
		local a = Instance.new("InputAction")
		a.Name = jmeno
		a.Type = Enum.InputActionType.Bool
		a.Pressed:Connect(function()
			stisk(odkud)
		end)
		a.Released:Connect(function()
			pusteni(odkud)
		end)
		a.Parent = vstupy
		return a
	end
	local tahat = akce("Reel", "klavesa")
	for _, k in { Enum.KeyCode.E, Enum.KeyCode.ButtonX } do
		local vazba = Instance.new("InputBinding")
		vazba.Name = k.Name
		vazba.KeyCode = k
		vazba.Parent = tahat
	end
	local mys = Instance.new("InputBinding")
	mys.Name = "Mouse"
	mys.KeyCode = Enum.KeyCode.MouseLeftButton
	mys.Parent = akce("ReelClick", "mys")
	local prst = Instance.new("InputBinding")
	prst.Name = "Button"
	prst.UIButton = panel.tlacitko
	prst.Parent = akce("ReelButton", "tlacitko")
	vstupy.Parent = ReplicatedStorage
end

-- Nejblizsi volne misto u vody
local function najitMisto(kde: Vector3): (Ryby.Misto?, number)
	local obsazeno: { [string]: boolean } = {}
	for _, h in Players:GetPlayers() do
		local id = h:GetAttribute("Rybari")
		if typeof(id) == "string" then
			obsazeno[id] = true
		end
	end
	local nejbliz, dalka = nil :: Ryby.Misto?, math.huge
	for _, m in Ryby.MISTA do
		local d = ((m.sed.Position - kde) * VODOROVNE).Magnitude
		if d < dalka and not obsazeno[m.id] then
			nejbliz, dalka = m, d
		end
	end
	return nejbliz, dalka
end

function Rybareni.start()
	if not Config.PROTOTYP.RYBARENI then
		return
	end
	slozka = Instance.new("Folder")
	slozka.Name = "Fishing"
	slozka.Parent = workspace
	panel = RybarskyPanel.postavit()
	pripravVstupy()

	Sit.zprava("Rybareni").OnClientEvent:Connect(zprava)
	local function sledovat(kdo: Player)
		kdo:GetAttributeChangedSignal("Rybari"):Connect(function()
			atribut(kdo)
		end)
		if kdo:GetAttribute("Rybari") ~= nil then
			atribut(kdo)
		end
	end
	Players.PlayerAdded:Connect(sledovat)
	Players.PlayerRemoving:Connect(uklid)
	for _, kdo in Players:GetPlayers() do
		sledovat(kdo)
	end

	-- Jedna vyzva, ktera se stehuje k nejblizsimu volnemu mistu
	local dil = Sceny.kotva(slozka, "Spot", Vector3.zero)
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "Fish"
	vyzva.ActionText = T.vyzva
	vyzva.ObjectText = ""
	vyzva.KeyboardKeyCode = Enum.KeyCode.E
	vyzva.GamepadKeyCode = Enum.KeyCode.ButtonX
	vyzva.HoldDuration = 0
	vyzva.MaxActivationDistance = Ryby.DOSAH_VYZVY
	vyzva.RequiresLineOfSight = false
	vyzva.Enabled = false
	vyzva.Parent = dil
	local znacka = RybarskyPanel.znacka(dil)
	local vybrane: Ryby.Misto? = nil
	vyzva.Triggered:Connect(function()
		if vybrane and not moje() and povoleno() then
			odesel = false
			Zvuky.hrat("klik")
			Sit.zprava("Rybareni"):FireServer("nahodil", vybrane.id)
		end
	end)

	while true do
		task.wait(0.15)
		local _, koren = ziva(ja.Character)
		local smi = koren ~= nil and povoleno()
		if moje() then
			if smi then
				panel.misto()
			else
				dost()
			end
		elseif vstupy.Enabled or toci then
			uvolnit() -- pojistka: ovladani se vrati, at se stalo cokoli
		end
		-- Novy hrac nejdriv vylihne prvniho mazlicka, v pristavu smi rybarit kazdy
		local ukazat_ = smi and not moje() and (Odemceni.ma("Sbirka") or ja:GetAttribute("VPristavu") == true)
		local misto: Ryby.Misto?, dalka = nil, math.huge
		if ukazat_ and koren then
			misto, dalka = najitMisto(koren.Position)
		end
		if misto and dalka < 45 then
			vybrane = misto
			dil.Position = misto.sed.Position + Vector3.new(0, 2, 0)
		else
			vybrane = nil
		end
		vyzva.Enabled = vybrane ~= nil
		znacka.Enabled = vybrane ~= nil and dalka > Ryby.DOSAH_VYZVY + 1
	end
end

return Rybareni
