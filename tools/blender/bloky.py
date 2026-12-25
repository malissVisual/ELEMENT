"""Tvrde tvary pro mazlicky ve stylu tlacitek UI: seriznute kvadry, desky a hroty, plne barvy, svetla horni hrana.

Pouziva se spolu s mazlici.py (Kus, postav, spust, export). Osy: x doprava, y nahoru, celo -z, y = 0 zem.
Barva = jmeno ze slovniku predaneho do Paleta. Kazda barva ma v texture sloupec od tmave (dole) po svetlou (nahore);
odstin plosky urcuje jen jeji smer, takze kazda ploska je jednolita. Zkosene hrany jsou o stupen svetlejsi.
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
from mazlici import Kus, norm, otoceni, v

PX = 256


class Paleta:
    """Textura PX x PX, sloupec na barvu. Svetlost 0 = stin, 0.5 = zaklad, 1 = lesk."""

    def __init__(self, cesta, barvy):
        self.jmena, self.n = list(barvy), len(barvy)
        A = np.zeros((PX, PX, 3))
        t = np.linspace(0, 1, PX)[:, None]
        w = PX / self.n
        for i, h in enumerate(barvy.values()):
            c = np.array(M._rgb(h), float)
            tma = c * np.array([0.50, 0.44, 0.56])          # stin tahne do svestkova jako obrys v UI
            sv = c + (1 - c) * 0.34
            q = np.where(t < 0.5, tma + (c - tma) * t * 2, c + (sv - c) * (t * 2 - 1))
            A[:, int(i * w):int((i + 1) * w)] = q[:, None]
        im = bpy.data.images.new("Paleta", PX, PX)
        im.pixels = np.concatenate([A, np.ones((PX, PX, 1))], -1).astype(np.float32).ravel()
        im.filepath_raw, im.file_format = cesta, "PNG"
        im.save()
        self.obraz = bpy.data.images.load(cesta)
        self.obraz.pack()

    def uv(self, jmeno, s):
        s = np.clip(np.asarray(s, float), 0.02, 0.98)
        return np.column_stack([np.full(s.shape, (self.jmena.index(jmeno) + 0.5) / self.n), s])


P = None  # nastavi druh po vycisteni sceny


def _kus(V, F, zkos, barva, rot, stred, svetlost, segmentu=1):
    """Hrany zkosi, plosky rozpoji (ostre stinovani) a vybarvi podle smeru."""
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in V]
    for f in F:
        bm.faces.new([vs[i] for i in f])
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    znacka = bm.faces.layers.int.new("zkos")
    if zkos > 0:
        r = bmesh.ops.bevel(bm, geom=list(bm.edges), offset=zkos, segments=segmentu, affect="EDGES", profile=0.5, clamp_overlap=True)
        for f in r["faces"]:
            f[znacka] = 1
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])  # vykrojene desky: vejir z prvniho rohu by je prekryl
    bm.normal_update()
    R = rot if rot is not None else np.eye(3)
    VV, FF, U, N = [], [], [], []
    for f in bm.faces:
        if f.calc_area() < 1e-7:
            continue
        n = R @ np.array(f.normal[:])
        s = 0.46 + 0.24 * n[1] - 0.05 * n[2] + (0.20 if f[znacka] and n[1] > -0.3 else 0) + svetlost
        i = len(VV)
        VV += [R @ np.array(q.co[:]) + np.array(stred, float) for q in f.verts]
        FF.append(tuple(range(i, i + len(f.verts))))
        U.append(np.tile(P.uv(barva, [s]), (len(f.verts), 1)))
        N += [n] * len(f.verts)
    bm.free()
    return Kus(np.array(VV), FF, np.vstack(U), np.array(N))


ROHY = [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1), (-1, 1, -1), (1, 1, -1), (1, 1, 1), (-1, 1, 1)]
STENY = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]


def blok(stred, rozmer, barva, zkos=None, rot=(0, 0, 0), vrch=(1, 1), celo=(1, 1), posun_vrchu=(0, 0), posun_cela=(0, 0), svetlost=0.0):
    """Kvadr. vrch = zuzeni horni steny (x, z), celo = zuzeni predni steny (x, y), posun_vrchu = (x, z), posun_cela = (x, y)."""
    a = np.array(rozmer, float) / 2
    V = []
    for x, y, z in ROHY:
        p = np.array([x, y, z], float) * a
        if y > 0:
            p[0] = p[0] * vrch[0] + posun_vrchu[0]; p[2] = p[2] * vrch[1] + posun_vrchu[1]
        if z < 0:
            p[0] = p[0] * celo[0] + posun_cela[0]; p[1] = p[1] * celo[1] + posun_cela[1]
        V.append(p)
    return _kus(V, STENY, min(rozmer) * 0.16 if zkos is None else zkos, barva, otoceni(*rot), stred, svetlost)


def deska(obrys, tl, barva, stred=(0, 0, 0), rot=(0, 0, 0), zkos=None, svetlost=0.0, R=None):
    """Vysunuty mnohouhelnik (x, y) proti smeru hodin pri pohledu zepredu, tloustka v z. Kridla, usi, hrebeny, plameny."""
    o = np.array(obrys, float)
    n = len(o)
    V = [(x, y, -tl / 2) for x, y in o] + [(x, y, tl / 2) for x, y in o]
    F = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return _kus(V, F, tl * 0.28 if zkos is None else zkos, barva, otoceni(*rot) if R is None else R, stred, svetlost)


def osa(smer, vztah=(0, 0, 1)):
    """Otoceni, ktere da mistni +y do smeru a mistni +z co nejbliz ke vztahu."""
    y = norm(np.array(smer, float))
    z = np.array(vztah, float)
    z = norm(z - (z @ y) * y)
    return np.column_stack([np.cross(y, z), y, z])


def hrot(koren, smer, delka, sirka, barva, tl=None, konec=0.12, pas=0.32, vztah=(0, 0, 1), zkos=None, svetlost=0.0):
    """Osten, roh, drap: ctyrboky, nejsirsi v pase, seriznuta spicka. koren je zapusteny o kousek dovnitr."""
    tl = sirka if tl is None else tl
    def rada(y, m):
        return [(x * sirka / 2 * m, y, z * tl / 2 * m) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    V = rada(-delka * 0.08, 0.82) + rada(delka * pas, 1.0) + rada(delka, konec)
    F = [(0, 1, 2, 3), (11, 10, 9, 8)] + [(r * 4 + i, (r + 1) * 4 + i, (r + 1) * 4 + (i + 1) % 4, r * 4 + (i + 1) % 4) for r in (0, 1) for i in range(4)]
    return _kus(V, F, min(sirka, tl) * 0.13 if zkos is None else zkos, barva, osa(smer, vztah), koren, svetlost)


def spoj(a, b, sirka, tl, barva, konec=1.0, presah=0.3, vztah=(0, 0, 1), zkos=None, svetlost=0.0):
    """Hranol mezi dvema body (noha, clanek krku nebo ocasu). konec = zuzeni u bodu b."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    l = float(np.linalg.norm(d))
    s = d / l
    p = presah * min(sirka, tl)
    a, l = a - s * p, l + 2 * p
    V = []
    for x, y, z in ROHY:
        m = konec if y > 0 else 1.0
        V.append((x * sirka / 2 * m, l if y > 0 else 0.0, z * tl / 2 * m))
    return _kus(V, STENY, min(sirka, tl) * 0.16 if zkos is None else zkos, barva, osa(s, vztah), a, svetlost)


def retez(body, barva, vztah=(0, 1, 0), pomer=0.86, zkos=None):
    """Clanky ocasu nebo krku: body = [(x, y, z, sirka), ...], kazdy clanek se zuzuje do dalsiho a je videt schod."""
    return [spoj(p[:3], q[:3], p[3], p[3] * pomer, barva, konec=max(q[3] / p[3], 0.35), presah=0.12, vztah=vztah, zkos=zkos, svetlost=0.0 if i % 2 else 0.03)
            for i, (p, q) in enumerate(zip(body[:-1], body[1:]))]


def oba(k):
    return [q for x in (k if isinstance(k, list) else [k]) for q in (x, x.zrcadlo())]


def oko(stred, sirka, vyska, natoceni, duha, zlost=0.0, sklon=0.0, bok=0.0, hl=0.5):
    """Prave oko jako tri desky na sobe: tmavy ram, duhovka, zornice; lesk zvlast. zlost 0..1 = sriznuty horni okraj.
    Vrati (oko, lesk, vicko). bok = o kolik stupnu se oko diva do strany."""
    a, b = sirka / 2, vyska / 2
    r = 0.30 * min(sirka, vyska)
    def tvar(m, dy=0.0):
        x, y, q = a * m, b * m, r * m
        dolu = zlost * vyska * 0.42 * m
        return [(-x + q, -y + dy), (x - q, -y + dy), (x, -y + q + dy), (x, y - q * (1 - zlost) + dy), (x - q, y + dy), (-x + q, y - dolu + dy), (-x, y - q - dolu + dy), (-x, -y + q + dy)]
    R = otoceni(sklon, -bok, natoceni)
    def vrstva(o, tl, barva, ven, zk=0.0, sv=0.12):
        return deska(o, tl, barva, np.array(stred, float) + R @ v(0, 0, -ven), R=R, zkos=zk, svetlost=sv)
    ram = vrstva(tvar(1.0), hl, "obrys", 0.0, hl * 0.2, 0)
    dolni = vrstva(tvar(0.80), hl * 0.4, duha, hl * 0.42)
    zor = tvar(0.46 if zlost < 0.3 else 0.44, vyska * (0.03 - 0.10 * zlost))
    if zlost >= 0.3:
        zor = [(x * 0.62, y * 1.25) for x, y in zor]
    zor = vrstva(zor, hl * 0.4, "obrys", hl * 0.56, sv=-0.1)
    l = 0.17 * min(sirka, vyska * (1 - 0.4 * zlost))
    kv = lambda x, y, m: vrstva([(x - l * m, y - l * m), (x + l * m, y - l * m), (x + l * m, y + l * m), (x - l * m, y + l * m)], hl * 0.3, "bila", hl * 0.74, sv=0.3)
    lesk = [kv(-a * 0.26, b * (0.36 - 0.55 * zlost), 1.0)] + ([kv(a * 0.28, -b * 0.36, 0.55)] if zlost < 0.3 else [])
    vicko = [vrstva(tvar(1.08), hl * 1.9, "telo", 0.0, hl * 0.2, 0), vrstva([(-a * 0.9, -b * 0.30), (a * 0.9, -b * 0.30), (a * 0.9, -b * 0.12), (-a * 0.9, -b * 0.12)], hl * 0.4, "obrys", hl * 1.05)]
    return [ram, dolni, zor], lesk, vicko


def oci(d, *a, **k):
    """Prida Eye, Shine a Lid pro obe strany (_R = kladne x)."""
    for jm, kusy in zip(("Eye", "Shine", "Lid"), oko(*a, **k)):
        d[jm + "_R"] = (None, kusy)
        d[jm + "_L"] = (None, [x.zrcadlo() for x in kusy])


def noha(x, z, h, s, barva, chodidlo, drap="kost", zadni=False, sirka=1.0, stehno=1.35):
    """Prava noha: siroke stehno, uzsi holen a seriznuta tlapa se tremi drapy. h = vyska kycle, s = tloustka holene."""
    w = s * sirka
    ven = []
    if h > 3.2 * s:  # vysoka noha ma koleno, kratka je jen pahylek
        koleno = h * 0.50
        kz = z + (-0.35 * s if zadni else 0.25 * s)
        ven.append(spoj((x, h, z + (0.35 * s if zadni else 0)), (x, koleno, kz), w * stehno * 1.25, s * stehno * 1.45, barva, konec=0.80, presah=0.10))
        ven.append(spoj((x, koleno, kz), (x, s * 0.7, z), w * 1.02, s * 1.12, barva, konec=0.94, presah=0.12, svetlost=-0.04))
    else:
        ven.append(spoj((x, s * 0.75, z), (x, h, z), w * 1.2, s * 1.3, barva, konec=1.2, presah=0.0))
    ven.append(blok((x, s * 0.42, z - 0.28 * s), (w * 1.62, s * 0.84, s * 2.05), chodidlo, vrch=(0.82, 0.78), posun_vrchu=(0, 0.12 * s)))
    for dx in (-1, 0, 1):
        ven.append(blok((x + dx * w * 0.50, s * 0.24, z - 1.36 * s), (w * 0.36, s * 0.46, s * 0.52), drap, vrch=(0.8, 0.55), posun_vrchu=(0, 0.1 * s)))
    return ven


def usmev(stred, sirka, zdvih, tl, hloubka=0.5, barva="obrys"):
    """Lomeny usmev ze tri desticek: rovny stred a zvednute koutky (zdvih < 0 = prisna tlama)."""
    x, y, z = stred
    a = sirka * 0.26
    uhel = math.degrees(math.atan2(zdvih, sirka / 2 - a))
    l = math.hypot(zdvih, sirka / 2 - a)
    k = blok((x + (a + sirka / 2) / 2, y + zdvih / 2, z), (l + tl * 0.7, tl, hloubka), barva, tl * 0.15, rot=(0, 0, uhel))
    return [blok((x, y, z), (2 * a + tl * 0.4, tl, hloubka), barva, tl * 0.15)] + oba(k)


KROK = {1: 0.095, 2: 0.16, 3: 0.21, 4: 0.44}  # StudsPets.KROK
JMENA = {1: "Baby", 2: "Junior", 3: "Adult", 4: "Max"}


def spust(nazev, barvy, podoby, mera):
    """Cely beh jednoho druhu; vystup builds/modely-bloky/<druh>/, argumenty jako M.spust."""
    global P
    ven = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "builds", "modely-bloky", nazev.lower()))
    os.makedirs(ven, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    P = Paleta(os.path.join(ven, nazev + "_paleta.png"), barvy)
    M.spust(M.Druh(nazev, ven, JMENA, podoby, mera, KROK), P)
