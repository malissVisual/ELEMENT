"""Ikony UI, cast A: ctyri zivly, mena a hlavni lista. Spousti se pres ui_ikony.py."""
import math, random
import numpy as np
from ui_ikony import *

# ------------------------------------------------------------------ znaky zivlu (pouzivaji je i ostatni ikony)
PLAMEN = hladce([(0, -1), (.60, -.86), (.88, -.38), (.84, .10), (.70, .58, 'r'), (.50, .22), (.38, .20), (.40, .62), (.16, 1.0), (-.16, 1.38, 'r'), (-.14, .92), (-.36, .52), (-.46, .30), (-.66, .74, 'r'), (-.90, .18), (-.88, -.40), (-.60, -.86)], 10)
JADRO = hladce([(0, -.86), (.40, -.72), (.52, -.34), (.40, .06, 'r'), (.24, -.10), (.16, .22), (-.06, .56, 'r'), (-.16, .16), (-.36, -.04), (-.50, -.36), (-.38, -.72)], 10)
LIST = hladce([(0, -1.05, 'r'), (.46, -.62), (.62, -.05), (.42, .60), (0, 1.15, 'r'), (-.42, .60), (-.62, -.05), (-.46, -.62)], 12)
def KAPKA(n=40): return [(1.0 * math.sin(t) * math.sin(t / 2) ** 1.25, 1.12 * math.cos(t) + .1) for t in [math.pi * i / n for i in range(n + 1)]]
SRDCE = hladce([(0, -1, 'r'), (.62, -.48), (.98, .10), (.92, .58), (.56, .84), (.20, .74), (0, .46, 'r'), (-.20, .74), (-.56, .84), (-.92, .58), (-.98, .10), (-.62, -.48)], 10)
def odlesk(r, loc, rot=(0, 0, 0)): koule(r, hmota('odlesk', (1, 1, 1), .2, 0, 1.2), loc=loc, rot=rot)
def plamen(jednoduse=None):
    if jednoduse: return puf(PLAMEN, .3, jednoduse, R=.4)
    a = puf(PLAMEN, .42, zivel('Ohen', sila=.55), R=.42, hlad=30); b = puf(JADRO, .34, zive('jadro', (1, .93, .42), (1, .60, .03), (1, .36, .01), .75), R=.34, hlad=20, loc=(0, -.36, -.02), rot=(0, 0, 0)); return a
def kapka(m=None):
    if m: return puf(np.array([(x, z) for x, z in KAPKA()] + [(-x, z) for x, z in KAPKA()[-2:0:-1]]), .3, m, R=.4)
    soustruh(KAPKA(), zivel('Voda', sila=.6), 64, 80)
    puf(hladce([(-.60, -.62), (-.44, -.34), (-.38, -.02), (-.24, .30), (-.34, .34), (-.56, .0), (-.68, -.38)], 6), .05, hmota('svetlo', (.62, .95, 1), .2, 0, .9), R=.1, loc=(.12, -.62, .02), rot=(-14, 0, -30))
    odlesk((.13, .06, .10), (.10, -.86, .12))
def list1(m=None):
    if m: return puf(LIST, .26, m, R=.4)
    def tvar(x, z, d, y): return y * (.45 + .55 * min(1, abs(x) / .22)) + .03 * math.cos((z - abs(x) * .9) * 17) * min(1, d / .15)
    o = puf(LIST, .30, zivel('Zeme', sila=.45), R=.32, tvar=tvar); zl = hmota('zilka', (.72, 1, .22), .3, 0, .5, lak=1)
    trubka([(0, na(o, 0, z) - .02, z) for z in np.linspace(-1.0, .98, 24)], [.075 - .055 * i / 23 for i in range(24)], zl); trubka([(0, 0, -1.0), (-.02, -.02, -1.25), (-.12, -.03, -1.55)], [.08, .085, .11], zl, jemne=6)
    for z in (-.52, -.12, .28):
        for s in (-1, 1): L = .40 if z < .2 else .30; trubka([(s * u * L, na(o, s * u * L, z + u * L * .9) - .012, z + u * L * .9) for u in np.linspace(0, 1, 10)], [.045 - .03 * i / 9 for i in range(10)], zl)
def vir(m=None, r=.17, kolik=3):
    for x0, x1, z, s, R0, ot in ((-1.10, .02, .34, 1, .46, 4.9), (-1.25, .82, -.10, 1, .44, 4.9), (-.80, .22, -.52, -1, .42, 4.9))[:kolik]:
        q = [(x0 + (x1 - x0) * i / 16, .05 * math.sin(i / 16 * 5), .0) for i in range(17)]; q = [(x, 0, z + d) for x, d, _ in q]
        for j in range(1, 26): a = j / 25 * ot; rr = R0 * (1 - .115 * a); q.append((q[16][0] + rr * math.sin(a), 0, q[16][2] + s * (R0 - rr * math.cos(a))))
        n = len(q); trubka(q, [r * min(1, .12 + 1.5 * i / n) * (1 if i < n - 6 else 1 + .05 * (i - n + 6)) for i in range(n)], m or zive('vitr', (.10, .46, 1), (.80, .96, 1), (.02, .20, .70), .42)); koule(r * 1.32, m or MAT['vitr'], loc=q[-1])
ZNAK = {'Ohen': plamen, 'Voda': kapka, 'Zeme': list1, 'Vzduch': vir}
def ohen(): plamen()
def voda(): kapka()
def zeme():
    with misto(rot=(0, 38, 0)): list1()
def vzduch(): vir(r=.15)

# ------------------------------------------------------------------ mena
def zlato_():
    zl, tm, sv = zlato(), hmota('dno', (.92, .46, .02), .34, .4, .28), znak()
    with misto(rot=(90, 0, 0)):
        soustruh([(0, -.20), (1.16, -.20), (1.25, -.13), (1.25, .13), (1.17, .22), (1.06, .22), (.99, .11), (0, .11)], zl, 96, 30)
        for i in range(28): a = i * math.pi / 14; kvadr(.06, .13, .28, zlato_sv(), .015, loc=(1.25 * math.cos(a), 1.25 * math.sin(a), 0), rot=(0, 0, math.degrees(a)))
        valec(.985, .05, tm, .01, loc=(0, 0, .12))
    # Jediny velky znak, tlapka mazlicka: ctyri zivly vedle sebe se pri 24 px slily v necitelnou zmet
    puf(hladce([(0, -.62), (.38, -.60), (.56, -.26), (.32, .06), (0, .16), (-.32, .06), (-.56, -.26), (-.38, -.60)], 8), .16, sv, R=.25, loc=(0, -.17, .02))
    for x, z, a in ((-.62, .16, -28), (-.24, .52, -9), (.24, .52, 9), (.62, .16, 28)): koule((.185, .13, .26), sv, loc=(x, -.18, z), rot=(0, a, 0))
    return dict(bok=20, vys=10)
def brilant(r, m, n=8, loc=(0, 0, 0), seed=3):
    """brouseny kamen: tabulka nahore, spice dole"""
    K = [(.56, .50, 0), (.86, .28, .5), (1.0, .06, 0), (.98, -.02, 0), (.56, -.56, .5), (.02, -1.12, 0)]; v = []
    for q, z, o in K: v += [(r * q * math.cos(a), r * q * math.sin(a), r * z) for a in [(i + o) * 2 * math.pi / n for i in range(n)]]
    f = [tuple(range(n))]
    for k in range(len(K) - 1):
        o0, o1 = K[k][2], K[k + 1][2]
        for i in range(n):
            a, b, c, d = k * n + i, k * n + (i + 1) % n, (k + 1) * n + i, (k + 1) * n + (i + 1) % n
            f += [(a, b, c), (b, d, c)] if o1 > o0 else [(a, d, c), (a, b, d)]
    return plosky(sit(v, f, m, False, loc=loc), .42, 1.65, seed)
def gemy():
    d, h, o = (.0, .12, .80), (.03, .60, 1), (.0, .05, .50); m = zive('diamant', d, h, o, .5, .05, 1, True)
    with misto(rot=(3, 0, 0)):
        brilant(1.15, m, seed=5); zl = zlato()
        trubka([(.62 * math.cos(a), .62 * math.sin(a), -.72) for a in [i * math.pi / 24 for i in range(48)]], .10, zl, True)
        for i in range(5): a = -math.pi / 2 + .22 + i * math.pi / 2.5; c, s_ = math.cos(a), math.sin(a); trubka([(q * c, q * s_, z) for q, z in ((.16, -1.22), (.55, -.88), (.96, -.42), (1.16, -.10), (1.14, .06))], [.11, .11, .12, .12, .11], zl, jemne=6); koule(.15, zlato_sv(), loc=(1.13 * c, 1.13 * s_, .08))
        koule(.2, zl, loc=(0, 0, -1.28))

# ------------------------------------------------------------------ hlavni lista
def mec(z):
    """mec zivlu, hrot nahoru"""
    ob = hladce([(-.21, -.35, 'r'), (.21, -.35, 'r'), (.25, .9), (.20, 1.35), (0, 1.86, 'r'), (-.20, 1.35), (-.25, .9)], 8); o = puf(ob, .15, zivel(z, sila=.6), R=.22, hlad=0); zl = zlato()
    j = {'Ohen': (1, .88, .35), 'Voda': (.70, .97, 1)}[z]; puf(hladce([(-.055, -.3, 'r'), (.055, -.3, 'r'), (.06, .9), (0, 1.55, 'r'), (-.06, .9)], 6), .06, hmota('jadro' + z, j, .3, 0, .85), R=.06, loc=(0, -.12, 0))
    trubka([(-.55, 0, -.28), (-.42, 0, -.42), (0, 0, -.40), (.42, 0, -.42), (.55, 0, -.28)], [.13, .11, .14, .11, .13], zl, jemne=6); koule(.15, zlato_sv(), loc=(-.56, 0, -.26)); koule(.15, zlato_sv(), loc=(.56, 0, -.26)); klenot(.13, z, (0, -.15, -.40))
    trubka([(0, 0, -.5), (0, 0, -1.0)], .115, drevo(True, 2)); [prsten(.115, .035, zl, loc=(0, 0, h), rot=(90, 0, 0)) for h in (-.62, -.76, -.90)]; koule(.20, zl, loc=(0, 0, -1.12))
def souboj():
    with misto((0, .16, 0), (0, 43, 0)):
        with misto((0, 0, -.35)): mec('Voda')
    with misto((0, -.16, 0), (0, -43, 0)):
        with misto((0, 0, -.35)): mec('Ohen')
    return dict(bok=10, vys=8)
def build():
    zl, oc = zlato(), ocel()
    with misto(rot=(0, 36, 0)):
        trubka([(0, 0, -1.2), (0, 0, -.5), (0, 0, .7)], [.20, .22, .19], drevo(True, 2), jemne=8)
        for z, r in ((-1.12, .24), (-.86, .225), (.24, .23)): valec(r, .16, zl, .04, loc=(0, 0, z))
        koule(.24, zl, loc=(0, 0, -1.26))
        with misto((0, 0, .72)):
            kvadr(1.0, .66, .62, oc, .10); valec(.40, .5, oc, .08, loc=(-.86, 0, 0), rot=(0, 90, 0)); valec(.47, .20, oc, .06, loc=(-1.12, 0, 0), rot=(0, 90, 0))
            kvadr(.18, .76, .72, zl, .05, loc=(-.48, 0, 0)); kvadr(.18, .76, .72, zl, .05, loc=(.44, 0, 0)); sit([(.5, -.30, -.28), (.5, .30, -.28), (.5, .30, .28), (.5, -.30, .28), (1.15, -.30, -.34), (1.15, .30, -.34)], [(0, 1, 2, 3), (0, 4, 5, 1), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2)], oc, uhel=20)
            klenot(.21, 'Ohen', (0, -.34, 0))
def sbirka():
    pet('Cindrake_1_Baby', vynech=('Body', 'Paw', 'Tail', 'Wing')); return dict(bok=12, vys=6)
def vejce(z, loc, s=1, rot=(0, 0, 0), sila=.5):
    with misto(loc, rot, s):
        soustruh([(.62 * math.sin(t) * (1 + .16 * -math.cos(t)), -.80 * -math.cos(t)) for t in [math.pi * i / 28 for i in range(29)]], zivel(z, sila=sila), 48, 80)
        sv = hmota('sk' + z, {'Ohen': (1, .80, .18), 'Voda': (.45, .95, 1), 'Zeme': (.75, 1, .30), 'Vzduch': (.35, .72, 1), 'Fial': (1, .75, 1)}[z], .25, 0, .5, lak=1)
        for a, h, r in ((-1.9, .28, .15), (-1.1, .05, .19), (-1.75, -.22, .13), (-.6, .38, .11), (-1.3, .52, .09), (-2.4, 0, .14)):
            q = math.sqrt(max(0, 1 - (h / .8) ** 2)) * .62 * (1 - .16 * h / .8); n = Vector((math.cos(a) * q / .38, math.sin(a) * q / .38, h / .64)).normalized(); o = koule((r, r, .035), sv, loc=(q * math.cos(a), q * math.sin(a), h)); o.matrix_world = STOS[-1] @ Matrix.Translation((q * math.cos(a), q * math.sin(a), h)) @ n.to_track_quat('Z', 'Y').to_matrix().to_4x4() @ Matrix.Diagonal((r, r, .035, 1))
def vetve(R, vys, n=46, r=.07, seed=1, barvy=None, sir=.22):
    """vetvicky dokola"""
    rr = random.Random(seed); barvy = barvy or [drevo(True), hmota('vetev', (.62, .26, .10), .6, 0, .16), hmota('vetev2', (.40, .12, .08), .6, 0, .14)]
    for i in range(n):
        a = rr.uniform(0, 6.283); L = rr.uniform(.9, 1.7); f = rr.uniform(0, 6.28); b0 = rr.uniform(-1, 1); q = []
        for k in range(9): u = k / 8; b = f + u * 2.2 * b0; t = a + (u - .5) * L; rad = R + sir * math.cos(b); q.append((rad * math.cos(t), rad * math.sin(t), vys * math.sin(b)))
        trubka(q, [r * (.55 + .45 * math.sin(math.pi * k / 8)) for k in range(9)], barvy[i % len(barvy)])
def hrad():
    zl = zlato(); vetve(1.10, .24, 54, .085, 3)
    soustruh([(.25, -.55), (.75, -.50), (1.08, -.22), (1.0, -.05), (0, -.1)], drevo(), 64)
    trubka([(1.28 * math.cos(a), 1.28 * math.sin(a), -.10) for a in [i * math.pi / 32 for i in range(64)]], .095, zl, True); valec(.62, .18, zl, .06, loc=(0, 0, -.58)); klenot(.19, 'Fial', (0, -1.32, -.12), zuby=8)
    for z, l, t in (('Vzduch', (.05, .55, .62), 0), ('Zeme', (.60, .02, .44), 14), ('Ohen', (-.60, .02, .44), -14), ('Voda', (0, -.42, .40), 0)): vejce(z, l, .78, (0, t, 0), .55)
    return dict(bok=0, vys=26)
IKONY = {'Zlato': zlato_, 'Sbirka': sbirka, 'Souboj': souboj, 'Build': build, 'Hrad': hrad, 'Ohen': ohen, 'Voda': voda, 'Zeme': zeme, 'Vzduch': vzduch, 'Gemy': gemy}
