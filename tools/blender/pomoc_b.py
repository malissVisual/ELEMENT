"""Pomocne tvary pro Magmawa, Frostnipa a Vapurra (navic k mazlici.py): malovane oko, stuha na povrchu, oblak pary,
elipsoid, brouseny krystal s prechodem, hora s kraterem. Souradnice stejne jako v mazlici.py."""
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
from mazlici import v

JMENA = {1: "Baby", 2: "Junior", 3: "Adult", 4: "Max"}
KROK = {1: 0.095, 2: 0.16, 3: 0.21, 4: 0.44}  # StudsPets.KROK


def slozka(jmeno):
    return os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "builds", "modely", jmeno))


def neon(barva, sila=1.3):
    """Barva svitu na snimcich (v mazlici je pevne oranzova). Do exportu nejde."""
    def f():
        m = bpy.data.materials.get("Neon")
        if not m:
            m = bpy.data.materials.new("Neon"); m.use_nodes = True
            b = m.node_tree.nodes["Principled BSDF"]
            b.inputs["Base Color"].default_value = b.inputs["Emission Color"].default_value = (*barva, 1)
            b.inputs["Emission Strength"].default_value = sila
        return m
    M.neon = f


def malba_oka(zorka, duha, svisle=1.0, obrys=0x1C0E1C):
    """svisle < 1 = pro uzke oko: duhovka zustane kulata a vicka ji oriznou."""
    def f(X, Y):
        r = np.sqrt(X ** 2 + Y ** 2)
        d = np.sqrt(X ** 2 + (Y * svisle) ** 2) / (0.86 if svisle == 1 else 0.70)
        C = np.broadcast_to(M._rgb(obrys), X.shape + (3,)).copy()
        barva = M._prechod(duha, np.clip((Y + 0.85) / 1.6, 0, 1))
        uvnitr = np.clip((0.86 - r) / 0.02, 0, 1)
        C = M._smichej(C, barva * (1 if svisle == 1 else 0.55), uvnitr)
        C = M._smichej(C, barva, uvnitr * np.clip((1 - d) / 0.04, 0, 1))
        C = M._smichej(C, barva * 0.62, np.clip((r - 0.76) / 0.05, 0, 1) * uvnitr)
        z = np.sqrt((X / zorka[0]) ** 2 + ((Y - 0.06) / zorka[1]) ** 2)
        return M._smichej(C, np.broadcast_to(M._rgb(obrys), C.shape), np.clip((1 - z) / 0.04, 0, 1))
    return f


def okoli(*sdf):
    """Co vsechno vrha stin do koutu, vcetne zeme."""
    def f(P):
        d = P[:, 1] + 0.1
        for g in sdf:
            d = np.minimum(d, g(P))
        return d
    return f


def oci_do(d, H):
    for j, k in H.oci().items():
        d[j] = (None, [H.do(k)])


def blok(f, g):
    """Uvnitr f (zaporne) a zaroven uvnitr g."""
    return lambda P: np.maximum(f(P), g(P))


def elipsoid(stred, r, barva, rot=None, kruhu=6, dilku=10):
    """Levna hladka kulicka (cumacek, kapka, pihy). barva(P, N) -> UV."""
    r = np.broadcast_to(np.array(r, float), 3)
    V = [(0, 1, 0)]
    for i in range(1, kruhu):
        a = math.pi * i / kruhu
        V += [(math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)) for b in np.linspace(0, 2 * math.pi, dilku, endpoint=False)]
    V = np.array(V + [(0, -1, 0)], float)
    q = lambda i, j: 1 + (i - 1) * dilku + j % dilku
    F = [(0, q(1, j + 1), q(1, j)) for j in range(dilku)]
    F += [(q(i, j), q(i, j + 1), q(i + 1, j + 1), q(i + 1, j)) for i in range(1, kruhu - 1) for j in range(dilku)]
    F += [(len(V) - 1, q(kruhu - 1, j), q(kruhu - 1, j + 1)) for j in range(dilku)]
    R = np.eye(3) if rot is None else rot
    P, N = V * r @ R.T + np.array(stred, float), M.norm(V / r) @ R.T
    return M.Kus(P, F, barva(P, N), N)


def stuha(f, body, sirky, barva, vyska=0.25, smer=None, n=10, sloupcu=4, zapust=0.12):
    """Vypouklý pas polozeny na povrch (lavovy potok, pruh srsti). body uvnitr tela + smer paprsku, nebo body
    u povrchu (smer None). sirky = [(t, pulka sirky), ...]. barva(t, q -1..1, P, N) -> UV."""
    p = M.krivka(body, n)
    P = M.paprsek(f, p, np.array(smer, float), 60) if smer is not None else M.na_povrch(f, p, 8)
    N = M.norm(M.gradient(f, P))
    T = M.norm(np.gradient(P, axis=0))
    S = M.norm(np.cross(T, N))
    t = np.linspace(0, 1, n)
    w = np.interp(t, [s[0] for s in sirky], [s[1] for s in sirky])
    q = np.linspace(-1, 1, sloupcu + 1)
    V = np.vstack([M.na_povrch(f, P + S * (w * x)[:, None], 4) for x in q])
    NV = M.norm(M.gradient(f, V))
    qq, tt = np.repeat(q, n), np.tile(t, len(q))
    kraj = np.minimum(1, np.tile(w, len(q)) / max(vyska * 1.5, 1e-6))
    V = V + NV * ((vyska + zapust) * np.sqrt(np.clip(1 - qq ** 2, 0, 1)) * kraj - zapust)[:, None]
    F = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(sloupcu) for i in range(n - 1)]
    k = M.Kus(V, F)
    if (k.N * NV).sum() < 0:
        k = M.Kus(V, [g[::-1] for g in F])
    k.uv = barva(tt, qq, k.V, k.N)
    return k


def oblak(koule, cil, barvy, jmeno="para", k=0.6, svetlost=0.95, posun=0.0, krok=None):
    """Chomac pary z kouli [(x, y, z, r), ...]: dole a v zahybech ruzovy stin, nahore bily."""
    q = np.array(koule, float)
    f = M.spoj(k, *[M.koule(a[:3], a[3]) for a in q]) if len(q) > 1 else M.koule(q[0][:3], q[0][3])
    lo, hi = (q[:, :3] - q[:, 3:]).min(0) - 0.5, (q[:, :3] + q[:, 3:]).max(0) + 0.5
    def barva(P, N, ao):
        t = 0.36 + 0.30 * N[:, 1] + 0.34 * (P[:, 1] - lo[1]) / (hi[1] - lo[1]) - 0.75 * (1 - ao) ** 1.5 + posun
        return barvy.prechod(jmeno, np.clip(t, 0, 1), svetlost)
    return M.sit(f, lo, hi, cil, barva, krok=krok or float((hi - lo).max()) / 40)


def krystal(barvy, koren, smer, delka, sirka, jmeno="krystal", stran=5, natoceni=0.0, sklon=0.0, od=0.0, po=1.0, spicka=0.62):
    """Brouseny krystal: tmava pata, svetla spicka, kazda ploska ma svuj odstin. sklon = ohnuti spicky dozadu."""
    k, s = np.array(koren, float), M.norm(np.array(smer, float))
    a = M.norm(np.cross(s, v(math.cos(natoceni), 0.1, math.sin(natoceni))))
    r = sirka / 2
    K = M.trubka(np.array([(*(k - s * r), r * 0.72), (*(k + s * delka * 0.30), r * 0.96), (*(k + s * delka * spicka + v(0, 0, sklon * 0.3)), r * 0.86), (*(k + s * delka + v(0, 0, sklon)), 0)]),
                 4, stran, lambda t, b, P, N: np.zeros((len(t), 2)), vztah=a, kruhy=[0, 0.333, 0.667, 1], spodek=False).hrany()
    t = np.zeros(len(K.V))
    i = 0
    for g in K.F:
        P = K.V[i:i + len(g)]
        t[i:i + len(g)] = ((P - k) @ s / delka).mean()
        i += len(g)
    n = K.N
    K.uv = barvy.prechod(jmeno, od + (po - od) * np.clip(t * 0.85 + 0.12 * n[:, 1] + 0.10 * n[:, 0] - 0.08 * n[:, 2], 0, 1), 0.95)
    return K


def hora(stred, profil, krater, vlny=0.0, pocet=7, faze=0.0, posun=0.0):
    """Sopka: profil [(y, polomer), ...] zdola nahoru, krater = (polomer, hloubka). Vrati (sdf, polomer(y))."""
    p = np.array(profil, float)
    hladky = M.krivka(np.column_stack([p, 0 * p]), 60)
    x0, z0 = stred
    y0, y1 = p[0, 0], p[-1, 0]
    R = lambda y: np.interp(y, hladky[:, 0], hladky[:, 1])

    def f(P):
        x, y, z = P[:, 0] - x0, P[:, 1], P[:, 2] - z0
        ro, u = np.hypot(x, z), np.arctan2(x, -z)
        r = R(y) * (1 + vlny * np.cos(pocet * u + faze) + vlny * 0.5 * np.cos((2 * pocet + 1) * u + 1.3 + 0.15 * y))
        return np.maximum((ro - r) * 0.72, y0 - y)
    telo = f
    strop = lambda P: P[:, 1] - y1
    def g(P):  # zaobleny okraj krateru
        a, b, k = telo(P), strop(P), krater[0] * 0.45
        h = np.maximum(k - np.abs(a - b), 0) / k
        return np.maximum(a, b) + h ** 3 * k / 6
    return M.uber(krater[0] * 0.35, g, M.koule((x0, y1 + 0.1 * krater[1], z0), (krater[0], krater[1], krater[0]))), R


def spust(nazev, ven, podoby, mera, paleta):
    M.spust(M.Druh(nazev, ven, JMENA, podoby, mera, KROK), paleta)


def vejir(paprsky, r0, r1, tl, cil, barva, k=1.0, koren=0.0):
    """Ploutev nebo ocasni lopata v mistni rovine xy (roste po +y): paprsky = [(uhel od y, delka), ...] spojene blanou.
    r0 / r1 = tloustka paprsku u korene / na konci, tl = zplosteni. barva(P, N, ao, vzdalenost 0..1)."""
    osy = []
    for u, l in paprsky:
        a = math.radians(u)
        s = v(math.sin(a), math.cos(a), 0)
        osy.append(M.had([(*(s * koren), r0), (*(s * l * 0.5), (r0 + r1) * 0.52), (*(s * l), r1)], 6))
    f0 = M.spoj(k, *osy) if len(osy) > 1 else osy[0]
    f = lambda P: f0(P * v(1, 1, 1 / tl)) * min(1, tl * 1.3)
    l = max(p[1] for p in paprsky) + r1 + 0.5
    x = max(abs(math.sin(math.radians(u))) * d for u, d in paprsky) + max(r0, r1) + 0.5
    dole = min(0, min(math.cos(math.radians(u)) * d for u, d in paprsky)) - r0 - 0.5
    return M.sit(f, (-x, dole, -r0 * tl - 0.4), (x, l, r0 * tl + 0.4), cil, lambda P, N, ao: barva(P, N, ao, np.hypot(P[:, 0], P[:, 1]) / l), krok=max(l, 2 * x) / 46)


def cumacek(H, B, mira, od=(0, -0.25, -3), smer=(0, 0.10, -1)):
    """Leskly nos a maly odlesk."""
    c = M.paprsek(H.f, v(*od), v(*smer))[0]
    a, b, h = mira
    return [elipsoid(c + v(0, 0.05, 0.02), (a, b, h), lambda P, N: B.plna("nozdra", len(P)), kruhu=5, dilku=10),
            elipsoid(c + v(-a * 0.32, b * 0.62, -h * 0.72), (a * 0.26, b * 0.20, h * 0.2), lambda P, N: B.plna("bila", len(P)), kruhu=3, dilku=6)]


def vousky(H, B, misto, delky, r=0.10, barva="bila"):
    ven = []
    for (y, dy), l in zip(misto, delky):
        c = M.paprsek(H.f, v(0.9, y, -4.4), v(1, 0.0, -0.9))[0]
        ven += M.oba(M.trubka([(*(c - v(0.2, 0, -0.2)), r), (*(c + v(0.62, dy * 0.4, -0.10) * l), r * 0.8), (*(c + v(1.0, dy, 0.22) * l), 0)], 5, 3, B.jedna(barva), spodek=False))
    return ven


def proud(body, pocet, strany=0.5, mensi=0.68, zaklad=0.0):
    """Koule pro oblak(): retez podel krivky [(x, y, z, r), ...] a z kazde vykukuje mensi kopecek, stridave do stran."""
    p = M.krivka(body, pocet)
    T = M.norm(np.gradient(p[:, :3], axis=0))
    ven = []
    for i, (q, t) in enumerate(zip(p, T)):
        a = M.norm(np.cross(t, v(0.2, 1, 0.1)))
        b = np.cross(a, t)
        u = zaklad + i * 2.4
        ven.append(tuple(q))
        if i < pocet - 1:
            ven.append((*(q[:3] + (a * math.cos(u) + b * math.sin(u)) * q[3] * strany + t * q[3] * 0.45), q[3] * mensi))
    return ven
