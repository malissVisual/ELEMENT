"""Ikony UI ze stejne stavebnice jako mazlicci (bloky.py): tluste seriznute desky, plne barvy, tmavy obrys.
  blender -b --factory-startup -P tools/blender/pevni/ikony.py -- [vse | Ohen Zlato ...]   -> art/ui-bloky/ikony/<Jmeno>.png (256 x 256)
Osy: x doprava, y nahoru, divak na -z (kusy se proto pri vykresleni zrcadli). Ikona se vejde asi do +-10."""
import math, os, sys
import bpy
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import mazlici as M, bloky as B
from bloky import blok, deska, hrot, spoj, oba

KOREN = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(KOREN, "art", "ui-bloky", "ikony")
V = 512
BARVY = {"cervena": 0xF0402A, "oranz": 0xFF7A1E, "zlata": 0xFFB81C, "zluta": 0xFFE04A, "modra": 0x1E8CF0, "tmodra": 0x1457B8, "blankyt": 0x6FD0FF, "bila": 0xFFFFFF, "ledova": 0xD6F0FF,
         "zelena": 0x4CBF2E, "tzelena": 0x2C8A2A, "limeta": 0xA6EE3C, "drevo": 0xA8602C, "tdrevo": 0x6E3A1E, "krem": 0xFFE9BE, "ocel": 0xC4D2E6, "tocel": 0x7488A8, "fialova": 0x9A4CF0, "tfialova": 0x5E2AB4,
         "ruzova": 0xFF6FA8, "obrys": 0x1E1030, "kamen": 0x8A96AC}


def kruh(r, n=12, y=1.0):
    return [(r * math.cos(2 * math.pi * (i + .5) / n), y * r * math.sin(2 * math.pi * (i + .5) / n)) for i in range(n)]


def mer(o, m, dx=0, dy=0):
    return [(x * m + dx, y * m + dy) for x, y in o]


def vrstva(o, barva, tl=3, z=0.0, **k):
    return deska(o, tl, barva, (0, 0, z), **k)


def tlapka(m, dy, z, barva):
    return [deska([(-3, -3.4), (3, -3.4), (4, -1), (1.8, 1.6), (-1.8, 1.6), (-4, -1)], 1.8 , barva, (0, dy - 1.4 * m, z)) if m == 1 else deska(mer([(-3, -3.4), (3, -3.4), (4, -1), (1.8, 1.6), (-1.8, 1.6), (-4, -1)], m), 1.8, barva, (0, dy - 1.4 * m, z))] + [
        deska(mer([(-1.1, -1.3), (1.1, -1.3), (1.3, .6), (0, 1.7), (-1.3, .6)], m), 1.8, barva, (x * m, dy + y * m, z), (0, 0, a)) for x, y, a in ((-4.6, 1.2, 24), (-1.7, 3.6, 8), (1.7, 3.6, -8), (4.6, 1.2, -24))]


OHEN = [(-5, -9), (5, -9), (8.4, -4), (7.4, 3.4), (4.6, .6), (2.8, 9.8), (-2.6, 5.0), (-5.0, 7.2), (-8.2, -.6), (-8, -5)]
OHEN2 = [(-3, -8), (3, -8), (4.8, -4.6), (3.6, -.4), (2.0, -1.4), (.6, 3.6), (-2.6, .2), (-4.8, -4.4)]
def ohen(): return [vrstva(OHEN, "cervena", 5), vrstva(mer(OHEN, .80, 0, -1.2), "oranz", 6.2, svetlost=.05), vrstva(OHEN2, "zluta", 7.6, svetlost=.08)]
KAPKA = [(-4.6, -9), (4.6, -9), (8, -5.4), (8, -1), (0, 10), (-8, -1), (-8, -5.4)]
def voda(): return [vrstva(KAPKA, "tmodra", 5), vrstva(mer(KAPKA, .82, 0, -.6), "modra", 6.4, svetlost=.06), vrstva([(-4.8, -5.4), (-2.4, -6.8), (-2.0, -1.4), (-3.6, 1.0), (-4.8, -.8)], "blankyt", 8, svetlost=.2)]
LIST = [(-1.6, -8), (1.6, -8), (7, -3), (7.4, 2.4), (0, 10), (-7.4, 2.4), (-7, -3)]
def zeme():
    r = (0, 0, -24)
    return [deska(LIST, 5, "tzelena", rot=r), deska(mer(LIST, .84, 0, .2), 6.2, "zelena", rot=r, svetlost=.05), deska([(-.8, -11.4), (.8, -11.4), (.7, 6.4), (-.7, 6.4)], 7.6, "limeta", rot=r)] + [
        deska([(0, y), (s * 4.6, y + 3.0), (s * 4.6, y + 4.6), (0, y + 1.7)][::s], 7.2, "limeta", rot=r) for y in (-5.4, -1.2) for s in (1, -1)]
def pas(body, w, barva, tl, z=0):
    ven = []
    for a, b in zip(body[:-1], body[1:]):
        ven.append(spoj((*a, z), (*b, z), w, tl, barva, presah=.30))
    return ven
def vzduch():
    return pas([(-9.6, 3.0), (3.4, 3.0), (6.8, 5.0), (6.4, 8.4), (3.0, 9.2), (1.0, 7.2)], 3.0, "ledova", 4.4) + pas([(-7.0, -1.4), (7.0, -1.4), (9.6, -3.8), (8.4, -7.0), (5.0, -6.6)], 3.0, "blankyt", 4.8) + pas([(-9.0, -5.8), (-.2, -5.8), (1.6, -8.0), (-.4, -9.6)], 2.8, "ledova", 4.4)


def zlato(): return [vrstva(kruh(9.8, 10), "oranz", 4.6), vrstva(kruh(9.0, 10), "zlata", 5.6), vrstva(kruh(6.9, 10), "oranz", 6.0, svetlost=-.02)] + tlapka(1.08, -.2, -3.0, "zluta")
def gemy():
    o = [(-5.4, 7.6), (-9.8, 2.6), (0, -9.4), (9.8, 2.6), (5.4, 7.6)]
    return [vrstva(o, "tmodra", 5), deska([(-9, 2.4), (-3.4, 2.4), (0, -8.2)][::-1], 6.4, "modra", svetlost=-.05, zkos=.3), deska([(-3.2, 2.4), (0, -8.2), (3.2, 2.4)], 7.4, "blankyt", zkos=.3, svetlost=.1), deska([(3.4, 2.4), (0, -8.2), (9, 2.4)], 6.4, "modra", zkos=.3, svetlost=.1),
            deska([(-8.4, 3.0), (-3.4, 3.0), (-4.8, 7.0)], 6.4, "blankyt", zkos=.3), deska([(-3.2, 3.0), (3.2, 3.0), (4.4, 7.0), (-4.4, 7.0)], 7.4, "ledova", zkos=.3, svetlost=.1), deska([(3.4, 3.0), (8.4, 3.0), (4.8, 7.0)], 6.4, "blankyt", zkos=.3, svetlost=.12)]
def bobule():
    o = [(-2, -9.6), (2, -9.6), (7.4, -2.4), (8.2, 3.2), (5, 6), (-5, 6), (-8.2, 3.2), (-7.4, -2.4)]
    return [vrstva(o, "cervena", 6.4, zkos=1.6)] + [blok((x, y, -3.4), (1.2, 1.9, .9), "zluta", .2) for x, y in ((-4.4, 1.4), (0, 1.0), (4.4, 1.4), (-2.6, -2.8), (2.6, -2.8), (0, -6.4))] + [
        deska([(-7.6, 5.4), (-3.4, 3.2), (0, 5.0), (3.4, 3.2), (7.6, 5.4), (3.6, 8.2), (-3.6, 8.2)], 8, "zelena"), blok((.6, 9.2, 0), (2.0, 3.4, 2.4), "tzelena", .4, rot=(0, 0, -14))]


def mec(uhel, cepel, z):
    R = lambda o, tl, b, **k: deska(o, tl, b, (0, .6, z), (0, 0, uhel), **k)
    return [R([(-1.7, -3.4), (1.7, -3.4), (1.7, 8.2), (0, 11), (-1.7, 8.2)], 2.6, cepel, zkos=.8), R([(-4.2, -5), (4.2, -5), (3.6, -3.0), (-3.6, -3.0)], 3.6, "zlata"), R([(-1.0, -9), (1.0, -9), (1.0, -5), (-1.0, -5)], 2.6, "tdrevo"), R(mer(kruh(1.8, 8), 1, 0, -10), 3.2, "zlata")]
def souboj(): return mec(42, "blankyt", 1.6) + mec(-42, "ocel", -2.0)
def build():
    return [deska([(-1.7, -11), (1.7, -11), (1.5, 6), (-1.5, 6)], 3.6, "drevo", rot=(0, 0, 32), stred=(1, -1, 0)), blok((-2.9, 5.2, 0), (13.4, 6.4, 6.4), "ocel", 1.2, rot=(0, 0, 32)), blok((-8.0, 2.0, 0), (3.2, 7.6, 7.6), "tocel", 1.0, rot=(0, 0, 32)), deska([(-1.9, -11.2), (1.9, -11.2), (1.9, -7.4), (-1.9, -7.4)], 4.6, "cervena", rot=(0, 0, 32), stred=(1, -1, 0))]
def obchod():
    v = [blok((0, -4.4, 0), (15, 9.4, 9), "krem", .8), blok((3.4, -5.0, -4.8), (4.8, 8.0, 1), "drevo", .3), blok((-3.6, -3.6, -4.8), (5.6, 4.6, 1), "blankyt", .3), blok((0, -9.6, -.4), (17.4, 1.8, 10.6), "kamen", .4)]
    return v + [blok((-7.4 + i * 3.7, 4.0, -1.4), (3.7, 7.4, 12.4), "cervena" if i % 2 == 0 else "bila", .5, vrch=(1, .62), posun_vrchu=(0, 1.6)) for i in range(5)] + [blok((0, 8.2, .4), (18.4, 1.8, 7.6), "zlata", .4)]
def farma():
    o = [(-1, -10.4), (1, -10.4), (4.6, -1), (4.8, 3.2), (2.8, 5.0), (-2.8, 5.0), (-4.8, 3.2), (-4.6, -1)]
    r = (0, 0, -28)
    return [deska(o, 6, "oranz", (-1, -1, 0), r, 1.4)] + [deska([(-3.6, y), (.8, y), (.8, y + 1.0), (-3.6, y + 1.0)], 7, "zlata", (-1, -1, 0), r, .2) for y in (1.6, -1.6)] + [
        deska([(-1.3, 0), (1.3, 0), (2.2, 5), (0, 8.4), (-2.2, 5)], 3.0, b, (1.0, 3.2, z), (0, 0, -28 + a)) for a, b, z in ((34, "tzelena", .6), (-34, "tzelena", .6), (0, "zelena", -.8))]
def hnizdo():
    o = [(-3.6, -7), (3.6, -7), (6.6, -2.6), (6.0, 3.4), (2.8, 8.6), (-2.8, 8.6), (-6.0, 3.4), (-6.6, -2.6)]
    v = [deska(mer(o, 1, 0, 1.6), 8, "fialova", zkos=2.0)] + [deska(mer(kruh(1.7, 6), m, x, y), 9.2, "zluta", zkos=.3) for x, y, m in ((-2.6, 5.4, 1), (3.0, 3.0, 1.15), (-1.4, 0.4, .8))]
    return v + [blok((x, y, z), (l, 2.6, 3.0), b, .6, rot=(0, 0, a)) for x, y, z, l, b, a in ((0, -7.6, -4.6, 17, "drevo", 0), (-4.6, -5.0, -5.0, 10, "tdrevo", -16), (4.8, -4.8, -5.2, 10, "drevo", 15), (0, -9.6, -3.0, 13, "tdrevo", 0), (0, -6, 3, 18, "tdrevo", 0))]
def listek():
    o = [(-10, -5.6), (10, -5.6), (10, -2), (8.2, 0), (10, 2), (10, 5.6), (-10, 5.6), (-10, 2), (-8.2, 0), (-10, -2)]; r = (0, 0, 20)
    hv = [(math.sin(i * math.pi / 5) * (3.9 if i % 2 == 0 else 1.9), math.cos(i * math.pi / 5) * (3.9 if i % 2 == 0 else 1.9)) for i in range(10)][::-1]
    return [deska(o, 3.6, "fialova", rot=r), deska([(-6.6, -4), (6.6, -4), (6.6, 4), (-6.6, 4)], 4.4, "tfialova", rot=r), deska(hv, 6.0, "zluta", rot=r, zkos=.35)]
def kniha():
    r = (0, -14, 0)
    return [blok((.8, 0, 0), (14, 18, 5.0), "krem", .4, rot=r), blok((0, 0, -3.0), (15.6, 19.6, 1.8), "cervena", .6, rot=r), blok((1.6, 0, 3.0), (15.6, 19.6, 1.8), "cervena", .6, rot=r), blok((-7.2, 0, 1.0), (2.4, 19.6, 7.0), "cervena", .7, rot=r)] + [
        blok((x, y, -3.8), (3.4, 3.4, 1.4), "zlata", .5, rot=r) for x in (6.2,) for y in (-8, 8)] + [deska([(-3.6, 0), (0, -4.6), (3.6, 0), (0, 4.6)], 2.6, "zlata", (.6, 0, -4), r), deska([(-2.1, 0), (0, -2.8), (2.1, 0), (0, 2.8)], 3.4, "blankyt", (.6, 0, -4.2), r, svetlost=.1)]
SRDCE = [(0, -9), (8.8, -.8), (9.2, 4), (6.2, 7.6), (2.6, 7.6), (0, 4.8), (-2.6, 7.6), (-6.2, 7.6), (-9.2, 4), (-8.8, -.8)]
def krizeni():
    return [deska([(0.2, -9), (8.8, -.8), (9.2, 4), (6.2, 7.6), (2.6, 7.6), (.2, 4.8), (1.8, 1.6), (-1.0, -1.4), (1.6, -4.4)], 6, "modra", (.6, 0, 0)), deska([(-.2, -9), (1.2, -4.4), (-1.4, -1.4), (1.4, 1.6), (-.2, 4.8), (-2.6, 7.6), (-6.2, 7.6), (-9.2, 4), (-8.8, -.8)], 6, "oranz", (-.6, 0, 0)),
            blok((-5.0, 4.4, -3.2), (3.0, 2.0, 1), "zluta", .3, rot=(0, 0, 30)), blok((5.6, 4.6, -3.2), (3.0, 2.0, 1), "blankyt", .3, rot=(0, 0, -30), svetlost=.15)]
def lek():
    o = [(-3.2, -9.4), (3.2, -9.4), (3.2, -3.2), (9.4, -3.2), (9.4, 3.2), (3.2, 3.2), (3.2, 9.4), (-3.2, 9.4), (-3.2, 3.2), (-9.4, 3.2), (-9.4, -3.2), (-3.2, -3.2)]
    return [vrstva(o, "tzelena", 5, zkos=.8), vrstva([(x - .8 * (1 if x > 0 else -1), y - .8 * (1 if y > 0 else -1)) for x, y in o], "zelena", 6.2, zkos=.4, svetlost=.05), vrstva(mer(SRDCE, .42), "bila", 8)]
def cas():
    return [blok((0, 9.0, 0), (14, 2.6, 8), "zlata", .6), blok((0, -9.0, 0), (14, 2.6, 8), "zlata", .6), deska([(-5, -8), (5, -8), (5, -5), (1.2, 0), (5, 5), (5, 8), (-5, 8), (-5, 5), (-1.2, 0), (-5, -5)], 5, "ledova"), deska([(-4, -7.6), (4, -7.6), (3.4, -5.0), (0, -2.8), (-3.4, -5.0)], 6.2, "oranz"), deska([(-3.4, 4.8), (0, .8), (3.4, 4.8)], 6.2, "oranz")] + oba(blok((6.0, 0, 0), (1.8, 16, 2.6), "drevo", .4))
def zamek():
    return pas([(-4.6, 0), (-4.6, 5.8), (-2.2, 8.6), (2.2, 8.6), (4.6, 5.8), (4.6, 0)], 2.8, "ocel", 3.4) + [blok((0, -3.8, 0), (15.6, 11.6, 6.4), "zlata", 1.4), deska(mer(kruh(2.4, 8), 1, 0, -2.6), 8, "obrys", zkos=.2), blok((0, -5.8, -3.6), (2.0, 4.6, 1), "obrys", .2)]
def koruna():
    return [deska([(-8, -6), (8, -6), (9.8, 5.4), (4.8, .8), (0, 8.6), (-4.8, .8), (-9.8, 5.4)], 5.4, "zlata"), blok((0, -6.6, 0), (17.6, 3.6, 7), "oranz", .7)] + [deska(mer(kruh(1.7, 8), 1, x, y), 6.4, "zluta", zkos=.4) for x, y in ((-9.8, 6.4), (0, 9.4), (9.8, 6.4))] + [deska([(-2.4, -1.4), (0, -4.2), (2.4, -1.4), (0, 1.6)], 7.4, "cervena"), *oba(deska([(3.8, -2.6), (5.2, -4.2), (6.6, -2.6), (5.2, -1.0)], 6.6, "blankyt"))]
def stit(): 
    o = [(0, -10), (7.4, -4), (8.6, 6), (0, 9.4), (-8.6, 6), (-7.4, -4)]
    return [vrstva(o, "zlata", 5), vrstva(mer(o, .78), "modra", 6.4), deska([(0, -7.6), (5.8, -3), (6.6, 4.6), (0, 7.2)], 7.0, "blankyt", zkos=.4)]
def fajfka(): return pas([(-7.6, .2), (-2.4, -5.6), (8, 6.4)], 4.6, "limeta", 5)
def mapa():
    return [blok((-6.4, 0, 0), (6.6, 15, 1.8), "krem", .4, rot=(0, 24, 0)), blok((0, 0, 0), (6.8, 15, 1.8), "krem", .4, rot=(0, -24, 0), svetlost=-.1), blok((6.4, 0, 0), (6.6, 15, 1.8), "krem", .4, rot=(0, 24, 0)), deska([(-3, -3), (2, -4), (3, 1), (-1, 3)], 1.2, "zelena", (-6.2, 1, -1.6), (0, 24, 0)), deska([(0, -6), (4, 1), (4, 4.4), (2, 6.4), (-2, 6.4), (-4, 4.4), (-4, 1)], 3, "cervena", (3.2, 3.4, -4)), deska(kruh(1.6, 8), 4, "bila", (3.2, 6.6, -4.4), zkos=.2)]
def ukol():
    return [blok((0, 0, 0), (13.4, 17, 2.4), "krem", .5), blok((0, 9, -.4), (16.4, 3.4, 4.6), "drevo", .8), blok((0, -9, -.4), (16.4, 3.4, 4.6), "drevo", .8), blok((0, 1.6, -1.8), (2.8, 7.4, 1.6), "cervena", .4), blok((0, -4.2, -1.8), (2.8, 2.6, 1.6), "cervena", .4)]
def mavani():
    return [deska([(-4.4, -6), (3.6, -6), (5.2, -1), (4.6, 3), (-4.6, 3), (-5.4, -1)], 4.6, "zlata", zkos=1.0), blok((-.4, -8.4, 0), (8.4, 3.6, 5.6), "modra", .6)] + [blok((x, y, 0), (2.3, h, 4), "zlata", .6, rot=(0, 0, a), svetlost=.02) for x, y, h, a in ((-4.2, 5.6, 7.4, 8), (-1.5, 6.8, 8.4, 2), (1.3, 6.4, 8.0, -4), (4.0, 5.0, 7.0, -11))] + [blok((6.8, -.4, -.2), (2.6, 7.4, 4), "zlata", .6, rot=(0, 0, -42))]
def pristav():
    return [deska([(-7.4, -8.6), (6, -8.6), (9.6, -3.4), (-10, -3.4)], 7, "drevo", zkos=.8), blok((0, -3.4, 0), (20, 1.8, 7.8), "tdrevo", .4), blok((-.6, 3.6, 0), (1.4, 14, 1.4), "tdrevo", .2), deska([(.4, -1.8), (8.4, -1.8), (.4, 9.4)], 2, "cervena"), deska([(-1.6, -1.8), (-1.6, 7.6), (-7.6, -1.8)], 2, "krem")]
def najit(): return pas([(3.4, -3.4), (8.4, -8.6)], 3.8, "drevo", 4) + [deska(mer(kruh(7.4, 10), 1, -2, 2), 4, "zlata"), deska(mer(kruh(5.4, 10), 1, -2, 2), 5, "blankyt", svetlost=.1), blok((-4, 4.6, -2.8), (3.4, 1.6, .8), "bila", .2, rot=(0, 0, 40), svetlost=.2)]


IKONY = dict(Ohen=ohen, Voda=voda, Zeme=zeme, Vzduch=vzduch, Zlato=zlato, Gemy=gemy, bobule=bobule, Souboj=souboj, Build=build, Obchod=obchod, Farma=farma, Hnizdo=hnizdo, Listek=listek, Kniha=kniha, Krizeni=krizeni, Lek=lek,
             Cas=cas, Zamek=zamek, Koruna=koruna, Stit=stit, Fajfka=fajfka, Mapa=mapa, Ukol=ukol, Mavani=mavani, Pristav=pristav, Najit=najit)


def scena():
    """Stejne svetlo pro ikony i mazlicky v oknech (pevni/fotky.py)."""
    sc = bpy.context.scene
    for dd, e, c in (((-.7, .9, 1.3), 3.3, (1, .97, .92)), ((1, .6, .3), 1.1, (.86, .90, 1)), ((.2, -1, .8), 1.4, (1, .92, .80))):
        l = bpy.data.lights.new("l", "SUN"); l.energy, l.color, l.angle = e, c, .15
        o = bpy.data.objects.new("l", l); o.rotation_euler = Vector(dd).to_track_quat("Z", "Y").to_euler(); sc.collection.objects.link(o)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    b = w.node_tree.nodes["Background"]; b.inputs[0].default_value, b.inputs[1].default_value = (.92, .90, 1, 1), .75
    sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.use_denoising = True
    p = bpy.context.preferences.addons["cycles"].preferences
    for ty in ("OPTIX", "CUDA"):
        try:
            p.compute_device_type = ty; p.get_devices()
            for x in p.devices: x.use = x.type == ty
            sc.cycles.device = "GPU"; break
        except Exception:
            pass
    sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = V; sc.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.lens, cam.data.clip_end = 90, 5000
    return cam


def zamer(cam, objekty, smer, okraj=.90):
    """Kamera ze smeru (osy Blenderu) tak, aby se objekty vesly presne do snimku."""
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ q.co for o in objekty for q in o.data.vertices]
    d = Vector(smer).normalized(); R = (-d).to_track_quat("-Z", "Y"); cam.rotation_euler = R.to_euler()
    Ri = R.to_matrix().inverted(); loc = [Ri @ p for p in pts]; t = .5 * 36 / cam.data.lens; cx = cy = 0
    for _ in range(25):
        D = max(p.z + max(abs(p.x - cx), abs(p.y - cy)) / (t * okraj) for p in loc)
        xs = [(p.x - cx) / (D - p.z) for p in loc]; ys = [(p.y - cy) / (D - p.z) for p in loc]
        cx += (max(xs) + min(xs)) / 2 * D * .8; cy += (max(ys) + min(ys)) / 2 * D * .8
    cam.location = R.to_matrix() @ Vector((cx, cy, D))


def obtahni(cesta, sirka, cil):
    """Tmavy obrys kolem cele siluety a zmenseni."""
    im = bpy.data.images.load(cesta); n = im.size[0]
    A = np.array(im.pixels[:], np.float32).reshape(n, n, 4); a = A[..., 3]
    r = max(1, round(sirka * n)); o = np.zeros_like(a)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            m = min(1.0, r + .5 - math.hypot(dx, dy))
            if m > 0:
                o = np.maximum(o, np.roll(a, (dy, dx), (0, 1)) * m)
    tma = np.array([.075, .045, .15], np.float32)
    ven = np.zeros_like(A); ven[..., 3] = a + o * (1 - a)
    ven[..., :3] = (A[..., :3] * a[..., None] + tma * (o * (1 - a))[..., None]) / np.maximum(ven[..., 3:], 1e-6)
    k = n // cil; q = ven.reshape(cil, k, cil, k, 4); w = q[..., 3:]
    al = w.mean((1, 3)); rgb = (q[..., :3] * w).sum((1, 3)) / np.maximum(w.sum((1, 3)), 1e-6)
    j = bpy.data.images.new("v", cil, cil, alpha=True); j.pixels = np.concatenate([rgb, al], -1).astype(np.float32).ravel()
    j.filepath_raw, j.file_format = cesta, "PNG"; j.save(); bpy.data.images.remove(im); bpy.data.images.remove(j)


def main():
    os.makedirs(OUT, exist_ok=True)
    co = [a for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else ["vse"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.P = B.Paleta(os.path.join(bpy.app.tempdir, "p.png"), BARVY)
    mat = M.material(B.P.obraz, .5); cam = scena(); sb = bpy.context.scene.collection
    for jm, f in IKONY.items():
        if "vse" in co or jm in co:
            ob = M.objekt(jm, [k.zrcadlo() for k in f()], (0, 0, 0), 1, mat, sb)
            zamer(cam, [ob], (.24, 1, .22), .86)
            c = os.path.join(OUT, jm + ".png"); bpy.context.scene.render.filepath = c
            bpy.ops.render.render(write_still=True); obtahni(c, .017, 256); bpy.data.objects.remove(ob); print("IKONA", jm, flush=True)


if __name__ == "__main__":
    main()
