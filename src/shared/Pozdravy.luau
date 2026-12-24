--!strict
-- Kolo pozdravu (prototyp 24. 12., Config.PROTOTYP.POZDRAVY): co hrac umi ukazat ostatnim a pravidla placnuti.
-- Kdo s kym si placl a jestli je za to odmena, rozhoduje Systems/Pozdravy. Klient (Controllers/Pozdravy)
-- hraje pohyby a partaka. Nic se neuklada do profilu.
local Pozdravy = {}

export type Pozdrav = {
	id: string,
	ikona: string, -- klic v client/Obrazky
	barva: Color3,
	trva: number, -- sekund
	animace: string?, -- slozka ve skriptu Animate kazde postavy; kdyz chybi, hraje se vlastni poza (client/PozaPostavy)
	stoji: boolean?, -- krok nebo skok ho ukonci
}

local hex = Color3.fromHex

-- V kole jdou za sebou po smeru hodin, prvni je nahore
Pozdravy.SEZNAM = {
	{ id = "mava", ikona = "Mavani", barva = hex("4094F0"), trva = 2.2, animace = "wave" },
	{ id = "tanec", ikona = "Tanec", barva = hex("B85AC0"), trva = 12, animace = "dance", stoji = true },
	{ id = "jasa", ikona = "Jasot", barva = hex("E0703A"), trva = 2.6, animace = "cheer" },
	{ id = "sedi", ikona = "Sednout", barva = hex("398E89"), trva = 600, stoji = true },
	{ id = "petka", ikona = "Petka", barva = hex("C8963A"), trva = 6 },
	{ id = "ukaz", ikona = "Sbirka", barva = hex("24AD69"), trva = 5, stoji = true },
} :: { Pozdrav }

Pozdravy.MEZI = 0.8 -- sekund mezi dvema pozdravy jednoho hrace
Pozdravy.DOHLED = 180 -- dal se pozdrav neposila

-- Placnuti: oba daji High five do OKNO sekund a stoji u sebe
Pozdravy.OKNO = 6
Pozdravy.DOSAH = 10 -- studu mezi postavami
Pozdravy.DOSAH_VYSKA = 5
Pozdravy.DOSAH_VYZVY = 16 -- odsud uz klient druheho hrace na zvednutou ruku upozorni
Pozdravy.UDER = 0.55 -- kdy od zpravy ruce plesknou
Pozdravy.PLACNUTI_TRVA = 1.2

-- Odmena: par zlatych obema (XP je od 24. 12. jen z jidla). Stejna dvojice jednou za DVOJICE sekund, jeden hrac nejvys ZA_HODINU krat.
Pozdravy.ZLATO = 15
Pozdravy.DVOJICE = 600
Pozdravy.ZA_HODINU = 6

function Pozdravy.najit(id: unknown): Pozdrav?
	for _, p in Pozdravy.SEZNAM do
		if p.id == id then
			return p
		end
	end
	return nil
end

-- Stoji dve postavy dost blizko na placnuti?
function Pozdravy.uSebe(a: Vector3, b: Vector3, rezerva: number): boolean
	local d = a - b
	return Vector2.new(d.X, d.Z).Magnitude <= Pozdravy.DOSAH + rezerva and math.abs(d.Y) <= Pozdravy.DOSAH_VYSKA
end

return Pozdravy
