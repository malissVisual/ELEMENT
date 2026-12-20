--!strict
-- Budovy (zadani autora 19. 12.): hrad lihne stoji od zacatku, habitaty a zahony farmy stavi hrac
-- volne na ostrove v rezimu Build. O miste, cene a vlastnictvi rozhoduje server podle Shared.Stavby.
--   Postavit("habitat", zivel, ostrov, x, z)   Postavit("zahon", nil, ostrov, x, z)
--   Presunout("habitat", id, ostrov, x, z)     Presunout("zahon", poradi, ostrov, x, z)
--   Habitat(id) vylepsi habitat o uroven
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Budovy = {}

-- Hrac bez mazlicka stavi habitat jen pro vejce, ktere ma (v hnizde nebo v naruci).
-- Jinak by si prvni habitat zdarma postavil pro jiny zivel a vejce by nemel kam vylihnout.
local function pasujeNaVejce(data: Data.DataHrace, element: string): boolean
	local vejce: { string } = {}
	for n = 1, Data.HNIZD do
		local v = Data.hnizdo(data, n)
		if v then
			table.insert(vejce, v.druh)
		end
	end
	if data.nese ~= "" then
		table.insert(vejce, data.nese)
	end
	if #vejce == 0 then
		return true
	end
	for _, id in vejce do
		local druh = Druhy.najit(id)
		if druh and Stavby.muzeBydlet(druh, element) then
			return true
		end
	end
	return false
end

local function postavit(hrac: Player, typ: unknown, zivel: unknown, o: unknown, x: unknown, z: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data then
		return
	end
	if typ == "habitat" then
		if not Stavby.jeElement(zivel) or not Stavby.lze(data :: any, "habitat", o, x, z) then
			return
		end
		local element = zivel :: string
		if #data.tvorove == 0 and not pasujeNaVejce(data, element) then
			return
		end
		if not Data.pridatZlato(hrac, -Stavby.cenaHabitatu(#data.habitaty)) then
			return
		end
		table.insert(data.habitaty, { id = data.dalsiHabitat, element = element, uroven = 1, o = o :: number, x = x :: number, z = z :: number, zlato = 0 })
		data.dalsiHabitat += 1
	elseif typ == "zahon" then
		local cena = Config.BUDOVY.ZAHONY[#data.zahony + 1]
		if not cena or #data.zahony >= Plodiny.POCET_POLI or not Stavby.lze(data :: any, "zahon", o, x, z) then
			return
		end
		-- Hrac bez mazlicka a bez vejce si musi nechat zlato na prvni vejce.
		-- Neplati pro toho, kdo ma prvni vejce zdarma jeste pred sebou nebo v naruci.
		if #data.tvorove == 0 and Data.vajec(data) == 0 and data.startHotov and data.nese == "" and data.zlato - cena < Druhy.MIN_CENA then
			return
		end
		if not Data.pridatZlato(hrac, -cena) then
			return
		end
		table.insert(data.zahony, { o = o :: number, x = x :: number, z = z :: number })
	else
		return
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function presunout(hrac: Player, typ: unknown, ktery: unknown, o: unknown, x: unknown, z: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(ktery) ~= "number" then
		return
	end
	if typ == "habitat" then
		local h = Tvorove.najitHabitat(data, ktery)
		if not h or not Stavby.lze(data :: any, "habitat", o, x, z, "habitat", h.id, h.uroven) then
			return
		end
		h.o, h.x, h.z = o :: number, x :: number, z :: number
		h.puvodni = nil
	elseif typ == "zahon" then
		local misto = data.zahony[ktery]
		if not misto or not Stavby.lze(data :: any, "zahon", o, x, z, "zahon", ktery) then
			return
		end
		misto.o, misto.x, misto.z = o :: number, x :: number, z :: number
	else
		return
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function vylepsit(hrac: Player, id: unknown)
	local data = Tvorove.prijmout(hrac)
	local h = data and Tvorove.najitHabitat(data, id)
	local cena = h and Stavby.cenaVylepseni(h.uroven)
	if not data or not h or not cena then
		return
	end
	-- Vylepseny habitat je vetsi: musi se na svem miste vejit
	if not Stavby.lze(data :: any, "habitat", h.o, h.x, h.z, "habitat", h.id, h.uroven + 1) then
		return
	end
	Tvorove.usadit(data) -- vydelek do ted se pocita jeste se starym stropem
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	h.uroven += 1
	h.puvodni = nil
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

function Budovy.start()
	assert(#Config.BUDOVY.ZAHONY == Plodiny.POCET_POLI, "Config.BUDOVY.ZAHONY musi mit cenu pro kazdy zahon")
	assert(#Config.HABITATY.VYLEPSENI == Stavby.NEJVIC_UROVEN - 1, "Config.HABITATY.VYLEPSENI musi mit cenu pro kazdou dalsi uroven")
	assert(#Config.HABITATY.STRANA == Stavby.NEJVIC_UROVEN, "Config.HABITATY.STRANA musi mit hodnotu pro kazdou uroven")
	assert(#Config.HABITATY.MINUT == Stavby.NEJVIC_UROVEN, "Config.HABITATY.MINUT musi mit hodnotu pro kazdou uroven")
	Sit.zprava("Postavit").OnServerEvent:Connect(postavit)
	Sit.zprava("Presunout").OnServerEvent:Connect(presunout)
	Sit.zprava("Habitat").OnServerEvent:Connect(vylepsit)
end

return Budovy
