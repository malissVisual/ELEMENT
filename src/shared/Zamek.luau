--!strict
-- Zamek relace u ulozeneho profilu (plan vydani, nalez kontroly kodu 20. 12.).
-- Proc: hrac odejde ze serveru A, jehoz ulozeni se jeste nepovedlo a opakuje se, a hned se pripoji na
-- server B. B by nacetl starsi profil a pozdeji jim prepsal az dve minuty postupu.
-- Jak: v ulozene tabulce profilu je pole `zamek = { s = id relace, t = cas }`. Id relace je jmeno serveru
-- a poradove cislo nacteni, takze i navrat na tentyz server je nova relace. Server si zamek pri nacteni
-- zapise, pri kazdem prubeznem ulozeni obnovi a pri odchodu hrace smaze. Jina relace profil nenacte,
-- dokud zamek drzi nekdo jiny a neni prosly; a zapise jen ta, ktera zamek prave drzi.
-- Tady jsou jen ciste vypocty nad hodnotou z uloziste (zadne sluzby), aby sly zkouset bez DataStore.
-- Volaji se uvnitr DataStore:UpdateAsync, proto nesmi cekat.
local Config = require(script.Parent.Config)

local Zamek = {}

-- Po teto dobe bez obnovy se zamek bere jako opusteny (server spadl). Zivy server ho obnovuje pri
-- kazdem prubeznem ulozeni, proto rezerva minutu nad jeho periodu.
Zamek.PLATI = Config.ZLATO.UKLADAT_KAZDYCH + 60
-- Jak dlouho novy server ceka, nez stary dopise a zamek pusti (jeho ulozeni se opakuje nejdele 14 s)
Zamek.CEKAT = 20
Zamek.KROK = 2 -- sekund mezi pokusy

-- Drzi profil jiny server? Vraci take stari jeho zamku v sekundach.
function Zamek.cizi(ulozene: any, server: string, ted: number): (boolean, number)
	local z = if typeof(ulozene) == "table" then ulozene.zamek else nil
	if typeof(z) ~= "table" or typeof(z.s) ~= "string" or typeof(z.t) ~= "number" or z.s == server then
		return false, 0
	end
	return true, ted - z.t
end

-- Nacteni: vraci hodnotu, kterou ma server zapsat (profil se svym zamkem), nebo nil, kdyz profil drzi
-- jiny zivy server. Hrac, ktery jeste nic ulozeneho nema, dostane jen znacku `prazdny`: tabulka bez ni
-- by se pri pristim nacteni prevadela jako stary profil. vynutit = vzit i zivy cizi zamek (jen Studio).
function Zamek.vzit(ulozene: any, server: string, ted: number, vynutit: boolean?): { [string]: any }?
	local drzi, stari = Zamek.cizi(ulozene, server, ted)
	if drzi and stari < Zamek.PLATI and not vynutit then
		return nil
	end
	local nove: { [string]: any } = if typeof(ulozene) == "table" then ulozene else { prazdny = true }
	nove.zamek = { s = server, t = ted }
	return nove
end

-- Je to jen znacka noveho hrace bez profilu (viz Zamek.vzit)?
function Zamek.prazdny(ulozene: any): boolean
	return typeof(ulozene) == "table" and ulozene.prazdny == true
end

-- Ulozeni: vraci hodnotu k zapsani, nebo nil, kdyz zamek v ulozisti neni nas. Bud ho prevzala jina
-- relace (pracuje s nactenym profilem a tenhle zapis by ji ho prepsal), nebo uz ho mezitim i pustila;
-- opozdeny zapis by v obou pripadech vratil starsi stav. uvolnit = hrac odchazi, zamek se smaze.
function Zamek.zapsat(ulozene: any, profil: { [string]: any }, server: string, ted: number, uvolnit: boolean): { [string]: any }?
	local z = if typeof(ulozene) == "table" then ulozene.zamek else nil
	if typeof(z) ~= "table" or z.s ~= server then
		return nil
	end
	profil.zamek = if uvolnit then nil else { s = server, t = ted }
	profil.prazdny = nil
	return profil
end

-- Pusti zamek bez zmeny profilu (hrac odesel behem nacitani, zkusebni profil ve Studiu). Vraci hodnotu
-- k zapsani, nebo nil, kdyz neni co menit (zamek neni nas). Po novem hraci zbyde jen znacka `prazdny`.
function Zamek.pustit(ulozene: any, server: string): (boolean, { [string]: any }?)
	local z = if typeof(ulozene) == "table" then ulozene.zamek else nil
	if typeof(z) ~= "table" or z.s ~= server then
		return false, nil
	end
	ulozene.zamek = nil
	return true, ulozene
end

return Zamek
