"""Frostnip ve stylu bloku: 1 bile tulenatko na brise, 2 vzprimeny lachtan, 3 hrbaty mroz s klami, 4 ledovy vladce."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha

MERA = {1: 0.082, 2: 0.086, 3: 0.090, 4: 0.0975}
BARVY = {"telo": 0x2B4FC4, "tmava": 0x1D2F86, "bricho": 0xCFE6FF, "led": 0x52DCFF, "svled": 0xB4F6FF, "bila": 0xFFFFFF, "kost": 0xF4FBFF, "obrys": 0x1E1030, "nos": 0x141236,
         "snih": 0xEAF5FF, "obloha": 0x46B2FA, "ocel": 0x1F74D2, "krem": 0xFFE8BE, "tvar": 0xFF8FA8, "hlubina": 0x173A8C}


# lezici ploutev s tremi prsty: x podel, y napric
PLOUTEV = [(-.05, -.24), (.50, -.38), (.92, -.50), (.85, -.20), (1.05, 0), (.85, .20), (.92, .50), (.50, .38), (-.05, .24)]
# ocasni ploutev: dva laloky, x do stran, y ven
LALOKY = [(-.16, 0), (.16, 0), (.60, .22), (1.0, .66), (.74, 1.0), (.36, .84), (0, .56), (-.36, .84), (-.74, 1.0), (-1.0, .66), (-.60, .22)]


def rovina(xs, ys):
    """Otoceni desky: mistni x do smeru xs, mistni y co nejbliz k ys."""
    x = B.norm(np.array(xs, float))
    z = B.norm(np.cross(x, np.array(ys, float)))
    return np.column_stack([x, np.cross(z, x), z])


def ploutev(koren, smer, delka, sirka, tl, barva):
    """Naplocho polozena ploutev, sirka jde do strany, licem nahoru."""
    R = rovina(smer, np.cross((0, 1, 0), smer))
    return deska([(x * delka, y * sirka) for x, y in PLOUTEV], tl, barva, koren, R=R)


def laloky(stred, m, vyska, tl, barva, vnitrni, ys=(0, 1, 0)):
    R = rovina((1, 0, 0), ys)
    return [deska([(x * m, y * vyska) for x, y in LALOKY], tl, barva, stred, R=R), deska([(x * m * .56, y * vyska * .58 + vyska * .08) for x, y in LALOKY], tl * 1.4, vnitrni, stred, R=R, svetlost=.05)]


def oci(d, vicko, *a, **k):
    """B.oci s vickem v barve hlavy teto podoby."""
    puv = B.P.uv
    B.P.uv = lambda j, s: puv(vicko if j == "telo" else j, s)
    B.oci(d, *a, **k)
    del B.P.uv


def baby():
    d = {}
    d["Body"] = ((0, 5.2, 3.2), [blok((0, 4.4, 5.0), (12.0, 8.8, 11.0), "snih", 1.8, vrch=(.82, .84)), blok((0, 3.4, 11.0), (8.0, 6.0, 5.0), "snih", 1.2, vrch=(.8, .8)),
                                 *[blok((x, y, z), (2.4, .8, 2.0), "svled", .25, rot=(-8, a, 0)) for x, y, z, a in ((-2.2, 8.9, 5.6, 20), (1.9, 8.7, 8.2, -14))]])
    h = [blok((0, 8.6, -3.4), (14.4, 11.4, 11.4), "snih", 2.1, vrch=(.86, .86)), blok((0, 5.9, -9.4), (7.4, 4.2, 2.8), "krem", .9, vrch=(.84, .8), posun_vrchu=(0, .2)), blok((0, 7.9, -10.6), (2.4, 1.4, 1.4), "nos", .4),
         *oba(blok((5.5, 5.4, -8.8), (2.0, 1.1, .7), "tvar", .2)),
         hrot((0, 14.0, -3.0), (0, 1, .06), 5.2, 3.6, "led", pas=.42, konec=.2, zkos=.24), *oba(hrot((2.3, 13.8, -2.6), (.55, 1, .1), 2.9, 2.2, "svled", pas=.42, konec=.24))]
    d["Head"] = ((0, 5.1, -1.2), h)
    d["Beak"] = ((0, 5.8, -3.8), [blok((0, 3.5, -8.6), (5.0, 1.3, 3.0), "krem", .4, svetlost=-.1)])
    d["Smile"] = (None, B.usmev((0, 4.9, -10.75), 3.8, .7, .38))
    oci(d, "snih", (4.1, 9.4, -9.0), 4.6, 5.6, 0, "led", bok=8, hl=.75)
    d["Paw_FR"] = ((5.4, 3.0, -1.3), [ploutev((4.6, 2.5, -.4), (1, -.13, -.50), 8.0, 6.0, 1.7, "svled")])
    d["Tail"] = ((0, 3.4, 11), [spoj((0, 3.4, 12.4), (0, 4.8, 15.6), 4.6, 3.6, "snih", konec=.8), *laloky((0, 4.6, 15.0), 5.6, 6.0, 1.5, "svled", "led", (0, .75, 1))])
    return d


def junior():
    d = {}
    d["Body"] = ((0, 9, 2), [blok((0, 5.6, 6.4), (13.6, 10.8, 13.4), "obloha", 2.0, vrch=(.78, .78), posun_vrchu=(0, -1.4)), spoj((0, 6.0, 2.6), (0, 18.0, -2.8), 11.6, 10.4, "obloha", konec=.86),
                             spoj((0, 2.7, -1.5), (0, 15.6, -7.3), 8.6, 2.2, "bila", konec=.80, presah=.1),
                             *[hrot((0, 15.6 - i * 3.6, 2.6 + i * 3.2), (0, .8, 1), 5.2 - .5 * i, 3.4, "svled" if i % 2 else "led", 2.6, pas=.45) for i in range(3)]])
    h = [blok((0, 22.0, -5.0), (13.6, 10.4, 11.6), "obloha", 2.0, vrch=(.84, .86)), blok((0, 19.6, -11.6), (8.8, 4.6, 4.0), "bila", 1.0, vrch=(.84, .8), posun_vrchu=(0, .3)), blok((0, 21.7, -13.1), (2.8, 1.8, 1.8), "nos", .5),
         *oba(hrot((2.5, 18.0, -12.4), (0, -1, 0), 3.6, 1.6, "krem", konec=.3)), *oba(blok((5.0, 18.8, -10.9), (1.9, 1.1, .8), "tvar", .2)),
         *[hrot((x, 26.2, -5 + abs(x) * .2), (x * .10, 1, .12), l, 3.8, b, pas=.45) for x, l, b in ((0, 7.8, "svled"), (3.9, 5.6, "led"), (-3.9, 5.6, "led"))],
         *oba(deska([(0, -1.6), (3.4, -2.6), (5.6, -.6), (4.0, 1.4), (0, 1.8)], 1.6, "ocel", (6.0, 21.6, -2.6), (0, -30, 0)))]
    d["Head"] = ((0, 18.3, -3.8), h)
    d["Beak"] = ((0, 19.4, -6.6), [blok((0, 16.8, -10.6), (6.4, 1.6, 4.4), "bila", .45, svetlost=-.14)])
    d["Smile"] = (None, B.usmev((0, 18.7, -13.7), 5.4, 1.0, .5))
    oci(d, "obloha", (4.0, 23.2, -10.7), 4.3, 4.9, -3, "led", zlost=.14, bok=10, hl=.8)
    d["Paw_FR"] = ((4.7, 11, -3), [spoj((5.0, 12.4, -2.4), (8.8, 2.6, -5.0), 5.0, 5.6, "obloha", konec=.80), ploutev((8.2, 1.3, -3.4), (.50, 0, -1), 10.0, 8.4, 2.3, "ocel")])
    d["Paw_BR"] = ((3.6, 3.4, 8.6), [ploutev((5.0, 1.3, 8.4), (1, 0, -.40), 9.0, 7.2, 2.2, "ocel")])
    d["Tail"] = ((0, 5, 11.4), retez([(0, 4.6, 11.2, 7.0), (0, 6.0, 16.6, 5.4), (0, 11.2, 19.6, 4.2), (0, 15.4, 19.8, 3.4)], "obloha") + laloky((0, 14.2, 19.8), 8.2, 9.0, 2.2, "ocel", "led", (0, 1, .1)))
    return d


def adult():
    d = {}
    hrana = [(0, 39.4, -4.0, 13.0, 7.0, "svled"), (0, 38.0, 3.6, 12.0, 6.4, "led"), (0, 33.4, 11.0, 10.0, 5.6, "svled"), (0, 30.4, 17.6, 7.6, 4.6, "led")]
    d["Body"] = ((0, 23, 2), [blok((0, 28.0, -3.0), (25.0, 26.0, 24.0), "ocel", 4.4, vrch=(.70, .72), posun_vrchu=(0, 1)), blok((0, 23.0, 13.6), (20.0, 19.0, 19.0), "ocel", 3.6, vrch=(.76, .84)), blok((0, 17.4, 2.0), (17.0, 7.0, 32.0), "krem", 1.8),
                              *[hrot((x, y, z), (0, 1, .32), l, s, b, pas=.45) for x, y, z, l, s, b in hrana], *oba([hrot((5.0, 37.8, -.6), (.62, 1, .2), 9.0, 5.0, "led", pas=.45), hrot((4.8, 34.0, 7.4), (.7, 1, .4), 7.4, 4.4, "svled", pas=.45)]),
                              *oba(deska([(-7, -6), (5, -7), (8, 0), (4, 7), (-5, 6)], 3.0, "hlubina", (11.6, 29.0, 1.6), (0, 90, -9)))])
    # hriva: vejir ledovych per kolem krku, vzadu delsi bila, vpredu kratsi modrava
    pero = [(-2.6, 0), (2.6, 0), (3.5, 5.6), (0, 10.4), (-3.5, 5.6)]
    hriva = []
    for z, r, m, b, uhly, po in ((-12.6, 6.6, 1.0, "bila", range(-120, 121, 30), .55), (-16.0, 6.2, .84, "bricho", range(-105, 106, 30), .28)):
        for a in uhly:
            u = np.array([np.sin(np.radians(a)), np.cos(np.radians(a)), 0])
            hriva.append(deska([(x * m, y * m) for x, y in pero], 2.0 * m, b, np.array([0, 27.4, z]) + u * r, R=B.osa(u + np.array([0, 0, po]))))
    h = [blok((0, 27.4, -21.4), (18.6, 15.4, 16.0), "ocel", 2.9, vrch=(.80, .84)), blok((0, 23.6, -30.8), (15.4, 9.0, 6.4), "krem", 1.7, vrch=(.86, .86), celo=(.90, .88)), blok((0, 28.6, -32.0), (5.0, 2.9, 2.6), "nos", .8),
         *oba(hrot((4.8, 20.8, -31.6), (.12, -1, -.08), 17.0, 4.2, "kost", 3.8, konec=.16, pas=.2)), *oba(blok((5.6, 33.2, -28.0), (8.0, 2.8, 4.0), "hlubina", .7, rot=(-6, 14, 18))),
         *oba([blok((x, y, -34.0), (.8, .8, .5), "nos", .1) for x, y in ((2.7, 25.8), (4.3, 25.1), (3.3, 23.9))])]
    d["Head"] = ((0, 26, -17.5), [*h, *hriva])
    d["Beak"] = ((0, 25.9, -23), [blok((0, 18.4, -29.0), (9.6, 3.0, 7.0), "krem", .8, svetlost=-.14)])
    d["Smile"] = (None, B.usmev((0, 21.6, -34.0), 7.0, -.9, .7, .9))
    oci(d, "ocel", (6.0, 29.4, -29.2), 5.8, 4.7, 10, "led", zlost=.55, bok=12, hl=1.2)
    d["Paw_FR"] = ((9.4, 20, -8), noha(9.6, -8.4, 21, 7.0, "ocel", "hlubina", sirka=1.05))
    d["Paw_BR"] = ((8, 18, 14.4), noha(8.4, 14.6, 19, 6.4, "ocel", "hlubina", zadni=True, sirka=1.05))
    d["Tail"] = ((0, 20.5, 21.5), retez([(0, 23.0, 21.0, 11.0), (0, 21.6, 28.0, 8.4), (0, 22.6, 34.0, 6.0)], "ocel") + laloky((0, 22.4, 32.6), 7.4, 9.0, 2.4, "hlubina", "led", (0, .5, 1)))
    return d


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
    B.spust("Frostnip", BARVY, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA)
