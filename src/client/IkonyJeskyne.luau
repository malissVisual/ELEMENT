--!strict
-- Obrazek krystalu z jeskyne (pocitadlo v Controllers/Jeskyne, okno v Controllers/Trenink). Prida se do stejne
-- tabulky jako ostatni vzory, takze ho kresli Obrazky.nastav pod jmenem "Krystal". Tamtez ma okno svou barvu.
local Vzory = require(script.Parent.IkonyVzory)
local Styl = require(script.Parent.Styl)

Vzory.Krystal = [[
......####......
.....#wuuv#.....
.....#wuuv#.....
....#wwuuvv#....
....#wwuuvv#.##.
.##.#wwuuvv##uv#
#wu##wwuuvv#wuv#
#wuv#wwuuvv#wuv#
#wuv#wwuuvv#wuv#
#wuv#wuuuvv#uuv#
#wuv#wuuuvv#uvv#
#uuv#uuuvvv#uvv#
#uuvvuuuvvvvuvv#
.#uvvuuvvvvvvv#.
..############..
................]]
Styl.AKCENT.Krystal = Color3.fromHex("8A5AD6")

return true
