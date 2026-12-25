"""Vapurr ve stylu bloku: parni kocka.
1 sedici kotatko s oblackem na hlave; 2 vytahle kote, obri usi a prouzky; 3 stihla kocka s vlajici parou; 4 kralovna s korunou, parni hrivou a peti ocasy.
  blender -b --factory-startup -P tools/blender/pevni/vapurr.py -- [bez-exportu] [faze=1,4] [snimky=detail]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha
from magmaw import oci
from mazlici import otoceni, v

MERA = {1: 0.074, 2: 0.080, 3: 0.089, 4: 0.0960}
BARVY = {"telo": 0xC4A6FF, "tsvetla": 0xA583F0, "fialova": 0x9C5CF5, "tfialova": 0x6A34C4, "hlubka": 0x6A35D8, "thlubka": 0x43209C, "noc": 0x41269A, "tnoc": 0x291763,
         "bricho": 0xFFF3E4, "prst": 0xF2D3C2, "para": 0xFFF6FF, "para2": 0xF0CFFF, "para3": 0xD9A9F5, "ucho": 0xFF8E62, "zar": 0xFF9A24, "zlata": 0xFFC93C, "kost": 0xFFF1D0, "bila": 0xFFFFFF, "obrys": 0x1E1030, "nos": 0x3A1C48, "tvar": 0xFF86B4}


def oblak(chumace, barvy=("para", "para2"), zk=.48):
    """Hranaty oblacek: silne seriznute kostky, [(x, y, z, pulka sirky), ...]"""
    return [blok((x, y, z), (2.1 * s, 1.8 * s, 2.0 * s), barvy[i % len(barvy)], s * zk) for i, (x, y, z, s) in enumerate(chumace)]


def proud(chumace, smer, barvy=("para", "para2"), delka=2.6):
    """Proud pary: chumace za sebou a na konci spicka ve smeru proudeni."""
    x, y, z, s = chumace[-1]
    return oblak(chumace, barvy) + [hrot((x, y, z), smer, s * delka, s * 1.5, barvy[len(chumace) % len(barvy)], pas=.35, zkos=0)]


UCHO = [(-.60, 0), (.56, 0), (.50, .40), (.13, 1), (0, 1), (-.52, .34)]


def ucho(stred, w, h, tl, rot, barva, spicka=None):
    """Prave kocici ucho: deska s oranzovym vnitrkem vepredu, pripadne jinobarevna spicka."""
    R, s = otoceni(*rot), v(*stred)
    k = [deska([(x * w, y * h) for x, y in UCHO], tl, barva, s, R=R), deska([(x * w * .60, y * h * .66 + h * .10) for x, y in UCHO], tl * .6, "ucho", s + R @ v(0, 0, -tl * .34), R=R, zkos=tl * .1)]
    if spicka:
        k.append(deska([(x * w, y * h) for x, y in ((-.31, .62), (.40, .62), (.16, 1.05), (-.02, 1.05))], tl * 1.12, spicka, s, R=R, zkos=tl * .2))
    return k


def vousky(x, y, z, l, tl, zdvih=(8, -10)):
    return [q for u in zdvih for q in oba(blok((x + l * .42, y + (tl * 2.4 if u > 0 else 0), z), (l, tl, tl), "obrys", 0, rot=(0, -16, u)))]


def znak(stred, s, uhel=0, sklon=0, barva="zar", tl=None):
    """Zhavy znak na cele: protahly sestiuhelnik."""
    return deska([(-.5 * s, -.5 * s), (0, -1.1 * s), (.5 * s, -.5 * s), (.5 * s, .6 * s), (0, 1.3 * s), (-.5 * s, .6 * s)], tl or s * .8, barva, stred, (sklon, 0, uhel), zkos=0, svetlost=.12)


# ------------------------------------------------------------------ podoby

def baby():
    d = {}
    d["Body"] = ((0, 4.6, 1.8), [blok((0, 4.5, 2.2), (8.8, 8.0, 8.6), "telo", 1.5, vrch=(.74, .70), posun_vrchu=(0, -.8)), blok((0, 4.4, -2.0), (4.8, 5.4, 1.6), "bricho", .5, vrch=(.8, 1))])
    h = [blok((0, 11.8, -1.4), (13.8, 9.8, 10.6), "telo", 2.0, vrch=(.86, .86)), blok((0, 9.2, -6.9), (5.8, 3.2, 2.2), "bricho", .75, vrch=(.80, .8)), blok((0, 10.7, -7.9), (1.8, 1.1, 1.0), "nos", .3), *oba(blok((5.0, 9.0, -6.6), (1.8, 1.0, .7), "tvar", .2)),
         *oba(ucho((4.5, 15.4, -.6), 5.0, 5.6, 1.7, (4, -8, -14), "telo", "tsvetla")), *vousky(3.0, 7.8, -7.0, 2.8, .32), znak((0, 13.3, -6.45), 1.15, 0, 6, tl=.8),
         *oblak([(0, 17.2, -.8, 2.1), (-2.0, 16.9, .3, 1.5), (2.0, 16.9, -.1, 1.45), (.5, 19.2, -.5, 1.35)])]
    d["Head"] = ((0, 7.5, -.2), h)
    d["Beak"] = ((0, 8.2, -2.3), [blok((0, 7.45, -6.5), (4.0, 1.1, 2.8), "bricho", .32, svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 8.7, -8.05), 3.0, .6, .34))
    oci(d, "telo", (3.65, 12.3, -6.7), 4.3, 5.2, 0, "zar", bok=8, hl=.7)
    d["Paw_FR"] = ((1.9, 4.6, -2.0), [spoj((1.95, 1.4, -2.5), (1.9, 4.9, -1.9), 2.5, 2.5, "telo", konec=1.1, presah=.1), blok((2.0, .85, -3.0), (3.0, 1.7, 3.6), "bricho", .5, vrch=(.84, .8), posun_vrchu=(0, .2)), *[blok((2.0 + x, .5, -4.75), (.8, .9, .7), "prst", .15) for x in (-.95, 0, .95)]])
    d["Paw_BR"] = ((3.4, 3.0, 2.6), [blok((4.2, 3.1, 2.9), (3.4, 5.0, 6.2), "telo", 1.0, vrch=(.72, .74), posun_vrchu=(-.3, .3)), blok((4.6, .85, .6), (3.2, 1.7, 5.4), "bricho", .5, vrch=(.84, .84)), *[blok((4.6 + x, .5, -2.1), (.8, .9, .7), "prst", .15) for x in (-1.0, 0, 1.0)]])
    d["Tail"] = ((0, 2.8, 6.0), retez([(0, 2.7, 5.4, 2.8), (2.4, 2.6, 8.2, 2.5), (5.0, 5.4, 9.0, 2.1)], "telo", vztah=(0, 0, 1)) + oblak([(5.4, 7.6, 9.0, 2.2), (4.1, 9.4, 9.3, 1.5), (6.3, 9.6, 8.8, 1.4)]))
    return d


def junior():
    d = {}
    t = [blok((0, 14.0, 1.6), (7.6, 6.6, 15.0), "fialova", 1.4, vrch=(.80, .92)), blok((0, 14.4, -4.4), (8.0, 8.4, 5.4), "fialova", 1.3, vrch=(.8, .8)), blok((0, 13.2, -7.0), (5.0, 5.6, 1.4), "bricho", .4, vrch=(.8, 1)), spoj((0, 16, -4.6), (0, 19.6, -6.4), 5.0, 5.0, "fialova")]
    t += [blok((0, 15.4, z), (7.7, 4.4, 1.3), "tfialova", .3, vrch=(.80, 1)) for z in (.6, 3.9, 7.2)]
    d["Body"] = ((0, 13.2, 1.6), t)
    d["Nape"] = ((0, 15.6, -4.6), oblak([(0, 15.4, -8.0, 2.0), *[(s * x, y, z, q) for x, y, z, q in ((2.9, 16.2, -7.0, 1.7), (4.0, 17.0, -4.4, 1.6), (2.4, 17.8, -1.9, 1.7)) for s in (1, -1)]], ("para", "para2", "para2")))
    h = [blok((0, 22.2, -6.8), (13.0, 9.2, 10.0), "fialova", 1.8, vrch=(.84, .84)), blok((0, 19.9, -12.3), (6.4, 3.4, 2.8), "bricho", .8, vrch=(.80, .8)), blok((0, 21.6, -13.4), (2.0, 1.2, 1.1), "nos", .32), *oba(blok((4.9, 19.6, -11.8), (1.8, 1.0, .7), "tvar", .2)),
         *oba(ucho((4.3, 25.2, -6.0), 6.0, 9.6, 2.0, (6, -12, -17), "fialova", "tfialova")), *vousky(3.4, 18.4, -12.4, 3.6, .36),
         znak((0, 24.3, -11.35), 1.05, 0, 8, tl=.8), *oba(znak((1.35, 25.3, -11.0), .7, -18, 24, tl=.8)), *oba(blok((6.2, 21.0, -7.6), (1.2, 1.1, 4.0), "tfialova", .25)), *oblak([(0, 27.2, -6.6, 1.6), (.9, 28.6, -5.6, 1.1), (-1.2, 27.2, -5.0, 1.2)])]
    d["Head"] = ((0, 18.4, -5.0), h)
    d["Beak"] = ((0, 19.0, -7.6), [blok((0, 18.1, -11.6), (4.6, 1.3, 3.4), "bricho", .36, svetlost=-.08), hrot((1.4, 18.5, -13.0), (0, 1, 0), 1.5, .95, "bila", konec=.3)])
    d["Smile"] = (None, B.usmev((0, 19.4, -13.8), 3.9, .85, .42))
    oci(d, "fialova", (3.75, 22.9, -11.75), 4.0, 4.6, 5, "zar", zlost=.16, bok=9, hl=.75)
    d["Paw_FR"] = ((2.3, 12.4, -3.2), noha(2.7, -3.8, 12.2, 1.9, "fialova", "bricho", "prst", stehno=1.15))
    d["Paw_BR"] = ((2.4, 12.4, 5.6), noha(2.7, 6.8, 12.8, 2.0, "fialova", "bricho", "prst", zadni=True, stehno=1.35))
    oc = [(0, 14.6, 8.2, 3.2), (0, 15.6, 11.8, 2.7), (0, 19.0, 13.2, 2.5), (0, 22.4, 13.2, 2.4), (0, 26.0, 12.2, 2.2)]
    d["Tail"] = ((0, 14.4, 8.8), retez(oc, "fialova", vztah=(1, 0, 0), pomer=1) + [spoj((0, y, z), (0, y + .9, z + dz), 3.0, 3.0, "tfialova", presah=0) for y, z, dz in ((17.6, 12.7, .3), (21.6, 13.2, 0), (24.6, 12.5, -.2))]
                 + oblak([(0, 28.2, 11.8, 2.9), (2.5, 29.6, 12.2, 1.9), (-2.6, 29.8, 11.5, 1.9), (0, 31.6, 11.8, 2.0), (0, 29.0, 14.2, 1.7)]))
    return d


def adult():
    d = {}
    t = [blok((0, 18.6, -8.0), (9.6, 12.0, 13.0), "hlubka", 1.9, vrch=(.76, .82)), blok((0, 19.6, 4.4), (6.8, 6.8, 17.0), "hlubka", 1.4, vrch=(.82, 1)), blok((0, 19.0, 15.2), (8.8, 9.4, 11.6), "hlubka", 1.8, vrch=(.78, .84)), blok((0, 17.4, -14.0), (6.0, 8.6, 1.8), "bricho", .55, vrch=(.8, 1))]
    t += retez([(0, 21.6, -11.0, 7.0), (0, 28.6, -18.0, 5.4), (0, 36.0, -21.4, 5.0)], "hlubka", vztah=(0, 0, 1)) + [blok((0, 25.2, -18.0), (3.6, 7.6, 1.8), "bricho", .4, rot=(-44, 0, 0)), blok((0, 32.0, -22.0), (3.4, 6.4, 1.6), "bricho", .4, rot=(-24, 0, 0))]
    t += [blok((0, 21.0, z), (w, 4.6, 1.5), "thlubka", .35, vrch=(.80, 1)) for z, w in ((2.4, 7.1), (6.2, 7.1), (10.0, 7.1))] + [blok((0, 21.2, z), (8.9, 5.6, 1.6), "thlubka", .35, vrch=(.76, 1)) for z in (13.8, 17.4)]
    d["Body"] = ((0, 18.4, 2.6), t)
    zad = lambda *s: v(*s) / np.linalg.norm(s)
    d["Nape"] = ((0, 23.0, -12.6), oblak([(0, 20.6, -16.0, 2.5), *[(s * x, y, z, q) for x, y, z, q in ((3.6, 22.0, -14.6, 2.5), (4.8, 24.6, -11.2, 2.6)) for s in (1, -1)]])
                 + proud([(0, 28.0, -11.2, 3.4), (0, 29.6, -5.4, 3.9), (0, 30.4, 1.2, 3.1), (0, 32.0, 6.4, 2.2)], (0, .45, 1)) + oba(proud([(6.6, 26.4, -7.0, 3.0), (9.4, 27.6, -1.8, 2.6), (11.8, 29.6, 2.8, 1.9)], (.5, .55, 1), ("para2", "para"))))
    h = [blok((0, 38.8, -24.6), (10.6, 8.0, 9.8), "hlubka", 1.6, vrch=(.80, .84)), blok((0, 37.0, -30.4), (5.8, 3.6, 4.4), "bricho", .9, vrch=(.72, .84), celo=(.86, .9)), blok((0, 38.7, -32.2), (1.9, 1.2, 1.4), "nos", .32),
         *oba(ucho((3.3, 41.8, -23.4), 4.8, 8.6, 1.8, (8, -14, -13), "hlubka", "thlubka")), *vousky(3.2, 36.2, -30.6, 4.6, .42, (12, -6)), znak((0, 41.0, -29.15), 1.05, 0, 14, tl=.9), *oba(znak((1.3, 42.2, -28.3), .75, -20, 38, tl=.9)),
         *oba(blok((3.4, 41.3, -28.7), (3.8, 1.1, 1.6), "thlubka", .25, rot=(0, 14, 18))), *oba(blok((5.2, 39.4, -25.4), (1.0, 1.2, 4.6), "thlubka", .25, rot=(-12, 0, 0))), *oba(deska([(0, -1.6), (2.6, -2.6), (3.4, -.8), (2.2, 1.6), (0, 1.8)], 1.4, "hlubka", (4.6, 36.8, -23.8), (0, -34, 0)))]
    d["Head"] = ((0, 34.2, -21.0), h)
    d["Beak"] = ((0, 34.4, -24.8), [blok((0, 34.9, -29.4), (4.6, 1.3, 5.4), "bricho", .36, celo=(.8, .9), svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 36.3, -32.75), 3.4, .5, .4, .5))
    oci(d, "hlubka", (3.35, 39.4, -29.3), 3.5, 2.9, 12, "zar", zlost=.55, bok=16, hl=.75)
    d["Paw_FR"] = ((3.5, 15.8, -9.6), noha(3.6, -9.8, 16.6, 2.7, "hlubka", "bricho", "prst", stehno=1.2))
    d["Paw_BR"] = ((3.6, 16.6, 15.0), noha(3.7, 15.6, 17.4, 2.8, "hlubka", "bricho", "prst", zadni=True, stehno=1.45))
    d["Tail"] = ((0, 19.4, 19.8), retez([(0, 20.0, 19.6, 4.4), (0, 16.6, 26.6, 3.7), (0, 12.4, 33.0, 3.3), (0, 11.6, 40.0, 3.0), (0, 16.4, 45.0, 2.8)], "hlubka", vztah=(1, 0, 0), pomer=1) + [spoj((0, 14.2, 30.2), (0, 13.2, 31.8), 4.0, 4.0, "thlubka", presah=0, vztah=(1, 0, 0)), spoj((0, 11.9, 36.8), (0, 11.7, 38.6), 3.7, 3.7, "thlubka", presah=0, vztah=(1, 0, 0))]
                 + proud([(0, 19.6, 45.8, 3.2), (.6, 25.0, 46.4, 5.0), (-.6, 31.6, 46.8, 5.4), (.4, 37.4, 47.8, 3.8), (0, 41.2, 49.2, 2.4)], (0, 1, .35)) + oblak([(-4.0, 27.4, 47.2, 2.6), (4.4, 29.6, 46.6, 2.8), (-3.4, 35.8, 47.4, 2.3), (0, 28.6, 51.2, 2.7), (0, 34.4, 43.2, 2.4)], ("para2", "para")))
    return d


def kralovna():
    d = {}
    P3 = ("para", "para2", "para3")
    t = [blok((0, 38.4, -9.0), (23, 26, 25), "noc", 3.8, vrch=(.76, .82)), blok((0, 39.4, 7.0), (15.6, 15, 28), "noc", 2.8, vrch=(.84, 1)), blok((0, 38.6, 21.0), (20, 19.6, 21), "noc", 3.4, vrch=(.78, .82))]
    t += [blok((0, 43.4, z), (w, 9, 2.8), "tnoc", .6, vrch=(.80, 1)) for z, w in ((5.4, 16.0), (11.4, 16.0))] + [blok((0, 44.0, 20.6), (19.6, 10.6, 3.0), "tnoc", .6, vrch=(.76, 1))]
    t += oba(deska([(-6.4, -8), (4.6, -9), (7.6, 0), (4, 7.4), (-5, 6.6)], 3.0, "tnoc", (11.0, 42.0, -9.6), (0, 90, -8)))
    d["Body"] = ((0, 38.6, 3.0), t)
    blesk = [(-1.0, 6.0), (-2.6, .8), (-.4, 1.2), (-1.6, -5.4), (2.6, 1.8), (.6, 1.8), (1.6, 6.0)]
    d["Glow"] = ((0, 38.6, 3.0), [q for x, y, z, s, u in ((12.0, 41.6, -9.6, .95, -8), (9.7, 38.6, 21.0, .95, -7)) for q in oba(deska([(p * s, r * s) for p, r in blesk], 1.6, "zar", (x, y, z), (0, 90, u), zkos=0, svetlost=.2))])
    # limec z pary, dva proudy do stran a dozadu, jeden od temene po krku
    n = retez([(0, 45, -13, 17), (0, 56, -21, 13.4), (0, 66, -26, 12)], "noc", vztah=(0, 0, 1))
    n += oblak([(0, 39.0, -23.6, 5.2), (0, 47.6, -25.6, 5.6), *[(s * x, y, z, q) for x, y, z, q in ((7.4, 45.0, -22.0, 5.4), (10.6, 53.0, -16.4, 6.0), (8.0, 60.4, -15.0, 5.2)) for s in (1, -1)]], ("para2", "para", "para", "para", "para2", "para2", "para", "para"))
    n += oba(proud([(17.0, 56.0, -8.0, 7.4), (25.4, 58.6, -1.0, 7.0), (33.0, 63.4, 5.0, 5.6), (38.4, 69.4, 9.0, 4.2)], (.62, 1, .5), ("para2", "para", "para2", "para")))
    n += proud([(0, 68.0, -15.4, 6.6), (0, 64.0, -5.6, 7.6), (0, 63.0, 5.0, 6.2), (0, 65.6, 13.4, 4.6)], (0, .6, 1), ("para", "para2"))
    n += [deska([(-4.4, 1.0), (-2.6, -3.2), (0, -5.6), (2.6, -3.2), (4.4, 1.0), (2.4, 4.0), (-2.4, 4.0)], 3.2, "zlata", (0, 49.0, -31.4), (-8, 0, 0)), deska([(-2.0, 0), (0, -3.0), (2.0, 0), (0, 2.6)], 3.0, "zar", (0, 49.0, -32.6), (-8, 0, 0), svetlost=.15)]
    d["Nape"] = ((0, 48.0, -15.0), n)
    h = [blok((0, 71.6, -32.6), (22, 16.4, 19), "noc", 3.2, vrch=(.80, .84)), blok((0, 67.6, -44.0), (11.6, 7.2, 8.6), "bricho", 1.8, vrch=(.72, .84), celo=(.86, .9)), blok((0, 70.8, -47.8), (3.8, 2.4, 2.8), "nos", .6),
         *oba(ucho((7.6, 77.6, -30.4), 9.4, 17.0, 3.6, (8, -14, -17), "noc", "tnoc")), *vousky(6.4, 66.0, -44.4, 10.0, .8, (13, -5)),
         *oba(blok((7.0, 76.6, -41.2), (8.4, 2.6, 3.8), "tnoc", .6, rot=(-4, 14, 20))), *oba(deska([(0, -3.4), (5.0, -6.4), (6.4, -2.4), (9.4, -1.4), (6.4, 2.6), (0, 4)], 3.0, "para2", (9.4, 67.4, -31.6), (0, -34, 0))),
         *oblak([(0, 79.4, -26.0, 3.4), (0, 76.0, -21.4, 4.2)], ("para", "para2")),
         blok((0, 80.0, -35.4), (12.0, 3.2, 8.4), "zlata", .7, rot=(8, 0, 0)), hrot((0, 80.6, -37.4), (0, 1, -.06), 13, 5.0, "zlata", 3.4, pas=.3), *oba(hrot((4.3, 80.6, -36.6), (.24, 1, -.04), 9.0, 3.8, "zlata", 3.0, pas=.3)), blok((0, 80.6, -39.8), (3.0, 3.0, 1.8), "ucho", .5, rot=(8, 0, 45))]
    d["Head"] = ((0, 64.9, -23.2), h)
    d["Head_Glow"] = ((0, 64.9, -23.2), oba(deska([(-3.0, .9), (3.4, 2.2), (1.6, 0), (3.0, -2.2), (-3.0, -.9)], 1.4, "zar", (10.1, 69.6, -34.6), (0, 90, -6), zkos=0, svetlost=.2)) + [q for x, u, s in ((0, 0, 1.6),) for q in [znak((x, 76.0, -41.4), s, u, 12, tl=1.6)]])
    d["Beak"] = ((0, 64.5, -29.7), [blok((0, 63.4, -42.4), (9.2, 2.8, 10.6), "bricho", .75, celo=(.8, .9), svetlost=-.08), *oba(hrot((3.1, 64.2, -46.0), (0, 1, 0), 3.2, 1.7, "bila", konec=.2))])
    d["Smile"] = (None, B.usmev((0, 66.2, -48.6), 6.8, .8, .75, 1.0))
    oci(d, "noc", (6.7, 72.4, -41.6), 7.4, 5.8, 13, "zar", zlost=.6, bok=14, hl=1.5)
    for j, x, z, zad in (("F", 8.4, -11.0, False), ("B", 8.2, 21.0, True)):
        d["Paw_%sR" % j] = ((7.4, 35.6 if not zad else 36.6, -10.4 if not zad else 19.4), noha(x, z, 36.6, 6.4, "noc", "tnoc", "zar", zadni=zad, stehno=1.2 if not zad else 1.4) + [blok((x, 13.4, z), (8.6, 2.8, 9.0), "zlata", .6)]
                                 + oblak([(x, 8.4, z - 4.4, 3.0), (x + 3.6, 8.2, z, 2.9), (x - 3.4, 8.2, z, 2.8), (x, 8.6, z + 4.2, 3.0)], ("para", "para2")))
    tl, tg = [], []
    for i, l in ((-2, .96), (-1, 1.02), (0, 1.04), (1, 1.02), (2, .96)):  # vejir peti ocasu
        a = math.radians(i * 33)
        s = v(math.sin(a), math.cos(a), 0)
        b = lambda r, z: v(0, 38.6 - (1 - math.cos(a)) * 1.5, 0) + s * r * l + v(0, 0, z)
        tl += [spoj(b(1, 24), b(12, 36), 7.0, 6.4, "noc", konec=.86, vztah=(0, 1, .01)), spoj(b(12, 36), b(27, 41), 6.0, 5.6, "tnoc", konec=.84)]
        bok = v(math.cos(a), -math.sin(a), 0)
        for k, (r, z, q, o) in enumerate(((26.5, 41, 4.6, 0), (34.5, 42.6, 7.2, 0), (43, 44.4, 5.6, 0), (31, 43.4, 3.4, 6.2), (39.5, 43.0, 3.2, -5.8))):
            tl.append(blok(b(r, z) + bok * o, (2.1 * q, 1.9 * q, 1.9 * q), P3[k % 2], q * .48, rot=(0, 0, -math.degrees(a))))
        tg.append(hrot(b(45, 45.0), s + v(0, 0, .12), 15.0, 6.4, "zar", 5.2, pas=.35, svetlost=.12))
    d["Tail"] = ((0, 38.6, 27.0), tl)
    d["Tail_Glow"] = ((0, 38.6, 27.0), tg)
    return d


if __name__ == "__main__":
    B.spust("Vapurr", BARVY, {1: baby, 2: junior, 3: adult, 4: kralovna}, MERA)
