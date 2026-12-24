--!strict
-- Kopani (zadani autora 24. 12.): kazde stisknuti je jeden uder. Dalsi uder do te same veci jde po kratke pauze
-- (Prekazky.PAUZA_UDERU) a hrac se pri tom nemusi hnout z mista.
-- Tady se jen overi, ze hrac smi udelat uder. Co uder zpusobi, rozhoduje volajici (Systems/Uklid, Systems/Poklady).
-- Klient (Controllers/Naradi) podle atributu postavy Nastroj, PraceCil a Kop zahraje svih a vyzvu po dobu pauzy schova.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Prekazky = require(ReplicatedStorage.Shared.Prekazky)

local Kopani = {}

local PAUZA = 0.3 -- sekund mezi udery jednoho hrace (klient ma svih 0,5 s, ale novy uder ho smi prerusit)
local DOPAD = 0.24 -- za jak dlouho naradi dopadne
local REZERVA = 4 -- postava se mezi stisknutim a zpravou muze kousek pohnout
local PAUZA_STEJNE = Prekazky.PAUZA_UDERU * 0.75 -- zpravy chodi nerovnomerne, proto server ceka o neco min nez klient

local posledni: { [Player]: number } = {}

export type Popis = {
	akce: string,
	predmet: string,
	dosah: number,
	stred: Vector3, -- na zemi uprostred veci, kam naradi miri
	nastroj: () -> string,
	smi: ((kdo: Player) -> boolean)?,
	uder: (kdo: Player) -> (),
}

function Kopani.vyzva(zasah: BasePart, p: Popis): ProximityPrompt
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "Work"
	vyzva.ActionText = p.akce
	vyzva.ObjectText = p.predmet
	vyzva.HoldDuration = 0
	vyzva.MaxActivationDistance = p.dosah
	vyzva.RequiresLineOfSight = false
	-- Kdy kdo udelal posledni uder do teto veci. Kdo odejde ze hry, zmizi i odtud.
	local minule: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	vyzva.Triggered:Connect(function(kdo: Player)
		local postava = kdo.Character
		local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
		if not postava or not clovek or clovek.Health <= 0 or not zasah:IsDescendantOf(workspace) then
			return
		end
		local ted = os.clock()
		if ted - (posledni[kdo] or -math.huge) < PAUZA or (p.smi and not p.smi(kdo)) then
			return
		end
		if (postava:GetPivot().Position - zasah.Position).Magnitude > vyzva.MaxActivationDistance + REZERVA then
			return
		end
		if ted - (minule[kdo] or -math.huge) < PAUZA_STEJNE then
			return
		end
		posledni[kdo], minule[kdo] = ted, ted
		postava:SetAttribute("PraceCil", p.stred)
		postava:SetAttribute("Nastroj", p.nastroj())
		postava:SetAttribute("Kop", ((postava:GetAttribute("Kop") :: number?) or 0) + 1)
		task.delay(DOPAD, function()
			if kdo.Parent and zasah:IsDescendantOf(workspace) then
				p.uder(kdo)
			end
		end)
	end)
	vyzva.Parent = zasah
	return vyzva
end

function Kopani.start()
	Players.PlayerRemoving:Connect(function(hrac: Player)
		posledni[hrac] = nil
	end)
end

return Kopani
