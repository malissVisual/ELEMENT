"""Mossback ve stylu bloku: 1 zelvicka s klickem, 2 ker na zadech, 3 stihly chodec se stromem, 4 prastary obr s horou, lesem a krystaly.
  blender -b --factory-startup -P tools/blender/pevni/mossback.py -- [bez-exportu] [faze=1,4] [snimky=detail]"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha

MERA = {1: 0.0800, 2: 0.0890, 3: 0.0800, 4: 0.1040}
BARVY = {"telo": 0x6CC63A, "tmava": 0x3E8F2C, "bricho": 0xFFE6A0, "krunyr": 0xA5632E, "lem": 0xE8A548, "stitek": 0xC9803C, "list": 0x2F9E3C, "svlist": 0xA8E83E, "kvet": 0xFF6FA8, "zluta": 0xFFE04A, "kost": 0xFFF1D0, "bila": 0xFFFFFF, "obrys": 0x1E1030, "tvar": 0xFF8F7A,
         "svzel": 0x96DC3C, "svtlapa": 0x62B636, "bkrunyr": 0xC96F28, "bstitek": 0xF59A3C, "blem": 0xFFC454, "roh": 0xF5BE55, "les": 0x2B9462, "tles": 0x1C6A4C, "hneda": 0x86482A, "kura": 0x7A4A2C,
         "temna": 0x1D5C58, "ttemna": 0x123F44, "skala": 0x7C8BA0, "tskala": 0x4C586E, "svskala": 0xB4C2D0, "mkrunyr": 0x4A3230, "mstitek": 0x7A543C, "smrk": 0x1F8A5C, "zare": 0xC8FF3C, "mech": 0x86D136}


def osmiuhelnik(a, b, r=.32):
    return [(-a * (1 - r), -b), (a * (1 - r), -b), (a, -b * (1 - r)), (a, b * (1 - r)), (a * (1 - r), b), (-a * (1 - r), b), (-a, b * (1 - r)), (-a, -b * (1 - r))]


def hranol(stred, obrys, h, barva, vrch=.7, zkos=None, rot=(0, 0, 0), posun=(0, 0), stitky=None, m=.76, tl=1.0, svetlost=0.0):
    """Kolmy hranol nad pudorysem (x, z), nahore zuzeny. stitky = barva desek na bocich (krunyr zelvy). stred = stred podstavy."""
    n = len(obrys)
    dole = [np.array([x, 0, z], float) for x, z in obrys]
    nahore = [np.array([x * vrch + posun[0], h, z * vrch + posun[1]], float) for x, z in obrys]
    F = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    R = B.otoceni(*rot)
    hrana = min(np.linalg.norm(nahore[i] - nahore[i - 1]) for i in range(n))  # vetsi zkoseni by kratke hrany prevratilo
    ven = [B._kus(dole + nahore, F, min(h * .14 if zkos is None else zkos, hrana * .36), barva, R, stred, svetlost)]
    if stitky:
        for i in range(n):
            q = np.array([dole[i], dole[(i + 1) % n], nahore[(i + 1) % n], nahore[i]])
            c = q.mean(0)
            nn = np.cross(q[1] - q[0], q[3] - q[0]); nn /= np.linalg.norm(nn)
            if nn @ (c - np.array([0, h / 2, 0])) < 0:
                nn = -nn
            q = c + (q - c) * m
            ven.append(B._kus([*(q - nn * tl * .5), *(q + nn * tl)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], tl * .4, stitky, R, stred, svetlost))
    return ven


def vicka(d, barva):
    """Vicko ma barvu tela dane podoby (stavebnice zna jen "telo")."""
    for j in ("Lid_R", "Lid_L"):
        d[j][1][0].uv[:, 0] = (B.P.jmena.index(barva) + .5) / B.P.n


LIST = [(0, 0), (1.9, 1.5), (2.3, 3.6), (0, 6.6), (-2.3, 3.6), (-1.9, 1.5)]
BOK = np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], float)  # deska v rezu z boku: mistni x = dopredu


def list_(stred, m, rot, barva="svlist", tl=1.0, zilka="list"):
    return [deska([(x * m, y * m) for x, y in LIST], tl, barva, stred, rot)] + ([deska([(-.28 * m, .4 * m), (.28 * m, .4 * m), (.28 * m, 4.4 * m), (-.28 * m, 4.4 * m)], tl * 1.35, zilka, stred, rot, zkos=.05)] if zilka else [])


def baby():
    d = {}
    o = osmiuhelnik
    st = [spoj((0, 13.0, 4.4), (.3, 15.2, 4.2), 1.2, 1.2, "tmava", konec=.8), *list_((.3, 14.8, 4.2), .86, (-14, 14, -58), "svlist", .9), *list_((.1, 14.8, 4.2), .80, (-14, -14, 52), "list", .9, "svlist")]
    d["Body"] = ((0, 4.8, 1.2), [blok((0, 4.3, 2.8), (9.6, 5.2, 13.6), "svzel", 1.2), *hranol((0, 5.4, 5.0), o(7.4, 7.6), 2.0, "blem", .97, .6), *hranol((0, 7.2, 5.0), o(6.7, 6.9), 4.6, "bkrunyr", .64, .5, stitky="bstitek", m=.80, tl=.7),
                                  *hranol((0, 11.5, 5.0), o(3.7, 3.8), 1.2, "bstitek", .74, .35), *st])
    d["Head"] = ((0, 6.7, -2.6), [blok((0, 8.6, -5.4), (13.0, 9.4, 10.2), "svzel", 2.0, vrch=(.84, .84)), blok((0, 6.4, -10.7), (8.0, 4.0, 2.6), "bricho", .8, vrch=(.86, .8)), *oba(blok((.95, 7.7, -11.75), (.55, .5, .4), "tmava", .1)),
                                   *oba(blok((5.0, 5.9, -10.4), (1.8, 1.0, .7), "tvar", .2)), blok((0, 13.1, -5.6), (3.4, .9, 3.0), "svtlapa", .3), *oba(blok((3.5, 12.9, -3.4), (2.0, .9, 2.2), "svtlapa", .3))])
    d["Beak"] = ((0, 6.5, -6.1), [blok((0, 4.5, -9.8), (6.0, 1.4, 3.2), "bricho", .4, svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 5.75, -11.95), 4.2, .8, .38))
    B.oci(d, (3.9, 9.4, -10.35), 4.3, 5.2, 0, "lem", bok=9, hl=.7)
    vicka(d, "svzel")
    for j, z in (("F", -1.4), ("B", 8.4)):
        d["Paw_%sR" % j] = ((4.4, 3.4, z), noha(4.9, z, 3.4, 2.2, "svzel", "svtlapa", zadni=j == "B"))
    d["Tail"] = ((0, 3.8, 9.6), retez([(0, 4.0, 9.0, 3.2), (0, 3.6, 12.2, 2.2), (0, 4.6, 14.2, 1.3)], "svzel"))
    return d



def junior():
    d = {}
    osm = lambda a, b, r=.34: [(a * (1 - r), -b), (a, -b * (1 - r)), (a, b * (1 - r)), (a * (1 - r), b), (-a * (1 - r), b), (-a, b * (1 - r)), (-a, -b * (1 - r)), (-a * (1 - r), -b)]
    sk = (62, 0, 0)  # krunyr sikmo na zadech
    st = [blok((0, 14.8, 5.2), (6.4, 6.0, 5.6), "stitek", 1.1, rot=(-26, 0, 0), vrch=(.74, .74))]
    d["Body"] = ((0, 8, 1), [blok((0, 8.2, 1.4), (11.6, 8.6, 14.4), "telo", 1.7), blok((0, 7.6, -5.8), (8.0, 7.0, 2.2), "bricho", .6, vrch=(.84, 1)),
                              blok((0, 10.4, 3.2), (16.4, 3.2, 17.4), "lem", 1.0, rot=(-14, 0, 0)), blok((0, 14.0, 3.6), (14.4, 7.4, 15.2), "krunyr", 2.0, rot=(-14, 0, 0), vrch=(.62, .62)),
                              blok((0, 17.6, 3.0), (6.4, 1.6, 6.8), "stitek", .5, rot=(-14, 0, 0)), *oba(blok((5.4, 14.6, 3.8), (1.6, 4.6, 6.4), "stitek", .5, rot=(-14, 0, 33))),
                              blok((0, 21.0, 4.4), (8.0, 5.6, 7.6), "list", 1.6, vrch=(.7, .7)), *oba(blok((3.9, 19.6, 5.2), (4.4, 4.2, 5.4), "tmava", 1.1, vrch=(.7, .7))),
                              *[deska([(-1.0, -1), (1.0, -1), (1.3, 1), (0, 2), (-1.3, 1)], 1.0, "kvet", (0 + 2.0 * m, 21.6 + 2.0 * n, .4), (0, 0, a)) for a, m, n in ((0, 0, .55), (72, -.52, .17), (144, -.32, -.45), (216, .32, -.45), (288, .52, .17))], blok((0, 21.6, -.1), (1.5, 1.5, 1.4), "zluta", .3)])
    h = [spoj((0, 9.6, -5), (0, 17.6, -9), 6.2, 6.0, "telo"), blok((0, 21.4, -9.6), (11.8, 9.0, 10.2), "telo", 1.8, vrch=(.84, .84)), blok((0, 19.2, -15.0), (8.2, 4.6, 3.0), "telo", .9, vrch=(.86, .8)), blok((0, 12.6, -9.6), (4.2, 6.6, 1.6), "bricho", .4, rot=(26, 0, 0)),
         *oba(blok((1.4, 20.5, -16.4), (.8, .6, .5), "tmava", .1)), *oba(blok((4.9, 18.9, -14.4), (1.6, 1.0, .8), "tvar", .2)),
         deska([(-.5, 0), (.5, 0), (.6, 3), (-.6, 3)], .9, "tmava", (0, 25.4, -9.6), (0, 0, 0), .15), deska([(0, 0), (3.2, .4), (4.8, 2.8), (2.4, 3.4), (.2, 2.0)], 1.0, "svlist", (0, 27.6, -9.6), (0, 0, 10)), deska([(0, 0), (-.2, 2.0), (-2.4, 3.4), (-4.8, 2.8), (-3.2, .4)], 1.0, "list", (0, 27.6, -9.6), (0, 0, -6))]
    d["Head"] = ((0, 16, -8.6), h)
    d["Beak"] = ((0, 17.4, -11), [blok((0, 16.6, -13.8), (7.0, 1.7, 4.6), "bricho", .45, svetlost=-.06)])
    d["Smile"] = (None, B.usmev((0, 18.2, -16.6), 4.8, .8, .42))
    B.oci(d, (3.9, 22.4, -14.5), 3.8, 4.6, 0, "lem", zlost=.0, bok=10, hl=.75)
    d["Paw_FR"] = ((5.4, 7.4, -3.6), noha(5.8, -4.0, 7.4, 3.0, "telo", "tmava"))
    d["Paw_BR"] = ((5.4, 6.4, 6.4), noha(5.8, 7.0, 6.4, 3.2, "telo", "tmava", zadni=True))
    d["Tail"] = ((0, 7, 8.6), retez([(0, 7.0, 8.0, 4.0), (0, 5.6, 12.4, 2.8), (0, 6.2, 15.4, 1.6)], "telo"))
    return d


def houba(x, y, z, m, rot=(0, 0, 0)):
    from mazlici import otoceni, v
    n = otoceni(*rot) @ v(0, 1, 0)
    p = np.array([x, y, z], float)
    return [spoj(p, p + n * 2.2 * m, 1.1 * m, 1.1 * m, "kost"), *hranol(p + n * 2.0 * m, osmiuhelnik(1.9 * m, 1.9 * m), 1.5 * m, "kvet", .55, .25 * m, rot)]


def zobak(z, y, s, dl, v, barva, tl, spicka=.34):
    """Zahnuty zobak v rezu, dopredu se zuzuje: z, y = koren nahore, s = celkova delka, dl = delka haku, v = vyska korene, tl = sirka."""
    obrys = [(0, -v), (s * .58, -v), (s * .80, -v - dl), (s * .98, -v - dl * .55), (s, -v * .52), (s * .84, 0), (s * .45, v * .20), (0, v * .12)]
    n = len(obrys)
    w = lambda x: tl / 2 * (1 - (1 - spicka) * x / s)
    V = [(-w(a), y + b, z - a) for a, b in obrys] + [(w(a), y + b, z - a) for a, b in obrys]
    F = [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return B._kus(V, F, tl * .07, barva, None, (0, 0, 0), 0)


def adult():
    d = {}
    o = osmiuhelnik
    kor = [*hranol((.4, 41.0, 6.4), o(10.4, 9.8), 6.0, "list", .92, 1.3), *hranol((-.2, 46.0, 6.8), o(8.4, 8.0), 5.4, "mech", .84, 1.2), *hranol((-.6, 50.6, 6.6), o(5.4, 5.2), 4.6, "svlist", .66, 1.0),
           *hranol((7.6, 42.6, 2.4), o(4.0, 4.0), 5.0, "mech", .74, .9), *hranol((-7.8, 43.4, 9.4), o(4.2, 4.2), 5.0, "svlist", .74, .9), *hranol((-5.2, 40.2, -.6), o(4.0, 4.0), 5.0, "svlist", .74, .9)]
    strom = [spoj((.4, 30.6, 6), (-1.4, 36.4, 6.4), 4.4, 4.4, "kura", konec=.78), spoj((-1.4, 36.4, 6.4), (.2, 42.4, 6.4), 3.4, 3.4, "kura", konec=.9), spoj((-1.0, 36.6, 6.2), (5.6, 42.6, 3.4), 2.0, 2.0, "kura", konec=.8)]
    mech = [*hranol((0, 28.4, 5), o(10.8, 11.8), 3.8, "mech", .74, .9)]
    for i, (a, w, l) in enumerate(((0, 6.4, 5.4), (45, 5.2, 3.4), (90, 7.0, 6.0), (135, 5.0, 3.6), (180, 6.0, 5.0), (225, 5.2, 3.4), (270, 7.0, 4.6), (315, 5.2, 5.6))):
        r = 10.6 if a % 90 == 0 else 11.0
        u = np.radians(a)
        mech.append(deska([(-w / 2, 1.2), (-w / 2, -l * .55), (-w * .22, -l), (w * .16, -l * .62), (w / 2, -l * .84), (w / 2, 1.2)][:: 1], 1.4, "mech", (np.sin(u) * (r + .6), 29.0, 5 - np.cos(u) * (r + .6) * 1.08), (34, -a, 0)))
    d["Body"] = ((0, 17, 1), [blok((0, 17.6, 3.4), (17.0, 9.0, 29.0), "les", 2.0), blok((0, 17.0, -10.6), (12.4, 9.6, 6.0), "les", 1.4, vrch=(.86, .9)), blok((0, 13.6, 2.0), (11.4, 2.6, 24.0), "bricho", .7), blok((0, 15.4, -13.6), (8.6, 6.6, 1.8), "bricho", .5, vrch=(.86, 1)),
                              *hranol((0, 19.0, 5), o(16.4, 17.4), 3.4, "lem", .97, .9), *hranol((0, 22.0, 5), o(14.8, 15.8), 7.4, "hneda", .70, .9, stitky="stitek", m=.80, tl=1.1), *mech, *strom, *kor, *houba(7.0, 30.0, -4.6, 1.3, (-14, 0, -18)), *houba(9.8, 28.6, -2.4, .95, (-6, 0, -34)), *houba(-7.6, 29.8, -3.4, 1.1, (-10, 0, 22))])
    d["Nape"] = ((0, 18.6, -15.6), retez([(0, 18.4, -11.0, 10.4), (0, 21.4, -19.4, 8.8), (0, 27.4, -26.2, 7.8), (0, 33.2, -29.6, 7.4)], "les", vztah=(0, 1, 0))
                 + [blok((0, 17.4, -19.6), (6.4, 6.0, 1.8), "bricho", .45, rot=(-64, 0, 0)), blok((0, 22.8, -26.4), (5.8, 6.4, 1.8), "bricho", .45, rot=(-42, 0, 0))])
    h = [blok((0, 36.6, -33.6), (13.4, 10.2, 13.0), "les", 2.0, vrch=(.80, .84)), blok((0, 41.2, -33.0), (5.0, 1.4, 6.4), "tles", .4), zobak(-38.6, 36.8, 6.8, 2.4, 3.6, "roh", 9.0, .42), *oba(blok((2.2, 37.1, -43.0), (1.1, .8, 1.4), "kura", .15, rot=(0, -20, 0))),
         *oba(blok((4.4, 39.8, -39.6), (5.6, 1.9, 4.4), "tles", .5, rot=(-6, 12, 18))), *oba(deska([(0, -1.8), (4.4, -1.4), (8.0, 2.2), (4.0, 2.6), (0, 2.0)], 1.4, "mech", (6.0, 37.4, -30.6), (0, -40, 8))), *oba(blok((6.1, 34.6, -33.4), (1.2, 2.6, 3.0), "tles", .35))]
    d["Head"] = ((0, 27.8 + 4.4, -29.0), h)
    d["Beak"] = ((0, 32.4, -34.8), [blok((0, 31.4, -38.2), (8.6, 2.4, 9.0), "bricho", .6, celo=(.72, .8), svetlost=-.06)])
    d["Smile"] = (None, [blok((0, 32.7, -40.0), (8.0, .7, 5.4), "obrys", .12, celo=(.74, 1))])
    B.oci(d, (5.3, 37.4, -39.6), 4.4, 3.6, 9, "zluta", zlost=.55, bok=20, hl=.9)
    vicka(d, "les")
    d["Paw_FR"] = ((10.1, 14.6, -8.6), noha(11.2, -8.0, 18.0, 5.0, "les", "tles"))
    d["Paw_BR"] = ((10.3, 14.6, 15), noha(11.2, 16.4, 18.0, 5.2, "les", "tles", zadni=True))
    d["Tail"] = ((0, 14, 19), retez([(0, 17.0, 17.0, 8.0), (0, 13.6, 25.0, 6.0), (0, 10.4, 33.0, 4.4), (0, 12.2, 40.0, 2.8)], "les") + [hrot((0, (16.2, 13.4, 11.8)[i], 22.4 + i * 6.6), (0, 1, .7), 5.2 - .6 * i, 3.4 - .4 * i, "stitek", 1.6) for i in range(3)])
    return d


SEST = [(-.5, -.87), (.5, -.87), (1, 0), (.5, .87), (-.5, .87), (-1, 0)]


def smrk(x, y, z, h, r):
    ven = [spoj((x, y - 3, z), (x, y + h * .3, z), r * .42, r * .42, "kura")]
    for i, (f, m) in enumerate(((.16, 1.0), (.42, .78), (.68, .54))):
        ven += hranol((x, y + h * f, z), [(a * r * m, b * r * m) for a, b in SEST], h * .32, "smrk" if i % 2 == 0 else "list", .26, h * .02)
    return ven


def obr():
    d = {}
    o = osmiuhelnik
    sv = lambda *a, **k: hrot(*a, **k, svetlost=.25, zkos=0)
    skaly = [hrot((2, 50, 14), (.04, 1, .05), 41, 21, "skala", 18, konec=.10, pas=.16), hrot((-11.5, 50, 16), (-.16, 1, .1), 28, 15, "tskala", 14, konec=.12, pas=.16), hrot((14.6, 49, 15), (.2, 1, .06), 24, 14, "tskala", 13, konec=.12, pas=.16),
             hrot((5.6, 50, 3), (.10, 1, -.16), 19, 11, "svskala", 10, konec=.14, pas=.2)]
    mech = [*hranol((0, 48, 6), o(19, 20.6), 6.4, "mech", .78, 1.6)]
    for a, w, l in ((0, 12, 9), (45, 10, 6), (90, 13, 11), (180, 12, 9), (270, 13, 9), (315, 10, 10)):
        u = np.radians(a)
        mech.append(deska([(-w / 2, 2), (-w / 2, -l * .55), (-w * .22, -l), (w * .16, -l * .62), (w / 2, -l * .84), (w / 2, 2)], 2.6, "mech", (np.sin(u) * 22.0, 49.4, 6 - np.cos(u) * 23.4), (34, -a, 0)))
    les = smrk(-15, 52, -6, 27, 7.4) + smrk(15.4, 51, -4, 21, 6.4) + smrk(-5, 52, -9, 18, 5.6) + smrk(-18, 50, 14, 20, 6.2) 
    d["Body"] = ((0, 30, 1), [blok((0, 30, 6), (35, 19, 54), "temna", 4.0), blok((0, 31, -21), (27, 21, 12), "temna", 3.0, vrch=(.84, .9)), blok((0, 21.6, 2), (24, 4, 46), "bricho", 1.2), blok((0, 28, -27.4), (18, 14, 3.4), "bricho", 1.0, vrch=(.86, 1)),
                              *hranol((0, 33, 6), o(30, 31), 6, "skala", .96, 1.6), *hranol((0, 38, 6), o(27, 28), 12, "mkrunyr", .72, 1.6, stitky="mstitek", m=.80, tl=2.2), *mech, *skaly, *les,
                              *oba(hrot((26, 38, -8), (1, .45, -.12), 11, 9, "tskala", 8, pas=.3)), *oba(hrot((26, 38, 18), (1, .45, .2), 11, 9, "tskala", 8, pas=.3)), hrot((0, 38, -23), (0, .8, -1), 10, 10, "tskala", 8, pas=.3)])
    trs = lambda x, y, z, sx, m: [sv((x, y, z), (sx, 1, -.1), 15 * m, 5.4 * m, "zare", pas=.55), sv((x + sx * 1.5, y, z - 3 * m), (sx * 1.9, 1, -.5), 10 * m, 4.4 * m, "zare", pas=.55), sv((x, y, z + 3.4 * m), (sx * 1.6, 1, .6), 10 * m, 4.2 * m, "zare", pas=.55)]
    d["Glow"] = ((0, 30, 1), oba(trs(22.4, 41.5, 4, .7, 1.05)) + trs(-1.6, 53, -4.4, -.1, .8) + trs(0, 47, 27, .05, .9))
    d["Nape"] = ((0, 32, -23), retez([(0, 33, -20, 21), (0, 38, -33, 18.4), (0, 45, -42, 17)], "temna", vztah=(0, 1, 0)) + [blok((0, 29.4, -33.4), (13, 11, 3.4), "bricho", .9, rot=(-62, 0, 0)), blok((0, 35.4, -42.4), (12, 9, 3.4), "bricho", .9, rot=(-46, 0, 0))]
                 + oba(hrot((8.4, 45, -32), (.9, 1, .3), 11, 7, "tskala")))
    roh = [spoj((8.4, 61, -48), (17.4, 68.6, -44), 6.4, 6.0, "kura", konec=.84), spoj((17.4, 68.6, -44), (27, 71.6, -47), 5.2, 5.0, "kura", konec=.82), hrot((26.4, 71.2, -46.8), (.55, 1, -.22), 15, 4.6, "kura", pas=.2), hrot((17.4, 69, -44), (-.12, 1, .06), 15, 4.8, "kura", pas=.2),
           *list_((16.4, 81, -43.4), 1.05, (0, 10, 24), "svlist", 1.6, None), *list_((30.4, 80, -48.8), 1.15, (0, 0, -34), "svlist", 1.6, None)]
    h = [blok((0, 53.4, -52), (28, 20, 23), "temna", 3.8, vrch=(.80, .82)), zobak(-60.5, 54.0, 14, 5.4, 8.0, "roh", 18.0, .42), deska([(0, .6), (6, 2.6), (12.0, 1.0), (15.2, -4.0), (11, -3.6), (0, -3)], 5.6, "skala", (0, 54.6, -61), R=BOK), *oba(blok((4.8, 53.0, -69.4), (2.0, 1.7, 3.0), "kura", .3, rot=(0, -18, 0))),
         *oba(blok((9.4, 60.0, -62.0), (12.4, 4.4, 9.0), "mech", 1.1, rot=(-6, 14, 20))), *oba(blok((13.2, 48.4, -52), (3, 7, 9), "tskala", .9)), 
         deska([(-6.4, -4), (6.4, -4), (7.6, 2), (0, 9), (-7.6, 2)], 4.2, "skala", (0, 62.6, -58.6), (34, 0, 0)), *hranol((0, 62.2, -49), o(9.4, 8.0), 3.4, "mech", .8, .9), *oba(roh)]
    d["Head"] = ((0, 42, -42), h)
    vous = [deska([(-w / 2, 1), (-w / 2, -l * .6), (0, -l), (w / 2, -l * .6), (w / 2, 1)], 2.2, b, (x, 42.4, z), (rx, 0, x * 1.0)) for x, z, w, l, b, rx in
            ((0, -71.4, 6.4, 19, "mech", 0), (4.6, -70.4, 5.8, 15, "svlist", 0), (-4.6, -70.4, 5.8, 15, "svlist", 0), (7.6, -66.0, 5.4, 11.6, "mech", 0), (-7.6, -66.0, 5.4, 11.6, "mech", 0), (2.6, -68.4, 5.8, 21, "list", 0), (-2.6, -68.4, 5.8, 21, "list", 0))]
    d["Beak"] = ((0, 44, -53), [blok((0, 42.4, -61.6), (17, 5, 22), "bricho", 1.3, celo=(.80, .86), svetlost=-.06), *vous])
    d["Smile"] = (None, [blok((0, 45.0, -64.4), (15.8, 1.4, 14.0), "obrys", .25, celo=(.66, 1))])
    B.oci(d, (10.2, 55.2, -62.8), 8.6, 6.8, 10, "zare", zlost=.62, bok=18, hl=1.7)
    vicka(d, "temna")
    for j, z in (("F", -14), ("B", 25)):
        d["Paw_%sR" % j] = ((19, 26, z), noha(21, z, 33, 10, "temna", "tskala", "svskala", zadni=j == "B") + [deska([(-5, -5.6), (5, -5.6), (6.2, 2), (0, 6.6), (-6.2, 2)], 3.2, "skala", (21, 19.6, z - 9.0)), deska([(-5, -5), (5, -5), (6, 1.6), (0, 6), (-6, 1.6)], 3.2, "mstitek", (29.0, 26, z), (0, -90, 0))])
    d["Tail"] = ((0, 26, 30), retez([(0, 28, 28, 17), (0, 21.6, 41, 13.6), (0, 17, 53, 10.4), (0, 18.6, 62, 9)], "temna") + [hrot((0, (28.6, 23.0, 21.0)[i], 37 + i * 10), (0, 1, .6), 11 - i, 7.4 - .7 * i, "tskala", 4.4) for i in range(3)]
                 + [blok((0, 20, 66), (15, 14, 14), "skala", 3.0), *[hrot((x * 5, 20 + y * 4, 67 + z * 4), (x, y, z), 9.4, 7.4, "tskala") for x, y, z in ((1, .4, .3), (-1, .4, .3), (0, .2, 1))]])
    d["Tail_Glow"] = ((0, 26, 30), [sv((0, 26, 65), (0, 1, .15), 12, 4.8, "zare", pas=.55), sv((2.4, 25.6, 67), (.6, 1, .4), 8, 3.8, "zare", pas=.55), sv((-2.4, 25.6, 67), (-.6, 1, .4), 8, 3.8, "zare", pas=.55)])
    return d


if __name__ == "__main__":
    B.spust("Mossback", BARVY, {1: baby, 2: junior, 3: adult, 4: obr}, MERA)
