"""Pozadi oken a karet podle zivlu. blender -b --factory-startup -P tools/blender/ui_zivly.py -- Ohen Voda ... [karta]
Platno lezi v rovine XY, kamera kouka shora, dole = -Y. Stred je klidny kvuli obsahu okna, detail je u kraju."""
import bpy, sys, math, random, os
from mathutils import Vector, noise
ARG = sys.argv[sys.argv.index('--') + 1:]
KARTA = 'karta' in ARG
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'builds', 'ui', 'zivly')
W, H = (7.0, 8.0) if KARTA else (16.0, 9.0)
PX = (448, 512) if KARTA else (1280, 720)

def reset(expo=0.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    p = bpy.context.preferences.addons['cycles'].preferences
    p.compute_device_type = 'OPTIX'; p.get_devices()
    for d in p.devices: d.use = d.type == 'OPTIX'
    s.cycles.device = 'GPU'; s.cycles.samples = 96; s.cycles.use_denoising = True
    s.view_settings.view_transform = 'Standard'; s.view_settings.exposure = expo
    s.render.resolution_x, s.render.resolution_y = PX
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = max(W, H); c.clip_end = 100
    o = bpy.data.objects.new('c', c); o.location = (0, 0, 30); s.collection.objects.link(o); s.camera = o
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True
    return s

def svet(barva, sila):
    b = bpy.context.scene.world.node_tree.nodes['Background']; b.inputs[0].default_value = (*barva, 1); b.inputs[1].default_value = sila

def lampa(x, y, z, sila, barva, vel=3):
    l = bpy.data.lights.new('l', 'AREA'); l.energy = sila; l.color = barva; l.size = vel
    o = bpy.data.objects.new('l', l); o.location = (x, y, z); bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = (-Vector((x * .8, y * .8, z))).to_track_quat('-Z', 'Y').to_euler()

def mat(jm, barva, drs=.5, sss=0, sviti=None, sila=0, kov=0):
    m = bpy.data.materials.new(jm); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*barva, 1); b.inputs['Roughness'].default_value = drs; b.inputs['Metallic'].default_value = kov
    if sss: b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (.4, .4, .3)
    if sviti: b.inputs['Emission Color'].default_value = (*sviti, 1); b.inputs['Emission Strength'].default_value = sila
    return m

def sit(jm, v, f, m, hladka=True):
    me = bpy.data.meshes.new(jm); me.from_pydata(v, [], f); me.materials.append(m)
    if hladka: me.shade_smooth()
    o = bpy.data.objects.new(jm, me); bpy.context.scene.collection.objects.link(o); return o

def klon(o, loc, rot=(0, 0, 0), s=1):
    k = bpy.data.objects.new(o.name, o.data); k.location = loc; k.rotation_euler = rot
    k.scale = (s, s, s) if isinstance(s, (int, float)) else s; bpy.context.scene.collection.objects.link(k); return k

def koule(jm, m, sub=4, boule=0., fr=1., seed=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1, location=(0, 0, -200)); o = bpy.context.object; o.name = jm
    if boule:
        for v in o.data.vertices: v.co *= 1 + boule * noise.fractal(v.co * fr + Vector((seed * 7, 0, 0)), 1, 2, 4)
    o.data.shade_smooth(); o.data.materials.append(m); return o

def kraj(r, dole=.5):
    """nahodny bod u kraje platna; dole = podil dolniho okraje"""
    if r.random() < dole: return r.uniform(-W / 2, W / 2), -H / 2 + abs(r.gauss(0, .11 * H))
    if r.random() < .75: return r.choice((-1, 1)) * (W / 2 - abs(r.gauss(0, .06 * W))), r.uniform(-H / 2, H / 2)
    return r.uniform(-W / 2, W / 2), H / 2 - abs(r.gauss(0, .05 * H))

def uzly(m):
    n = m.node_tree.nodes; l = m.node_tree.links
    def N(t, **k):
        x = n.new(t)
        for a, b in k.items(): setattr(x, a, b)
        return x
    return n, l, N

def rampa(N, body):
    x = N('ShaderNodeValToRGB'); e = x.color_ramp.elements
    while len(e) < len(body): e.new(.5)
    for i, (p, c) in enumerate(body): e[i].position = p; e[i].color = (*c, 1)
    return x

# ---------------------------------------------------------------- OHEN: popraskana lava, zhavi, plaminky
def ohen():
    r = random.Random(5); svet((.25, .08, .06), .35)
    nx = 640 if not KARTA else 380; ny = int(nx * H / W); body = []
    r2 = random.Random(3); mista = [Vector((r2.uniform(-W, W) * .62, r2.uniform(-H, H) * .62)) for _ in range(150 if not KARTA else 52)]
    from mathutils import kdtree
    kd = kdtree.KDTree(len(mista))
    for i, p in enumerate(mista): kd.insert((p.x, p.y, 0), i)
    kd.balance(); att = []
    for j in range(ny + 1):
        for i in range(nx + 1):
            x = (i / nx - .5) * W * 1.04; y = (j / ny - .5) * H * 1.04
            q = Vector((x, y, 0)); q += .32 * Vector((noise.noise(q * .9), noise.noise(q * .9 + Vector((9, 3, 1))), 0)) + .07 * Vector((noise.noise(q * 5), noise.noise(q * 5 + Vector((9, 3, 1))), 0))
            a, b = kd.find_n(q, 2); d = (b[2] - a[2])
            u = min(1, d / .20); des = u * u * (3 - 2 * u)
            vy = r2.random() if False else (hash(a[1] * 7919) % 100) / 100
            z = des * (.5 + .35 * vy) + .10 * noise.fractal(q * 2.2, 1, 2, 5) * des + .03 * noise.noise(q * 14) * des
            body.append((x, y, z)); att.append(d)
    f = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    m = mat('lava', (.05, .03, .035), .62); o = sit('lava', body, f, m)
    at = o.data.attributes.new('trhlina', 'FLOAT', 'POINT'); at.data.foreach_set('value', att)
    n, l, N = uzly(m); b = n['Principled BSDF']; A = N('ShaderNodeAttribute', attribute_name='trhlina'); g = N('ShaderNodeNewGeometry'); se = N('ShaderNodeSeparateXYZ'); l.new(g.outputs['Position'], se.inputs[0])
    R = rampa(N, [(0, (1, .50, .06)), (.035, (1, .20, .012)), (.10, (.55, .035, .004)), (.24, (.06, .003, .001)), (.42, (0, 0, 0))]); l.new(A.outputs['Fac'], R.inputs[0]); l.new(R.outputs[0], b.inputs['Emission Color'])
    mr = N('ShaderNodeMapRange'); mr.inputs[1].default_value = -H / 2; mr.inputs[2].default_value = H * .32; mr.inputs[3].default_value = 2.6 if not KARTA else 3; mr.inputs[4].default_value = .5 if not KARTA else 1.3; l.new(se.outputs[1], mr.inputs[0]); l.new(mr.outputs[0], b.inputs['Emission Strength'])
    K = N('ShaderNodeTexNoise'); K.inputs['Scale'].default_value = 3; K.inputs['Detail'].default_value = 8; C = rampa(N, [(.3, (.035, .018, .028)), (.7, (.16, .075, .07))]); l.new(K.outputs[0], C.inputs[0]); l.new(C.outputs[0], b.inputs['Base Color'])
    z = mat('zhavi', (1, .4, .1), .5, 0, (1, .42, .08), 4); k = koule('zhavi', z, 1)
    for _ in range(150 if not KARTA else 60):
        x, y = r.uniform(-W / 2, W / 2), -H / 2 + H * r.random() ** 1.6; klon(k, (x, y, r.uniform(1.5, 4)), s=r.uniform(.012, .042))
    lampa(-5, 5, 9, 1100, (1, .72, .62), 3); lampa(0, -6, 5, 900, (1, .35, .1), 9)

# ---------------------------------------------------------------- VODA: dno s koralem, bubliny, paprsky
def voda():
    r = random.Random(8); svet((.1, .4, .75), .55)
    m = mat('hloubka', (.02, .2, .5), .9); n, l, N = uzly(m); b = n['Principled BSDF']; g = N('ShaderNodeNewGeometry'); se = N('ShaderNodeSeparateXYZ'); l.new(g.outputs['Position'], se.inputs[0])
    mr = N('ShaderNodeMapRange'); mr.inputs[1].default_value = -H / 2; mr.inputs[2].default_value = H / 2; l.new(se.outputs[1], mr.inputs[0])
    R = rampa(N, [(0, (.004, .035, .16)), (.5, (.01, .12, .40)), (1, (.05, .50, .85))]); l.new(mr.outputs[0], R.inputs[0])
    # kaustika: dve vrstvy hran bunek
    wn = N('ShaderNodeTexNoise'); wn.inputs['Scale'].default_value = .9; ad = N('ShaderNodeVectorMath', operation='MULTIPLY_ADD'); ad.inputs[1].default_value = (1.3, 1.3, 0); l.new(wn.outputs['Color'], ad.inputs[0]); l.new(g.outputs['Position'], ad.inputs[2]); l.new(g.outputs['Position'], wn.inputs['Vector'])
    v = N('ShaderNodeTexVoronoi', feature='SMOOTH_F1'); v.inputs['Scale'].default_value = .95; v.inputs['Smoothness'].default_value = .25; l.new(ad.outputs[0], v.inputs['Vector'])
    pw = N('ShaderNodeMath', operation='POWER'); pw.inputs[1].default_value = 4.5; l.new(v.outputs['Distance'], pw.inputs[0])
    mu = N('ShaderNodeMath', operation='MULTIPLY'); l.new(pw.outputs[0], mu.inputs[0]); mr2 = N('ShaderNodeMapRange'); mr2.inputs[1].default_value = -H * .25; mr2.inputs[2].default_value = H / 2; mr2.inputs[3].default_value = .04; mr2.inputs[4].default_value = 1.5; l.new(se.outputs[1], mr2.inputs[0]); l.new(mr2.outputs[0], mu.inputs[1])
    mx = N('ShaderNodeMix', data_type='RGBA', blend_type='ADD'); l.new(mu.outputs[0], mx.inputs['Factor']); l.new(R.outputs[0], mx.inputs[6]); mx.inputs[7].default_value = (.25, .85, 1, 1)
    l.new(mx.outputs[2], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.0; b.inputs['Base Color'].default_value = (0, .02, .06, 1)
    sit('hl', [(-W, -H, -3), (W, -H, -3), (W, H, -3), (-W, H, -3)], [(0, 1, 2, 3)], m)
    kam = [koule(f'kam{i}', mat(f'k{i}', c, .8), 5, .45, 1.1, i) for i, c in enumerate([(.05, .16, .30), (.07, .22, .34), (.04, .12, .27)])]
    for i in range(34 if not KARTA else 15):
        t = r.uniform(-1, 1); x = t * W / 2; y = -H / 2 - .5 + .5 * abs(t) ** 3 * 2.4 + r.uniform(-.3, .3); klon(r.choice(kam), (x, y, r.uniform(-1.4, -.2)), (r.random() * 6, r.random() * 6, r.random() * 6), (r.uniform(.6, 1.3), r.uniform(.5, .95), .7))
    # vetvicky koralu
    def koral(x, y, barva, vel, smer):
        cu = bpy.data.curves.new('ko', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = .055 * vel; cu.bevel_resolution = 3
        def vetev(p, a, d, t):
            sp = cu.splines.new('POLY'); sp.points.add(5); q = p
            for i in range(6):
                sp.points[i].co = (*q, 1); sp.points[i].radius = t * (1 - i * .09); a += r.uniform(-.16, .16); q = q + Vector((math.sin(a), math.cos(a), r.uniform(-.15, .2))) * d / 5
            if t > .42:
                for s in ((-.5, .5) if r.random() < .75 else (-.6, 0, .6)): vetev(q, a + s * r.uniform(.7, 1.2), d * .74, t * .72)
        vetev(Vector((x, y, .2)), smer, .75 * vel, 1.5); o = bpy.data.objects.new('ko', cu); cu.materials.append(mat('kor', barva, .55, .2)); bpy.context.scene.collection.objects.link(o)
    ba = [(1, .16, .24), (1, .42, .10), (.75, .16, .85), (1, .28, .5), (.1, .8, .75)]
    for i in range(17 if not KARTA else 7):
        t = r.choice((-1, 1)) * r.uniform(.42, 1) ** .7; koral(t * W / 2, -H / 2 - .1 + abs(t) ** 4 * .7, ba[i % 5], r.uniform(.6, 1.25), -t * .25)
    # chaluhy
    ch = mat('chal', (.05, .42, .22), .45, .2)
    for i in range(34 if not KARTA else 13):
        t = r.choice((-1, 1)) * (1 - abs(r.gauss(0, .16))); L = r.uniform(1.4, 4.3) * (.75 if KARTA else 1); fz = r.uniform(0, 6); v = []; fa = []
        for j in range(21):
            u = j / 20; cx = t * W / 2 + .26 * math.sin(fz + u * 6) * u; w = .13 * math.sin(math.pi * min(1, u * .93 + .07)) ** .6; v += [(cx - w, -H / 2 - .3 + u * L, .3 + .1 * math.sin(u * 9 + fz)), (cx + w, -H / 2 - .3 + u * L, .42 + .1 * math.cos(u * 9 + fz))]
            if j: a = 2 * j; fa.append((a - 2, a - 1, a + 1, a))
        sit('ch', v, fa, ch)
    bm = mat('bub', (.75, .95, 1), .03); q = bm.node_tree.nodes['Principled BSDF']; q.inputs['Transmission Weight'].default_value = 1; q.inputs['IOR'].default_value = 1.15; bu = koule('bub', bm, 4)
    for _ in range(85 if not KARTA else 26):
        x, y = kraj(r, .25); klon(bu, (x * r.uniform(.8, 1), y, r.uniform(1, 3)), s=.03 + .17 * r.random() ** 3)
    # paprsky
    pm = bpy.data.materials.new('pap'); pm.use_nodes = True; n, l, N = uzly(pm); n.clear(); ou = N('ShaderNodeOutputMaterial'); em = N('ShaderNodeEmission'); em.inputs[0].default_value = (.45, .9, 1, 1); tr = N('ShaderNodeBsdfTransparent'); mi = N('ShaderNodeAddShader'); at = N('ShaderNodeAttribute', attribute_name='a'); ml = N('ShaderNodeMath', operation='MULTIPLY'); ml.inputs[1].default_value = .17; l.new(at.outputs['Fac'], ml.inputs[0]); l.new(ml.outputs[0], em.inputs[1]); l.new(em.outputs[0], mi.inputs[0]); l.new(tr.outputs[0], mi.inputs[1]); l.new(mi.outputs[0], ou.inputs[0])
    for i in range(9 if not KARTA else 5):
        x = r.uniform(-.55, .45) * W; w = r.uniform(.25, .9); sk = 2.2; o = sit('p', [(x - .1, H / 2 + .3, -1), (x + w * .25, H / 2 + .3, -1), (x + w * .5, H / 2 + .3, -1), (x + sk - .3, -H * .32, -1), (x + sk + w * .5, -H * .32, -1), (x + sk + w + .3, -H * .32, -1)], [(3, 4, 1, 0), (4, 5, 2, 1)], pm, False); a = o.data.attributes.new('a', 'FLOAT', 'POINT'); a.data.foreach_set('value', [0, 1, 0, 0, 0, 0])
    lampa(-3, 7, 8, 900, (.7, .95, 1), 5); lampa(6, -4, 6, 260, (.3, .7, 1), 5)

# ---------------------------------------------------------------- ZEME: mech, listi, houby, kvitky
def zeme():
    r = random.Random(12); svet((.45, .6, .35), .5)
    zm = mat('puda', (.03, .11, .045), .95); n, l, N = uzly(zm); b = n['Principled BSDF']; t = N('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = 1.1; t.inputs['Detail'].default_value = 9; C = rampa(N, [(.3, (.012, .05, .03)), (.55, (.03, .13, .045)), (.75, (.07, .22, .06))]); l.new(t.outputs[0], C.inputs[0]); l.new(C.outputs[0], b.inputs['Base Color']); bp = N('ShaderNodeBump'); bp.inputs['Strength'].default_value = .7; l.new(t.outputs[0], bp.inputs['Height']); l.new(bp.outputs[0], b.inputs['Normal'])
    sit('puda', [(-W, -H, -.6), (W, -H, -.6), (W, H, -.6), (-W, H, -.6)], [(0, 1, 2, 3)], zm)
    # list: prohnuty, s zilkou
    def list_(jm, barva, sir=.36, zub=0):
        v, f = [], []; L = 12; S = 6
        for i in range(L + 1):
            u = i / L; w = sir * math.sin(math.pi * u ** .8) ** .85 * (1 + zub * (i % 2)) + .004
            for j in range(S + 1):
                s = j / S * 2 - 1; v.append((s * w, u, .16 * abs(s) * w / sir + .18 * math.sin(u * 2.7) - .035 * (abs(s) < .1)))
        for i in range(L):
            for j in range(S): a = i * (S + 1) + j; f.append((a, a + 1, a + S + 2, a + S + 1))
        m = mat(jm, barva, .38, .25); o = sit(jm, v, f, m); o.location.z = -200; return o
    li = [list_('l1', (.09, .42, .05)), list_('l2', (.20, .60, .07), .3), list_('l3', (.03, .25, .06), .42), list_('l4', (.42, .72, .12), .26), list_('l5', (.05, .34, .10), .34, .12)]
    def trs(x, y, z, poc, vel, dr=None):
        o0 = r.random() * 6
        for i in range(poc): klon(dr or r.choice(li), (x, y, z + i * .012), (r.uniform(.15, .75), r.uniform(-.25, .25), o0 + i * 6.283 / poc + r.uniform(-.2, .2)), vel * r.uniform(.75, 1.2))
    for _ in range(330 if not KARTA else 120):
        x, y = kraj(r, .42); d = min(W / 2 - abs(x), H / 2 - abs(y)); trs(x, y, .55 - .5 * d + r.uniform(-.2, .3), r.randint(3, 6), r.uniform(.45, 1.0) * (1 if d < .8 else .7))
    # drobny mech ve stredu
    me = [koule(f'm{i}', mat(f'mech{i}', c, .95, .1), 3, .5, 2.4, i) for i, c in enumerate([(.05, .22, .035), (.09, .30, .05), (.03, .15, .04)])]
    for _ in range(1500 if not KARTA else 500): klon(r.choice(me), (r.uniform(-W / 2, W / 2), r.uniform(-H / 2, H / 2), -.62 + r.uniform(-.05, .05)), (r.random() * 6,) * 3, r.uniform(.05, .24))
    # kapradi
    ka = mat('kap', (.10, .46, .07), .45, .2)
    for i in range(18 if not KARTA else 6):
        x, y = kraj(r, .35); a = math.atan2(-x / W, y / H) + math.pi + r.uniform(-.7, .7); q = Vector((x * 1.03, y * 1.03, .75)); L = r.uniform(1.3, 2.4); dr = Vector((-math.sin(a), math.cos(a), 0)) if False else Vector((-x / W, -y / H, 0)).normalized()
        kr = r.uniform(-.8, .8)
        for j in range(22):
            u = j / 22; dr.rotate(__import__('mathutils').Euler((0, 0, kr / 22))); q = q + dr * L / 22; an = math.atan2(-dr.x, dr.y); vel = .5 * math.sin(math.pi * (.12 + u * .86))
            for s in (-1, 1): klon(li[4], (q.x, q.y, .8 - u * .5), (.15, 0, an - s * 1.15), (vel * .5, vel, vel))
    # houby a kvitky
    kl = koule('klob', mat('klob', (.85, .06, .05), .25, .2), 4); no = koule('noha', mat('noha', (.95, .85, .68), .6, .2), 3); te = koule('tecka', mat('tecka', (1, .97, .9), .6), 2)
    for i in range(9 if not KARTA else 4):
        x = r.choice((-1, 1)) * r.uniform(.25, .47) * W; y = -H / 2 + r.uniform(.35, 1.1); s = r.uniform(.18, .34)
        klon(no, (x, y - s * .7, .75), s=(s * .38, s * .95, s * .4)); klon(kl, (x, y, .95), s=(s, s * .72, s * .9))
        for k in range(6): a = k * 1.05 + r.random(); q = r.uniform(.2, .75); klon(te, (x + s * q * math.cos(a), y + s * .72 * q * math.sin(a), .95 + s * .9 * math.sqrt(1 - q * q)), s=(s * .13, s * .13, s * .05))
    pl = [list_('p1', (1, .93, .95), .42), list_('p2', (1, .72, .12), .42)]; st = koule('st', mat('st', (1, .62, .05), .6), 2)
    for i in range(26 if not KARTA else 9):
        x, y = kraj(r, .5); s = r.uniform(.12, .22); z = 1.15; d = pl[i % 3 == 0]
        for k in range(6): klon(d, (x, y, z), (.25, 0, k * 1.047), s)
        klon(st, (x, y, z + .04), s=s * .3)
    sv = koule('sv', mat('sv', (.9, 1, .4), .5, 0, (.8, 1, .3), 11), 1)
    for _ in range(46 if not KARTA else 18): klon(sv, (r.uniform(-W / 2, W / 2), r.uniform(-H / 2, H / 2), 2.4), s=r.uniform(.014, .036))
    lampa(-6, 6, 8, 1050, (1, .95, .72), 2.5); lampa(6, -5, 7, 260, (.6, 1, .6), 6)

# ---------------------------------------------------------------- VZDUCH: nadychane mraky, vitr, peri
def vzduch():
    r = random.Random(21); svet((.45, .68, 1), .75)
    m = mat('nebe', (0, 0, 0), 1); n, l, N = uzly(m); b = n['Principled BSDF']; g = N('ShaderNodeNewGeometry'); se = N('ShaderNodeSeparateXYZ'); l.new(g.outputs['Position'], se.inputs[0]); mr = N('ShaderNodeMapRange'); mr.inputs[1].default_value = -H / 2; mr.inputs[2].default_value = H / 2; l.new(se.outputs[1], mr.inputs[0])
    R = rampa(N, [(0, (.36, .70, 1)), (.45, (.06, .32, .85)), (1, (.015, .10, .52))]); l.new(mr.outputs[0], R.inputs[0]); l.new(R.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1
    sit('nebe', [(-W, -H, -6), (W, -H, -6), (W, H, -6), (-W, H, -6)], [(0, 1, 2, 3)], m)
    mm = mat('mrak', (.96, .97, 1), 1, .6)
    def mrak(x, y, z, v, n_):
        mb = bpy.data.metaballs.new('mb'); mb.resolution = mb.render_resolution = max(.05, .085 * v); mb.threshold = .32; mb.materials.append(mm)
        for i in range(int(n_ * 1.5)):
            a = r.uniform(-1, 1); e = mb.elements.new(); e.co = (a * v * 1.75, r.uniform(0, .8) * v * (1 - abs(a) ** 1.6), r.uniform(-.3, .5) * v); e.radius = v * (1 - .5 * abs(a)) * r.uniform(.45, .82)
        for i in range(int(n_ * 1.6)):
            a = r.uniform(-1.05, 1.05); e = mb.elements.new(); q = r.uniform(.2, 1.05); e.co = (a * v * 1.85, q * v * (1 - .75 * abs(a) ** 1.6), r.uniform(.1, .75) * v); e.radius = v * r.uniform(.2, .38)
        o = bpy.data.objects.new('mb%d' % len(bpy.data.metaballs), mb); o.name = 'mrak%dx' % len(bpy.data.metaballs); o.location = (x, y, z); bpy.context.scene.collection.objects.link(o)
    k = .62 if KARTA else 1
    for i in range(15 if not KARTA else 10): t = -1 + 2 * i / (14 if not KARTA else 9); mrak(t * W / 2, -H / 2 - .55 + .9 * abs(t) ** 2.5 + r.uniform(-.2, .2), r.uniform(-1, 0), r.uniform(.9, 1.35) * k, 16)
    for s in (-1, 1):
        for i in range(3): mrak(s * (W / 2 - r.uniform(-.1, .5)), -H * .22 + i * H * .25, -1.5 - i, r.uniform(.6, 1.0) * k, 12)
    for i in range(5 if not KARTA else 2): mrak(r.uniform(-.4, .4) * W, r.uniform(-.05, .42) * H, -4.5, r.uniform(.3, .55) * k, 9)
    # vitr: stuhy se zatocenym koncem
    vm = mat('vitr', (1, 1, 1), .5, 0, (.75, .93, 1), 1.5)
    for i in range(8 if not KARTA else 4):
        cu = bpy.data.curves.new('v', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = .034; cu.bevel_resolution = 3; sp = cu.splines.new('POLY'); L = r.uniform(2.5, 5.2) * k; x = r.uniform(-W / 2, W * .2); y = r.uniform(-.2, .44) * H; s = r.choice((-1, 1)); q = []
        for j in range(30): u = j / 29; q.append((x + u * L, y + .13 * math.sin(u * 5), u))
        R0 = r.uniform(.24, .42) * k
        for j in range(1, 46): a = j / 45 * 5.2; rr = R0 * (1 - .13 * a); q.append((q[29][0] + rr * math.sin(a), q[29][1] + s * (R0 - rr * math.cos(a)), 1))
        sp.points.add(len(q) - 1)
        for j, (a, c, u) in enumerate(q): sp.points[j].co = (a, c, .6, 1); sp.points[j].radius = min(1, .15 + 1.1 * j / 40) * (1 if j < 60 else max(.15, (74 - j) / 14))
        o = bpy.data.objects.new('v', cu); cu.materials.append(vm); bpy.context.scene.collection.objects.link(o)
    # pero
    v, f = [], []
    for i in range(41):
        u = i / 40; w = .17 * math.sin(math.pi * min(1, u * .9 + .1)) ** .55 * (1 if i % 7 else .72) * (u > .14) + .008
        for j in range(5): s = j / 2 - 1; v.append((s * w + .14 * math.sin(u * 2.2), u + .10 * abs(s), .05 * abs(s)))
    for i in range(40):
        for j in range(4): a = i * 5 + j; f.append((a, a + 1, a + 6, a + 5))
    pe = [sit('pe', v, f, mat('pe', c, .6, .2)) for c in ((1, 1, 1), (.25, .75, 1))]
    for p in pe: p.location.z = -200
    for i in range(13 if not KARTA else 5): x, y = kraj(r, .2); klon(pe[i % 2], (x * .93, y * .9, 1.5), (r.uniform(-.3, .3), r.uniform(-.4, .4), r.random() * 6.28), r.uniform(.55, 1.05))
    lampa(-6, 7, 9, 1500, (1, .90, .74), 3); lampa(6, -6, 4, 300, (.6, .72, 1), 6)

for jm, fn, ex in (('Ohen', ohen, .1), ('Voda', voda, .1), ('Zeme', zeme, .1), ('Vzduch', vzduch, 0)):
    if jm in ARG:
        s = reset(ex + (.35 if KARTA else 0)); fn(); s.render.filepath = os.path.join(OUT, ('k_' if KARTA else 't_') + jm + '.png'); bpy.ops.render.render(write_still=True)
