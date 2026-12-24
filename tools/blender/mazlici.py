"""Spolecna knihovna pro hladke mazlicky (Blender 5.2, jen numpy a bpy).

Souradnice jsou STEJNE jako ve hre: x doprava, y nahoru, celo k -z, y = 0 zem. Do Blenderu (z nahoru)
se prevadi az v objekt(): (x, y, z) -> (x, -z, y); export FBX/GLB je vrati zpet na y nahoru, celo -z.

Postup: tvar se popise jako SDF (koule, had, spoj...), sit() z nej udela hladkou sit s presnym poctem
trojuhelniku a normalami primo z SDF, takze je hladka i pri malem poctu ploch. Rohy, plameny, kridla
a drapy jsou primo stavene plochy. Barvy jsou v jedne textura-palete (Paleta, Barvy).

Casti zvirat: Hlava, noha, kridlo, ocas, plamen_ocasu. Cely beh (sestaveni, export, snimky) dela spust().
"""
import json
import math
import os
import sys
import time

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

    def hrany(self):
        """Kazda ploska zvlast (brouseny kamen, krystal)."""
        V = np.vstack([self.V[list(f)] for f in self.F])
        F, n = [], 0
        for f in self.F:
            F.append(tuple(range(n, n + len(f)))); n += len(f)
        return Kus(V, F, np.vstack([np.tile(self.uv[list(f)].mean(0), (len(f), 1)) for f in self.F]))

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
    k.mriz = G  # stred blany, treba pro svitici zily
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
VYSKA_RADKU = 24    # pruhy odspodu: nejdriv kuze (jeden radek na podobu), pak prechody, nakonec plne barvy
OKO_PX = 168        # tri malovane oci v horni casti


def _rgb(h):
    return np.array([(h >> 16) & 255, (h >> 8) & 255, h & 255], float) / 255


def _prechod(stopky, t):
    x = [s[0] for s in stopky]
    c = np.array([_rgb(s[1]) for s in stopky])
    return np.stack([np.interp(t, x, c[:, i]) for i in range(3)], -1)


def _smichej(a, b, m):
    return a * (1 - m[..., None]) + b * m[..., None]


class Paleta:
    """Jedna textura pro vsechny podoby. kuze = { jmeno: (brisko, kuze, znaky, mekkost) }: tri barvy v jednom radku,
    ostra hrana brisko/kuze je uvnitr textury, na modelu je proto hladka krivka; mekkost = sirka prechodu kuze/znaky.
    prechody = { jmeno: stopky }, plne = { jmeno: barva }, oci = az tri funkce (x, y) -> rgb."""

    def __init__(self, cesta, kuze, prechody, plne, oci):
        self.radky = {j: i for i, j in enumerate([*kuze, *prechody])}
        self.plne, self.radek_plnych = list(plne), len(self.radky)
        assert (self.radek_plnych + 1) * VYSKA_RADKU + OKO_PX <= ATLAS and len(oci) * OKO_PX <= ATLAS, "paleta se nevejde"
        A = np.zeros((ATLAS, ATLAS, 3))
        U = (np.arange(ATLAS) + 0.5) / ATLAS
        sv = np.clip((np.arange(VYSKA_RADKU) - 3) / (VYSKA_RADKU - 7), 0, 1)
        for i, (brisko, zaklad, znaky, mekkost) in enumerate(kuze.values()):
            b, k, z = (_prechod(st, sv)[:, None] for st in (brisko, zaklad, znaky))
            m = np.clip((U - 0.70) / max(mekkost, 1e-6) + 0.5, 0, 1)[None, :, None]
            A[i * VYSKA_RADKU:(i + 1) * VYSKA_RADKU] = np.where(U[None, :, None] < 0.35, b, k * (1 - m) + z * m)
        for i, st in enumerate(prechody.values(), len(kuze)):
            tma = (0.62 + 0.38 * sv)[:, None, None]
            A[i * VYSKA_RADKU:(i + 1) * VYSKA_RADKU] = _prechod(st, U)[None] * np.concatenate([tma ** 0.6, tma, tma ** 0.8], -1)
        y, w = self.radek_plnych * VYSKA_RADKU, ATLAS // len(plne)
        for i, h in enumerate(plne.values()):
            A[y:y + VYSKA_RADKU, i * w:(i + 1) * w if i < len(plne) - 1 else ATLAS] = _rgb(h)
        q = (np.arange(OKO_PX * 3) + 0.5) / (OKO_PX * 3) * 2 - 1
        X, Y = np.meshgrid(q, q)
        for i, malba in enumerate(oci):
            A[ATLAS - OKO_PX:, i * OKO_PX:(i + 1) * OKO_PX] = malba(X, Y).reshape(OKO_PX, 3, OKO_PX, 3, 3).mean((1, 3))
        im = bpy.data.images.new("Paleta", ATLAS, ATLAS)
        im.pixels = np.concatenate([A, np.ones((ATLAS, ATLAS, 1))], -1).astype(np.float32).ravel()
        im.filepath_raw, im.file_format = cesta, "PNG"
        im.save()
        self.obraz = bpy.data.images.load(cesta)
        self.obraz.pack()


def _radek(i, svetlost):
    od = (i * VYSKA_RADKU + 3.5) / ATLAS
    return od + np.clip(svetlost, 0, 1) * (VYSKA_RADKU - 7) / ATLAS


class Barvy:
    """Barvy jedne podoby: ktery radek kuze pouzit a cim nahradit spolecne prechody, napr. kridla="blana_max"."""

    def __init__(self, paleta, kuze, kridla="blana", rohy="kost", kosti_kridel=True):
        self.p, self.radek, self.kridla, self.rohy, self.kosti_kridel = paleta, paleta.radky[kuze], kridla, rohy, kosti_kridel

    def kuze(self, svetlost, brisko=None, znak=None, ostrost=0.05):
        """brisko, znak = vzdalenost dovnitr oblasti (kladna = uvnitr)."""
        n = len(svetlost)
        b = np.full(n, -99.0) if brisko is None else brisko
        z = np.full(n, -99.0) if znak is None else znak
        ub = 0.35 - np.clip(b * ostrost, -0.16, 0.33)
        uz = 0.70 + np.clip(z * ostrost, -0.16, 0.28)
        return np.column_stack([np.where(b * ostrost > -0.16, ub, uz), _radek(self.radek, svetlost)])

    def prechod(self, jmeno, t, svetlost=0.9):
        t = np.asarray(t, float)
        return np.column_stack([np.clip(t, 0, 1) * 0.98 + 0.01, np.broadcast_to(_radek(self.p.radky[jmeno], svetlost), t.shape)])

    def plna(self, jmeno, n=1):
        w = ATLAS // len(self.p.plne)
        return np.tile([(self.p.plne.index(jmeno) + 0.5) * w / ATLAS, ((self.p.radek_plnych + 0.5) * VYSKA_RADKU) / ATLAS], (n, 1))

    def jedna(self, jmeno):
        """Plna barva jako funkce pro trubka(), oko(), cocka()..."""
        return lambda *a: self.plna(jmeno, len(a[0]))

    def pas(self, jmeno, od=0.0, po=1.0):
        """Prechod od korene ke spicce pro trubka() a plamen()."""
        return lambda t, b, P, N: self.prechod(jmeno, od + (po - od) * t ** 0.9, 0.75 + 0.25 * N[:, 1])

    def ohen(self, od=0.12, po=0.96):
        return self.pas("ohen", od, po)

    def roh(self, t, b, P, N):
        return self.prechod(self.rohy, t, 0.65 + 0.35 * N[:, 1])

    def platy(self, faze, x, P, N):
        return self.kuze(0.86 + 0.12 * N[:, 1] - 0.42 * np.where(faze < 0.01, 1, 0) - 0.12 * np.abs(x) ** 3, brisko=np.full(len(faze), 9.0))

    @staticmethod
    def oko(i, a, b):
        s = OKO_PX / ATLAS
        return np.column_stack([(i + 0.5 + a * 0.485) * s, 1 - s + (0.5 + b * 0.485) * s])


# ------------------------------------------------------------------ casti zvirat

def lerp(a, b, m):
    return np.array(a, float) * (1 - m) + np.array(b, float) * m


def zem(f):
    return lambda P: np.maximum(f(P), -P[:, 1])


def tvar_hlavy(m, **zmeny):
    """Tvar hlavy v mistnich osach (stred lebky v pocatku, pulka sirky ~5). m = 0 detska, 1 draci; zmeny prepisou cokoli.
    Koule jsou (stred, polomery), prava strana (x > 0) se zrcadli. oboci = 0 zadne az 1 prisne."""
    t = dict(
        lebka=((0, 0.2, 0.2), lerp((5.3, 4.7, 4.9), (4.3, 4.0, 5.0), m)),
        tvar=(lerp((2.5, -1.5, -1.1), (2.3, -1.2, -0.6), m), lerp((3.2, 2.8, 3.2), (2.7, 2.7, 3.6), m)),
        cumak=(lerp((0, -1.0, -3.0), (0, -0.5, -4.2), m), lerp((2.4, 1.7, 2.6), (2.9, 2.2, 3.8), m)),
        spicka=(lerp((0, -1.15, -4.9), (0, -0.55, -8.0), m), lerp((1.85, 1.3, 1.6), (2.35, 1.65, 2.2), m)),
        prechod=lerp(1.3, 2.0, m),
        hrbolky=(lerp((1.0, 0.0, -5.4), (1.15, 0.75, -9.0), m), (0.85, 0.6, 0.9)) if m > 0.3 else None,
        oboci=max(0.0, (m - 0.3) / 0.7), oboci_kde=(2.5, 2.35, -3.3), oboci_sklon=19,
        celist=(lerp((0, -2.02, -4.2), (0, -2.2, -5.2), m), lerp((1.35, 0.78, 2.0), (2.2, 1.05, 4.5), m)),
        brada=(lerp((0, -2.1, -2.6), (0, -2.5, -2.4), m), lerp((1.5, 0.9, 1.6), (2.7, 1.4, 2.6), m)),
        brisko=(lerp((0, -2.1, -5.6), (0, -3.0, -6.6), m), lerp((2.35, 1.75, 2.6), (3.4, 2.3, 7.4), m)),
        nozdry=(lerp((0.50, -0.45, -4.5), (1.15, 0.75, -8.6), m), lerp((0.25, 0.25, -1), (0.65, 0.3, -1), m), lerp((0.24, 0.18), (0.34, 0.26), m)),
        oko=(lerp((2.15, 0.35, -1.0), (2.15, 0.75, -1.6), m), lerp((0.26, 0.03, -1), (0.50, 0.06, -1), m)),
        oko_mira=lerp((1.72, 2.15), (1.45, 1.62), m), oko_natoceni=10 * m, oko_obraz=0, oko_dilku=30,
        lesky=((0.36, 0.42, 0.33, 16), (-0.34, -0.42, 0.15, 10)),
        usmev_uhel=lerp(30, 40, m), usmev_z=lerp(-3.4, -4.2, m), koutky=lerp(0.62, 0.70, m), koutky_vazne=0.25, usmev_sila=lerp(0.10, 0.14, m),
    )
    t.update(zmeny)
    return t


class Hlava:
    """Vsechny kusy hlavy v mistnich osach; presun do modelu dela `do(k)`."""

    def __init__(self, barvy, tvar, stred, mera, sklon, hrbet=None):
        self.b, self.t = barvy, tvar
        self.stred, self.mera, self.R, self.hrbet = np.array(stred, float), mera, otoceni(sklon), hrbet
        self.f = self._sdf()                  # cela hlava i s bradou, nerozriznuta
        self.f_oko = self._sdf(oboci=False)   # oko lezi na hlave BEZ oboci, takze ho shora zakryje
        self.f_celist = zrcadlo(spoj(1.0, koule(*tvar["celist"]), koule(*tvar["brada"])))  # v klidu vrchem vezi v cumaku
        self.tma = barvy.plna("tma")[0]
        self.sdf = presun(self.f, self.stred, self.R, mera)
        self.brisko = koule(*tvar["brisko"])

    def _sdf(self, oboci=True):
        t = self.t
        f = spoj(t["prechod"], koule(*t["lebka"]), koule(*t["tvar"]), koule(*t["cumak"]), koule(*t["spicka"]))
        if t["hrbolky"]:
            f = spoj(0.9, f, koule(*t["hrbolky"]))
        s = t["oboci"]
        if oboci and s > 0:
            f = spoj(0.8, f, koule(t["oboci_kde"], (1.8 * s + 0.4, 0.60 * s + 0.2, 1.45 * s + 0.4), otoceni(0, 28, t["oboci_sklon"])))
        return zrcadlo(f)

    def do(self, kusy):
        if isinstance(kusy, list):
            return [k.presun(self.stred, self.R, self.mera) for k in kusy]
        return kusy.presun(self.stred, self.R, self.mera)

    def bod(self, *p):
        return self.R @ (np.array(p, float) * self.mera) + self.stred

    def kuze(self, P, N, ao):
        s = 0.50 + 0.055 * P[:, 1] + 0.12 * N[:, 1] - 0.5 * (1 - ao)
        return self.b.kuze(s, brisko=-self.brisko(P), znak=self.hrbet(P, N) if self.hrbet else None)

    def lebka(self, cil):
        # patro: co v klidu zakryva celist, je tmave a ukaze se az pri otevreni
        delka = self.t["spicka"][0][2] - self.t["spicka"][1][2] - 1.5
        return sit(self.f, (-7, -6, min(-12, delka)), (7, 7, 7), cil, self.kuze, True, stin=self.f, vnitrek=(lambda P: self.f_celist(P) < -0.05, self.tma))

    def celist(self, cil, svetlost=0.65):
        barva = lambda P, N, ao: self.b.kuze(svetlost + 0.10 * N[:, 1], brisko=np.full(len(P), 5.0))
        delka = self.t["celist"][0][2] - self.t["celist"][1][2] - 1
        return sit(self.f_celist, (-5, -6, delka), (5, 0.5, 3), cil, barva, True, krok=0.17, vnitrek=(lambda P: self.f(P) < -0.05, self.tma))

    def oci(self):
        """Vrati { jmeno: kus } pro Eye, Shine a Lid, _L = zaporne x."""
        t, ven = self.t, {}
        sirka, vyska = t["oko_mira"]
        for s, p in ((-1, "L"), (1, "R")):
            z = v(s, 1, 1)
            od, smer, uhel = t["oko"][0] * z, t["oko"][1] * z, -s * t["oko_natoceni"]
            k, c, n, vp, na = oko(self.f_oko, od, smer, sirka, vyska, 0.42, lambda a, b: self.b.oko(t["oko_obraz"], a, b), natoceni=uhel, kruhu=3, dilku=t["oko_dilku"])
            ven["Eye_" + p] = k
            povrch = self.oko_sdf(k)
            ven["Shine_" + p] = dohromady([cocka(povrch, c + vp * x * sirka + na * y * vyska, n, sirka * r, 0.06, self.b.jedna("bila"), dilku=dil) for x, y, r, dil in t["lesky"]])
            vicko, *_ = oko(self.f_oko, od, smer, sirka * 1.10, vyska * 1.08, 0.50, lambda a, b: self.b.kuze(0.50 + 0.16 * b), kruhu=2, dilku=12, natoceni=uhel, zapust=0.05, posun=0.05)
            rasa = [c - n * 1.5 + vp * a * sirka + na * (-0.32 - 0.30 * (1 - a * a)) * vyska for a in np.linspace(-0.86, 0.86, 5)]
            rasa = paprsek(self.oko_sdf(vicko), np.array(rasa), np.tile(n, (5, 1)), 6)
            ven["Lid_" + p] = dohromady([vicko, trubka(np.column_stack([rasa, [0.05, 0.15, 0.18, 0.15, 0.05]]), 5, 3, self.b.jedna("rasa"), spodek=False)])
        return ven

    @staticmethod
    def oko_sdf(k):
        """Hruba vzdalenost k uz hotovemu oku: vazeny prumer rovin nejblizsich vrcholu."""
        def f(P):
            rozdil = P[:, None] - k.V[None]
            w = 1 / ((rozdil ** 2).sum(-1) + 0.02) ** 3
            return ((rozdil * k.N[None]).sum(-1) * w).sum(1) / w.sum(1)
        return f

    def usmev(self):
        """Lezi presne ve spare mezi cumakem a celisti, koutky se zvedaji. Samostatny dil Smile: pri otevrene tlame se schova."""
        t = self.t
        uhel, z0 = math.radians(t["usmev_uhel"]), t["usmev_z"]
        a = np.linspace(-1, 1, 15)
        sm = np.column_stack([np.sin(a * uhel), 0 * a, -np.cos(a * uhel)])
        ys = np.linspace(-0.6, -3.4, 60)
        d = np.array([self.f_celist(paprsek(self.f, np.tile(v(0, y, z0), (15, 1)), sm, 14)) for y in ys])
        spara = np.array([ys[np.argmax(d[:, k] < 0.02)] if (d[:, k] < 0.02).any() else ys[np.argmin(d[:, k])] for k in range(15)])
        if t["koutky"]:  # detsky usmev: oblouk
            y = spara[7] + 0.05 + t["koutky"] * np.abs(a) ** 2.0
        else:            # vazna tlama: drzi se spary
            y = np.polyval(np.polyfit(np.abs(a), spara, 2), np.abs(a)) + 0.05 + t["koutky_vazne"] * np.abs(a) ** 4
        body = paprsek(self.f, np.column_stack([0 * a, y, 0 * a + z0]), sm, 14)
        return cara(self.f, body, t["usmev_sila"], self.b.jedna("rasa"), n=12, stran=3, ven=0.01)

    def nozdry(self):
        od, sm, mira = self.t["nozdry"]
        return [oko(self.f, od * v(s, 1, 1), sm * v(s, 1, 1), *mira, 0.03, lambda a, b: self.b.plna("nozdra", len(a)), kruhu=1, dilku=8, posun=0.05, natoceni=s * 18)[0] for s in (-1, 1)]

    def tvare(self):
        return [skvrna(self.f, (3.2 * s, -1.75, -1.2), (0.95 * s, -0.1, -1), 0.95, 0.60, self.b.jedna("tvar"), -6 * s, dilku=14) for s in (-1, 1)]

    def roh(self, body, krouzky=3, n=9, stran=7):
        vrub = (lambda t: 1 + 0.07 * math.cos(t * krouzky * 2 * math.pi) * (1 - t)) if krouzky else None
        return oba(trubka(body, n, stran, self.b.roh, vrub=vrub, spodek=False))


def skvrna(f, od, smer, sirka, vyska, uv, natoceni=0.0, kruhu=1, dilku=12, posun=0.05):
    """Plocha skvrna (tvar, znak na kuzi) polozena na povrch."""
    return oko(f, od, smer, sirka, vyska, 0.0, lambda a, b: uv(a, b), kruhu=kruhu, dilku=dilku, posun=posun, natoceni=natoceni)[0]


def ton(vyska_nohou, H):
    """Spolecna svetlost kuze: u zeme tmava, nahore svetla. Diky ni na sebe dily barevne navazuji."""
    def f(P, N, ao):
        dole = np.clip(P[:, 1] / vyska_nohou, 0, 1)
        return 0.16 + 0.36 * dole ** 0.8 + 0.10 * np.clip((P[:, 1] - vyska_nohou) / H, 0, 1) + 0.13 * N[:, 1] - 0.40 * (1 - ao)
    return f


PRSTY = [(-1.15, 0.12), (0, -0.25), (1.15, 0.12)]


def noha_sdf(x, z, h, s, zadni):
    """Prava noha (x > 0). h = vyska kycle, s = tloustka. Vrati (sdf, x tlapky, z tlapky)."""
    if zadni:
        f = spoj(1.6 * s,
                 koule((x * 0.95, h * 0.90, z - 0.5 * s), (2.3 * s, max(h * 0.40, 2.4 * s), 3.3 * s), otoceni(-16)),
                 had([(x, h * 0.62, z - 0.9 * s, 1.75 * s), (x * 1.02, h * 0.34, z + 1.2 * s, 1.15 * s), (x * 1.02, 0.9 * s, z + 0.7 * s, 1.15 * s)], 8))
        z += 0.5 * s
    else:
        f = spoj(1.6 * s,
                 koule((x * 0.94, h * 0.98, z), (2.15 * s, max(h * 0.36, 2.2 * s), 2.7 * s), otoceni(8)),
                 had([(x, h * 0.7, z + 0.1 * s, 1.6 * s), (x * 1.02, h * 0.38, z + 0.45 * s, 1.15 * s), (x * 1.02, 0.9 * s, z, 1.15 * s)], 8))
    x *= 1.02
    f = spoj(1.0 * s, f, koule((x, 0.95 * s, z - 0.7 * s), (2.05 * s, 1.2 * s, 2.2 * s)))
    for dx, dz in PRSTY:
        f = spoj(0.45 * s, f, koule((x + dx * s, 0.72 * s, z + (-2.35 + dz) * s), (0.72 * s, 0.78 * s, 1.0 * s)))
    return zem(f), x, z


def noha(x, z, h, s, zadni, barvy, svetlost, cil, drap="drap"):
    """Jedna noha vpravo i s drapy; levou dela zrcadleni pri sestaveni."""
    f, x, z = noha_sdf(x, z, h, s, zadni)
    okoli = lambda P: np.minimum(f(P), P[:, 1] + 0.1)
    ven = [sit(f, (x - 4.2 * s, -0.3 * s, z - 5 * s), (x + 4.2 * s, h * 1.5 + s, z + 5 * s), cil,
               lambda P, N, ao: barvy.kuze(svetlost(P, N, ao)), stin=okoli, krok=max(9 * s, h * 1.5) / 52)]
    for dx, dz in PRSTY:
        o = v(x + dx * s, 0.62 * s, z + (-3.05 + dz) * s)
        ven.append(trubka([(*o, 0.40 * s), (o[0], o[1] + 0.02 * s, o[2] - 0.5 * s, 0.34 * s), (o[0], 0.14 * s, o[2] - 0.95 * s, 0.0)], 4, 5,
                          lambda t, b, P, N: barvy.prechod(drap, t, 0.8 + 0.2 * N[:, 1]), spodek=False))
    return ven


def kridlo(barvy, rameno, loket, zapesti, prsty, konec_loket, konec_telo, r, tl, ns=4, nt=5, stran=6, vyduti=0.10, vykroj=0.24, palec=1.0):
    """Prave kridlo: pazni kost, prsty ze zapesti a blany mezi nimi. prsty = [(prostredek, spicka), ...]
    vykroj < 0 = okraj vypoukly ven (zaoblene detske kridelko). Blany maji .mriz pro svitici zily."""
    kridelni = lambda t, s: barvy.prechod(barvy.kridla, 0.12 + 0.86 * t ** 1.15, 0.55 + 0.45 * np.sin(math.pi * s) ** 0.6)
    znak = lambda n: np.full(n, 9.0) if barvy.kosti_kridel else None
    kostni = lambda od, po: (lambda t, b, P, N: barvy.kuze(od + (po - od) * t + 0.14 * N[:, 1], znak=znak(len(t))))
    ven = [trubka([(*rameno, r * 1.25), (*loket, r * 1.05), (*zapesti, r * 1.0)], nt + 1, stran, kostni(0.45, 0.45), vztah=(0, 0, 1), spodek=False)]
    z = np.array(zapesti, float)
    ven.append(trubka([(*(z - v(0, 0.2 * r, 0)), r * 0.9), (*(z + v(0.15, 0.5, -0.35) * r), r * 1.0), (*(z + v(0.3, 1.4, -1.6) * r * palec), r * 0.62), (*(z + v(0.3, 2.3, -3.4) * r * palec), 0)], 5, 5,
                      lambda t, b, P, N: np.where((t < 0.3)[:, None], barvy.kuze(0.5 + 0.14 * N[:, 1], znak=znak(len(t))), barvy.prechod(barvy.rohy, 0.3 + 0.7 * t)), spodek=False))
    paprsky = []
    for a, b in prsty:
        ven.append(trubka([(*zapesti, r * 0.72), (*a, r * 0.5), (*b, r * 0.16)], nt + 1, 4, kostni(0.45, 0.75), vztah=(0, 0, 1), spodek=False))
        paprsky.append([zapesti, a, b])
    if konec_loket is not None:
        paprsky.append([loket, lerp(loket, konec_loket, 0.5), konec_loket])
    paprsky.append([rameno, lerp(rameno, konec_telo, 0.5), konec_telo])
    return ven + [blana(a, b, kridelni, ns, nt, vykroj, vyduti, tl) for a, b in zip(paprsky[:-1], paprsky[1:])]


def ocas(barvy, body, n, stran, hrbet=False):
    def barva(t, b, P, N):
        nahore = np.sin(b)
        return barvy.kuze(0.52 + 0.14 * N[:, 1] - 0.34 * t, brisko=(-nahore - 0.45) * 6, znak=(nahore - 0.35) * 4 if hrbet else None)
    return trubka(body, n, stran, barva, spodek=False)


def plamen_ocasu(barvy, kde, delka, sirka, n=8, stran=7, vic=True, r=None):
    """Zivy plamen na spicce ocasu: velky jazyk a mensi po stranach. r = polomer spicky ocasu, korinky se do ni vejdou."""
    k = np.array(kde, float)
    def jazyk(dolu, smer, d, s, po, prohnuti, tl, mene, vztah=(1, 0, 0)):
        koren, pata = k - v(0, delka * dolu, 0), 0.5
        if r:
            koren, pata = k + norm(v(*smer)) * (sirka * s * 0.22 - 0.8 * r), min(0.5, 1.9 * r / (sirka * s))
        return plamen(koren, smer, delka * d, sirka * s, barvy.ohen(0.24, po), prohnuti=prohnuti, tloustka=tl, n=n - mene, stran=stran - mene, vztah=vztah, pata=pata, plnost=2.0 + 2 * (0.5 - pata))
    ven = [jazyk(0.12, (0, 1, 0.30), 1.25, 0.92, 1.0, -0.34, 0.9, 0), jazyk(0.06, (0.05, 0.70, -0.85), 0.70, 0.62, 0.95, -0.30, 0.85, 1)]
    if vic:
        ven += [jazyk(0.06, (0.70 * s, 0.85, -0.1), 0.62, 0.58, 0.92, 0.28 * -s, 0.85, 1, (0, 0, 1)) for s in (-1, 1)]
    return ven


def cepel(barva, koren, smer, delka, sirka, prohnuti=0.2, tloustka=0.22, n=10, stran=6, vztah=(1, 0, 0), pata=0.35):
    """Plochy plamen ve tvaru cepele: uzky u korene, siroky v pulce, dlouha spicka."""
    return plamen(koren, smer, delka, sirka, barva, prohnuti=prohnuti, tloustka=tloustka, n=n, stran=stran, vztah=vztah, pata=pata, plnost=2.6)


def osten(barva, koren, smer, delka, sirka, zpet=0.25, n=4, stran=5, tloustka=0.7):
    """Rovny ostry osten."""
    k, s = np.array(koren, float), norm(np.array(smer, float))
    ohyb = v(0, 0, 1) * delka * zpet
    return trubka([(*(k - s * sirka * 0.4), sirka / 2), (*(k + s * delka * 0.5), sirka * 0.3), (*(k + s * delka + ohyb), 0)], n, stran, barva, sirka=tloustka, spodek=False)


def krystal(barva, koren, smer, delka, sirka, stran=5, natoceni=0.0):
    """Brouseny kamenny hrot s ostrymi hranami."""
    k, s = np.array(koren, float), norm(np.array(smer, float))
    a = norm(np.cross(s, v(math.cos(natoceni), 0.1, math.sin(natoceni))))
    r = sirka / 2
    body = np.array([(*(k - s * r), r * 0.8), (*(k + s * delka * 0.55), r), (*(k + s * delka), 0)])
    return trubka(np.vstack([body[0], body[1], body[2]]), 3, stran, barva, vztah=a, kruhy=[0, 0.5, 1], spodek=False).hrany()


def stit(f, od, smer, obrys, vyska, barva, nahoru=(0, 1, 0), zapust=0.6):
    """Kamenny plat polozeny na povrch. obrys = [(vpravo, nahoru), ...] kolem stredu; hrany jsou zkosene a ostre.
    barva(svetlost 0..1) -> UV; svetlost jde ze smeru plosky."""
    c = paprsek(f, np.array(od, float), np.array(smer, float))
    n = norm(gradient(f, c, 0.4))[0]
    c = c[0]
    na = norm(np.array(nahoru, float) - (np.array(nahoru, float) @ n) * n)
    vp = np.cross(na, n)
    o = np.array(obrys, float)
    k = len(o)
    def rada(mera, zvedni):
        P = c + np.outer(o[:, 0] * mera, vp) + np.outer(o[:, 1] * mera, na)
        return paprsek(f, P - n * vyska, np.tile(n, (k, 1)), 12) + n * zvedni
    V = np.vstack([rada(1.0, -zapust * vyska), rada(0.98, 0.45 * vyska), rada(0.55, vyska), [c + n * vyska * 1.12]])
    F = []
    for r in (0, 1):
        F += [(r * k + i, r * k + (i + 1) % k, (r + 1) * k + (i + 1) % k, (r + 1) * k + i) for i in range(k)]
    F += [(2 * k + i, 2 * k + (i + 1) % k, 3 * k) for i in range(k)]
    K = Kus(V, F, np.zeros((len(V), 2)))
    if K.N[3 * k] @ n < 0:
        K = Kus(V, [q[::-1] for q in F], K.uv)
    K = K.hrany()
    K.uv = barva(np.clip(0.42 + 0.40 * K.N[:, 1] - 0.18 * K.N[:, 2] + 0.10 * K.N[:, 0], 0, 1))
    return K


def trhlina(f, body, smer, r, barva, n=7):
    """Svitici prasklina: lomena cara. body = body uvnitr tela, smer = kam z nich jde paprsek na povrch."""
    b = np.array(body, float)
    b = np.column_stack([np.interp(np.linspace(0, len(b) - 1, n), range(len(b)), b[:, i]) for i in range(3)])
    P = paprsek(f, b, np.array(smer, float), 40)
    return trubka(np.column_stack([P, r * np.interp(np.linspace(0, 1, n), [0, 0.2, 0.6, 1], [0.3, 1, 0.9, 0])]), n, 3, barva, spodek=False)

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


def vyfot(cam, cesta, cil, odkud, sirka_zaberu=None, mm=70, cele=None):
    """cil, odkud ve hernich osach (celo -z). cele = objekty, ktere maji zabrat cely snimek (vzdalenost se dopocita)."""
    from mathutils import Vector
    naB = lambda a: Vector((a[0], -a[2], a[1]))
    cam.data.clip_end = 2000
    if sirka_zaberu:
        cam.data.type, cam.data.ortho_scale = "ORTHO", sirka_zaberu
    else:
        cam.data.type, cam.data.lens = "PERSP", mm
    cam.location = naB(odkud)
    cam.rotation_euler = (naB(cil) - naB(odkud)).to_track_quat("-Z", "Y").to_euler()
    if cele:
        bpy.context.view_layer.update()
        body = [c for o in cele for w in o.data.vertices for c in (o.matrix_world @ w.co)]
        misto, _ = cam.camera_fit_coords(bpy.context.evaluated_depsgraph_get(), body)
        cam.location = misto + (cam.location - naB(cil)).normalized() * (misto - naB(cil)).length * 0.07
    bpy.context.scene.render.filepath = cesta
    bpy.ops.render.render(write_still=True)


# ------------------------------------------------------------------ cely beh jednoho druhu

class Druh:
    """nazev + slozka vystupu + podoby { faze: funkce() -> { dil: (kloub nebo None, [kusy]) } }.
    mera { faze: study na jednotku navrhu }, krok { faze: StudsPets.KROK }."""

    def __init__(self, nazev, ven, jmena, podoby, mera, krok):
        self.nazev, self.ven, self.jmena, self.podoby, self.mera, self.krok = nazev, ven, jmena, podoby, mera, krok

    def soubor(self, faze, co=""):
        return os.path.join(self.ven, "%s_%d_%s%s" % (self.nazev, faze, self.jmena[faze], "_" + co if co else ""))


def postav(druh, faze, mat):
    sb = bpy.data.collections.new("%s_%d_%s" % (druh.nazev, faze, druh.jmena[faze]))
    bpy.context.scene.collection.children.link(sb)
    objekty = []
    for jmeno, (kloub, kusy) in druh.podoby[faze]().items():
        k = dohromady(kusy)
        for x in kusy:
            T = np.array([(g[0], g[i], g[i + 1]) for g in x.F for i in range(1, len(g) - 1)])
            zle = prevracene(x.V, T, x.N)
            if zle.any() and not jmeno.startswith("Wing"):  # u kridel jde jen o uzky zadni okraj, ten miri jinam nez normaly blan
                print("POZOR prevracene plochy", faze, jmeno, int(zle.sum()), x.V[T[zle]].mean(1).round(1).tolist()[:4])
        if kloub is None:  # oko, odlesk, vicko, usmev: pocatek uprostred, at se da splasknout
            kloub = (k.V.min(0) + k.V.max(0)) / 2
        dvojice = [(jmeno, k, np.array(kloub, float))]
        if jmeno.startswith(("Paw_", "Wing_")):  # Paw_FR, Wing_R, Wing_R_Glow: leva strana je zrcadlo
            vlevo = jmeno.replace("R_Glow", "L_Glow") if jmeno.endswith("_Glow") else jmeno[:-1] + "L"
            dvojice.append((vlevo, k.zrcadlo(), np.array(kloub, float) * v(-1, 1, 1)))
        for j, kus, bod in dvojice:
            objekty.append(objekt(j, kus, bod, druh.mera[faze], mat, sb))
    return sb, objekty


def rozmer(objekty):
    """Spodni a horni roh celeho modelu ve studech (herni osy)."""
    s, r = np.array([list(o["stred"]) for o in objekty]), np.array([list(o["velikost"]) for o in objekty])
    return (s - r / 2).min(0), (s + r / 2).max(0)


def spust(druh, paleta):
    """Argumenty za `--`: [bez-exportu] [faze=1,3] [snimky=vse|zadne|rada|siluety|detail|zepredu|zezadu|bok|hlava|mimika-1|pohyb-3]"""
    start = time.time()
    args = " ".join(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else ""
    ktere = [int(c) for c in args.split("faze=")[1].split()[0].split(",")] if "faze=" in args else list(druh.podoby)
    snimky = args.split("snimky=")[1].split()[0].split(",") if "snimky=" in args else ["vse"]
    mat = material(paleta.obraz)
    hotove, souhrn = {}, {}
    for f in ktere:
        sb, ob = postav(druh, f, mat)
        jm = [o.name.split(".")[0] for o in ob]
        hotove[f] = (sb, ob, jm)
        lo, hi = rozmer(ob)
        souhrn[druh.jmena[f]] = {"faze": f, "krok": druh.krok[f], "trojuhelniku": sum(o["troj"] for o in ob), "rozmer": [round(float(a), 3) for a in hi - lo],
                                 "dily": {j: {"pivot": list(o["pivot"]), "stred": list(o["stred"]), "velikost": list(o["velikost"]), "troj": o["troj"]} for j, o in zip(jm, ob)}}
        print("FAZE", f, druh.jmena[f], "trojuhelniku", souhrn[druh.jmena[f]]["trojuhelniku"], "rozmer", (hi - lo).round(2).tolist(), "dilu", len(ob), {j: o["troj"] for j, o in zip(jm, ob)}, "%.1fs" % (time.time() - start), flush=True)
    if "bez-exportu" not in args:
        for f, (sb, ob, jm) in hotove.items():
            for g, (_, jine, _) in hotove.items():  # Blender duplicitam pridava .001; kazdy soubor ma mit ciste nazvy
                for o in jine if g != f else []:
                    o.name = o.data.name = "_" + o.name
            for o, j in zip(ob, jm):
                o.name = o.data.name = j
            export(ob, druh.soubor(f))
        if len(hotove) == len(druh.podoby):
            with open(os.path.join(druh.ven, druh.nazev.lower() + "_dily.json"), "w", encoding="utf-8") as s:
                json.dump(souhrn, s, indent=1)
            for f, (sb, ob, jm) in hotove.items():
                for o, j in zip(ob, jm):
                    o.name = "%s.%s" % (druh.jmena[f], j)
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(druh.ven, druh.nazev + ".blend"), compress=True)
    snimkuj(druh, hotove, snimky)
    print("HOTOVO %.1fs" % (time.time() - start))


def _postav_vedle(hotove, mista, meritka, uhel):
    for f, (sb, ob, _) in hotove.items():
        e = bpy.data.objects.new("Otoc%d" % f, None)
        bpy.context.scene.collection.objects.link(e)
        for o in ob:
            o.parent = e
        e.location, e.scale, e.rotation_euler[2] = (-mista[f], 0, 0), [meritka[f]] * 3, math.radians(uhel)
    bpy.context.view_layer.update()


def siluety(druh, hotove, cam, cesta, uhel=-38, sirka=1700, vyska=560):
    """Vsechny podoby ve stejne vysce: nahore barevne, dole jako cerne siluety."""
    sc = bpy.context.scene
    meritka = {f: 1 / rozmer(ob)[1][1] for f, (_, ob, _) in hotove.items()}
    _postav_vedle(hotove, {f: 0 for f in hotove}, meritka, uhel)
    mista, x = {}, 0.0
    for f, (_, ob, _) in hotove.items():  # skutecna sirka po natoceni, at se podoby neprekryvaji
        X = -np.array([(o.matrix_world @ w.co).x for o in ob for w in o.data.vertices])
        mista[f] = x - X.min()
        x += X.max() - X.min() + 0.12
    for f, (_, ob, _) in hotove.items():
        ob[0].parent.location = (-mista[f], 0, 0)
    zaber = x - 0.12 + 0.24
    stred = -(x - 0.12) / 2
    cerna = bpy.data.materials.new("Cerna"); cerna.use_nodes = True
    cerna.node_tree.nodes.clear()
    e = cerna.node_tree.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (0, 0, 0, 1)
    cerna.node_tree.links.new(e.outputs[0], cerna.node_tree.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    sc.render.resolution_x, sc.render.resolution_y = sirka, vyska
    pod = bpy.data.objects["Podlaha"]
    casti = []
    svet = sc.world.node_tree.nodes["Background"]
    puvodni = svet.inputs[0].default_value[:], svet.inputs[1].default_value
    for i in (0, 1):
        pod.hide_render = True
        if i:
            bpy.context.view_layer.material_override = cerna
            svet.inputs[0].default_value, svet.inputs[1].default_value = (1, 1, 1, 1), 1
        vyfot(cam, cesta + ".%d.png" % i, (stred, 0.5, 0), (stred, 0.5 + 2, -20), zaber)
        im = bpy.data.images.load(cesta + ".%d.png" % i)
        casti.append(np.array(im.pixels[:]).reshape(vyska, sirka, 4))
        bpy.data.images.remove(im)
        os.remove(cesta + ".%d.png" % i)
    bpy.context.view_layer.material_override = None
    svet.inputs[0].default_value, svet.inputs[1].default_value = puvodni
    pod.hide_render = False
    im = bpy.data.images.new("Siluety", sirka, 2 * vyska)
    im.pixels = np.vstack([casti[1], casti[0]]).astype(np.float32).ravel()
    im.filepath_raw, im.file_format = cesta, "PNG"
    im.save()


def snimkuj(druh, hotove, snimky):
    for _, (_, ob, jm) in hotove.items():  # vicka jsou ve hre pruhledna, ukazou se jen pri mrknuti
        for o, j in zip(ob, jm):
            o.hide_render = j.startswith("Lid")
            if j.endswith("Glow"):
                o.data.materials.clear(); o.data.materials.append(neon())
    cam, sc, vse = platno(1600, 700), bpy.context.scene, "vse" in snimky
    def jen(f):
        for g, (sb, _, _) in hotove.items():
            sb.hide_render = f is not None and g != f
    def zpet():
        for _, (_, ob, _) in hotove.items():
            for o in ob:
                o.parent = None
        bpy.context.view_layer.update()
    if (vse or "rada" in snimky) and len(hotove) == len(druh.podoby):
        jen(None)
        mista, x = {}, 0.0
        roz = {f: rozmer(ob) for f, (_, ob, _) in hotove.items()}
        for f, (lo, hi) in roz.items():
            pul = 0.42 * (hi - lo)[0] + 0.14 * (hi - lo)[2]
            x += pul; mista[f] = x; x += pul + 0.25
        _postav_vedle(hotove, mista, {f: 1 for f in hotove}, -26)
        vrch = max(hi[1] for _, hi in roz.values())
        zaber = max(x + 0.6, (vrch + 1.6) * 1600 / 700)
        sc.render.resolution_x, sc.render.resolution_y = 1600, 700
        stred = -x / 2
        vyfot(cam, os.path.join(druh.ven, druh.nazev + "_faze.png"), (stred, vrch / 2, 0), (stred, vrch / 2 + 6.6, -60), zaber)
        zpet()
    if (vse or "siluety" in snimky) and len(hotove) == len(druh.podoby):
        jen(None)
        siluety(druh, hotove, cam, os.path.join(druh.ven, druh.nazev + "_siluety.png"))
        zpet()
    sc.render.resolution_x, sc.render.resolution_y = 1100, 1000
    pohledy = {"detail": (-0.62, 0.22, -1), "hlava": (-0.55, 0.1, -1), "zepredu": (0, 0.12, -1), "bok": (-1, 0.1, 0.0), "zezadu": (0.7, 0.45, 1)}
    for f, (_, ob, jm) in hotove.items():
        s = druh.krok[f]
        lo, hi = rozmer(ob)
        hlava = next(o for o, j in zip(ob, jm) if j == "Head")
        if "mimika-%d" % f in snimky:  # mrknuti a otevrena tlama jako v PohybMazlicka
            jen(f)
            for o, j in zip(ob, jm):
                o.hide_render = j[:3] in ("Eye", "Shi", "Smi")
                if j == "Beak":
                    o.location.z -= 0.55 * s
            c = np.array(hlava["stred"])
            d = np.array((-0.45, -0.05, -1)) * max(hlava["velikost"]) * 2.6
            vyfot(cam, druh.soubor(f, "mimika.png"), c, c + d, mm=85)
            for o, j in zip(ob, jm):
                o.hide_render = j.startswith("Lid")
                if j == "Beak":
                    o.location.z += 0.55 * s
        r = 0.5 * np.linalg.norm(hi - lo)
        cil = (lo + hi) / 2
        if "pohyb-%d" % f in snimky:  # zkouska kloubu: vsechno vychylene vic, nez kolik dela hra
            jen(f)
            bpy.context.view_layer.update()
            podle = dict(zip(jm, ob))
            for o, j in zip(ob, jm):  # tvar jde s hlavou, zare s nohou a kridlem
                rodic = hlava if j[:3] in ("Eye", "Shi", "Lid", "Bea", "Smi") else podle[j[:-5]] if j.endswith("_Glow") else None
                if rodic:
                    o.parent, o.matrix_parent_inverse = rodic, rodic.matrix_world.inverted()
            for o, j in zip(ob, jm):
                if o.parent:
                    continue
                x, y, z = {"Hea": (-10, 8, 14), "Tai": (0, 0, 18)}.get(j[:3], (0, 0, 0))
                if j.startswith("Wing"):
                    y = -22 if j.endswith("R") else 22
                if j.startswith("Paw"):
                    x = 24 if j in ("Paw_FR", "Paw_BL") else -24
                o.rotation_euler = [math.radians(a) for a in (x, y, z)]
            vyfot(cam, druh.soubor(f, "pohyb.png"), cil, cil + norm(v(-0.8, 0.2, -0.7)) * r * 4.6, mm=85)
            for o in ob:
                o.rotation_euler, o.parent = (0, 0, 0), None
        for p, smer in pohledy.items():
            if not ("%s-%d" % (p, f) in snimky or p in snimky or (vse and p in ("detail", "zepredu", "zezadu"))):
                continue
            jen(f)
            c, dal = cil, r * 4.3
            if p == "hlava":
                c, dal = np.array(hlava["stred"]), max(hlava["velikost"]) * 2.8
            vyfot(cam, druh.soubor(f, p + ".png"), c, c + norm(v(*smer)) * dal, mm=85, cele=None if p == "hlava" else ob)


def neon():
    """Nahrada materialu Neon jen pro snimky; do exportu jde spolecna paleta."""
    m = bpy.data.materials.get("Neon")
    if not m:
        m = bpy.data.materials.new("Neon"); m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (1, 0.45, 0.04, 1)
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (1, 0.42, 0.03, 1), 1.3
    return m
