--!strict
-- Kratky klik na stavbu ve svete (24. 12.). Podrzena stavba se zvedne a tahne (Stavba.luau), proto klik
-- na budovu (ClickDetector) smi neco otevrit, sklidit nebo vybrat jen tehdy, kdyz hrac tlacitko nebo prst
-- hned zase pustil a mezitim s nim neujel. ClickDetector sam delku stisku nerika.
local UserInputService = game:GetService("UserInputService")

local Stavba = require(script.Parent.Stavba)

local Klik = {}

local NEJDELE = 0.3 -- o kousek min nez PODRZET ve Stavba.luau (0,32 s)
local POSUN = 14 -- px, stejne jako POHYB_STISKU ve Stavba.luau
local PROBUZENI = 0.3 -- stisk takhle blizko chvili, kdy okno hry dostalo pozornost, ho jen probudil
local CEKAT = 3 -- jak dlouho nejvys se ceka na pusteni (sekundy)

type Stisk = { vstup: InputObject, od: number, pozice: Vector3, konec: number?, posun: number }
local posledni: Stisk? = nil
local probuzeno = -math.huge -- kdy okno hry naposledy dostalo pozornost

local function jeStisk(vstup: InputObject): boolean
	return vstup.UserInputType == Enum.UserInputType.MouseButton1 or vstup.UserInputType == Enum.UserInputType.Touch
end

UserInputService.WindowFocused:Connect(function()
	probuzeno = os.clock()
end)

UserInputService.InputBegan:Connect(function(vstup: InputObject)
	if jeStisk(vstup) then
		posledni = { vstup = vstup, od = os.clock(), pozice = vstup.Position, posun = 0 }
	end
end)

UserInputService.InputEnded:Connect(function(vstup: InputObject)
	local s = posledni
	-- Prst poznam podle jeho vstupu (druhy muze drzet paku chuze), mys ma tlacitko jen jedno
	if s and not s.konec and jeStisk(vstup) and (vstup == s.vstup or (vstup.UserInputType == Enum.UserInputType.MouseButton1 and s.vstup.UserInputType == vstup.UserInputType)) then
		s.konec = os.clock()
		s.posun = (vstup.Position - s.pozice).Magnitude
	end
end)

-- Patril posledni stisk jen oknu? Kdo se klikem vraci z jine aplikace, nechce tim sklidit farmu, na kterou se
-- zrovna trefil (nejspis tak se 20. 12. pole jednou "samo sklidilo", dolozene to neni).
function Klik.probudil(): boolean
	local s = posledni
	return s ~= nil and math.abs(s.od - probuzeno) < PROBUZENI
end

-- Zavola akci, kdyz byl prave probihajici nebo prave skonceny stisk kratky a hrac nic nepoklada.
-- Klik bez mysi a prstu (ovladac) plati hned.
function Klik.kratky(akce: () -> ())
	if Stavba.poklada() then
		return
	end
	task.spawn(function()
		local s = posledni
		if (not s or s.konec) and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			task.wait() -- klik dorazil driv nez zprava o stisku
			s = posledni
		end
		if not s or (s.konec and os.clock() - s.konec > 0.5) then
			akce()
			return
		end
		local nejdele = os.clock() + CEKAT
		while not s.konec and os.clock() < nejdele do
			task.wait()
		end
		local konec = s.konec
		if konec and konec - s.od <= NEJDELE and s.posun <= POSUN and not Klik.probudil() and not Stavba.poklada() then
			akce()
		end
	end)
end

return Klik
