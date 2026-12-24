"""Cindrake (ohnivy) ve ctyrech fazich jako hladke modely.

  blender --background --factory-startup -t 6 --python tools/blender/peti_cindrake.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

Navrh je v "kostickach" dnesniho modelu (src/shared/PetiCindrake.luau): x doprava, y nahoru, celo -z, y = 0 zem.
MERA je prevede na study ve velikosti z vybehu (StudsPets.KROK), 1 jednotka v souboru = 1 stud.
"""
import json
import math
import os
import sys
import time

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
from mazlici import v

START = time.time()
VEN = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "builds", "modely", "cindrake"))
JMENA = {1: "Baby", 2: "Junior", 3: "Adult", 4: "Max"}
KROK = {1: 0.095, 2: 0.16, 3: 0.21, 4: 0.44}                       # StudsPets.KROK
KOSTEK = {1: (19.8, 14.7), 2: (29, 15.6), 3: (52, 20), 4: (88, 19.3)}  # P.hotovo(d, vrch, vyska)
MERA = {f: KOSTEK[f][1] / KOSTEK[f][0] * KROK[f] for f in KROK}
M_HLAVY = {1: 0.0, 2: 0.38, 3: 0.85, 4: 1.0}                        # 0 = detska hlava, 1 = draci

OHEN, KOST, BLANA, DRAP = 1, 2, 3, 4
PLNE = {"tma": 0x4A1020, "jazyk": 0xF0716E, "bila": 0xFFFFFF, "nozdra": 0x7A2018, "tvar": 0xFF6E58, "rasa": 0x5A1719, "oko": 0x181A28, "zlata": 0xFFE14A}
PORADI = {j: i for i, j in enumerate(PLNE)}


def malba_oka(zorka):
    def f(X, Y):
        r = np.sqrt(X ** 2 + Y ** 2)
        C = np.broadcast_to(M._rgb(0x1C0E1C), X.shape + (3,)).copy()
        duha = M._prechod([(0, 0xFFD84A), (0.3, 0xFFA52B), (0.6, 0xE4551F), (1, 0x5E1220)], np.clip((Y + 0.85) / 1.6, 0, 1))
        C = M._smichej(C, duha, np.clip((0.86 - r) / 0.02, 0, 1))
        C = M._smichej(C, duha * 0.62, np.clip((r - 0.76) / 0.05, 0, 1) * np.clip((0.86 - r) / 0.02, 0, 1))
        z = np.sqrt((X / zorka[0]) ** 2 + ((Y - 0.06) / zorka[1]) ** 2)
        C = M._smichej(C, np.broadcast_to(M._rgb(0x150A16), C.shape), np.clip((1 - z) / 0.04, 0, 1))
        return C
    return f


def paleta():
    return M.atlas(
        os.path.join(VEN, "Cindrake_paleta.png"),
        kuze=[(0, 0xB3291F), (0.25, 0xDB4522), (0.5, 0xF26B26), (0.75, 0xFB8E2E), (1, 0xFFB347)],
        brisko=[(0, 0xD99455), (0.35, 0xF3CC92), (0.7, 0xFFE9C0), (1, 0xFFF7E2)],
        znaky=[(0, 0x6E1518), (0.4, 0xAE2620), (0.8, 0xD93B25), (1, 0xEE5A2E)],
        prechody={
            "ohen": [(0, 0x8E1B1E), (0.22, 0xD2301F), (0.45, 0xF7601F), (0.68, 0xFF9C28), (0.86, 0xFFD23C), (1, 0xFFF3A0)],
            "kost": [(0, 0xA9672F), (0.25, 0xDBA35C), (0.6, 0xF8DDA6), (1, 0xFFF8E4)],
            "blana": [(0, 0x7A1720), (0.3, 0xB92B23), (0.6, 0xEC5F26), (0.85, 0xFFA22F), (1, 0xFFCF45)],
            "drap": [(0, 0xE8C48C), (0.5, 0xFFF0CF), (1, 0xFFFBEE)],
        },
        plne=PLNE,
        oci=[malba_oka((0.50, 0.56)), malba_oka((0.36, 0.58))],
    )


def plna(jmeno):
    return lambda *a: M.uv_plna(PORADI[jmeno], len(PLNE), len(a[0]))


def ohen(od=0.12, po=0.96):
    return lambda t, b, P, N: M.uv_prechod(OHEN, od + (po - od) * t ** 0.9, 0.75 + 0.25 * N[:, 1])


def kost(t, b, P, N):
    return M.uv_prechod(KOST, t, 0.65 + 0.35 * N[:, 1])


def lerp(a, b, m):
    return np.array(a, float) * (1 - m) + np.array(b, float) * m


def zem(f):
    return lambda P: np.maximum(f(P), -P[:, 1])


# ------------------------------------------------------------------ hlava v mistnich osach (stred lebky, pulka sirky ~5)

def hlava_sdf(m, oboci=True, nozdry=True):
    kusy = [
        M.koule((0, 0.2, 0.2), lerp((5.3, 4.7, 4.9), (4.3, 4.0, 5.0), m)),
        M.koule(lerp((2.5, -1.5, -1.1), (2.3, -1.2, -0.6), m), lerp((3.2, 2.8, 3.2), (2.7, 2.7, 3.6), m)),
        M.koule(lerp((0, -1.0, -3.0), (0, -0.5, -4.2), m), lerp((2.4, 1.7, 2.6), (2.9, 2.2, 3.8), m)),
        M.koule(lerp((0, -1.15, -4.9), (0, -0.55, -8.0), m), lerp((1.85, 1.3, 1.6), (2.35, 1.65, 2.2), m)),
    ]
    f = M.spoj(lerp(1.3, 2.0, m), *kusy)
    if m > 0.3 and nozdry:
        f = M.spoj(0.9, f, M.koule(lerp((1.0, 0.0, -5.4), (1.15, 0.75, -9.0), m), (0.85, 0.6, 0.9)))
    if m > 0.3 and oboci:  # nadocnicove oblouky; oko lezi na hlave BEZ nich, takze ho shora zakryji
        s = (m - 0.3) / 0.7
        f = M.spoj(0.8, f, M.koule((2.5, 2.35, -3.3), (1.8 * s + 0.4, 0.60 * s + 0.2, 1.45 * s + 0.4), M.otoceni(0, 28, 19)))
    return M.zrcadlo(f)


def celist_sdf(m):
    """Dolni celist: zaobleny tvar, ktery v klidu vrchem vezi v cumaku a zespodu tvori ret a bradu."""
    return M.zrcadlo(M.spoj(1.0,
                            M.koule(lerp((0, -2.02, -4.2), (0, -2.2, -5.2), m), lerp((1.35, 0.78, 2.0), (2.2, 1.05, 4.5), m)),
                            M.koule(lerp((0, -2.1, -2.6), (0, -2.5, -2.4), m), lerp((1.5, 0.9, 1.6), (2.7, 1.4, 2.6), m))))


class Hlava:
    """Vsechny kusy hlavy; presun do modelu dela `do(k)`."""

    def __init__(self, faze, stred, mera, sklon):
        self.m = m = M_HLAVY[faze]
        self.faze, self.stred, self.mera, self.R = faze, np.array(stred, float), mera, M.otoceni(sklon)
        self.f = hlava_sdf(m)                 # cela hlava i s bradou, nerozriznuta
        self.f_oko = hlava_sdf(m, oboci=False)
        self.tma = M.uv_plna(PORADI["tma"], len(PLNE), 1)[0]
        self.sdf = M.presun(self.f, self.stred, self.R, mera)
        self.brisko = M.koule(lerp((0, -2.1, -5.6), (0, -3.0, -6.6), m), lerp((2.35, 1.75, 2.6), (3.4, 2.3, 7.4), m))

    def do(self, kusy):
        if isinstance(kusy, list):
            return [k.presun(self.stred, self.R, self.mera) for k in kusy]
        return kusy.presun(self.stred, self.R, self.mera)

    def bod(self, *p):
        return self.R @ (np.array(p, float) * self.mera) + self.stred

    def kuze(self, P, N, ao):
        s = 0.50 + 0.055 * P[:, 1] + 0.12 * N[:, 1] - 0.5 * (1 - ao)
        return M.uv_kuze(s, brisko=-self.brisko(P))

    def lebka(self, cil):
        c = celist_sdf(self.m)
        # patro: co v klidu zakryva celist, je tmave a ukaze se az pri otevreni
        return M.sit(self.f, (-7, -6, -12), (7, 7, 7), cil, self.kuze, True, stin=self.f, vnitrek=(lambda P: c(P) < -0.05, self.tma))

    def celist(self, cil):
        barva = lambda P, N, ao: M.uv_kuze(lerp(0.54, 0.76, self.m) + 0.10 * N[:, 1], brisko=np.full(len(P), 5.0))
        return M.sit(celist_sdf(self.m), (-4, -5, -11), (4, 0, 2), cil, barva, True, krok=0.17, vnitrek=(lambda P: self.f(P) < -0.05, self.tma))

    def oci(self):
        """Vrati { jmeno: kus } pro Eye, Shine a Lid, _L = zaporne x."""
        m, ven = self.m, {}
        sirka, vyska = lerp((1.72, 2.15), (1.45, 1.62), m)
        for s, p in ((-1, "L"), (1, "R")):
            od = lerp((2.15 * s, 0.35, -1.0), (2.15 * s, 0.75, -1.6), m)
            smer = lerp((0.26 * s, 0.03, -1), (0.50 * s, 0.06, -1), m)
            k, c, n, vp, na = M.oko(self.f_oko, od, smer, sirka, vyska, 0.42, lambda a, b: M.uv_oko(0 if m < 0.6 else 1, a, b),
                                    natoceni=-s * 10 * m, kruhu=3, dilku=30 if self.faze < 3 else 26)
            ven["Eye_" + p] = k
            lesky = []
            lesky_m = ((0.36, 0.42, 0.33, 16), (-0.34, -0.42, 0.15, 10)) if m < 0.6 else ((0.34, 0.16, 0.25, 12), (-0.30, -0.46, 0.13, 8))
            povrch = self.oko_sdf(k)
            for x, y, r, dil in lesky_m:
                lesky.append(M.cocka(povrch, c + vp * x * sirka + na * y * vyska, n, sirka * r, 0.06, plna("bila"), dilku=dil))
            ven["Shine_" + p] = M.dohromady(lesky)
            vicko, c2, *_ = M.oko(self.f_oko, od, smer, sirka * 1.10, vyska * 1.08, 0.50, lambda a, b: M.uv_kuze(0.50 + 0.16 * b),
                                  kruhu=2, dilku=12, natoceni=-s * 10 * m, zapust=0.05, posun=0.05)
            povrch = self.oko_sdf(vicko)
            rasa = [c - n * 1.5 + vp * a * sirka + na * (-0.32 - 0.30 * (1 - a * a)) * vyska for a in np.linspace(-0.86, 0.86, 5)]
            rasa = M.paprsek(povrch, np.array(rasa), np.tile(n, (5, 1)), 6)
            ven["Lid_" + p] = M.dohromady([vicko, M.trubka(np.column_stack([rasa, [0.05, 0.15, 0.18, 0.15, 0.05]]), 5, 3, plna("rasa"), spodek=False)])
        return ven

    @staticmethod
    def oko_sdf(k):
        """Hruba vzdalenost k uz hotovemu oku: nejblizsi vrchol a jeho normala."""
        def f(P):
            d = ((P[:, None] - k.V[None]) ** 2).sum(-1)
            w = 1 / (d + 0.02) ** 3
            w /= w.sum(1, keepdims=True)
            return ((P[:, None] - k.V[None]) * k.N[None]).sum(-1).__mul__(w).sum(1)
        return f

    def usmev(self):
        """Uprostred lezi presne ve spare mezi cumakem a celisti, koutky se zvedaji."""
        m, c = self.m, celist_sdf(self.m)
        uhel, z0 = math.radians(lerp(30, 40, m)), lerp(-3.4, -4.2, m)
        a = np.linspace(-1, 1, 15)
        sm = np.column_stack([np.sin(a * uhel), 0 * a, -np.cos(a * uhel)])
        ys = np.linspace(-0.6, -3.0, 60)
        d = np.array([c(M.paprsek(self.f, np.tile(v(0, y, z0), (15, 1)), sm, 14)) for y in ys])
        spara = np.array([ys[np.argmax(d[:, k] < 0.02)] if (d[:, k] < 0.02).any() else ys[np.argmin(d[:, k])] for k in range(15)])
        if m < 0.6:  # detsky usmev: oblouk
            y = spara[7] + 0.05 + lerp(0.62, 0.70, m) * np.abs(a) ** 2.0
        else:
            y = np.polyval(np.polyfit(np.abs(a), spara, 2), np.abs(a)) + 0.05 + 0.55 * np.abs(a) ** 4
        body = M.paprsek(self.f, np.column_stack([0 * a, y, 0 * a + z0]), sm, 14)
        return M.cara(self.f, body, lerp(0.10, 0.14, m), plna("rasa"), n=12, stran=3, ven=0.01)

    def nozdry(self):
        m = self.m
        ven = []
        for s in (-1, 1):
            od, sm = lerp((0.50 * s, -0.45, -4.5), (1.15 * s, 0.75, -8.6), m), lerp((0.25 * s, 0.25, -1), (0.65 * s, 0.3, -1), m)
            ven.append(M.oko(self.f, od, sm, lerp(0.24, 0.34, m), lerp(0.18, 0.26, m), 0.03, lambda a, b: plna("nozdra")(a), kruhu=1, dilku=8, zapust=0.0, posun=0.05, natoceni=s * 18)[0])
        return ven

    def tvare(self):
        return [M.oko(self.f, (3.2 * s, -1.75, -1.2), (0.95 * s, -0.1, -1), 0.95, 0.60, 0.0, lambda a, b: plna("tvar")(a), kruhu=1, dilku=14, zapust=0.0, posun=0.05, natoceni=-6 * s)[0] for s in (-1, 1)]

    def roh(self, body, krouzky=3, n=9, stran=7):
        vrub = (lambda t: 1 + 0.07 * math.cos(t * krouzky * 2 * math.pi) * (1 - t)) if krouzky else None
        return M.oba(M.trubka(body, n, stran, kost, vrub=vrub, spodek=False))


# ------------------------------------------------------------------ telo

def ton(vyska_nohou, H):
    """Spolecna svetlost kuze: u zeme cervena, nahore zlata. Diky ni na sebe dily barevne navazuji."""
    def f(P, N, ao):
        y = P[:, 1] / vyska_nohou
        dole = np.clip(y, 0, 1)
        return 0.16 + 0.36 * dole ** 0.8 + 0.10 * np.clip((P[:, 1] - vyska_nohou) / H, 0, 1) + 0.13 * N[:, 1] - 0.40 * (1 - ao)
    return f


def noha(x, z, h, s, zadni, svetlost, cil, telo, drapu=3):
    """Jedna noha vpravo (x > 0); vrati kusy. h = vyska kycle, s = tloustka."""
    if zadni:
        f = M.spoj(1.6 * s,
                   M.koule((x * 0.95, h * 0.90, z - 0.5 * s), (2.3 * s, max(h * 0.40, 2.4 * s), 3.3 * s), M.otoceni(-16)),
                   M.had([(x, h * 0.62, z - 0.9 * s, 1.75 * s), (x * 1.02, h * 0.34, z + 1.2 * s, 1.15 * s), (x * 1.02, 0.9 * s, z + 0.7 * s, 1.15 * s)], 8))
        z += 0.5 * s
    else:
        f = M.spoj(1.6 * s,
                   M.koule((x * 0.94, h * 0.98, z), (2.15 * s, max(h * 0.36, 2.2 * s), 2.7 * s), M.otoceni(8)),
                   M.had([(x, h * 0.7, z + 0.1 * s, 1.6 * s), (x * 1.02, h * 0.38, z + 0.45 * s, 1.15 * s), (x * 1.02, 0.9 * s, z, 1.15 * s)], 8))
    x *= 1.02
    f = M.spoj(1.0 * s, f, M.koule((x, 0.95 * s, z - 0.7 * s), (2.05 * s, 1.2 * s, 2.2 * s)))
    prsty = [(-1.15, 0.12), (0, -0.25), (1.15, 0.12)]
    for dx, dz in prsty:
        f = M.spoj(0.45 * s, f, M.koule((x + dx * s, 0.72 * s, z + (-2.35 + dz) * s), (0.72 * s, 0.78 * s, 1.0 * s)))
    f = zem(f)
    okoli = lambda P: np.minimum(f(P), P[:, 1] + 0.1)
    k = M.sit(f, (x - 4.2 * s, -0.3 * s, z - 5 * s), (x + 4.2 * s, h * 1.5 + s, z + 5 * s), cil,
              lambda P, N, ao: M.uv_kuze(svetlost(P, N, ao)), stin=okoli, krok=max(9 * s, h * 1.5) / 52)
    ven = [k]
    for dx, dz in prsty:
        o = v(x + dx * s, 0.62 * s, z + (-3.05 + dz) * s)
        ven.append(M.trubka([(*o, 0.40 * s), (o[0], o[1] + 0.02 * s, o[2] - 0.5 * s, 0.34 * s), (o[0], 0.14 * s, o[2] - 0.95 * s, 0.0)], 4, 5,
                            lambda t, b, P, N: M.uv_prechod(DRAP, t, 0.8 + 0.2 * N[:, 1]), spodek=False))
    return ven


def kridlo(rameno, loket, zapesti, prsty, konec_loket, konec_telo, r, tl, ns=4, nt=5, stran=6, vyduti=0.10, vykroj=0.24, palec=1.0):
    """Prave kridlo: pazni kost, prsty ze zapesti a blany mezi nimi. prsty = [(prostredek, spicka), ...]"""
    kridelni = lambda t, s: M.uv_prechod(BLANA, 0.12 + 0.86 * t ** 1.15, 0.55 + 0.45 * np.sin(math.pi * s) ** 0.6)
    kostni = lambda od, po: (lambda t, b, P, N: M.uv_kuze(od + (po - od) * t + 0.14 * N[:, 1], znak=np.full(len(t), 9.0)))
    ven = [M.trubka([(*rameno, r * 1.25), (*loket, r * 1.05), (*zapesti, r * 1.0)], nt + 1, stran, kostni(0.45, 0.45), vztah=(0, 0, 1), spodek=False)]
    ven.append(M.trubka([(*(np.array(zapesti) - v(0, 0.2 * r, 0)), r * 0.9), (*(np.array(zapesti) + v(0.15, 0.5, -0.35) * r), r * 1.0),
                         (*(np.array(zapesti) + v(0.3, 1.4, -1.6) * r * palec), r * 0.62), (*(np.array(zapesti) + v(0.3, 2.3, -3.4) * r * palec), 0)], 5, 5,
                        lambda t, b, P, N: np.where((t < 0.3)[:, None], M.uv_kuze(0.5 + 0.14 * N[:, 1], znak=np.full(len(t), 9.0)), M.uv_prechod(KOST, 0.3 + 0.7 * t)), vztah=(1, 0, 0), spodek=False))
    paprsky = []
    for i, (a, b) in enumerate(prsty):
        ven.append(M.trubka([(*zapesti, r * 0.72), (*a, r * 0.5), (*b, r * 0.16)], nt + 1, 4, kostni(0.45, 0.75), vztah=(0, 0, 1), spodek=False))
        paprsky.append([zapesti, a, b])
    if konec_loket is not None:
        paprsky.append([loket, lerp(loket, konec_loket, 0.5), konec_loket])
    paprsky.append([rameno, lerp(rameno, konec_telo, 0.5), konec_telo])
    for a, b in zip(paprsky[:-1], paprsky[1:]):
        ven.append(M.blana(a, b, kridelni, ns, nt, vykroj, vyduti, tl))
    return ven


def ocas(body, n, stran, svetlost, brisko=0.9):
    def barva(t, b, P, N):
        s = 0.52 + 0.14 * N[:, 1] - 0.34 * t
        return M.uv_kuze(s, brisko=(-np.sin(b) * np.sign(1) - 0.45) * 6 if brisko else None)
    return M.trubka(body, n, stran, barva, vztah=(1, 0, 0), spodek=False)


def plamen_ocasu(kde, delka, sirka, n=8, stran=7, vic=True, naklon=0.0):
    """Zivy plamen na spicce ocasu: velky jazyk a mensi po stranach."""
    k = np.array(kde, float)
    ven = [M.plamen(k - v(0, delka * 0.12, 0), v(naklon, 1, 0.30), delka * 1.25, sirka * 0.92, ohen(0.24, 1.0), prohnuti=-0.34, tloustka=0.9, n=n, stran=stran, pata=0.5, plnost=2.0)]
    ven.append(M.plamen(k - v(0, delka * 0.06, 0), v(0.05, 0.70, -0.85), delka * 0.70, sirka * 0.62, ohen(0.24, 0.95), prohnuti=-0.30, tloustka=0.85, n=n - 1, stran=stran - 1, pata=0.5, plnost=2.0))
    if vic:
        for s in (-1, 1):
            ven.append(M.plamen(k - v(0, delka * 0.06, 0), v(0.70 * s, 0.85, -0.1), delka * 0.62, sirka * 0.58, ohen(0.24, 0.92), prohnuti=0.28 * -s, tloustka=0.85, n=n - 1, stran=stran - 1, vztah=(0, 0, 1), pata=0.5, plnost=2.0))
    return ven


# ------------------------------------------------------------------ faze

def baby():
    H = Hlava(1, (0, 11.0, -1.4), 1.18, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 4.9, 1.2), (4.3, 4.0, 4.9)), M.koule((0, 3.9, 2.6), (4.5, 3.3, 4.2)), M.koule((0, 7.5, 0.2), (3.0, 2.6, 3.0))))
    sv = ton(4.5, 12)
    okoli = lambda P: np.minimum(np.minimum(telo(P), H.sdf(P)), P[:, 1] + 0.1)
    brich = M.koule((0, 4.6, -3.4), (3.1, 3.5, 3.4))
    d = {}
    d["Body"] = ((0, 4.9, 1.2), [M.sit(telo, (-6, 0, -5), (6, 11, 8), 320, lambda P, N, ao: M.uv_kuze(sv(P, N, ao) + 0.08, brisko=-brich(P)), True, stin=okoli)]
                 + [M.plamen((0, 8.2 - i * 1.3, 4.4 + i * 1.35), (0, 0.75, 0.8), 2.3 - 0.3 * i, 2.0 - 0.2 * i, ohen(0.15, 0.8), n=6, stran=6) for i in (0, 1)])
    hl = [H.lebka(650), H.usmev()] + H.nozdry() + H.tvare()
    hl += H.roh([(2.7, 3.2, 0.5, 1.05), (3.15, 4.7, 0.6, 0.9), (3.5, 5.7, 1.0, 0.55), (3.55, 6.25, 1.35, 0)], 0, n=6, stran=7)
    hl += [M.plamen((0, 3.9, -1.2), (0.05, 1, 0.12), 4.6, 2.9, ohen(0.18, 1.0), prohnuti=0.30, tloustka=0.85, n=8, stran=7),
           M.plamen((0.2, 3.9, 0.9), (0.02, 0.8, 0.75), 3.7, 2.5, ohen(0.16, 0.95), prohnuti=0.3, tloustka=0.8, n=7, stran=6),
           M.plamen((0, 2.8, 3.2), (0, 0.8, 1), 2.8, 1.9, ohen(0.14, 0.8), prohnuti=0.3, tloustka=0.7, n=6, stran=6)]
    for y, sm, l in ((-0.2, (1, 0.42, 0.55), 3.1), (-1.7, (1, 0.0, 0.7), 2.3)):
        hl += M.oba(M.plamen((4.1, y, 1.3), sm, l, 2.0, ohen(0.18, 0.8), prohnuti=0.18, tloustka=0.5, n=5, stran=6, vztah=(0.5, 0, -1)))
    d["Head"] = (H.bod(0, -2.6, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(110)]))
    for j, k in H.oci().items():
        d[j] = (None, [H.do(k)])
    for j, z, zadni in (("F", -1.7, False), ("B", 4.2, True)):
        n = noha(3.0, z, 3.2, 1.0, zadni, sv, 138, telo)
        d["Paw_%sR" % j] = ((2.9, 3.0, z), n)
    kr = kridlo((2.8, 7.2, 3.0), (4.2, 8.6, 3.6), (5.6, 10.0, 4.0), [((8.2, 11.6, 4.9), (10.4, 11.8, 6.3)), ((8.2, 9.2, 5.7), (10.1, 8.0, 7.2))],
                None, (5.2, 5.2, 7.0), 0.62, 0.34, ns=4, nt=4, stran=5, palec=0.55, vykroj=0.2)
    d["Wing_R"] = ((3.2, 7.4, 3.0), kr)
    d["Tail"] = ((0, 4.4, 5.6), [ocas([(0, 4.4, 4.8, 2.1), (0, 4.0, 7.0, 1.6), (0.3, 4.7, 9.0, 1.15), (0.5, 6.4, 10.0, 0.8), (0.5, 7.6, 10.1, 0.7)], 8, 8, sv)]
                 + plamen_ocasu((0.5, 7.6, 10.1), 4.9, 3.3, n=7, stran=7, vic=False))
    return d


def junior():
    H = Hlava(2, (0, 20.2, -7.4), 1.13, -3)
    telo = M.zrcadlo(M.spoj(3, M.koule((0, 10.0, -1.6), (4.3, 4.6, 4.8)), M.koule((0, 9.4, 5.0), (4.2, 4.1, 4.9)),
                            M.had([(0, 11.2, -2.6, 3.4), (0, 14.4, -4.8, 2.9), (0, 17.6, -6.0, 2.7)], 8)))
    sv = ton(8, 22)
    okoli = lambda P: np.minimum(np.minimum(telo(P), H.sdf(P)), P[:, 1] + 0.1)
    d = {}
    tb = [M.sit(telo, (-6.5, 3, -9), (6.5, 20, 11), 420, lambda P, N, ao: M.uv_kuze(sv(P, N, ao) + 0.04), True, stin=okoli)]
    tb.append(M.platy(telo, [(0, 15.4, -4.8, 8, 0.75), (0, 12.6, -3.2, 14, 0.85), (0, 10.0, -1.4, 34, 1.0), (0, 9.6, 1.6, 86, 1.0), (0, 9.4, 5.4, 96, 0.8)], 44, 6, platova(sv), sloupcu=6, vyska=0.3, zapust=0.3))
    tb += [M.plamen((0, y, z), (0, 0.8, 0.75), l, l * 0.8, ohen(0.14, 0.82), n=6, stran=5) for y, z, l in ((13.5, 0.6, 4.0), (13.1, 3.6, 3.8), (12.6, 6.8, 3.3))]
    d["Body"] = ((0, 9.8, 1.6), tb)
    hl = [H.lebka(720), H.usmev()] + H.nozdry() + H.tvare()
    hl += H.roh([(2.4, 3.0, 1.2, 1.05), (3.2, 4.6, 2.6, 0.92), (4.0, 6.0, 4.6, 0.66), (4.2, 7.6, 6.0, 0.32), (4.0, 8.4, 6.3, 0)], 3, n=9, stran=8)
    hl += [M.plamen((0, 3.9, -1.6), (0, 1, 0.45), 4.4, 2.5, ohen(0.14, 1.0), prohnuti=0.3, tloustka=0.7, n=8, stran=7),
           M.plamen((0, 3.8, 0.8), (0, 0.8, 0.85), 4.6, 2.6, ohen(0.12, 0.95), prohnuti=0.3, tloustka=0.7, n=8, stran=7),
           M.plamen((0, 3.0, 2.9), (0, 0.8, 0.95), 4.4, 2.4, ohen(0.12, 0.85), prohnuti=0.3, tloustka=0.65, n=7, stran=6)]
    for y, sm, l in ((0.2, (1, 0.5, 0.9), 4.4), (-1.5, (1, 0.02, 1.0), 3.3)):
        hl += M.oba(M.plamen((3.7, y, 1.6), sm, l, 2.1, ohen(0.16, 0.8), prohnuti=0.18, tloustka=0.45, n=5, stran=6, vztah=(0.5, 0, -1)))
    d["Head"] = (H.bod(0, -2.8, 1.4), H.do(hl))
    d["Beak"] = (H.bod(0, -1.9, -0.8), H.do([H.celist(140)]))
    for j, k in H.oci().items():
        d[j] = (None, [H.do(k)])
    d["Paw_FR"] = ((3.1, 7.4, -2.6), noha(3.1, -2.6, 7.6, 1.05, False, sv, 150, telo))
    d["Paw_BR"] = ((3.2, 7.6, 6.2), noha(3.2, 6.2, 7.8, 1.12, True, sv, 165, telo))
    kr = kridlo((2.8, 12.6, 1.2), (5.0, 15.0, 2.8), (7.2, 18.6, 2.6), [((11.2, 22.0, 4.6), (14.6, 23.2, 8.0)), ((11.4, 18.8, 6.2), (15.0, 17.6, 10.2)), ((9.6, 15.4, 7.2), (11.8, 12.6, 11.2))],
                None, (4.4, 10.4, 8.6), 0.72, 0.34, ns=3, nt=4, stran=5, palec=0.7)
    d["Wing_R"] = ((3.0, 12.8, 1.4), kr)
    d["Tail"] = ((0, 9.8, 8.6), [ocas([(0, 9.8, 7.2, 2.9), (-0.4, 8.6, 11.4, 2.2), (-1.8, 7.9, 15.4, 1.65), (-4.0, 9.2, 18.4, 1.2), (-5.4, 12.2, 19.8, 0.9), (-5.7, 13.6, 20.0, 0.8)], 11, 8, sv)]
                 + [M.plamen(p, (sx, 0.9, 0.6), l, l * 0.8, ohen(0.14, 0.75), n=5, stran=5) for p, sx, l in (((-0.2, 11.0, 10.4), 0, 2.2), ((-1.1, 9.9, 13.8), 0, 1.9))]
                 + plamen_ocasu((-5.7, 13.8, 20.0), 7.4, 4.4, n=7, stran=7, vic=True))
    return d


def platova(sv):
    def f(faze, x, P, N):
        s = 0.86 + 0.12 * N[:, 1] - 0.42 * np.where(faze < 0.01, 1, 0) - 0.12 * np.abs(x) ** 3
        return M.uv_kuze(s, brisko=np.full(len(faze), 9.0))
    return f


def adult():
    H = Hlava(3, (0, 40.8, -19.8), 1.66, -4)
    trup = [M.koule((0, 19.8, -6.8), (6.0, 7.2, 7.4)), M.koule((0, 18.8, 2.2), (5.0, 5.2, 8.6)), M.koule((0, 19.4, 9.6), (5.5, 5.7, 6.4))]
    krk_b = [(0, 21.5, -8.6, 5.2), (0, 27.6, -13.4, 4.3), (0, 33.8, -16.2, 3.8), (0, 38.6, -17.4, 3.7)]
    krk = M.had(krk_b, 12)
    telo = M.zrcadlo(M.spoj(4, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(4, *trup, krk))
    sv = ton(17, 40)
    okoli = lambda P: np.minimum(np.minimum(cely(P), H.sdf(P)), P[:, 1] + 0.1)
    kuze = lambda P, N, ao: M.uv_kuze(sv(P, N, ao) + 0.02)
    d = {}
    tb = [M.sit(telo, (-8, 10, -18), (8, 32, 18), 600, kuze, True, stin=okoli)]
    tb.append(M.platy(cely, [(0, 25.0, -10.6, 14, 0.80), (0, 20.8, -7.4, 24, 1.0), (0, 19.4, -4.6, 60, 1.0), (0, 19.0, 1.6, 90, 0.95), (0, 19.2, 8.4, 96, 0.75)], 46, 9, platova(sv), sloupcu=6, vyska=0.45, zapust=0.4))
    tb += [M.plamen((0, y, z), (0, 0.8, 0.8), l, l * 0.72, ohen(0.12, 0.85), n=6, stran=6) for y, z, l in ((25.8, -3.4, 7.6), (24.4, 1.4, 7.4), (24.0, 6.2, 7.0), (24.0, 10.8, 6.0))]
    d["Body"] = ((0, 19.4, 0.6), tb)
    nb = [M.sit(M.zrcadlo(krk), (-7, 16, -23), (7, 43, -2), 330, kuze, True, stin=okoli)]
    nb.append(M.platy(cely, [(0, 37.2, -17.0, 2, 0.9), (0, 33.0, -15.8, 8, 0.9), (0, 28.6, -13.4, 14, 0.88), (0, 23.4, -10.4, 14, 0.84)], 50, 7, platova(sv), sloupcu=6, vyska=0.45, zapust=0.4))
    nb += [M.plamen((0, y, z), (0, 0.72, 0.9), l, l * 0.66, ohen(0.12, 0.92), n=6, stran=6) for y, z, l in ((34.6, -13.2, 6.6), (31.0, -11.6, 7.6), (27.2, -8.4, 7.8))]
    d["Nape"] = ((0, 24.0, -10.4), nb)
    hl = [H.lebka(850), H.usmev()] + H.nozdry()
    hl += H.roh([(2.3, 2.9, 1.6, 1.15), (3.1, 4.4, 3.6, 1.02), (4.2, 5.4, 6.4, 0.78), (4.9, 6.9, 9.0, 0.45), (4.7, 9.0, 10.8, 0)], 4, n=10, stran=7)
    hl += [M.plamen((0, 3.6, -1.6), (0, 0.9, 0.7), 4.8, 2.6, ohen(0.12, 1.0), prohnuti=0.3, tloustka=0.65, n=8, stran=6),
           M.plamen((0, 3.6, 0.9), (0, 0.7, 0.95), 5.6, 2.9, ohen(0.12, 1.0), prohnuti=0.3, tloustka=0.65, n=8, stran=6),
           M.plamen((0, 3.2, 3.2), (0, 0.8, 0.95), 5.4, 2.6, ohen(0.12, 0.9), prohnuti=0.3, tloustka=0.6, n=7, stran=6)]
    for y, sm, l in ((0.9, (0.9, 0.55, 1.1), 5.0), (-0.7, (1, 0.12, 1.1), 4.6), (-2.2, (0.9, -0.3, 1.1), 3.4)):
        hl += M.oba(M.plamen((3.2, y, 1.9), sm, l, 2.0, ohen(0.14, 0.82), prohnuti=0.16, tloustka=0.42, n=6, stran=6, vztah=(0.5, 0, -1)))
    d["Head"] = (H.bod(0, -2.2, 2.2), H.do(hl))
    d["Beak"] = (H.bod(0, -1.8, -1.0), H.do([H.celist(170)]))
    for j, k in H.oci().items():
        d[j] = (None, [H.do(k)])
    d["Paw_FR"] = ((4.8, 17.0, -7.2), noha(4.8, -7.2, 16.4, 1.62, False, sv, 240, telo))
    d["Paw_BR"] = ((4.7, 17.0, 9.4), noha(4.7, 9.4, 17.0, 1.72, True, sv, 260, telo))
    kr = kridlo((3.8, 24.0, -4.0), (8.6, 29.4, 0.6), (12.6, 37.6, -1.6), [((19.0, 45.6, 4.0), (25.0, 50.0, 12.0)), ((20.0, 40.0, 8.6), (28.0, 39.6, 18.6)), ((17.6, 33.6, 11.2), (24.0, 29.0, 22.0))],
                (15.0, 22.0, 20.0), (5.0, 21.4, 13.6), 1.12, 0.45, ns=3, nt=4, stran=6)
    d["Wing_R"] = ((4.2, 24.2, -3.6), kr)
    d["Tail"] = ((0, 19.6, 13.6), [ocas([(0, 19.6, 11.0, 4.7), (-0.8, 16.4, 18.4, 3.7), (-3.4, 13.0, 25.4, 2.85), (-7.8, 12.0, 31.6, 2.15), (-12.6, 14.6, 35.6, 1.55), (-14.8, 19.2, 36.6, 1.15), (-15.0, 21.0, 36.6, 1.05)], 15, 9, sv)]
                 + [M.plamen(p, (sx, 0.9, 0.7), l, l * 0.75, ohen(0.12, 0.8), n=5, stran=5) for p, sx, l in (((-0.2, 21.6, 15.4), 0, 4.2), ((-1.6, 18.6, 21.0), -0.1, 3.7), ((-4.6, 15.4, 27.0), -0.2, 3.2), ((-8.6, 13.8, 31.8), -0.3, 2.7))]
                 + plamen_ocasu((-15.0, 21.4, 36.6), 12.0, 7.0, n=8, stran=7, vic=True))
    return d


def vladce():
    H = Hlava(4, (0, 71.5, -37.0), 2.55, -5)
    trup = [M.koule((0, 37.0, -13.5), (12.0, 14.0, 13.5)), M.koule((0, 34.0, 4.0), (9.2, 9.6, 16)), M.koule((0, 35.4, 18.6), (10.4, 11.0, 11.6)),
            M.koule((7.6, 40, -12.5), (6.0, 7.4, 7.6))]
    krk_b = [(0, 41.0, -16.0, 10.0), (0, 52.0, -25.0, 8.0), (0, 61.0, -30.2, 6.8), (0, 68.4, -32.6, 6.2)]
    krk = M.had(krk_b, 12)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = ton(32, 60)
    okoli = lambda P: np.minimum(np.minimum(cely(P), H.sdf(P)), P[:, 1] + 0.1)
    kuze = lambda P, N, ao: M.uv_kuze(sv(P, N, ao) + 0.02)
    d = {}
    tb = [M.sit(telo, (-17, 18, -36), (17, 62, 34), 710, kuze, True, stin=okoli)]
    tb.append(M.platy(cely, [(0, 48.0, -20.0, 14, 0.80), (0, 40.0, -15.0, 24, 1.0), (0, 36.0, -10.0, 60, 1.0), (0, 34.6, 3.0, 90, 0.95), (0, 35.0, 16.0, 96, 0.75)], 47, 10, platova(sv), sloupcu=6, vyska=0.9, zapust=0.8))
    tb += [M.plamen((0, y, z), (0, 0.8, 0.8), l, l * 0.68, ohen(0.10, 0.92), prohnuti=0.3, n=7, stran=6) for y, z, l in ((49.0, -8, 18.0), (43.6, 1.5, 17.0), (43.0, 11.0, 15.5), (43.6, 20, 13.0))]
    tb += M.oba(M.trubka([(12.0, 44.0, -14.0, 2.5), (16.0, 48.0, -13.0, 2.1), (19.0, 53.4, -10.6, 1.2), (19.6, 57.0, -8.6, 0)], 6, 7, kost, spodek=False))
    d["Body"] = ((0, 35.6, 1.0), tb)
    # Svitici trhliny: ve hre material Neon. Kazda je lomena cara (y, z) polozena na bok.
    trhliny = [[(50, -17), (45.5, -21.5), (42, -18.5), (37, -22.5)], [(41.5, 0), (37.5, 4.5), (35, 1.0), (29.5, 5.5)], [(42, 10), (38.4, 13.4), (35.4, 9.6), (31.5, 11.6)],
               [(63, -31), (59, -27.4), (56.4, -30.4), (52, -25.5)]]
    gl = []
    for t in trhliny:
        t = np.array(t, float)
        b = np.column_stack([np.interp(np.linspace(0, 3, 7), range(4), t[:, k]) for k in (0, 1)])
        P = M.paprsek(cely, np.column_stack([0 * b[:, 0], b]), v(1, 0, 0), 30)
        gl += M.oba(M.trubka(np.column_stack([P, [0.15, 0.62, 0.72, 0.72, 0.66, 0.5, 0.0]]), 7, 3, plna("zlata"), spodek=False))
    d["Glow"] = ((0, 35.6, 1.0), gl)
    nb = [M.sit(M.zrcadlo(krk), (-13, 30, -44), (13, 76, -4), 300, kuze, True, stin=okoli)]
    nb.append(M.platy(cely, [(0, 66.4, -32.0, 2, 0.9), (0, 59.4, -29.4, 8, 0.9), (0, 53.0, -25.4, 14, 0.88), (0, 45.0, -19.4, 14, 0.84)], 50, 7, platova(sv), sloupcu=6, vyska=0.9, zapust=0.8))
    for y, z, l in ((67.0, -27.6, 19.0), (59.6, -24.0, 21.0), (52.0, -17.4, 20.0)):
        nb.append(M.plamen((0, y, z), (0, 0.66, 1), l, l * 0.56, ohen(0.10, 1.0), prohnuti=0.32, tloustka=0.6, n=8, stran=7))
        nb += M.oba(M.plamen((3.2, y - 2.0, z - 0.4), (0.42, 0.42, 1), l * 0.72, l * 0.42, ohen(0.08, 0.85), prohnuti=0.28, tloustka=0.6, n=7, stran=6))
    d["Nape"] = ((0, 46.0, -19.6), nb)
    hl = [H.lebka(890), H.usmev()] + H.nozdry()
    hl += H.roh([(2.3, 2.8, 1.4, 1.25), (3.3, 4.3, 3.6, 1.14), (4.9, 4.9, 6.8, 0.92), (6.0, 6.0, 9.6, 0.62), (6.0, 7.8, 11.4, 0.32), (5.5, 9.2, 12.0, 0)], 5, n=12, stran=8)
    hl += H.roh([(3.4, 0.6, 2.4, 0.8), (4.7, 0.9, 4.2, 0.62), (5.9, 1.9, 6.0, 0.36), (6.2, 3.2, 7.2, 0)], 2, n=7, stran=6)
    hl += [M.plamen((0, 3.4, -2.2), (0, 1, 0.45), 6.4, 2.9, ohen(0.18, 1.0), prohnuti=0.3, tloustka=0.65, n=8, stran=7),
           M.plamen((0, 3.6, 0.2), (0, 1, 0.75), 8.6, 3.6, ohen(0.16, 1.0), prohnuti=0.32, tloustka=0.65, n=8, stran=7),
           M.plamen((0, 2.8, 2.8), (0, 0.62, 1), 8.0, 3.6, ohen(0.14, 1.0), prohnuti=0.32, tloustka=0.65, n=8, stran=7)]
    for y, sm, l in ((-1.0, (1, 0.0, 1.1), 4.8), (-2.4, (0.8, -0.35, 1.1), 3.8)):
        hl += M.oba(M.plamen((3.1, y, 1.9), sm, l, 2.0, ohen(0.12, 0.85), prohnuti=0.16, tloustka=0.42, n=6, stran=6, vztah=(0.5, 0, -1)))
    d["Head"] = (H.bod(0, -2.0, 2.2), H.do(hl))
    d["Beak"] = (H.bod(0, -1.8, -1.0), H.do([H.celist(190)]))
    for j, k in H.oci().items():
        d[j] = (None, [H.do(k)])
    d["Paw_FR"] = ((9.6, 32.0, -13.2), noha(9.6, -13.2, 31.0, 3.15, False, sv, 268, telo))
    d["Paw_BR"] = ((9.0, 32.0, 18.6), noha(9.0, 18.6, 32.0, 3.2, True, sv, 288, telo))
    kr = kridlo((7.4, 45.0, -7.0), (19.0, 53.0, 1.0), (29.0, 68.0, -3.0), [((42.0, 86.0, 2.0), (56.0, 95.0, 12.0)), ((47.0, 74.0, 7.0), (65.0, 75.0, 20.0)), ((44.0, 60.0, 10.0), (60.0, 53.0, 25.0)), ((36.0, 50.0, 11.0), (46.0, 37.0, 26.0))],
                (26.0, 35.0, 24.0), (8.6, 38.0, 20.0), 2.3, 0.8, ns=3, nt=5, stran=6)
    d["Wing_R"] = ((7.8, 45.4, -6.4), kr)
    d["Tail"] = ((0, 36.4, 26.0), [ocas([(0, 36.4, 20.0, 9.0), (-1.4, 30.0, 34.0, 7.2), (-6.4, 23.4, 47.0, 5.5), (-15.0, 21.0, 58.0, 4.1), (-24.4, 25.4, 65.0, 3.0), (-28.8, 34.0, 67.0, 2.3), (-29.4, 38.0, 67.0, 2.1)], 16, 10, sv)]
                 + [M.plamen(p, (sx, 0.9, 0.7), l, l * 0.7, ohen(0.10, 0.88), n=6, stran=5) for p, sx, l in (((-0.2, 41.0, 28.0), 0, 8.6), ((-1.8, 35.4, 37.0), -0.1, 7.8), ((-6.0, 28.8, 47.0), -0.2, 6.8), ((-12.2, 24.8, 55.0), -0.3, 6.0), ((-20.0, 25.0, 61.6), -0.4, 5.0))]
                 + plamen_ocasu((-29.4, 39.0, 67.0), 30.0, 16.0, n=9, stran=8, vic=True))
    return d


PODOBY = {1: baby, 2: junior, 3: adult, 4: vladce}


# ------------------------------------------------------------------ sestaveni

def postav(faze, mat):
    sb = bpy.data.collections.new("Cindrake_%d_%s" % (faze, JMENA[faze]))
    bpy.context.scene.collection.children.link(sb)
    objekty = []
    for jmeno, (kloub, kusy) in PODOBY[faze]().items():
        k = M.dohromady(kusy)
        zle = sum(int(M.prevracene(x.V, [(g[0], g[i], g[i + 1]) for g in x.F for i in range(1, len(g) - 1)], x.N).sum()) for x in kusy)
        if zle and not jmeno.startswith("Wing"):  # u kridel jde jen o uzky zadni okraj, ten miri jinam nez normaly blan
            x = max(kusy, key=lambda x: len(x.V))
            T = np.array([(g[0], g[i], g[i + 1]) for g in x.F for i in range(1, len(g) - 1)])
            print("  kde", x.V[T[M.prevracene(x.V, T, x.N)]].mean(1).round(1).tolist())
            print("POZOR prevracene plochy", faze, jmeno, zle)
        if kloub is None:  # oko, odlesk, vicko: pocatek uprostred, at se da splasknout
            kloub = (k.V.min(0) + k.V.max(0)) / 2
        dvojice = [(jmeno, k, np.array(kloub, float))]
        if jmeno.startswith(("Paw", "Wing")):
            dvojice.append((jmeno[:-1] + "L", k.zrcadlo(), np.array(kloub, float) * v(-1, 1, 1)))
        for j, kus, bod in dvojice:
            objekty.append(M.objekt(j, kus, bod, MERA[faze], mat, sb))
    return sb, objekty


def zpet_jmena(objekty, ven):
    """Blender duplicitam pridava .001; kazdy soubor ma mit ciste nazvy, tak se pred exportem prejmenuji."""
    for o in ven:
        o.name = o.data.name = "_" + o.name
    for o, j in objekty:
        o.name = o.data.name = j


def main():
    args = " ".join(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else ""
    ktere = [int(c) for c in args.split("faze=")[1].split()[0].split(",")] if "faze=" in args else [1, 2, 3, 4]
    snimky = args.split("snimky=")[1].split()[0].split(",") if "snimky=" in args else ["vse"]
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = M.material(paleta())
    hotove, souhrn = {}, {}
    for f in ktere:
        sb, ob = postav(f, mat)
        jm = [o.name.split(".")[0] for o in ob]
        hotove[f] = (sb, ob, jm)
        souhrn[JMENA[f]] = {"faze": f, "krok": KROK[f], "trojuhelniku": sum(o["troj"] for o in ob),
                            "dily": {j: {"pivot": list(o["pivot"]), "stred": list(o["stred"]), "velikost": list(o["velikost"]), "troj": o["troj"]} for j, o in zip(jm, ob)}}
        print("FAZE", f, JMENA[f], "trojuhelniku", souhrn[JMENA[f]]["trojuhelniku"], {j: o["troj"] for j, o in zip(jm, ob)}, "%.1fs" % (time.time() - START), flush=True)
    if "bez-exportu" not in args:
        for f, (sb, ob, jm) in hotove.items():
            zpet_jmena(list(zip(ob, jm)), [o for g, (_, x, _) in hotove.items() if g != f for o in x])
            M.export(ob, os.path.join(VEN, "Cindrake_%d_%s" % (f, JMENA[f])))
        with open(os.path.join(VEN, "cindrake_dily.json"), "w", encoding="utf-8") as s:
            json.dump(souhrn, s, indent=1)
        for f, (sb, ob, jm) in hotove.items():
            for o, j in zip(ob, jm):
                o.name = "%s.%s" % (JMENA[f], j)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(VEN, "Cindrake.blend"), compress=True)
    # Snimky: vicka jsou ve hre pruhledna, ukazou se jen pri mrknuti
    for _, (_, ob, jm) in hotove.items():
        for o, j in zip(ob, jm):
            o.hide_render = j.startswith("Lid")
    cam = M.platno(1600, 700)
    radit(cam, hotove, snimky)
    print("HOTOVO %.1fs" % (time.time() - START))


def radit(cam, hotove, snimky):
    sc = bpy.context.scene
    vse = "vse" in snimky
    def jen(f):
        for g, (sb, _, _) in hotove.items():
            sb.hide_render = f is not None and g != f
    if (vse or "rada" in snimky) and len(hotove) == 4:
        x = {1: 0, 2: 2.3, 3: 6.0, 4: 14.0}
        jen(None)
        rodice = []
        for f, (sb, ob, _) in hotove.items():
            e = bpy.data.objects.new("Otoc%d" % f, None)
            sc.collection.objects.link(e)
            for o in ob:
                o.parent = e
            e.location = (-x[f], 0, 0)
            e.rotation_euler[2] = math.radians(-26)
            rodice.append(e)
        sc.render.resolution_x, sc.render.resolution_y = 1600, 700
        M.vyfot(cam, os.path.join(VEN, "Cindrake_faze.png"), (-10.4, 4.75, 0), (-10.4, 11.4, -60), 26.5)
        for e in rodice:
            e.location = (0, 0, 0); e.rotation_euler[2] = 0
    sc.render.resolution_x, sc.render.resolution_y = 1100, 1000
    vyska = {f: KOSTEK[f][0] * MERA[f] for f in KOSTEK}
    pohledy = {"detail": (-0.62, 0.22, -1), "hlava": (-0.55, 0.1, -1), "zepredu": (0, 0.12, -1), "bok": (-1, 0.1, 0.0), "zezadu": (0.7, 0.45, 1)}
    for f in hotove:
        if "mimika-%d" % f in snimky:  # mrknuti a otevrena tlama jako v PohybMazlicka
            jen(f)
            _, ob, jm = hotove[f]
            for o, j in zip(ob, jm):
                o.hide_render = j[:3] in ("Eye", "Shi")
                if j == "Beak":
                    o.location.z -= 0.55 * KROK[f]
            h = vyska[f]
            c = next(o for o, j in zip(ob, jm) if j == "Head")["stred"]
            d = np.array((-0.45, -0.05, -1)) * h * (2.6 if f == 1 else 1.5)
            M.vyfot(cam, os.path.join(VEN, "Cindrake_%d_%s_mimika.png" % (f, JMENA[f])), c, np.array(c) + d, mm=85)
            for o, j in zip(ob, jm):
                o.hide_render = j.startswith("Lid")
                if j == "Beak":
                    o.location.z += 0.55 * KROK[f]
        if "pohyb-%d" % f in snimky:  # zkouska kloubu: vsechno vychylene vic, nez kolik dela hra
            jen(f)
            _, ob, jm = hotove[f]
            hl = next(o for o, j in zip(ob, jm) if j == "Head")
            bpy.context.view_layer.update()
            for o, j in zip(ob, jm):  # tvar jde s hlavou
                if j[:3] in ("Eye", "Shi", "Lid", "Bea"):
                    o.parent, o.matrix_parent_inverse = hl, hl.matrix_world.inverted()
            for o, j in zip(ob, jm):
                x, y, z = {"Hea": (-10, 8, 14), "Tai": (0, 0, 18)}.get(j[:3], (0, 0, 0))
                if j.startswith("Wing"):
                    y = 22 if j.endswith("R") else -22
                if j.startswith("Paw"):
                    x = 24 if j in ("Paw_FR", "Paw_BL") else -24
                o.rotation_euler = [math.radians(a) for a in (x, -y if j.startswith("Wing") else y, z)]
            h = vyska[f]
            d = np.array((-0.8, 0.2, -0.7)) * h * (3.6 if f < 4 else 4.6)
            M.vyfot(cam, os.path.join(VEN, "Cindrake_%d_%s_pohyb.png" % (f, JMENA[f])), v(0, h / 2, h * 0.1), v(0, h / 2, h * 0.1) + d, mm=85)
            for o in ob:
                o.rotation_euler, o.parent = (0, 0, 0), None
        for p, smer in pohledy.items():
            klic = "%s-%d" % (p, f)
            if not (klic in snimky or p in snimky or (vse and p == "detail")):
                continue
            jen(f)
            h = vyska[f]
            d = np.array(smer) / np.linalg.norm(smer) * h * (4.6 if f != 4 else 5.6)
            cil = v(0, h * 0.5, h * 0.12)
            if p == "hlava":
                _, ob, jm = hotove[f]
                cil = np.array(next(o for o, j in zip(ob, jm) if j == "Head")["stred"])
                d *= 0.5
            M.vyfot(cam, os.path.join(VEN, "Cindrake_%d_%s_%s.png" % (f, JMENA[f], p)), cil, cil + d, mm=85)


main()
