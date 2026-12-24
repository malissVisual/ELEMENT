"""Spolecna knihovna pro hladke mazlicky (Blender 5.2, jen numpy a bpy).

Souradnice jsou STEJNE jako ve hre: x doprava, y nahoru, celo k -z, y = 0 zem. Do Blenderu (z nahoru)
se prevadi az v objekt(): (x, y, z) -> (x, -z, y); export FBX/GLB je vrati zpet na y nahoru, celo -z.

Postup: tvar se popise jako SDF (koule, had, spoj...), sit() z nej udela hladkou sit s presnym poctem
trojuhelniku a normalami primo z SDF, takze je hladka i pri malem poctu ploch. Rohy, plameny, kridla
a drapy jsou primo stavene plochy. Barvy jsou v jedne textura-palete (viz atlas()).
"""
import math
import os

import bpy
import numpy as np

# ------------------------------------------------------------------ matematika

def v(*a):
    return np.array(a, float)


def norm(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def otoceni(rx=0, ry=0, rz=0):
    """Stupne, poradi jako ve hre: nejdriv rz, pak rx, pak ry."""
    x, y, z = (math.radians(a) for a in (rx, ry, rz))
    mx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    my = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    mz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return my @ mx @ mz


def krivka(body, n):
    """Catmull-Rom pres body (libovolny pocet slozek, treba x, y, z, polomer). Vrati n bodu."""
    p = np.array(body, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, len(p) - 3, n)
    i = np.minimum(t.astype(int), len(p) - 4)
    u = (t - i)[:, None]
    a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
    return 0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3)


# ------------------------------------------------------------------ SDF tvary (f(P[N,3]) -> [N], uvnitr zaporne)

def koule(stred, r, rot=None):
    """Elipsoid; r je cislo nebo (rx, ry, rz)."""
    c, r = np.array(stred, float), np.broadcast_to(np.array(r, float), 3)

    def f(P):
        q = P - c
        if rot is not None:
            q = q @ rot
        k0 = np.linalg.norm(q / r, axis=1)
        k1 = np.linalg.norm(q / r ** 2, axis=1)
        return np.where(k1 < 1e-6, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))
    return f


def had(body, n=14, zplostit=None):
    """Trubice s promennym polomerem; body = [(x, y, z, r), ...]. zplostit = (sx, sy, sz) kolem prvniho bodu."""
    p = krivka(body, n) if len(body) > 2 else np.array(body, float)

    def f(P):
        d = np.full(len(P), 1e9)
        for a, b in zip(p[:-1], p[1:]):
            ab = b[:3] - a[:3]
            h = np.clip(((P - a[:3]) @ ab) / max(ab @ ab, 1e-9), 0, 1)
            d = np.minimum(d, np.linalg.norm(P - a[:3] - h[:, None] * ab, axis=1) - (a[3] + (b[3] - a[3]) * h))
        return d
    return f


def spoj(k, *fs):
    """Mekke sjednoceni, k = jak siroky je prechod."""
    def f(P):
        d = fs[0](P)
        for g in fs[1:]:
            e = g(P)
            h = np.maximum(k - np.abs(d - e), 0) / k
            d = np.minimum(d, e) - h * h * h * k / 6
        return d
    return f


def uber(k, f, *co):
    """Mekce vyriznuto."""
    def g(P):
        d = f(P)
        for c in co:
            e = -c(P)
            h = np.maximum(k - np.abs(d - e), 0) / k
            d = np.maximum(d, e) + h * h * h * k / 6
        return d
    return g


def zrcadlo(f):
    def g(P):
        Q = P.copy()
        Q[:, 0] = np.abs(Q[:, 0])
        return f(Q)
    return g


def presun(f, posun, rot=None, mera=1.0):
    """SDF z mistnich os dilu do os modelu."""
    c = np.array(posun, float)

    def g(P):
        q = (P - c) / mera
        return f(q @ rot if rot is not None else q) * mera
    return g


def gradient(f, P, e=0.02):
    g = np.empty_like(P)
    for i in range(3):
        d = np.zeros(3)
        d[i] = e
        g[:, i] = (f(P + d) - f(P - d)) / (2 * e)
    return g


def na_povrch(f, P, kroku=5):
    for _ in range(kroku):
        g = gradient(f, P)
        P = P - np.clip(f(P), -1, 1)[:, None] * g / np.maximum((g * g).sum(1), 0.2)[:, None]
    return P


def paprsek(f, od, smer, daleko=40.0, kroku=70):
    """Prusecik povrchu s paprskem, ktery jde z dalky zpet k bodu `od`."""
    od, smer = np.atleast_2d(od).astype(float), norm(np.atleast_2d(smer).astype(float))
    t = np.full(max(len(od), len(smer)), daleko)
    for _ in range(kroku):
        t = np.maximum(t - f(od + smer * t[:, None]) * 0.85, 0)
    return od + smer * t[:, None]


# ------------------------------------------------------------------ kus = cast site

class Kus:
    """Sit s jednou normalou a jednou UV na vrchol."""

    def __init__(self, V, F, uv=None, N=None):
        self.V, self.F, self.uv = np.array(V, float), [tuple(int(i) for i in f) for f in F], uv
        self.N = N if N is not None else self.normaly()

    def normaly(self):
        N = np.zeros_like(self.V)
        for f in self.F:
            p = self.V[list(f)]
            n = np.zeros(3)
            for i in range(1, len(f) - 1):
                n += np.cross(p[i] - p[0], p[i + 1] - p[0])
            N[list(f)] += n
        return norm(N)

    def zrcadlo(self):
        m = v(-1, 1, 1)
        return Kus(self.V * m, [f[::-1] for f in self.F], self.uv.copy(), self.N * m)

    def presun(self, posun, rot=None, mera=1.0):
        R = rot if rot is not None else np.eye(3)
        return Kus(self.V * mera @ R.T + np.array(posun, float), self.F, self.uv, self.N @ R.T)

    def troj(self):
        return sum(len(f) - 2 for f in self.F)


def dohromady(kusy):
    V, F, U, N, n = [], [], [], [], 0
    for k in kusy:
        V.append(k.V); U.append(k.uv); N.append(k.N)
        F += [tuple(i + n for i in f) for f in k.F]
        n += len(k.V)
    return Kus(np.vstack(V), F, np.vstack(U), np.vstack(N))


def oba(k):
    return [k, k.zrcadlo()]


# ------------------------------------------------------------------ site

def _site(f, lo, hi, krok):
    """Naive surface nets."""
    lo, hi = np.array(lo, float), np.array(hi, float)
    n = np.maximum(np.ceil((hi - lo) / krok).astype(int), 4)
    osy = [lo[i] + np.arange(n[i] + 1) * krok for i in range(3)]
    X = np.stack(np.meshgrid(*osy, indexing="ij"), -1)
    D = f(X.reshape(-1, 3)).reshape(X.shape[:3])
    s = D < 0
    rohy = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    def cast(A, r):
        return A[r[0]:A.shape[0] - 1 + r[0], r[1]:A.shape[1] - 1 + r[1], r[2]:A.shape[2] - 1 + r[2]]
    pocet = sum(cast(s, r).astype(int) for r in rohy)
    akt = (pocet > 0) & (pocet < 8)
    soucet, kolik = np.zeros(akt.shape + (3,)), np.zeros(akt.shape)
    for osa in range(3):
        for r in rohy:
            if r[osa]:
                continue
            q = list(r); q[osa] = 1
            a, b = cast(D, r), cast(D, q)
            z = (a < 0) != (b < 0)
            u = np.where(z, a / np.where(z, a - b, 1), 0)
            bod = np.stack([np.full(a.shape, float(r[i])) for i in range(3)], -1)
            bod[..., osa] = u
            soucet += bod * z[..., None]
            kolik += z
    idx = np.full(akt.shape, -1)
    kde = np.argwhere(akt)
    idx[akt] = np.arange(len(kde))
    V = lo + (kde + soucet[akt] / kolik[akt][:, None]) * krok
    F = []
    for osa in range(3):
        a = [slice(None)] * 3; b = [slice(None)] * 3
        a[osa], b[osa] = slice(0, -1), slice(1, None)
        zmena = np.argwhere(s[tuple(a)] != s[tuple(b)])
        o1, o2 = (osa + 1) % 3, (osa + 2) % 3
        zmena = zmena[(zmena[:, o1] > 0) & (zmena[:, o2] > 0) & (zmena[:, o1] < n[o1]) & (zmena[:, o2] < n[o2])]
        def c(d1, d2):
            q = zmena.copy(); q[:, o1] -= d1; q[:, o2] -= d2
            return idx[q[:, 0], q[:, 1], q[:, 2]]
        Q = np.stack([c(1, 1), c(0, 1), c(0, 0), c(1, 0)], 1)
        uvnitr = s[zmena[:, 0], zmena[:, 1], zmena[:, 2]]
        Q[~uvnitr] = Q[~uvnitr][:, ::-1]
        F.append(Q)
    return V, np.vstack(F)


def _zjednodus(V, F, cil, soumerne):
    me = bpy.data.meshes.new("t")
    me.from_pydata(V.tolist(), [], F.tolist())
    ob = bpy.data.objects.new("t", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = min(1, cil / (2 * len(F)))
    m.use_symmetry, m.symmetry_axis = soumerne, "X"
    m.use_collapse_triangulate = True
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V2 = np.array([p.co[:] for p in e.vertices])
    F2 = {}
    for p in e.polygons:  # zjednoduseni nekdy necha dve plochy na stejnych vrcholech
        F2.setdefault(frozenset(p.vertices), tuple(p.vertices))
    F2 = list(F2.values())
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return V2, F2


def prevracene(V, F, N):
    """Trojuhelniky otocene proti normalam (v Robloxu by to byly dirky)."""
    T = np.array(F)
    n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    return (norm(n) * norm(N[T].sum(1))).sum(1) < 0.15


def _narovnej(f, V, F):
    """Zahyby po zjednoduseni: jejich vrcholy se posunou mezi sousedy a vrati na povrch."""
    T = np.array(F)
    for _ in range(25):
        zle = prevracene(V, T, gradient(f, V))
        if not zle.any():
            break
        soucet, kolik = np.zeros_like(V), np.zeros(len(V))
        for a, b in ((0, 1), (1, 2), (2, 0)):
            for x, y in ((a, b), (b, a)):
                np.add.at(soucet, T[:, x], V[T[:, y]])
                np.add.at(kolik, T[:, x], 1)
        i = np.unique(T[zle])
        i = i[kolik[i] > 0]
        V[i] = 0.5 * V[i] + 0.5 * soucet[i] / kolik[i][:, None]
        V[i] = na_povrch(f, V[i], 3)
    return V


def sit(f, lo, hi, cil, barva, soumerne=False, krok=None, stin=None, vnitrek=None):
    """SDF -> hladky Kus s asi `cil` trojuhelniky. barva(P, N, ao) -> UV. stin = SDF, ktere navic zastinuje."""
    lo, hi = np.array(lo, float), np.array(hi, float)
    krok = krok or float((hi - lo).max()) / 62
    if soumerne:
        hi[0] = krok * math.ceil(hi[0] / krok)
        lo[0] = -hi[0]
    V, F = _site(f, lo, hi, krok)
    V, F = _zjednodus(na_povrch(f, V, 2), F, cil, soumerne)
    V = _narovnej(f, na_povrch(f, V, 4), F)
    N = norm(gradient(f, V))
    k = Kus(V, F, None, N)
    k.uv = barva(V, N, zastin(stin or f, V, N))
    if vnitrek:  # (podminka(P), uv): plochy uvnitr (rez tlamy) dostanou vlastni vrcholy a plnou barvu
        T = np.array(k.F)
        je = vnitrek[0](V)[T].all(1)
        nove = np.unique(T[je])
        kam = np.full(len(V), -1)
        kam[nove] = np.arange(len(nove)) + len(V)
        T[je] = kam[T[je]]
        k = Kus(np.vstack([V, V[nove]]), T, np.vstack([k.uv, np.tile(vnitrek[1], (len(nove), 1))]), np.vstack([N, N[nove]]))
    return k


def zastin(f, P, N, dosah=1.0):
    """0 = kout, 1 = volno. Levne zastineni z SDF, zapece se do barvy (Roblox ho sam nema)."""
    s, w = np.zeros(len(P)), 0
    for h, vaha in ((0.35, 1), (0.8, 1), (1.6, 0.8), (3.0, 0.6)):
        h *= dosah
        s += vaha * np.clip(f(P + N * h) / h, 0, 1)
        w += vaha
    return s / w


def trubka(body, n, stran, barva, sirka=1.0, vyska=1.0, vztah=(1, 0, 0), kruhy=None, vrub=None, spodek=True):
    """Ohnuty roh, ocas, prst, plamen: body = [(x, y, z, r), ...], posledni polomer 0 = spicka.
    vztah = smer, ktery drzi osu sirky. barva(t, uhel, P, N) -> UV. vrub(t) = nasobek polomeru (krouzky na rohu)."""
    p = krivka(body, n) if kruhy is None else krivka(body, 200)[(np.array(kruhy) * 199).astype(int)]
    n = len(p)
    r = np.maximum(p[:, 3], 0)
    c = p[:, :3]
    T = norm(np.gradient(c, axis=0))
    ref = np.array(vztah, float)
    S = norm(ref - (T @ ref)[:, None] * T)
    U = np.cross(T, S)
    a = np.linspace(0, 2 * math.pi, stran, endpoint=False)
    t = np.linspace(0, 1, n) if kruhy is None else np.array(kruhy, float)
    V, F, info = [], [], []
    for i in range(n):
        if i == n - 1:
            V.append(c[i] + T[i] * r[i] * 0.6); info.append((t[i], 0))
            break
        q = r[i] * (vrub(t[i]) if vrub else 1)
        for b in a:
            V.append(c[i] + S[i] * math.cos(b) * q * sirka + U[i] * math.sin(b) * q * vyska); info.append((t[i], b))
    for i in range(n - 2):
        for j in range(stran):
            k = (j + 1) % stran
            F.append((i * stran + j, i * stran + k, (i + 1) * stran + k, (i + 1) * stran + j))
    konec = (n - 1) * stran
    for j in range(stran):
        F.append(((n - 2) * stran + j, (n - 2) * stran + (j + 1) % stran, konec))
    if spodek:
        F.append(tuple(range(stran))[::-1])
    k = Kus(V, F)
    if spodek:  # zaslepeny spodek je schovany v tele, normaly pocitej bez nej
        k.N = Kus(V, F[:-1]).N
    info = np.array(info)
    k.uv = barva(info[:, 0], info[:, 1], k.V, k.N)
    return k


def plamen(koren, smer, delka, sirka, barva, prohnuti=0.25, tloustka=0.55, n=8, stran=8, vztah=(1, 0, 0), zakrut=1.0, pata=0.85, plnost=0.8):
    """Plaminek / osten: baculaty u korene, zahnuty do spicky. Zahyba se nahoru (prohnuti > 0)."""
    koren, smer = np.array(koren, float), norm(np.array(smer, float))
    kolmo = norm(np.cross(np.array(vztah, float), smer))
    koren, delka = koren - smer * sirka * 0.22, delka + sirka * 0.22  # spodek je otevreny, musi byt cely v tele
    body = []
    for t in np.linspace(0, 1, 7):
        ohyb = prohnuti * delka * (t ** 2 - 0.55 * zakrut * math.sin(math.pi * t))
        profil = (pata + plnost * t) * (1 - t) ** 0.95 if t < 1 else 0
        b = koren + smer * delka * t + kolmo * ohyb
        body.append((*b, sirka / 2 * profil))
    return trubka(body, n, stran, barva, sirka=tloustka, vyska=1.0, vztah=vztah, spodek=False)


def blana(a, b, barva, ns=5, nt=6, vykroj=0.2, vyduti=0.0, tloustka=0.2):
    """Blana kridla mezi dvema krivkami a, b = [(x, y, z), ...]; zadni okraj je vykrojeny. Dve strany, uzavrena."""
    A, B = krivka(a, 40), krivka(b, 40)
    G = np.zeros((nt + 1, ns + 1, 3))
    s = np.linspace(0, 1, ns + 1)
    for i in range(nt + 1):
        for j in range(ns + 1):
            t = i / nt * (1 - vykroj * math.sin(math.pi * s[j]) ** 0.8)
            x = t * 39
            q = min(int(x), 38)
            G[i, j] = (A[q] + (A[q + 1] - A[q]) * (x - q)) * (1 - s[j]) + (B[q] + (B[q + 1] - B[q]) * (x - q)) * s[j]
    gi, gj = np.gradient(G, axis=0), np.gradient(G, axis=1)
    N = norm(np.cross(gi, gj))
    N[0] = N[1]
    T, SS = np.meshgrid(np.linspace(0, 1, nt + 1), s, indexing="ij")
    delka = np.linalg.norm(A[-1] - A[0])
    G = G + N * (vyduti * delka * np.sin(math.pi * SS) * np.sin(math.pi * T * 0.62))[..., None]
    gi, gj = np.gradient(G, axis=0), np.gradient(G, axis=1)
    N = norm(np.cross(gi, gj)); N[0] = N[1]
    kusy = []
    # okraje se sbihaji skoro k nule, stred je silnejsi: plochy nikdy nemaji nulovou tloustku
    sila = tloustka * (0.35 + 0.65 * np.minimum(1, 2.2 * (1 - T)))
    sila = sila * np.minimum(1, 4 * np.minimum(SS, 1 - SS))  # po stranach se listy sejdou presne na prstu, sousedni blany pak nemaji skviru
    vsechny, F = [], []
    m = (nt + 1) * (ns + 1)
    for z in (1, -1):
        vsechny.append((G + N * (z * sila / 2)[..., None]).reshape(-1, 3))
    i, j = np.meshgrid(np.arange(nt), np.arange(ns), indexing="ij")
    q = lambda i, j: i * (ns + 1) + j
    for a_, b_ in zip(i.ravel(), j.ravel()):
        F.append((q(a_, b_), q(a_ + 1, b_), q(a_ + 1, b_ + 1), q(a_, b_ + 1)))
        F.append((m + q(a_, b_), m + q(a_, b_ + 1), m + q(a_ + 1, b_ + 1), m + q(a_ + 1, b_)))
    for b_ in range(ns):  # zadni okraj
        F.append((q(nt, b_), m + q(nt, b_), m + q(nt, b_ + 1), q(nt, b_ + 1)))
    k = Kus(np.vstack(vsechny), F)
    o = k.V[list(F[-1])]
    if np.cross(o[1] - o[0], o[2] - o[0]) @ (G[nt, -1] - G[nt - 1, -1]) < 0:
        k.F[-ns:] = [g[::-1] for g in k.F[-ns:]]
    k.N = np.vstack([N.reshape(-1, 3), -N.reshape(-1, 3)])
    k.uv = np.tile(barva(T.ravel(), SS.ravel()), (2, 1))
    return k


def platy(f, osa, uhel, pocet, barva, dolu=(0, -1, 0), na_plat=3, sloupcu=8, vyska=0.35, zapust=0.25):
    """Brisni platy: vypoukle pasy pres sebe polozene na povrch SDF.
    osa = body [(x, y, z, uhel_kam, sirka), ...] uvnitr tela: uhel_kam = smer paprsku ve svislé rovine
    (0 = dopredu -z, 90 = dolu), sirka = nasobek uhlu."""
    n = pocet * na_plat + 1
    o = krivka(osa, n)
    V, UV = [], []
    s = np.linspace(-1, 1, sloupcu + 1)
    for i in range(n):
        u = math.radians(o[i, 3])
        smer = v(0, -math.sin(u), -math.cos(u))
        faze = (i % na_plat) / na_plat
        for x in s:
            b = math.radians(uhel * o[i, 4] * x)
            V.append((o[i, :3], smer * math.cos(b) + v(1, 0, 0) * math.sin(b), faze, x, i))
    od, sm = np.array([q[0] for q in V]), np.array([q[1] for q in V])
    P = paprsek(f, od, sm, 30)
    N = norm(gradient(f, P))
    faze, x, rada = (np.array([q[k] for q in V]) for k in (2, 3, 4))
    kraj = np.clip((1 - np.abs(x)) * 2.6, 0, 1) ** 0.5
    konce = np.clip(np.minimum(rada, n - 1 - rada) / 1.0, 0, 1)
    vyboj = 0.35 + 0.65 * np.sin(math.pi * np.clip(faze * 0.86 + 0.14, 0, 1)) ** 0.7
    P = P + N * ((vyska * vyboj + zapust) * kraj * konce - zapust)[:, None]
    w = sloupcu + 1
    F = [(i * w + j, (i + 1) * w + j, (i + 1) * w + j + 1, i * w + j + 1) for i in range(n - 1) for j in range(sloupcu)]
    k = Kus(P, F)
    if (k.N * N).sum() < 0:
        k = Kus(P, [q[::-1] for q in F])
    k.N = norm(k.N + 0.35 * N)
    k.uv = barva(faze, x, P, k.N)
    return k


def oko(f, od, smer, sirka, vyska, vyboceni, uv, kruhu=5, dilku=18, natoceni=0.0, zapust=0.0, posun=0.04):
    """Vypoukle oko polozene presne na povrch hlavy. uv(a, b) dostane -1..1 zleva doprava a zdola nahoru.
    Vrati (Kus, stred, normala, vpravo, nahoru)."""
    c = paprsek(f, np.array(od, float), np.array(smer, float))
    n = norm(gradient(f, c, 0.4))[0]
    c = c[0]
    vpravo = norm(np.cross(v(0, 1, 0), -n) * -1)
    nahoru = norm(np.cross(vpravo, n) * -1)
    if nahoru[1] < 0:
        nahoru = -nahoru
    a = math.radians(natoceni)
    vpravo, nahoru = vpravo * math.cos(a) + nahoru * math.sin(a), nahoru * math.cos(a) - vpravo * math.sin(a)
    ab = [(0.0, 0.0)] + [(r * math.cos(u), r * math.sin(u)) for r in np.linspace(0, 1, kruhu + 1)[1:] ** 0.85
                         for u in np.linspace(0, 2 * math.pi, dilku, endpoint=False)]
    ab = np.array(ab)
    P = c + np.outer(ab[:, 0] * sirka, vpravo) + np.outer(ab[:, 1] * vyska, nahoru)
    P = paprsek(f, P - n * 0.5 * max(sirka, vyska), np.tile(n, (len(P), 1)), 6)
    r2 = np.clip((ab ** 2).sum(1), 0, 1)
    P = P + np.outer((vyboceni + zapust) * np.sqrt(1 - r2 ** 1.4) - zapust + posun, n)
    F = [(0, 1 + j, 1 + (j + 1) % dilku) for j in range(dilku)]
    for i in range(kruhu - 1):
        for j in range(dilku):
            k = (j + 1) % dilku
            F.append((1 + i * dilku + j, 1 + (i + 1) * dilku + j, 1 + (i + 1) * dilku + k, 1 + i * dilku + k))
    K = Kus(P, F)
    if (K.N @ n).sum() < 0:
        K = Kus(P, [q[::-1] for q in F])
    K.uv = uv(ab[:, 0], ab[:, 1])
    return K, c + n * vyboceni, n, vpravo, nahoru


def cocka(povrch, stred, normala, polomer, vyska, uv, dilku=16, kruhu=2, zvednuti=0.02):
    """Kulaty odlesk nebo skvrna: vypoukla cocka tesne nad povrchem (SDF), takze jeji obrys nic neorezava."""
    n = norm(np.array(normala, float))
    def okoli(n):
        a = norm(np.cross(v(0, 1, 0), n)); b = np.cross(n, a)
        u = np.linspace(0, 2 * math.pi, 12, endpoint=False)
        od = np.array(stred, float) - n + polomer * (np.outer(np.cos(u), a) + np.outer(np.sin(u), b))
        return a, b, paprsek(povrch, np.vstack([od, [np.array(stred, float) - n]]), np.tile(n, (13, 1)), 5)
    _, _, K = okoli(n)
    m = np.linalg.svd(K[:12] - K[:12].mean(0))[2][2]  # rovina, na ktere cocka lezi
    n = m if m @ n > 0 else -m
    a, b, K = okoli(n)
    stred = K[12] - n * (K[12] @ n - (K[:12] @ n).max())
    vyska = vyska + max(0.0, (K[12] - stred) @ n)
    ab = [(0.0, 0.0)] + [(q * math.cos(u), q * math.sin(u)) for q in np.linspace(0, 1, kruhu + 1)[1:] for u in np.linspace(0, 2 * math.pi, dilku, endpoint=False)]
    ab = np.array(ab)
    r2 = (ab ** 2).sum(1)
    P = np.array(stred, float) + polomer * (np.outer(ab[:, 0], a) + np.outer(ab[:, 1], b)) + np.outer(zvednuti + vyska * (1 - r2), n)
    F = [(0, 1 + j, 1 + (j + 1) % dilku) for j in range(dilku)]
    for i in range(kruhu - 1):
        for j in range(dilku):
            k = (j + 1) % dilku
            F.append((1 + i * dilku + j, 1 + (i + 1) * dilku + j, 1 + (i + 1) * dilku + k, 1 + i * dilku + k))
    return Kus(P, F, uv(ab[:, 0]))


def cara(f, body, r, barva, n=9, stran=5, ven=0.0):
    """Tenka cara polozena na povrch (usmev, rasy)."""
    p = krivka(body, n)
    P = na_povrch(f, p[:, :3], 6)
    N = norm(gradient(f, P))
    P = P + N * ven
    q = np.linspace(0, 1, n)
    rr = r * np.sin(math.pi * np.clip(q * 0.9 + 0.05, 0, 1)) ** 0.5
    return trubka(np.column_stack([P, rr]), n, stran, barva)


# ------------------------------------------------------------------ paleta

ATLAS = 512
RADKU = 8           # pruhy po 40 px odspodu: prechody zleva doprava, svetlost odspodu nahoru
VYSKA_RADKU = 40
OKO_PX = 176        # malovane oci v horni casti


def _rgb(h):
    return np.array([(h >> 16) & 255, (h >> 8) & 255, h & 255], float) / 255


def _prechod(stopky, t):
    x = [s[0] for s in stopky]
    c = np.array([_rgb(s[1]) for s in stopky])
    return np.stack([np.interp(t, x, c[:, i]) for i in range(3)], -1)


def _smichej(a, b, m):
    return a * (1 - m[..., None]) + b * m[..., None]


def atlas(cesta, kuze, brisko, znaky, prechody, plne, oci):
    """Namaluje paletu a ulozi PNG.
    radek 0: brisko | kuze | znaky (ostra hrana je uvnitr textury, na modelu je proto hladka krivka)
    radky 1..: prechody { jmeno: stopky }, posledni radek: plne barvy. oci = seznam funkci (x, y) -> rgb."""
    A = np.zeros((ATLAS, ATLAS, 3))
    U = (np.arange(ATLAS) + 0.5) / ATLAS
    sv = np.clip((np.arange(VYSKA_RADKU) - 4) / (VYSKA_RADKU - 9), 0, 1)
    r0 = np.where(U[None, :, None] < 0.35, _prechod(brisko, sv)[:, None], np.where(U[None, :, None] < 0.7, _prechod(kuze, sv)[:, None], _prechod(znaky, sv)[:, None]))
    A[:VYSKA_RADKU] = r0
    for i, st in enumerate(prechody.values(), 1):
        zaklad = _prechod(st, U)[None]
        tma = (0.62 + 0.38 * sv)[:, None, None]
        A[i * VYSKA_RADKU:(i + 1) * VYSKA_RADKU] = zaklad * np.concatenate([tma ** 0.6, tma, tma ** 0.8], -1)
    y = (RADKU - 1) * VYSKA_RADKU
    w = ATLAS // len(plne)
    for i, h in enumerate(plne.values()):
        A[y:y + VYSKA_RADKU, i * w:(i + 1) * w if i < len(plne) - 1 else ATLAS] = _rgb(h)
    q = (np.arange(OKO_PX * 3) + 0.5) / (OKO_PX * 3) * 2 - 1
    X, Y = np.meshgrid(q, q)
    for i, malba in enumerate(oci):
        o = malba(X, Y).reshape(OKO_PX, 3, OKO_PX, 3, 3).mean((1, 3))
        A[ATLAS - OKO_PX:, i * OKO_PX:(i + 1) * OKO_PX] = o
    im = bpy.data.images.new("Paleta", ATLAS, ATLAS)
    im.pixels = np.concatenate([A, np.ones((ATLAS, ATLAS, 1))], -1).astype(np.float32).ravel()
    im.filepath_raw, im.file_format = cesta, "PNG"
    im.save()
    im = bpy.data.images.load(cesta)
    im.pack()
    return im


def _radek(i, svetlost):
    od = (i * VYSKA_RADKU + 4.5) / ATLAS
    return od + np.clip(svetlost, 0, 1) * (VYSKA_RADKU - 9) / ATLAS


def uv_kuze(svetlost, brisko=None, znak=None, ostrost=0.05):
    """brisko, znak = vzdalenost dovnitr oblasti (kladna = uvnitr)."""
    b = np.full(len(svetlost), -99.0) if brisko is None else brisko
    z = np.full(len(svetlost), -99.0) if znak is None else znak
    ub = 0.35 - np.clip(b * ostrost, -0.16, 0.33)
    uz = 0.70 + np.clip(z * ostrost, -0.16, 0.28)
    return np.column_stack([np.where(b * ostrost > -0.16, ub, uz), _radek(0, svetlost)])


def uv_prechod(poradi, t, svetlost=0.9):
    t = np.asarray(t, float)
    return np.column_stack([np.clip(t, 0, 1) * 0.98 + 0.01, np.broadcast_to(_radek(poradi, svetlost), t.shape)])


def uv_plna(poradi, pocet, n):
    w = ATLAS // pocet
    return np.tile([(poradi + 0.5) * w / ATLAS, ((RADKU - 0.5) * VYSKA_RADKU) / ATLAS], (n, 1))


def uv_oko(i, a, b):
    s = OKO_PX / ATLAS
    return np.column_stack([(i + 0.5 + a * 0.485) * s, 1 - s + (0.5 + b * 0.485) * s])


# ------------------------------------------------------------------ Blender: objekty, export, render

def material(obraz, lesk=0.55):
    m = bpy.data.materials.new("Paleta")
    m.use_backface_culling = True  # jako MeshPart v Robloxu: dirka by byla videt i na snimku
    m.use_nodes = True
    uzly = m.node_tree.nodes
    t = uzly.new("ShaderNodeTexImage")
    t.image = obraz
    b = uzly["Principled BSDF"]
    b.inputs["Roughness"].default_value = lesk
    m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    return m


def objekt(jmeno, kusy, kloub, mera, mat, sbirka, rodic=None):
    """Spoji kusy do jednoho objektu s pocatkem v kloubu. kloub i kusy jsou v jednotkach navrhu, mera -> study."""
    k = dohromady(kusy) if isinstance(kusy, list) else kusy
    kloub = np.array(kloub, float)
    P = (k.V - kloub) * mera
    naB = lambda a: np.column_stack([a[:, 0], -a[:, 2], a[:, 1]])
    me = bpy.data.meshes.new(jmeno)
    F = []
    for f in k.F:
        F += [(f[0], f[i], f[i + 1]) for i in range(1, len(f) - 1)]
    T = np.array(F)  # plochy bez obsahu (blana u zapesti) pryc
    F = T[np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1) > 1e-7].tolist()
    me.from_pydata(naB(P).tolist(), [], F)
    uv = me.uv_layers.new(name="UVMap")
    li = np.empty(len(me.loops), int)
    me.loops.foreach_get("vertex_index", li)
    uv.data.foreach_set("uv", k.uv[li].astype(np.float32).ravel())
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    me.normals_split_custom_set_from_vertices(naB(k.N).tolist())
    me.materials.append(mat)
    ob = bpy.data.objects.new(jmeno, me)
    ob.location = naB(kloub[None] * mera)[0]
    sbirka.objects.link(ob)
    lo, hi = k.V.min(0) * mera, k.V.max(0) * mera
    ob["troj"] = len(F)
    ob["pivot"] = [round(float(a), 4) for a in kloub * mera]
    ob["stred"] = [round(float(a), 4) for a in (lo + hi) / 2]
    ob["velikost"] = [round(float(a), 4) for a in hi - lo]
    return ob


def export(objekty, cesta):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objekty:
        o.hide_set(False); o.hide_viewport = False
        o.select_set(True)
    bpy.context.view_layer.objects.active = objekty[0]
    # 1 jednotka = 1 stud: soubor nese jednotky 1:1 (v Import 3D nech Scale Unit = Stud)
    bpy.ops.export_scene.fbx(filepath=cesta + ".fbx", use_selection=True, object_types={"MESH"}, axis_forward="-Z", axis_up="Y",
                             global_scale=0.01, apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE", bake_space_transform=True,
                             mesh_smooth_type="OFF", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="COPY", embed_textures=True)
    bpy.ops.export_scene.gltf(filepath=cesta + ".glb", export_format="GLB", use_selection=True, export_yup=True, export_animations=False, export_normals=True)


def platno(sirka, vyska, vzorku=32):
    """Svetla, podlaha a kamera pro nahledy."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = vzorku
    sc.render.resolution_x, sc.render.resolution_y = sirka, vyska
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format = "PNG"
    w = bpy.data.worlds.new("Svet"); sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.78, 0.95, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.62
    for jm, uhel, sila, barva, mekko in (("Slunce", (48, 0, 148), 2.7, (1, 0.95, 0.86), 0.12), ("Protisvetlo", (58, 0, -28), 1.5, (0.75, 0.86, 1), 0.3)):
        l = bpy.data.lights.new(jm, "SUN"); l.energy, l.color, l.angle = sila, barva, mekko
        l.use_shadow = jm == "Slunce"
        o = bpy.data.objects.new(jm, l); o.rotation_euler = [math.radians(a) for a in uhel]
        sc.collection.objects.link(o)
    me = bpy.data.meshes.new("Podlaha")
    me.from_pydata([(-400, -400, 0), (400, -400, 0), (400, 400, 0), (-400, 400, 0)], [], [(0, 1, 2, 3)])
    pod = bpy.data.objects.new("Podlaha", me)
    m = bpy.data.materials.new("Podlaha"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.30, 0.52, 0.60, 1); b.inputs["Roughness"].default_value = 0.95
    me.materials.append(m)
    sc.collection.objects.link(pod)
    cam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    sc.collection.objects.link(cam); sc.camera = cam
    return cam


def vyfot(cam, cesta, cil, odkud, sirka_zaberu=None, mm=70):
    """cil, odkud ve hernich osach (celo -z)."""
    from mathutils import Vector
    naB = lambda a: Vector((a[0], -a[2], a[1]))
    cam.data.clip_end = 2000
    if sirka_zaberu:
        cam.data.type, cam.data.ortho_scale = "ORTHO", sirka_zaberu
    else:
        cam.data.type, cam.data.lens = "PERSP", mm
    cam.location = naB(odkud)
    cam.rotation_euler = (naB(cil) - naB(odkud)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.filepath = cesta
    bpy.ops.render.render(write_still=True)
