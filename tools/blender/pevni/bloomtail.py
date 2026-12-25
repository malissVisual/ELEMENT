"""Bloomtail ve stylu bloku (kvetinovy kralik): 1 kralicek s poupetem a klopenym uchem, 2 sedi vzprimene s listovym satkem,
3 vysoky stihly zajic s rozkvetlymi paruzky, 4 lesni kral s vetvenym parozim a plastem z listu. Znak druhu je kvet a dlouhe usi.
  blender -b --factory-startup -P tools/blender/pevni/bloomtail.py -- [bez-exportu] [faze=1,4] [snimky=detail]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, osa
from mazlici import norm

MERA = {1: 0.0640, 2: 0.0640, 3: 0.0620, 4: 0.0830}
BARVY = {"telo": 0xA4F2D0, "mata": 0x5FCFA0, "zelena": 0x3FCB82, "tmzelena": 0x178A66, "modrozel": 0x149080, "tmmodrozel": 0x0C5650, "les": 0x1C7A4A, "tmles": 0x0F4A34, "list": 0x6CCB34, "tmlist": 0x2C9A3E, "svlist": 0xC8F04A, "zllist": 0xF2D83C,
         "platek": 0xFF5F94, "svplatek": 0xFFB6D2, "zar": 0xFF6FC4, "zluta": 0xFFD034, "drevo": 0x9A6236, "tmdrevo": 0x5C3824, "bricho": 0xFFF3D4, "ruz": 0xFF9EBC, "nos": 0xF0588A, "kost": 0xFFF4DC, "bila": 0xFFFFFF, "obrys": 0x1E1030, "tvar": 0xFF8FB0}

LIST = [(0, .15), (.42, .5), (1, .05)]
PLATEK = [(0, .15), (.60, .5), (1, .27)]


def lupen(koren, smer, lic, delka, sirka, barva, tl=None, ohyb=.10, tvar=LIST, svetlost=0.0):
    """List nebo platek: hranata deska s hrebenem uprostred (kazda pulka chyta jine svetlo). lic = kam miri, ohyb = spicka klesa od lice."""
    tl = sirka * .22 if tl is None else tl
    V, F = [], []
    for y, w in tvar:
        z, w = ohyb * delka * y * y, w * sirka
        V += [(x, y * delka, z + dz) for x, dz in ((-w, -tl * .3), (0, -tl * .3 - tl * .9 * w / sirka), (w, -tl * .3), (w, tl * .4), (-w, tl * .4))]
    n = len(tvar)
    F = [tuple(range(5)), tuple(range(5 * n - 5, 5 * n))[::-1]] + [(r * 5 + i, r * 5 + (i + 1) % 5, r * 5 + 5 + (i + 1) % 5, r * 5 + 5 + i) for r in range(n - 1) for i in range(5)]
    return B._kus(V, F, 0, barva, osa(smer, -np.array(lic, float)), koren, svetlost)


def kvet(stred, smer, r, barva="platek", jadro="zluta", pocet=5, otevreni=.38, natoceni=0.0, sirka=1.0):
    """Kvet z oddelenych platku; jadro = None vynecha stred."""
    n = norm(np.array(smer, float)); c = np.array(stred, float)
    R = osa(np.cross(n, (1, 0, .001)) if abs(n[1]) > .9 else (0, 1, 0) - n * n[1], -n)
    ven = []
    for i in range(pocet):
        a = 2 * math.pi * i / pocet + math.radians(natoceni)
        rad = R[:, 0] * math.sin(a) + R[:, 1] * math.cos(a)
        ven.append(lupen(c + rad * r * .10 + n * r * .03 * (i % 2), rad + n * otevreni, n - rad * otevreni, r * .95, 2 * r * math.tan(math.pi / pocet) * .80 * sirka, barva, r * .20, .10, PLATEK, .03 * (i % 2)))
    return ven + ([jadro_kvetu(c, n, r, jadro)] if jadro else [])


def jadro_kvetu(stred, smer, r, barva="zluta"):
    n = norm(np.array(smer, float))
    o = [(math.cos(i * math.pi / 3) * r * .27, math.sin(i * math.pi / 3) * r * .27) for i in range(6)]
    return deska(o, r * .34, barva, np.array(stred, float) + n * r * .16, R=osa((0, 1, 0) - n * n[1], -n), zkos=0, svetlost=.06)


def kalich(stred, smer, r, barva="list"):
    """Zeleny kalich zezadu, at kvet neni zezadu hola deska."""
    n = norm(np.array(smer, float))
    o = [(math.cos(i * math.pi / 5) * r * (.46 if i % 2 else .22), math.sin(i * math.pi / 5) * r * (.46 if i % 2 else .22)) for i in range(10)]
    return deska(o, r * .30, barva, np.array(stred, float) - n * r * .06, R=osa((0, 1, 0) - n * n[1], -n), zkos=0)


def ucho(koren, smer, delka, sirka, tl, barva, vnitrek, spicka, vzad=(0, 0, 1), od=.66, konec=.10, pata=.30):
    """Dlouhe zajeci ucho: barva, tmavsi spicka a vnitrek na lici."""
    R = osa(smer, vzad)
    k = np.array(koren, float)
    m = lambda o: [(x * sirka, y * delka) for x, y in o]
    w = .5 - (.5 - konec) * max(od - .55, 0) / .45
    ven = [deska(m([(-pata, -.05), (pata, -.05), (.5, .50), (w, od), (-w, od), (-.5, .50)]), tl, barva, k, R=R)]
    ven.append(deska(m([(-w - .02, od - .02), (w + .02, od - .02), (konec, 1), (-konec, 1)]), tl * 1.12, spicka, k, R=R))
    ven.append(deska(m([(-pata * .5, .03), (pata * .5, .03), (.29, .50), (.06, .86), (-.06, .86), (-.29, .50)]), tl * .5, vnitrek, k - R[:, 2] * tl * .48, R=R, zkos=tl * .08, svetlost=.05))
    return ven


def limec(stred, rx, rz, uhly, delka, sirka, barva, pryc=.45, ohyb=.06):
    """Listy kolem krku dolu; uhel 0 = vpredu, zbytek zrcadlove."""
    ven = []
    for u in uhly:
        a = math.radians(u)
        r = np.array([math.sin(a), 0, -math.cos(a)])
        q = lupen(np.array(stred, float) + r * (rx, 0, rz), r * pryc + (0, -1, 0), r + (0, pryc, 0), delka, sirka, barva, ohyb=ohyb)
        ven += [q] if u % 180 == 0 else oba(q)
    return ven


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


def zadni(x, z, vyska, sirka, delka, chodidlo_l, barva, chodidlo, drap):
    """Zajeci zadni noha vsede: velke stehno a dlouha placata tlapa dopredu."""
    t = sirka * .50
    return [blok((x, vyska * .54, z), (sirka, vyska * .92, delka), barva, sirka * .26, vrch=(.78, .74), posun_vrchu=(-sirka * .06, delka * .06)),
            blok((x + sirka * .06, t / 2, z - delka * .5 + chodidlo_l * .12), (sirka * .96, t, chodidlo_l), chodidlo, t * .26, vrch=(.84, .84)),
            *[blok((x + sirka * (.06 + .30 * i), t * .30, z - delka * .5 - chodidlo_l * .38), (sirka * .24, t * .54, chodidlo_l * .13), drap, vrch=(.8, .6)) for i in (-1, 0, 1)]]


def vetev(body, barva="drevo", zkos=0):
    return retez(body, barva, vztah=(0, 0, 1), pomer=1.0, zkos=zkos)


def baby():
    d = {}
    d["Body"] = ((0, 5, 1.4), [blok((0, 4.7, 1.8), (9.4, 7.2, 9.6), "telo", 1.7, vrch=(.78, .78)), blok((0, 4.0, -3.0), (5.6, 5.0, 1.6), "bricho", .5, vrch=(.84, 1))])
    h = [blok((0, 11.4, -1.4), (12.6, 9.6, 10.4), "telo", 2.2, vrch=(.84, .84)), *oba(blok((1.55, 9.2, -6.7), (3.3, 3.0, 2.2), "bricho", .7, vrch=(.86, .8))), blok((0, 10.9, -7.3), (1.7, 1.2, 1.1), "nos", .3),
         blok((0, 7.75, -7.4), (1.5, 1.5, .7), "bila", .12), *oba(blok((4.9, 8.9, -6.4), (2.0, 1.2, .7), "tvar", .2)),
         *ucho((2.9, 15.4, .6), (.26, 1, .10), 9.0, 4.6, 1.5, "telo", "ruz", "mata"),
         # leve ucho se klopi pres hlavu do strany
         *ucho((-2.9, 15.3, .6), (-.62, 1, .06), 5.0, 4.6, 1.5, "telo", "ruz", "telo", od=.8, konec=.42)[::2], *ucho((-5.6, 19.5, .9), (-.90, -1, -.10), 8.6, 4.8, 1.6, "telo", "ruz", "mata", vzad=(-.1, -.1, 1), pata=.42)]
    # poupe
    h += [spoj((0, 15.4, -2.4), (0, 17.6, -2.5), 1.3, 1.3, "tmlist"), hrot((0, 17.4, -2.5), (0, 1, 0), 5.9, 4.3, "platek", konec=.12, pas=.36, zkos=.45)]
    h += [lupen((math.sin(a) * 1.75, 17.3, -2.5 - math.cos(a) * 1.75), (-math.sin(a) * .10, 1, math.cos(a) * .10), (math.sin(a), .10, -math.cos(a)), 5.0, 3.5, b, 1.1, .14, svetlost=.04) for a, b in ((.55, "svplatek"), (.55 + 2.09, "ruz"), (.55 + 4.19, "ruz"))]
    h += [lupen((math.sin(a) * .9, 16.7, -2.5 - math.cos(a) * .9), (math.sin(a) * .62, 1, -math.cos(a) * .62), (math.sin(a), -.6, -math.cos(a)), 3.7, 3.0, "list", .8, -.16) for a in (.55, 2.12, 3.69, 5.26)]
    d["Head"] = ((0, 7.4, -.2), h)
    d["Beak"] = ((0, 8.1, -2.3), [blok((0, 7.4, -5.6), (4.0, 1.2, 2.8), "bricho", .35, svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 8.75, -7.85), 3.2, .6, .34))
    oci(d, "telo", (3.65, 12.1, -6.55), 4.2, 5.2, 0, "platek", bok=8, hl=.7)
    d["Paw_FR"] = ((2.3, 3.2, -2.2), noha(2.6, -2.6, 3.2, 1.8, "telo", "mata", "bila"))
    d["Paw_BR"] = ((3.4, 3.4, 3.2), zadni(4.3, 3.6, 5.6, 3.6, 5.8, 6.4, "telo", "mata", "bila"))
    d["Tail"] = ((0, 5.4, 6.4), [blok((0, 5.8, 7.6), (4.4, 4.2, 4.0), "bila", 1.2), blok((.9, 7.4, 8.0), (2.4, 2.2, 2.2), "bricho", .6, rot=(20, 0, 24))])
    return d


def junior():
    d = {}
    d["Body"] = ((0, 9, 2), [blok((0, 7.8, 3.0), (13.4, 13.6, 12.6), "zelena", 2.6, vrch=(.74, .70), posun_vrchu=(0, -1.2)), blok((0, 14.6, -.8), (10.0, 9.4, 8.8), "zelena", 1.8, vrch=(.74, .78)), blok((0, 9.8, -4.6), (5.6, 13.0, 1.8), "bricho", .6, vrch=(.84, 1)),
                             *limec((0, 17.6, -1.6), 3.6, 3.4, (0, 45, 90, 135, 180), 6.6, 5.4, "tmlist", .62), *limec((0, 18.8, -1.8), 3.4, 3.2, (22, 67, 112, 157), 5.4, 4.6, "list", .85)])
    h = [blok((0, 23.8, -3.8), (12.0, 9.4, 10.2), "zelena", 2.0, vrch=(.84, .84)), *oba(blok((1.55, 21.6, -9.4), (3.3, 3.2, 2.8), "bricho", .7, vrch=(.86, .8))), blok((0, 23.3, -10.2), (1.8, 1.3, 1.3), "nos", .3),
         blok((0, 20.1, -10.2), (1.7, 1.9, .7), "bila", .12), *oba(blok((4.8, 21.2, -8.7), (1.9, 1.1, .7), "tvar", .2)),
         *oba(ucho((2.9, 27.6, -2.4), (.25, 1, .16), 15.0, 4.8, 1.6, "zelena", "svlist", "tmzelena")),
         # vetvicky misto ruzku
         *oba(vetev([(3.6, 27.2, -6.4, 1.5), (5.8, 30.0, -7.0, 1.3), (6.6, 33.4, -7.0, .9)]) + vetev([(5.6, 29.8, -7.0, 1.1), (8.4, 31.0, -7.4, .8)])),
         *oba([blok((8.6, 31.3, -7.4), (1.9, 1.9, 1.9), "platek", .45, rot=(0, 20, 20)), lupen((6.5, 33.0, -7.0), (.75, 1, -.1), (.2, .1, -1), 4.0, 2.6, "list", .6), lupen((6.2, 31.8, -7.0), (-.9, .8, -.1), (0, .2, -1), 3.0, 2.0, "tmlist", .5)])]
    d["Head"] = ((0, 19.6, -2.3), h)
    d["Beak"] = ((0, 20.5, -4.5), [blok((0, 19.7, -8.0), (4.4, 1.4, 3.6), "bricho", .4, svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 21.0, -10.85), 3.6, .7, .36))
    oci(d, "zelena", (3.55, 24.4, -8.8), 4.0, 4.8, 0, "platek", zlost=.10, bok=9, hl=.75)
    d["Paw_FR"] = ((2.9, 11, -3.4), noha(3.2, -4.6, 11.0, 2.5, "zelena", "tmzelena", "bila", stehno=1.2))
    d["Paw_BR"] = ((4.8, 6.6, 3.4), zadni(6.0, 4.4, 9.6, 4.8, 9.2, 10.0, "zelena", "tmzelena", "bila"))
    k = np.array([4.9, 17.2, 14.6])
    d["Tail"] = ((0, 6, 8.6), retez([(0, 5.4, 8.0, 2.4), (1.4, 6.4, 12.4, 2.1), (3.6, 10.6, 15.0, 1.8), (*k, 1.6)], "tmlist", vztah=(1, 0, 0), pomer=1.0)
                 + [lupen((1.6, 7.0, 12.8), (1, .5, .4), (.2, 1, -.6), 6.0, 3.8, "list"), lupen((3.2, 10.0, 14.8), (-1, .5, .2), (0, 1, -.7), 5.4, 3.4, "svlist")] + kvet(k, (.40, .34, -.85), 6.8, "platek", otevreni=.34) + kvet(k + norm(np.array([.40, .34, -.85])) * .7, (.40, .34, -.85), 4.0, "svplatek", None, natoceni=36) + [kalich(k, (.40, .34, -.85), 6.8)])
    return d


def adult():
    d = {}
    d["Body"] = ((0, 25.4, 1.4), [blok((0, 26.6, -6.4), (11.6, 14.6, 13.4), "modrozel", 2.1, vrch=(.80, .84)), blok((0, 27.6, 3.4), (7.8, 8.4, 13.0), "modrozel", 1.4), blok((0, 27.0, 11.2), (10.4, 12.4, 10.6), "modrozel", 1.9, vrch=(.82, .84)),
                                  *limec((0, 31.0, -8.0), 5.2, 5.4, (0, 36, 72, 108, 144), 12.0, 7.6, "tmlist", .30), *limec((0, 33.4, -9.2), 4.6, 4.6, (18, 54, 90, 126, 162), 9.4, 6.4, "list", .50), *limec((0, 35.4, -10.4), 3.8, 3.8, (0, 40, 80, 120, 160), 7.2, 5.2, "zllist", .75),
                                  *[lupen((0, 31.0 + .5 * i, 1.6 + 5.6 * i), (0, .55, 1), (0, 1, -.5), 9.6, 6.0, b) for i, b in enumerate(("tmlist", "list", "tmlist"))]])
    d["Nape"] = ((0, 32.6, -10.8), retez([(0, 30.0, -9.0, 8.2), (0, 37.6, -12.6, 6.4), (0, 45.6, -15.6, 5.6)], "modrozel", vztah=(0, 0, 1)) + [blok((0, 40.0, -16.4), (3.8, 9.6, 1.6), "bricho", .4, rot=(-19, 0, 0))])
    h = [blok((0, 48.6, -17.4), (10.2, 9.0, 11.0), "modrozel", 1.8, vrch=(.80, .82)), blok((0, 52.6, -17.0), (6.4, 2.0, 7.0), "tmmodrozel", .5, vrch=(.8, .8)), blok((0, 46.4, -24.4), (6.2, 4.8, 5.4), "bricho", 1.0, celo=(.80, .84), vrch=(.80, .86)), blok((0, 48.4, -26.4), (2.2, 1.5, 1.7), "nos", .4),
         *oba(blok((3.3, 51.7, -22.0), (3.8, 1.1, 2.6), "tmmodrozel", .3, rot=(-4, 14, 12))),
         *oba(ucho((3.2, 51.0, -13.8), (.80, .42, 1), 17.0, 6.0, 1.6, "modrozel", "svlist", "tmmodrozel", vzad=(-.55, -.75, .75), od=.62)),
         *oba(hrot((4.2, 46.8, -15.0), (.55, -.15, 1), 6.4, 3.2, "tmmodrozel", 1.5, zkos=0)),
         *oba(vetev([(2.4, 51.8, -18.4, 2.3), (4.4, 55.4, -18.6, 2.0), (7.6, 58.6, -17.6, 1.8), (8.8, 63.0, -17.4, 1.5), (8.0, 66.0, -18.0, 1.2)]) + vetev([(4.6, 55.2, -18.6, 1.6), (4.0, 60.0, -21.4, 1.2)]) + vetev([(7.2, 58.4, -17.6, 1.6), (12.2, 60.2, -17.8, 1.2)]))]
    for k in (kvet((8.0, 66.2, -18.2), (.15, .42, -.88), 5.2, "platek"), kvet((12.6, 60.6, -18.0), (.55, .35, -.75), 4.4, "svplatek"), kvet((3.9, 60.2, -21.6), (-.05, .40, -.9), 3.5, "svplatek"), [lupen((8.6, 61.6, -17.4), (1, .6, 0), (.1, .5, -1), 4.6, 2.8, "list", .6), lupen((6.4, 57.4, -18.0), (-.6, 1, .1), (0, .3, -1), 4.0, 2.4, "tmlist", .6)]):
        h += oba(k)
    d["Head"] = ((0, 44.9, -15), h)
    d["Beak"] = ((0, 45.0, -18.9), [blok((0, 43.9, -22.8), (4.8, 1.5, 6.6), "bricho", .4, celo=(.8, .9), svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 45.6, -27.1), 3.8, .55, .4, .7))
    oci(d, "modrozel", (4.0, 48.9, -21.9), 3.9, 3.9, 6, "platek", zlost=.36, bok=24, hl=.85)
    d["Paw_FR"] = ((4.0, 23.6, -7.6), noha(4.6, -8.0, 23.0, 3.1, "modrozel", "tmmodrozel", "bricho", holen="tmmodrozel"))
    d["Paw_BR"] = ((4.6, 24, 11.4), noha(5.0, 11.4, 23.6, 3.3, "modrozel", "tmmodrozel", "bricho", holen="tmmodrozel", zadni=True, stehno=1.6))
    k, s = np.array([8.6, 42.0, 29.0]), (.45, .36, -.82)
    d["Tail"] = ((0, 26.6, 16.6), retez([(0, 28.0, 15.0, 3.4), (.8, 28.6, 21.0, 2.9), (3.2, 33.0, 26.6, 2.6), (*k, 2.3)], "tmlist", vztah=(1, 0, 0), pomer=1.0)
                 + [lupen((1.0, 29.0, 21.6), (1, .55, .5), (.2, 1, -.6), 9.0, 5.4, "list"), lupen((2.6, 32.0, 25.6), (-1, .6, .3), (0, 1, -.7), 8.4, 5.0, "svlist"), lupen((5.4, 36.6, 27.6), (-1, .7, 0), (0, .6, -1), 7.0, 4.2, "tmlist")]
                 + kvet(k, s, 10.6, "platek", pocet=6, otevreni=.30) + kvet(k + norm(np.array(s)) * 1.2, s, 6.6, "svplatek", None, natoceni=36, otevreni=.55) + [kalich(k, s, 10.6)])
    return d


def lesni_kral():
    d = {}
    # plast: rady listu pres hrbet, po stranach visi dolu
    plast = []
    for z, uhly, l, w, b in ((23, (0, 40, 78, 108), 23, 15, "tmlist"), (13.5, (20, 60, 94), 23, 15, "list"), (4, (0, 40, 78, 108), 21, 14.4, "tmlist"), (-4, (20, 60, 94), 19, 13.6, "list")):
        for u in uhly:
            a = math.radians(u)
            r = np.array([math.sin(a), math.cos(a), 0])
            t = min(12.6 / max(abs(r[0]), 1e-6), 12.4 / max(abs(r[1]), 1e-6)) - 1.0
            sm = np.array([0, 0, 1.0]) * (1 - .55 * math.sin(a)) + np.array([math.cos(a), -math.sin(a), 0]) * math.sin(a) * 1.05 + r * .42
            q = lupen(np.array([0, 40.0 if z < 20 else 37.6, z]) + r * t, sm, r, l * (1 + .14 * math.sin(a)), w, b)
            plast += [q] if u == 0 else oba(q)
    d["Body"] = ((0, 40, 2), [blok((0, 41, -9), (31, 30, 28), "les", 4.6, vrch=(.80, .82)), blok((0, 39.6, 8), (23, 23, 22), "les", 3.6), blok((0, 39, 19.6), (25, 24, 15), "les", 3.8, vrch=(.84, .86)), *plast,
                              *limec((0, 51.0, -13), 10.6, 11.6, (0, 36, 72, 108, 144), 21, 13.6, "tmlist", .36), *limec((0, 57.0, -17.5), 7.4, 8.0, (18, 54, 90), 18.6, 13, "zllist", .62),
                              # drevene ramenni platy s trny
                              *oba([blok((16.4, 50.4, -9), (14.6, 7.4, 18.6), "drevo", 1.6, rot=(0, 0, -30), vrch=(.74, .78)), blok((19.4, 43.6, -9), (5.4, 9.0, 15.0), "tmdrevo", 1.1, rot=(0, 0, 8), celo=(1, .8)), *[hrot(k, sm, l, w, "tmdrevo", zkos=0) for k, sm, l, w in (((17.4, 52.6, -13.4), (.75, 1, -.35), 13.0, 6.0), ((18.6, 51.8, -6.4), (.95, 1, .25), 15.0, 6.4))]])])
    d["Nape"] = ((0, 50, -17.4), retez([(0, 47, -14, 21), (0, 56, -21, 18), (0, 63, -27, 15.6)], "les", vztah=(0, 0, 1)) + [q for u in (0, 42, 84) for q in (lambda k: [k] if u == 0 else oba(k))(
        lupen((math.sin(math.radians(u)) * 7, 61 + math.cos(math.radians(u)) * 6, -22), (math.sin(math.radians(u)), math.cos(math.radians(u)) * .9, 1.0), (math.sin(math.radians(u)), math.cos(math.radians(u)), -.6), 17, 11, "list"))])
    h = [blok((0, 67, -34), (23, 18, 18.6), "les", 3.4, vrch=(.82, .84)), blok((0, 62.6, -46), (14.4, 9.4, 9.6), "bricho", 2.0, celo=(.84, .86), vrch=(.82, .9)), blok((0, 66.8, -49.4), (5.0, 3.2, 3.2), "nos", .8),
         blok((0, 75.4, -34), (18.6, 4.0, 15.6), "tmdrevo", 1.0, vrch=(.86, .86)), blok((0, 73.4, -43.0), (6.4, 9.6, 3.2), "drevo", .8, rot=(-10, 0, 0), vrch=(.6, 1)), *oba(blok((7.2, 73.0, -42.8), (9.6, 3.6, 5.6), "tmdrevo", .9, rot=(-4, 12, 18))),
         *oba(ucho((9.6, 70.0, -31.0), (1, .10, .34), 23.0, 10.4, 3.0, "les", "svlist", "tmles", vzad=(-.30, -.25, 1), od=.62)),
         *oba(vetev([(4.6, 74.6, -33, 6.6), (10.4, 80.0, -31.5, 6.0), (18.6, 84.0, -30.5, 5.2), (24.6, 91.6, -30.5, 4.6), (25.6, 101.0, -32.0, 3.8), (23.0, 106.6, -34.4, 3.0)]) + vetev([(9.6, 79.4, -31.6, 4.6), (10.0, 87.4, -35.0, 3.8), (11.6, 95.0, -38.6, 3.0)])
              + vetev([(18.0, 83.6, -30.5, 4.6), (27.4, 84.0, -31.5, 3.8), (35.0, 89.0, -33.6, 3.0)]) + vetev([(24.6, 91.0, -30.5, 3.8), (33.6, 101.0, -31.0, 2.8)]))]
    zar, konce = [], (((22.8, 107.0, -34.6), (.05, .45, -.88), 9.8, "zar"), ((35.6, 89.4, -34.0), (.60, .30, -.75), 8.6, "zar"), ((11.8, 95.6, -39.0), (0, .45, -.88), 7.0, "platek"), ((33.8, 101.6, -31.2), (.50, .55, -.70), 7.2, "platek"))
    for kde, sm, r, b in konce:
        if b == "zar":
            zar += oba(kvet(kde, sm, r, "zar", None)); h += oba(jadro_kvetu(kde, sm, r))
        else:
            h += oba(kvet(kde, sm, r, b))
    h += oba([lupen((25.4, 97.0, -31.4), (1, .5, -.1), (.1, .4, -1), 9.0, 5.6, "list"), lupen((14.0, 82.0, -31.0), (.25, -1, -.2), (.1, .2, -1), 9.0, 5.4, "svlist"), lupen((28.0, 84.0, -31.6), (.3, -1, -.1), (.1, .2, -1), 8.6, 5.2, "list")])
    d["Head"] = ((0, 61.5, -25.7), h)
    d["Head_Glow"] = ((0, 61.5, -25.7), zar)
    # vous z listu jde s celisti
    d["Beak"] = ((0, 61.5, -33.2), [blok((0, 57.0, -43.4), (12.6, 3.8, 12.6), "bricho", 1.0, celo=(.84, .9), svetlost=-.10), lupen((0, 56.6, -46.4), (0, -1, -.16), (0, .1, -1), 15.0, 8.4, "list"), *oba(lupen((3.6, 56.6, -44.0), (.34, -1, -.06), (.3, .1, -1), 12.0, 7.4, "tmlist"))])
    d["Smile"] = (None, B.usmev((0, 61.2, -50.9), 8.4, -.9, .8, 1.1))
    oci(d, "les", (7.4, 67.8, -42.9), 8.0, 6.6, 10, "svlist", zlost=.56, bok=16, hl=1.6)
    for j, x, z in (("F", 12.0, -12), ("B", 11.4, 18.6)):
        d["Paw_%sR" % j] = ((10.8, 34, z), noha(x, z, 33, 9.0, "les", "tmdrevo", "drevo", zadni=j == "B", sirka=.96)
                            + [lupen(np.array([x, 15.4, z]) + r * 4.2, r * .55 + (0, -1, 0), r, 9.6, 7.0, "list") for r in (np.array([math.sin(a), 0, -math.cos(a)]) for a in (0, 1.4, 3.14, 4.88))]
                            + [deska([(-3.8, -4), (0, -7), (3.8, -4), (5.4, 4), (0, 7), (-5.4, 4)], 3.0, "drevo", (x, 23.4, z - 6.6))])
    k1, k2, k3 = np.array([0, 80, 58.0]), np.array([-19, 62, 58.0]), np.array([19, 60, 56.0])
    st = lambda b: retez(b, "tmlist", vztah=(1, 0, 0), pomer=1.0, zkos=0)
    t = st([(0, 41, 24, 10), (0, 43, 37, 8), (0, 53, 49, 6.8), (0, 67, 56, 5.8), (*k1, 5)]) + st([(0, 46, 43, 5.4), (-9, 51, 53, 4.6), (*k2, 3.8)]) + st([(0, 45, 42, 5.4), (9, 49, 51, 4.6), (*k3, 3.8)])
    t += [lupen((0, 44, 39), (sx, .35, .7), (0, 1, -.6), 20, 11, b) for sx, b in ((-.9, "list"), (.9, "svlist"))] + [lupen((0, 60, 53), (sx, .5, .35), (0, .8, -1), 15, 8.6, b) for sx, b in ((-1, "zllist"), (1, "list"))]
    gl = []
    for c, sm, r in ((k1, (0, .40, -.80), 19), (k2, (-.55, .36, -.72), 14), (k3, (.55, .36, -.72), 14)):
        n = norm(np.array(sm, float))
        t += kvet(c, sm, r, "platek", None, pocet=6, otevreni=.28) + [jadro_kvetu(c + n * r * .14, sm, r * .9), kalich(c, sm, r)]
        gl += kvet(c + n * r * .10, sm, r * .62, "zar", None, natoceni=36, otevreni=.55)
    d["Tail"] = ((0, 41, 29), t)
    d["Tail_Glow"] = ((0, 41, 29), gl)
    return d


if __name__ == "__main__":
    B.spust("Bloomtail", BARVY, {1: baby, 2: junior, 3: adult, 4: lesni_kral}, MERA)
