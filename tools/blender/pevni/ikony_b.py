"""Ikony UI, druha pulka. Spousti se stejne: blender -b --factory-startup -P tools/blender/pevni/ikony_b.py -- [vse | Arena ...]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ikony as I
from ikony import *

I.BARVY.update({"cerna": 0x2A1F3A, "hneda": 0x7A4526, "maso": 0xFF4F5E, "susenka": 0xD9964A, "slama": 0xFFD45A})


def hvezda_tvar(r, m=.48, n=5):
    return [(math.sin(i * math.pi / n) * (r if i % 2 == 0 else r * m), math.cos(i * math.pi / n) * (r if i % 2 == 0 else r * m)) for i in range(2 * n)][::-1]
def dum(strecha, dvere):
    return [blok((0, -4.2, 0), (13, 10, 8), "krem", .7), deska([(-9.4, 0), (9.4, 0), (8.2, 2.0), (0, 9.4), (-8.2, 2.0)], 10.4, strecha, zkos=1.0), blok((0, -5.6, -4.4), (4.4, 7.0, 1.2), dvere, .4), blok((0, -9.6, 0), (16.6, 1.8, 10.4), "zelena", .5)]
def arena():
    v = [blok((x, -3, 0), (4.4, 13, 6), "kamen", .9) for x in (-7, 7)] + [blok((x, 4.6, 0), (5.4, 3, 7), "tocel", .7) for x in (-7, 7)]
    v += [deska([(-8, 5.4), (8, 5.4), (6.4, 9.2), (-6.4, 9.2)], 6, "kamen", zkos=.9), blok((0, 7.4, -3.4), (4, 3.4, 1.6), "zlata", .5), blok((0, -2, 1.4), (10, 14, 1.6), "tfialova", .3), blok((0, -9.6, 0), (19, 2, 8), "tocel", .5)]
    return v + [deska([(x * .62, y * .62 - 1.6) for x, y in o], 1.6, b, (0, 0, z), (0, 0, a)) for o, b, z, a in (([(-1.6, -7), (1.6, -7), (1.6, 6), (0, 9), (-1.6, 6)], "ocel", -1.4, 34), ([(-1.6, -7), (1.6, -7), (1.6, 6), (0, 9), (-1.6, 6)], "blankyt", -2.8, -34))]
def beh():
    return [deska([(-4, -6), (9.4, -6), (9.4, -2.6), (5.4, .4), (3, 1.0), (3, 9), (-4, 9)], 7, "cervena", zkos=1.2), blok((2.6, -7.4, 0), (15, 2.6, 8.4), "bila", .6), blok((-.4, 8.0, 0), (8.4, 2.8, 8.4), "zlata", .6), deska([(5.0, -5.6), (9.6, -5.6), (9.6, -2.6), (6.6, -.6)], 7.8, "zlata", zkos=.5)] + [
        deska([(0, 0), (0, 2.6), (-l, 3.8), (-l + 1.4, 1.0)], 2.2, b, (-1.6, y, -3.8 - i * .3), zkos=.4) for i, (y, l, b) in enumerate(((4.0, 9.4, "bila"), (.8, 8.2, "ledova"), (-2.4, 6.6, "bila")))]
def chovna(): return dum("ruzova", "drevo")[:2] + [deska(mer(SRDCE, .34, 0, 5.0), 11.6, "bila"), blok((0, -6.0, -4.4), (8.2, 6.6, 1), "drevo", .4), blok((0, -9.6, 0), (16.6, 1.8, 10.4), "drevo", .5)] + [deska(mer([(-3, -5), (3, -5), (5, -1), (2.4, 5), (-2.4, 5), (-5, -1)], .54, x, -5.8), 3, b, (0, 0, -5.4), zkos=.6) for x, b in ((-2.1, "oranz"), (2.1, "modra"))]
def dojo():
    return [blok((x, -2.4, 0), (3.0, 15, 3.4), "cervena", .5, rot=(0, 0, -x * .5)) for x in (-6, 6)] + [blok((x * 1.06, -9.0, 0), (4.4, 2.4, 4.8), "cerna", .5) for x in (-6, 6)] + [blok((0, 2.4, 0), (15.4, 2.6, 2.8), "cervena", .5), blok((0, 4.4, -.4), (2.6, 3.4, 3), "zlata", .4), deska([(-9.4, 5.6), (9.4, 5.6), (10.6, 9.6), (6, 8.4), (-6, 8.4), (-10.6, 9.6)], 5, "cerna", zkos=.8), blok((0, 5.4, 0), (16, 1.4, 4), "cervena", .3)]
def domu(): return dum("modra", "drevo") + [blok((-4.6, -3.4, -4.4), (2.6, 2.8, 1), "zluta", .3), blok((4.6, -3.4, -4.4), (2.6, 2.8, 1), "zluta", .3), blok((4.8, 7.4, 1.4), (2.6, 5, 3), "kamen", .4)]
VEJCE = [(-3, -5), (3, -5), (5, -1), (2.4, 5.4), (-2.4, 5.4), (-5, -1)]
def hrad():
    v = [deska(mer(VEJCE, m, x, y), 5, b, (0, 0, z), zkos=1.0) for x, y, m, z, b in ((0, 4.4, .9, 1.6, "bila"), (-5, 1.6, .92, 0, "oranz"), (5, 1.6, .92, 0, "zelena"), (0, .6, 1.0, -2.4, "modra"))]
    v += [blok((x, y, z), (1.6, 1.6, .8), "bila", .3, svetlost=.1) for x, y, z in ((-6.2, 3.4, -2.8), (-4.2, .6, -2.8), (6.0, 3.6, -2.8), (1.4, 2.8, -5.2), (-1.6, .2, -5.2))]
    return v + [blok((x, y, z), (l, 2.8, 3.2), b, .6, rot=(0, 0, a)) for x, y, z, l, b, a in ((0, -5.6, -4.6, 18, "drevo", 0), (-5.4, -3.0, -5, 9, "hneda", -18), (5.6, -2.8, -5.2, 9, "drevo", 18), (0, -8.0, -3.4, 13, "hneda", 0), (0, -4.6, 3, 19, "hneda", 0))]
def hvezda_i(): return [vrstva(hvezda_tvar(10.4, .54), "oranz", 4.6), vrstva(hvezda_tvar(8.6, .54), "zlata", 6.2), vrstva(hvezda_tvar(5.0, .54), "zluta", 7.6, svetlost=.08)]
def jasot():
    v = [blok((0, -1, 0), (12, 10.6, 9), "blankyt", 1.9, vrch=(.86, .86)), blok((0, -3.6, -4.4), (9.2, 4.4, 1.2), "bila", .5), hrot((0, -2.4, -4.6), (0, -.1, -1), 3.0, 3.2, "zlata", 2.4, pas=.1)] + oba(deska([(0, 1.6), (0, -2.4), (3.4, -1.0), (6.0, 3.4), (4.6, 7.4), (2.6, 4.8)], 2, "modra", (5.4, -1.6, 0), (0, -12, 0)))
    v += oba(blok((3.0, .6, -4.7), (3.2, 4.0, .9), "obrys", .5)) + oba(blok((2.6, 1.4, -5.3), (1.3, 1.4, .5), "bila", .1, svetlost=.2)) + [deska([(-1.1, 0), (1.1, 0), (1.3, 2.4), (0, 4.6), (-1.3, 2.4)], 1.6, "modra", (0, 4.0, 0))]
    return v + [deska(hvezda_tvar(2.6, .5), 1.8, "zluta", (x, 8.6, 0), zkos=.3) for x in (-6.6, 6.6)]
def kombo(): return [deska([(0, -9), (1.8, -5.4), (3.4, 1.6), (4.4, 9), (.8, 5.0), (-1.4, -1.6)], 3.4, b, (x, y, z), (0, 0, -8), zkos=.7) for x, y, z, b in ((-7.0, -1.0, 0, "zlata"), (-1.6, .4, -.6, "oranz"), (3.6, -1.0, -1.2, "cervena"))]
def kropeni():
    return [blok((1.6, -3.4, 0), (10.6, 10, 9), "modra", 1.4, vrch=(.88, .88)), blok((1.6, 2.2, 0), (10.4, 1.8, 9), "blankyt", .5)] + pas([(-3.4, -4.4), (-7.0, 1.8)], 2.8, "modra", 3) + [blok((-8.0, 3.8, 0), (5.4, 2.6, 5), "zlata", .6, rot=(0, 0, 32))] + pas([(6.0, .4), (9.6, -.6), (9.6, -4.6), (6.4, -6.4)], 2.0, "tmodra", 2.6) + pas([(-1.6, 2.6), (-.4, 7.4), (3.6, 7.4), (4.8, 2.6)], 2.0, "tmodra", 2.6) + [deska(mer(KAPKA, .20), 1.6, "blankyt", (x, y, 0), svetlost=.1) for x, y in ((-9.8, -.8), (-7.4, -3.6))]
def krumpac():
    return [deska([(-1.5, -12), (1.5, -12), (1.5, 6), (-1.5, 6)], 3.4, "drevo", (-1, 0, 0), (0, 0, -38)), deska([(-10, -.6), (-5, 3.0), (0, 4.4), (5, 3.0), (10, -.6), (5.6, 6.2), (0, 7.8), (-5.6, 6.2)], 3.6, "ocel", (0, -.6, 0), (0, 0, -38), .8), deska([(-2.4, 2.8), (2.4, 2.8), (2.4, 8.4), (-2.4, 8.4)], 5.4, "zlata", (-.2, -.4, 0), (0, 0, -38))]
def krystal():
    v = [hrot((x, -6.6, z), (x * .07, 1, -.05), l, s, b, pas=.62, zkos=.4) for x, z, l, s, b in ((0, 0, 16, 6.4, "fialova"), (-4.8, -.6, 11, 5.0, "tfialova"), (5.0, -.4, 12, 5.0, "tfialova"), (-2.4, -3.0, 7, 3.8, "ruzova"), (3.0, -3.2, 8, 4.0, "fialova"))]
    return v + [blok((0, -7.8, -.6), (17, 3.4, 9), "kamen", 1.1, vrch=(.86, .8))]
def meteor():
    r = (0, 0, -44)
    return [deska([(-5, -2), (5, -2), (6.4, 5), (4.0, 11.6), (2.4, 7.0), (0, 14.6), (-2.4, 7.6), (-4.4, 11.0), (-6.4, 4)], 4, "cervena", (-2, -2.4, 1), r), deska([(-3.6, -1), (3.6, -1), (4.2, 4), (2.2, 7), (0, 10.4), (-2.2, 6.4), (-4.2, 3.4)], 5.4, "zlata", (-2, -2.4, .6), r), deska(mer(kruh(6.4, 8), 1, -3.0, -3.4), 9, "hneda", (0, 0, -.6), zkos=1.6)] + [blok((x, y, -5.4), (l, 1.2, .9), "oranz", .2, rot=(0, 0, a), svetlost=.15) for x, y, l, a in ((-4.6, -1.6, 4.6, 40), (-1.6, -4.0, 4.4, -30), (-4.6, -5.6, 3.6, 10))]
def most():
    b = [(-9, -1.6), (-4.6, 1.8), (4.6, 1.8), (9, -1.6)]
    return pas(b, 2.0, "drevo", 9) + [blok((x, y, z), (1.6, 6.4, 1.6), "hneda", .3) for z in (-4.2, 4.2) for x, y in ((-9, 0), (-3.6, 3.8), (3.6, 3.8), (9, 0))] + [q for z in (-4.2, 4.2) for q in pas([(x, y + 4.6) for x, y in b], 1.5, "cervena", 1.6, z)] + [blok((0, -5.6, 0), (15, 1.8, 9), "modra", .5)] + [blok((x, -5.0, 0), (4.4, 4.4, 9.6), "kamen", 1.0) for x in (-8.6, 8.6)]
def omraceni():
    o = [(-1.4, -10), (7.4, 2.6), (1.8, 2.0), (4.4, 10), (-5.0, 10), (-7.2, -1.6), (-1.0, -.8)]
    return [vrstva(o, "oranz", 4.6), vrstva([(-.4, -6.6), (5.0, 1.2), (.2, .8), (2.6, 8.6), (-3.8, 8.6), (-5.6, -.2), (.4, .4)], "zluta", 6.4)]
def petka():
    v = []
    for s, b in ((-1, "oranz"), (1, "modra")):
        R = (0, 0, s * 14); x = s * 4.6
        v += [deska([(-3.8, -8), (3.8, -8), (4.4, 1), (-4.4, 1)], 5, b, (x, 0, 0), R, 1.0), deska([(-2.2, -2.4), (2.2, -2.4), (2.6, 0), (0, 1.4), (-2.6, 0)], 6.4, "krem", (x, -1.4, 0), R, .4)] + [deska([(-1.3, 0), (1.3, 0), (1.3, 3.2), (.6, 4.4), (-.6, 4.4), (-1.3, 3.2)], 4.4, b, (x + dx - s * .4, y, 0), R, .5) for dx, y in ((-3.0, .6), (0, 1.6), (3.0, .6))]
    return v + [blok((x, y, 0), (1.3, 3.0, 1.6), "zluta", .3, rot=(0, 0, a)) for x, y, a in ((0, 9.4, 0), (-3.4, 8.8, 26), (3.4, 8.8, -26))]
def plachty(): return [blok((-6.8, -.6, 0), (2.0, 20, 2.4), "drevo", .4), blok((-6.8, 9.8, 0), (3.2, 2.4, 3.6), "zlata", .6), deska([(-6, -2.8), (9.6, -2.8), (6.2, 2.6), (9.6, 8), (-6, 8)], 2.4, "ledova", zkos=.7)] + [k.presun((.2, 2.6, -1.8), None, .42) for k in vzduch()]
SIPKA = [(-3.4, -9), (3.4, -9), (3.4, .6), (8.8, .6), (0, 9.8), (-8.8, .6), (-3.4, .6)]
def posila(): return [vrstva(SIPKA, "tzelena", 4.6), vrstva([(-2, -7.4), (2, -7.4), (2, 2.0), (5.2, 2.0), (0, 7.4), (-5.2, 2.0), (-2, 2.0)], "limeta", 6.4)]
def sipka(): return [k.presun((0, 0, 0), np.diag([1.0, -1.0, -1.0])) for k in (vrstva(SIPKA, "oranz", 4.6), vrstva([(-2, -7.4), (2, -7.4), (2, 2.0), (5.2, 2.0), (0, 7.4), (-5.2, 2.0), (-2, 2.0)], "zluta", 6.4))]
def puda():
    return [blok((0, -5.8, 0), (11, 7, 9), "oranz", .9, vrch=(1.2, 1.2)), blok((0, -2.2, 0), (15, 2.6, 12), "cervena", .6), blok((0, -.8, 0), (12, 1.4, 9.4), "hneda", .4), blok((0, 2.0, 0), (1.6, 6, 1.6), "tzelena", .3)] + oba(deska([(0, 0), (3.4, -.4), (8.4, 3.0), (7.8, 6.4), (3.4, 5.4)], 2.2, "zelena", (0, 3.4, 0), (0, -12, 0), .6))
def ryba_():
    def r(b, s, x, y, z, m):
        t = [deska([(-6.4, 0), (-3, -3.6), (2, -4), (5, -1.4), (5, 1.4), (2, 4), (-3, 3.6)], 4, b, zkos=1.0), deska([(4.2, 0), (8.6, -4), (7.4, 0), (8.6, 4)], 2.2, b), deska([(-1.6, 3.2), (2.4, 3.4), (3.2, 6.2), (0, 5.4)], 1.8, b), blok((-.6, 0, 0), (1.8, 7.2, 4.6), s, .4), blok((-4.0, .8, -2.2), (1.7, 1.7, .8), "bila", .3, svetlost=.2), blok((-4.2, .8, -2.7), (.9, .9, .6), "obrys", .1)]
        return [k.presun((x, y, z), None, m) for k in t]
    return r("oranz", "bila", 1.0, 4.4, 1, .92) + r("modra", "blankyt", -1.4, -4.4, -1, .92) + [blok((-8.8, 7.4, 0), (1.8, 1.8, 1.6), "ledova", .4), blok((-7.0, 9.6, 0), (1.3, 1.3, 1.2), "ledova", .3)]
def sednout(): return [blok((0, 4.6, 0), (17, 4.4, 13), "modra", 1.3), blok((0, 1.8, 0), (15.4, 1.8, 11.6), "zlata", .5)] + [spoj((x * .8, 1.6, z), (x, -9.4, z * 1.15), 2.4, 2.4, "drevo") for x in (-6.6, 6.6) for z in (-3.8, 3.8)] + [blok((0, -4.6, -4.2), (13, 1.6, 1.6), "hneda", .3)]
def strasak():
    return [blok((0, -1.4, 0), (11, 9.4, 8), "slama", 1.5), blok((0, 4.0, 0), (19, 2.0, 12), "hneda", .6), blok((0, 7.4, 0), (10.4, 6.6, 7.6), "drevo", 1.2, vrch=(.82, .82)), blok((0, 5.4, 0), (10.8, 2.0, 8.2), "zelena", .4)] + oba(deska([(-1.4, -1.2), (1.4, -1.2), (0, 1.6)], 1.2, "obrys", (2.6, .4, -4.2), zkos=.15)) + [blok((x, -3.6 + abs(x) * .16, -4.2), (1.6, .9, .8), "obrys", .1) for x in (-2.8, -1.0, 1.0, 2.8)] + [
        deska([(0, 0), (-5, 3), (-5, -3)], 2.6, "cervena", (0, -8, -1)), deska([(0, 0), (5, -3), (5, 3)], 2.6, "cervena", (0, -8, -1)), blok((0, -8, -1.4), (2.2, 2.2, 3), "zlata", .4)] + [blok((x, -2.4, 1), (1.5, l, 2), "zlata", .3, rot=(0, 0, a)) for x, l, a in ((-6.4, 8, 10), (6.4, 8, -10), (-7.8, 6, 20), (7.8, 6, -20))]
def tanec(): return [deska(mer(kruh(3.6, 8, .8), 1, x, y), 3.6, b, zkos=.8) for x, y, b in ((-5.4, -6.6, "modra"), (5.0, -4.6, "modra"))] + [blok((-2.6, 0, 0), (1.9, 13, 2.4), "tmodra", .4), blok((7.8, 2, 0), (1.9, 13, 2.4), "tmodra", .4), deska([(-3.5, 4.0), (8.7, 6.2), (8.7, 10.2), (-3.5, 8.0)], 3.4, "blankyt")]
def dyne(): return [blok((x, -1.6, z), (w, h, 10), "oranz", 1.8, svetlost=s) for x, z, w, h, s in ((-5.6, 1, 6.4, 11, -.05), (5.6, 1, 6.4, 11, -.05), (0, -.6, 7.4, 13, .04))] + [blok((.6, 7.0, 0), (2.6, 5.4, 2.8), "tzelena", .5, rot=(0, 0, -16)), deska([(0, 0), (-3, -1.4), (-6.8, .8), (-4.4, 3.0), (-1, 2.4)], 1.8, "zelena", (-.6, 5.6, -2))]
def hvezda_ovoce(): return [vrstva(hvezda_tvar(10.4, .56), "tzelena", 4.6), vrstva(hvezda_tvar(8.6, .56), "limeta", 6.0), vrstva(hvezda_tvar(5.8, .56), "zluta", 7.2)] + [blok((math.sin(i * 1.2566) * 2.8, math.cos(i * 1.2566) * 2.8, -3.9), (.9, 2.0, .7), "hneda", .15, rot=(0, 0, -72 * i)) for i in range(5)]
def kukurice():
    r = -18; v = [deska([(-3, -7), (3, -7), (4, 0), (3, 8), (1.2, 10.4), (-1.2, 10.4), (-3, 8), (-4, 0)], 5.6, "zlata", rot=(0, 0, r), zkos=1.1)]
    a = math.radians(r)
    for i in range(6):
        for x in (-2.3, 0, 2.3):
            y = -2.6 + i * 2.2 + (.5 if x == 0 else 0)
            v.append(blok((x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), -2.9), (1.8, 1.7, 1.2), "zluta", .35, rot=(0, 0, r)))
    return v + [deska([(-1, -11), (1.4, -10), (2.0, -4), (-2.6, 3.4), (-6.0, 0), (-5, -6)], 7.2, "zelena", (-1.4, 0, -.4), (0, 0, r)), deska([(-1.4, -10), (1, -11), (5, -6), (6.0, -1), (3.0, 1.6), (-1.0, -4)], 7.8, "tzelena", (0, 0, -.4), (0, 0, r))]
def meloun():
    r = (0, 0, 12); v = [deska([(-9.4, -4.2), (-6.6, -8.2), (6.6, -8.2), (9.4, -4.2), (0, 9.6)], 5, "tzelena", rot=r), deska([(-8.4, -4.2), (-5.8, -6.6), (5.8, -6.6), (8.4, -4.2), (0, 9.4)], 5.6, "krem", rot=r, zkos=.4), deska([(-7.4, -3.4), (-5.0, -5.2), (5.0, -5.2), (7.4, -3.4), (0, 9.2)], 6.4, "maso", rot=r)]
    return v + [blok((x, y, -3.5), (1.0, 1.8, .7), "obrys", .2, rot=r) for x, y in ((-2.8, -2.4), (.6, -2.8), (3.6, -1.6), (-1.6, 1.4), (1.4, 1.8), (-.6, 4.8))]
def susenka():
    k = kruh(9.4, 12)
    i = max(range(12), key=lambda j: k[j][0] + k[j][1]); k[i] = (3.2, 3.6)
    return [vrstva(k, "drevo", 4.4), vrstva([(x * .9, y * .9) for x, y in k], "susenka", 5.8)] + [blok((x, y, -3.2), (2.6, 2.6, 1.6), b, .5, rot=(0, 0, a)) for x, y, b, a in ((-4.8, 3.8, "cervena", 20), (0, 6.0, "modra", 45), (-5.6, -2.0, "zelena", 10), (-.6, .2, "bila", 35), (4.8, -1.2, "fialova", 15), (-1.6, -5.4, "blankyt", 40), (3.4, -5.6, "oranz", 25))]


IKONY.clear()
IKONY.update(Arena=arena, Beh=beh, Chovna=chovna, Dojo=dojo, Domu=domu, Hrad=hrad, Hvezda=hvezda_i, Jasot=jasot, Kombo=kombo, Kropeni=kropeni, Krumpac=krumpac, Krystal=krystal, Meteor=meteor, Most=most, Omraceni=omraceni, Petka=petka,
             Plachty=plachty, Posila=posila, Puda=puda, Ryba=ryba_, Sednout=sednout, Sipka=sipka, Strasak=strasak, Tanec=tanec, dyne=dyne, hvezda_ovoce=hvezda_ovoce, kukurice=kukurice, meloun=meloun, susenka=susenka)
if __name__ == "__main__":
    I.main()
