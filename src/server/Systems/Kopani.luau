--!strict
-- Kopani (zadani autora 24. 12.): kazde stisknuti je jeden uder. Dalsi uder do te same veci jde hned, jakmile hrac
-- o krok popojde, a je jedno kam. Drzet tlacitko na miste tedy nic nedela.
-- Tady se jen overi, ze hrac smi udelat uder. Co uder zpusobi, rozhoduje volajici (Systems/Uklid, Systems/Poklady).
-- Klient (Controllers/Naradi) podle atributu postavy Nastroj, PraceCil a Kop zahraje svih a vyzvu do kroku schova.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Prekazky = require(ReplicatedStorage.Shared.Prekazky)

local Kopani = {}

local PAUZA = 0.3 -- sekund mezi udery jednoho hrace (klient ma svih 0,5 s, ale novy uder ho smi prerusit)
local DOPAD = 0.24 -- za jak dlouho naradi dopadne
local REZERVA = 4 -- postava se mezi stisknutim a zpravou muze kousek pohnout
local KROK = Prekazky.KROK_STRANOU * 0.55 -- server vidi polohu se zpozdenim, proto staci mensi krok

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

local function naZemi(postava: Model): Vector3
	return postava:GetPivot().Position * Vector3.new(1, 0, 1)
end

function Kopani.vyzva(zasah: BasePart, p: Popis): ProximityPrompt
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "Work"
	vyzva.ActionText = p.akce
	vyzva.ObjectText = p.predmet
	vyzva.HoldDuration = 0
	vyzva.MaxActivationDistance = p.dosah
	vyzva.RequiresLineOfSight = false
	-- Odkud kdo udelal posledni uder. Kdo odejde ze hry, zmizi i odtud.
	local odkud: { [Player]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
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
		local kde = naZemi(postava)
		local minule = odkud[kdo]
		if minule and (kde - minule).Magnitude < KROK then
			return
		end
		posledni[kdo], odkud[kdo] = ted, kde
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
