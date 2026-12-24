"""Ikony UI, cast B: ostrov, stavby, farma a plodiny. Spousti se pres ui_ikony.py."""
import math, random
import numpy as np
from ui_ikony import *
from ui_ikony_a import *
from ui_ikony_a import vejce, vetve, mec, LIST, SRDCE

ZIVLY = ('Ohen', 'Voda', 'Zeme', 'Vzduch')
def listek(loc, rot, s, m=None, zila=True):
    """mensi list se zilou, stopka v pocatku, spicka nahoru"""
    with misto(loc, rot, s):
        o = puf(zmen(LIST, 1, 0, 1.05), .16, m or list_(), R=.3, hlad=4, tvar=lambda x, z, d, y: y * (.4 + .6 * min(1, abs(x) / .2)))
        if zila: trubka([(0, na(o, 0, z) - .015, z) for z in np.linspace(.05, 1.95, 14)], [.06 - .045 * i / 13 for i in range(14)], hmota('zilka', (.72, 1, .22), .3, 0, .5, lak=1))
def latka(z, sila=.42): d, h, o = BARVY[z]; return zive('latka' + z, d, h, o, sila, .5, .15)

def obchod():
    zl = zlato(); kvadr(2.3, 1.0, .82, drevo(), .06, loc=(0, 0, -.92)); kvadr(2.55, 1.25, .16, zl, .06, loc=(0, 0, -.46)); kvadr(2.45, 1.12, .14, zl, .05, loc=(0, 0, -1.36))
    for x in (-.62, .62): kvadr(.62, .06, .46, drevo(True), .03, loc=(x, -.51, -.92)); klenot(.13, 'Fial', (x, -.56, -.92))
    for x in (-1.08, 1.08):
        for y in (-.42, .42): trubka([(x, y, -.4), (x, y, .75)], .075, zl)
    kvadr(2.2, .06, 1.0, hmota('stin', (.10, .015, .045), .7), .02, loc=(0, .46, .1))
    n = 4; w = 2.8 / n                                            # ctyri pruhy strisky = ctyri zivly
    for i, z in enumerate(ZIVLY):
        x0 = -1.4 + i * w; m = latka(z); v = []; prof = [(.55, 1.42), (.25, 1.40), (-.25, 1.18), (-.72, .80), (-.80, .62), (-.80, .50)]
        for j in range(13):
            u = j / 12; ob = math.sin(math.pi * u)
            for k, (y, zz) in enumerate(prof): v.append((x0 + u * w, y - .05 * ob, zz + .05 * ob - (.22 * ob ** .7 if k == len(prof) - 1 else 0)))
        P = len(prof); o = sit(v, [(a * P + b, (a + 1) * P + b, (a + 1) * P + b + 1, a * P + b + 1) for a in range(12) for b in range(P - 1)], m); md = o.modifiers.new('t', 'SOLIDIFY'); md.thickness = .07
    trubka([(-1.45, .15, 1.42), (1.45, .15, 1.42)], .09, zl); [koule(.14, zlato_sv(), loc=(x, .15, 1.42)) for x in (-1.47, 1.47)]; trubka([(-1.42, -.80, .74), (1.42, -.80, .74)], .05, zl)
    vejce('Ohen', (0, -.30, -.02), .60); prsten(.27, .06, zl, loc=(0, -.30, -.40), rot=(90, 0, 0)); return dict(bok=20, vys=12)
def farma():
    m = zive('mrkev', (1, .30, .01), (1, .20, .01), (.55, .03, .01), .42, .25, .7)
    with misto(rot=(0, 28, 0)):
        prof = [(0, -1.45), (.09, -1.40), (.22, -1.1), (.36, -.6), (.48, -.1), (.55, .25), (.52, .46), (.38, .60), (0, .62)]; q = hladce([(r, z) for r, z in prof], 8, False); q = [(r * (1 - .05 * max(0, math.sin(z * 15)) ** 6), z) for r, z in q]; soustruh(q, m, 48, 80)
        valec(.585, .17, zlato(), .05, loc=(0, 0, .26)); klenot(.17, 'Zeme', (0, -.57, .26))
        for a, s, x in ((-34, .50, -.05), (34, .50, .05), (0, .62, 0)): listek((x, .02 if a else -.12, .52), (0, a, 0), s)
    return dict(bok=16, vys=12)
def cip(r, r2, n=5, uhel=90): return np.array([((r if i % 2 == 0 else r2) * math.cos(a), (r if i % 2 == 0 else r2) * math.sin(a)) for i in range(2 * n) for a in [math.radians(uhel + i * 180 / n)]])
def hvezda_z():
    zl = hmota('zlatoB', (1, .60, .06), .24, .6, .42, lak=.6); K = cip(1.3, .62); v = [(x, 0, z) for x, z in K] + [(x, .22, z) for x, z in K] + [(0, -.40, 0), (0, .4, 0)]; n = 10
    sit(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [((i + 1) % n, i, 20) for i in range(n)] + [(n + i, n + (i + 1) % n, 21) for i in range(n)], zl, False); lem(cip(1.32, .63), .06, zlato_sv(), .05); klenot(.30, 'Fial', (0, -.30, 0)); return dict(bok=12, vys=6)
def listek_vst():
    def ob(k): 
        w, h, r = 1.35 - k, .80 - k, .30 + k; q = [(-w, -h), (w, -h)] + [(w - r * math.cos(a), r * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, 14)] + [(w, h), (-w, h)] + [(-w + r * math.cos(a), r * math.sin(a)) for a in np.linspace(math.pi / 2, -math.pi / 2, 14)]; return np.array(q)
    with misto(rot=(0, -16, 0)):
        deska(ob(0), .30, zlato(), .07); deska(ob(.13), .10, hmota('vinoL', (.42, .02, .12), .35, .2, .25, lak=.6), .02, loc=(0, -.13, 0)); deska(ob(.22), .16, hmota('zlatoB', (1, .60, .06), .24, .6, .42, lak=.6), .04, loc=(0, -.14, 0)); klenot(.36, 'Voda', (0, -.22, 0), zuby=10)
        for x in (-.78, .78):
            for z in (-.32, 0, .32): koule(.085, hmota('vinoL', (.42, .02, .12)), loc=(x * .92, -.24, z))
    return dict(bok=16, vys=12)
def krizeni():
    zl = zlato(); L = SRDCE[SRDCE[:, 0] <= 1e-6]; delic = [(0, .46), (.13, .20), (-.13, -.18), (.08, -.55), (0, -1)]; d = hladce(delic, 8, False)
    pr = SRDCE[:len(SRDCE)]; i0 = int(np.argmin(np.abs(pr[:, 0]) + np.abs(pr[:, 1] + 1))); i1 = int(np.argmin(np.abs(pr[:, 0]) + np.abs(pr[:, 1] - .46))); prava, leva = pr[i0:i1 + 1], np.vstack([pr[i1:], pr[:1]])
    puf(np.vstack([leva[:-1], d[::-1][:-1]]), .42, zivel('Ohen', sila=.5), R=.55, hlad=14, tvar=lambda x, z, u, y: y); puf(np.vstack([prava[:-1], d[:-1]]), .42, zivel('Voda', sila=.5), R=.55, hlad=14)
    lem(SRDCE, .11, zl); trubka([(x, -.17, z) for x, z in d], .075, zl); odlesk((.17, .05, .11), (-.52, -.40, .42), (0, 35, 0)); odlesk((.12, .05, .08), (.62, -.38, .46), (0, 35, 0)); return dict(bok=12, vys=8)
def arena():
    km, zl = kamen(), zlato(); r = random.Random(4)
    for s in (-1, 1):
        for i in range(3): kvadr(.62, .9, .50, km, .08, loc=(s * .98, 0, -1.05 + i * .52), rot=(0, 0, r.uniform(-3, 3)))
        kvadr(.78, 1.05, .16, zl, .05, loc=(s * .98, 0, -1.36)); kvadr(.74, 1.0, .13, zl, .05, loc=(s * .98, 0, .30))
    for i in range(7):
        a = math.pi * (i + .5) / 7
        if i == 3: continue
        with misto((.98 * math.cos(a), 0, .36 + .98 * math.sin(a)), (0, 90 - math.degrees(a), 0)): kvadr(.50, .9, .60, km, .08)
    kvadr(.52, 1.05, .74, zl, .08, loc=(0, 0, 1.38)); klenot(.20, 'Ohen', (0, -.55, 1.40)); deska(np.array([(-.72, -1.4), (.72, -1.4), (.72, .3)] + [(.72 * math.cos(a), .3 + .72 * math.sin(a)) for a in np.linspace(.1, math.pi - .1, 16)] + [(-.72, .3)]), .1, zive('brana', (1, .42, .03), (.55, .03, .02), (.4, .01, .02), .7), .02, loc=(0, .30, 0))
    for y, a, z in ((-.52, 38, 'Voda'), (-.68, -38, 'Ohen')):
        with misto((0, y, -.52), (0, a, 0), .66): mec(z)
    return dict(bok=18, vys=8)
def dum(strecha, zdi, znak_=None, komin=False):
    zl = zlato(); kvadr(1.7, 1.4, 1.1, zdi, .06, loc=(0, 0, -.45)); sit([(-.85, -.68, .08), (.85, -.68, .08), (0, -.68, .92), (-.85, .68, .08), (.85, .68, .08), (0, .68, .92)], [(0, 1, 2), (3, 5, 4), (0, 2, 5, 3), (1, 4, 5, 2), (0, 3, 4, 1)], zdi, False)
    for s in (-1, 1):
        with misto((s * .56, 0, .50), (0, s * 43, 0)): kvadr(1.42, 1.85, .18, strecha, .07); kvadr(1.45, .12, .22, zl, .04, loc=(0, -.93, 0))
    trubka([(0, -.98, 1.02), (0, .95, 1.02)], .12, zl); koule(.16, zlato_sv(), loc=(0, -1.0, 1.02)); return zl
def dvere(x=0, s=1):
    with misto((x, -.70, -1.0), s=s): deska(np.array([(-.30, 0), (.30, 0), (.30, .42)] + [(.30 * math.cos(a), .42 + .30 * math.sin(a)) for a in np.linspace(.15, math.pi - .15, 10)] + [(-.30, .42)]), .14, drevo(False, 1), .03); trubka([(-.32, -.05, 0), (-.32, -.05, .42)] + [(.32 * math.cos(a), -.05, .42 + .32 * math.sin(a)) for a in np.linspace(math.pi, 0, 14)] + [(.32, -.05, 0)], .05, zlato()); koule(.05, zlato_sv(), loc=(.17, -.10, .34))
def chovna():
    zl = dum(zive('strSrdce', (.80, .02, .10), (.95, .06, .16), (.30, .0, .05), .30, .4, .4), krem())
    with misto((0, -.80, .44), s=.37): puf(SRDCE, .42, zive('srdceR', (1, .06, .16), (1, .20, .30), (.5, 0, .06), .6), R=.5); lem(SRDCE, .13, zl)
    with misto((0, -.92, -.62)): vetve(.42, .10, 26, .05, 2, sir=.10); vejce('Ohen', (-.17, 0, .22), .40, (0, -10, 0)); vejce('Voda', (.18, -.04, .22), .40, (0, 10, 0))
    kvadr(2.1, 1.8, .16, zl, .05, loc=(0, 0, -1.04)); return dict(bok=24, vys=12)
def most():
    zl = zlato(); n = 9
    def h(u): return .52 * math.cos(u * 1.35) - .1
    for i in range(n): u = -1 + 2 * i / (n - 1); kvadr(.27, 1.15, .14, drevo(True, 1) if i % 2 else drevo(False, 1), .04, loc=(u * 1.35, 0, h(u)), rot=(0, 36 * u, 0))
    for y in (-.62, .62):
        trubka([(u * 1.42, y, h(u) - .04) for u in np.linspace(-1, 1, 20)], .085, zl); trubka([(u * 1.42, y, h(u) + .55) for u in np.linspace(-1, 1, 20)], .075, drevo(True))
        for u in (-1, -.5, 0, .5, 1): trubka([(u * 1.42, y, h(u) - .1), (u * 1.42, y, h(u) + .66)], .085 if abs(u) == 1 else .06, zl); koule(.13 if abs(u) == 1 else .09, zlato_sv(), loc=(u * 1.42, y, h(u) + .70))
    v = zive('reka', (.0, .20, .85), (.10, .70, 1), (.0, .10, .5), .45); puf(zmen(kruh(1), 1, 0, 0) * (1.25, .85), .12, v, R=.3, loc=(0, 0, -.62), rot=(-90, 0, 0))
    for x, y, s in ((-1.42, -.2, .42), (1.42, -.1, .42), (-1.2, -.62, .24), (1.25, -.6, .26)): koule((s, s * 1.1, s * .72), kamen(), loc=(x, y, -.52)); koule((s * .8, s * .9, s * .35), list_(), loc=(x, y, -.52 + s * .52))
    return dict(bok=22, vys=20)
def hnizdo():
    vetve(1.02, .30, 62, .10, 7, sir=.26); soustruh([(.3, -.5), (.8, -.42), (1.0, -.1), (0, -.1)], drevo(), 48)
    trubka([(1.27 * math.cos(a), 1.27 * math.sin(a), -.06 + .05 * math.sin(a * 5)) for a in [i * math.pi / 32 for i in range(64)]], .075, zlato(), True)
    with misto((0, 0, .62), (0, 6, 0), 1.18):
        vejce('Fial', (0, 0, 0), 1, sila=.7); q = [(.64 * math.cos(a), .64 * math.sin(a), -.02 + .07 * (-1) ** i) for i in range(16) for a in [i * math.pi / 8]]; trubka(q, .045, zlato_sv(), True)
    for a in (-60, 55): listek((1.1 * math.sin(math.radians(a)), -.95, -.05), (-20, a, 0), .28)
    return dict(bok=0, vys=20)
def susenka():
    m = hmota('susenka', (.80, .36, .09), .65, 0, .20, hrb=.6, mer=4); r = random.Random(3); ob = kruh(1.2, 100); ob = np.array([(x, z) for x, z in ob if math.hypot(x - .98, z - .92) > .50]); zk = [(.98 + .50 * math.cos(a), .92 + .50 * math.sin(a)) for a in np.linspace(math.radians(312), math.radians(142), 40) if math.hypot(.98 + .5 * math.cos(a), .92 + .5 * math.sin(a)) < 1.17]
    i = int(np.argmin(np.linalg.norm(ob - zk[0], axis=1))); ob = np.roll(ob, -i - 1, 0) if np.linalg.norm(ob[(i + 1) % len(ob)] - zk[0]) > np.linalg.norm(ob[i - 1] - zk[0]) else np.roll(ob, -i, 0); ob = ob if np.linalg.norm(ob[0] - zk[-1]) < np.linalg.norm(ob[-1] - zk[-1]) else ob
    o = puf(np.vstack([ob, zk]), .32, m, R=.35)
    for x, z, s, e in ((-.55, .55, .25, 'Ohen'), (.10, .62, .21, 'Voda'), (.45, -.02, .24, 'Zeme'), (-.20, -.05, .26, 'Vzduch'), (-.75, -.15, .20, 'Zeme'), (.12, -.68, .24, 'Ohen'), (-.45, -.70, .22, 'Voda'), (.80, -.42, .18, 'Fial')): krystal(s * 1.2, s * 1.2, zivel(e, True, .65), 6, .55, int(s * 100), loc=(x, na(o, x, z) + .06, z), rot=(90, r.uniform(0, 60), 0))
    return dict(bok=16, vys=10)

# ------------------------------------------------------------------ plodiny
def bobule():
    m = zive('jahoda', (.95, .015, .03), (1, .05, .05), (.40, .0, .03), .42, .22, .8); q = hladce([(0, -1.12), (.26, -1.0), (.66, -.40), (.88, .18), (.74, .56), (.36, .68), (0, .66)], 8, False); q[:, 0] = np.maximum(q[:, 0], 0); soustruh(q, m, 64, 80)
    for j, h in enumerate((-.72, -.38, -.04, .28)):
        R = float(np.interp(h, q[:, 1], q[:, 0])); n = (6, 9, 11, 12)[j]
        for i in range(n): a = (i + .5 * (j % 2)) * 2 * math.pi / n; koule((.045, .03, .078), zlato_sv(), loc=(R * math.cos(a), R * math.sin(a), h), rot=(-18, 0, math.degrees(a) + 90))
    for i in range(7): a = i * 360 / 7; listek((0, 0, .74), (93, 0, a), .40, zila=False)
    trubka([(0, 0, .6), (.02, 0, .86), (.12, 0, 1.06)], [.09, .075, .10], zlato(), jemne=5); prsten(.15, .055, zlato(), loc=(0, 0, .72), rot=(90, 0, 0)); return dict(bok=10, vys=12)
def meloun():
    def vysec(R, sir=52): return np.array([(0, .95)] + [(R * math.sin(a), .95 - R * math.cos(a)) for a in np.radians(np.linspace(-sir / 1.35, sir / 1.35, 24))])
    deska(vysec(2.05), .52, zive('kura', (.02, .28, .04), (.05, .5, .06), (0, .14, .03), .35), .06); deska(zmen(vysec(1.90), 1, 0, .0), .58, hmota('bila', (.80, 1, .50), .4, 0, .3), .05); deska(vysec(1.74), .64, zive('duzina', (1, .04, .06), (1, .10, .10), (.6, .01, .04), .45, .25, .6), .06)
    for x, z in ((0, .30), (-.28, -.10), (.28, -.10), (-.55, -.48), (0, -.45), (.55, -.48)): koule((.065, .05, .11), tma(), loc=(x, -.32, z), rot=(0, x * -40, 0))
    trubka([(2.08 * math.sin(a), 0, .95 - 2.08 * math.cos(a)) for a in np.radians(np.linspace(-39, 39, 20))], .10, zlato()); [koule(.15, zlato_sv(), loc=(s * 2.08 * math.sin(math.radians(39)), 0, .95 - 2.08 * math.cos(math.radians(39)))) for s in (-1, 1)]; return dict(bok=22, vys=12)
def dyne():
    m = zive('dyne', (1, .20, .01), (1, .36, .02), (.50, .03, .01), .40, .25, .7)
    for i in range(10): a = i * math.pi / 5 + .16; koule((.50, .40, .78), m, loc=(.62 * math.cos(a), .62 * math.sin(a), -.1), rot=(0, 0, math.degrees(a)))
    trubka([(0, 0, .5), (.02, 0, .82), (.16, 0, 1.08), (.34, 0, 1.18)], [.20, .13, .12, .15], drevo(True, 2), jemne=6); prsten(.21, .08, zlato(), loc=(0, 0, .66), rot=(90, 0, 0)); listek((-.12, -.18, .66), (30, -62, 0), .48); trubka([(.2 + .13 * math.sin(t * 9) + .5 * t, -.2 - .3 * t, .72 + .10 * math.cos(t * 9)) for t in np.linspace(0, 1, 30)], .035, zlato_sv()); return dict(bok=14, vys=16)
def kukurice():
    m = hmota('zrno', (1, .56, .03), .25, 0, .35, lak=.8); m2 = hmota('zrno2', (1, .74, .12), .25, 0, .40, lak=.8)
    with misto(rot=(0, 20, 0)):
        for j in range(13):
            z = -.75 + j * .165; R = .50 * math.sin(math.pi * min(1, (j + 5.5) / 18.6)) ** .7
            for i in range(11): a = (i + .5 * (j % 2)) * 2 * math.pi / 11; koule((.155 * R / .5 + .02, .12, .098), m if (i * 3 + j) % 4 else m2, loc=(R * math.cos(a), R * math.sin(a), z), rot=(0, 0, math.degrees(a) + 90))
        koule(.40, m, loc=(0, 0, -.4), s=(1, 1, 1.9))
        for x, y, a, rz, s in ((-.34, -.14, -20, 24, .80), (.36, -.14, 22, -24, .76), (0, .34, 0, 0, .9), (.02, -.44, 2, 0, .56)): listek((x * .5, y, -1.28), (-8 if y < 0 else 6, a, rz), s)
        soustruh([(.10, -1.62), (.20, -1.58), (.24, -1.30), (.34, -1.12), (0, -1.0)], zlato()); klenot(.13, 'Zeme', (0, -.30, -1.22))
    return dict(bok=10, vys=10)
def hvezda_o():
    K = hladce([(r * math.cos(a), r * math.sin(a)) for i in range(10) for a, r in [(math.radians(90 + 36 * i), 1.28 if i % 2 == 0 else .66)]], 9)
    puf(K, .30, zive('karambola', (.45, .70, .02), (.95, .90, .05), (.12, .40, .02), .40), R=.32, hlad=8); lem(K, .075, zive('karOkraj', (.05, .45, .03), (.25, .80, .05), (0, .2, .02), .4)); m = hmota('karD', (1, .90, .30), .3, 0, .42, lak=.8); puf(K * .74, .12, m, R=.2, loc=(0, -.24, 0))
    for i in range(5): a = math.radians(90 + 72 * i); koule((.055, .045, .13), tma(), loc=(.36 * math.cos(a), -.37, .36 * math.sin(a)), rot=(0, 90 - math.degrees(a), 0))
    klenot(.13, 'Zeme', (0, -.36, 0)); return dict(bok=14, vys=10)
def kropeni():
    zl = zlato(); m = zive('konev', (.0, .16, .80), (.03, .55, 1), (.0, .04, .34), .32, .25, .8)
    soustruh([(.70, -.80), (.78, -.76), (.80, -.65), (.70, .30), (.64, .40), (.52, .42), (.50, .30), (0, .30)], m); valec(.83, .15, zl, .05, loc=(0, 0, -.72)); valec(.725, .13, zl, .05, loc=(0, 0, .33)); klenot(.27, 'Vzduch', (0, -.76, -.20), zuby=8)
    trubka([(.55, 0, -.45), (.92, 0, -.18), (1.14, 0, .42), (1.26, 0, .72)], [.24, .19, .15, .15], m, jemne=8)
    with misto((1.28, 0, .76), (0, 38, 0)): soustruh([(.14, -.05), (.38, .22), (.38, .30), (.30, .34), (0, .36)], zl)
    trubka([(-.62, 0, .30), (-1.05, 0, .42), (-1.22, 0, 0), (-1.05, 0, -.42), (-.72, 0, -.50)], .10, zl, jemne=8); trubka([(-.50, 0, .38), (-.40, 0, 1.0), (.06, 0, 1.22), (.44, 0, .92), (.52, 0, .38)], .10, zl, jemne=8)
    for x, z in ((1.62, .42), (1.80, .80)):
        with misto((x, 0, z - .12), s=.20): soustruh(KAPKA(), zivel('Voda', sila=.6), 32, 80)
    return dict(bok=14, vys=16)
def puda():
    zl = zlato(); m = hmota('hlina', (.20, .055, .035), .85, 0, .12, hrb=1, mer=5); r = random.Random(5)
    soustruh([(.55, -1.15), (.62, -1.15), (.86, -.52), (.80, -.48), (0, -.5)], drevo(True, 2)); valec(.92, .22, zl, .07, loc=(0, 0, -.50)); valec(.64, .13, zl, .04, loc=(0, 0, -1.12)); klenot(.19, 'Zeme', (0, -.77, -.83)); koule((.80, .80, .34), m, loc=(0, 0, -.42))
    for _ in range(26): a = r.uniform(0, 6.28); q = r.uniform(.25, .72); koule(r.uniform(.08, .15), m, loc=(q * math.cos(a), q * math.sin(a), -.42 + .30 * math.sqrt(1 - (q / .8) ** 2)))
    trubka([(0, 0, -.2), (.03, 0, .15), (0, 0, .48)], [.10, .085, .08], zivel('Zeme', sila=.45), jemne=6); listek((-.02, 0, .40), (0, -58, 0), .60); listek((.02, 0, .40), (0, 52, 0), .68); return dict(bok=14, vys=16)
def strasak():
    zl = zlato(); py = hmota('pytel', (1, .74, .42), .8, 0, .26, hrb=.8, mer=7); sl = hmota('slama', (1, .72, .10), .6, 0, .42); sl2 = hmota('slama2', (1, .52, .04), .6, 0, .32); r = random.Random(2)
    koule((.80, .72, .74), py, loc=(0, 0, -.10))
    for s in (-1, 1):
        for i in range(9): z = .22 - i * .045; trubka([(s * .62, -.30 + .06 * i, .30), (s * .92, -.34 + .07 * i, .02 - r.random() * .1), (s * (.98 + r.random() * .2), -.36 + .08 * i, -.42 - r.random() * .28)], [.05, .055, .02], sl if i % 2 else sl2, jemne=4)
    for i in range(9): x = -.42 + i * .105; trubka([(x * .8, -.62, .34), (x * 1.25, -.80, .16 - r.random() * .10)], [.055, .02], sl if i % 2 else sl2)
    soustruh([(1.36, .30), (1.40, .34), (1.30, .42), (.80, .46), (.72, .52), (.60, 1.02), (.44, 1.16), (0, 1.20)], drevo(True, 2), 64, 60); valec(.755, .20, zl, .06, loc=(0, 0, .56)); klenot(.19, 'Zeme', (0, -.76, .58)); trubka([(1.37 * math.cos(a), 1.37 * math.sin(a), .34) for a in [i * math.pi / 32 for i in range(64)]], .055, zl, True)
    for s in (-1, 1): valec(.19, .09, zl, .03, loc=(s * .30, -.68, -.06), rot=(90, 0, s * 18)); valec(.12, .12, tma(), .02, loc=(s * .30, -.70, -.06), rot=(90, 0, s * 18))
    trubka([(-.42, -.62, -.28), (-.20, -.68, -.46), (.20, -.68, -.46), (.42, -.62, -.28)], .042, tma(), jemne=6); [trubka([(x, -.72, -.38), (x, -.70, -.56)], .03, tma()) for x in (-.18, 0, .18)]; sit([(-.10, -.66, -.24), (.10, -.66, -.24), (0, -.66, -.06), (0, -.98, -.20)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], hmota('nos', (1, .20, .01), .4, 0, .4), False); [koule((.11, .05, .09), hmota('tvar', (1, .22, .16), .6, 0, .3), loc=(x, -.60, -.30), rot=(0, 0, 50 if x > 0 else -50)) for x in (-.50, .50)]
    for s in (-1, 1): puf(zmen([(0, .0), (.55, .30), (.60, -.30)], 1, 0, 0) * (s, 1), .14, zivel('Ohen', sila=.4), R=.2, loc=(0, -.45, -.84))
    koule(.16, zl, loc=(0, -.52, -.84)); return dict(bok=14, vys=6)

# ------------------------------------------------------------------ more a ostrov
def trup(m, L=1.3, s=.55, h=.7):
    """trup lode, prid k +x"""
    v = []; n = 24; P = 9
    for i in range(n + 1):
        u = -1 + 2 * i / n; w = s * (1 - max(0, u) ** 2.6) * (1 - .35 * max(0, -u) ** 3) + .01; zv = .34 * max(0, u) ** 2.2 + .22 * max(0, -u) ** 2
        for j in range(P): a = math.pi * j / (P - 1); q = abs(math.cos(a)) ** .7 * math.copysign(1, math.cos(a)); v.append((u * L * (1 - .20 * math.sin(a) * abs(u)), -w * q, zv - (h + zv * .4) * math.sin(a) ** .8))
    f = [(i * P + j, (i + 1) * P + j, (i + 1) * P + j + 1, i * P + j + 1) for i in range(n) for j in range(P - 1)] + [tuple(range(P))] + [tuple(n * P + j for j in range(P))] + [(i * P, (i + 1) * P, (i + 1) * P + P - 1, i * P + P - 1) for i in range(n)]
    sit(v, f, m, uhel=50)
    for s_ in (0, P - 1): trubka([v[i * P + s_] for i in range(n + 1)], .075, zlato())
    trubka([v[i * P + 2] for i in range(1, n)], .035, zlato_sv()); return v
def plachta(ob, m, vyd=.28, lem_=True, **k):
    o = puf(ob, vyd, m, R=1.0, hlad=20, zada=-.72, **k)
    if lem_: lem(ob, .05, zlato(), **{a: b for a, b in k.items()})
    return o
def pristav():
    trup(drevo(True)); zl = zlato(); trubka([(-.1, 0, -.1), (-.1, 0, 2.15)], .085, drevo(True, 2)); koule(.13, zlato_sv(), loc=(-.1, 0, 2.2)); prsten(.10, .05, zl, loc=(-.1, 0, .35), rot=(90, 0, 0))
    a = hladce([(0, .38, 'r'), (1.02, .42, 'r'), (.78, 1.10), (0, 2.0, 'r')], 10); b = hladce([(-.2, .42, 'r'), (-.2, 1.85, 'r'), (-.72, 1.1), (-.95, .46, 'r')], 10); m = latka('Ohen'); o = plachta(a, m, .30); plachta(b, latka('Voda'), .24)
    with misto((.36, na(o, .36, .88) - .02, .86), s=(.27, .3, .27)): puf(PLAMEN, .2, hmota('znakP', (1, .82, .25), .4, 0, .6), R=.3)
    klenot(.14, 'Fial', (.62, -.50, -.10), (0, 0, 14)); trubka([(x, -.62, -.60 + .07 * math.sin(x * 5)) for x in np.linspace(-1.45, 1.45, 30)], .13, zivel('Voda', sila=.5)); return dict(bok=12, vys=12)
def ostrov(r=1.25, voda_=False):
    """letajici ostruvek: trava, hlina, skala dole"""
    g = zive('trava', (.06, .42, .04), (.30, .80, .06), (.0, .20, .03), .35, .6, .2); km = hmota('skala', (.30, .11, .13), .8, 0, .16, hrb=.8, mer=3); n = 48; rr = random.Random(6)
    soustruh([(0, -1.05), (.28, -.92), (.55, -.62), (.90, -.36), (r * .93, -.12), (r * .9, 0), (0, 0)], km, 11, 10); soustruh([(r * .80, -.16), (r * 1.02, -.14), (r * 1.06, 0), (r, .10), (r * .6, .17), (0, .18)], g, n, 80)
    for i in range(15): a = i * 2 * math.pi / 15; koule((.17, .17, .15 + .12 * rr.random()), g, loc=(r * .97 * math.cos(a), r * .97 * math.sin(a), -.12))
def domu():
    ostrov(1.42)
    with misto((-.18, .05, .92), (0, 0, 8), .82): dum(zive('strDum', (.0, .20, .75), (.03, .50, 1), (.0, .05, .32), .32, .4, .4), krem()); dvere(0, 1.05); klenot(.16, 'Ohen', (0, -.76, .42))
    trubka([(1.0, -.35, .1), (1.02, -.35, .55)], [.10, .08], drevo(True, 2)); [koule(s, list_(), loc=(1.02 + x, -.35 + y, z)) for x, y, z, s in ((0, 0, .85, .34), (-.16, -.08, .66, .22), (.18, .02, .68, .23), (.02, 0, 1.12, .22))]
    for x, y in ((-1.05, -.65), (.42, -1.05)): koule(.09, hmota('kvet', (1, .25, .55), .4, 0, .4), loc=(x, y, .20))
    return dict(bok=20, vys=16)
def plachty():
    zl = zlato(); trubka([(-.95, 0, -1.4), (-.95, 0, 1.45)], .10, drevo(True, 2)); [valec(.145, .14, zl, .04, loc=(-.95, 0, z)) for z in (-1.35, -.62, 1.15)]
    with misto((-.95, 0, 1.52), s=.24): soustruh([(0, 1.1), (.5, .2), (.62, -.25), (.35, -.7), (0, -.75)], zlato_sv())
    ob = hladce([(-.92, 1.08, 'r'), (0, 1.02), (1.35, .52, 'r'), (.98, .10, 'r'), (1.30, -.42, 'r'), (.1, -.52), (-.92, -.55, 'r')], 10); o = plachta(ob, latka('Vzduch', .38), .24)
    with misto((-.02, na(o, 0, .26) - .06, .30), s=(.52, .4, .52)): vir(hmota('znakV', (.02, .28, .85), .3, .1, .45, lak=.8), .22)
    return dict(bok=14, vys=8)
def zamek():
    zl = zlato(); trubka([(-.58, 0, .1), (-.58, 0, .70)] + [(.58 * math.cos(a), 0, .70 + .58 * math.sin(a)) for a in np.linspace(math.pi, 0, 20)] + [(.58, 0, .70), (.58, 0, .1)], .17, ocel())
    for x in (-.58, .58): valec(.23, .14, zl, .04, loc=(x, 0, .26))
    deska(obdelnik(2.0, 1.55, .34), .86, zl, .14, loc=(0, 0, -.55)); deska(obdelnik(1.56, 1.12, .22), .1, drevo(True), .03, loc=(0, -.42, -.55)); 
    for x in (-.82, .82):
        for z in (-.62, .62): koule(.075, zlato_sv(), loc=(x, -.42, -.55 + z))
    prsten(.33, .085, zlato_sv(), loc=(0, -.48, -.50)); koule((.2, .06, .2), tma(), loc=(0, -.48, -.44)); kvadr(.15, .08, .42, tma(), .03, loc=(0, -.47, -.66)); return dict(bok=22, vys=12)
def cas():
    zl = zlato(); 
    for s in (-1, 1): valec(.88, .20, drevo(True, 2), .05, loc=(0, 0, s * 1.22)); valec(.94, .10, zl, .04, loc=(0, 0, s * 1.10)); valec(.80, .10, zl, .04, loc=(0, 0, s * 1.35))
    for a in (-14, 194, 90): x, y = .76 * math.cos(math.radians(a)), .76 * math.sin(math.radians(a)); trubka([(x, y, -1.1), (x, y, 1.1)], .075, zl); koule(.12, zlato_sv(), loc=(x, y, 0))
    g = [(.02, 0)] ; q = hladce([(.07, 0), (.16, .16), (.52, .55), (.60, .86), (.52, 1.06)], 8, False); sk = hmota('banka', (.62, .90, 1), .03); b = sk.node_tree.nodes['Principled BSDF']; b.inputs['Transmission Weight'].default_value = 1; b.inputs['IOR'].default_value = 1.08; b.inputs['Alpha'].default_value = .38
    soustruh([(r, -z) for r, z in q[::-1]] + [(r, z) for r, z in q[1:]], sk, 48, 80); p = zive('pisek', (1, .22, .01), (1, .66, .06), (.8, .10, .01), 1.0, .5, .1)
    soustruh([(0, 0)] + [(r * .90, z) for r, z in q if z < .74] + [(0, .70)], p, 40, 40); soustruh([(0, -1.05), (.48, -1.04), (.54, -.86), (.50, -.74), (.12, -.42), (0, -.38)], p, 40, 40); trubka([(0, 0, -.5), (0, 0, .1)], .045, p); return dict(bok=16, vys=12)
IKONY = {'Obchod': obchod, 'Farma': farma, 'Hvezda': hvezda_z, 'Listek': listek_vst, 'Krizeni': krizeni, 'Arena': arena, 'Chovna': chovna, 'Most': most, 'Hnizdo': hnizdo, 'susenka': susenka, 'bobule': bobule, 'meloun': meloun, 'dyne': dyne, 'kukurice': kukurice, 'hvezda': hvezda_o,
         'Kropeni': kropeni, 'Puda': puda, 'Strasak': strasak, 'Pristav': pristav, 'Domu': domu, 'Plachty': plachty, 'Zamek': zamek, 'Cas': cas}
