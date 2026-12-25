--!strict
-- Zpravy mezi klientem a serverem. Server je vytvori, klient na ne pocka.
-- Novou zpravu staci pridat do seznamu JMENA.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JMENA = {
	"Novinky", -- klient -> server: "mam" | "videl"; server -> klient: (je co ukazat) update log (Systems/Novinky)
	"Slepice", -- klient -> server: slepice hrace dohonily, prvni vejce se vraci do hliny (Systems/Start)
	"Ukoly", -- klient -> server: ("stav" | "ukol" | "truhla" | "razitko", poradi ukolu); server -> klient: (zaznam nebo nil, udalost) (Systems/Ukoly)
	"Zkouska", -- klient -> server, jen ve Studiu: zkusebni nabidka prototypu (Systems/Zkouska)
	"Stav", -- server -> klient: aktualni stav hrace (lihen, tvorove, vydelek)
	"ChciStav", -- klient -> server: posli mi stav
	"KoupitVejce", -- klient -> server: (idDruhu)
	"Vylihnout", -- klient -> server: (id habitatu, cislo hnizda)
	"Postavit", -- klient -> server: ("habitat" | "zahon" | "arena" | "chovna", zivel, ostrov, x, z)
	"Presunout", -- klient -> server: ("habitat" | "zahon" | "arena" | "chovna", id habitatu nebo poradi zahonu (arena a chovna 1), ostrov, x, z)
	"Zona", -- klient -> server: (cisloZony) koupit parcelu (totez dela vyzva u cedule). Uklid jde pres vyzvu na prekazce (Systems/Uklid).
	"Vybrat", -- klient -> server: vybrat zlato ze vsech habitatu (s id habitatu jen z jednoho)
	"Cestovat", -- klient -> server: ("pristav" | "domov") nebo ("navsteva", userId hostitele)
	"Poklad", -- server -> klient: { akce = "kus" | "mapa" | "truhla", ... } zakopane poklady (Controllers/Poklady)
	"Hvezda", -- server -> hrac: { id, misto, zlato, gemy, kolik } sebral spadlou hvezdu (Controllers/PocasiSveta)
	"Blackwake", -- pouze server -> hrac: postup, pohyb kapitana, chyteni a vysledek
	"Posadka", -- server -> klient: { kdo, clenu, zlato?, gemy? } dalsi hrac dobehl tentyz Egg Hunt; zlato ma jen clen posadky (Controllers/Posadka)
	"Plachta", -- klient -> server: ("vzor" | "cil", klic melodie) vzor na vlajce a pristi cil
	"Habitat", -- klient -> server: (id habitatu) vylepsit habitat o uroven
	"Farma", -- klient -> server: (poradi farmy, nil | "domek" | "kropeni" | "puda" | "strasak") vylepsit domek o uroven nebo koupit dalsi stupen vybavy
	"Presadit", -- klient -> server: (id mazlicka, id habitatu) prestehovat mazlicka
	"Vylepsit", -- klient -> server: ("hrad" | "hnizdo") vylepseni hradu za gemy
	"Zasadit", -- klient -> server: (cisloPole, idPlodiny)
	"Sklidit", -- klient -> server: (cisloPole)
	"Nakrmit", -- klient -> server: (idTvora)
	"Krizit", -- klient -> server: (idTvoraA, idTvoraB) zacit krizeni v chovne
	"VyzvednoutVejce", -- klient -> server: hotove vejce z chovny poslat do volneho hnizda veze
	"SoubojStart", -- klient -> server: (seznam id mazlicku v poradi nastupu, cislo dungeonu z Boj.DUNGEONY) zacit souboj
	"Tym", -- klient -> server: (seznam id mazlicku) tym do areny; plati atribut hrace Tym "3,1,2" (Systems/Souboje)
	"SoubojUtok", -- klient -> server: ("zakladni", "element" nebo id nauceneho utoku z Shared.Utoky)
	"Dojo", -- klient -> server: (id mazlicka, id utoku, id vymeneneho utoku nebo nil) naucit, vylepsit nebo dat do slotu; server -> klient: (id mazlicka, id utoku, uroven, "novy" | "vys" | "slot") (Systems/Dojo)
	"SoubojKonec", -- klient -> server: zavrel jsem souboj
	"Souboj", -- server -> klient: co se v souboji stalo
	"Lihnuti", -- server -> vsichni klienti: { majitel, ostrov, hnizdo, druh, habitat, tvor, novy } z vejce se prave vylihl mazlicek (Controllers/Lihnuti)
	"Krmeni", -- server -> vsichni klienti: { majitel, ostrov, habitat, tvor, druh, pred, level, mera } mazlicek dostal najist (Controllers/Krmeni)
	"Odemceno", -- server -> vsichni klienti: { majitel, ostrov, cislo, povrch } most je volny a ostrov `cislo` patri majiteli (Controllers/NovyOstrov)
	"Partak", -- klient -> server: ("volba", id mazlicka nebo 0) | ("trik", 1 az 3); server -> klient: (hrac, "trik" | "krmeni", cislo) | (hrac, "vzal", Partak.Staty)
	"Prani", -- klient -> server: (userId majitele, id mazlicka) pohladit, (userId, id, "svacina") dat svacinu ze stanku; server -> vsichni klienti: { akce = "hladi" | "splneno", majitel, tvor, ... } (Systems/Prani)
	"Navsteva", -- klient -> server: ("srdce", userId majitele); server -> klient: { akce = "prisel" | "srdce" | "plno" | "zavreno" | "okno", ... } (Systems/Navstevy)
	"Pozdravy", -- klient -> server: (id pozdravu ze Shared.Pozdravy); server -> klient: { akce = "pozdrav" | "placnuti", ... } (Systems/Pozdravy)
	"Ozdoba", -- klient -> server: ("schovat", poradi) ozdobu do zasoby; server -> klient: seznam ozdob hrace, posila se pri zmene (Systems/Dekorace)
	"Objeveno", -- server -> vsichni klienti: { majitel, ostrov, typ, misto } hrac dostavel odkrytou ruinu, je z ni arena nebo chovna (Controllers/Objev)
	"Porost", -- klient -> server: sekl jsem srpem; server -> klient: (misto, zlato, je parcela cela posekana) (Systems/Porost)
	"Prisery", -- klient -> server: ("sek", id) | ("okno", otevrene); server -> klient: { akce = "vlna" | "zasah" | "smrt" | "rana" | "zahojeno" | "omdlel", ... } (Systems/Prisery)
	"Dul", -- server -> vsichni klienti: { akce = "otevreno" | "vybrano", majitel, misto, ... } (Systems/Dul)
	"Zily", -- server -> vsichni klienti: { akce = "uder" | "vytezeno" | "netopyr" | "utekl" | "chycen", majitel, misto, kolik, ... } krystalove zily v jeskyni (Systems/Zily)
	"Trenink", -- klient -> server: (id mazlicka, "sila" | "zivoty" | "zlato") trenovat u oltare; server -> klient: (id mazlicka, vlastnost, stupen) (Systems/Trenink)
	"Rybareni", -- klient -> server: ("nahodil", id mista), "sekl", "vytahl" nebo "dost"; server -> klient: { akce = "hod" | "zaber" | "tah" | "brzy" | "utekla" | "ulovek", hrac, ... } (Systems/Rybareni)
}

local Sit = {}

local slozka: Instance
if RunService:IsServer() then
	local nova = Instance.new("Folder")
	nova.Name = "Zpravy"
	for _, jmeno in JMENA do
		local zprava = Instance.new("RemoteEvent")
		zprava.Name = jmeno
		zprava.Parent = nova
	end
	nova.Parent = ReplicatedStorage
	slozka = nova
else
	slozka = ReplicatedStorage:WaitForChild("Zpravy")
end

function Sit.zprava(jmeno: string): RemoteEvent
	return slozka:WaitForChild(jmeno) :: RemoteEvent
end

return Sit
