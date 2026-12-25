"""Voltail ve stylu bloku (blesk): 1 usate kote s jiskrou na ocasku, 2 rozverne mlade s obrim bleskem misto ocasu,
3 dlouha selma ve stihu, 4 vladce bourky s hrivou a kridly z blesku. Znak druhu je klikaty blesk.
  blender -b --factory-startup -P tools/blender/pevni/voltail.py -- [bez-exportu] [faze=1,4] [snimky=detail]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, osa

MERA = {1: 0.0670, 2: 0.0690, 3: 0.0940, 4: 0.0860}
BARVY = {"telo": 0xFFDF3E, "zlata": 0xFFB414, "jantar": 0xF56E14, "tmjantar": 0xC74A12, "fial": 0x5A33BE, "tmfial": 0x2C1868, "svfial": 0x9A63F2, "ponozka": 0x7A4BD8, "ruz": 0xFF9ED6,
         "bricho": 0xFFF4D2, "lila": 0xD9C4FF, "blesk": 0xFFE83C, "oranz": 0xFF9416, "zar": 0xFFF64A, "kost": 0xFFF4DC, "bila": 0xFFFFFF, "obrys": 0x1E1030, "tvar": 0xFF9A6A}

# blesk rostouci z korene (0, 0) nahoru ke spicce; dva nebo tri zuby
BL3 = [(-.20, 0), (.14, 0), (.50, .42), (.22, .42), (.48, .74), (.22, .74), (.38, 1.0), (-.28, .58), (.0, .58), (-.34, .26), (-.02, .26)]
BL2 = [(-.22, 0), (.16, 0), (.54, .56), (.20, .56), (.42, 1.0), (-.36, .36), (-.02, .36)]


def odsad(o, e):
    """Obrys zmenseny dovnitr o e."""
    o = np.array(o, float)
    if sum(a[0] * b[1] - a[1] * b[0] for a, b in zip(o, np.roll(o, -1, 0))) < 0:
        o = o[::-1]
    ven = []
    for i in range(len(o)):
        a, b = o[i] - o[i - 1], o[(i + 1) % len(o)] - o[i]
        na, nb = np.array([-a[1], a[0]]) / np.hypot(*a), np.array([-b[1], b[0]]) / np.hypot(*b)
        q = na + nb
        ven.append(o[i] + q / max(q @ q / 2, .10) * e)
    return ven


def blesk(koren, smer, normala, delka, sirka, tl, okraj="oranz", stred="blesk", tvar=BL3, zrc=False, lem=.075, jen=None):
    """Blesk ze dvou desek: okraj a tlustsi svetly stred. jen = 'okraj' | 'jadro' pro zari zvlast."""
    s = -1 if zrc else 1
    o = [(x * sirka * s, y * delka) for x, y in tvar]
    R = osa(smer, normala)
    if jen == "jadro":
        return [deska(odsad(o, sirka * lem * 1.9), tl * 1.75, stred, koren, R=R, zkos=0, svetlost=.3)]
    return [deska(o, tl, okraj, koren, R=R)] + ([] if jen else [deska(odsad(o, sirka * lem), tl * 1.42, stred, koren, R=R, zkos=0, svetlost=.10)])


def ucho(koren, smer, delka, sirka, tl, barva, vnitrek, spicka, vzad=(0, 0, 1), od=.60):
    """Kocici ucho: srst, barevna spicka a vnitrek na lici (proti smeru vzad)."""
    R = osa(smer, vzad)
    k = np.array(koren, float)
    m = lambda o: [(x * sirka, y * delka) for x, y in o]
    w = .5 - .40 * (od - .30) / .70
    return [deska(m([(-.36, -.06), (.36, -.06), (.5, .30), (w, od), (-w, od), (-.5, .30)]), tl, barva, k, R=R),
            deska(m([(-w - .02, od - .03), (w + .02, od - .03), (.07, 1), (-.07, 1)]), tl * 1.12, spicka, k, R=R),
            deska(m([(-.22, .02), (.22, .02), (.31, .30), (.05, .84), (-.05, .84), (-.31, .30)]), tl * .5, vnitrek, k - R[:, 2] * tl * .48, R=R, zkos=tl * .08, svetlost=.05)]


def prebarvi(kus, barva):
    kus.uv = np.array(kus.uv); kus.uv[:, 0] = B.P.uv(barva, [.5])[0, 0]
    return kus


def oci(d, barva, *a, **k):
    """Oci se zavrenym vickem v barve srsti teto podoby."""
    B.oci(d, *a, **k)
    for s in "RL":
        prebarvi(d["Lid_" + s][1][0], barva)


def noha(x, z, h, s, barva, chodidlo, drap="kost", holen=None, **jak):
    k = B.noha(x, z, h, s, barva, chodidlo, drap, **jak)
    if holen:
        prebarvi(k[1], holen)
    return k


def baby():
    d = {}
    d["Body"] = ((0, 4.6, 1.2), [blok((0, 4.7, 1.2), (8.0, 6.4, 8.4), "telo", 1.3, vrch=(.84, .84)), blok((0, 4.0, -2.9), (5.0, 4.4, 1.6), "bricho", .5, vrch=(.9, 1)),
                                 deska([(-2.9, 1.6), (-2.5, -1.0), (-1.2, -.2), (0, -2.4), (1.2, -.2), (2.5, -1.0), (2.9, 1.6)], 1.2, "bila", (0, 6.0, -3.9), (-10, 0, 0))])
    h = [blok((0, 11.6, -1.2), (13.0, 9.4, 10.4), "telo", 1.9, vrch=(.86, .86)), blok((0, 9.4, -6.6), (5.8, 3.2, 2.4), "bricho", .7, vrch=(.84, .8), posun_vrchu=(0, .2)), blok((0, 10.9, -7.6), (1.7, 1.1, 1.1), "fial", .3),
         *oba(blok((4.8, 9.0, -6.2), (1.7, 1.0, .7), "tvar", .2)), *oba(ucho((4.3, 15.3, .4), (.56, 1, .10), 7.8, 6.2, 1.5, "telo", "ruz", "ponozka")),
         *blesk((-.2, 15.4, -3.0), (0, 1, .06), (0, 0, 1), 6.2, 5.0, 1.4, "oranz", "blesk", BL2),
         *oba(hrot((6.0, 9.6, -.6), (1, .12, .35), 3.4, 2.3, "telo", 1.4)), *oba(hrot((5.8, 8.1, .2), (1, -.35, .4), 2.7, 1.9, "bricho", 1.3))]
    d["Head"] = ((0, 7.6, 0), h)
    d["Beak"] = ((0, 8.3, -2.1), [blok((0, 7.5, -5.6), (4.2, 1.2, 3.0), "bricho", .35, svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 8.6, -7.9), 3.2, .7, .34))
    oci(d, "telo", (3.65, 12.1, -6.25), 4.2, 5.2, 0, "svfial", bok=8, hl=.7)
    for j, x, z in (("F", 2.6, -1.8), ("B", 2.9, 3.9)):
        d["Paw_%sR" % j] = ((x, 3.4, z), noha(x, z, 3.4, 2.0, "telo", "ponozka", "bila", zadni=j == "B"))
    oc = [(0, 4.2, 4.6, 2.7), (3.0, 4.4, 7.4, 2.4), (7.0, 6.0, 7.8, 2.2), (9.4, 9.2, 7.0, 1.8)]
    k = retez(oc, "telo", vztah=(0, 0, 1))
    prebarvi(k[-1], "ponozka")
    d["Tail"] = ((0, 4.2, 5.2), k)
    hv = [(math.cos(i * math.pi / 4) * r, math.sin(i * math.pi / 4) * r) for i, r in enumerate((3.4, 1.35) * 4)]
    d["Tail_Glow"] = ((0, 4.2, 5.2), [deska(hv, 1.5, "zar", (9.9, 12.0, 6.7), (0, -24, 0), svetlost=.2)])
    return d


def junior():
    d = {}
    zub = lambda b, x, n, y0, y1, l, tl, z0: deska([(z0, y1), (z0, y0)] + [(z0 + l * (1 if i % 2 else .35), y0 + (y1 - y0) * (i + .5) / n) for i in range(n)], tl, b, (x, 0, 0), (0, -90, 0))
    d["Body"] = ((0, 10.8, .6), [blok((0, 9.2, -3.4), (11.8, 9.8, 10.8), "zlata", 1.8, vrch=(.86, .9)), blok((0, 11.8, 5.2), (13.6, 11.6, 11.4), "fial", 2.2, vrch=(.80, .82)), blok((0, 8.2, -8.4), (7.0, 7.2, 2.0), "bricho", .6, vrch=(.84, 1)),
                                 blok((0, 14.0, -6.2), (7.0, 6.0, 6.4), "zlata", 1.1), *oba(deska([(0, 13.6), (0, 5.2), (4.6, 6.0), (2.6, 8.0), (6.4, 9.4), (3.0, 11.2), (5.4, 13.2)], 2.0, "zlata", (5.9, 0, 0), (0, -90, 0))),
                                 *oba(blesk((6.7, 10.2, 7.6), (.12, 1, -.2), (1, 0, 0), 6.2, 4.6, .9, "oranz", "blesk", BL2)),
                                 deska([(-3.6, 2.0), (-3.2, -1.4), (-1.6, -.2), (0, -3.4), (1.6, -.2), (3.2, -1.4), (3.6, 2.0)], 1.5, "bila", (0, 13.2, -9.6), (-14, 0, 0))])
    h = [blok((0, 20.8, -9.2), (14.2, 10.2, 11.2), "zlata", 2.0, vrch=(.86, .86)), blok((0, 25.2, -8.6), (11.6, 2.4, 10.0), "fial", .7, vrch=(.8, .8)),
         deska([(-4.4, 0), (4.4, 0), (3.4, -1.6), (2.0, -.4), (0, -3.0), (-2.0, -.4), (-3.4, -1.6)], 1.0, "fial", (0, 25.0, -14.2), (15, 0, 0)),
         blok((0, 18.5, -15.2), (6.6, 3.8, 3.6), "bricho", .8, vrch=(.84, .8), posun_vrchu=(0, .3)), blok((0, 20.0, -16.5), (2.0, 1.4, 1.5), "tmfial", .35), hrot((1.9, 17.0, -16.4), (0, -1, 0), 1.7, 1.0, "bila", konec=.25),
         *oba(blok((5.0, 18.0, -14.4), (1.7, 1.0, .8), "tvar", .2)),
         *ucho((4.4, 24.6, -7.6), (.50, 1, .16), 11.4, 6.6, 1.6, "zlata", "svfial", "fial"),
         *blesk((.4, 25.4, -9.2), (0, 1, .16), (0, 0, 1), 9.4, 7.0, 1.5, "oranz", "blesk", BL3),
         *oba(hrot((5.8, 19.4, -8.0), (1, .22, .55), 5.2, 2.9, "zlata", 1.6)), *oba(hrot((5.6, 17.4, -7.4), (1, -.25, .6), 4.2, 2.5, "bricho", 1.5))]
    # leve ucho ma ohnutou spicku
    h += [q for q in ucho((-4.4, 24.6, -7.6), (-.62, 1, .16), 8.6, 6.6, 1.6, "zlata", "svfial", "zlata", od=.72)[::2]]
    h += ucho((-8.3, 30.9, -7.0), (-1, -.95, -.15), 6.8, 5.0, 1.8, "fial", "svfial", "fial", vzad=(-.2, -.2, 1), od=.4)[:2]
    d["Head"] = ((0, 14.4, -7.2), h)
    d["Beak"] = ((0, 15.5, -9.7), [blok((0, 16.3, -14.0), (5.2, 1.5, 4.8), "bricho", .4, svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 17.6, -17.1), 4.4, .95, .42))
    oci(d, "zlata", (4.05, 21.5, -14.6), 4.5, 5.2, 0, "svfial", zlost=.12, bok=10, hl=.8)
    d["Paw_FR"] = ((3.2, 8.4, -5.4), noha(3.9, -6.0, 8.0, 2.9, "zlata", "fial", "bila"))
    d["Paw_BR"] = ((3.6, 9.6, 6.0), noha(4.6, 6.2, 9.8, 3.1, "fial", "fial", "bila", zadni=True))
    d["Tail"] = ((0, 13.4, 9.0), retez([(0, 14.0, 8.4, 5.2), (0, 15.4, 12.6, 4.4), (0, 20.0, 13.8, 3.6)], "fial", vztah=(0, 0, 1))
                 + blesk((-.6, 18.0, 13.8), (0, 1, .06), (.35, 0, 1), 22.4, 15.0, 2.4, "oranz", "blesk", BL3) + blesk((-1.4, 19.0, 14.6), (-.62, 1, .10), (.35, 0, 1), 11.0, 8.0, 1.9, "oranz", "blesk", BL2, zrc=True))
    return d


def adult():
    d = {}
    # fialovy hrbet s klikatou hranou pres bok
    cabr = lambda x, y, z, l, v0, n, nakl: deska([(l / 2, 0), (-l / 2, 0)] + [(-l / 2 + l * (i + .5) / n, -v0 * (1 if i % 2 == 0 else .35)) for i in range(n)], 1.2, "fial", (x, y, z), (0, 90, nakl))
    d["Body"] = ((0, 23, 1), [blok((0, 22.4, -8.4), (12.0, 15.0, 14.6), "jantar", 2.1, vrch=(.80, .86)), blok((0, 24.4, 4.0), (7.6, 8.0, 14.0), "jantar", 1.4), blok((0, 23.8, 12.8), (10.0, 10.8, 9.6), "jantar", 1.7, vrch=(.84, .9)),
                              blok((0, 29.4, -7.8), (9.4, 2.4, 12.6), "fial", .7, vrch=(.8, .92)), blok((0, 28.2, 3.4), (6.6, 1.9, 12.4), "fial", .5, vrch=(.8, 1)), blok((0, 28.9, 12.4), (8.2, 2.2, 9.4), "fial", .6, vrch=(.8, .9)),
                              *oba(cabr(5.15, 29.0, -7.8, 12.4, 7.4, 4, 11)), *oba(cabr(4.5, 28.6, 12.4, 9.0, 6.4, 3, 9)), 
                              *[q for i in range(2) for q in blesk((0, 29.0 - .4 * i, -2.0 + i * 9.0), (0, 1, .85), (1, 0, 0), 8.6 - .7 * i, 6.4 - .4 * i, 1.4, "oranz", "blesk", BL2, zrc=True)]])
    pero = lambda x, y, z, a, m, b, ry=0: deska([(-2.0 * m, 2.2 * m), (-2.2 * m, -1.8 * m), (0, -4.8 * m), (2.2 * m, -1.8 * m), (2.0 * m, 2.2 * m)], 1.4, b, (x, y, z), (-14, ry, a))
    hr = [pero(0, 19.4, -16.0, 0, 1.1, "bricho")] + oba(pero(3.2, 21.0, -15.6, 9, 1.0, "bricho", -14)) + [pero(0, 24.2, -17.6, 0, 1.0, "bila")] + oba(pero(3.0, 26.0, -17.2, 12, .95, "bila", -20))
    d["Nape"] = ((0, 27.6, -15), retez([(0, 25.4, -11.4, 8.4), (0, 30.4, -18.4, 6.8), (0, 35.0, -23.4, 6.0)], "jantar", vztah=(0, 0, 1)) + hr
                 + [q for y, z, l in ((32.8, -15.4, 9.0),) for q in blesk((0, y - 1.6, z - .8), (0, 1, .8), (1, 0, 0), l, 5.6, 1.3, "oranz", "blesk", BL2, zrc=True)])
    h = [blok((0, 37.2, -27.0), (10.0, 8.0, 10.6), "jantar", 1.6, vrch=(.80, .84)), blok((0, 40.6, -26.4), (7.6, 1.8, 9.0), "fial", .5, vrch=(.8, .84)), blok((0, 35.2, -33.8), (6.2, 4.4, 6.2), "jantar", 1.0, celo=(.80, .84), vrch=(.76, .9)),
         blok((0, 33.8, -34.0), (6.6, 2.4, 6.4), "bricho", .5, celo=(.80, 1)), blok((0, 36.4, -36.7), (2.4, 1.6, 1.6), "tmfial", .4), *oba(hrot((1.9, 33.2, -36.0), (0, -1, 0), 2.6, 1.1, "bila", konec=.2)),
         *oba(blok((3.5, 39.8, -31.0), (4.0, 1.4, 4.4), "tmfial", .35, rot=(-4, 14, 20))),
         *oba(ucho((3.2, 39.4, -23.6), (.50, .62, 1), 14.0, 5.8, 1.5, "jantar", "svfial", "fial", vzad=(-.55, -.40, .60), od=.46)),
         *blesk((0, 40.4, -27.6), (0, .8, 1), (1, 0, 0), 11.0, 7.0, 1.5, "oranz", "blesk", BL3, zrc=True),
         *oba(hrot((4.2, 36.0, -24.2), (.62, -.05, 1), 7.4, 3.2, "jantar", 1.5)), *oba(hrot((4.0, 33.9, -24.4), (.55, -.35, 1), 6.0, 2.8, "bricho", 1.4))]
    d["Head"] = ((0, 32, -23.8), h)
    d["Beak"] = ((0, 32.6, -28.1), [blok((0, 32.0, -33.0), (5.2, 1.5, 7.2), "bricho", .4, celo=(.8, .9), svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 33.4, -37.2), 4.2, .55, .4, .8))
    oci(d, "jantar", (4.1, 37.7, -31.4), 4.0, 3.1, 10, "blesk", zlost=.60, bok=30, hl=.85)
    d["Paw_FR"] = ((3.8, 21, -10.4), noha(5.0, -10.4, 20.0, 3.5, "jantar", "tmfial", holen="fial"))
    d["Paw_BR"] = ((4.0, 21.6, 12.8), noha(4.9, 12.8, 21.6, 3.7, "jantar", "tmfial", holen="fial", zadni=True, stehno=1.45))
    d["Wing_R"] = ((3.2, 26, -8), blesk((4.6, 27.0, -7.0), (.62, .62, 1), (1, .1, -.62), 24.0, 12.0, 1.7, "fial", "blesk", BL3) + blesk((4.9, 24.6, -5.4), (.70, .08, 1), (1, .1, -.62), 17.0, 9.0, 1.5, "fial", "oranz", BL3))
    oc = [(0, 25.2, 16.0, 6.0), (0, 24.0, 23.0, 4.8), (0, 21.4, 30.0, 4.0), (0, 21.6, 37.0, 3.3)]
    d["Tail"] = ((0, 24.4, 18), [prebarvi(q, "fial") if i == 2 else q for i, q in enumerate(retez(oc, "jantar"))]
                 + blesk((0, 20.6, 34.0), (.10, .86, .82), (1, 0, -.25), 25.0, 14.0, 2.2, "fial", "blesk", BL3) + blesk((0, 21.2, 34.6), (.05, .10, 1), (1, 0, -.1), 14.0, 8.4, 1.8, "fial", "oranz", BL2))
    return d


def vladce():
    d = {}
    d["Body"] = ((0, 38, 1), [blok((0, 41, -9), (33, 31, 29), "fial", 4.8, vrch=(.80, .82)), blok((0, 38.6, 9), (23, 22, 22), "fial", 3.6), blok((0, 37.6, 20), (26, 24, 15), "fial", 3.8, vrch=(.84, .86)),
                              # zlaty naprsnik se znakem blesku
                              deska([(-10.5, 8), (-11.5, -4), (-5, -11), (0, -15), (5, -11), (11.5, -4), (10.5, 8), (0, 11)], 3.6, "oranz", (0, 41, -24.0), (-5, 0, 0)),
                              deska([(-8, 6.4), (-8.8, -3), (-4, -8.4), (0, -11.4), (4, -8.4), (8.8, -3), (8, 6.4), (0, 8.8)], 3.4, "tmfial", (0, 41, -25.0), (-5, 0, 0)),
                              *blesk((-1.6, 32.2, -26.8), (.0, 1, -.08), (0, 0, 1), 16.5, 13, 1.6, "oranz", "blesk", BL3),
                              # ramenni platy
                              *oba(deska([(-10, -7), (6, -9), (11, 0), (6, 9), (-8, 8)], 4.0, "oranz", (16.6, 46.6, -9), (0, 90, -15))), *oba(deska([(-7.6, -5), (4.6, -6.4), (8.2, 0), (4.4, 6.4), (-6, 5.6)], 4.0, "tmfial", (17.8, 46.6, -9), (0, 90, -15))),
                              *oba(deska([(-6, -7), (5, -7), (8, 1), (3, 7), (-6, 5)], 3.4, "tmfial", (13.4, 41.0, 20), (0, 90, -5))),
                              *[q for i in range(3) for q in blesk((0, 50.0 - i * 1.8, 1.5 + i * 9.5), (0, 1, .70), (1, 0, 0), 19 - 2.0 * i, 14 - 1.2 * i, 3.4, "oranz", "blesk", BL2, zrc=True)]])
    sv = lambda k, s, l, w, z=False, n=(1, 0, 0): deska([(x * w * (-1 if z else 1), y * l) for x, y in BL2], 1.5, "zar", k, R=osa(s, n), zkos=0, svetlost=.3)
    d["Glow"] = ((0, 38, 1), oba([sv((12.0, 32.0, 6.0), (0, 1, -.1), 13, 8), sv((14.6, 35.6, 18.2), (.07, 1, .15), 11, 7, True)]))
    # bourkova hriva: vejir ostrych pramenu kolem krku, vzadu fialovy, vpredu zlaty
    hriva = []
    for (cy, cz), uhly, l, w, b, dz in (((60, -19), (0, 33, 66, 99, 130), 34, 14, "tmfial", .32), ((59, -24.5), (17, 50, 83, 115, 146), 27, 12.4, "svfial", .22), ((58, -28.5), (0, 34, 68, 100, 132, 164), 20.5, 10.4, "zlata", .10)):
        for u in uhly:
            a = math.radians(u)
            sm = (math.sin(a), math.cos(a), dz)
            dl = l * (1 - .0016 * u)
            q = hrot((sm[0] * 4, cy + sm[1] * 4, cz), sm, dl, w, b, 4.2, konec=.08, pas=.55, vztah=(0, 0, 1), zkos=0)
            hriva += [q] if u == 0 else oba(q)
    d["Nape"] = ((0, 48, -17), retez([(0, 47, -14, 23), (0, 55, -23, 20), (0, 62, -30, 17)], "fial", vztah=(0, 0, 1)) + hriva)
    h = [blok((0, 66, -38), (25, 19, 20), "fial", 3.6, vrch=(.82, .84)), blok((0, 61.6, -51), (17.6, 9.6, 11), "lila", 2.2, celo=(.84, .86), vrch=(.80, .9)), blok((0, 66.2, -55.0), (6.6, 4.0, 4.0), "tmfial", 1.0),
         *oba(hrot((5.8, 58.0, -54.4), (0, -1, -.05), 8.6, 3.2, "bila", konec=.16)), *oba(blok((7.6, 73.0, -47.0), (10.0, 3.6, 6.4), "tmfial", .9, rot=(-4, 12, 20))),
         # koruna: obruc a tri blesky
         blok((0, 76.0, -38.4), (20.6, 4.6, 17.0), "oranz", 1.0, vrch=(.94, .94)), blok((0, 76.0, -46.6), (6.4, 6.0, 3.0), "tmfial", .8, rot=(0, 0, 45), vrch=(1, 1)),
         *oba(blesk((6.6, 76.0, -37.0), (.40, 1, .06), (.15, 0, 1), 41.0, 21.0, 3.8, "oranz", "blesk", BL3)), *blesk((-.8, 77.0, -41.0), (0, 1, .10), (0, 0, 1), 22.0, 14.0, 3.2, "oranz", "blesk", BL2),
         *oba(ucho((10.4, 71.6, -35.0), (1, .46, .12), 17.0, 10.0, 3.0, "fial", "zlata", "tmfial", vzad=(-.1, .2, 1), od=.56))]
    d["Head"] = ((0, 59.6, -26.6), h)
    d["Beak"] = ((0, 59.9, -35.6), [blok((0, 55.6, -47.6), (14.6, 3.8, 14.6), "lila", 1.0, celo=(.84, .9), svetlost=-.10), *oba(hrot((3.4, 56.6, -53.6), (0, 1, 0), 3.6, 2.0, "bila", konec=.2))])
    d["Smile"] = (None, B.usmev((0, 60.2, -56.6), 11.6, -1.3, .9, 1.4))
    oci(d, "fial", (8.0, 67.6, -47.6), 8.4, 6.6, 10, "blesk", zlost=.62, bok=16, hl=1.7)
    for j, x, z in (("F", 12.6, -13), ("B", 11.4, 18.6)):
        d["Paw_%sR" % j] = ((12.1 if j == "F" else 10.6, 33, z), noha(x, z, 32, 9.2, "fial", "tmfial", "zlata", zadni=j == "B", sirka=.96)
                            + [deska([(-3.6, -5), (0, -8.4), (3.6, -5), (5.4, 4.4), (0, 7), (-5.4, 4.4)], 2.8, "oranz", (x, 18.6, z - 6.8)), deska([(-2.1, -3), (0, -5), (2.1, -3), (3.3, 2.8), (0, 4.4), (-3.3, 2.8)], 2.4, "tmfial", (x, 18.6, z - 7.8))])
        d["Paw_%sR_Glow" % j] = ((12.1 if j == "F" else 10.6, 33, z), [sv((x + 5.9, 12.6, z), (.09, 1, 0), 12, 7.4)])
    # kridla: vejir ctyr blesku se zaricim jadrem
    U, V = np.array([.922, 0, .387]), np.array([0, 1, .08])
    kr, kg = [blok((13.4, 51.6, -3.0), (9, 11, 9), "tmfial", 1.8, rot=(0, -20, -20))], []
    for i, (u, l, w) in enumerate(((8, 47, 22), (43, 55, 25), (80, 52, 23))):
        a = math.radians(u)
        sm = U * math.cos(a) + V * math.sin(a)
        n = np.cross(U, V)
        k = np.array([13.0, 51.0, -3.0]) + sm * 2 + n * (i * 2.4)
        kr += blesk(k, sm, n, l, w, 3.2, "oranz", "tmfial", BL3, lem=.06)
        kg += blesk(k + sm * 1.5, sm, n, l * .96, w, 3.2, stred="zar", tvar=BL3, lem=.066, jen="jadro")
    d["Wing_R"] = ((8.6, 49, -6), kr)
    d["Wing_R_Glow"] = ((8.6, 49, -6), kg)
    oc = [(0, 38.6, 24, 17), (0, 35.0, 35, 14), (0, 30.4, 46, 11.6), (0, 31.4, 57, 9.6)]
    d["Tail"] = ((0, 38.6, 26), retez(oc, "fial") + [q for i in range(2) for q in [hrot((0, 41 - i * 4.6, 33 + i * 11), (0, 1, .7), 11 - i, 7, "oranz", 4)]]
                 + blesk((0, 28.6, 54.0), (.10, 1, .40), (.75, 0, 1), 62.0, 37.0, 5.6, "oranz", "blesk", BL3) + blesk((-1, 31, 55.0), (-.62, 1, .62), (.75, 0, 1), 36.0, 22.0, 4.6, "oranz", "blesk", BL2, zrc=True)
                 + blesk((1, 30, 55.0), (.42, .42, 1), (1, .2, -.4), 30.0, 19.0, 4.4, "oranz", "blesk", BL2))
    return d


if __name__ == "__main__":
    B.spust("Voltail", BARVY, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA)
