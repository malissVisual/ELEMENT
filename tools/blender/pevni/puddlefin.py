"""Puddlefin ve stylu bloku: 1 vodni drobek, 2 rozverne stene s obri ocasni ploutvi, 3 stihla selma s limcem, 4 morsky vladce s plachtou a koraly."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha

MERA = {1: 0.0705, 2: 0.086, 3: 0.0808, 4: 0.0965}
BARVY = {"telo": 0x35A8F5, "tmava": 0x1B6FD0, "bricho": 0xE8F7FF, "ploutev": 0x27D6D0, "svetla": 0x9FF3EC, "kost": 0xFFFFFF, "bila": 0xFFFFFF, "obrys": 0x1E1030, "nos": 0x17305E, "tvar": 0xFF8FA8,
         "modra": 0x2A7CF0, "kral": 0x2148CC, "more": 0x2A2A9A, "hlubina": 0x181A5E, "petrol": 0x129FB4, "zlata": 0xFFC52E, "koral": 0xFF5468, "koral2": 0xFF9A86, "svit": 0x5CFFF0}
VEJIR = [(-1.6, 0), (1.6, 0), (4.2, 3.6), (3.2, 5.8), (1.6, 5.2), (0, 7.4), (-1.6, 5.2), (-3.2, 5.8), (-4.2, 3.6)]


def vejir(stred, m, rot, tl=1.2):
    return [deska([(x * m, y * m) for x, y in VEJIR], tl, "ploutev", stred, rot), deska([(x * m * .52, y * m * .62 + .5 * m) for x, y in VEJIR], tl * 1.5, "svetla", stred, rot, zkos=tl * .2, svetlost=.05)]


def baby():
    d = {}
    d["Body"] = ((0, 5, 1), [blok((0, 4.7, 1.2), (8.2, 6.2, 8.4), "telo", 1.3, vrch=(.84, .84)), blok((0, 4.2, -2.9), (5.4, 4.6, 1.6), "bricho", .5, vrch=(.86, 1))])
    h = [blok((0, 11.8, -1.2), (13.0, 9.6, 10.6), "telo", 2.0, vrch=(.86, .86)), blok((0, 9.7, -6.7), (6.6, 3.8, 2.4), "bricho", .8, vrch=(.86, .8)), blok((0, 11.2, -7.9), (2.0, 1.2, 1.2), "nos", .35),
         *oba(blok((4.8, 9.2, -6.3), (1.8, 1.0, .7), "tvar", .2)), *oba(vejir((4.9, 15.0, .2), .92, (0, -14, -36))), *vejir((0, 16.0, .6), .72, (0, 90, 0), 1.3)]
    d["Head"] = ((0, 8.2, .4), h)
    d["Beak"] = ((0, 8, -4), [blok((0, 7.7, -5.8), (4.6, 1.2, 2.8), "bricho", .35, svetlost=-.1)])
    d["Smile"] = (None, B.usmev((0, 8.8, -7.95), 3.4, .6, .34))
    B.oci(d, (3.7, 12.2, -6.35), 4.2, 5.0, 0, "ploutev", bok=8, hl=.7)
    for j, z in (("F", -1.8), ("B", 4.0)):
        d["Paw_%sR" % j] = ((2.8, 3.4, z), noha(2.8, z, 3.4, 2.0, "telo", "tmava", zadni=j == "B"))
    d["Wing_R"] = ((4, 6.4, 1.6), vejir((3.9, 6.0, 1.6), .62, (0, -24, -78), .9))
    d["Tail"] = ((0, 4.4, 5), retez([(0, 4.2, 4.6, 3.6), (0, 4.6, 8, 2.4)], "telo") + vejir((0, 4.8, 8.0), .86, (-62, 180, 0)))
    return d


LALOKY = [(-.14, 0), (.14, 0), (.60, .20), (1.0, .60), (.78, 1.0), (.36, .82), (0, .52), (-.36, .82), (-.78, 1.0), (-1.0, .60), (-.60, .20)]


def rovina(xs, ys):
    """Otoceni desky: mistni x do smeru xs, mistni y co nejbliz k ys."""
    x = B.norm(np.array(xs, float))
    z = B.norm(np.cross(x, np.array(ys, float)))
    return np.column_stack([x, np.cross(z, x), z])


BOK = rovina((0, 0, 1), (0, 1, 0))  # deska v podelne rovine: x dozadu, y nahoru


def paprsky(stred, R, cipy, koren, tl, barva, vnitrni=None, zub=.70, zebra=None):
    """Ostnata ploutev: cipy = [(uhel od mistniho x, delka), ...] rostouci. Vnitrni = mensi svetla vrstva, zebra = barva vyztuh."""
    def bod(u, r):
        return (r * np.cos(np.radians(u)), r * np.sin(np.radians(u)))
    def obrys(m):
        o = [bod(cipy[0][0] - 90, koren)]
        for i, (u, l) in enumerate(cipy):
            if i:
                o.append(bod((cipy[i - 1][0] + u) / 2, min(cipy[i - 1][1], l) * zub * m))
            o.append(bod(u, l * m))
        return o + [bod(cipy[-1][0] + 90, koren)]
    ven = [deska(obrys(1), tl, barva, stred, R=R)]
    if vnitrni:
        ven.append(deska(obrys(.62), tl * 1.5, vnitrni, stred, R=R, svetlost=.05))
    if zebra:
        for u, l in cipy:
            smer = R @ np.array([*bod(u, 1), 0])
            ven.append(spoj(stred, np.array(stred, float) + smer * l * .90, tl * 1.5, tl * 2.1, zebra, konec=.62, presah=0, vztah=R[:, 2], zkos=0))
    return ven


def oci(d, vicko, *a, **k):
    """B.oci s vickem v barve hlavy teto podoby."""
    puv = B.P.uv
    B.P.uv = lambda j, s: puv(vicko if j == "telo" else j, s)
    B.oci(d, *a, **k)
    del B.P.uv


def junior():
    d = {}
    skvrna = lambda x, y, z, m, rot: deska([(-.5 * m, -m), (.5 * m, -m), (m, 0), (.5 * m, m), (-.5 * m, m), (-m, 0)], .9, "ploutev", (x, y, z), rot)
    d["Body"] = ((0, 10.3, 1.6), [spoj((0, 9.6, -4.6), (0, 13.0, 8.6), 11.6, 10.6, "modra", konec=1.0, vztah=(0, 1, 0), zkos=1.9), blok((0, 9.2, -7.4), (8.0, 7.6, 2.0), "bricho", .7, vrch=(.84, 1), rot=(8, 0, 0)),
                                  *oba([skvrna(5.8, 13.4, 4.0, 1.7, (0, 90, 0)), skvrna(5.8, 10.8, 1.2, 1.2, (0, 90, 0)), skvrna(5.8, 14.6, 8.4, 1.2, (0, 90, 0))])])
    h = [blok((0, 19.0, -9.0), (14.4, 10.6, 12.0), "modra", 2.1, vrch=(.86, .86)), blok((0, 16.6, -15.2), (8.0, 4.6, 3.6), "bricho", .9, vrch=(.86, .8), posun_vrchu=(0, .3)), blok((0, 18.5, -16.9), (2.6, 1.5, 1.6), "nos", .45),
         *oba(blok((5.4, 15.8, -14.9), (1.9, 1.1, .8), "tvar", .2)), *oba(vejir((5.4, 21.8, -6.6), 1.16, (0, -18, -58), 1.5)),
         *vejir((0, 23.4, -8.6), .84, (0, 90, 0), 1.6), *vejir((0, 22.6, -4.4), .62, (-24, 90, 0), 1.5),
         blok((0, 22.6, -14.5), (1.5, 2.6, .8), "ploutev", .25, rot=(10, 0, 0)), *oba(blok((2.3, 23.2, -14.4), (1.3, 1.9, .8), "ploutev", .25, rot=(10, 0, -24)))]
    d["Head"] = ((0, 14.8, -6.7), h)
    d["Beak"] = ((0, 15.7, -9.8), [blok((0, 14.0, -14.4), (6.0, 1.6, 4.2), "bricho", .45, svetlost=-.1)])
    d["Smile"] = (None, B.usmev((0, 15.6, -17.1), 5.0, 1.0, .46))
    oci(d, "modra", (4.1, 19.6, -14.9), 4.4, 5.0, -3, "ploutev", zlost=.14, bok=10, hl=.8)
    d["Paw_FR"] = ((3.6, 8, -5.3), noha(4.0, -5.0, 8.0, 3.0, "modra", "tmava"))
    d["Paw_BR"] = ((3.8, 9.4, 7), noha(4.4, 7.4, 10.4, 3.2, "modra", "tmava", zadni=True))
    d["Wing_R"] = ((4, 11.4, -3.4), vejir((4.6, 11.6, -2.6), 1.0, (0, -34, -78), 1.3))
    d["Tail"] = ((0, 12.6, 9.8), retez([(0, 14.0, 10.4, 6.0), (0, 16.6, 15.4, 4.8), (0, 20.8, 17.0, 3.8), (0, 23.6, 16.4, 3.4)], "modra")
                 + [deska([(x * 12.6, y * 11.6) for x, y in LALOKY], 1.8, "petrol", (0, 21.4, 16.6), (-8, 0, 0)), deska([(x * 7.4, y * 6.9 + 1.0) for x, y in LALOKY], 2.8, "svetla", (0, 21.4, 16.6), (-8, 0, 0), svetlost=.05)])
    return d


def adult():
    d = {}
    supina = lambda x, y, z, m, b="petrol": deska([(-m, .7 * m), (-m, -.3 * m), (0, -m), (m, -.3 * m), (m, .7 * m)], .9, b, (x, y, z), (0, 90, 0), zkos=0)
    d["Body"] = ((0, 23.6, .6), [blok((0, 25.0, -5.6), (10.6, 13.0, 14.0), "kral", 2.0, vrch=(.78, .86)), blok((0, 25.4, 5.0), (7.0, 8.0, 14.0), "kral", 1.4), blok((0, 24.8, 12.0), (8.8, 9.8, 9.0), "kral", 1.6, vrch=(.84, .86)),
                                 blok((0, 23.4, -12.6), (6.8, 9.6, 1.8), "bricho", .5, vrch=(.8, 1)),
                                 *oba([supina(x, y, z, m) for x, y, z, m in ((5.0, 26.6, -7.6, 1.7), (5.1, 26.6, -3.8, 1.7), (5.2, 23.2, -5.7, 1.7), (4.2, 26.0, 10.4, 1.5), (4.2, 26.0, 13.6, 1.5), (4.3, 23.0, 12.0, 1.5))]),
                                 *[deska([(-2.2, -.6), (2.6, -.6), (5.4, 5.6 - .6 * i), (1.4, 3.4)], 1.5, "ploutev" if i % 2 else "petrol", (0, 29.0, -1.6 + i * 4.6), R=BOK) for i in range(4)]])
    krk = [(0, 28.0, -9.6, 7.2), (0, 34.4, -15.6, 6.0), (0, 40.6, -19.0, 5.4)]
    limec = []
    for z, y, m, b, vn in ((-13.0, 31.4, 1.0, "petrol", "ploutev"), (-16.2, 33.4, .72, "ploutev", "svetla")):
        limec += oba(paprsky((1.6, y, z), rovina((1, 0, .62 if m == 1 else .40), (0, 1, .30)), [(-62, 12.0 * m), (-34, 14.6 * m), (-6, 15.4 * m), (22, 15.0 * m), (50, 13.0 * m)], 3.0 * m, 1.3 * m, b, vn))
    d["Nape"] = ((0, 29, -12.3), retez(krk, "kral", vztah=(0, 0, 1)) + [blok((0, 30.6, -15.0), (3.8, 5.6, 1.8), "bricho", .4, rot=(-40, 0, 0)), blok((0, 36.8, -20.0), (3.4, 5.6, 1.6), "bricho", .4, rot=(-22, 0, 0))] + limec)
    h = [blok((0, 42.0, -22.6), (10.6, 8.6, 10.6), "kral", 1.7, vrch=(.80, .84)), blok((0, 40.0, -30.0), (6.6, 4.2, 6.6), "bricho", .9, celo=(.80, .82), vrch=(.82, .92)), blok((0, 42.1, -29.6), (4.8, 1.8, 6.6), "kral", .5, celo=(.8, 1)), blok((0, 41.8, -32.5), (2.4, 1.7, 2.0), "nos", .4),
         *oba(blok((3.5, 44.7, -27.0), (4.0, 1.5, 3.6), "hlubina", .4, rot=(-6, 14, 18))),
         *oba(paprsky((4.0, 44.6, -19.4), rovina((1, .2, .7), (0, 1, .2)), [(-4, 8.4), (26, 11.4), (56, 10.0)], 1.7, 1.1, "petrol", "ploutev")),
         *paprsky((0, 45.0, -21.6), BOK, [(24, 8.6), (50, 10.4), (78, 9.4)], 2.2, 1.3, "petrol", "ploutev"),
         blok((0, 45.4, -26.6), (1.3, .9, 2.4), "ploutev", .2, rot=(-14, 0, 0))]
    d["Head"] = ((0, 35.5, -21), h)
    d["Beak"] = ((0, 36.3, -25.7), [blok((0, 37.3, -28.6), (5.2, 1.5, 7.2), "bricho", .4, celo=(.8, .9), svetlost=-.1)])
    d["Smile"] = (None, B.usmev((0, 38.9, -33.2), 3.8, .45, .42, .7))
    oci(d, "kral", (4.0, 42.6, -27.2), 3.8, 3.1, 9, "zlata", zlost=.58, bok=26, hl=.8)
    d["Paw_FR"] = ((4, 21, -8.5), noha(4.6, -7.6, 21, 3.5, "kral", "more") + [deska([(0, -2.4), (3.2, 0), (5.4, 3.8), (0, 2.6)], 1.1, "ploutev", (4.6, 12.0, -5.4), R=BOK)])
    d["Paw_BR"] = ((4.2, 21.4, 11.6), noha(4.6, 12.4, 22, 3.6, "kral", "more", zadni=True, stehno=1.5) + [deska([(0, -2.4), (3.2, 0), (5.4, 3.8), (0, 2.6)], 1.1, "ploutev", (4.6, 12.0, 12.6), R=BOK)])
    d["Wing_R"] = ((4, 26, -5.4), paprsky((3.6, 28.0, -2.6), rovina((1, .10, .85), (0, 1, .25)), [(-34, 11.0), (-12, 15.4), (10, 18.4), (30, 15.6)], 2.2, 1.2, "petrol", "ploutev"))
    d["Tail"] = ((0, 24.4, 15.8), retez([(0, 25.0, 15.0, 6.4), (0, 22.6, 23.0, 5.2), (0, 18.0, 31.0, 4.4), (0, 14.4, 39.6, 3.7), (0, 14.6, 48.0, 3.1), (0, 18.6, 54.4, 2.6)], "kral")
                 + paprsky((0, 18.0, 53.6), BOK, [(-52, 11.0), (-22, 9.4), (12, 8.6), (44, 13.0), (72, 18.4)], 2.0, 1.4, "petrol", "ploutev") + [deska([(-1.8, -.6), (2.2, -.6), (4.6, 4.4), (1.0, 2.8)], 1.3, "ploutev", (0, y, z), R=BOK) for y, z in ((25.6, 21.0), (21.6, 28.6), (17.6, 36.6))])
    return d


def vetev(koren, body, s, barva, konec):
    """Koralova vetev: clanky a svetla spicka."""
    k = [np.array(koren, float)] + [np.array(b, float) for b in body]
    ven = [spoj(a, b, s * (1 - .16 * i), s * (1 - .16 * i), barva, konec=.84, presah=.2) for i, (a, b) in enumerate(zip(k[:-2], k[1:-1]))]
    l = float(np.linalg.norm(k[-1] - k[-2]))
    return ven + [hrot(k[-2], k[-1] - k[-2], l, s * .92, konec, pas=.3, konec=.3)]


def vladce():
    d = {}
    sv = lambda stred, rozmer, barva, zkos, rot: blok(stred, rozmer, barva, 0, rot, svetlost=.3)
    platy = [blok((0, 28.6 + i * 6.2, -20.6 - i * 1.2), (17 + i * 1.6, 6.8, 5.0), "bricho", 1.1, rot=(-6, 0, 0), svetlost=.03 * (i % 2)) for i in range(4)]
    d["Body"] = ((0, 37, 1), [blok((0, 40, -8), (30, 31, 28), "more", 4.6, vrch=(.80, .82)), blok((0, 37.5, 9), (23, 22, 22), "more", 3.8), blok((0, 36.6, 19.6), (25, 23, 15), "more", 3.8, vrch=(.84, .84)), *platy,
                              *paprsky((0, 47.0, 2.0), BOK, [(18, 30), (36, 40), (54, 49), (70, 55), (86, 53)], 9.0, 2.6, "petrol", "ploutev", zub=.80, zebra="hlubina"),
                              *oba([*[deska([(-7.4, 5), (-7.8, -3), (0, -9), (7.8, -3), (7.4, 5)], 3.4, b, (x, y, z), (0, 90, -12)) for x, y, z, b in ((14.0, 40.0, -7.0, "hlubina"), (15.0, 47.6, -7.0, "tmava"))], deska([(-6, 4), (-6.4, -2.4), (0, -7.4), (6.4, -2.4), (6, 4)], 3.0, "hlubina", (12.6, 41, 20), (0, 90, -6))])])
    d["Glow"] = ((0, 37, 1), oba([sv((x, y, z), (1.2, s, s), "svit", .3, rot=(45, 0, 0)) for x, y, z, s in ((11.7, 41.0, 6.4, 3.4), (11.7, 37.0, 9.6, 2.8), (11.7, 41.6, 11.6, 2.4))]))
    limec = []
    for z, y, m, b, vn in ((-20.0, 53.0, 1.0, "petrol", "ploutev"), (-26.6, 55.0, .70, "ploutev", "svetla")):
        limec += oba(paprsky((5.0, y, z), rovina((1, 0, .55), (0, 1, .30)), [(-66, 24 * m), (-38, 29 * m), (-10, 31 * m), (18, 30 * m), (46, 25 * m)], 7.0 * m, 2.6 * m, b, vn))
    d["Nape"] = ((0, 49, -18.5), [spoj((0, 46, -14), (0, 60, -36), 20, 18, "more", konec=.9), blok((0, 48.6, -30.6), (12, 11, 4), "bricho", 1.0, rot=(-40, 0, 0))] + limec)
    h = [blok((0, 63, -42), (25, 18, 21), "more", 3.7, vrch=(.80, .82)), blok((0, 59.0, -56), (17.6, 9.4, 14), "more", 2.3, celo=(.82, .80), vrch=(.82, .9)), blok((0, 55.4, -55.8), (17.0, 4.4, 14.4), "bricho", 1.1, celo=(.84, 1)), blok((0, 62.0, -61.2), (5.6, 3.8, 4.2), "nos", .9),
         *oba(hrot((6.6, 55.0, -59.6), (0, -1, 0), 8.0, 3.2, "kost", konec=.2)), *oba(blok((7.8, 69.0, -51.0), (9.0, 3.6, 8.6), "hlubina", .9, rot=(-4, 12, 19))),
         # koralova koruna: celenka, dva parohy, prostredni trn a bocni vetve
         blok((0, 72.4, -43.6), (17.0, 3.6, 12.0), "koral", .9, rot=(6, 0, 0)), hrot((0, 73, -46), (0, 1, .08), 13, 5.0, "koral2", pas=.4),
         *oba([*vetev((6.6, 72, -42), [(9.4, 80, -40.6), (8.4, 87.4, -39), (10.6, 95.0, -38)], 4.6, "koral", "koral2"), *vetev((9.2, 79.6, -40.6), [(14.2, 83.2, -39.6), (16.0, 90.0, -39)], 3.6, "koral", "koral2"), hrot((8.8, 85.0, -39.4), (-.7, 1, -.1), 7.4, 3.2, "koral2", pas=.3, konec=.3)]),
         *oba(vetev((10.4, 66, -38), [(16.6, 69.4, -35), (21.6, 75.6, -33)], 4.0, "koral", "koral2"))]
    d["Head"] = ((0, 54.3, -35.3), h)
    d["Head_Glow"] = ((0, 54.3, -35.3), [deska([(-2.4, 0), (0, -3.4), (2.4, 0), (0, 3.4)], 1.8, "svit", (0, 70.6, -52.0), (34, 0, 0), svetlost=.3)])
    d["Beak"] = ((0, 54.8, -44.5), [blok((0, 51.6, -53.6), (14.4, 3.8, 16), "bricho", 1.0, celo=(.84, .9), svetlost=-.12)])
    d["Smile"] = (None, B.usmev((0, 55.4, -63.0), 11.4, -1.1, .9, 1.4))
    oci(d, "more", (8.3, 64.0, -52.4), 8.4, 6.6, 10, "svit", zlost=.62, bok=16, hl=1.7)
    for j, x, z in (("F", 12, -13), ("B", 11, 19)):
        d["Paw_%sR" % j] = ((x - 1, 29, z), noha(x, z, 31, 9.0, "more", "hlubina", zadni=j == "B", sirka=.94) + paprsky((x, 17, z + 3), BOK, [(-24, 9.0), (6, 13.0), (36, 14.4)], 2.8, 2.2, "petrol", "ploutev"))
        d["Paw_%sR_Glow" % j] = ((x - 1, 29, z), [sv((x + a, y, z), (1.2, s, s), "svit", .25, rot=(45, 0, 0)) for a, y, s in ((6.5, 24.8, 3.4), (6.1, 20.2, 2.8), (4.5, 12.6, 2.4))])
    d["Wing_R"] = ((10, 41, -7), paprsky((11, 44, 1.0), rovina((1, .06, .60), (0, 1, .35)), [(-30, 26), (-12, 36), (6, 42), (24, 34)], 6.0, 2.4, "petrol", "ploutev", zebra="hlubina"))
    oc = [(0, 37, 23, 17), (0, 32.6, 36, 14), (0, 36, 49, 11.6), (0, 48, 57, 9.6), (0, 61, 59, 8.2), (0, 68, 58, 7.4)]
    d["Tail"] = ((0, 36, 26), retez(oc, "more", vztah=(0, 0, 1)) + paprsky((0, 64, 58.4), rovina((1, 0, 0), (0, 1, .1)), [(6, 30), (28, 35), (52, 32), (90, 25), (128, 32), (152, 35), (174, 30)], 6.0, 2.8, "petrol", "ploutev", zub=.78, zebra="hlubina"))
    d["Tail_Glow"] = ((0, 36, 26), oba([sv((x, y, z), (1.2, s, s), "svit", .3, rot=(45, 0, 0)) for x, y, z, s in ((7.3, 34.4, 33.0, 3.4), (6.3, 34.4, 42.6, 3.0), (5.0, 42.0, 53.4, 2.6))]))
    return d


if __name__ == "__main__":
    B.spust("Puddlefin", BARVY, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA)
