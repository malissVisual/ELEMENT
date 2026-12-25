"""Dunerake (poustni fenek) ve stylu bloku: 1 usaty drobek, 2 hravy poklon s klopenym uchem, 3 stihla liska s hrivou z dun, 4 poustni vladce s vejirem peti ocasu.
Znak druhu: obri usi, tyrkysovy drahokam na cele, bila spicka ocasu.
  blender -b --factory-startup -P tools/blender/pevni/dunerake.py -- [bez-exportu] [faze=1,4] [snimky=zezadu,bok]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np
import bloky as B
from bloky import blok, deska, hrot, spoj, oba
from mazlici import otoceni, v

MERA = {1: 0.0580, 2: 0.0840, 3: 0.0700, 4: 0.0800}
BARVY = {"telo": 0xFFD084, "krem": 0xFFF3D6, "ucho": 0xFF9E86, "hneda": 0xC8743A, "zluta": 0xFFAE22, "cihla": 0x8E3F2A, "rezava": 0xE8581A, "tma": 0x431A26, "siena": 0x8C3220,
         "duna": 0xF08A2A, "pisek": 0xFFC85A, "zlato": 0xFFC21E, "tyrkys": 0x22C4DC, "zar": 0x35F5E6, "kost": 0xFFF6E0, "obrys": 0x1E1030, "bila": 0xFFFFFF, "nos": 0x2A1424, "tvar": 0xFF8E78}


# ------------------------------------------------------------------ stavebni kousky druhu

def ucho(koren, rady, tl, vne, spicka, rot, rez=3, vnitrek="ucho", lem=0.9):
    """Obri ucho ze tri desek: vnejsi, tmavsi spicka a ruzovy vnitrek vepredu. rady = [(vlevo, vpravo, y)] odspodu, rez = rada, kde zacina spicka."""
    R, k = otoceni(*rot), np.array(koren, float)
    obrys = lambda r: [(b, y) for _, b, y in r] + [(a, y) for a, _, y in reversed(r)]
    y0, y1 = rady[0][2], rady[-1][2]
    dovnitr = [(a + lem, b - lem, y0 + (y - y0) * .90 + lem * .2) for a, b, y in rady[:-1] if b - a > 2.6 * lem]
    a, b, y = rady[rez]
    spic = [(a - .16 * tl, b + .16 * tl, y - .1 * tl)] + [(p - .12 * tl, q + .12 * tl, r + .1 * tl) for p, q, r in rady[rez + 1:]]
    return [deska(obrys(rady[:rez + 1]), tl, vne, k, R=R), deska(obrys(spic), tl * 1.16, spicka, k, R=R), deska(obrys(dovnitr), tl * .7, vnitrek, k + R @ v(0, 0, -tl * .42), R=R, zkos=tl * .12)]


KOSO = [(0, 1), (.36, .52), (.72, 0), (.36, -.52), (0, -1), (-.36, -.52), (-.72, 0), (-.36, .52)]


def drahokam(stred, r, rot=(0, 0, 0), ram="zlato", kamen="tyrkys"):
    """Kosoctverec: zlaty ram a kamen v nem. Vrati (ram, kamen)."""
    R, s = otoceni(*rot), np.array(stred, float)
    o = [(0, 1), (.74, 0), (0, -1), (-.74, 0)]
    return ([deska([(x * r * 1.46, y * r * 1.46) for x, y in o], r * .62, ram, s, R=R)] if ram else [],
            [deska([(x * r, y * r) for x, y in o], r * .74, kamen, s + R @ v(0, 0, -r * .20), R=R, zkos=r * .20, svetlost=.10)])


def tlapa(x, z, h, s, barva, ponozka, predel, zadni=False, drap="kost", sirka=1.0, stehno=1.35):
    """Lisci noha: stehno v barve tela, od predelu dolu tmava ponozka, siroka tlapa s drapy."""
    w = s * sirka
    koleno, kz = h * .52, z + (-.30 * s if zadni else .22 * s)
    y0 = s * .6
    bod = lambda y: (x, y, z + (kz - z) * (y - y0) / (koleno - y0))
    ven = [spoj((x, h, z + (.30 * s if zadni else 0)), (x, koleno, kz), w * stehno * 1.2, s * stehno * 1.4, barva, konec=.80, presah=.10)]
    ven.append(spoj((x, koleno, kz), bod(predel), w * 1.0, s * 1.1, barva, konec=.96, presah=.12, svetlost=-.04))
    ven.append(spoj(bod(predel), bod(y0), w * 1.14, s * 1.24, ponozka, konec=.94, presah=.05))
    ven.append(blok((x, s * .42, z - .28 * s), (w * 1.62, s * .84, s * 2.05), ponozka, vrch=(.82, .78), posun_vrchu=(0, .12 * s)))
    for dx in (-1, 0, 1):
        ven.append(blok((x + dx * w * .50, s * .24, z - 1.36 * s), (w * .36, s * .46, s * .52), drap, vrch=(.8, .55), posun_vrchu=(0, .1 * s)))
    return ven


def ocas(body, barvy, tl=.86, vztah=(0, 1, 0)):
    """Hunaty ocas: clanky se smi i rozsirovat. body = [(x, y, z, sirka)], barva pro kazdy clanek."""
    return [spoj(p[:3], q[:3], p[3], p[3] * tl, b, konec=q[3] / p[3], presah=.10, vztah=vztah, svetlost=0 if i % 2 else .03) for i, (p, q, b) in enumerate(zip(body[:-1], body[1:], barvy))]


PERO = [(-3.4, 4.6), (-3.8, -2.6), (0, -8.6), (3.8, -2.6), (3.4, 4.6)]


def limec(stred, ab, uhly, m, barva, naklon=16, zved=0.0, tl=2.4, siroke=1.0):
    """Vrstva hrivy jako navata duna: petiuhelnikove desky kolem krku, spodkem ven."""
    ven = []
    for u in uhly:
        r = math.radians(u)
        k = deska([(x * m * siroke, y * m) for x, y in PERO], tl * m, barva, (stred[0] + ab[0] * math.sin(r), stred[1] + zved * (1 - math.cos(r)), stred[2] - ab[1] * math.cos(r)), (naklon, -u, 0))
        ven += [k] if u in (0, 180) else oba(k)
    return ven


def chomac(koren, m, barva, rot, tl=1.3):
    """Licni chmyri: deska se tremi zuby do strany (vpravo)."""
    return deska([(-1.2 * m, -1.9 * m), (2.0 * m, -2.5 * m), (1.9 * m, -1.3 * m), (3.4 * m, -.9 * m), (2.7 * m, .1 * m), (3.7 * m, 1.3 * m), (-1.2 * m, 1.7 * m)], tl, barva, koren, rot)


def vicka(d, barva):
    """Vicka v barve obliceje; stavebnice je dela v barve "telo"."""
    for j in "RL":
        d["Lid_" + j][1][0].uv[:, 0] = B.P.uv(barva, [.5])[0, 0]


def zvetsi_hlavu(d, stred, m):
    """Cela hlava i s oblicejem vetsi kolem bodu stred."""
    for jm in ("Head", "Head_Glow", "Beak", "Smile", "Eye_R", "Eye_L", "Shine_R", "Shine_L", "Lid_R", "Lid_L"):
        for k in d[jm][1] if jm in d else []:
            k.V = v(*stred) + (k.V - v(*stred)) * m


# ------------------------------------------------------------------ podoby

def baby():
    d = {}
    d["Body"] = ((0, 3.9, 1.2), [blok((0, 4.5, 1.6), (7.6, 5.8, 8.0), "telo", 1.2, vrch=(.84, .84)), blok((0, 4.3, -2.5), (5.0, 4.6, 1.5), "krem", .5, vrch=(.86, 1)),
                                 deska([(-2.6, 1.6), (-2.4, -.6), (-1.1, -.2), (0, -2.0), (1.1, -.2), (2.4, -.6), (2.6, 1.6)], 1.3, "krem", (0, 5.2, -3.2))])
    ram, kam = drahokam((0, 14.3, -5.95), 1.25, (12, 0, 0))
    h = [blok((0, 11.0, -1.2), (12.6, 9.2, 10.2), "telo", 1.9, vrch=(.86, .86)), blok((0, 7.9, -1.4), (12.9, 3.2, 10.5), "krem", .9, vrch=(.98, .98)),
         blok((0, 8.8, -7.0), (4.8, 3.1, 3.0), "krem", .7, celo=(.76, .78), vrch=(.84, .9), posun_cela=(0, .1)), blok((0, 9.9, -8.5), (1.9, 1.2, 1.0), "nos", .3),
         *oba(blok((4.7, 8.2, -6.6), (1.7, .95, .7), "tvar", .2)), *oba(chomac((6.0, 8.2, -.6), .95, "krem", (0, -22, 0))),
         hrot((0, 14.8, -2.6), (0, 1, -.35), 3.0, 2.2, "krem", 1.5), *oba(hrot((1.4, 14.8, -2.0), (.55, 1, -.1), 2.4, 1.8, "telo", 1.3)), *ram, *kam]
    rady = [(-2.0, 2.3, 0), (-3.5, 3.8, 3.4), (-3.5, 4.1, 6.4), (-2.1, 3.3, 9.8), (.3, 1.5, 14.4)]
    h += [q for k in ucho((4.4, 14.0, .2), rady, 1.5, "telo", "hneda", (-4, -14, -27)) for q in oba(k)]
    d["Head"] = ((0, 6.2, -.1), h)
    d["Beak"] = ((0, 6.8, -2.1), [blok((0, 7.0, -5.6), (3.8, 1.0, 5.0), "krem", .3, celo=(.8, .9), svetlost=-.10)])
    d["Smile"] = (None, B.usmev((0, 8.15, -8.45), 3.0, .6, .34))
    B.oci(d, (3.6, 11.4, -6.1), 4.1, 5.1, 0, "tyrkys", bok=9, hl=.7)
    d["Paw_FR"] = ((2.0, 2.9, -1.6), B.noha(2.4, -1.6, 3.2, 1.9, "telo", "hneda"))
    d["Paw_BR"] = ((2.6, 2.6, 3.2), B.noha(2.6, 3.8, 3.2, 1.9, "telo", "hneda", zadni=True))
    d["Tail"] = ((0, 3.4, 4.6), ocas([(0, 3.8, 4.8, 2.2), (1.8, 4.0, 7.2, 3.2), (4.8, 5.0, 8.4, 4.4), (7.2, 7.4, 8.0, 4.2)], ["telo"] * 3) + [hrot((7.0, 7.0, 8.0), (.35, 1, -.10), 5.0, 4.8, "krem", 4.1, pas=.30)])
    return d


def junior():
    d = {}
    lim = limec((0, 11.0, -6.8), (3.6, 3.8), (0, 42, 84), .62, "krem", 14, .8)
    d["Body"] = ((0, 9.4, .4), [blok((0, 7.6, -5.0), (9.4, 8.6, 8.6), "zluta", 1.5, vrch=(.86, .86)), blok((0, 10.0, .4), (8.2, 7.4, 10.0), "zluta", 1.3, rot=(28, 0, 0)), blok((0, 12.4, 6.0), (10.8, 9.6, 9.0), "zluta", 1.7, vrch=(.84, .84)),
                                blok((0, 6.9, -9.0), (6.6, 6.4, 1.6), "krem", .5, vrch=(.86, 1)), *lim])
    ram, kam = drahokam((0, 18.9, -14.15), 1.35, (12, 0, 0))
    h = [blok((0, 15.4, -9.2), (12.2, 9.4, 10.4), "zluta", 1.8, vrch=(.84, .86)), blok((0, 12.0, -9.4), (12.5, 3.0, 10.6), "krem", .9, vrch=(.98, .98)),
         blok((0, 13.0, -16.0), (5.8, 3.8, 5.0), "krem", .8, celo=(.70, .76), vrch=(.80, .94), posun_cela=(0, .1)), blok((0, 15.0, -15.4), (3.6, 1.6, 3.6), "zluta", .5, celo=(.7, .8)), blok((0, 14.7, -18.2), (2.2, 1.4, 1.2), "nos", .3),
         *oba(chomac((5.8, 12.6, -8.6), 1.15, "krem", (0, -26, 0), 1.6)), hrot((.3, 19.2, -11.0), (.25, 1, -.45), 4.2, 2.7, "krem", 1.9), hrot((-1.6, 19.2, -9.8), (-.6, 1, -.1), 3.4, 2.3, "zluta", 1.7), hrot((2.0, 19.2, -9.6), (.8, 1, 0), 3.2, 2.2, "zluta", 1.6), *ram, *kam]
    rady = [(-1.9, 2.1, 0), (-3.1, 3.3, 3.4), (-3.0, 3.5, 6.6), (-1.8, 2.8, 9.8), (.2, 1.2, 14.2)]
    h += ucho((4.0, 18.8, -7.6), rady, 1.6, "zluta", "cihla", (-6, -14, -16))
    # leve ucho se v pulce lame a pada do strany
    R = lambda a: (-4, 14, a)
    k = np.array((-4.0, 18.8, -7.6))
    h += [deska([(1.8, 0), (2.7, 3.4), (2.6, 7.0), (-2.6, 5.8), (-2.6, 3.0), (-1.5, 0)], 1.6, "zluta", k, R(24)), deska([(.9, .9), (1.7, 3.4), (1.7, 5.8), (-1.7, 5.0), (-1.7, 3.0), (-.7, .9)], 1.1, "ucho", k + v(-.15, 0, -.68), R(24), zkos=.2)]
    k2 = k + otoceni(*R(24)) @ v(0, 5.6, -.25)
    h += [q for q in ucho(k2, [(-2.4, 2.4, -.6), (-2.6, 2.6, 2.4), (-1.9, 2.1, 5.2), (-.5, .7, 8.4)], 1.7, "zluta", "cihla", (-4, 14, 124), rez=2)]
    d["Head"] = ((0, 11.7, -7.7), h)
    d["Beak"] = ((0, 12.3, -10.3), [blok((0, 10.9, -14.1), (4.6, 1.3, 7.0), "krem", .4, celo=(.76, .9), svetlost=-.10)])
    d["Smile"] = (None, B.usmev((0, 12.5, -18.45), 3.9, .8, .42, .5))
    B.oci(d, (3.6, 16.2, -14.2), 3.8, 4.4, -4, "tyrkys", zlost=.18, bok=10, hl=.8)
    vicka(d, "zluta")
    d["Paw_FR"] = ((3.0, 6.0, -6.4), [spoj((3.9, 6.4, -6.0), (4.0, 2.2, -9.4), 3.4, 3.8, "zluta", konec=.86), blok((4.0, 1.4, -10.6), (4.4, 2.6, 6.0), "cihla", .5, vrch=(.84, .80), posun_vrchu=(0, .3)),
                                      *[blok((4.0 + x * 1.35, .7, -13.5), (.95, 1.25, 1.3), "kost", vrch=(.8, .55), posun_vrchu=(0, .2)) for x in (-1, 0, 1)]])
    d["Paw_BR"] = ((3.2, 10.4, 5.8), tlapa(4.2, 6.4, 11.4, 2.9, "zluta", "cihla", 4.6, zadni=True, stehno=1.45))
    d["Tail"] = ((0, 13.6, 8.8), ocas([(0, 14.6, 8.8, 3.4), (0, 17.0, 12.2, 5.0), (1.0, 21.6, 14.6, 7.6), (3.0, 26.0, 14.0, 7.6)], ["cihla", "zluta", "zluta"], vztah=(0, 0, 1)) + [hrot((2.8, 25.4, 14.0), (.42, 1, -.28), 8.8, 8.4, "krem", 6.6, pas=.26)])
    return d


def adult():
    d = {}
    b = [blok((0, 23.4, -6.4), (10.0, 13.6, 11.6), "rezava", 1.9, vrch=(.80, .84)), blok((0, 24.4, 2.6), (6.6, 7.4, 13.0), "rezava", 1.3), blok((0, 24.0, 10.2), (8.4, 9.2, 8.4), "rezava", 1.5, vrch=(.84, .84)), blok((0, 28.6, 3.6), (3.4, 1.8, 15.0), "tma", .5)]
    # hriva ve trech vrstvach jako navate duny
    b += limec((0, 27.0, -7.8), (5.2, 5.4), (0, 45, 90, 135), 1.02, "duna", 16, .6) + limec((0, 31.0, -9.6), (4.2, 4.6), (22, 67, 112), .94, "pisek", 18, .6) + limec((0, 34.4, -11.4), (3.2, 3.9), (0, 45, 90, 135), .80, "krem", 18, .5)
    d["Body"] = ((0, 23.4, 1.4), b)
    d["Nape"] = ((0, 30, -11), [spoj((0, 28.0, -8.6), (0, 41.4, -15.6), 6.0, 5.6, "rezava", konec=.86), blok((0, 37.4, -16.4), (3.6, 7.0, 1.6), "krem", .4, rot=(-26, 0, 0))])
    ram, kam = drahokam((0, 47.1, -21.0), 1.35, (22, 0, 0))
    h = [blok((0, 44.0, -17.4), (10.0, 8.4, 9.6), "rezava", 1.5, vrch=(.80, .84)), blok((0, 41.0, -17.6), (10.2, 2.8, 9.8), "krem", .8, vrch=(.98, .98)),
         blok((0, 41.7, -25.4), (5.0, 3.6, 8.8), "krem", .5, celo=(.68, .72), vrch=(.80, .94), posun_cela=(0, .1)), blok((0, 43.8, -24.0), (3.6, 1.8, 8.2), "rezava", .5, celo=(.62, .7), rot=(-5, 0, 0)), blok((0, 43.0, -29.7), (2.0, 1.4, 1.2), "nos", .3),
         *oba(blok((2.9, 47.2, -22.0), (4.0, 1.2, 1.8), "tma", .3, rot=(-6, -10, 18))), *oba(hrot((4.35, 44.5, -21.6), (.02, .16, 1), 4.8, 1.9, "tma", 1.1, vztah=(1, 0, 0), pas=.2)),
         *oba(chomac((4.4, 41.4, -15.6), 1.35, "krem", (0, -46, -6), 1.6)), *oba(chomac((4.4, 44.6, -14.4), 1.0, "rezava", (0, -50, 8), 1.4)), *ram, *kam]
    rady = [(-1.7, 1.9, 0), (-3.0, 3.2, 4.0), (-2.9, 3.3, 7.8), (-1.7, 2.6, 11.8), (.1, 1.1, 17.2)]
    h += [q for k in ucho((2.9, 47.0, -15.2), rady, 1.5, "rezava", "tma", (-8, -20, -17), lem=.75) for q in oba(k)]
    d["Head"] = ((0, 40.1, -14.2), h)
    d["Beak"] = ((0, 40.5, -18.2), [blok((0, 39.6, -23.6), (3.9, 1.2, 10.4), "krem", .35, celo=(.66, .9), svetlost=-.10)])
    d["Smile"] = (None, B.usmev((0, 41.1, -29.85), 2.0, .35, .34, .5))
    B.oci(d, (3.3, 44.9, -21.9), 3.3, 2.7, 9, "tyrkys", zlost=.6, bok=20, hl=.8)
    vicka(d, "rezava")
    zvetsi_hlavu(d, (0, 40, -14.5), 1.1)
    d["Paw_FR"] = ((3.4, 21.2, -7.8), tlapa(3.8, -8.0, 21.6, 2.8, "rezava", "tma", 9.4))
    d["Paw_BR"] = ((3.6, 21.8, 10.4), tlapa(3.8, 11.0, 22.6, 2.9, "rezava", "tma", 9.4, zadni=True, stehno=1.6))
    t = ocas([(0, 25.0, 13.6, 3.6), (0, 24.0, 20.0, 5.0), (0, 22.4, 26.6, 9.0), (0, 23.4, 35.0, 10.6), (0, 27.6, 41.6, 8.8)], ["tma", "rezava", "rezava", "rezava"])
    t += [hrot((0, 26.8, 40.6), (0, .85, 1), 13.0, 9.6, "krem", 8.4, pas=.24, vztah=(0, 1, 0))]
    t += [hrot((0, 26.4, 26.6), (0, .55, 1), 7.4, 4.6, "duna", 2.6), hrot((0, 27.8, 34.0), (0, .75, 1), 7.0, 4.4, "pisek", 2.6)] + oba([hrot((4.0, 22.8, 28.0), (.45, -.05, 1), 7.6, 4.0, "duna", 3.0), hrot((4.4, 24.2, 35.0), (.42, .25, 1), 7.0, 4.0, "pisek", 3.0)])
    d["Tail"] = ((0, 24.4, 15.6), t)
    return d


def vladce():
    d = {}
    sv = lambda *a, **k: blok(*a, **k, svetlost=.3)
    b = [blok((0, 39.4, -9), (30, 28, 25), "siena", 4.2, vrch=(.80, .82)), blok((0, 38.4, 8), (20, 19, 20), "siena", 3.2), blok((0, 38, 18.6), (23.6, 21, 14), "siena", 3.4, vrch=(.84, .84)), deska([(-9, 10), (-9.4, -3), (-5.4, -8), (-3.4, -5.4), (0, -12), (3.4, -5.4), (5.4, -8), (9.4, -3), (9, 10)], 4, "krem", (0, 35, -21))]
    b += limec((0, 47.0, -11.0), (13.4, 12.2), (52, 100), 2.05, "duna", 16, 2, siroke=1.05) + limec((0, 54.0, -15.4), (10.6, 10.4), (62, 98, 134), 1.95, "pisek", 18, 1.6)
    # zlaty limec faraona: pruhy zlata a tyrkysu pres hrud
    for u in (0, 30, 60):
        r = math.radians(u)
        s = (11.8 * math.sin(r), 49.0 + 3.0 * (1 - math.cos(r)), -14.6 - 10.4 * math.cos(r))
        R = otoceni(16, -u, 0)
        for y, w, h, b_, z in ((0, 3.5, 10.4, "zlato", 0), (1.4, 2.9, 2.6, "tyrkys", -.9), (-3.0, 2.9, 1.6, "tyrkys", -.9)):
            k = deska([(-w, h / 2), (-w * 1.06, -h / 2), (w * 1.06, -h / 2), (w, h / 2)], 2.4, b_, np.array(s) + R @ v(0, y, z), R=R)
            b += [k] if u == 0 else oba(k)
    ram, kam = drahokam((0, 40.0, -25.4), 4.4, (4, 0, 0), kamen="zar")
    b += ram
    # naramenky: dva zlate platy pres sebe, tmavy stred a tyrkys
    R = otoceni(0, -90, 0) @ otoceni(14, 0, 0)
    for stred, m, barva, tl in (((17.4, 43.0, -10), 1.0, "zlato", 4.6), ((17.6, 49.6, -10), .92, "zlato", 6.0), ((19.4, 49.2, -10), .60, "tma", 5.0)):
        b += oba(deska([(x * m, y * m) for x, y in ((-9, -5), (0, -11), (9, -5), (8, 6), (0, 9), (-8, 6))], tl, barva, stred, R=R))
    b += oba(drahokam((22.0, 49.4, -10), 2.7, (0, -90, 0), ram=None)[1]) + oba(hrot((17.0, 56.0, -9), (.75, 1, .15), 11, 6.4, "zlato"))
    b += oba([deska([(-6.4, -5), (0, -9), (6.4, -5), (5.6, 5), (0, 7.4), (-5.6, 5)], 4.0, "zlato", (13.6, 41, 19), (0, -90, 0)), *drahokam((15.6, 41, 19), 2.4, (0, -90, 0), ram=None)[1]])
    b += [hrot((0, 48 - i * .6, 1 + i * 8.0), (0, .8, 1), 11 - i, 7.4, "duna" if i % 2 else "pisek", 4) for i in range(3)]
    d["Body"] = ((0, 38, 1.6), b)
    d["Glow"] = ((0, 38, 1.6), kam)
    d["Nape"] = ((0, 48, -17), [spoj((0, 46, -14), (0, 62, -26), 17, 16, "siena", konec=.94), *limec((0, 60.4, -20.4), (8.6, 8.0), (0, 40, 78, 116, 150), 1.7, "krem", 17, 1.2)])
    ram, kam = drahokam((0, 75.6, -40.2), 3.3, (12, 0, 0), kamen="zar")
    h = [blok((0, 67, -31), (23, 18, 20), "siena", 3.2, vrch=(.82, .84)), blok((0, 60.4, -31.4), (23.4, 6, 20.4), "krem", 1.7, vrch=(.98, .98)),
         blok((0, 62.0, -46.4), (13.0, 8.4, 14), "krem", 1.2, celo=(.74, .76), vrch=(.82, .94)), blok((0, 66.6, -44.6), (9.4, 4.2, 14), "siena", 1.0, celo=(.70, .74), rot=(-4, 0, 0)), blok((0, 65.0, -53.2), (4.8, 3.2, 2.6), "nos", .7),
         *oba(blok((6.8, 73.2, -41.4), (9.4, 3.2, 4.6), "tma", .8, rot=(-6, -8, 18))), *oba(hrot((10.4, 67.2, -40.4), (.02, .16, 1), 11, 4.2, "tma", 2.4, vztah=(1, 0, 0), pas=.2)),
         *oba(chomac((10.4, 61.4, -27.4), 3.2, "krem", (0, -44, -8), 3.4)), *oba(chomac((10.4, 68.6, -25), 2.6, "pisek", (0, -48, 8), 3.0)),
         # celenka
         blok((0, 75.0, -30.8), (21.6, 4.2, 19.4), "zlato", 1.0, vrch=(.97, .97)), *ram, *oba(hrot((5.6, 76.4, -39.0), (.30, 1, -.08), 9, 4.4, "zlato", 3))]
    rady = [(-3.6, 4.0, 0), (-6.2, 6.8, 8), (-6.0, 7.0, 16), (-3.6, 5.6, 24.5), (.2, 2.4, 35.5)]
    R = (-9, -20, -20)
    h += [q for k in ucho((7.2, 74.6, -26.6), rady, 3.4, "siena", "tma", R, lem=1.6) for q in oba(k)]
    prst = np.array((7.2, 74.6, -26.6)) + otoceni(*R) @ v(.4, 14.4, 0)
    h += oba(deska([(-7.0, -1.5), (7.9, -1.5), (7.9, 1.5), (-7.0, 1.5)], 7.4, "zlato", prst, R))
    d["Head"] = ((0, 59.3, -24.4), h)
    d["Head_Glow"] = ((0, 59.3, -24.4), kam)
    d["Beak"] = ((0, 59.75, -32.3), [blok((0, 57.0, -42.2), (10.0, 2.8, 17.8), "krem", .8, celo=(.70, .9), svetlost=-.10)])
    d["Smile"] = (None, B.usmev((0, 60.4, -53.4), 5.4, -.8, .85, 1.2))
    B.oci(d, (7.6, 68.2, -41.0), 7.8, 6.0, 10, "zar", zlost=.66, bok=16, hl=1.7)
    vicka(d, "siena")
    zvetsi_hlavu(d, (0, 60, -25), 1.17)
    for j, x, z in (("F", 11.6, -12), ("B", 10.8, 19)):
        d["Paw_%sR" % j] = ((10.2 if j == "F" else 9.4, 32, -12 if j == "F" else 18.2), tlapa(x, z, 33, 8.4, "siena", "tma", 13, zadni=j == "B", drap="zlato") + [blok((x, 13.2, z + (.6 if j == "F" else -.8)), (11.6, 3.6, 12.4), "zlato", .9)])
    # vejir peti ocasu, spicky zari
    t, g = [blok((0, 40.6, 28.4), (11.4, 10.4, 6), "zlato", 1.6)], []
    for i, (u, l) in enumerate(((0, 1.0), (32, .95), (64, .86))):
        r = math.radians(u); s, c = math.sin(r), math.cos(r)
        bod = lambda q, z, w: (s * q * l, 41 + c * q * l + 2 * (1 - c), 28 + z + i * 2.2, w * l)
        p = [bod(0, 0, 7.4), bod(16, 7, 9.0), bod(34, 13, 14.6), bod(52, 16.4, 15.4)]
        k = ocas(p, ["siena", "duna", "pisek"], .50, (0, 0, 1))
        sp = [hrot(p[-1][:3], np.array(bod(80, 15, 1)[:3]) - np.array(p[-1][:3]), 28 * l, 16.6 * l, "zar", 8.6 * l, pas=.26)]
        t += k if u == 0 else oba(k)
        g += sp if u == 0 else oba(sp)
    d["Tail"] = ((0, 40.6, 27), t)
    d["Tail_Glow"] = ((0, 40.6, 27), g)
    return d


if __name__ == "__main__":
    B.spust("Dunerake", BARVY, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA)
