--!strict
-- Zabira kamera kouli? Levny odhad pro smycky, ktere nemaji hybat vecmi za zady hrace: ctyri bocni roviny
-- zaberu, bez paprsku a bez dohledu (ten si hlida kazda smycka sama). Radsi rekne ano nez ne.
local Zaber = {}

local REZERVA = 0.15 -- radianu navic na kazdem okraji: rychle otoceni kamery a stiny
local NEJVIC = 1.5 -- skoro pravy uhel, dal uz bocni rovina nedava smysl

-- Uhly se pocitaji znovu, jen kdyz se zmeni priblizeni nebo okno
local minuleFov, minulyPomer = -1, -1
local sinX, cosX, sinY, cosY = 0, 1, 0, 1

function Zaber.vidi(kamera: Camera, stred: Vector3, polomer: number): boolean
	local okno = kamera.ViewportSize
	local fov, pomer = kamera.FieldOfView, okno.X / math.max(1, okno.Y)
	if fov ~= minuleFov or pomer ~= minulyPomer then
		minuleFov, minulyPomer = fov, pomer
		local pul = math.tan(math.rad(fov) / 2)
		local x = math.min(math.atan(pul * pomer) + REZERVA, NEJVIC)
		local y = math.min(math.atan(pul) + REZERVA, NEJVIC)
		sinX, cosX, sinY, cosY = math.sin(x), math.cos(x), math.sin(y), math.cos(y)
	end
	local p = kamera.CFrame:PointToObjectSpace(stred)
	-- Vzdalenost stredu od bocni a od horni (dolni) roviny; kladna = venku
	return math.abs(p.X) * cosX + p.Z * sinX <= polomer and math.abs(p.Y) * cosY + p.Z * sinY <= polomer
end

return Zaber
