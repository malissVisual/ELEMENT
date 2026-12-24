--!strict
-- Denni doba (24. 12.: vice zivota, vecer pak lepsi atmosfera). Tady se jen pocita, kolik je hodin a jak moc je
-- vecer; do Lighting pise jediny Controllers/Nalada a svetlusky pousti Controllers/Vzduch.
--
-- Cas se pocita z hodin serveru, takze svitani i vecer maji vsichni zaroven. Cyklus ma 1200 s jako pocasi sveta
-- (Shared.Pocasi): vychod slunce, dopoledne, odpoledne, zapad a modry vecer s lucernami. Vecer lezi mezi dvema
-- lovy vajec (Shared.Lov bezi 600 az 976) a mimo udalosti pocasi (420 az 600), aby na parkouru bylo videt.
-- Zapad (1000 az 1080) a vecer (1080 az 1190) musi sedet s Shared.Ryby.doba: podle nich berou ryby.
--
-- Zkouska ve Studiu: workspace:SetAttribute("DobaTed", "svitani" | "den" | "zapad" | "vecer"), "" nebo nil =
-- podle casu. Prepina ji i nabidka TEST (Mood).
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local DenNoc = {}

local STUDIO = RunService:IsStudio()
local PERIODA = 1200
-- { sekunda cyklu, hodiny }: mezi body se jde plynule. 29,9 = 5,9 dalsiho dne.
-- Poledne (slunce kolmo, kratke stiny) prejde behem udalosti pocasi, kdy ma nebe stejne vlastni hodinu.
-- Vecer zustava v modre hodine (17,62): uz od 17,7 Roblox oblohu ztmavi do hneda a svet pod ni vypada spinave.
local ROZVRH = {
	{ 0, 5.9 }, { 50, 7.2 }, { 130, 9 }, { 400, 10.4 }, { 600, 14 }, { 975, 15.6 },
	{ 1005, 17.3 }, { 1070, 17.42 }, { 1090, 17.6 }, { 1165, 17.63 }, { 1200, 29.9 },
}
local ZKOUSKA: { [string]: number } = { svitani = 6.5, den = 14.5, zapad = 17.4, vecer = 17.62 }

local function hladce(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Jak moc je v danou hodinu vecer (0 = den, 1 = tma)
function DenNoc.tma(h: number): number
	return if h > 12 then hladce((h - 17.45) / 0.15) else 1 - hladce((h - 5.4) / 0.9)
end

-- Jak moc je vecer prave ted. Ctou to lucerny (Pohyby, NocniZare), polarni zare, okna i pristav. Pocita se
-- z toho, co hrac na obloze opravdu vidi, tedy i pri udalosti pocasi.
function DenNoc.noc(): number
	return DenNoc.tma(Lighting.ClockTime)
end

-- Ktera hodina ma byt podle casu serveru (0 az 24)
function DenNoc.hodina(ted: number): number
	if STUDIO then
		local zkouska = workspace:GetAttribute("DobaTed")
		local h = if typeof(zkouska) == "string" then ZKOUSKA[zkouska] else nil
		if h then
			return h
		end
	end
	local t = ted % PERIODA
	for i = 2, #ROZVRH do
		local a, b = ROZVRH[i - 1], ROZVRH[i]
		if t <= b[1] then
			return (a[2] + (b[2] - a[2]) * hladce((t - a[1]) / (b[1] - a[1]))) % 24
		end
	end
	return ROZVRH[1][2]
end

return DenNoc
