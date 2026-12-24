--!strict
-- Pozy postav pro kolo pozdravu (Controllers/Pozdravy). Klouby se nastavuji pred fyzikou, po animaci postavy,
-- na kazdem klientovi zvlast. R15 ma od roku 2026 klouby AnimationConstraint, R6 a starsi postavy Motor6D;
-- oba maji Transform a C0. Uhly tady plati v osach trupu (X = predozadni kyv, kladny dopredu), do os kloubu
-- je prevede natoceni jeho C0, takze jedna poza sedi na R15 i R6.
local PozaPostavy = {}

type Kloub = { dil: string, jmeno: string }
type Misto = { r15: Kloub, r6: Kloub? }

local KLOUBY: { [string]: Misto } = {
	koren = { r15 = { dil = "LowerTorso", jmeno = "Root" }, r6 = { dil = "HumanoidRootPart", jmeno = "RootJoint" } },
	pas = { r15 = { dil = "UpperTorso", jmeno = "Waist" } },
	krk = { r15 = { dil = "Head", jmeno = "Neck" }, r6 = { dil = "Torso", jmeno = "Neck" } },
	pPaze = { r15 = { dil = "RightUpperArm", jmeno = "RightShoulder" }, r6 = { dil = "Torso", jmeno = "Right Shoulder" } },
	lPaze = { r15 = { dil = "LeftUpperArm", jmeno = "LeftShoulder" }, r6 = { dil = "Torso", jmeno = "Left Shoulder" } },
	pLoket = { r15 = { dil = "RightLowerArm", jmeno = "RightElbow" } },
	lLoket = { r15 = { dil = "LeftLowerArm", jmeno = "LeftElbow" } },
	pNoha = { r15 = { dil = "RightUpperLeg", jmeno = "RightHip" }, r6 = { dil = "Torso", jmeno = "Right Hip" } },
	lNoha = { r15 = { dil = "LeftUpperLeg", jmeno = "LeftHip" }, r6 = { dil = "Torso", jmeno = "Left Hip" } },
	pKoleno = { r15 = { dil = "RightLowerLeg", jmeno = "RightKnee" } },
	lKoleno = { r15 = { dil = "LeftLowerLeg", jmeno = "LeftKnee" } },
}

export type Poza = { [string]: CFrame }

local rad = math.rad

local function uhly(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(0, rad(y or 0), 0) * CFrame.Angles(rad(x), 0, 0) * CFrame.Angles(0, 0, rad(z or 0))
end

local function kloub(postava: Model, misto: Misto): any
	local popis = if postava:FindFirstChild("UpperTorso") then misto.r15 else misto.r6
	local cast = popis and postava:FindFirstChild(popis.dil)
	local k = cast and popis and cast:FindFirstChild(popis.jmeno)
	return if k and (k:IsA("Motor6D") or k:IsA("AnimationConstraint")) then k else nil
end

-- O kolik musi trup klesnout, aby stehna lezela na zemi
local function sednuti(postava: Model): number
	local koren = postava:FindFirstChild("HumanoidRootPart")
	local clovek = postava:FindFirstChildOfClass("Humanoid")
	local spodek, kycel = kloub(postava, KLOUBY.koren), kloub(postava, KLOUBY.pNoha)
	local stehno = postava:FindFirstChild("RightUpperLeg") or postava:FindFirstChild("Right Leg")
	if not koren or not koren:IsA("BasePart") or not clovek or not spodek or not kycel or not stehno or not stehno:IsA("BasePart") then
		return 1.5
	end
	-- R6 nema HipHeight, stoji na nohou
	local nohy = if stehno.Name == "Right Leg" then stehno.Size.Y else 0
	local trup = if stehno.Name == "Right Leg" then 0 else spodek.C0.Y - spodek.C1.Y
	return math.clamp(trup + kycel.C0.Y + koren.Size.Y / 2 + clovek.HipHeight + nohy - stehno.Size.Z / 2, 0, 4)
end

-- Poza pozdravu `druh` v case t (sekundy od zacatku). uder = kdy ruce plesknou (jen placnuti).
function PozaPostavy.poza(postava: Model, druh: string, t: number, uder: number): Poza
	if druh == "petka" then
		local ceka = math.sin(t * 7)
		return { pPaze = uhly(160 + 5 * ceka, 8, 6 * ceka), pLoket = uhly(8), pas = uhly(3, 6), krk = uhly(6) }
	elseif druh == "placnuti" then
		-- Naprah, plesknuti pred telem uprostred a chvilka, kdy ruka po uderu odskoci
		local naprah = math.clamp(t / uder, 0, 1)
		local dolu = math.clamp((t - uder + 0.13) / 0.13, 0, 1)
		local po = math.clamp((t - uder) / 0.35, 0, 1)
		local x = 150 + 25 * naprah - 57 * dolu * dolu + 14 * math.sin(po * math.pi)
		return { pPaze = uhly(x, 12 + 20 * dolu), pLoket = uhly(20 * (1 - dolu)), pas = uhly(6 * naprah - 12 * dolu, -14 * naprah + 26 * dolu) }
	elseif druh == "mava" then
		return { pPaze = uhly(158, -14, 20 * math.sin(t * 11)), pLoket = uhly(12), krk = uhly(4, 0, 6 * math.sin(t * 5)) }
	elseif druh == "jasa" then
		local buch = math.abs(math.sin(t * 7))
		return { koren = CFrame.new(0, 0.55 * buch, 0), pPaze = uhly(150 + 22 * buch, -12), lPaze = uhly(150 + 22 * buch, 12), krk = uhly(10) }
	elseif druh == "tanec" then
		local s, c = math.sin(t * 6), math.cos(t * 6)
		return {
			koren = CFrame.new(0.15 * s, -0.12 * math.abs(c), 0) * uhly(0, 14 * s, 5 * s), pas = uhly(-4, -18 * s, -6 * s),
			pPaze = uhly(85 + 45 * s, -10), lPaze = uhly(85 - 45 * s, 10), pLoket = uhly(35), lLoket = uhly(35), krk = uhly(5 * c, 10 * s),
		}
	elseif druh == "sedi" then
		local dech = math.sin(t * 1.8)
		return {
			koren = CFrame.new(0, -sednuti(postava), 0), pas = uhly(-4 + dech), krk = uhly(3 * dech, 14 * math.sin(t * 0.6)),
			pNoha = uhly(88, -11), lNoha = uhly(88, 11), pKoleno = uhly(-6), lKoleno = uhly(-6),
			pPaze = uhly(-28, 0, 12), lPaze = uhly(-28, 0, -12), pLoket = uhly(4), lLoket = uhly(4),
		}
	elseif druh == "ukaz" then
		-- Obe ruce k mazlickovi: "tada!"
		local dech = 5 * math.sin(t * 5)
		return { pas = uhly(-9), krk = uhly(-7), pPaze = uhly(62 + dech, -30), lPaze = uhly(62 + dech, 30), pLoket = uhly(12), lLoket = uhly(12) }
	end
	return {}
end

-- vaha 0 = jak postavu hraje jeji animace, 1 = poza. sama = postava bez vlastnich animaci (zkusebni):
-- jeji klouby nikdo neprepisuje, vychazi se proto vzdy z klidu.
function PozaPostavy.nastavit(postava: Model, poza: Poza, vaha: number, sama: boolean)
	for jmeno, misto in KLOUBY do
		local cil = poza[jmeno]
		local k = if cil or sama then kloub(postava, misto) else nil
		if k then
			local osy = k.C0.Rotation
			local od: CFrame = if sama then CFrame.identity else k.Transform
			k.Transform = if cil then od:Lerp(osy:Inverse() * cil * osy, vaha) else od
		end
	end
end

-- Dlan prave ruky
function PozaPostavy.dlan(postava: Model): Vector3?
	local ruka = postava:FindFirstChild("RightHand")
	if ruka and ruka:IsA("BasePart") then
		return ruka.Position
	end
	local paze = postava:FindFirstChild("Right Arm")
	return if paze and paze:IsA("BasePart") then (paze.CFrame * CFrame.new(0, -paze.Size.Y / 2, 0)).Position else nil
end

return PozaPostavy
