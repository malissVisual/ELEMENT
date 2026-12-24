"""Pomocne tvary pro Puddlefin, Mossback a Zephyrl nad knihovnou mazlici.py: ploutve, pera, stitky krunyre, stromy, ptaci nohy."""
import math
import os

import bpy
import numpy as np

import mazlici as M
from mazlici import norm, v

JMENA = {1: "Baby", 2: "Junior", 3: "Adult", 4: "Max"}
KROK = {1: 0.095, 2: 0.16, 3: 0.21, 4: 0.44}  # StudsPets.KROK


def slozka(druh):
    ven = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "builds", "modely", druh))
    os.makedirs(ven, exist_ok=True)
    return ven


def spust(nazev, paleta, podoby, mera, zare):
    """paleta() se vola az po vycisteni sceny. zare = (r, g, b) sviticich dilu na snimcich (ve hre material Neon)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    p = paleta()
    m = bpy.data.materials.new("Neon")  # M.neon() vezme hotovy material tohoto jmena
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*zare, 1)
    b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = (*zare, 1), 0.9
    m.use_fake_user = True
    ven = slozka(nazev.lower())
    M.spust(M.Druh(nazev, ven, JMENA, {f: (lambda g=g: g(p)) for f, g in podoby.items()}, mera, KROK), p)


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


def vrch(f, x, y, z, smer=(0, 1, 0), hloub=0.0):
    """Bod na povrchu nad (x, y, z), zapusteny o hloub."""
    s = norm(v(*smer))
    return M.paprsek(f, v(x, y, z), s, 60)[0] - s * hloub


def odrizni(k, f, h):
    """Zahodi plochy, ktere jsou cele schovane hloubeji nez h uvnitr f (spodek mechu v krunyri, zada pod krunyrem)."""
    d = f(k.V)
    F = [g for g in k.F if max(d[i] for i in g) > -h]
    pouzite = np.unique([i for g in F for i in g])
    kam = np.full(len(k.V), -1)
    kam[pouzite] = np.arange(len(pouzite))
    return M.Kus(k.V[pouzite], [tuple(kam[i] for i in g) for g in F], k.uv[pouzite], k.N[pouzite])


# ------------------------------------------------------------------ ploutve

def paprsky(koren, u, w, uhly, delky, ohyb=(0, 0, 0), roztec=0.0):
    """Vejir z jednoho mista: uhel 0 = smer u, kladny k w. ohyb = kam se spicky prohnou (nasobek delky)."""
    k, u, w, o = v(*koren), norm(v(*u)), norm(v(*w)), v(*ohyb)
    ven = []
    for a, l in zip(uhly, delky):
        s = u * math.cos(math.radians(a)) + w * math.sin(math.radians(a))
        z = k + w * roztec * math.sin(math.radians(a))
        ven.append([z, z + s * l * 0.55 + o * l * 0.22, z + s * l + o * l])
    return ven


def ploutev(B, pruh, rays, r=0.3, tl=0.3, vykroj=0.18, ns=2, nt=4, od=0.05, po=1.0, kost_tma=0.28):
    """Ploutev jako jedna uzavrena plocha: paprsky (kazdy [koren, prostredek, spicka]) jsou oble zebra tloustky r, mezi nimi
    je tenka blana tl. Okraje se sbihaji do nuly, takze nikde neni skvira. vykroj < 0 = zaobleny okraj. Vrati [Kus]."""
    m = len(rays)
    K = np.array([M.krivka([np.array(p, float) for p in q], 40) for q in rays])  # [paprsek, 40, 3]
    t = np.linspace(0, 1, nt + 1)
    sloupce, sila, zebro = [], [], []

    def bod(i, u):  # bod na paprsku i ve vzdalenosti u
        x = np.clip(u, 0, 1.0) * 39
        q = np.minimum(x.astype(int), 38)
        zbytek = (u * 39 - q)[:, None]
        return K[i][q] + (K[i][q + 1] - K[i][q]) * zbytek
    tenci = np.clip((1 - t) * 3.0, 0, 1) ** 0.6 * (1 - 0.55 * t)
    for i in range(m - 1):
        for j in range(ns):
            s = j / ns
            u = t * (1 - vykroj * math.sin(math.pi * s) ** 0.8)
            sloupce.append(bod(i, u) * (1 - s) + bod(i + 1, u) * s)
            sila.append((r if j == 0 else tl / 2) * tenci)
            zebro.append(1.0 if j == 0 else 0.0)
    sloupce.append(bod(m - 1, t)); sila.append(r * tenci); zebro.append(1.0)
    # hrana krajnich paprsku
    for konec in (0, -1):
        c, d = sloupce[konec], sloupce[1 if konec == 0 else -2]
        osa = norm(np.gradient(c, axis=0))
        ven = c - d
        ven = norm(ven - (ven * osa).sum(1)[:, None] * osa)
        if np.linalg.norm(c[0] - d[0]) < 1e-3:
            ven[0] = ven[1]
        novy = c + ven * (r * 0.9 * tenci)[:, None]
        if konec == 0:
            sloupce.insert(0, novy); sila.insert(0, 0 * t); zebro.insert(0, 1.0)
        else:
            sloupce.append(novy); sila.append(0 * t); zebro.append(1.0)
    G, S = np.stack(sloupce, 1), np.stack(sila, 1)  # [nt + 1, sloupcu, 3]
    n = G.shape[1]
    N = norm(np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)))
    N[0] = N[1]
    F = [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1) for i in range(nt) for j in range(n - 1)]
    T, Z = np.repeat(t[:, None], n, 1).ravel(), np.tile(np.array(zebro), nt + 1)
    ven = []
    for z in (1, -1):
        V = (G + N * (z * S)[..., None]).reshape(-1, 3)
        k = M.Kus(V, F if z > 0 else [f[::-1] for f in F])
        k.N = norm(k.N + 0.25 * z * N.reshape(-1, 3))
        k.uv = B.prechod(pruh, od + (po - od) * T ** 1.1 * (1 - 0.14 * Z), 0.98 - kost_tma * Z * (1 - 0.5 * T) - 0.10 * (1 - T))
        ven.append(k)
    return [M.dohromady(ven)]


# ------------------------------------------------------------------ pera

def pero(barva, koren, smer, delka, sirka, lic=(0, 1, 0), prohnuti=0.08, tl=0.26, n=6, stran=4, spicka=0.3, pata=0.45):
    """Hladke ploche pero s kulatou spickou. lic = kam miri plocha pera, prohnuti = jak se spicka zveda k lici."""
    k, s = np.array(koren, float), norm(np.array(smer, float))
    l = np.array(lic, float)
    l = norm(l - (l @ s) * s)
    moc = float(np.clip(0.50 + (0.30 - spicka) * 1.7, 0.45, 0.95))  # 0.5 = kulaty konec, 0.95 = spicka
    body = []
    for t in np.linspace(0, 1, 41):
        r = np.interp(t, [0, 0.35, 0.62], [pata, 0.88, 1.0]) if t < 0.62 else max(1 - (t - 0.62) / 0.38, 0) ** moc
        body.append((*(k + s * delka * t + l * prohnuti * delka * t * t), sirka / 2 * r))
    kruhy = {4: [0, 0.5, 0.86, 1], 5: [0, 0.34, 0.68, 0.90, 1], 6: [0, 0.32, 0.62, 0.84, 0.95, 1], 7: [0, 0.22, 0.44, 0.66, 0.85, 0.955, 1]}[n]
    return M.trubka(body, n, stran, barva, sirka=1.0, vyska=tl, vztah=np.cross(l, s), kruhy=kruhy, spodek=False)


def pruh(B, jmeno, od=0.0, po=1.0, sv=0.72, mocnina=1.0):
    """Barva podel pera nebo trubky."""
    return lambda t, b, P, N: B.prechod(jmeno, od + (po - od) * t ** mocnina, sv + (0.98 - sv) * N[:, 1])


# ------------------------------------------------------------------ hladke platy

def _zaobli(o, n=1):
    o = np.array(o, float)
    for _ in range(n):  # Chaikin
        a, b = o, np.roll(o, -1, 0)
        o = np.stack([0.78 * a + 0.22 * b, 0.22 * a + 0.78 * b], 1).reshape(-1, 2)
    return o


def polstar(f, od, smer, obrys, vyska, barva, nahoru=(0, 1, 0), zapust=0.6, zaobleni=1, kruhy=((1.0, -1), (0.95, 0.55), (0.6, 0.95))):
    """Oblouckovy stitek (krunyr, supina, kamen) polozeny na povrch. barva(q, N) -> UV; q = 1 na kraji, 0 uprostred."""
    c = M.paprsek(f, np.array(od, float), np.array(smer, float), 60)
    n = norm(M.gradient(f, c, 0.4))[0]
    c = c[0]
    na = norm(np.array(nahoru, float) - (np.array(nahoru, float) @ n) * n)
    vp = np.cross(na, n)
    o = _zaobli(obrys, zaobleni)
    if ((o[:, 0] * np.roll(o[:, 1], -1)) - (o[:, 1] * np.roll(o[:, 0], -1))).sum() < 0:
        o = o[::-1]
    k = len(o)
    V, q = [], []
    for m, h in kruhy:
        P = c + np.outer(o[:, 0] * m, vp) + np.outer(o[:, 1] * m, na)
        V.append(M.paprsek(f, P - n * vyska, np.tile(n, (k, 1)), 14) + n * (h * vyska if h > 0 else -zapust * vyska))
        q += [m] * k
    V = np.vstack([*V, [c + n * vyska * 1.05]])
    q = np.array(q + [0.0])
    F = [(r * k + i, r * k + (i + 1) % k, (r + 1) * k + (i + 1) % k, (r + 1) * k + i) for r in range(len(kruhy) - 1) for i in range(k)]
    z = (len(kruhy) - 1) * k
    F += [(z + i, z + (i + 1) % k, z + k) for i in range(k)]
    K = M.Kus(V, F, np.zeros((len(V), 2)))
    if K.N[-1] @ n < 0:
        K = M.Kus(V, [g[::-1] for g in F], K.uv)
    K.uv = barva(q, K.N)
    return K


def ovalek(a, b, n=6, posun=0.0):
    return [(a * math.cos(u + posun), b * math.sin(u + posun)) for u in np.linspace(0, 2 * math.pi, n, endpoint=False)]


# ------------------------------------------------------------------ les

def smrk(B, kde, vyska, sirka, pruh_listi, pater=3, stran=7, kmen="kura", naklon=(0, 0)):
    k, os = v(*kde), norm(v(naklon[0], 1, naklon[1]))
    ven = [M.trubka([(*(k - os * vyska * 0.10), sirka * 0.13), (*(k + os * vyska * 0.35), sirka * 0.10)], 2, 5, pruh(B, kmen, 0.3, 0.7), spodek=False)]
    for i in range(pater):
        q = i / pater
        dole, r, h = 0.16 + 0.62 * q, sirka / 2 * (1 - 0.62 * q), 0.44 - 0.08 * q
        z = k + os * vyska * dole
        t = [(*(z + os * vyska * 0.05), r * 0.30), (*(z - os * vyska * 0.015), r * 0.96), (*(z + os * vyska * 0.05), r * 0.86), (*(z + os * vyska * h * 0.55), r * 0.36), (*(z + os * vyska * h), 0)]
        ven.append(kuzel(t, stran, lambda t, N, q=q: B.prechod(pruh_listi, 0.10 + 0.30 * q + 0.42 * t + 0.16 * N[:, 1], 0.8 + 0.2 * N[:, 1])))
    return ven


def kuzel(kruhy, stran, barva):
    """Rotacni teleso bez vyhlazovani krivkou: kruhy = [(x, y, z, r), ...], posledni r = 0 je spicka. barva(t, N) -> UV."""
    p = np.array(kruhy, float)
    os = norm(p[-1, :3] - p[0, :3])
    a = norm(np.cross(os, v(0.2, 0.1, 1)))
    b = np.cross(os, a)
    V, F, t = [], [], []
    for i, q in enumerate(p[:-1]):
        for u in np.linspace(0, 2 * math.pi, stran, endpoint=False):
            V.append(q[:3] + (a * math.cos(u) + b * math.sin(u)) * q[3]); t.append(i / (len(p) - 1))
    V.append(p[-1, :3]); t.append(1)
    for i in range(len(p) - 2):
        for j in range(stran):
            F.append((i * stran + j, i * stran + (j + 1) % stran, (i + 1) * stran + (j + 1) % stran, (i + 1) * stran + j))
    z = (len(p) - 2) * stran
    F += [(z + j, z + (j + 1) % stran, len(V) - 1) for j in range(stran)]
    K = M.Kus(V, F)
    if (K.N[z:z + stran] @ (a * 0 + os)).mean() < -0.2 or K.N[-1] @ os < 0:
        K = M.Kus(V, [g[::-1] for g in F])
    K.uv = barva(np.array(t), K.N)
    return K


def koruna(B, kde, kulicky, k, cil, pruh_listi, od=0.12, po=0.95, spojeni=1.6):
    """Nadychana koruna listnateho stromu nebo ker: kulicky = [(x, y, z, r), ...] v nasobcich k."""
    c = v(*kde)
    K = np.array(kulicky, float) * k
    f = M.spoj(spojeni * k, *[M.koule(c + q[:3], (q[3], q[3] * 0.86, q[3])) for q in K])
    lo, hi = (c + K[:, :3] - K[:, 3:]).min(0) - 0.6 * k, (c + K[:, :3] + K[:, 3:]).max(0) + 0.6 * k
    vys = hi[1] - lo[1]
    return M.sit(f, lo, hi, cil, lambda P, N, ao: B.prechod(pruh_listi, od + (po - od) * np.clip((P[:, 1] - lo[1]) / vys * 0.62 + 0.30 * N[:, 1] + 0.12 - 0.35 * (1 - ao), 0, 1), 0.92), krok=float((hi - lo).max()) / 34)


def list_(B, koren, smer, delka, sirka, pruh_listi="list", lic=(0, 0, -1), od=0.35, po=1.0, prohnuti=-0.25, n=6, stran=6):
    return pero(pruh(B, pruh_listi, od, po), koren, smer, delka, sirka, lic=lic, prohnuti=prohnuti, tl=0.30, n=n, stran=stran, spicka=0.05, pata=0.25)


# ------------------------------------------------------------------ ptaci noha

def ptaci_noha(B, kycel, kotnik, s, stehno, cil, svetlost, pruh_nohy="zobak", drap="drap", prst=3.2, rozpeti=32, stran=6, kalhoty=1.0):
    """Prava noha ptaka: operene stehno (barva kuze), hladky behak a ctyri prsty s drapy. kotnik = (x, z) na zemi."""
    k = v(*kycel)
    x, z = kotnik
    pata = v(x, 0.95 * s, z)
    st = v(*stehno[:3])
    f = M.had([(*k, stehno[3]), (*M.lerp(k, st, 0.55), stehno[3] * 0.92 * kalhoty), (*st, s * 1.25)], 8)
    lo, hi = np.minimum(k, st) - stehno[3] * 1.4, np.maximum(k, st) + stehno[3] * 1.4
    ven = [M.sit(f, lo, hi, cil, lambda P, N, ao: B.kuze(svetlost(P, N, ao)), stin=f)]
    noh = lambda od, po: (lambda t, b, P, N: B.prechod(pruh_nohy, od + (po - od) * t, 0.72 + 0.28 * N[:, 1]))
    ven.append(M.trubka([(*(st + v(0, 0.8 * s, 0)), s * 0.95), (*M.lerp(st, pata, 0.5), s * 0.72), (*pata, s * 0.95)], 5, stran, noh(0.55, 0.45), spodek=False))
    for a, l in ((0, 1.0), (rozpeti, 0.88), (-rozpeti, 0.88), (180, 0.62)):
        u = v(math.sin(math.radians(a)), 0, -math.cos(math.radians(a)))
        d = prst * s * l
        p = pata * v(1, 0, 1)
        ven.append(M.trubka([(*(p + v(0, 0.95 * s, 0)), s * 0.80), (*(p + u * d * 0.5 + v(0, 0.80 * s, 0)), s * 0.70), (*(p + u * d + v(0, 0.62 * s, 0)), s * 0.60)], 4, stran, noh(0.45, 0.75), spodek=False))
        ven.append(M.trubka([(*(p + u * d * 0.97 + v(0, 0.66 * s, 0)), s * 0.42), (*(p + u * (d + 0.55 * s) + v(0, 0.60 * s, 0)), s * 0.32), (*(p + u * (d + 1.15 * s) + v(0, 0.12 * s, 0)), 0)], 4, 5, pruh(B, drap, 0.1, 1), spodek=False))
    return ven


# ------------------------------------------------------------------ ptaci kridla, ocas a zobak

def _mezi(seznam, t):
    s = np.array(seznam, float)
    x = np.clip(t, 0, 1) * (len(s) - 1)
    i = min(int(x), len(s) - 2) if len(s) > 1 else 0
    return s[i] * (1 - (x - i)) + s[i + 1] * (x - i) if len(s) > 1 else s[0]


def kridlo_per(B, kost, smery, lic, vrstvy, barva_kosti, n_kost=6, stran=6, vyska_kosti=0.7):
    """Prave kridlo z hladkych per. kost = [(x, y, z, r), ...] od ramene ke spicce, smery = smery per od tela ke spicce.
    vrstvy = [dict(n, od, po, delky, sirka, pruh, tl, ...)], od nejdelsich letek po kratka kryci pera navrchu."""
    K = M.krivka([np.array(q, float) for q in kost], 60)
    ven = [M.trubka(K[::59 // (n_kost - 1)], n_kost, stran, barva_kosti, sirka=vyska_kosti, vztah=lic, spodek=False)]
    lic = norm(v(*lic))
    for w in vrstvy:
        for i in range(w["n"]):
            q = i / max(w["n"] - 1, 1)
            t = w["od"] + (w["po"] - w["od"]) * q
            k = K[int(t * 59)]
            s = norm(_mezi(smery, t) + v(0, 0, 0))
            l = float(_mezi([[d] for d in w["delky"]], q)[0])
            b = float(_mezi([[d] for d in w["sirka"]], q)[0])
            k3 = k[:3] - s * k[3] * w.get("nazad", 0.3) + lic * (w.get("posun", 0.0) + (0.10 if i % 2 else -0.10) * b)
            ven.append(pero(pruh(B, w["pruh"], w.get("b_od", 0), w.get("b_po", 1), 0.70, w.get("moc", 1.0)), k3, s, l, b, lic=lic, prohnuti=w.get("prohnuti", 0.05), tl=w.get("tl", 0.20), n=w.get("seg", 5), stran=w.get("stran", 4), spicka=w.get("spicka", 0.30), pata=0.5))
    return ven


def zobak(B, H, vrch_, spodek, cil=(130, 90), pruh_z="zobak", cara_=None, nozdra=None):
    """Zobak v mistnich osach hlavy. vrch_, spodek = [(x, y, z, r), ...]. Vrati (kusy hlavy, celist, usmev)."""
    fv, fs = M.had(vrch_, 10), M.had(spodek, 8)
    def kus(f, body, cil, svet, k):
        P = np.array(body, float)
        lo, hi = (P[:, :3] - P[:, 3:]).min(0) - 0.4, (P[:, :3] + P[:, 3:]).max(0) + 0.4
        dal = hi[2] - lo[2]
        return M.sit(f, lo, hi, cil, lambda P, N, ao: B.prechod(pruh_z, svet + 0.24 * N[:, 1] - 0.10 * (P[:, 2] - lo[2]) / dal, 0.92), True, krok=float((hi - lo).max()) / 34)
    horni, dolni = kus(fv, vrch_, cil[0], 0.66, 1), kus(fs, spodek, cil[1], 0.40, 1)
    hl = [horni]
    if nozdra:
        for s in (-1, 1):
            hl.append(M.oko(fv, (0, nozdra[0], nozdra[1]), (s, 0.45, -0.15), nozdra[2], nozdra[2] * 0.62, 0.02, lambda a, b: B.plna("nozdra", len(a)), kruhu=1, dilku=7, posun=0.04, natoceni=s * 10)[0])
    usmev = None
    if cara_:
        y0, zvih, uhel, z0, sila = cara_
        vse = lambda P: np.minimum(np.minimum(fv(P), fs(P)), H.f(P))
        a = np.linspace(-1, 1, 17)
        u = a * math.radians(uhel)
        body = M.paprsek(vse, np.column_stack([0 * a, y0 + zvih * np.abs(a) ** 2.2, 0 * a + z0]), np.column_stack([np.sin(u), 0 * a, -np.cos(u)]), 16)
        usmev = M.cara(vse, body, sila, B.jedna("rasa"), n=15, stran=3, ven=0.01)
    return hl, dolni, usmev


# ------------------------------------------------------------------ zelvi krunyr

class Krunyr:
    """Kopule krunyre v mistnich osach (stred v rovine lemu, y nahoru); do(k) ji i s porostem posadi na zada."""

    def __init__(self, B, r, posun, sklon=0, pruh_="krunyr"):
        self.B, self.r, self.posun, self.R, self.pruh = B, np.array(r, float), v(*posun), M.otoceni(sklon), pruh_
        e = M.koule((0, 0, 0), r)
        dno = -0.16 * r[1]
        k = 0.25 * r[1]

        def f(P):
            a, b = e(P), dno - P[:, 1]
            h = np.maximum(k - np.abs(a - b), 0) / k
            return np.maximum(a, b) + h * h * h * k / 6
        self.f = f
        self.sdf = M.presun(f, self.posun, self.R)

    def do(self, kusy):
        return [k.presun(self.posun, self.R) for k in kusy]

    def bod(self, *p):
        return self.R @ v(*p) + self.posun

    def kopule(self, cil, od=0.12, po=0.45):
        r = self.r
        return M.sit(self.f, -r * v(1.08, 0.3, 1.08), r * 1.08, cil, lambda P, N, ao: self.B.prechod(self.pruh, od + (po - od) * np.clip(P[:, 1] / r[1], 0, 1) + 0.10 * N[:, 1], 0.9), True, krok=float(r.max()) / 22)

    def lem(self, tl, n=25, vlny=0, presah=0.99, pruh_="lem", stran=5):
        """Uzavreny prstenec bez spoje, vlny = pocet jemnych vroubku."""
        u = np.linspace(0, 2 * math.pi, n, endpoint=False)
        w = np.linspace(0, 2 * math.pi, stran, endpoint=False)
        V, F, vln = [], [], []
        for a in u:
            c = v(math.cos(a) * self.r[0] * presah, -0.02 * self.r[1], math.sin(a) * self.r[2] * presah)
            ven = norm(v(math.cos(a) / self.r[0], 0, math.sin(a) / self.r[2]))
            k = math.cos(a * vlny) if vlny else 0.0
            for b in w:
                V.append(c + (ven * math.cos(b) + v(0, 0.8, 0) * math.sin(b)) * tl * (1 + 0.10 * k)); vln.append(k)
        for i in range(n):
            for j in range(stran):
                i2, j2 = (i + 1) % n, (j + 1) % stran
                F.append((i * stran + j, i * stran + j2, i2 * stran + j2, i2 * stran + j))
        K = M.Kus(V, F)
        K.uv = self.B.prechod(pruh_, 0.45 + 0.35 * K.N[:, 1] + 0.12 * np.array(vln), 0.92)
        return K

    def stitky(self, rada, vyska, od=0.95, po=0.30, zaobleni=1, kruhy=((1.0, -1), (0.93, 0.6), (0.55, 0.95))):
        """rada = [(azimut, vyska nad obzorem, sirka, delka, rohu), ...]; azimut 0 = dozadu, 180 = k hlave."""
        ven = []
        for az, el, a, b, rohu in rada:
            a_, e_ = math.radians(az), math.radians(el)
            s = v(math.sin(a_) * math.cos(e_), math.sin(e_), math.cos(a_) * math.cos(e_)) * self.r
            ven.append(polstar(self.f, (0, 0, 0), s, ovalek(a, b, rohu, math.pi / rohu if rohu != 6 else 0), vyska, lambda q, N: self.B.prechod(self.pruh, od + (po - od) * q ** 1.5 + 0.12 * N[:, 1], 0.95),
                               nahoru=(0, 1, 0) if el < 80 else (0, 0, -1), zaobleni=zaobleni, kruhy=kruhy))
        return ven

    def mech(self, vyska, hrana, vlny, cil, tl, pruh_="mech", posun=(0, 0)):
        """Mechova cepice stekajici po krunyri: hrana = vyska okraje (nasobek), vlny = [(pocet, rozkmit, faze), ...]."""
        r = self.r

        def f(P):
            a = self.f(P) - tl
            th = np.arctan2((P[:, 0] - posun[0]) / r[0], (P[:, 2] - posun[1]) / r[2])
            y = hrana * r[1] + sum(k * r[1] * np.sin(n * th + fa) for n, k, fa in vlny)
            b = (y - P[:, 1]) * 0.75
            k = 2.2 * tl
            h = np.maximum(k - np.abs(a - b), 0) / k
            return np.maximum(a, b) + h * h * h * k / 6
        self.f_mech = f
        k = M.sit(f, v(-r[0], -0.1 * r[1], -r[2]) * 1.1, r * 1.12 + tl, cil, lambda P, N, ao: self.B.prechod(pruh_, 0.30 + 0.45 * N[:, 1] + 0.18 * np.clip(P[:, 1] / r[1], 0, 1), 0.95), krok=float(r.max()) / 24)
        return odrizni(k, self.f, 0.5 * tl)

    def povrch(self, x, z, hloub=0.0):
        """Bod na kopuli nad (x, z) v mistnich osach."""
        return M.paprsek(self.f, v(x, 0, z), v(0, 1, 0), 60)[0] - v(0, hloub, 0)


def trs(B, kde, smer, l, n=4, barva="zare", tlusty=0.17, rozklon=0.42):
    """Trs brousenych krystalu: rovny hranol se sikmou spickou."""
    k, s = v(*kde), norm(v(*smer))
    a = norm(np.cross(s, v(0.2, 0.3, 1)))
    b = np.cross(s, a)
    uv = lambda t, N: B.plna(barva, len(t))
    ven = []
    for i in range(n):
        u = 2 * math.pi * i / max(n - 1, 1) + 0.6
        do = (a * math.cos(u) + b * math.sin(u)) * (i > 0)
        sm, d, c = norm(s + rozklon * do), l * (1 if i == 0 else 0.66 - 0.10 * (i % 2)), k + do * l * 0.15
        q = l * tlusty * (1 if i == 0 else 0.72)
        ven.append(kuzel([(*(c - sm * q), q * 0.75), (*(c + sm * d * 0.70), q), (*(c + sm * d), 0)], 5, uv).hrany())
    return ven


def kvet(B, kde, smer, r, barva="kvet", platku=5):
    k, n = v(*kde), norm(v(*smer))
    a = norm(np.cross(n, v(0.3, 0.2, 1)))
    b = np.cross(n, a)
    ven = []
    for u in np.linspace(0, 2 * math.pi, platku, endpoint=False):
        s = a * math.cos(u) + b * math.sin(u)
        ven.append(pero(lambda t, w, P, N: B.plna(barva, len(t)), k, s + n * 0.25, r, r * 1.05, lic=n, prohnuti=0.15, tl=0.3, n=4, stran=4))
    return ven + [M.sit(M.koule(k + n * r * 0.12, r * 0.34), k - r, k + r, 40, lambda P, N, ao: B.plna("zluta", len(P)), krok=r * 0.12)]


def houba(B, kde, vyska, r, barva="kvet"):
    k = v(*kde)
    return [M.trubka([(*(k - v(0, vyska * 0.2, 0)), r * 0.36), (*(k + v(0, vyska * 0.75, 0)), r * 0.30)], 2, 5, pruh(B, "lem", 0.7, 0.9), spodek=False),
            kuzel([(*(k + v(0, vyska * 0.72, 0)), r * 0.3), (*(k + v(0, vyska * 0.60, 0)), r), (*(k + v(0, vyska * 0.85, 0)), r * 0.86), (*(k + v(0, vyska * 1.05, 0)), r * 0.45), (*(k + v(0, vyska * 1.12, 0)), 0)], 8, lambda t, N: B.plna(barva, len(t)))]
