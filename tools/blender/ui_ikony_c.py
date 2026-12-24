"""Ikony UI, cast C: boj, okna a emoce. Spousti se pres ui_ikony.py."""
import math, random
import numpy as np
from ui_ikony import *
from ui_ikony_a import *
from ui_ikony_a import SRDCE
from ui_ikony_b import listek, latka, ostrov, cip, ZIVLY

def kniha():
    zl = zlato(); pa = hmota('papir', (1, .88, .66), .7, 0, .25)
    with misto(rot=(0, -10, -14)):
        kvadr(1.62, .16, 2.1, drevo(True, 2), .06, loc=(.03, -.33, 0)); kvadr(1.62, .16, 2.1, drevo(True, 2), .06, loc=(.03, .33, 0)); kvadr(1.50, .54, 1.94, pa, .03, loc=(.02, 0, 0)); [kvadr(1.52, .02, 1.96, hmota('papir2', (.75, .52, .30), .8), .005, loc=(.02, y, 0)) for y in (-.14, 0, .14)]
        puf(zmen(obdelnik(.40, 2.1, .1), 1), .1, drevo(False, 2), R=.2, loc=(-.80, 0, 0), rot=(0, 0, 90)); trubka([(-.80, 0, -1.04), (-.80, 0, 1.04)], .36, drevo(False, 2)); [prsten(.375, .05, zl, loc=(-.80, 0, z), rot=(90, 0, 0)) for z in (-.74, -.30, .30, .74)]
        for x, z, a in ((.70, .90, 0), (.70, -.90, 90), (-.42, .90, -90), (-.42, -.90, 180)): deska(zmen([(.17, .17), (-.30, .17), (.17, -.30)], 1, 0, 0, -a), .24, zl, .03, loc=(x, -.33, z)); koule(.06, zlato_sv(), loc=(x + .06 * (1 if x > 0 else -1), -.47, z + .06 * (1 if z > 0 else -1)))
        with misto((.14, -.43, 0)): deska(cip(.56, .40, 4), .10, zl, .03); klenot(.29, 'Voda', (0, -.07, 0))
        for i, z in enumerate(ZIVLY): a = math.radians(45 + 90 * i); koule((.10, .06, .10), zivel(z, sila=.7), loc=(.14 + .50 * math.cos(a), -.42, .62 * math.sin(a)))
        kvadr(.20, .05, .55, latka('Ohen'), .02, loc=(.45, .02, -1.2))
    return dict(bok=16, vys=12)
FAJFKA = hladce([(-1.22, .02, 'r'), (-.80, .42, 'r'), (-.32, -.06, 'r'), (.84, 1.06, 'r'), (1.26, .62, 'r'), (-.30, -.96, 'r')], 6)
def zaobli(ob, r=.12, n=5):
    ob = prevzorkuj(ob, .03); k = np.ones(int(2 * r / .03) | 1); k /= k.sum(); q = len(k) // 2; w = np.vstack([ob[-q:], ob, ob[:q]]); return np.column_stack([np.convolve(w[:, i], k, 'valid') for i in (0, 1)])
def se_lemem(ob, z, h=.30, R=.30, r=.085, m=None):
    puf(ob, h, m or zivel(z, sila=.5), R=R, hlad=10); lem(ob, r, zlato())
def fajfka(): ob = zaobli(FAJFKA); se_lemem(ob, 'Zeme', .28, .24, .095); odlesk((.14, .04, .06), (.70, -.30, .72), (0, -44, 0)); return dict(bok=14, vys=8)
def koruna():
    zl = zlato(); n = 80; v = []
    def vr(a): u = (a / (2 * math.pi) * 5) % 1; return .02 + 1.02 * (1 - abs(2 * u - 1)) ** .85
    A0 = -math.pi / 2 - math.pi / 5
    for i in range(n):
        a = i * 2 * math.pi / n; h = vr(a); q = a + A0; r1 = 1.0 + .22 * max(h, 0)
        for r, z in ((1.0, -.72), (1.0 + .04, -.3), (r1, h), (r1 - .10, h - .02), (.90, -.3), (.90, -.72)): v.append((r * math.cos(q), r * math.sin(q), z))
    sit(v, [(i * 6 + j, ((i + 1) % n) * 6 + j, ((i + 1) % n) * 6 + (j + 1) % 6, i * 6 + (j + 1) % 6) for i in range(n) for j in range(6)], hmota('zlatoB', (1, .60, .06), .24, .6, .42, lak=.6), uhel=50)
    trubka([(1.03 * math.cos(a), 1.03 * math.sin(a), -.70) for a in [i * math.pi / 32 for i in range(64)]], .11, zl, True); trubka([(1.04 * math.cos(a), 1.04 * math.sin(a), -.22) for a in [i * math.pi / 32 for i in range(64)]], .055, zl, True)
    koule((.92, .92, .62), hmota('samet', (.38, .02, .12), .8, 0, .25), loc=(0, 0, -.30))
    for i in range(5): a = A0 + (i + .5) * 2 * math.pi / 5; z = (ZIVLY + ('Fial',))[(i + 1) % 5]; koule(.17, zivel(z, sila=.7), loc=(1.21 * math.cos(a), 1.21 * math.sin(a), 1.12)); prsten(.13, .05, zl, loc=(1.21 * math.cos(a), 1.21 * math.sin(a), 1.0), rot=(90, 0, 0))
    for i, z in enumerate(('Voda', 'Ohen', 'Zeme')): a = -90 + (i - 1) * 50; klenot(.18, z, (1.06 * math.cos(math.radians(a)), 1.06 * math.sin(math.radians(a)), -.46), (0, 0, a + 90))
    return dict(bok=0, vys=14)
def najit():
    zl = zlato(); sk = zive('lupa', (.10, .55, 1), (.62, .95, 1), (.0, .20, .60), .5, .05)
    with misto(rot=(0, -42, 0)):
        with misto((0, 0, .42)): prsten(.88, .16, zl); prsten(.74, .05, zlato_sv(), loc=(0, -.10, 0)); koule((.80, .16, .80), sk); puf(hladce([(-.56, .0), (-.40, .40), (0, .58), (-.02, .46), (-.28, .28), (-.42, -.02)], 6), .04, hmota('svetlo', (.62, .95, 1), .2, 0, .9), R=.1, loc=(0, -.15, 0))
        valec(.20, .22, zl, .05, loc=(0, 0, -.68)); trubka([(0, 0, -.75), (0, 0, -1.2), (0, 0, -1.72)], [.15, .20, .17], drevo(True, 2), jemne=6); valec(.21, .16, zl, .05, loc=(0, 0, -1.70)); koule(.18, zivel('Fial', sila=.7), loc=(0, 0, -1.84))
    return dict(bok=14, vys=8)
def lek():
    a, b = .42, 1.18; K = zaobli([(-a, -b), (a, -b), (a, -a), (b, -a), (b, a), (a, a), (a, b), (-a, b), (-a, a), (-b, a), (-b, -a), (-a, -a)], .15); se_lemem(K, 'Zeme', .32, .30, .10)
    with misto((0, -.36, 0), s=(.42, .4, .42)): puf(SRDCE, .3, hmota('srdceB', (.95, 1, .82), .3, 0, .6, lak=.8), R=.5)
    odlesk((.13, .04, .07), (-.12, -.33, .92)); return dict(bok=16, vys=10)
def stit():
    ob = hladce([(0, 1.12, 'r'), (.50, .98), (1.02, 1.0, 'r'), (1.02, .10), (.70, -.70), (0, -1.32, 'r'), (-.70, -.70), (-1.02, .10), (-1.02, 1.0, 'r'), (-.50, .98)], 12); zl = zlato(); zd = .05
    def orez(p, osa, s, c):
        ven = []
        for q, w in zip(p, np.roll(p, -1, 0)):
            a, b = s * (q[osa] - c), s * (w[osa] - c)
            if a >= 0: ven.append(q)
            if a * b < 0: ven.append(q + (w - q) * a / (a - b))
        return np.array(ven)
    for z, sx, sy in (('Ohen', -1, 1), ('Voda', 1, 1), ('Zeme', -1, -1), ('Vzduch', 1, -1)):
        k = orez(orez(ob, 0, sx, 0), 1, sy, zd); deska(k, .30, zivel(z, sila=.45), .03)
        with misto((sx * .48, -.17, .56 if sy > 0 else -.42), (0, 0, 0), (.30, .4, .30)): ZNAK[z](znak_(z)) if z != 'Vzduch' else vir(hmota('znakV', (.02, .28, .85), .3, .1, .45, lak=.8), .22, 2)
    lem(ob, .125, zl); trubka([(0, -.17, 1.1), (0, -.17, -1.3)], .065, zl); trubka([(-1.02, -.17, zd), (1.02, -.17, zd)], .065, zl); klenot(.20, 'Fial', (0, -.24, zd)); return dict(bok=16, vys=8)
def praskliny(m):
    """zhava lava ve sparach kamene"""
    n, l = m.node_tree.nodes, m.node_tree.links; q = n.new('ShaderNodeTexCoord'); v = n.new('ShaderNodeTexVoronoi'); v.feature = 'DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value = 1.7; l.new(q.outputs['Object'], v.inputs['Vector']); r = n.new('ShaderNodeValToRGB'); e = r.color_ramp.elements; e.new(.5)
    for i, (p, c) in enumerate(((.03, (1, .55, .05)), (.075, (1, .10, .0)), (.13, (.05, .015, .03)))): e[i].position = p; e[i].color = (*c, 1)
    b = n['Principled BSDF']; l.new(v.outputs['Distance'], r.inputs[0]); l.new(r.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.2
def meteor():
    with misto(rot=(0, 48, 0)):
        with misto((0, .1, .62), s=(1.05, .9, 1.25)):
            puf(PLAMEN, .55, zivel('Ohen', sila=.62), R=.5, hlad=20); puf(JADRO, .3, zive('jadro', (1, .93, .42), (1, .60, .03), (1, .36, .01), .75), R=.34, hlad=20, loc=(0, -.46, -.05))
        m = hmota('meteor', (.16, .06, .09), .7, 0, .25, hrb=.6, mer=3); me = koule(.78, m, loc=(0, -.28, -.42))
        for v in me.data.vertices: v.co *= 1 + .16 * noise.noise(v.co * 1.6)
        praskliny(m)
    return dict(bok=10, vys=8)
def kombo():
    m = zive('drap', (.95, .03, .01), (1, .16, .01), (.6, .01, .01), .55)
    for x, L, y in ((-.62, .88, .1), (0, 1.08, 0), (.62, .88, -.1)):
        with misto((x, y, 0), (0, 24, 0), (1, 1, L)):
            ob = hladce([(-.16, 1.45, 'r'), (.17, .72), (.26, 0), (.14, -.74), (-.24, -1.45, 'r'), (-.10, -.70), (-.06, .0), (-.04, .74)], 10); puf(ob, .20, m, R=.2, hlad=4); lem(ob, .055, zlato())
            puf(hladce([(.02, .92, 'r'), (.17, .0), (.0, -.92, 'r'), (.04, .0)], 8), .05, hmota('jadroK', (1, .90, .45), .3, 0, .9), R=.06, loc=(0, -.17, 0))
    return dict(bok=12, vys=8)
def omraceni():
    B = zaobli([(.22, 1.35), (-.80, -.12), (-.14, -.12), (-.42, -1.38), (.82, .30), (.14, .30), (.72, 1.35)], .05); se_lemem(B, None, .26, .22, .085, zive('blesk', (1, .55, .01), (1, .92, .12), (1, .30, .01), .6)); return dict(bok=16, vys=8)
SIP = [(0, 1.28), (1.08, .16), (.46, .16), (.46, -1.12), (-.46, -1.12), (-.46, .16), (-1.08, .16)]
def posila(): se_lemem(zaobli(SIP, .10), 'Zeme', .32, .30, .10); odlesk((.14, .04, .07), (-.30, -.34, .56), (0, -46, 0)); return dict(bok=16, vys=10)
def sipka():
    ob = zaobli(np.array(SIP) * (1, -1), .10); puf(ob, .32, hmota('zlatoB', (1, .60, .06), .24, .6, .42, lak=.6), R=.28, hlad=10); lem(ob, .085, zlato_sv()); klenot(.20, 'Fial', (0, -.34, -.30)); return dict(bok=16, vys=10)
def dojo():
    zl = zlato(); d = drevo(True, 2); dv = drevo(True, 0)
    for x in (-.86, .86): valec(.30, .30, zl, .07, loc=(x, 0, -1.25)); trubka([(x * 1.03, 0, -1.15), (x * .95, 0, .80)], [.23, .20], d); valec(.26, .13, zl, .04, loc=(x * .97, 0, .20)); valec(.25, .12, zl, .04, loc=(x * .95, 0, .84))
    kvadr(2.35, .26, .24, dv, .05, loc=(0, 0, .42)); [kvadr(.12, .32, .30, zl, .04, loc=(x, 0, .42)) for x in (-1.18, 1.18)]; kvadr(.42, .32, .52, zl, .06, loc=(0, -.02, .72)); klenot(.16, 'Ohen', (0, -.20, .72))
    def tram(L, z0, w, h, m, zv): v = []; n = 24; [v.extend([(u * L * k, y, z0 + zv * abs(u) ** 2.4 + dz) for y, dz, k in ((-w, 0, .95), (-w, h, 1), (w, h, 1), (w, 0, .95))]) for u in np.linspace(-1, 1, n + 1)]; return sit(v, [(i * 4 + j, i * 4 + 4 + j, i * 4 + 4 + (j + 1) % 4, i * 4 + (j + 1) % 4) for i in range(n) for j in range(4)] + [(0, 1, 2, 3), tuple(n * 4 + j for j in range(4))], m, uhel=30)
    tram(1.42, .92, .22, .20, dv, .20); tram(1.60, 1.12, .32, .17, zl, .24); return dict(bok=20, vys=8)
def pero_kridla(m, poc=4):
    for i in range(poc):
        L = 1.25 - i * .22
        with misto((.10 * i, -.03 * i, -.26 * i), (0, 52 + i * 11, 0)): puf(hladce([(-.10, 0), (-.20, L * .55), (-.06, L * .92), (.08, L), (.17, L * .7), (.14, 0)], 8), .10, m, R=.16, hlad=2)
def beh():
    zl = zlato(); k = zive('kuze', (.36, .025, .09), (.68, .09, .19), (.18, .01, .05), .32, .3, .6)
    tv = hladce([(-.62, 1.05, 'r'), (-.60, .20), (-.74, -.40), (-.66, -.80, 'r'), (.60, -.82), (1.18, -.76), (1.22, -.40), (.90, -.12), (.40, .02), (.16, .32), (.18, 1.05, 'r')], 10); puf(tv, .42, k, R=.42, hlad=14)
    deska(hladce([(-.72, -.74, 'r'), (1.22, -.76, 'r'), (1.30, -.90), (1.16, -1.02, 'r'), (.05, -1.0, 'r'), (-.02, -.94, 'r'), (-.14, -.94, 'r'), (-.20, -1.10, 'r'), (-.76, -1.10, 'r')], 5), .86, zl, .07); deska(obdelnik(.98, .30, .12), .84, zl, .12, loc=(-.21, 0, 1.0))
    trubka([(-.66, -.30, .06), (-.30, -.46, .02), (.26, -.38, .14)], .055, zl, jemne=6); klenot(.17, 'Vzduch', (.02, -.46, .02)); puf(hladce([(.58, -.34), (.92, -.30), (1.12, -.46), (1.12, -.70), (.62, -.70)], 8), .08, zl, R=.12, loc=(0, -.36, 0))
    with misto((-.16, -.44, .56), (0, 0, 0), (-1.12, 1, 1.12)): pero_kridla(zive('pero', (.20, .62, 1), (.92, .99, 1), (.05, .32, .85), .45, .4, .3))
    return dict(bok=12, vys=10)
def tanec():
    zl = zlato(); m = zive('nota', (.20, .03, .85), (.10, .60, 1), (.05, .01, .35), .55)
    with misto(rot=(0, -6, 0)):
        for x, z in ((-.72, -.92), (.72, -.62)):
            with misto((x, 0, z), (0, -24, 0)): koule((.50, .30, .37), m); trubka([(.50 * math.cos(a), 0, .37 * math.sin(a)) for a in [i * math.pi / 24 for i in range(48)]], .07, zl, True)
        trubka([(-.32, 0, -.86), (-.32, 0, .95)], .095, zl); trubka([(1.12, 0, -.56), (1.12, 0, 1.25)], .095, zl); ob = [(-.42, .56), (1.22, .86), (1.22, 1.36), (-.42, 1.06)]; se_lemem(zaobli(ob, .05), None, .18, .16, .07, m)
    klenot(.13, 'Ohen', (.36, -.22, .96)); return dict(bok=16, vys=8)
def krumpac():
    zl, oc = zlato(), ocel()
    with misto(rot=(0, 40, 0)):
        trubka([(0, 0, -1.45), (0, 0, -.5), (0, 0, .95)], [.17, .18, .15], drevo(True, 2), jemne=8); [valec(r, .15, zl, .04, loc=(0, 0, z)) for z, r in ((-1.36, .22), (-1.12, .21), (.22, .20))]; koule(.2, zl, loc=(0, 0, -1.46))
        hl = hladce([(-1.42, .02, 'r'), (-1.0, .56), (-.35, .84), (.35, .84), (1.0, .56), (1.42, .02, 'r'), (.92, .26), (.35, .40), (-.35, .40), (-.92, .26)], 10); puf(hl, .24, oc, R=.18, hlad=3); kvadr(.52, .56, .62, zl, .09, loc=(0, 0, .62)); klenot(.19, 'Zeme', (0, -.30, .62))
        for s in (-1, 1): kvadr(.14, .50, .52, zl, .04, loc=(s * .62, 0, .56), rot=(0, s * 26, 0))
    return dict(bok=16, vys=10)

# ------------------------------------------------------------------ emoce: tlapky a mazlicci ze hry
def tlapka(z, polst):
    """tlapka zvednuta, polstarky ke kamere"""
    d, h, o = BARVY[z]; m = zive('srst' + z, d, h, o, .40, .45, .25); pm = hmota('pol' + z, polst, .35, 0, .38, lak=.6); dr = hmota('dr', (1, .92, .72), .25, 0, .3, lak=1)
    koule((.74, .42, .66), m, loc=(0, 0, 0)); trubka([(0, 0, -.2), (0, .03, -.8), (0, .05, -1.25)], [.60, .46, .46], m, jemne=6)
    for x, zz, a, r in ((-.68, .48, -30, .26), (-.26, .84, -10, .29), (.26, .84, 10, .29), (.68, .48, 30, .26)):
        with misto((x, 0, zz), (0, a, 0)): koule((r, .30, r * 1.35), m); koule((r * .66, .16, r * .86), pm, loc=(0, -.20, .02)); soustruh([(.10, 0), (.07, .14), (0, .26)], dr, 16, 60, loc=(0, -.02, r * 1.22))
    puf(hladce([(0, -.40), (.36, -.38), (.44, -.08), (.24, .20), (0, .30), (-.24, .20), (-.44, -.08), (-.36, -.38)], 8), .12, pm, R=.2, loc=(0, -.36, -.02))
    valec(.52, .22, zlato(), .07, loc=(0, .04, -1.05)); klenot(.16, z, (0, -.49, -1.05))
def mavani():
    with misto(rot=(0, 14, 0)): tlapka('Ohen', (1, .72, .42))
    for s, r in ((1, 1.45), (1, 1.72), (-1, 1.45), (-1, 1.72)):
        c = 14; q = [(r * math.sin(math.radians(c + s * a)), 0, r * math.cos(math.radians(c + s * a)) - .35) for a in np.linspace(44, 64 if r < 1.6 else 68, 10)]; trubka(q, .075, zlato_sv())
    return dict(bok=10, vys=6)
def jasot():
    d = pet('Zephyrl_1_Baby', uprav={'Wing_R': (0, -46, 0, 1.75), 'Wing_L': (0, 46, 0, 1.75)}); bpy.context.view_layer.update()
    P = np.array([tuple(o.matrix_world @ v.co) for o in d if not o.name.startswith('Wing') for v in o.data.vertices]); lo, hi = P.min(0), P.max(0); h = hi[2] - lo[2]
    for s, z, r, u in ((-1, 1.0, .125, 12), (1, 1.0, .125, -12)):
        with misto(((lo[0] + hi[0]) / 2 + s * h * .42, lo[1], lo[2] + h * z), (0, u, 0), h * r): puf(cip(1.2, .58), .4, zlato_sv(), R=.6, hlad=2)
    return dict(bok=8, vys=5)
def petka():
    with misto((-.86, .1, 0), (0, 22, -8)): tlapka('Ohen', (1, .72, .42))
    with misto((.86, -.1, 0), (0, -22, 8)): tlapka('Voda', (.60, .95, 1))
    for a, L in ((-34, .42), (0, .55), (34, .42)): m = matice((math.sin(math.radians(a)) * 1.0, 0, 1.0 + math.cos(math.radians(a)) * .75), (0, a, 0)); trubka([m @ Vector((0, 0, 0)), m @ Vector((0, 0, L * .4)), m @ Vector((0, 0, L))], [.05, .11, .03], zlato_sv(), jemne=5)
    return dict(bok=4, vys=5)
def sednout():
    zl = zlato()
    for a in (35, 145, 215, 325): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); trubka([(c * .66, s * .66, .25), (c * .82, s * .82, -.5), (c * .98, s * .98, -1.15)], [.14, .12, .10], drevo(True, 2)); koule(.15, zl, loc=(c * .98, s * .98, -1.15)); valec(.16, .14, zl, .03, loc=(c * .72, s * .72, -.04))
    trubka([(.84 * math.cos(a), .84 * math.sin(a), -.60) for a in [i * math.pi / 32 for i in range(64)]], .06, zl, True); valec(1.08, .24, drevo(True, 0), .06, loc=(0, 0, .30)); valec(1.13, .12, zl, .05, loc=(0, 0, .30))
    soustruh([(.98, .40), (1.06, .50), (1.02, .64), (.80, .76), (.4, .80), (0, .78)], zive('polstar', (.0, .22, .90), (.05, .58, 1), (.0, .06, .40), .35, .5, .3), 64, 80); koule((.12, .12, .06), zlato_sv(), loc=(0, 0, .80)); klenot(.13, 'Voda', (0, -1.13, .30)); return dict(bok=18, vys=22)
def rybka(d, h, o, jm, sv):
    m = zive('ry' + jm, d, h, o, .45, .15, .9, osa=2); pl = zive('pl' + jm, sv, sv, h, .45, .3, .6)
    puf(hladce([(-1.0, 0), (-.62, .40), (0, .58), (.62, .36), (.82, .05), (.62, -.34), (0, -.52), (-.62, -.34)], 10), .36, m, R=.5, hlad=8)
    puf(hladce([(-.80, .0, 'r'), (-1.45, .56, 'r'), (-1.26, .0, 'r'), (-1.45, -.56, 'r')], 8), .12, pl, R=.2); puf(hladce([(-.40, .42, 'r'), (-.42, .92, 'r'), (.12, .80), (.40, .44, 'r')], 8), .10, pl, R=.2, loc=(0, .02, 0)); puf(hladce([(.0, -.08), (-.42, -.42, 'r'), (-.05, -.46), (.16, -.20)], 8), .06, pl, R=.1, loc=(0, -.38, 0))
    for x in (-.30, .20): trubka([(x + .05 * math.cos(a), -.40 * math.cos(a) * (1 - .1 * abs(x)) + .02, .55 * math.sin(a)) for a in np.linspace(-1.35, 1.35, 16)], .055, hmota('pruh' + jm, (1, .95, .80), .3, 0, .4, lak=.8))
    koule((.17, .08, .17), hmota('bel', (1, 1, 1), .2, 0, .5, lak=1), loc=(.50, -.30, .10)); koule((.10, .06, .11), tma(), loc=(.53, -.37, .10)); koule(.035, hmota('odlesk', (1, 1, 1), .2, 0, 1.2), loc=(.49, -.44, .15))
def ryba():
    with misto((-.15, .1, .52), (0, -10, 0)): rybka((1, .30, .01), (1, .09, .01), (.45, .01, .01), 'O', (1, .55, .05))
    with misto((.30, -.35, -.55), (0, -4, 0), .86): rybka((.0, .16, .85), (.02, .50, 1), (.0, .04, .36), 'V', (.25, .85, 1))
    for x, z, s in ((1.05, .95, .13), (1.28, .60, .09)): koule(s, zivel('Vzduch'), loc=(x, 0, z))
    return dict(bok=10, vys=8)
def krystaly():
    m = zivel('Fial', True, .5); zl = zlato()
    for x, y, L, r, a, b in ((0, .05, 2.3, .44, 0, 0), (-.42, -.10, 1.6, .33, -20, 0), (.44, -.10, 1.75, .35, 19, 0), (-.72, .10, 1.05, .25, -38, 0), (.78, .10, 1.10, .25, 37, 0), (.08, -.48, 1.05, .27, 4, 22)): krystal(r, L, m, 6, .32, int(L * 10), loc=(x, y, -.95), rot=(b, a, 8))
    soustruh([(.5, -1.25), (.84, -1.22), (.98, -1.0), (.90, -.84), (0, -.8)], kamen(), 14, 20); trubka([(.98 * math.cos(a), .98 * math.sin(a), -.93) for a in [i * math.pi / 32 for i in range(64)]], .10, zl, True); klenot(.16, 'Vzduch', (0, -1.0, -.98)); return dict(bok=12, vys=12)
def ukol():
    zl = zlato(); pa = hmota('pergamen', (1, .76, .44), .7, 0, .26, hrb=.15); n = 20
    with misto(rot=(0, 10, 0)):
        v = [(x, -.05 - .10 * math.sin(math.pi * i / n), -1.0 + 2.0 * i / n) for i in range(n + 1) for x in (-.78, .78)]; o = sit(v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n)], pa); md = o.modifiers.new('t', 'SOLIDIFY'); md.thickness = .07
        for z in (1.08, -1.08):
            valec(.25, 1.66, pa, .04, loc=(0, .02, z), rot=(0, 90, 0)); valec(.12, 2.1, drevo(True), .03, loc=(0, .02, z), rot=(0, 90, 0))
            for s in (-1, 1): valec(.29, .14, zl, .05, loc=(s * .86, .02, z), rot=(0, 90, 0)); koule(.17, zl, loc=(s * 1.10, .02, z))
        ink = hmota('inkoust', (.30, .04, .10), .6, 0, .1)
        for z, a, b in ((.58, -.55, .55), (.28, -.55, .40), (-.02, -.55, .55)): trubka([(a, -.17, z), (b, -.17, z)], .055, ink)
        puf(zaobli(cip(.42, .35, 9), .03), .12, zive('pecet', (.75, .01, .03), (1, .08, .06), (.35, 0, .02), .4), R=.15, loc=(.30, -.37, -.50)); [deska(zmen([(-.10, 0), (.10, 0), (.12, -.62), (0, -.50), (-.12, -.62)], 1, 0, 0, a), .05, latka('Ohen'), .01, loc=(.30, -.34, -.62)) for a in (-16, 16)]
        with misto((.30, -.48, -.49), s=(.22, .22, .22)): puf(PLAMEN, .2, znak(), R=.3)
    return dict(bok=16, vys=8)
def mapa():
    zl = zlato(); mo = zive('more', (.0, .24, .80), (.04, .52, .95), (.0, .12, .5), .38, .5, .2); pa = hmota('pergamen', (1, .76, .44), .7, 0, .26); w = 2.5; n = 24
    def y(x): return -.13 * math.cos(x * 2 * math.pi / w * 2)
    for kx, kz, m, dy in ((1, 1, pa, 0), (.88, .84, mo, -.04)):
        v = [(-w / 2 * kx + w * kx * i / n, y(-w / 2 * kx + w * kx * i / n) + dy, z * .92 * kz) for i in range(n + 1) for z in (-1, 1)]; o = sit(v, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(n)], m, uhel=60); md = o.modifiers.new('t', 'SOLIDIFY'); md.thickness = .06
    tv = [hladce([(-.34, .02), (-.18, .26), (.12, .24), (.34, .08), (.22, -.20), (-.10, -.24)], 8), hladce([(-.30, -.12), (-.26, .18), (.06, .28), (.32, .14), (.26, -.18), (0, -.22)], 8)]
    for i, (z, x, zz) in enumerate((('Ohen', -.72, .34), ('Voda', .74, -.36), ('Zeme', -.22, -.36), ('Vzduch', .64, .42))): d, h, o = BARVY[z]; q = zive('ost' + z, d, h, o, .5, .4, .4) if z != 'Voda' else zive('ostVoda', (.0, .08, .55), (.02, .30, .95), (.0, .03, .3), .5, .4, .4); puf(tv[i % 2] * (.95, 1.15, 1.35, .9)[i], .13, q, R=.15, loc=(x, y(x) - .20, zz)); puf(tv[i % 2] * (1.38, 1.55, 1.75, 1.3)[i], .05, hmota('pisek2', (1, .78, .40), .8, 0, .30), R=.1, loc=(x, y(x) - .18, zz))
    trubka([(x, y(x) - .16, z) for x, z in hladce([(-.62, .20), (-.40, -.02), (-.24, -.12)], 5, False)], .03, hmota('bila2', (1, 1, 1), .5, 0, .6))
    for s in (-1, 1): valec(.13, 1.98, drevo(True, 2), .03, loc=(s * 1.30, 0, 0)); [koule(.17, zl, loc=(s * 1.30, 0, z)) for z in (-1.04, 1.04)]; [valec(.17, .12, zl, .03, loc=(s * 1.30, 0, z)) for z in (-.80, .80)]
    with misto((-.14, -.46, .22), s=.52): puf(hladce([(0, -1, 'r'), (.52, .05), (.50, .62), (0, .92), (-.50, .62), (-.52, .05)], 10), .34, zive('spendlik', (.95, .02, .04), (1, .10, .08), (.4, 0, .02), .5), R=.4); koule((.22, .12, .22), zlato_sv(), loc=(0, -.34, .38))
    return dict(bok=12, vys=12)
IKONY = {'Kniha': kniha, 'Fajfka': fajfka, 'Koruna': koruna, 'Najit': najit, 'Lek': lek, 'Stit': stit, 'Meteor': meteor, 'Kombo': kombo, 'Omraceni': omraceni, 'Posila': posila, 'Dojo': dojo, 'Beh': beh, 'Tanec': tanec, 'Krumpac': krumpac, 'Sipka': sipka,
         'Mavani': mavani, 'Jasot': jasot, 'Sednout': sednout, 'Petka': petka, 'Ryba': ryba, 'Krystal': krystaly, 'Ukol': ukol, 'Mapa': mapa}
