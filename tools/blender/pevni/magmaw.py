"""Magmaw ve stylu bloku: lavovy krab se sopkou na zadech.
1 koralovy krabik, sama hlava; 2 boxer s obrimi klepety nad hlavou; 3 pancirnik na vysokych pavoucich nohach; 4 sopecny titan.
  blender -b --factory-startup -P tools/blender/pevni/magmaw.py -- [bez-exportu] [faze=1,4] [snimky=detail]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np
import bloky as B
from bloky import blok, deska, hrot, spoj, oba
from mazlici import otoceni, v

MERA = {1: 0.072, 2: 0.086, 3: 0.102, 4: 0.0975}
BARVY = {"telo": 0xFF7D5E, "bricho": 0xFFE3B0, "oranz": 0xFF5A1F, "toranz": 0xD93A18, "rubin": 0xC91F2E, "krev": 0xA0172E, "tkrev": 0x74122A,
         "sopka": 0x8A5468, "tsopka": 0x6B3D54, "cedic": 0x443754, "tcedic": 0x2C2240, "scedic": 0x64547A,
         "zlata": 0xFFC52E, "zluta": 0xFFE45A, "ohen": 0xFF8A1E, "lava": 0xFFA21A, "kost": 0xFFF1D0, "bila": 0xFFFFFF, "obrys": 0x1E1030, "tvar": 0xFF5468, "tma": 0x5A1024}


# ------------------------------------------------------------------ pomocne tvary (pouziva je i vapurr.py)

def otoc(kusy, R, posun, m=1.0):
    """Hotove kusy natoci jako celek a prepocita odstin plosek podle noveho smeru."""
    ven = []
    for k in kusy:
        q = k.presun(posun, R, m)
        u = k.uv.copy()
        u[:, 1] = np.clip(u[:, 1] + .24 * (q.N[:, 1] - k.N[:, 1]) - .05 * (q.N[:, 2] - k.N[:, 2]), .02, .98)
        q.uv = u
        ven.append(q)
    return ven


def oci(d, vicko, *a, **k):
    """B.oci s vickem v barve hlavy teto podoby (stavebnice ma vzdy barvu telo)."""
    B.oci(d, *a, **k)
    for s in "RL":
        for q in d["Lid_" + s][1][:1]:
            q.uv[:, 0] = B.P.uv(vicko, [.5])[0, 0]


def hranol(stred, y0, r0, y1, r1, barva, n=8, zkos=None, svetlost=0.0, hl=1.0):
    """Komoly n-boky jehlan, ploskou k celu. r = polomer opsane kruznice, hl = zplosteni v z."""
    x, z = stred
    u = [math.pi * (2 * i + 1) / n for i in range(n)]
    V = [(math.sin(a) * r, y, -math.cos(a) * r * hl) for y, r in ((y0, r0), (y1, r1)) for a in u]
    F = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    return B._kus(V, F, min(r0, r1, y1 - y0) * .12 if zkos is None else zkos, barva, None, (x, 0, z), svetlost)


def sloup(x, z, y0, y1, r, barva, svetlost=0.0):
    """Cedicovy sestiboky sloup se zkosenou hlavou; malo trojuhelniku (28)."""
    u = [math.pi * (2 * i + 1) / 6 for i in range(6)]
    V = [(math.sin(a) * q, y, -math.cos(a) * q) for y, q in ((y0, r), (y1 - r * .22, r * .96), (y1, r * .70)) for a in u]
    F = [tuple(range(17, 11, -1))] + [(k + i, k + 6 + i, k + 6 + (i + 1) % 6, k + (i + 1) % 6) for k in (0, 6) for i in range(6)] + [tuple(range(6))]
    return B._kus(V, F, 0, barva, None, (x, 0, z), svetlost)


def potok(stred, uhel, y0, r0, y1, r1, w, barva, tl, n=8, hl=1.0, od=1.0, do=0.0, svetlost=0.1):
    """Lava stekajici po plosce hranolu (stejne parametry). uhel = smer plosky od cela, w = pul sirky, od/do = kde na svahu zacina a konci."""
    a, k = math.radians(uhel), math.cos(math.pi / n)
    s = v(math.sin(a), 0, -math.cos(a))
    p0, p1 = s * r0 * k * v(1, 0, hl) + v(0, y0, 0), s * r1 * k * v(1, 0, hl) + v(0, y1, 0)
    u = (p1 - p0) / np.linalg.norm(p1 - p0)
    x = np.cross(u, -s); x /= np.linalg.norm(x)
    R = np.column_stack([x, u, np.cross(x, u)])
    l = np.linalg.norm(p1 - p0)
    o = [(-w, 1), (-w, .42), (-.62 * w, .28), (-.26 * w, .44), (-.10 * w, .06), (.30 * w, 0), (.56 * w, .12), (.60 * w, .52), (w, .62), (w, 1)]
    return deska([(q, (do + (od - do) * t) * l) for q, t in o], tl, barva, p0 + v(stred[0], 0, stred[1]), R=R, zkos=0, svetlost=svetlost)


JAZYK = [(-.40, 0), (.40, 0), (.58, .30), (.44, .66), (.28, .50), (.06, 1.0), (-.14, .60), (-.32, .78), (-.56, .34)]


def ohen(stred, s, barvy=("ohen", "zlata"), tl=.26, uhly=(0, 90), rx=0, rz=0, lehky=0):
    """Ohen z nekolika zkrizenych desek, je videt ze vsech stran; uvnitr svetlejsi jadro."""
    ven = []
    for i, u in enumerate(uhly):
        m = 1 - .14 * i
        R = otoceni(rx, 0, rz) @ otoceni(0, u, 0)
        ven += [deska([(x * s * m, y * s * m) for x, y in JAZYK], s * tl, barvy[0], stred, R=R, zkos=None if i == 0 and s > lehky else 0), deska([(x * s * .54 * m, y * s * .62 * m) for x, y in JAZYK], s * tl * 1.5, barvy[1], stred, R=R, zkos=0, svetlost=.1)]
    return ven


# klepeto v mistnich osach: y podel klepete, +x vnejsi velky prst; obrysy (dlan, vnejsi prst, jeho spicka, vnitrni prst, jeho spicka)
KLEPETA = {
    "male": ([(-1.3, 0), (1.3, 0), (2.7, 1.6), (2.6, 4.3), (-2.5, 4.3), (-2.6, 1.6)], [(.1, 3.7), (2.5, 3.5), (3.5, 5.6), (3.2, 7.4), (1.7, 6.9), (1.3, 5.4)], [(1.5, 6.4), (3.4, 6.8), (2.9, 8.6), (1.0, 9.8), (1.3, 8.2)],
             [(-2.5, 3.7), (-.5, 3.7), (-1.1, 5.2), (-1.3, 6.5), (-2.8, 6.4), (-3.1, 5.0)], [(-1.2, 6.0), (-.6, 8.2), (-2.4, 7.4), (-2.95, 5.9)]),
    "boxer": ([(-1.5, 0), (1.5, 0), (3.6, 1.7), (3.7, 4.8), (-3.0, 4.8), (-3.3, 1.7)], [(.1, 4.2), (3.6, 3.8), (4.9, 6.0), (4.6, 8.4), (2.6, 7.8), (1.7, 6.0)], [(2.3, 7.1), (4.85, 7.4), (4.2, 9.6), (1.6, 11.0), (2.2, 9.2)],
              [(-3.0, 4.2), (-.6, 4.2), (-1.3, 6.0), (-1.5, 7.4), (-3.6, 7.3), (-3.9, 5.6)], [(-1.35, 6.8), (-.5, 9.4), (-2.9, 8.5), (-3.75, 6.7)]),
    "nuzky": ([(-1.2, 0), (1.2, 0), (2.2, 2.0), (2.1, 5.2), (-1.9, 5.2), (-2.0, 2.0)], [(.2, 4.6), (2.1, 4.4), (2.9, 7.4), (2.8, 10.4), (1.5, 9.8), (1.2, 7.0)], [(1.35, 9.0), (2.95, 9.4), (2.4, 12.6), (.5, 15.0), (1.1, 12.0)],
              [(-1.9, 4.6), (-.2, 4.6), (-.9, 7.0), (-1.1, 9.4), (-2.3, 9.4), (-2.7, 7.0)], [(-1.0, 8.6), (-.2, 13.4), (-1.9, 11.6), (-2.45, 8.6)]),
}


def klepeto(kde, R, m, tvar, barva, spicka, stit=None, tl=3.2):
    """Cele klepeto; stit = barva desky na dlani z obou stran."""
    dl, f, fs, g, gs = KLEPETA[tvar]
    k = [deska(dl, tl, barva, zkos=.55), deska(f, tl * .84, barva, zkos=.45), deska(fs, tl * .90, spicka, zkos=.4), deska(g, tl * .74, barva, zkos=.4), deska(gs, tl * .80, spicka, zkos=.35)]
    if stit:
        y = sum(p[1] for p in dl) / len(dl)
        k.append(deska([(x * .60, y + (q - y) * .58) for x, q in dl], tl * 1.22, stit, zkos=.3))
    return otoc(k, R, kde, m)


def nozka(k, koleno, kotnik, pata, w, natoc, barva, spicka, holen=None, plat=None):
    """Prava krabi noha: stehno nahoru, holen dolu a spicaty konec. Body (x, y); natoc = kolem kycle, + dopredu."""
    kk = v(*k)
    b = lambda p: v(p[0] - k[0], p[1] - k[1], 0)
    c = [spoj((0, 0, 0), b(koleno), w * .92, w, barva, konec=1.05, presah=.18), spoj(b(koleno), b(kotnik), w * 1.02, w * .94, holen or barva, konec=.80, presah=.30, svetlost=-.03)]
    c.append(hrot(b(kotnik), b(pata) - b(kotnik), float(np.linalg.norm(b(pata) - b(kotnik))), w * .98, spicka, w * .92, konec=.22, pas=.12))
    if plat:  # stit na koleni a na holeni
        s = v(koleno[0] - (k[0] + kotnik[0]) / 2, koleno[1] - (k[1] + kotnik[1]) / 2, 0)
        c.append(blok(b(koleno) + s / np.linalg.norm(s) * w * .42, (w * 1.35, w * .80, w * 1.42), plat, w * .20, rot=(0, 0, -math.degrees(math.atan2(s[0], s[1]))), vrch=(.62, .66)))
        q = v(*koleno, 0) * .52 + v(*kotnik, 0) * .48
        c.append(spoj(b(q) + (b(koleno) - b(q)) * .28, b(q) - (b(koleno) - b(q)) * .28, w * 1.28, w * 1.22, plat, konec=.82, presah=0, svetlost=.03))
    return otoc(c, otoceni(0, natoc, 0), kk)


# ------------------------------------------------------------------ podoby

def baby():
    d, so = {}, (0, 4.9)
    t = [blok((0, 5.0, 4.6), (14.6, 7.4, 11.0), "telo", 1.7, vrch=(.80, .82)), hranol(so, 7.2, 6.0, 11.2, 4.9, "sopka", zkos=0), hranol(so, 11.0, 4.5, 15.2, 3.4, "tsopka", svetlost=.04), hranol(so, 14.8, 3.9, 16.4, 3.7, "sopka", svetlost=.06),
         hranol(so, 16.0, 2.9, 16.8, 2.7, "zlata", zkos=0, svetlost=.1)]
    t += [potok(so, u, 11.0, 4.5, 15.4, 3.4, w, "lava", 1.0, do=f) for u, w, f in ((90, .85, -.35), (-90, .9, .1), (180, 1.0, -.3), (45, .7, .3))] + [potok(so, u, 14.8, 3.9, 16.6, 3.7, 1.2, "lava", 1.1, do=-.4) for u in (90, -90, 180, 0)]
    d["Body"] = ((0, 5.0, 2.6), t + ohen((0, 16.4, 4.9), 5.4, ("ohen", "zluta")))
    h = [blok((0, 8.5, -2.2), (17.4, 10.8, 11.4), "telo", 2.2, vrch=(.80, .84)), blok((0, 5.6, -7.8), (9.4, 3.8, 2.4), "bricho", .75, vrch=(.84, .8)), *oba(blok((6.7, 5.5, -7.7), (2.0, 1.2, .9), "tvar", .25)),
         blok((0, 13.8, -4.2), (2.6, .9, 2.2), "zlata", 0), *oba(blok((3.3, 13.8, -3.0), (1.8, .9, 1.7), "zlata", 0))]
    d["Head"] = ((0, 4.4, -.4), h)
    d["Beak"] = ((0, 4.8, -2.9), [blok((0, 3.6, -7.0), (7.4, 1.3, 3.2), "bricho", .4, svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 5.0, -9.1), 4.8, .95, .42))
    oci(d, "telo", (4.35, 9.6, -7.75), 4.7, 5.8, 0, "zlata", bok=8, hl=.8)
    for j, z, n in (("F", .6, 18), ("M", 4.3, 0), ("B", 8.0, -20)):
        d["Paw_%sR" % j] = ((4.6, 4.2, z), nozka((4.6, 4.2, z), (9.6, 5.6), (11.2, 2.6), (11.9, .15), 2.7, n, "telo", "zlata"))
    kl = (11.4, 4.2, -5.0)
    d["Wing_R"] = ((5.6, 4.8, -2.6), [spoj((5.6, 4.8, -2.6), kl, 2.4, 2.4, "telo")] + klepeto((11.5, 3.4, -5.2), otoceni(-6, 14, -8), .82, "male", "telo", "zlata"))
    return d


def junior():
    d = {}
    R, c, so = otoceni(22), v(0, 15.4, 3.4), (0, 0)
    s = [hranol(so, -3.5, 6.6, 2.4, 5.8, "tsopka"), hranol(so, 2.2, 5.3, 7.4, 4.1, "sopka"), hranol(so, 7.0, 4.7, 9.4, 4.5, "tsopka", svetlost=.08), hranol(so, 9.0, 3.6, 10.0, 3.4, "zlata", zkos=0, svetlost=.1)]
    s += [potok(so, u, 2.2, 5.3, 7.6, 4.1, w, "lava", 1.3, do=f) for u, w, f in ((90, 1.5, -.5), (-90, 1.5, .1), (180, 1.6, -.6), (45, 1.2, .2), (-135, 1.2, -.1), (135, 1.2, .2))] + [potok(so, u, 7.0, 4.7, 9.6, 4.5, 1.6, "lava", 1.4, do=-.3) for u in (0, 90, 180, -90)]
    s += ohen((0, 9.6, 0), 8.6, ("ohen", "zluta")) + ohen((2.0, 9.6, 0), 5.0, uhly=(0,), rz=-36) + ohen((-2.0, 9.6, 0), 5.0, uhly=(0,), rz=36)
    d["Body"] = ((0, 9.8, 1.6), [blok((0, 10.0, 1.2), (12.8, 10.4, 11.0), "oranz", 2.0, vrch=(.86, .84)), blok((0, 9.6, -4.5), (8.6, 7.8, 1.8), "bricho", .6, vrch=(.84, 1)), blok((0, 7.6, -5.2), (6.2, .9, 1.2), "zlata", 0), blok((0, 10.4, -5.2), (6.6, .9, 1.2), "zlata", 0)] + otoc(s, R, c))
    h = [blok((0, 19.6, -3.8), (15.0, 10.2, 10.8), "oranz", 2.1, vrch=(.84, .84)), blok((0, 16.8, -9.6), (9.4, 4.4, 3.4), "bricho", .9, vrch=(.84, .8), posun_vrchu=(0, .3)), *oba(blok((6.4, 17.0, -9.0), (2.0, 1.2, .8), "tvar", .25)),
         *oba(hrot((5.4, 23.4, -1.8), (.6, 1, .1), 5.6, 3.2, "kost")), blok((0, 24.7, -5.4), (2.8, 1.0, 2.6), "zlata", 0), *oba(blok((3.6, 24.6, -4.4), (2.0, 1.0, 2.0), "zlata", 0)), *oba(blok((4.2, 23.6, -9.2), (4.6, 1.2, 1.6), "toranz", .3, rot=(0, 8, 9)))]
    d["Head"] = ((0, 12.6, -3), h)
    d["Beak"] = ((0, 13.2, -5.2), [blok((0, 14.2, -9.0), (7.6, 1.7, 4.4), "bricho", .45, svetlost=-.08), hrot((2.3, 14.8, -10.6), (0, 1, 0), 2.0, 1.3, "bila", konec=.3)])
    d["Smile"] = (None, B.usmev((0, 16.2, -11.4), 6.2, 1.2, .55))
    oci(d, "oranz", (4.1, 20.6, -9.0), 4.2, 4.8, -4, "zlata", zlost=.2, bok=9, hl=.85)
    for j, z, n in (("F", -1.6, 26), ("M", 2.4, 0), ("B", 5.8, -30)):
        d["Paw_%sR" % j] = ((4.2, 8.6, z), nozka((4.2, 8.6, z), (10.4, 11.4), (13.0, 5.0), (14.0, .2), 3.0, n, "oranz", "zlata", "toranz"))
    a, b = (13.0, 10.6, -4.4), (15.8, 15.6, -5.6)
    d["Wing_R"] = ((4.8, 12.0, -1.6), [spoj((4.8, 12.0, -1.6), a, 3.4, 3.6, "oranz"), spoj(a, b, 3.8, 4.0, "toranz")] + klepeto((15.6, 14.6, -5.6), otoceni(-4, 10, -9), 1.66, "boxer", "oranz", "zlata", tl=3.8))
    return d


def adult():
    d, so = {}, (0, 4.4)
    t = [blok((0, 21.4, 3.2), (20.0, 7.6, 23.0), "rubin", 2.2, vrch=(.9, .9)), blok((0, 17.8, 2.4), (12.0, 2.2, 15.0), "bricho", 0), hranol(so, 22.6, 15.6, 26.2, 14.6, "tcedic", hl=1.04), hranol(so, 25.8, 13.2, 29.6, 10.8, "cedic", hl=1.04), hranol(so, 29.2, 9.6, 35.0, 7.4, "tcedic", svetlost=.04), hranol(so, 34.6, 6.8, 39.6, 5.2, "cedic"), hranol(so, 39.0, 6.2, 41.6, 5.9, "tcedic", svetlost=.08)]
    for u, l in ((52, 8.0), (90, 10.0), (128, 9.0)):  # trny z okraje stitu
        a = math.radians(u); s = v(math.sin(a), .42, -math.cos(a))
        t += oba(hrot(v(0, 24.4, 4.4) + v(s[0], 0, s[2]) * 13.4, s, l, 5.0, "scedic", 4.0, pas=.2))
    t.append(hrot((0, 24.6, 18.4), (0, .5, 1), 8.0, 5.6, "scedic", 4.2, pas=.2))
    d["Body"] = ((0, 23.0, 3.4), t)
    g = [hranol(so, 41.0, 4.6, 42.2, 4.3, "lava", zkos=0, svetlost=.15)]
    for u, w, dolu in ((0, 1.5, 3), (90, 1.7, 3), (-90, 1.7, 2), (180, 1.7, 3), (45, 1.2, 2), (-135, 1.3, 2)):
        g += [potok(so, u, 39.0, 6.2, 41.8, 5.9, w, "lava", 1.0, do=-.1), potok(so, u, 34.6, 6.8, 39.6, 5.2, w * .9, "lava", 1.0, do=.35 if dolu == 2 else -.04)]
        if dolu == 3:
            g.append(potok(so, u, 29.2, 9.6, 35.2, 7.4, w * 1.1, "lava", 1.0, do=.12))
    d["Glow"] = ((0, 36.0, 4.8), g)
    d["Nape"] = ((0, 21.6, -5.6), [spoj((0, 21.8, -5.0), (0, 21.4, -12.0), 9.0, 6.6, "krev", konec=.92, vztah=(0, 1, 0))])
    h = [blok((0, 22.4, -15.6), (13.0, 7.8, 10.0), "rubin", 1.7, vrch=(.80, .84)), blok((0, 20.0, -21.2), (8.8, 3.8, 3.6), "bricho", .8, vrch=(.84, .8)), *oba(blok((3.4, 25.2, -20.0), (5.6, 1.7, 3.4), "tcedic", .4, rot=(-4, 14, 18))),
         deska([(-2.8, -2.6), (2.8, -2.6), (3.4, 1.0), (0, 4.4), (-3.4, 1.0)], 1.8, "cedic", (0, 26.0, -17.4), (66, 0, 0)), *oba(hrot((4.6, 25.4, -14.0), (.7, 1, .1), 6.4, 3.2, "tcedic", konec=.55, pas=.2)), *oba(hrot((7.9, 30.0, -13.5), (.05, 1, 0), 4.6, 2.2, "ohen", pas=.10)),
         *oba(hrot((4.2, 18.8, -19.4), (.2, -.75, -1), 4.2, 2.2, "kost", pas=.25))]
    d["Head"] = ((0, 18.6, -10.5), h)
    d["Beak"] = ((0, 18.4, -14.3), [blok((0, 17.6, -19.4), (7.6, 1.8, 5.6), "bricho", .5, celo=(.86, .9), svetlost=-.08)])
    d["Smile"] = (None, B.usmev((0, 19.2, -23.0), 5.4, -.6, .5, .6))
    oci(d, "rubin", (4.0, 22.8, -20.7), 4.0, 3.2, 10, "zlata", zlost=.62, bok=14, hl=.9)
    for j, z, n in (("F", -2.6, 30), ("M", 4.4, 0), ("B", 10.6, -32)):
        d["Paw_%sR" % j] = ((9.6, 22.6, z), nozka((9.6, 22.6, z), (18.6, 33.4), (22.8, 13.6), (24.6, .2), 3.7, n, "rubin", "tcedic", "krev", "cedic"))
    a, b = (17.4, 25.0, -12.6), (19.4, 18.6, -19.4)
    d["Wing_R"] = ((8.4, 22.0, -5.4), [spoj((8.4, 22.0, -5.4), a, 4.2, 4.2, "rubin", vztah=(0, 1, 0)), spoj(a, b, 4.4, 4.4, "krev", vztah=(0, 1, 0)), blok((17.9, 26.4, -13.0), (5.6, 3.6, 5.6), "cedic", .9, rot=(-24, 20, -14), vrch=(.66, .66))]
                   + klepeto((19.4, 19.2, -18.6), otoceni(-116, 12, 0), 1.36, "nuzky", "rubin", "tcedic", "cedic"))
    return d


def titan():
    d, so = {}, (0, 8.0)
    P = [(35.0, 27.0, 44.0, 24.0), (43.0, 21.5, 55.0, 17.6), (54.0, 16.0, 67.0, 12.4), (66.0, 14.4, 72.0, 13.8)]
    t = [blok((0, 27.0, 6.0), (42, 19, 46), "krev", 5, vrch=(.92, .92)), blok((0, 27.0, -13), (30, 19, 16), "krev", 4), blok((0, 17.4, 4), (26, 4, 32), "tkrev", 1.2)]
    t += [hranol(so, *q, b, svetlost=l) for q, b, l in zip(P, ("tcedic", "cedic", "tcedic", "cedic"), (.02, 0, .05, .04))]
    # cedicove varhany kolem upati: sestiboke sloupy ruzne vysky
    for x, z, r, y in ((9, -12.5, 5.0, 47), (17.0, -7.0, 5.6, 52), (23.0, 1.0, 5.4, 46), (25.0, 10.0, 5.8, 53), (20.6, 19.6, 5.4, 47), (11.6, 27.0, 5.6, 51)):
        t += oba(sloup(x, z, 28.0, y, r, "scedic" if y < 48 else "cedic"))
    t.append(sloup(0, 29.4, 28.0, 55, 6.0, "scedic"))
    for u in (45, 135):  # koruna kolem jicnu
        a = math.radians(u); s = v(math.sin(a), 0, -math.cos(a))
        t += oba(hrot(s * 12.0 + v(0, 69, 8.0), s * .42 + v(0, 1, 0), 15, 7.4, "tcedic", 6, pas=.25, zkos=0))
    for u in (0, 90, 180):
        a = math.radians(u); s = v(math.sin(a), 0, -math.cos(a))
        k = hrot(s * 12.4 + v(0, 69, 8.0), s * .42 + v(0, 1, 0), 19 if u else 13, 8.4, "cedic", 7, pas=.25)
        t += oba(k) if u == 90 else [k]
    d["Body"] = ((0, 29.0, 4.0), t)
    g = [hranol(so, 71.0, 11.4, 73.6, 10.8, "lava", zkos=0, svetlost=.15)]
    for u, w, kam in ((0, 3.6, 3), (45, 2.8, 2), (-45, 2.8, 3), (90, 3.4, 3), (-90, 3.4, 2), (180, 3.6, 3), (135, 2.8, 3), (-135, 2.8, 2)):
        g += [potok(so, u, *P[3], w, "lava", 1.8, do=-.05, od=1.06), potok(so, u, *P[2], w, "lava", 1.8, do=.32 if kam == 2 else -.02)]
        if kam == 3:
            g.append(potok(so, u, *P[1], w * 1.1, "lava", 1.8, do=.10))
    d["Glow"] = ((0, 40.0, 7.5), g)
    d["Flame"] = ((0, 74.0, 8.5), ohen((0, 72.0, 8.0), 25, ("oranz", "ohen"), .20, (0, 90)) + [q for s in (1, -1) for q in ohen((4.6 * s, 72.4, 8.0), 15, ("ohen", "zlata"), .24, (0,), rz=-34 * s, lehky=99)] + ohen((0, 72.4, 12.5), 14, ("ohen", "zlata"), .24, (90,), rx=30, lehky=99) + ohen((0, 72.4, 3.5), 14, ("ohen", "zlata"), .24, (90,), rx=-30, lehky=99))
    d["Flame_Glow"] = ((0, 74.0, 8.5), [deska([(x * 25 * .66, y * 25 * .70) for x, y in JAZYK], 25 * .30, "zluta", (0, 72.0, 8.0), R=otoceni(0, u, 0), zkos=0, svetlost=.1) for u in (0, 90)])
    d["Nape"] = ((0, 30.0, -12.0), [spoj((0, 30.0, -10.0), (0, 31.0, -22.0), 24, 18, "krev", vztah=(0, 1, 0)), *oba(blok((9.6, 39.0, -19.0), (10, 5, 9), "cedic", 1.2, rot=(-14, 18, -20), vrch=(.7, .7))), blok((0, 41.0, -18.6), (11, 5, 9), "scedic", 1.2, rot=(-16, 0, 0), vrch=(.7, .7))])
    h = [blok((0, 33.6, -31.0), (28, 17.6, 20), "krev", 3.6, vrch=(.82, .84)), blok((0, 29.4, -42.6), (20.4, 8.8, 8.0), "rubin", 1.9, vrch=(.84, .8)), blok((0, 26.6, -42.8), (19.0, 3.4, 8.4), "bricho", .9),
         *oba(blok((7.6, 40.0, -40.0), (12.6, 4.2, 8.6), "tcedic", 1.0, rot=(-4, 14, 19))), deska([(-5.6, -5.4), (5.6, -5.4), (7.4, 2), (0, 9), (-7.4, 2)], 4.0, "cedic", (0, 42.2, -35.0), (62, 0, 0)), hrot((0, 41.6, -38.6), (0, 1, -.35), 13, 5.4, "scedic", 4.4, pas=.22),
         *oba(blok((2.8, 32.2, -46.8), (2.4, 1.9, 1.6), "tma", .35)),
         *oba(spoj((10.0, 40.0, -29.0), (18.6, 47.0, -30.0), 8.0, 7.4, "tcedic", konec=.86)), *oba(hrot((18.0, 45.6, -30.0), (.22, 1, -.10), 19, 7.4, "cedic", 6.6, konec=.55, pas=.18)), *oba(hrot((21.9, 63.2, -31.8), (-.10, 1, -.1), 10.5, 4.9, "ohen", 4.4, pas=.10, svetlost=.08)),
         *oba(hrot((13.0, 32.0, -28.0), (1, .10, .15), 11, 6.8, "cedic")), *oba(hrot((10.4, 27.6, -40.0), (.42, -.55, -1), 12, 5.0, "kost", pas=.25))]
    d["Head"] = ((0, 27.8, -19.4), h)
    d["Beak"] = ((0, 26.4, -26.0), [blok((0, 23.0, -40.4), (17.4, 4.6, 12.0), "bricho", 1.2, celo=(.86, .9), svetlost=-.08), *oba(hrot((6.4, 24.4, -45.0), (.05, 1, -.1), 7.0, 3.2, "bila", 2.6, konec=.2)), *oba(hrot((2.4, 24.4, -45.6), (0, 1, -.05), 3.8, 2.2, "bila", 2.0, konec=.3))])
    d["Smile"] = (None, B.usmev((0, 26.6, -47.2), 13.0, -1.2, .9, 1.4))
    oci(d, "krev", (8.6, 35.2, -41.2), 8.8, 6.6, 11, "zluta", zlost=.66, bok=12, hl=1.8)
    for j, z, n in (("F", -4.0, 28), ("M", 7.0, 0), ("B", 17.0, -34)):
        k = (15.0, 27.0, z)
        d["Paw_%sR" % j] = (k, nozka(k, (30.0, 40.5), (37.4, 17.0), (40.4, .3), 8.4, n, "krev", "tcedic", "tkrev", "cedic"))
        d["Paw_%sR_Glow" % j] = (k, otoc([blok((35.0 - 15, 24.6 - 27, s * 3.7), (2.2, 8.0, 1.8), "lava", 0, rot=(0, 0, 17.5 + s * 6), svetlost=.25) for s in (1, -1)], otoceni(0, n, 0), k))
    ram, a, b = (14.6, 31.0, -9.6), (31.0, 30.0, -20.0), (38.0, 38.0, -26.0)
    R, kde, m = otoceni(-6, 6, -8), (38.0, 35.6, -26.4), 3.5
    w = [spoj(ram, a, 12.0, 12.0, "krev"), spoj(a, b, 11.4, 11.4, "tkrev"), blok((24.0, 36.4, -15.4), (14, 7, 13), "cedic", 1.8, rot=(-10, 28, 2), vrch=(.64, .64)), hrot((25.0, 38.0, -15.6), (.25, 1, .1), 11, 6.4, "scedic", pas=.25), blok((33.4, 26.6, -22.0), (11, 9, 11), "cedic", 1.8, rot=(0, 30, 36), vrch=(.7, .7))]
    w += klepeto(kde, R, m, "boxer", "krev", "tcedic", "cedic", tl=3.6)
    tr = [hrot((x, y, 0), s, l, 1.7, "scedic", 1.5, pas=.25, zkos=0) for x, y, s, l in ((3.4, 2.6, (1, .15, 0), 2.7), (4.3, 5.0, (1, .30, 0), 2.7), (4.6, 7.2, (1, .5, 0), 2.3))]
    d["Wing_R"] = (ram, w + otoc(tr, R, kde, m))
    puk = [q for s in (-1, 1) for q in (blok((3.55, 6.4, s * 1.40), (.60, 2.3, .5), "lava", 0, rot=(0, 0, -24), svetlost=.25), blok((-2.75, 5.9, s * 1.22), (.55, 1.9, .5), "lava", 0, rot=(0, 0, 16), svetlost=.25))]
    d["Wing_R_Glow"] = (ram, otoc(puk, R, kde, m))
    return d


if __name__ == "__main__":
    B.spust("Magmaw", BARVY, {1: baby, 2: junior, 3: adult, 4: titan}, MERA)
