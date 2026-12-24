--!strict
-- Velka prace na klientovi po kouskach: nikdo nesmi postavit stovky dilu v jednom snimku, obraz by se zasekl.
--   Davky.postavit(function(dech)      vola se z vlastni ulohy (task.spawn nebo smycka start()), smi cekat
--       for ... do
--           postavit jeden kousek
--           dech()                     kdyz uz je pridel snimku utraceny, pocka na dalsi snimek
--       end
--   end)
-- Pridel maji vsechny davky dohromady. Po kazdem dech() mohl ubehnout cas: kdo drzi model ze serveru, at se
-- znovu podiva, jestli jeste stoji. Behem priletu na ostrov (Controllers/Prilet) davky stoji (pozastavit).
local RunService = game:GetService("RunService")

local Davky = {}

local PRIDEL = 0.004 -- sekund prace v jednom snimku
local PRIDEL_KRYTY = 0.012 -- dokud svet zakryva uvodni zed (client/Uvod), na plynulosti nezalezi
local NEJDELSI_PAUZA = 15 -- sekund: kdyby se na pokracovani zapomnelo, davky se rozjedou samy
local NEJDELE = 6 -- snimku: potom smi aspon jeden kousek, i kdyby pridel porad brali jini

local rozdelano = 0
local utraceno = 0
local stojiDo = 0
local kryto = false

RunService.Heartbeat:Connect(function()
	utraceno = 0
end)

local function novyDech(): () -> ()
	local od = os.clock()
	return function()
		utraceno += os.clock() - od
		local pridel = if kryto then PRIDEL_KRYTY else PRIDEL
		if os.clock() < stojiDo or utraceno >= pridel then
			local cekal = 0
			repeat
				task.wait()
				cekal += 1
			until os.clock() >= stojiDo and (utraceno < pridel or cekal >= NEJDELE)
		end
		od = os.clock()
	end
end

-- Provede praci po davkach. Vrati se, az je hotova; chybu posle dal volajicimu.
function Davky.postavit(prace: (dech: () -> ()) -> ())
	rozdelano += 1
	local ok, chyba = pcall(prace, novyDech())
	rozdelano -= 1
	if not ok then
		error(chyba, 0)
	end
end

-- Nikdo zrovna nic nestavi
function Davky.hotovo(): boolean
	return rozdelano == 0
end

-- true = zadna davka nepokracuje, dokud nekdo nezavola pozastavit(false)
function Davky.pozastavit(ano: boolean)
	stojiDo = if ano then os.clock() + NEJDELSI_PAUZA else 0
end

-- true = svet je zakryty, davky smi pracovat rychleji
function Davky.zakryto(ano: boolean)
	kryto = ano
end

return Davky
