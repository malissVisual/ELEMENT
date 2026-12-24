"""Pomocnici pro chlupate druhy (Voltail, Bloomtail, Dunerake): usi, listy a chomace, klikate blesky, kvety, obruce,
nohy bez drapu a kocici usmev. Stavi na mazlici.py, souradnice jsou stejne (x doprava, y nahoru, celo -z)."""
import math
import os

import bpy
import numpy as np

import mazlici as M
from mazlici import Kus, norm, v

JMENA = {1: "Baby", 2: "Junior", 3: "Adult", 4: "Max"}
KROK = {1: 0.095, 2: 0.16, 3: 0.21, 4: 0.44}  # StudsPets.KROK
KOREN = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "builds", "modely"))


def spust(nazev, ven, paleta, podoby, mera):
    """Svitici dily maji na snimcich barvu z palety (ne oranzovou jako Cindrake)."""
    def neon():
        m = bpy.data.materials.get("Neon")
        if not m:
            m = bpy.data.materials.new("Neon"); m.use_nodes = True
            m.use_backface_culling = True
            t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = paleta.obraz
            b = m.node_tree.nodes["Principled BSDF"]
            m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
            m.node_tree.links.new(t.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 0.8
        return m
    M.neon = neon
    M.spust(M.Druh(nazev, ven, JMENA, podoby, mera, KROK), paleta)


def malba_oka(zorka, duha, svisle=1.0, okraj=0x1C0E1C):
    """Lesklé oko: duhovka s prechodem, zorka (rx, ry). svisle < 1 = uzke oko, duhovka zustane kulata."""
    def f(X, Y):
        r = np.sqrt(X ** 2 + Y ** 2)
        d = np.sqrt(X ** 2 + (Y * svisle) ** 2) / (0.86 if svisle == 1 else 0.70)
        C = np.broadcast_to(M._rgb(okraj), X.shape + (3,)).copy()
        barva = M._prechod(duha, np.clip((Y + 0.85) / 1.6, 0, 1))
        uvnitr = np.clip((0.86 - r) / 0.02, 0, 1)
        C = M._smichej(C, barva * (1 if svisle == 1 else 0.55), uvnitr)
        C = M._smichej(C, barva, uvnitr * np.clip((1 - d) / 0.04, 0, 1))
        C = M._smichej(C, barva * 0.62, np.clip((r - 0.76) / 0.05, 0, 1) * uvnitr)
        z = np.sqrt((X / zorka[0]) ** 2 + ((Y - 0.06) / zorka[1]) ** 2)
        return M._smichej(C, np.broadcast_to(M._rgb(okraj) * 0.75, C.shape), np.clip((1 - z) / 0.04, 0, 1))
    return f


def okoli(*sdf):
    """Co vsechno vrha stin do koutu, vcetne zeme."""
    def f(P):
        d = P[:, 1] + 0.1
        for g in sdf:
            d = np.minimum(d, g(P))
        return d
    return f


def sit(f, cil, barva, soumerne=True, stin=None, velky=70, jemnost=56):
    """M.sit, meze si najde sama hrubou mrizkou."""
    osa = np.linspace(-velky, velky, 57)
    G = np.stack(np.meshgrid(osa, osa + velky * 0.6, osa, indexing="ij"), -1).reshape(-1, 3)
    d = osa[1] - osa[0]
    for _ in range(2):
        uvnitr = G[f(G) < d]
        lo, hi = uvnitr.min(0) - d, uvnitr.max(0) + d
        G = np.stack(np.meshgrid(*[np.linspace(a, b, 40) for a, b in zip(lo, hi)], indexing="ij"), -1).reshape(-1, 3)
        d = float((hi - lo).max()) / 39
    return M.sit(f, lo, hi, cil, barva, soumerne, krok=float((hi - lo).max()) / jemnost, stin=stin)


# ------------------------------------------------------------------ ploche tvary: ucho, list, chomac, okvetni platek

def _mriz(body, normala, nt, ss, miska, zlom):
    p = M.krivka(body, nt + 1)
    c, w = p[:, :3], np.maximum(p[:, 3], 0)
    T = norm(np.gradient(c, axis=0))
    n0 = np.broadcast_to(np.array(normala, float), T.shape)
    S = norm(np.cross(T, n0))
    N = np.cross(S, T)
    ss = np.array(ss, float)
    return (c[:, None] + S[:, None] * (w[:, None] * ss)[..., None] + N[:, None] * (w[:, None] * (miska * ss ** 2 + zlom * np.abs(ss)))[..., None]), N, w


def _plocha(G, uv, rub=False):
    a, b = G.shape[0] - 1, G.shape[1] - 1
    F = [(i * (b + 1) + j, i * (b + 1) + j + 1, (i + 1) * (b + 1) + j + 1, (i + 1) * (b + 1) + j) for i in range(a) for j in range(b)]
    V = G.reshape(-1, 3)
    T = np.array([t for f in F for t in ((f[0], f[1], f[2]), (f[0], f[2], f[3]))])  # na spicce se ctverec smrstuje, plochy bez obsahu pryc
    T = T[np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1) > 1e-6]
    return Kus(V, T[:, ::-1] if rub else T, uv)


def deska(body, normala, barva, nt=6, ns=4, miska=0.0, zlom=0.0, tloustka=0.12, jen_lic=False, kraj=1.0, zvedni=0.0):
    """Listovity tvar podel krivky body = [(x, y, z, pulsirka), ...]; lic se diva podel `normala`.
    miska > 0 = okraje ohnute k lici, zlom = prehyb v ose. barva(t, s, lic, N) -> UV."""
    ss = np.linspace(-kraj, kraj, ns + 1)
    G, N, w = _mriz(body, normala, nt, ss, miska, zlom)
    t = np.linspace(0, 1, nt + 1)
    TT, SS = np.meshgrid(t, ss, indexing="ij")
    h = tloustka * w.max() * np.sqrt(np.clip(1 - SS ** 2, 0, 1)) * np.sqrt(np.clip((1 - TT) * 3, 0, 1))
    ven = []
    for lic in ((True,) if jen_lic else (True, False)):
        P = G + N[:, None] * ((h if lic else -h) + zvedni)[..., None]
        k = _plocha(P, None, not lic)
        k.uv = barva(TT.ravel(), SS.ravel(), lic, k.N)
        ven.append(k)
    return M.dohromady(ven)


def ucho(body, normala, srst, vnitrek, miska=0.55, nt=8, ns=6, tloustka=0.10, okraj=0.66, od=0.06, po=0.86):
    """Ucho jako miska: srst(t, s, lic, N) venku i na lemu, vnitrek(t) -> UV uprostred lice."""
    k = deska(body, normala, srst, nt, ns, miska, tloustka=tloustka)
    p = M.krivka(body, 60)
    useky = np.linspace(od, po, 7)
    q = np.array([[np.interp(u, np.linspace(0, 1, 60), p[:, i]) for i in range(4)] for u in useky])
    zuz = np.sqrt(np.clip(np.sin(math.pi * np.clip((useky - od) / (po - od) * 0.80 + 0.20, 0, 1)), 0, 1))
    pul = q[:, 3].copy()
    q[:, 3] = pul * okraj * zuz
    # miska vnitrku musi kopirovat misku ucha: vysledna vyska je miska * w * s^2, uzsi pruh ma tedy mensi misku
    ss = np.linspace(-1, 1, 5)
    G, N, w = _mriz(q, normala, 6, ss, 0, 0)
    G = G + N[:, None] * (miska * (w[:, None] * ss) ** 2 / np.maximum(pul, 1e-6)[:, None] + tloustka * p[:, 3].max() * 1.15 + 0.05)[..., None]
    u = np.repeat(np.linspace(0, 1, 7), 5)
    return M.dohromady([k, _plocha(G, vnitrek(u))])


PROFIL_LISTU = (0.22, 0.80, 1.0, 0.72, 0.0)
PROFIL_CHOMACE = (0.75, 1.0, 0.86, 0.50, 0.0)
PROFIL_PLATKU = (0.30, 0.74, 1.0, 0.94, 0.42)


def pero(kde, smer, normala, delka, sirka, barva, ohyb=0.0, profil=PROFIL_CHOMACE, nt=5, ns=2, miska=0.0, zlom=-0.25, tloustka=0.30, bokem=0.0):
    """List, chomac srsti nebo okvetni platek od korene. ohyb > 0 = spicka se zvedne k lici, bokem = zahnuti do strany."""
    k, s = np.array(kde, float), norm(np.array(smer, float))
    n = np.array(normala, float)
    n = norm(n - (n @ s) * s)
    b = np.cross(s, n)
    body = [(*(k + s * delka * t + (n * ohyb + b * bokem) * delka * t * t), sirka / 2 * w) for t, w in zip((0, 0.25, 0.5, 0.76, 1), profil)]
    return deska(body, n, barva, nt, ns, miska, zlom, tloustka)


def limec(f, stred, osa, uhly, delka, sirka, barva, pryc=0.5, ohyb=0.12, zapust=0.8, nahoru=(0, 1, 0), **jak):
    """Vrstva chomacu nebo listu kolem krku. osa = kam miri spicky, uhel 0 = nahore (smer `nahoru`), kladny doprava; strany se zrcadli.
    delka, sirka: cislo nebo funkce uhlu."""
    o = norm(np.array(osa, float))
    e1 = np.array(nahoru, float); e1 = norm(e1 - (e1 @ o) * o)
    e2 = np.cross(e1, o)
    if e2[0] < 0:
        e2 = -e2
    ven = []
    for u in uhly:
        a = math.radians(u)
        r = e1 * math.cos(a) + e2 * math.sin(a)
        kde = M.paprsek(f, np.array(stred, float), r)[0] - r * zapust
        d, w = (x(u) if callable(x) else x for x in (delka, sirka))
        k = pero(kde, o + r * pryc, r, d, w, barva, ohyb=ohyb, **jak)
        ven += [k] if u % 180 == 0 else M.oba(k)
    return ven


# ------------------------------------------------------------------ blesk

def klik(start, bok, nahoru, kroky):
    """Uzly klikate cary: kroky = [(delka, uhel)], uhel 0 = podel `nahoru`, kladny k `bok`."""
    p, U, V = np.array(start, float), norm(np.array(bok, float)), norm(np.array(nahoru, float))
    ven = [p]
    for d, u in kroky:
        a = math.radians(u)
        p = p + d * (U * math.sin(a) + V * math.cos(a))
        ven.append(p)
    return np.array(ven)


def blesk(uzly, pulsirky, normala, stred, okraj, tloustka=0.42, ram=0.66):
    """Klikaty blesk s ostrymi rohy a zkosenym okrajem; posledni pulsirka 0 = spicka. stred(t), okraj(t) -> UV."""
    C, w = np.array(uzly, float), np.array(pulsirky, float)
    n = len(C)
    d = norm(np.diff(C, axis=0))
    nn = np.array(normala, float)
    s = norm(np.cross(d, nn))
    o = []
    for i in range(n):
        if i in (0, n - 1):
            o.append(s[min(i, n - 2)])
        else:
            m = norm(s[i - 1] + s[i])
            o.append(m / max(m @ s[i], 0.5))
    o = np.array(o)
    nn = norm(np.cross(s[0], d[0]))
    t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
    t = t / t[-1]
    vys = tloustka * w
    ven = []
    for z in (1, -1):
        def rada(k, h):
            return C + o * (w * k)[:, None] + nn * (z * vys * h)[:, None]
        for cols, barva in (([(-1, 0), (-ram, 0.8)], okraj), ([(-ram, 0.8), (0, 1.0), (ram, 0.8)], stred), ([(ram, 0.8), (1, 0)], okraj)):
            G = np.stack([rada(np.full(n, k), h) for k, h in cols], 1)
            ven.append(_plocha(G, barva(np.repeat(t, len(cols))), z < 0))
    # zaslepeny koren
    P = np.array([C[0] - o[0] * w[0], C[0] - o[0] * w[0] * ram + nn * vys[0] * 0.8, C[0] + o[0] * w[0] * ram + nn * vys[0] * 0.8,
                  C[0] + o[0] * w[0], C[0] + o[0] * w[0] * ram - nn * vys[0] * 0.8, C[0] - o[0] * w[0] * ram - nn * vys[0] * 0.8])
    k = Kus(P, [tuple(range(6))], okraj(np.zeros(6)))
    if k.N[0] @ d[0] > 0:
        k = Kus(P, [tuple(range(6))[::-1]], okraj(np.zeros(6)))
    return M.dohromady(ven + [k])


def hvezda(stred, normala, r, r2, tloustka, barva, cipu=4, natoceni=0.0, nahoru=(0, 1, 0)):
    """Vypoukla jiskra."""
    c, n = np.array(stred, float), norm(np.array(normala, float))
    a = norm(np.cross(np.array(nahoru, float), n)); b = np.cross(n, a)
    V = [c + n * tloustka, c - n * tloustka]
    m = 2 * cipu
    for i in range(m):
        u = math.radians(natoceni) + math.pi * i / cipu
        q = r if i % 2 == 0 else r2
        V.append(c + (a * math.sin(u) + b * math.cos(u)) * q)
    F = []
    for i in range(m):
        F += [(0, 2 + (i + 1) % m, 2 + i), (1, 2 + i, 2 + (i + 1) % m)]
    k = Kus(np.array(V), F, None)
    if k.N[0] @ n < 0:
        k = Kus(np.array(V), [f[::-1] for f in F], None)
    k.uv = barva(np.zeros(len(V)))
    return k.hrany()


# ------------------------------------------------------------------ drobnosti

def kulicka(stred, r, barva, rot=None, dilku=10, kruhu=6):
    """Hladky elipsoid. barva(P, N) -> UV."""
    r = np.broadcast_to(np.array(r, float), 3)
    V, F = [(0, 1, 0)], []
    for i in range(1, kruhu):
        a = math.pi * i / kruhu
        V += [(math.sin(a) * math.cos(u), math.cos(a), math.sin(a) * math.sin(u)) for u in np.linspace(0, 2 * math.pi, dilku, endpoint=False)]
    V.append((0, -1, 0))
    for j in range(dilku):
        k = (j + 1) % dilku
        F.append((0, 1 + k, 1 + j))
        for i in range(kruhu - 2):
            a, b = 1 + i * dilku, 1 + (i + 1) * dilku
            F.append((a + j, a + k, b + k, b + j))
        F.append((len(V) - 1, 1 + (kruhu - 2) * dilku + j, 1 + (kruhu - 2) * dilku + k))
    U = np.array(V)
    R = rot if rot is not None else np.eye(3)
    P, N = (U * r) @ R.T + np.array(stred, float), norm(U / r) @ R.T
    return Kus(P, F, barva(P, N), N)


def obruc(f, stred, osa, sirka, tloustka, barva, dilku=18, zapust=0.3):
    """Hladka obruc obepnuta kolem povrchu (naramek, nakrcnik, prsten). barva(P, N) -> UV."""
    o = norm(np.array(osa, float))
    e1 = norm(np.cross(o, v(0.31, 0.2, 1))); e2 = np.cross(o, e1)
    u = np.linspace(0, 2 * math.pi, dilku, endpoint=False)
    R = np.outer(np.cos(u), e1) + np.outer(np.sin(u), e2)
    prurez = [(-0.5, -zapust), (-0.42, 0.75), (0, 1.0), (0.42, 0.75), (0.5, -zapust)]
    radky = []
    for a, h in prurez:
        P = M.paprsek(f, np.tile(np.array(stred, float) + o * sirka * a, (dilku, 1)), R, 30)
        radky.append(P + R * tloustka * h)
    # stejny polomer pro vsechny rady, jinak se obruc na kuzelu krouti
    V = np.vstack(radky)
    F = [(i * dilku + j, i * dilku + (j + 1) % dilku, (i + 1) * dilku + (j + 1) % dilku, (i + 1) * dilku + j) for i in range(4) for j in range(dilku)]
    k = Kus(V, F, None)
    if (k.N[2 * dilku:3 * dilku] * R).sum() < 0:
        k = Kus(V, [g[::-1] for g in F], None)
    k.uv = barva(k.V, k.N)
    return k


def kvet(stred, smer, r, platek, jadro, pocet=5, otevreni=0.55, vrstvy=1, natoceni=0.0, sirka=0.76, nt=3, jadro_r=0.30):
    """Kvet, ktery se diva podel `smer`. platek(t, s, lic, N), jadro(P, N) -> UV. otevreni 0 = poupe, 1 = uplne plochy."""
    c, n = np.array(stred, float), norm(np.array(smer, float))
    a = norm(np.cross(n, v(0.2, 0.31, 1))); b = np.cross(n, a)
    ven = []
    for q in range(vrstvy):
        rr = r * (1 - 0.32 * q)
        ote = otevreni * (1 - 0.30 * q)
        for i in range(pocet):
            u = 2 * math.pi * (i + 0.5 * q) / pocet + math.radians(natoceni)
            ven_ = a * math.cos(u) + b * math.sin(u)
            sm = ven_ * ote + n * (1 - ote)
            lic = n * ote - ven_ * (1 - ote)
            ven.append(pero(c + ven_ * rr * 0.10 + n * rr * 0.10 * q, sm, lic, rr, rr * sirka * 2 * math.sin(math.pi / pocet) * 1.25, platek, ohyb=-0.10, profil=PROFIL_PLATKU, nt=nt, ns=2, miska=0.25, zlom=0, tloustka=0.16))
    if jadro is not None:
        ven.append(kulicka(c + n * r * 0.16, (r * jadro_r, r * jadro_r * 0.8, r * jadro_r), jadro, rot=_k_smeru(n), dilku=7, kruhu=4))
    return ven


def _k_smeru(n):
    """Otoceni, ktere da osu y do smeru n."""
    a = norm(np.cross(n, v(0.2, 0.31, 1)))
    return np.column_stack([a, n, np.cross(a, n)])


# ------------------------------------------------------------------ hlava a nohy

def cumacek(H, y, r, barva, trojuhelnik=True):
    """Nosik na spicce cumaku ve vysce y (mistni osy hlavy)."""
    c = M.paprsek(H.f, v(0, y, 0), v(0, 0, -1))[0]
    f = M.koule(c - v(0, 0, 0.1 * r), (r, 0.70 * r, 0.62 * r))
    if trojuhelnik:
        f = M.zrcadlo(M.spoj(0.5 * r, M.koule(c + v(0.42 * r, 0.12 * r, 0), (0.62 * r, 0.44 * r, 0.52 * r)), M.koule(c + v(0, -0.28 * r, 0), (0.46 * r, 0.46 * r, 0.48 * r))))
    return M.sit(f, c - 1.6 * r, c + 1.6 * r, 70, lambda P, N, ao: barva(P, N), True)


def usmev(H, sirka, y, vlnka, koutky, r=0.10, nos=None):
    """Kocici / kralici usmev: dva obloucky pod nosem, koutky nahoru, a kratka carka k nosu. Mistni osy hlavy."""
    a = np.linspace(-1, 1, 17)
    b = np.abs(a)
    yy = y - vlnka * np.sin(math.pi * np.clip(b / 0.86, 0, 1)) ** 0.9 * (b < 0.86) + koutky * np.clip((b - 0.45) / 0.55, 0, 1) ** 1.8
    body = M.paprsek(H.f, np.column_stack([a * sirka, yy, 0 * a]), v(0, 0, -1), 14)
    barva = H.b.jedna("rasa")
    ven = [M.cara(H.f, body, r, barva, n=17, stran=3, ven=0.01)]
    if nos is not None:
        ys = np.linspace(y + 0.02, nos, 4)
        ven.append(M.cara(H.f, M.paprsek(H.f, np.column_stack([0 * ys, ys, 0 * ys]), v(0, 0, -1), 14), r * 0.9, barva, n=4, stran=3, ven=0.01))
    return ven


def tvar_do(d, H, usta):
    """Oci, odlesky, vicka a usmev do slovniku dilu."""
    d["Smile"] = (None, H.do(usta))
    for j, k in H.oci().items():
        d[j] = (None, [H.do(k)])


def noha_sdf(x, z, h, s, zadni, stehno=1.0, chodidlo=1.0, tenka=1.0, prsty=True):
    """Prava noha s mekkou tlapkou. stehno = objem kycle, chodidlo = delka tlapy, tenka = tloustka holene. Vrati (sdf, x, z tlapky)."""
    t = 1.10 * s * tenka
    if zadni:
        f = M.spoj(1.8 * s,
                   M.koule((x * 0.95, h * 0.86, z - 0.6 * s), (2.2 * s * stehno, max(h * 0.36, 2.2 * s) * stehno, 3.2 * s * stehno), M.otoceni(-16)),
                   M.had([(x, h * 0.58, z - 0.8 * s, 1.6 * s), (x * 1.02, h * 0.34, z + 1.4 * s, t), (x * 1.02, 0.95 * s, z + 0.8 * s, t)], 8))
        z += 0.6 * s
    else:
        f = M.spoj(1.8 * s,
                   M.koule((x * 0.94, h * 0.95, z), (1.95 * s * stehno, max(h * 0.32, 2.1 * s) * stehno, 2.5 * s * stehno), M.otoceni(8)),
                   M.had([(x, h * 0.7, z + 0.1 * s, 1.5 * s), (x * 1.02, h * 0.38, z + 0.3 * s, t), (x * 1.02, 0.95 * s, z, t)], 8))
    x *= 1.02
    delka = 2.1 * s * chodidlo
    f = M.spoj(1.0 * s, f, M.koule((x, 0.95 * s, z + 1.4 * s - delka), (1.75 * s, 1.15 * s, delka)))
    spice = z + 1.4 * s - 2 * delka
    if prsty:
        for dx, dz in ((-0.95, 0.25), (0, 0), (0.95, 0.25)):
            f = M.spoj(0.35 * s, f, M.koule((x + dx * s, 0.78 * s, spice + (0.55 + dz) * s), (0.66 * s, 0.80 * s, 0.85 * s)))
    return M.zem(f), x, spice


def noha(x, z, h, s, zadni, kuze, cil, drapy=None, **tvar):
    """Kusy prave nohy. kuze(P, N, ao) -> UV, drapy(t) -> UV nebo None."""
    f, xt, spice = noha_sdf(x, z, h, s, zadni, **tvar)
    stin = lambda P: np.minimum(f(P), P[:, 1] + 0.1)
    ven = [sit(f, cil, kuze, False, stin=stin, velky=max(60, h * 1.6))]
    if drapy:
        for dx, dz in ((-0.95, 0.25), (0, 0), (0.95, 0.25)):
            o = v(xt + dx * s, 0.70 * s, spice + dz * s)
            ven.append(M.trubka([(*(o + v(0, 0, 0.3 * s)), 0.34 * s), (*(o + v(0, 0.05 * s, -0.25 * s)), 0.28 * s), (o[0], 0.12 * s, o[2] - 0.8 * s, 0)], 4, 5, lambda t, b, P, N: drapy(t), spodek=False))
    return ven


def naprsenka(f, radky, x, barva, zapust=0.7, sklon=0.08, **jak):
    """Vrstvena srst na hrudi: v kazde rade (y, delka, sirka) jeden chomac uprostred a dva po stranach, koreny lezi v povrchu f."""
    ven = []
    for y, l, w in radky:
        for dx, dy, k in ((0, 0, 1.0), (x, 0.10 * l, 0.92)):
            kde = M.paprsek(f, v(dx, y + dy, 0), v(0, 0, -1))[0] + v(0, 0, zapust)
            a = pero(kde, (0.40 * (dx > 0), -1, -sklon * (1 if dx == 0 else 0.6)), (0.5 * (dx > 0), 0.25, -1), l * k, w * k, barva, **jak)
            ven += [a] if dx == 0 else M.oba(a)
    return ven
