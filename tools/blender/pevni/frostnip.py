"""Frostnip ve stylu bloku: ledovy vladce."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha

MERA = {1: 0.082, 2: 0.086, 3: 0.090, 4: 0.0975}
BARVY = {"telo": 0x2B4FC4, "tmava": 0x1D2F86, "bricho": 0xCFE6FF, "led": 0x52DCFF, "svled": 0xB4F6FF, "bila": 0xFFFFFF, "kost": 0xF4FBFF, "obrys": 0x1E1030, "nos": 0x141236}


def vladce():
    d = {}
    # hriva: rady siroych bilych desek, kazda nizsi pred vyssi
    zub = [(-3.4, 5), (-3.8, -3), (0, -9), (3.8, -3), (3.4, 5)]
    pero = lambda x, y, z, a, m=1.0, b="bila", ry=0: deska([(p * m, q * m) for p, q in zub], 2.6 * m, b, (x, y, z), (-12, ry, a))
    hriva = [pero(0, 57, -31, 0, 1.3)] + oba([pero(7.4, 58, -29, 12, 1.25, ry=-22), pero(12.6, 61, -23, 24, 1.2, ry=-55)]) + [pero(0, 46, -29.4, 0, 1.45, "bricho")] + oba([pero(8.4, 47.4, -27.6, 10, 1.4, "bricho", -18), pero(15.0, 51, -21, 20, 1.35, "bricho", -48)])
    d["Body"] = ((0, 40, 0), [blok((0, 42, -7), (35, 32, 30), "telo", 5, vrch=(.78, .80)), blok((0, 37, 14), (29, 26, 24), "telo", 4.4, vrch=(.8, .84)), blok((0, 32, -20.4), (17, 15, 5), "bricho", 1.4),
                               *oba([hrot((13, 53, -4), (1, .95, .15), 25, 9.4, "led", pas=.5), hrot((15, 46, 3), (1, .42, .35), 23, 8.4, "led", pas=.5), hrot((14, 57, 4), (.55, 1, .5), 17, 7.4, "svled", pas=.5)]),
                               *[hrot((0, 55 - i * 3.0, 5 + i * 8), (0, 1, .5), 14 - 1.8 * i, 7.6 - .7 * i, "led", pas=.45) for i in range(3)]])
    d["Nape"] = ((0, 52, -16), [spoj((0, 50, -14), (0, 68, -25), 23, 20, "telo", konec=.9)] + hriva)
    h = [blok((0, 76, -30), (25, 19, 22), "telo", 3.8, vrch=(.8, .82)), blok((0, 71.4, -43), (19.4, 10.4, 9), "bricho", 2.2, celo=(.86, .84)), blok((0, 77.4, -46.4), (6.4, 3.8, 3.2), "nos", 1.0),
         *oba(hrot((6.8, 68, -44.6), (.14, -1, -.10), 25, 5.4, "kost", 4.6, konec=.16, pas=.2)), *oba(blok((8.0, 83.6, -40.0), (10, 3.4, 5), "tmava", .9, rot=(-6, 14, 19))),
         *[hrot((x, 83.4, -29 + abs(x) * .3), (x * .045, 1, .12), l, 6.0, b, pas=.45) for x, l, b in ((0, 19, "svled"), (7, 14.5, "led"), (-7, 14.5, "led"), (12, 10, "svled"), (-12, 10, "svled"))],
         *oba([deska([(0, -3), (9, -5), (13, 1), (8, 5), (0, 4)], 3, "led", (11.6, 75, -26), (0, -30, 0))])]
    d["Head"] = ((0, 68, -25), h)
    d["Beak"] = ((0, 67, -34), [blok((0, 64.8, -41), (13.4, 4, 9), "bricho", 1.1, svetlost=-.12)])
    d["Smile"] = (None, B.usmev((0, 68.4, -47.4), 10, -1.2, .9, 1.4))
    B.oci(d, (8.4, 78.6, -41.2), 8.4, 6.6, 10, "led", zlost=.6, bok=10, hl=1.6)
    d["Paw_FR"] = ((12.5, 32, -12), noha(12.6, -13, 33, 10, "telo", "tmava", "svled"))
    d["Paw_BR"] = ((11, 30, 18), noha(11.4, 19, 32, 9.4, "telo", "tmava", "svled", zadni=True))
    oc = [(0, 38, 23, 17), (0, 40, 35, 14), (0, 51, 45, 11.4), (0, 65, 48, 9)]
    d["Tail"] = ((0, 38, 24), retez(oc, "telo", vztah=(0, 0, 1)) + [hrot((0, 43 + i * 8.5, 41 + i * 6), (0, .5, 1), 9, 5.6, "led", pas=.45) for i in range(2)]
                 + [hrot((x * .5, 66, 48), (x * .1, 1, .12), l, 9, b, 5.6, pas=.5) for x, l, b in ((0, 25, "svled"), (9, 18, "led"), (-9, 18, "led"))])
    return d


if __name__ == "__main__":
    B.spust("Frostnip", BARVY, {4: vladce}, MERA)
