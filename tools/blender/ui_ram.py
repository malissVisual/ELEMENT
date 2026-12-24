"""Dily UI (zlaty ram okna, okraj karty, tlacitka, listy, dlazdice, meny). blender -b --factory-startup -P tools/blender/ui_ram.py -- ram karta ...
1 jednotka = 100 px. Rovne hrany jsou po cele delce stejne, aby se dily daly natahovat (9-slice)."""
import bpy, sys, math, random, os
from mathutils import Vector
ARG = sys.argv[sys.argv.index('--') + 1:]
sys.argv = [sys.argv[0], '--']
T = os.path.dirname(os.path.abspath(__file__)); Z = {'__file__': os.path.join(T, 'ui_zivly.py'), '__name__': 'zivly'}
exec(open(os.path.join(T, 'ui_zivly.py'), encoding='utf-8').read().split("# ----------------------------------------------------------------")[0], Z)
from types import SimpleNamespace
OUT = Z['OUT']; mat, sit, klon, koule, lampa, svet = (Z[k] for k in ('mat', 'sit', 'klon', 'koule', 'lampa', 'svet'))

def plocha(w, h):
    Z['PX'] = (int(w * 100), int(h * 100)); Z['W'], Z['H'] = w, h
    Z['reset'].__globals__.update(PX=Z['PX'], W=w, H=h)
    s = Z['reset'](.15); s.render.film_transparent = True; s.cycles.samples = 160
    # odrazy ve zlatu: tepla obloha s tmavym pasem
    n = s.world.node_tree.nodes; l = s.world.node_tree.links; t = n.new('ShaderNodeTexCoord'); se = n.new('ShaderNodeSeparateXYZ'); l.new(t.outputs['Generated'], se.inputs[0])
    m = n.new('ShaderNodeMapRange'); m.inputs[1].default_value = -1; l.new(se.outputs[1], m.inputs[0]); r = n.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    for _ in range(4): e.new(.5)
    for i, (p, c) in enumerate([(0, (.16, .07, .05)), (.3, (.55, .34, .22)), (.47, (.10, .05, .06)), (.6, (.75, .62, .5)), (.78, (1.0, .96, .85)), (1, (.55, .6, .8))]): e[i].position = p; e[i].color = (*c, 1)
    l.new(m.outputs[0], r.inputs[0]); l.new(r.outputs[0], n['Background'].inputs[0]); n['Background'].inputs[1].default_value = .85
    lampa(-5, 6, 9, 650, (1, .95, .85), 2); lampa(6, -5, 6, 130, (1, .7, .5), 4); return s

def zlato(jm='zl', barva=(1, .60, .13), drs=.24):
    m = mat(jm, barva, drs, kov=1); n, l, N = Z['uzly'](m); t = N('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = 9; t.inputs['Detail'].default_value = 5
    b = N('ShaderNodeBump'); b.inputs['Strength'].default_value = .05; l.new(t.outputs[0], b.inputs['Height']); l.new(b.outputs[0], n['Principled BSDF'].inputs['Normal']); return m

def lem(w, h, rad, prof, m, z=0, n=18):
    """profil [(posun ven, vyska)] obtazeny kolem obleho obdelniku"""
    cesta = []
    for i, (sx, sy, a0) in enumerate(((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270))):
        for k in range(n + 1): a = math.radians(a0 + 90 * k / n); cesta.append((Vector((sx * (w / 2 - rad), sy * (h / 2 - rad))), Vector((math.cos(a), math.sin(a)))))
    v, f = [], []; P = len(prof); C = len(cesta)
    for c, d in cesta:
        for o, vy in prof: q = c + d * (rad + o); v.append((q.x, q.y, z + vy))
    for i in range(C):
        for j in range(P - 1): a = i * P + j; b = ((i + 1) % C) * P + j; f.append((a, b, b + 1, a + 1))
    return sit('lem', v, f, m, True)

def obl(o0, o1, v, k=10, z0=0): return [(o0 + (o1 - o0) * i / k, z0 + v * math.sin(math.pi * i / k) ** .7) for i in range(k + 1)]

def usek(w, h, rad, m, z=0, n=12):
    v = [(0, 0, z)]
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(n + 1): a = math.radians(a0 + 90 * k / n); v.append((sx * (w / 2 - rad) + rad * math.cos(a), sy * (h / 2 - rad) + rad * math.sin(a), z))
    return sit('usek', v, [(0, i, i % (len(v) - 1) + 1) for i in range(1, len(v))], m)

def krystal(m, x, y, z, uhel, L, s, naklon=.35):
    v = []; 
    for zz, q in ((0, .7), (.62, 1), ): v += [(s * q * math.cos(a), s * q * math.sin(a), L * zz) for a in [k * math.pi / 3 for k in range(6)]]
    v += [(s * .12, 0, L)]; f = [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)] + [(6 + i, 6 + (i + 1) % 6, 12) for i in range(6)]
    o = sit('kr', v, f, m, False); d = Vector((math.cos(uhel), math.sin(uhel), naklon)); o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); o.location = (x, y, z); return o

def plamen(m, x, y, z, uhel, L, s):
    v, f = [], []
    for i in range(17):
        u = i / 16; q = s * (math.sin(math.pi * min(1, u * .82 + .18)) ** 1.3) * (1 - u * .25) + .004; cx = .28 * s * math.sin(u * 4.6) * u * 2
        for k in range(10): a = k * math.pi / 5; v.append((cx + q * math.cos(a), q * .7 * math.sin(a), u * L))
    for i in range(16):
        for k in range(10): f.append((i * 10 + k, i * 10 + (k + 1) % 10, (i + 1) * 10 + (k + 1) % 10, (i + 1) * 10 + k))
    o = sit('pl', v, f, m); d = Vector((math.cos(uhel), math.sin(uhel), .22)); o.rotation_euler = d.to_track_quat('Z', 'X').to_euler(); o.location = (x, y, z)

def medailon(x, y, r, tmava, svetla, zl):
    p = [(r + a, b) for a, b in obl(-.02, .16, .17)]
    v, f = [], []; n = 72
    for i in range(n):
        a = i * 2 * math.pi / n; v += [(x + q * math.cos(a), y + q * math.sin(a), .55 + zz) for q, zz in p]
    P = len(p)
    for i in range(n):
        for j in range(P - 1): a = i * P + j; b = ((i + 1) % n) * P + j; f.append((a, b, b + 1, a + 1))
    sit('kruh', v, f, zl)
    ku = koule('ku', zl, 3)
    for i in range(20): a = i * math.pi / 10; klon(ku, (x + (r + .165) * math.cos(a), y + (r + .165) * math.sin(a), .56), s=.042)
    g = mat('sklo', tmava, .06, 0, svetla, .42); n_, l, N = Z['uzly'](g); lw = N('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .42; R = Z['rampa'](N, [(0, tuple((a + b) / 2 for a, b in zip(svetla, tmava))), (.4, tmava), (1, tuple(c * .25 for c in tmava))]); l.new(lw.outputs['Facing'], R.inputs[0]); l.new(R.outputs[0], n_['Principled BSDF'].inputs['Emission Color']); l.new(R.outputs[0], n_['Principled BSDF'].inputs['Base Color']); n_['Principled BSDF'].inputs['Coat Weight'].default_value = 1
    k = koule('dom', g, 5); klon(k, (x, y, .52), s=(r + .01, r + .01, .30))

def spiraly(sx, sy, w, h, m):
    """zlate uponky podel hran u rohu"""
    for osa in (0, 1):
        cu = bpy.data.curves.new('sp', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = .05; cu.bevel_resolution = 4
        for st, L0 in ((1, 1.95), (-1, 1.45)):
            q = []
            for j in range(26): u = j / 25; q.append((.5 + u * (L0 - .5), st * (.05 + .11 * math.sin(u * math.pi))))
            for j in range(1, 40): a = j / 39 * 7.2; rr = .15 * (1 - .115 * a); q.append((q[25][0] + rr * math.sin(a), q[25][1] - st * (.15 - rr * math.cos(a)) * 1.0))
            sp = cu.splines.new('POLY'); sp.points.add(len(q) - 1)
            for j, (a, b) in enumerate(q):
                X, Y = (w / 2 - a, h / 2 + b) if osa == 0 else (w / 2 + b, h / 2 - a); sp.points[j].co = (sx * X, sy * Y, .30, 1); sp.points[j].radius = max(.35, 1.25 - j / 62)
        o = bpy.data.objects.new('sp', cu); cu.materials.append(m); bpy.context.scene.collection.objects.link(o)

def hotovo(s, jm): s.render.filepath = os.path.join(OUT, jm + '.png'); bpy.ops.render.render(write_still=True)

PROFIL = obl(.10, .20, .13) + obl(-.16, .10, .27)[::-1][0:0] + [(.20, 0)]
def ram_zlaty(w, h, rad, zl, tm, q=1.):
    lem(w, h, rad, [(a * q, b * q) for a, b in [(.27, -.05), (.27, .10), (.235, .16), (.19, .165), (.165, .10)]], zl)                       # vnejsi hrana
    lem(w, h, rad, [(a * q, b * q) for a, b in [(.17, .09), (.03, .07), (.02, .09)]], tm)                                                     # zlabek v barve vina
    lem(w, h, rad, [(a * q, b * q) for a, b in obl(-.17, .04, .24, 14)], zl)                                                                   # hlavni oblouk
    lem(w, h, rad, [(a * q, b * q) for a, b in obl(-.235, -.16, .10)], zl)                                                                     # vnitrni prouzek

r = random.Random(4)
if 'ram' in ARG:                     # 1024 x 1024, roh 330 px
    s = plocha(10.24, 10.24); zl = zlato(); tm = mat('vino', (.20, .025, .06), .35, kov=.4); w = h = 7.7; ram_zlaty(w, h, .62, zl, tm)
    X = Y = 3.72; R = .56
    for sx in (-1, 1):
        for sy in (-1, 1): spiraly(sx, sy, w - .08, h - .08, zl)
    po = [mat('ohA', (1, .16, .02), .35, 0, (1, .13, .01), 1.0), mat('ohB', (1, .42, .03), .35, 0, (1, .36, .02), 1.2), mat('ohC', (1, .75, .15), .35, 0, (1, .7, .1), 1.2)]
    for i in range(15): a = math.radians(135 + (i - 7) * 14 + r.uniform(-5, 5)); L = r.uniform(.75, 1.05) * (1.12 - abs(i - 7) * .05); plamen(po[i % 2], -X + .42 * math.cos(a), Y + .42 * math.sin(a), .12 + .05 * (i % 3), a, L, .19)
    for i in range(9): a = math.radians(135 + (i - 4) * 22); plamen(po[2], -X + .45 * math.cos(a), Y + .45 * math.sin(a), .32, a, r.uniform(.42, .55), .11)
    kv = [mat('vA', (.02, .35, 1), .06, 0, (.0, .22, .9), .55), mat('vB', (.15, .75, 1), .05, 0, (.05, .5, 1), .6)]
    for i in range(17): a = math.radians(45 + (i - 8) * 13 + r.uniform(-4, 4)); krystal(kv[i % 2], X + .4 * math.cos(a), Y + .4 * math.sin(a), .1 + .06 * (i % 3), a, r.uniform(.55, .98) * (1.1 - abs(i - 8) * .035), r.uniform(.10, .17))
    ex = open(os.path.join(T, 'ui_zivly.py'), encoding='utf-8').read(); a0 = ex.index("    def list_("); a1 = ex.index("    li = ["); import textwrap; exec(textwrap.dedent(ex[a0:a1]), Z); L_ = Z['list_']
    li = [L_('l1', (.10, .50, .05)), L_('l2', (.25, .68, .07), .3), L_('l3', (.03, .30, .07), .42), L_('l4', (.5, .8, .12), .28)]
    for v in range(3):
        for i in range(13): a = math.radians(225 + (i - 6) * 19 + v * 8 + r.uniform(-6, 6)); klon(li[(i + v) % 4], (-X + .42 * math.cos(a), -Y + .42 * math.sin(a), .02 + v * .07), (.12 + v * .08, r.uniform(-.2, .2), a - math.pi / 2), (.95 - v * .2) * r.uniform(.85, 1.1) * .95)
    mm = mat('mrak', (.95, .97, 1), .9, .4, (.6, .78, 1), .38); mb = bpy.data.metaballs.new('mb'); mb.resolution = mb.render_resolution = .035; mb.threshold = .3; mb.materials.append(mm)
    for i in range(16):
        a = math.radians(-45 + (i - 7.5) * 15); e = mb.elements.new(); d = .62 + .12 * (i % 2); e.co = (X + d * math.cos(a), -Y + d * math.sin(a), .22); e.radius = r.uniform(.30, .42) * (1.1 - abs(i - 7.5) * .035)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new('mb', mb))
    for x, y, t, sv in ((-X, Y, (.55, .03, .01), (1, .30, .03)), (X, Y, (.01, .10, .55), (.10, .60, 1)), (-X, -Y, (.02, .20, .03), (.35, .85, .10)), (X, -Y, (.14, .30, .72), (.70, .93, 1))): medailon(x, y, R, t, sv, zl)
    hotovo(s, 'ram')
if 'karta' in ARG:                   # 512 x 512, roh 90 px
    s = plocha(5.12, 5.12); zl = zlato(drs=.28); tm = mat('t', (.14, .04, .05), .4, kov=.4); ram_zlaty(4.62, 4.62, .42, zl, tm, .62)
    ku = koule('ku', zl, 3)
    for sx in (-1, 1):
        for sy in (-1, 1): klon(ku, (sx * 2.19, sy * 2.19, .2), s=(.13, .13, .11))
    hotovo(s, 'karta')
if 'tlacitko' in ARG:                # 512 x 192, jen okraj; sklo a barvu prida ui_dily.py
    s = plocha(5.12, 1.92); zl = zlato(); lem(4.8, 1.6, .55, [(a, b) for a, b in obl(-.10, .13, .2, 14)], zl); hotovo(s, 'tlacitko')
if 'dlazdice' in ARG:                # 256 x 256
    s = plocha(2.56, 2.56); zl = zlato(); lem(2.24, 2.24, .55, obl(-.09, .12, .19, 14), zl); hotovo(s, 'dlazdice')
if 'lista' in ARG:                   # 768 x 320: dolni lista s vinovou deskou
    s = plocha(7.68, 3.2); zl = zlato(); tm = mat('deska', (.075, .022, .085), .38, kov=.15); usek(7.0, 2.5, .72, tm); ram_zlaty(7.0, 2.5, .72, zl, mat('v', (.20, .025, .06), .35, kov=.4), .8)
    ku = koule('ku', zl, 3)
    for sx in (-1, 1): medailon(sx * 3.33, 0, .16, (.10, .04, .45), (.75, .45, 1), zl)
    hotovo(s, 'lista')
if 'mena' in ARG:                    # 384 x 128
    s = plocha(3.84, 1.28); zl = zlato(); usek(3.5, .94, .46, mat('deska', (.075, .022, .085), .38, kov=.15)); lem(3.5, .94, .46, obl(-.075, .10, .16, 14), zl); hotovo(s, 'mena')
