"""Ikony UI na miru: zlato a svestkove drevo jako ram okna, sklo zivlu, skutecni mazlicci ze hry.

blender -b --factory-startup -P tools/blender/ui_ikony.py -- [vse | Zlato Souboj ...]   -> art/ui-zivly/ikony/<Jmeno>.png (256 x 256)
py -3 -I tools/ui_atlas.py nove                                                          -> atlas a nahled

Osy: x doprava, z nahoru, celo ikony kouka na -y. Kamera, svetla a materialy jsou pro vsechny ikony spolecne.
Tvary ikon jsou v ui_ikony_a.py (hlavni a zivly), _b.py (ostrov a farma) a _c.py (boj, okna, emoce). Mazlicci se ctou z builds/modely (vyrobi je peti_*.py).
"""
import bpy, bmesh, sys, math, os, random
import numpy as np
from mathutils import Vector, Matrix, Euler, geometry, noise

T = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(T))
OUT = os.path.join(ROOT, 'art', 'ui-zivly', 'ikony')
SOUBOR = {'hvezda': 'hvezda_ovoce'}  # Windows nerozlisuje Hvezda.png a hvezda.png
V = 512
OBRYS = (.105, .022, .075)           # tmava svestka kolem kazde ikony (sRGB)

# ------------------------------------------------------------------ misto: vnorene posuny
STOS = [Matrix.Identity(4)]
def matice(loc=(0, 0, 0), rot=(0, 0, 0), s=1):
    s = (s, s, s) if isinstance(s, (int, float)) else s
    return Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), Vector(s))
class misto:
    """with misto((x, y, z), (rx, ry, rz) ve stupnich, meritko): vse uvnitr se posune spolu"""
    def __init__(self, loc=(0, 0, 0), rot=(0, 0, 0), s=1): self.m = matice(loc, rot, s)
    def __enter__(self): STOS.append(STOS[-1] @ self.m)
    def __exit__(self, *a): STOS.pop()
def dej(o, loc=(0, 0, 0), rot=(0, 0, 0), s=1):
    if o.name not in bpy.context.scene.collection.objects: bpy.context.scene.collection.objects.link(o)
    o.matrix_world = STOS[-1] @ matice(loc, rot, s); return o

# ------------------------------------------------------------------ materialy
MAT = {}
def _uzly(m):
    n = m.node_tree.nodes; l = m.node_tree.links
    def N(t, **k):
        x = n.new(t)
        for a, b in k.items(): setattr(x, a, b)
        return x
    return n, l, N
def _rampa(N, body):
    x = N('ShaderNodeValToRGB'); e = x.color_ramp.elements
    while len(e) < len(body): e.new(.5)
    for i, (p, c) in enumerate(body): e[i].position = p; e[i].color = (*c, 1)
    return x
def hmota(jm, barva, drs=.4, kov=0, sviti=0, lak=0, hrb=0, mer=6, sss=0, brus=0):
    """obycejny material; sviti = kolik vlastni barvy vyzaruje, hrb = hrbolky, brus = plosky ruzne svetle"""
    if jm in MAT: return MAT[jm]
    m = bpy.data.materials.new(jm); m.use_nodes = True; n, l, N = _uzly(m); b = n['Principled BSDF']; b.inputs['Base Color'].default_value = (*barva, 1); b.inputs['Roughness'].default_value = drs; b.inputs['Metallic'].default_value = kov
    b.inputs['Coat Weight'].default_value = lak; b.inputs['Coat Roughness'].default_value = .08
    if sss: b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (.2, .1, .08)
    b.inputs['Emission Color'].default_value = (*barva, 1); b.inputs['Emission Strength'].default_value = sviti
    if hrb:
        t = N('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = mer; t.inputs['Detail'].default_value = 4; q = N('ShaderNodeTexCoord'); l.new(q.outputs['Object'], t.inputs['Vector']); bp = N('ShaderNodeBump'); bp.inputs['Strength'].default_value = hrb; bp.inputs['Distance'].default_value = .1; l.new(t.outputs[0], bp.inputs['Height']); l.new(bp.outputs[0], b.inputs['Normal'])
    MAT[jm] = m; return m
def zive(jm, dole, nahore, okraj, sila=.5, drs=.12, lak=1, brus=False, osa=2):
    """sklo zivlu: barva prechazi odspodu nahoru, okraj tmavne, lak se leskne"""
    if jm in MAT: return MAT[jm]
    m = bpy.data.materials.new(jm); m.use_nodes = True; n, l, N = _uzly(m); b = n['Principled BSDF']
    q = N('ShaderNodeTexCoord'); se = N('ShaderNodeSeparateXYZ'); l.new(q.outputs['Generated'], se.inputs[0]); R = _rampa(N, [(.08, dole), (.92, nahore)]); l.new(se.outputs[osa], R.inputs[0])
    lw = N('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .5; E = N('ShaderNodeMapRange'); E.inputs[1].default_value = .35; E.inputs[2].default_value = .95; l.new(lw.outputs['Facing'], E.inputs[0])
    mx = N('ShaderNodeMix', data_type='RGBA'); l.new(E.outputs[0], mx.inputs['Factor']); l.new(R.outputs[0], mx.inputs[6]); mx.inputs[7].default_value = (*okraj, 1); v = mx.outputs[2]
    if brus:
        at = N('ShaderNodeAttribute', attribute_name='ploska'); mu = N('ShaderNodeVectorMath', operation='SCALE'); l.new(v, mu.inputs[0]); l.new(at.outputs['Fac'], mu.inputs['Scale']); v = mu.outputs[0]
    l.new(v, b.inputs['Base Color']); l.new(v, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = sila; b.inputs['Roughness'].default_value = drs; b.inputs['Coat Weight'].default_value = lak; b.inputs['Coat Roughness'].default_value = .04
    MAT[jm] = m; return m
BARVY = {  # dole, nahore, okraj (linearni)
    'Ohen': ((1, .36, .015), (.95, .045, .008), (.34, .004, .01)), 'Voda': ((.0, .16, .85), (.04, .62, 1), (.0, .04, .36)),
    'Zeme': ((.03, .36, .03), (.30, .80, .05), (.0, .13, .025)), 'Vzduch': ((.22, .60, 1), (.85, .97, 1), (.06, .28, .75)), 'Fial': ((.20, .03, .80), (.50, .15, 1), (.09, .01, .32))}
def zivel(z, brus=False, sila=.5): d, h, o = BARVY[z]; return zive(z + ('B' if brus else '') + str(sila), d, h, o, sila, brus=brus)
def zlato(): return hmota('zlato', (1, .62, .13), .22, 1, .13, hrb=.12, mer=5)
def zlato_tm(): return hmota('zlatoTm', (.80, .30, .035), .34, 1, .10)
def znak(): return hmota('znak', (1, .84, .34), .28, .3, .55, lak=.5)      # vystouply znak na minci a pecetich
def zlato_sv(): return hmota('zlatoSv', (1, .80, .28), .16, 1, .22)
def ocel(): return hmota('ocel', (.80, .80, .93), .24, 1, .12)
def krem(): return hmota('krem', (1, .84, .60), .6, 0, .12, hrb=.1)
def list_(): return zivel('Zeme', sila=.32)
def tma(): return hmota('tma', (.045, .012, .035), .5)
def kamen(): return hmota('kamen', (.36, .31, .42), .75, 0, .10, hrb=.7, mer=3)
def znak_(z): return hmota('zn' + z, {'Ohen': (1, .62, .06), 'Voda': (.50, .95, 1), 'Zeme': (.70, 1, .20), 'Vzduch': (1, 1, 1)}[z], .3, 0, .5, lak=.7)   # svetly znak na skle zivlu
def drevo(sv=False, osa=0):
    """svestkove drevo s leta podel delky"""
    jm = ('drevoSv' if sv else 'drevo') + str(osa)
    if jm in MAT: return MAT[jm]
    m = hmota(jm, (.3, .05, .1), .38, 0, .20, lak=.5); n, l, N = _uzly(m); b = n['Principled BSDF']; q = N('ShaderNodeTexCoord'); w = N('ShaderNodeTexNoise'); mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = [1.2 if i == osa else 8 for i in range(3)]; l.new(q.outputs['Object'], mp.inputs[0]); l.new(mp.outputs[0], w.inputs['Vector']); w.inputs['Detail'].default_value = 3
    c = ((.16, .014, .05), (.36, .05, .11)) if not sv else ((.27, .03, .075), (.56, .10, .17)); R = _rampa(N, [(.35, c[0]), (.65, c[1])]); l.new(w.outputs[0], R.inputs[0]); l.new(R.outputs[0], b.inputs['Base Color']); l.new(R.outputs[0], b.inputs['Emission Color'])
    bp = N('ShaderNodeBump'); bp.inputs['Strength'].default_value = .35; bp.inputs['Distance'].default_value = .06; l.new(w.outputs[0], bp.inputs['Height']); l.new(bp.outputs[0], b.inputs['Normal']); return m

# ------------------------------------------------------------------ tvary
def sit(v, f, m, hladka=True, uhel=45, **k):
    me = bpy.data.meshes.new('s'); me.from_pydata([tuple(map(float, p)) for p in v], [], f); me.materials.append(m)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    if hladka: me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(uhel))
    return dej(bpy.data.objects.new('s', me), **k)
def plosky(o, a=.62, b=1.35, seed=1):
    """kazda ploska krystalu jinak svetla"""
    r = random.Random(seed); me = o.data; at = me.attributes.new('ploska', 'FLOAT', 'FACE'); at.data.foreach_set('value', [r.uniform(a, b) for _ in me.polygons]); return o
def hladce(body, n=12, zavrit=True):
    """hladka cara body [(x, z)] nebo [(x, z, 'r')] = ostry roh; vrati pole bodu"""
    p = [(np.array(b[:2], float), len(b) > 2) for b in body]; N = len(p); ven = []
    def q(i): return p[i % N] if zavrit else p[max(0, min(N - 1, i))]
    for i in range(N if zavrit else N - 1):
        (a, _), (b, rb), (c, rc), (d, _) = q(i - 1), q(i), q(i + 1), q(i + 2)
        if rb: a = 2 * b - c if not rc else b - (c - b)
        if rc: d = 2 * c - b
        for k in range(n):
            u = k / n; ven.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    if not zavrit: ven.append(p[-1][0])
    return np.array(ven)
def prevzorkuj(ob, krok):
    ob = np.array(ob, float); z = np.vstack([ob, ob[:1]]); ven = []
    for a, b in zip(z[:-1], z[1:]):
        n = max(1, int(round(np.linalg.norm(b - a) / krok)))
        for k in range(n): ven.append(a + (b - a) * k / n)
    ven = [ven[0]] + [b for a, b in zip(ven[:-1], ven[1:]) if np.linalg.norm(b - a) > krok * .2]; return np.array(ven)
def _dalka(P, ob):
    a = ob; b = np.roll(ob, -1, 0); ab = b - a; L = np.maximum((ab * ab).sum(1), 1e-12); ven = np.full(len(P), 1e9); uvn = np.zeros(len(P), bool)
    for i in range(len(a)):
        h = np.clip(((P - a[i]) @ ab[i]) / L[i], 0, 1); ven = np.minimum(ven, np.linalg.norm(P - a[i] - h[:, None] * ab[i], axis=1))
        k = (a[i, 1] > P[:, 1]) != (b[i, 1] > P[:, 1]); x = (b[i, 0] - a[i, 0]) * (P[:, 1] - a[i, 1]) / (b[i, 1] - a[i, 1] if b[i, 1] != a[i, 1] else 1e-9) + a[i, 0]; uvn ^= k & (P[:, 0] < x)
    return np.where(uvn, ven, -ven)
VYSKY = {}
def puf(ob, h, m, R=.35, hlad=8, tvar=None, zada=1., **k):
    """nadychany tvar z obrysu (x, z): vyska h, zaobleni zacina R od kraje; tvar(x, z, d) muze vysku upravit"""
    ob = np.array(ob, float); vel = np.ptp(ob, axis=0).max(); kr = vel / 100; ob = prevzorkuj(ob, kr); g = vel / 48; lo, hi = ob.min(0), ob.max(0); r = random.Random(2); P = []
    for j in range(int((hi[1] - lo[1]) / (g * .87)) + 1):
        for i in range(int((hi[0] - lo[0]) / g) + 2): P.append((lo[0] + (i + .5 * (j % 2) + r.uniform(-.1, .1)) * g, lo[1] + (j + r.uniform(-.1, .1)) * g * .87))
    P = np.array(P); P = P[_dalka(P, ob) > g * .75]; tec = np.roll(ob, -1, 0) - np.roll(ob, 1, 0); tec /= np.maximum(np.linalg.norm(tec, axis=1, keepdims=True), 1e-9); nor = np.column_stack([-tec[:, 1], tec[:, 0]])
    if _dalka(ob[:1] + nor[:1] * kr, ob)[0] < 0: nor = -nor
    for d in (.25, .7): q = ob + nor * g * d; P = np.vstack([P, q[_dalka(q, ob) > g * d * .8]])
    n = len(ob); vs, ed, fa, *_ = geometry.delaunay_2d_cdt([Vector(p) for p in np.vstack([ob, P])], [(i, (i + 1) % n) for i in range(n)], [], 1, 1e-6)
    X = np.array([tuple(p) for p in vs]); d = np.maximum(_dalka(X, ob), 0); okr = d < 1e-5; u = np.minimum(d / R, 1); y = h * np.sqrt(np.maximum(0, 1 - (1 - u) ** 2))
    if hlad:
        E = np.array([(f[i], f[(i + 1) % 3]) for f in fa for i in range(3)]); E = np.vstack([E, E[:, ::-1]]); poc = np.bincount(E[:, 0], minlength=len(X))
        for _ in range(hlad): s = np.bincount(E[:, 0], y[E[:, 1]], minlength=len(X)) / np.maximum(poc, 1); y = np.where(okr | (d < g), y, .5 * y + .5 * s)
    if tvar: y = np.where(okr, 0, np.array([tvar(a, b, c, w) for (a, b), c, w in zip(X, d, y)]))
    N_ = len(X); v = [(a, -c, b) for (a, b), c in zip(X, y)]; zp = {}
    for i in range(N_):
        if okr[i]: zp[i] = i
        else: zp[i] = len(v); v.append((X[i, 0], y[i] * zada, X[i, 1]))
    F = [tuple(f) for f in fa]; F += [tuple(zp[i] for i in reversed(f)) for f in fa]; o = sit(v, F, m, uhel=70, **k); VYSKY[o.name] = (X, y); return o
def na(o, x, z): X, y = VYSKY[o.name]; i = ((X - (x, z)) ** 2).sum(1).argmin(); return -float(y[i])
def deska(obrysy, hl, m, bev=.05, **k):
    """vyriznuta deska tloustky hl se zaoblenou hranou; vic obrysu = diry"""
    if not isinstance(obrysy, list): obrysy = [obrysy]
    cu = bpy.data.curves.new('d', 'CURVE'); cu.dimensions = '2D'; cu.fill_mode = 'BOTH'; cu.extrude = max(.0, hl / 2 - bev); cu.bevel_depth = bev; cu.bevel_resolution = 4; cu.offset = -bev; cu.materials.append(m)
    for ob in obrysy:
        s = cu.splines.new('POLY'); s.points.add(len(ob) - 1); s.use_cyclic_u = True
        for i, p in enumerate(ob): s.points[i].co = (p[0], p[1], 0, 1)
    o = bpy.data.objects.new('d', cu); dej(o, **k); o.matrix_world = o.matrix_world @ Matrix.Rotation(math.pi / 2, 4, 'X'); return o
def trubka(body, r, m, zavrit=False, jemne=0, plochost=1, **k):
    """trubka pres body (x, y, z); r = cislo nebo polomery"""
    P = [tuple(map(float, b)) for b in body]; rr = [r] * len(P) if isinstance(r, (int, float)) else list(r)
    if jemne:
        Q = np.array([(*a, b) for a, b in zip(P, rr)]); Z = np.vstack([2 * Q[0] - Q[1], Q, 2 * Q[-1] - Q[-2]]) if not zavrit else np.vstack([Q[-1:], Q, Q[:2]]); ven = []
        for i in range(1, len(Z) - 2):
            for j in range(jemne): u = j / jemne; a, b, c, d = Z[i - 1:i + 3]; ven.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
        if not zavrit: ven.append(Q[-1])
        P = [tuple(q[:3]) for q in ven]; rr = [max(0, q[3]) for q in ven]
    cu = bpy.data.curves.new('t', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = 1; cu.bevel_resolution = 6; cu.use_fill_caps = True; cu.materials.append(m); s = cu.splines.new('POLY'); s.points.add(len(P) - 1); s.use_cyclic_u = zavrit
    for i, p in enumerate(P): s.points[i].co = (*p, 1); s.points[i].radius = rr[i]
    o = bpy.data.objects.new('t', cu); return dej(o, **k)
def lem(ob, r, m, y=0, **k): return trubka([(a, y, b) for a, b in prevzorkuj(ob, np.ptp(np.array(ob), axis=0).max() / 90)], r, m, True, **k)
def soustruh(prof, m, n=64, uhel=40, **k):
    """rotacni tvar kolem osy z z profilu [(r, z)]"""
    v = [(max(r, 1e-4) * math.cos(a), max(r, 1e-4) * math.sin(a), z) for a in [i * 2 * math.pi / n for i in range(n)] for r, z in prof]; P = len(prof)
    f = [(i * P + j, ((i + 1) % n) * P + j, ((i + 1) % n) * P + j + 1, i * P + j + 1) for i in range(n) for j in range(P - 1)]
    if prof[0][0] > 1e-3: f.append(tuple(i * P for i in range(n)))
    if prof[-1][0] > 1e-3: f.append(tuple(i * P + P - 1 for i in range(n)))
    return sit(v, f, m, uhel=uhel, **k)
def valec(r, h, m, bev=.03, **k): return soustruh([(r - bev, -h / 2), (r - bev * .3, -h / 2 + bev * .3), (r, -h / 2 + bev), (r, h / 2 - bev), (r - bev * .3, h / 2 - bev * .3), (r - bev, h / 2)], m, **k)
def kvadr(a, b, c, m, bev=.05, **k):
    me = bpy.data.meshes.new('k'); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(a, b, c), verts=bm.verts); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bev, segments=3, profile=.6, affect='EDGES'); bm.to_mesh(me); bm.free(); me.materials.append(m); me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(35)); return dej(bpy.data.objects.new('k', me), **k)
def koule(r, m, **k):
    me = bpy.data.meshes.new('o'); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1); bm.to_mesh(me); bm.free(); me.materials.append(m); me.shade_smooth()
    s = k.pop('s', 1); s = (s, s, s) if isinstance(s, (int, float)) else s; r = (r, r, r) if isinstance(r, (int, float)) else r; return dej(bpy.data.objects.new('o', me), s=[a * b for a, b in zip(r, s)], **k)
def prsten(R, r, m, **k): return trubka([(R * math.cos(a), 0, R * math.sin(a)) for a in [i * math.pi / 32 for i in range(64)]], r, m, True, **k)
def krystal(r, L, m, n=6, spic=.35, seed=1, **k):
    """brouseny sloupek podel z"""
    v = [(r * q * math.cos(a), r * q * math.sin(a), z) for z, q in ((0, .72), (L * (1 - spic), 1)) for a in [i * 2 * math.pi / n for i in range(n)]] + [(r * .1, 0, L)]
    f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)] + [tuple(range(n))]; return plosky(sit(v, f, m, False, **k), seed=seed)
def klenot(r, z='Fial', loc=(0, 0, 0), rot=(0, 0, 0), zuby=0, m=None):
    """kamen v zlatem luzku, celem k -y"""
    with misto(loc, rot):
        koule((r, r * .55, r), m or zivel(z, sila=.75), loc=(0, -r * .1, 0)); prsten(r * 1.08, r * .24, zlato())
        koule((r * .20, r * .1, r * .13), hmota('odlesk', (1, 1, 1), .2, 0, 1.2), loc=(-r * .34, -r * .56, r * .38), rot=(0, 40, 0))
        for i in range(zuby): a = i * 2 * math.pi / zuby; koule(r * .15, zlato(), loc=(r * 1.34 * math.cos(a), 0, r * 1.34 * math.sin(a)))
def kruh(r, n=64, x=0, z=0): return np.array([(x + r * math.cos(a), z + r * math.sin(a)) for a in [i * 2 * math.pi / n for i in range(n)]])
def obdelnik(w, h, r, n=8):
    return np.array([(sx * (w / 2 - r) + r * math.cos(a), sy * (h / 2 - r) + r * math.sin(a)) for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in [math.radians(a0 + 90 * k / n) for k in range(n + 1)]])
def zmen(ob, s=1, x=0, z=0, uhel=0):
    a = math.radians(uhel); ob = np.array(ob, float); return np.column_stack([ob[:, 0] * math.cos(a) - ob[:, 1] * math.sin(a), ob[:, 0] * math.sin(a) + ob[:, 1] * math.cos(a)]) * s + (x, z)
def pet(jm, vynech=(), jen=None, uprav=None, **k):
    """skutecny mazlicek ze hry, celem k -y; uprav = {zacatek jmena dilu: (rx, ry, rz[, meritko])} natoci dil v kloubu"""
    c = os.path.join(ROOT, 'builds', 'modely', jm.split('_')[0].lower(), jm + '.glb')
    if not os.path.exists(c): sys.exit(c + ' chybi, nejdriv spust tools/blender/peti_%s.py' % jm.split('_')[0].lower())
    pred = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=c); nove = [o for o in bpy.data.objects if o not in pred]; ven = []
    M_ = STOS[-1] @ matice(**k) @ Matrix.Rotation(math.pi, 4, 'Z')
    for o in nove:
        j = o.name.split('.')[0]
        if o.type != 'MESH' or j.startswith(('Lid',) + tuple(vynech)) or (jen and not j.startswith(tuple(jen))): bpy.data.objects.remove(o); continue
        w = o.matrix_world.copy()
        for zac, rot in (uprav or {}).items():
            if j.startswith(zac): w = w @ matice(rot=rot[:3], s=rot[3] if len(rot) > 3 else 1)
        o.matrix_world = M_ @ w; ven.append(o)
        for s in o.material_slots:
            b = s.material.node_tree.nodes.get('Principled BSDF')
            if b and b.inputs['Base Color'].links:
                b.inputs['Roughness'].default_value = .38; b.inputs['Coat Weight'].default_value = .3; b.inputs['Emission Strength'].default_value = .16; s.material.node_tree.links.new(b.inputs['Base Color'].links[0].from_socket, b.inputs['Emission Color'])
    return ven

# ------------------------------------------------------------------ scena a render
def scena():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'
    p = bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type = 'OPTIX'; p.get_devices()
    for d in p.devices: d.use = d.type == 'OPTIX'
    s.cycles.device = 'GPU'; s.cycles.samples = 64; s.cycles.use_denoising = True; s.cycles.max_bounces = 5; s.view_settings.view_transform = 'Standard'; s.view_settings.exposure = .05
    s.render.resolution_x = s.render.resolution_y = V; s.render.film_transparent = True; s.render.image_settings.color_mode = 'RGBA'
    c = bpy.data.objects.new('kam', bpy.data.cameras.new('kam')); c.data.lens = 95; c.data.clip_end = 500; s.collection.objects.link(c); s.camera = c
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; n = w.node_tree.nodes; l = w.node_tree.links; N = lambda t: n.new(t)
    t = N('ShaderNodeTexCoord'); se = N('ShaderNodeSeparateXYZ'); l.new(t.outputs['Generated'], se.inputs[0]); m = N('ShaderNodeMapRange'); m.inputs[1].default_value = -1; l.new(se.outputs[2], m.inputs[0])
    r = _rampa(lambda t: n.new(t), [(0, (.16, .07, .05)), (.3, (.55, .34, .22)), (.47, (.10, .05, .06)), (.6, (.75, .62, .5)), (.78, (1.0, .96, .85)), (1, (.55, .6, .8))]); l.new(m.outputs[0], r.inputs[0]); l.new(r.outputs[0], n['Background'].inputs[0]); n['Background'].inputs[1].default_value = .62
    return s
def svetla(stred, R):
    for x, y, z, sila, barva, vel in ((-1.5, -2.6, 2.6, 62, (1, .95, .86), 1.0), (2.4, 1.2, 1.4, 70, (1, .72, .55), .9), (-2.2, 1.6, 1.0, 34, (.6, .75, 1), .9), (1.2, -2.8, -1.4, 9, (1, .75, .6), 2.0)):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = sila * R * R; l.color = barva; l.size = vel * R; o = bpy.data.objects.new('l', l); o.location = stred + Vector((x, y, z)) * R; o.rotation_euler = (stred - o.location).to_track_quat('-Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o)
def uklid():
    for o in list(bpy.data.objects):
        if o.name != 'kam': bpy.data.objects.remove(o)
    for b in (bpy.data.meshes, bpy.data.curves, bpy.data.lights, bpy.data.images):
        for x in list(b):
            if not x.users: b.remove(x)
    VYSKY.clear()
def obtahni(cesta, ven):
    """tmavy obrys kolem ikony, zmenseni na 256"""
    im = bpy.data.images.load(cesta); a = np.empty(V * V * 4, np.float32); im.pixels.foreach_get(a); a = a.reshape(V, V, 4); al = a[..., 3]; d = al.copy(); R = 8.5
    for k in range(48): t = k * 2 * math.pi / 48; d = np.maximum(d, np.roll(al, (round(R * math.sin(t)), round(R * math.cos(t))), (0, 1)))
    for k in range(16): t = k * 2 * math.pi / 16; d = np.maximum(d, np.roll(al, (round(R / 2 * math.sin(t)), round(R / 2 * math.cos(t))), (0, 1)))
    c = a[..., :3]; jas = (c @ np.array((.3, .59, .11)))[..., None]; c = np.clip(jas + (c - jas) * 1.22, 0, 1); a[..., :3] = c + .22 * (c * c * (3 - 2 * c) - c)  # sytejsi barvy, trochu kontrastu
    p = np.dstack([a[..., :3] * al[..., None] + np.array(OBRYS) * (d * (1 - al))[..., None], d]); p = p.reshape(V // 2, 2, V // 2, 2, 4).mean((1, 3)); p[..., :3] /= np.maximum(p[..., 3:], 1e-4); p[p[..., 3] < 1e-3] = 0
    n = bpy.data.images.new('v', V // 2, V // 2, alpha=True); n.pixels.foreach_set(p.astype(np.float32).ravel()); n.filepath_raw = ven; n.file_format = 'PNG'; n.save(); bpy.data.images.remove(im); bpy.data.images.remove(n)
def vyfot(jm, bok=24, vys=17):
    s = bpy.context.scene; bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); P = []
    for o in s.objects:
        if o.type not in ('MESH', 'CURVE'): continue
        e = o.evaluated_get(dg); me = e.to_mesh(); q = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', q); W = np.array(o.matrix_world); P.append(q.reshape(-1, 3) @ W[:3, :3].T + W[:3, 3]); e.to_mesh_clear()
    P = np.vstack(P); st = Vector((P.min(0) + P.max(0)) / 2); R = float(np.linalg.norm(P - np.array(st), axis=1).max()); svetla(st, R)
    b, v = math.radians(bok), math.radians(vys); sm = Vector((math.sin(b) * math.cos(v), -math.cos(b) * math.cos(v), math.sin(v))); c = s.camera; c.rotation_euler = (-sm).to_track_quat('-Z', 'Y').to_euler(); c.location = st + sm * R * 8; bpy.context.view_layer.update()
    loc, _ = c.camera_fit_coords(bpy.context.evaluated_depsgraph_get(), P.ravel().tolist()); c.location = loc + sm * (loc - st).length * .06
    tmp = os.path.join(bpy.app.tempdir, 'ikona.png'); s.render.filepath = tmp; bpy.ops.render.render(write_still=True); obtahni(tmp, os.path.join(OUT, SOUBOR.get(jm, jm) + '.png'))

if __name__ == '__main__':
    sys.path.insert(0, T); sys.modules['ui_ikony'] = sys.modules['__main__']
    IKONY = {}
    for f in ('ui_ikony_a', 'ui_ikony_b', 'ui_ikony_c'):
        if os.path.exists(os.path.join(T, f + '.py')): IKONY.update(__import__(f).IKONY)
    chci = sys.argv[sys.argv.index('--') + 1:] or ['vse']; chci = list(IKONY) if 'vse' in chci else chci; os.makedirs(OUT, exist_ok=True); scena()
    for jm in chci:
        uklid(); kam = IKONY[jm]() or {}; vyfot(jm, **kam); print('IKONA', jm, flush=True)
