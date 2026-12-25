"""Zephyrl ve stylu bloku: 1 vetrne ptace, 2 rozpustile mlade s chocholkou, 3 stihly dravec, 4 nebesky orel v korune.
  blender -b --factory-startup -P tools/blender/pevni/zephyrl.py -- [bez-exportu] [faze=1,4] [snimky=detail]"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba
from mossback import zobak, vicka, hranol, osmiuhelnik

MERA = {1: 0.0705, 2: 0.0800, 3: 0.0780, 4: 0.0965}
BARVY = {"telo": 0xA9E4FF, "tmava": 0x5BB4F2, "bricho": 0xFFFFFF, "zobak": 0xFFB020, "tzobak": 0xE8801A, "kost": 0xFFB020, "modra": 0x3C7BEA, "bila": 0xFFFFFF, "obrys": 0x1E1030, "tvar": 0xFF9FB4,
         "azur": 0x2E9DF2, "tazur": 0x1B69D0, "tyrk": 0x8FF0FF, "kral": 0x2B5CDE, "tkral": 0x1B3796, "svkral": 0x5AA8FF, "noc": 0x26358F, "tnoc": 0x171F5E, "zlata": 0xFFC233, "tzlata": 0xDE8A1C, "zare": 0x5CFFF4, "drap": 0x2C2346, "seda": 0xB4D2FF}

ZAD = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float)  # deska v rezu z boku: mistni x = dozadu
PERO = [(-.27, 0), (.27, 0), (.5, .72), (-.06, 1), (-.5, .60)]
SPICKA = [(-.53, .64), (.50, .64), (.53, .74), (-.06, 1.05)]


def pero(k, R, koren, uhel, l, w, barva, tl, dz=0.0, spicka=None, strana=1, zkos=None):
    """Pero v rovine (x, y) otocene R kolem bodu k: koren (x, y), uhel od mistniho +x, delka, sirka; dz = vrstva. strana obraci sikmy konec."""
    u = np.radians(uhel)
    s, q = np.array([np.cos(u), np.sin(u)]), np.array([-np.sin(u), np.cos(u)]) * strana
    body = lambda o: [tuple(np.array(koren, float) + s * b * l + q * a * w) for a, b in o]
    st = np.array(k, float) + R @ np.array([0, 0, dz], float)
    return [deska(body(PERO), tl, barva, st, R=R, zkos=zkos)] + ([deska(body(SPICKA), tl * 1.35, spicka, st, R=R, zkos=tl * .2)] if spicka else [])


def konec(k, R, koren, uhel, l, w, tl, dz=0.0, strana=1):
    """Svitici konec pera (Glow): jen jedna plocha barva, bez zkoseni."""
    u = np.radians(uhel)
    s, q = np.array([np.cos(u), np.sin(u)]), np.array([-np.sin(u), np.cos(u)]) * strana
    return deska([tuple(np.array(koren, float) + s * b * l + q * a * w) for a, b in ((-.53, .68), (.52, .68), (.54, .75), (-.06, 1.10))], tl * 1.5, "zare", np.array(k, float) + R @ np.array([0, 0, dz], float), R=R, zkos=0, svetlost=.25)


def kosti(k, R, body, sirky, barva, dz=0.0):
    p = [np.array(k, float) + R @ np.array([x, y, dz], float) for x, y in body]
    return [spoj(a, b, s, s * .9, barva, konec=t / s, presah=.25) for a, b, s, t in zip(p[:-1], p[1:], sirky[:-1], sirky[1:])]


def podel(body, t):
    """Bod na lomene care, t = 0..1 (podle poradi clanku)."""
    n = len(body) - 1
    i = min(int(t * n), n - 1)
    f = t * n - i
    return tuple(np.array(body[i], float) * (1 - f) + np.array(body[i + 1], float) * f)


def ptaci_noha(x, z, h, s, stehno, holen="zobak", drap="drap", tz=0.0, sirka=2.6, podil=.52):
    """Prava ptaci noha: silne stehno v barve tela, tenky behak, tri prsty dopredu a jeden dozadu."""
    ky = h * podil
    ven = [spoj((x, h, z + tz), (x, ky, z), s * sirka, s * sirka * 1.15, stehno, konec=.62, presah=.1), spoj((x, ky, z), (x, s * .5, z), s * 1.15, s * 1.15, holen, presah=0), blok((x, s * .45, z), (s * 1.7, s * .9, s * 1.8), holen, vrch=(.8, .8))]
    for a, l in ((-30, 1), (0, 1.15), (30, 1), (180, .7)):
        u = np.radians(a)
        d = np.array([-np.sin(u), 0, -np.cos(u)])
        c = np.array([x, 0, z], float)
        ven.append(blok(c + d * s * 1.5 * l + np.array([0, s * .36, 0]), (s * .85, s * .72, s * 2.2 * l), holen, rot=(0, a, 0)))
        ven.append(blok(c + d * s * (1.5 * l + 1.1 * l + .3) + np.array([0, s * .30, 0]), (s * .55, s * .6, s * .9), drap, 0, rot=(0, a, 0), vrch=(.7, .5), posun_vrchu=(0, .15 * s)))
    return ven


def baby():
    d = {}
    d["Body"] = ((0, 5.4, 1), [blok((0, 5.6, 1), (8.0, 6.4, 7.8), "telo", 1.4, vrch=(.86, .86)), blok((0, 5.2, -2.8), (5.6, 5.0, 1.6), "bricho", .5, vrch=(.86, 1))])
    pr = [(-1.2, 0), (1.2, 0), (1.5, 2.6), (0, 5), (-1.5, 2.6)]
    d["Head"] = ((0, 9, .4), [blok((0, 12.6, -.8), (12.2, 9.8, 10.2), "telo", 2.1, vrch=(.84, .86)), blok((0, 10.6, -5.6), (10.0, 4.6, 1.4), "bricho", .5), hrot((0, 11.0, -5.8), (0, -.12, -1), 3.6, 3.4, "zobak", 2.4, pas=.1),
                              *oba(blok((4.6, 9.4, -6.2), (1.7, 1.0, .7), "tvar", .2)), *[deska(pr, 1.4, b, (x, 16.6, z), (r, 90, 0)) for x, z, r, b in ((0, -2.2, 0, "modra"), (0, 0, 0, "tmava"), (0, 2.0, 0, "telo"))]])
    d["Beak"] = ((0, 10, -5), [blok((0, 9.5, -6.9), (2.4, .8, 2.2), "tzobak", .25)])
    d["Smile"] = (None, [blok((0, 10.0, -6.6), (1.4, .2, .8), "obrys", .04)])
    B.oci(d, (3.5, 13.0, -6.0), 4.2, 5.0, 0, "modra", bok=8, hl=.7)
    d["Paw_FR"] = ((2, 3, .4), [spoj((2, .6, .6), (2, 3.4, .6), 1.0, 1.0, "zobak"), blok((2, .4, -.4), (2.6, .8, 3.0), "zobak", .25)])
    d["Wing_R"] = ((4, 7.6, 1), [deska([(0, 1.6), (.4, -2.6), (3.0, -4.4), (3.2, -2.8), (5.4, -3.2), (5.0, -1.4), (6.8, -.6), (4.0, 1.8)], 1.4, "tmava", (3.6, 7.4, 1.4), (0, -30, 0))])
    d["Tail"] = ((0, 5.4, 4.6), [deska(pr, 1.0, b, (x, 5.2, 4.6), (62, 0, -x * 16)) for x, b in ((-1.4, "tmava"), (1.4, "tmava"), (0, "modra"))])
    return d


def junior():
    d = {}
    ot = B.otoceni
    bila = lambda x, y, w=2.6: deska([(-w / 2, 1.4), (-w / 2, -.7), (0, -1.9), (w / 2, -.7), (w / 2, 1.4)], .9, "seda", (x, y, -5.7), (-4, 0, 0))
    d["Body"] = ((0, 10.6, .6), [blok((0, 11.0, .8), (12.0, 11.6, 11.4), "azur", 2.0, vrch=(.74, .78)), blok((0, 16.6, -.4), (8.0, 4.0, 7.6), "azur", .9), blok((0, 10.8, -4.8), (8.4, 9.6, 2.0), "bricho", .7, vrch=(.74, 1), rot=(4, 0, 0)),
                                   bila(0, 12.6), *oba(bila(1.7, 10.0)), bila(0, 8.2)])
    h = [blok((0, 22.8, -1.8), (13.4, 10.4, 11.6), "azur", 2.1, vrch=(.82, .84)), blok((0, 20.4, -7.0), (11.0, 4.8, 1.8), "bricho", .6), zobak(-7.4, 21.8, 4.6, 1.3, 1.7, "zobak", 4.4, .44), *oba(blok((5.2, 19.4, -7.8), (1.8, 1.0, .7), "tvar", .2))]
    for i, (u, l, b, t) in enumerate(((104, 8.6, "azur", "tyrk"), (76, 9.4, "tazur", "bila"), (48, 8.8, "azur", "tyrk"), (22, 7.2, "tazur", "bila"))):  # chocholka: vejir dozadu
        h += pero((0, 26.0, -2.2 + i * 1.4), ZAD, (0, 0), u, l, 3.0, b, 1.5, (i % 2) * .5 - .25, t)
    d["Head"] = ((0, 18.9, -1.5), h)
    d["Beak"] = ((0, 20.9, -6.1), [blok((0, 19.6, -8.6), (3.2, 1.0, 3.2), "tzobak", .3, celo=(.7, .8))])
    d["Smile"] = (None, [blok((0, 20.15, -8.6), (3.7, .3, 2.2), "obrys", .05, celo=(.8, 1))])
    B.oci(d, (3.7, 23.6, -7.7), 4.0, 4.9, -3, "modra", zlost=.0, bok=9, hl=.75)
    vicka(d, "azur")
    d["Paw_FR"] = ((3.0, 8.4, .8), ptaci_noha(3.2, .8, 7.8, 1.15, "tazur", sirka=3.0))
    k, R = (4.6, 14.8, .2), ot(0, 14, 0)
    b = [(0, 0), (4.4, 3.0), (7.6, 7.4)]
    w = []
    for i, (t, u, l) in enumerate(((.10, -24, 6.4), (.36, -4, 8.0), (.62, 18, 8.6), (.84, 42, 8.6), (1, 68, 7.6))):
        w += pero(k, R, podel(b, t), u, l, 3.7, "tazur" if i % 2 else "azur", .9, .35 + .5 * (i % 2), "tyrk", -1)
    for i, (t, u, l) in enumerate(((.2, -16, 5.0), (.7, 28, 5.0))):
        w += pero(k, R, podel(b, t), u, l, 3.4, "bila", 1.0, -.5, None, -1)
    d["Wing_R"] = ((4.2, 15.4, -.4), w + kosti(k, R, b, (2.9, 2.5, 1.7), "tazur", -.4))
    oc = []
    for a in (-2, -1, 0, 1, 2):
        oc += pero((a * .8, 9.4, 5.2), ot(52, 0, 0), (0, 0), 90 - a * 20, 8.4 - .6 * abs(a), 3.4, "azur" if a % 2 else "tazur", .9, .35 * abs(a), "tyrk")
    d["Tail"] = ((0, 11.0, 7.2), oc)
    return d


def adult():
    d = {}
    ot = B.otoceni
    sup = lambda x, y, z, w=3.4: deska([(-w / 2, 1.8), (-w / 2, -1.0), (0, -2.8), (w / 2, -1.0), (w / 2, 1.8)], 1.0, "seda", (x, y, z), (-7, 0, 0))
    d["Body"] = ((0, 22.4, 1), [blok((0, 26.0, -3.0), (12.4, 14.4, 13.4), "kral", 2.2, vrch=(.74, .80), rot=(-8, 0, 0)), blok((0, 23.0, 6.4), (9.6, 9.4, 12.0), "kral", 1.8, vrch=(.8, .8)), blok((0, 25.0, -9.4), (8.0, 13.2, 2.4), "bricho", .7, vrch=(.72, 1), rot=(-8, 0, 0)),
                                *[sup(x, y, -10.7 - (29 - y) * -.13) for x, y in ((0, 29.6), (1.9, 26.4), (-1.9, 26.4), (0, 23.2))], blok((0, 28.6, 2.4), (6.6, 2.0, 11), "tkral", .5, rot=(14, 0, 0))])
    krk = [(0, 31.0, -5.6, 7.4), (0, 38.4, -9.8, 5.8), (0, 46.0, -11.0, 5.2)]
    n = retez(krk, "kral", vztah=(0, 0, 1)) + [blok((0, 34.4, -11.0), (4.6, 7.2, 1.8), "bricho", .4, rot=(-30, 0, 0)), blok((0, 41.6, -13.4), (4.0, 7.0, 1.6), "bricho", .4, rot=(-9, 0, 0))]
    for y, z, l in ((43.4, -9.4, 7.0), (38.6, -8.2, 7.4), (33.8, -5.2, 7.4)):
        n += pero((0, y, z), ZAD, (0, 0), 24, l, 3.2, "tkral", 1.4)
    d["Nape"] = ((0, 31, -6), n)
    h = [blok((0, 49.0, -13.6), (10.2, 8.4, 11.0), "kral", 1.6, vrch=(.78, .84)), blok((0, 46.4, -17.6), (8.6, 3.4, 4.0), "bricho", .7), zobak(-18.6, 48.4, 6.2, 2.5, 2.7, "zobak", 5.6, .36), *oba(blok((3.6, 51.5, -17.8), (4.6, 1.6, 4.0), "tkral", .4, rot=(-6, 12, 19))),
         *oba(blok((2.05, 47.9, -20.8), (.8, .7, 1.0), "tzobak", .12, rot=(0, -14, 0)))]
    for i, (u, l, b, t) in enumerate(((58, 8.4, "tkral", "svkral"), (34, 12.0, "kral", "bila"), (10, 13.4, "tkral", "svkral"), (-12, 10.6, "kral", "bila"))):  # chocholka vlaje dozadu
        h += pero((0, 51.6 - i * 1.1, -11.6 + i * .8), ZAD, (0, 0), u, l, 3.0, b, 1.3, (i % 2) * .5 - .25, t)
    h += oba(pero((4.4, 47.6, -11.8), ot(0, -56, 0), (0, 0), 6, 7.0, 2.8, "bila", 1.1))
    d["Head"] = ((0, 44.8, -11.1), h)
    d["Beak"] = ((0, 45.6, -16.5), [blok((0, 45.0, -19.6), (4.2, 1.3, 4.4), "tzobak", .35, celo=(.66, .8))])
    d["Smile"] = (None, [blok((0, 45.75, -19.4), (4.7, .4, 3.6), "obrys", .06, celo=(.72, 1))])
    B.oci(d, (4.1, 49.3, -18.6), 3.9, 3.1, 10, "zlata", zlost=.6, bok=26, hl=.8)
    vicka(d, "kral")
    d["Paw_FR"] = ((3.8, 20.4, 3), ptaci_noha(4.2, 3.0, 21.6, 1.8, "tkral", tz=.6, sirka=3.4, podil=.54))
    k, R = (4.8, 30.0, -2.0), ot(0, -16, 0)
    b = [(0, 0), (6.6, 9.0), (15.0, 14.0), (23.4, 12.4)]
    w = []
    for i, (t, u, l) in enumerate(((.12, -78, 13), (.28, -74, 17), (.44, -68, 20), (.60, -61, 21.5), (.76, -52, 21.5), (.90, -42, 20), (1, -30, 17))):
        w += pero(k, R, podel(b, t), u, l, 6.0, "tkral" if i % 2 else "kral", 1.1, .7 + .7 * (i % 2), "svkral" if i > 2 else None, 1)
    for i, (t, u, l) in enumerate(((.12, -78, 8.0), (.32, -72, 9.0), (.52, -65, 9.6), (.72, -56, 9.0), (.92, -44, 8.0))):
        w += pero(k, R, podel(b, t), u, l, 5.6, "bila" if i % 2 == 0 else "seda", 1.2, -.7, None, 1)
    d["Wing_R"] = ((4.6, 29.4, -2.6), w + kosti(k, R, b, (4.6, 4.2, 3.4, 2.2), "kral", -.7))
    oc = []
    for a in (-2, -1, 0, 1, 2):
        oc += pero((a * .9, 21.8, 9.6), ot(108, 0, 0), (0, 0), 90 - a * 11, 17.0 + 4.6 * abs(a), 4.6, "tkral" if a % 2 else "kral", 1.1, .5 * abs(a), "svkral" if a % 2 == 0 else "bila", 1 if a > 0 else -1)
    d["Tail"] = ((0, 21.8, 11.4), oc)
    return d


def orel():
    d = {}
    ot = B.otoceni
    zlaty_stit = lambda st, rot, m: [deska([(-5 * m, -4 * m), (0, -8 * m), (5 * m, -4 * m), (6 * m, 3 * m), (0, 6.6 * m), (-6 * m, 3 * m)], 3 * m, "zlata", st, rot), deska([(-2.6 * m, -2 * m), (0, -4.6 * m), (2.6 * m, -2 * m), (3 * m, 1.6 * m), (0, 3.6 * m), (-3 * m, 1.6 * m)], 4 * m, "tnoc", st, rot)]
    d["Body"] = ((0, 31.6, 1), [blok((0, 39, -4), (31, 30, 27), "noc", 4.6, vrch=(.80, .82), rot=(-6, 0, 0)), blok((0, 32, 13), (22, 20, 20), "noc", 3.6, vrch=(.8, .8)), blok((0, 34, -17.4), (19, 21, 4), "seda", 1.3, vrch=(.86, 1), rot=(-6, 0, 0)),
                                  *zlaty_stit((0, 34.6, -20.4), (-6, 0, 0), 1.15), *oba(blok((13.6, 51, -4), (9, 6, 14), "zlata", 1.4, rot=(0, 0, -28))), *oba(blok((16.0, 45.6, -4), (5, 7, 12), "tzlata", 1.1, rot=(0, 0, -12)))])
    # bily limec: dve rady per a pod nimi krk
    n = retez([(0, 46, -8, 21), (0, 55, -14.4, 17), (0, 63, -18, 15)], "bila", vztah=(0, 0, 1))
    for r, y, l, w, ks, b in ((12.4, 50, 15, 9.4, 9, "seda"), (9.4, 56.4, 13, 8.4, 9, "bila")):
        for i in range(ks):
            a = 180 * (i / (ks - 1) - .5) * 1.5
            u = np.radians(a)
            c = np.array([np.sin(u) * r, y + (4.0 if abs(a) > 90 else 0), -11.5 - (y - 50) * .5 - np.cos(u) * r])
            n += pero(c, ot(0, -a, 0) @ ot(20, 0, 0), (0, 0), -90, l, w, b, 2.0, 0, None, 1 if i % 2 else -1)
    d["Nape"] = ((0, 48, -9.6), n)
    h = [blok((0, 67.0, -21), (22, 17, 21), "bila", 3.4, vrch=(.80, .82)), blok((0, 61.2, -31.0), (16, 6.2, 6), "seda", 1.4, celo=(.84, .8)), zobak(-30.0, 66.4, 12.6, 5.6, 5.8, "zlata", 12.0, .36), *oba(blok((3.8, 65.6, -36.0), (1.6, 1.5, 2.2), "tzlata", .25, rot=(0, -15, 0))),
         *oba(blok((7.8, 72.6, -29.8), (10.4, 3.4, 8.0), "noc", .8, rot=(-6, 14, 20))), *hranol((0, 74.4, -21), osmiuhelnik(10.2, 9.8), 3.4, "zlata", .96, .7)]
    for x, l, b in ((0, 17, "zlata"), (6.4, 13.4, "zlata"), (-6.4, 13.4, "zlata")):  # koruna
        h.append(hrot((x, 76.2, -29.4 + abs(x) * .18), (x * .035, 1, -.10), l, 5.6, b, 3.4, pas=.42))
    h += oba(hrot((9.6, 76.0, -24), (.5, 1, 0), 11.6, 5.2, "tzlata", 3.4, pas=.42, vztah=(1, 0, 0)))
    for i, (u, l, b, t) in enumerate(((52, 18, "tnoc", "svkral"), (28, 21, "noc", "tyrk"), (4, 19, "tnoc", "svkral"))):
        h += pero((0, 73.6 - i * 3.0, -13.6 + i * .8), ZAD, (0, 0), u, l, 6.0, b, 2.6, (i % 2) - .5, t)
    h += oba(pero((9.6, 65.0, -16), ot(0, -54, 0), (0, 0), 8, 13, 6.0, "bila", 2.2) + pero((9.2, 60.6, -16), ot(0, -54, 0), (0, 0), -16, 11, 5.4, "seda", 2.0, .6))
    d["Head"] = ((0, 57.3, -14.9), h)
    d["Head_Glow"] = ((0, 57.3, -14.9), [deska([(0, -3.0), (2.2, 0), (0, 3.6), (-2.2, 0)], 2.0, "zare", (0, 76.0, -31.6), zkos=0, svetlost=.25)])
    d["Beak"] = ((0, 58.1, -25.7), [blok((0, 58.6, -32.4), (9.2, 3.0, 9.4), "tzlata", .8, celo=(.66, .8))])
    d["Smile"] = (None, [blok((0, 60.3, -32.6), (10.4, .9, 8.6), "obrys", .15, celo=(.70, 1))])
    B.oci(d, (8.4, 68.2, -31.2), 7.8, 6.2, 10, "zare", zlost=.62, bok=20, hl=1.6)
    vicka(d, "bila")
    d["Paw_FR"] = ((7.4, 27, 4), ptaci_noha(8.4, 4.0, 29, 3.7, "noc", "zlata", sirka=3.2, podil=.46) + zlaty_stit((8.4, 17.6, -.8), (-6, 0, 0), .62))
    k, R = (12.0, 47.0, 0), ot(0, 16, 0)
    b = [(0, 0), (11.0, 7.4), (20.0, 20.0), (27.0, 33.0)]
    w, g = [], []
    for i, (t, u, l) in enumerate(((.10, -36, 18), (.26, -20, 22), (.42, -5, 25), (.57, 10, 26.5), (.72, 26, 26.5), (.87, 43, 25), (1, 62, 22))):
        dz = 1.6 + 1.5 * (i % 2)
        w += pero(k, R, podel(b, t), u, l, 9.6, "tnoc" if i % 2 else "noc", 2.2, dz, None, -1)
        g.append(konec(k, R, podel(b, t), u, l, 9.6, 2.2, dz, -1))
    for i, (t, u, l) in enumerate(((.10, -34, 13), (.34, -10, 15), (.58, 13, 15.6), (.82, 40, 14))):
        w += pero(k, R, podel(b, t), u, l, 9.6, "svkral" if i % 2 else "kral", 2.3, -.6, None, -1)
    for i, (t, u, l) in enumerate(((.06, -30, 8), (.28, -12, 9), (.50, 8, 9), (.74, 32, 8.6), (.96, 54, 8))):
        w += pero(k, R, podel(b, t), u, l, 8.0, "bila" if i % 2 == 0 else "seda", 2.2, -2.2, None, -1)
    d["Wing_R"] = ((9.4, 44.4, -.6), w + kosti(k, R, b, (8.4, 7.4, 5.8, 3.8), "zlata", -1.8))
    d["Wing_R_Glow"] = ((9.4, 44.4, -.6), g)
    oc, og = [], []
    for a in (-2, -1, 0, 1, 2):  # ocas: dlouha pera do vejire, nahoru zvednute, na konci terc
        s = np.array([a * .40, .66 - .10 * abs(a), 1.0]); s /= np.linalg.norm(s)
        k0 = np.array([a * 2.6, 32.0, 19.0]); l = 40 - 3 * abs(a)
        oc.append(spoj(k0, k0 + s * l * .72, 4.4, 2.4, "noc" if a % 2 == 0 else "tnoc", konec=.8, vztah=(0, 1, -.66)))
        S = B.osa(s, (0, 1, -.66))
        kk = k0 + s * l * .52
        oc.append(deska([(-2.4, 0), (2.4, 0), (6.4, 9), (5.0, 17), (0, 22), (-5.0, 17), (-6.4, 9)], 2.2, "kral" if a % 2 == 0 else "svkral", kk, R=S))
        oc.append(deska([(0, 4), (4.0, 10.4), (0, 16.8), (-4.0, 10.4)], 3.4, "zlata", kk, R=S))
        og.append(deska([(0, 7), (2.3, 10.4), (0, 13.8), (-2.3, 10.4)], 4.8, "zare", kk, R=S, zkos=0, svetlost=.25))
    for a in (-1, 0, 1):
        oc += pero((a * 4.4, 36 - abs(a), 18), ot(72, 0, 0), (0, 0), 90 - a * 18, 16, 8.0, "bila" if a else "seda", 2.2)
    d["Tail"] = ((0, 28.6, 17), oc)
    d["Tail_Glow"] = ((0, 28.6, 17), og)
    return d


if __name__ == "__main__":
    B.spust("Zephyrl", BARVY, {1: baby, 2: junior, 3: adult, 4: orel}, MERA)
