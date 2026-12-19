--!strict
-- Ostrovy (den 2): kazdy hrac dostane po prichodu svuj ostrov.
-- Kdyz odejde, ostrov se uvolni pro dalsiho hrace.
--
-- Dalsi systemy (lihen, vybehy, farma...) nemaji stavet na ostrove v PlayerAdded
-- a uklizet v PlayerRemoving: poradi techto udalosti mezi systemy neni zarucene.
-- Misto toho pouziji:
--   Ostrovy.poPrirazeni(funkce)   - hrac prave dostal ostrov
--   Ostrovy.predUvolnenim(funkce) - hrac odchazi a jeho veci jsou na ostrove jeste na miste
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Svet = require(script.Svet)

-- Ostrov prideleny jednomu hraci. Kazdy vlastnik dostane novou tabulku i novou slozku Obsah.
-- Kdyz hrac odejde, je platny = false a jeho Obsah je smazany. Kod, ktery si ostrov drzi
-- pres cekani (task.wait, task.delay...), tak uz nic neprida na ostrov dalsiho hrace.
-- Po kazdem cekani proto zkontroluj: if not ostrov.platny then return end
export type Ostrov = {
	index: number,
	model: Model, -- Workspace.Ostrovy.Ostrov_<index>
	povrch: CFrame, -- stred travnate plochy, predkem ke stredu sveta
	spawn: SpawnLocation,
	obsah: Folder, -- sem patri veci vlastnika (lihen, vybehy...)
	rozsireni: Folder, -- teren a mosty preziji prekresleni mazlicku
	vlastnik: Player,
	platny: boolean,
}

type Posluchac = (hrac: Player, ostrov: Ostrov) -> ()

-- Jedno misto pro ostrov ve svete. Zustava po celou dobu serveru.
type Misto = {
	stavba: Svet.StavbaOstrova,
	ostrov: Ostrov?, -- komu je ted prideleny
}

-- Jak dlouho nejvys cekat, nez engine dodela postavu, ktera se zacala nacitat drive nez ostrov
local CEKANI_NA_POSTAVU = 10 -- sekund

local Ostrovy = {}

local mista: { Misto } = {}
local podleHrace: { [Player]: Ostrov } = {}
local poPrirazeni: { Posluchac } = {}
local predUvolnenim: { Posluchac } = {}

-- Ostrov hrace, nebo nil, kdyz zadny nema
function Ostrovy.ostrovHrace(hrac: Player): Ostrov?
	return podleHrace[hrac]
end

-- funkce(hrac, ostrov) se zavola pokazde, kdyz nejaky hrac dostane ostrov.
-- Hned se zavola i pro hrace, kteri uz ostrov maji.
function Ostrovy.poPrirazeni(funkce: Posluchac)
	table.insert(poPrirazeni, funkce)
	for hrac, ostrov in podleHrace do
		task.spawn(funkce, hrac, ostrov)
	end
end

-- funkce(hrac, ostrov) se zavola, kdyz hrac odchazi, jeste nez se ostrov uklidi.
-- Obsah ostrova je na miste jen do prvniho cekani (task.wait a podobne).
function Ostrovy.predUvolnenim(funkce: Posluchac)
	table.insert(predUvolnenim, funkce)
end

local function najitVolneMisto(): Misto?
	for _, misto in mista do
		if misto.ostrov == nil then
			return misto
		end
	end
	return nil
end

-- Postava, ktera se zacala nacitat drive, nez mel hrac ostrov, mohla skoncit jinde
-- (na cizim ostrove nebo v mori). Pockame, az ji engine dodela, a pripadne ji presuneme.
local function presunoutNaOstrov(hrac: Player, ostrov: Ostrov)
	local postava = hrac.Character
	if not postava then
		return
	end
	local konec = os.clock() + CEKANI_NA_POSTAVU
	while not (postava.Parent and hrac:HasAppearanceLoaded()) and os.clock() < konec do
		task.wait(0.1)
	end
	task.wait() -- engine postavu jeste presouva na spawn

	if not ostrov.platny or hrac.Parent ~= Players or hrac.Character ~= postava then
		return -- hrac odesel, nebo uz ma novou postavu (ta se objevi rovnou na ostrove)
	end
	local poloha = postava:GetPivot().Position
	local stred = ostrov.povrch.Position
	local odStredu = Vector3.new(poloha.X - stred.X, 0, poloha.Z - stred.Z).Magnitude
	if odStredu <= Config.OSTROV.POLOMER_PLAZE then
		return -- uz stoji na svem ostrove
	end

	-- 3 study nad travou stoji postava nohama na zemi
	local cil = ostrov.spawn.CFrame * CFrame.new(0, 3.5, 0)
	-- At hrac uz ma ostrov nacteny, nez ho tam presuneme (StreamingEnabled)
	pcall(function()
		hrac:RequestStreamAroundAsync(cil.Position)
	end)
	if ostrov.platny and hrac.Character == postava then
		postava:PivotTo(cil)
	end
end

local function priradit(hrac: Player)
	if podleHrace[hrac] then
		return -- uz ostrov ma
	end

	local misto = najitVolneMisto()
	if not misto then
		-- Nemelo by nastat: ostrovu je o jeden vic nez mist na serveru.
		-- Kdyz ano, Server Size je asi vetsi nez Config.OSTROV.MAX_HRACU.
		warn(`[Ostrovy] Pro {hrac.Name} neni volny ostrov (ostrovu je {#mista})`)
		hrac:Kick(Texty.SERVER_PLNY)
		return
	end

	local stavba = misto.stavba
	local rozsireni = Instance.new("Folder")
	rozsireni.Name = "Islands"
	rozsireni.Parent = stavba.model
	local ostrov: Ostrov = {
		rozsireni = rozsireni,
		index = stavba.index,
		model = stavba.model,
		povrch = stavba.povrch,
		spawn = stavba.spawn,
		obsah = Svet.novaSlozkaObsahu(stavba.model),
		vlastnik = hrac,
		platny = true,
	}
	misto.ostrov = ostrov
	podleHrace[hrac] = ostrov

	stavba.model:SetAttribute("VlastnikId", hrac.UserId)
	if workspace.StreamingEnabled then stavba.model:AddPersistentPlayer(hrac) end
	local tabule = stavba.napis.Parent :: BillboardGui
	tabule.PlayerToHideFrom = hrac
	stavba.napis.Text = Texty.ostrovHrace(hrac.DisplayName)
	hrac:SetAttribute("Ostrov", stavba.index)
	hrac.RespawnLocation = stavba.spawn -- kazda dalsi postava se objevi tady

	if hrac.Character then
		task.spawn(presunoutNaOstrov, hrac, ostrov)
	end
	for _, funkce in poPrirazeni do
		task.spawn(funkce, hrac, ostrov)
	end
end

local function uvolnit(hrac: Player)
	local ostrov = podleHrace[hrac]
	if not ostrov then
		return
	end

	-- Nejdriv at si ostatni systemy ulozi a uklidi sve veci, dokud jsou na ostrove
	for _, funkce in predUvolnenim do
		task.spawn(funkce, hrac, ostrov)
	end

	podleHrace[hrac] = nil
	ostrov.platny = false
	ostrov.obsah:Destroy()
	ostrov.rozsireni:Destroy()
	if workspace.StreamingEnabled then ostrov.model:RemovePersistentPlayer(hrac) end

	local misto = mista[ostrov.index]
	misto.ostrov = nil
	misto.stavba.model:SetAttribute("VlastnikId", nil)
	misto.stavba.napis.Text = Texty.VOLNY_OSTROV
	local tabule = misto.stavba.napis.Parent :: BillboardGui
	tabule.PlayerToHideFrom = nil
end

function Ostrovy.init()
	Svet.odstranitSablonuStudia()

	-- Nejdriv ostrovy (to je rychle), at ma kazda postava kde stat,
	-- i kdyby se objevila jeste behem stavby more.
	local slozka = Instance.new("Folder")
	slozka.Name = "Ostrovy"
	for index = 1, Rozlozeni.POCET_OSTROVU do
		local stavba = Svet.postavitOstrov(index, Rozlozeni.stredOstrova(index), slozka)
		mista[index] = { stavba = stavba, ostrov = nil }
	end
	slozka.Parent = workspace

	-- Potom more (chvili trva, server mezi radami kratce pocka)
	Svet.postavitMore()
	print(`[Ostrovy] Postaveno {Rozlozeni.POCET_OSTROVU} ostrovu pro {Config.OSTROV.MAX_HRACU} hracu`)
end

function Ostrovy.start()
	Players.PlayerAdded:Connect(priradit)
	Players.PlayerRemoving:Connect(uvolnit)
	-- Hraci, kteri prisli drive, nez se system spustil (ve Studiu vzdy)
	for _, hrac in Players:GetPlayers() do
		priradit(hrac)
	end

	-- Na skutecnem serveru zkontrolujeme, jestli Server Size sedi s poctem ostrovu.
	-- Ve Studiu Players.MaxPlayers skutecne nastaveni neukazuje, tam to nema smysl.
	if not RunService:IsStudio() then
		task.delay(5, function()
			if Players.MaxPlayers > Config.OSTROV.MAX_HRACU then
				warn(
					`[Ostrovy] Players.MaxPlayers je {Players.MaxPlayers}, ale ostrovy jsou pro `
						.. `{Config.OSTROV.MAX_HRACU} hracu. Zkontroluj Server Size v Game Settings > Places.`
				)
			end
		end)
	end
end

return Ostrovy
