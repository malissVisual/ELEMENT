"""Dunerake (poustni fenek): ctyri podoby, kazda s vlastni siluetou. Znak druhu jsou obri usi a tyrkysovy drahokam.

  blender --background --factory-startup -t 4 --python tools/blender/peti_dunerake.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

1 Baby   = drobecek, usi vetsi nez on sam, svetly pisek
2 Junior = hravy poklon: predek dole, zadek a hunaty ocas nahore, jedno ucho klopi, zlaty pisek
3 Adult  = vysoka stihla liska, hriva ve trech vrstvach jako duny, dlouhy ocas za sebou, rezava
4 Max    = poustni vladce: vejir peti ocasu se zaricimi spickami, zlaty nahrdelnik, celenka a naramky, tmava siena
"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
import pomoc_c as P_
from mazlici import v

VEN = os.path.join(P_.KOREN, "dunerake")
MERA = {1: 0.0580, 2: 0.0840, 3: 0.0700, 4: 0.0800}

TYRKYS = [(0, 0xB8FFF4), (0.3, 0x4CD8E0), (0.65, 0x1C8AB4), (1, 0x103A60)]


def paleta():
    KREM = [(0, 0xD8B888), (0.35, 0xF6DDB0), (0.7, 0xFFF1CF), (1, 0xFFFAEC)]
    return M.Paleta(
        os.path.join(VEN, "Dunerake_paleta.png"),
        kuze={
            "baby": ([(0, 0xF0D8B4), (0.35, 0xFFF2DA), (0.7, 0xFFFBF0), (1, 0xFFFFFF)], [(0, 0xE4AE68), (0.25, 0xF2C480), (0.5, 0xFFD89C), (0.75, 0xFFE4B4), (1, 0xFFF0CE)],
                     [(0, 0xB87848), (0.4, 0xD0905C), (0.8, 0xE0A872), (1, 0xECBC8A)], 0.04),
            "junior": (KREM, [(0, 0xCC7C1C), (0.25, 0xE69A2C), (0.5, 0xF8B440), (0.75, 0xFFC658), (1, 0xFFD87C)],
                       [(0, 0x6E3420), (0.4, 0x8D4833), (0.8, 0xA85C3E), (1, 0xC07450)], 0.04),
            "adult": (KREM, [(0, 0x9C3E12), (0.25, 0xBC521C), (0.5, 0xD86A28), (0.75, 0xE88038), (1, 0xF49C54)],
                      [(0, 0x301418), (0.4, 0x4C201C), (0.8, 0x633024), (1, 0x7E4230)], 0.08),
            "max": ([(0, 0xB88C5C), (0.35, 0xE4C48C), (0.7, 0xFAE6BC), (1, 0xFFF4DC)], [(0, 0x4A1C14), (0.25, 0x682A1A), (0.5, 0x883A22), (0.75, 0xA04C2C), (1, 0xBC643C)],
                    [(0, 0x1C0C10), (0.4, 0x301418), (0.8, 0x482020), (1, 0x5E2E2A)], 0.10),
        },
        prechody={
            "ucho": [(0, 0xF0A880), (0.5, 0xFFCFA6), (1, 0xFFEFD2)],
            "duna1": [(0, 0x7A3420), (0.4, 0xAC5229), (0.75, 0xDB822C), (1, 0xF5B34C)],
            "duna2": [(0, 0xAC5229), (0.4, 0xE08A34), (0.75, 0xFFC060), (1, 0xFFE29C)],
            "duna3": [(0, 0xE09A44), (0.4, 0xFFCF7A), (0.75, 0xFFF1CF), (1, 0xFFFAEC)],
            "zlato": [(0, 0x9A5C08), (0.3, 0xD98F14), (0.6, 0xFFC531), (0.85, 0xFFE070), (1, 0xFFF6C0)],
            "tyrkys": [(0, 0x145C8C), (0.35, 0x2498C8), (0.65, 0x38C8E0), (0.85, 0x8AF0F0), (1, 0xE0FFFC)],
            "ocas": [(0, 0x5A2418), (0.3, 0x8A3E22), (0.55, 0xD07A30), (0.8, 0xF8C064), (1, 0xFFF1CF)],
            "drap": [(0, 0xD8B888), (0.5, 0xFFF1CF), (1, 0xFFFAEC)],
        },
        plne={"tma": 0x4A1420, "bila": 0xFFFFFF, "nos": 0x2A1A22, "tvar": 0xFF9A78, "rasa": 0x3A1C20, "zar": 0x35F5E6},
        oci=[P_.malba_oka((0.52, 0.60), TYRKYS, okraj=0x1E1218), P_.malba_oka((0.26, 0.78), TYRKYS, 0.66, okraj=0x20100F),
             P_.malba_oka((0.18, 0.80), [(0, 0xF0FFFA), (0.4, 0x5CF4EC), (0.8, 0x1CA8C8), (1, 0x104A70)], 0.70, okraj=0x180A0C)],
    )


PALETA = None


def srst(B, druh=None, od=0.0, po=1.0, zaklad=0.52):
    """Chomac: z prechodu (duny), nebo v barve kuze."""
    if druh:
        return lambda t, s, lic, N: B.prechod(druh, od + (po - od) * t, 0.74 + 0.22 * N[:, 1] - 0.12 * np.abs(s) * (1 - t))
    return lambda t, s, lic, N: B.kuze(zaklad + 0.28 * t + 0.08 * N[:, 1])


def svetla(B):
    return lambda t, s, lic, N: B.kuze(0.26 + 0.60 * t - 0.10 * np.abs(s) * (1 - t) + 0.08 * N[:, 1], brisko=np.full(len(t), 9.0))


def ucho(B, body, normala, tmave=0.70, **jak):
    s = lambda t, s, lic, N: B.kuze(0.60 + 0.18 * N[:, 1] - (0 if lic else 0.05), znak=(t - tmave - 0.06 * np.abs(s)) * 12)
    return P_.ucho(body, normala, s, lambda u: B.prechod("ucho", 0.05 + 0.9 * u, 0.9), miska=0.42, okraj=0.70, **jak)


def licha(H, *licka):
    """Svetla maska: cumak a lice. licka = (stred, polomery) vpravo, zrcadli se."""
    f = M.zrcadlo(M.spoj(0.8, H.brisko, *[M.koule(*x) for x in licka]))
    H.brisko = f


def drahokam(B, f, od, smer, r, sirka=0.72, nahoru=(0, 1, 0), ram=True):
    """Kosoctverec v zlatem ramu na povrchu f. Vrati (ram, kamen)."""
    o = lambda k: [(0, 1.0 * k), (0.5 * sirka * k, 0.5 * k), (sirka * k, 0), (0.5 * sirka * k, -0.5 * k), (0, -1.0 * k), (-0.5 * sirka * k, -0.5 * k), (-sirka * k, 0), (-0.5 * sirka * k, 0.5 * k)]
    zl = [M.stit(f, od, smer, o(r * 1.42), r * 0.30, lambda s: B.prechod("zlato", 0.25 + 0.75 * s, 0.95), nahoru=nahoru)] if ram else []
    return zl, [M.stit(f, od, smer, o(r), r * 0.62, lambda s: B.prechod("tyrkys", 0.15 + 0.85 * s, 0.95), nahoru=nahoru)]


def hunaty(B, body, n, stran, bila=0.70, zub=0.05, zaklad=0.54):
    """Hunaty ocas s bilou spickou a zubatym prechodem."""
    def barva(t, u, P, N):
        return B.kuze(zaklad + 0.16 * N[:, 1] + 0.10 * t, brisko=(t - bila + zub * np.sin(3 * u + 0.4)) * 22, znak=(0.16 - t) * 14)
    return M.trubka(body, n, stran, barva, spodek=False)


def chmyri(B, body, kde):
    """Chomace vyrustajici z ocasu sikmo ke spicce. kde = [(t, uhel, delka, sirka, bila)], uhel 0 = nahoru."""
    p = M.krivka(body, 61)
    ven = []
    for t, u, l, w, bila in kde:
        i = int(t * 60)
        osa = M.norm(p[min(i + 2, 60), :3] - p[i - 2, :3])
        e1 = v(0, 0, -1) if abs(osa[1]) > 0.75 else v(0, 1, 0)
        e1 = M.norm(e1 - (e1 @ osa) * osa); e2 = np.cross(osa, e1)
        r = e1 * np.cos(np.radians(u)) + e2 * np.sin(np.radians(u))
        ven.append(P_.pero(p[i, :3] + r * (p[i, 3] - 0.7), osa + 0.42 * r, r, l, w, svetla(B) if bila else srst(B, zaklad=0.56), ohyb=0.10, nt=4, tloustka=0.4))
    return ven


def zlato(B):
    return lambda P, N: B.prechod("zlato", 0.50 + 0.38 * N[:, 1] - 0.15 * N[:, 2], 0.95)


# ------------------------------------------------------------------ podoby

def baby():
    B = M.Barvy(PALETA, "baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0, lebka=((0, 0.2, 0.2), (5.4, 4.4, 4.6)), tvar=((3.0, -1.5, -0.8), (3.0, 2.4, 3.1)),
                                cumak=((0, -1.5, -3.6), (1.8, 1.25, 2.0)), spicka=((0, -1.3, -5.0), (0.95, 0.75, 1.0)),
                                celist=((0, -2.35, -4.0), (0.95, 0.55, 1.6)), brada=((0, -2.4, -2.4), (1.4, 0.75, 1.5)),
                                brisko=((0, -2.2, -5.0), (2.3, 1.5, 3.0)), oko=(v(2.2, 0.15, -1.0), v(0.36, 0.02, -1)), oko_mira=(1.62, 2.02)),
                (0, 9.0, -1.4), 1.10, 0)
    licha(H, ((3.6, -2.5, -2.0), (2.6, 1.5, 3.4)))
    telo = M.zrcadlo(M.spoj(2.3, M.koule((0, 3.8, 1.4), (3.4, 3.2, 4.0)), M.koule((0, 5.6, 0.0), (2.6, 2.2, 2.6))))
    sv = M.ton(4, 11)
    hrud = M.koule((0, 3.8, -2.8), (2.4, 2.6, 2.4))
    d = {}
    d["Body"] = ((0, 3.9, 1.2), [P_.sit(telo, 320, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-hrud(P)), stin=P_.okoli(telo, H.sdf))]
                 + P_.naprsenka(telo, ((5.8, 3.0, 2.8),), 1.3, svetla(B), zapust=0.5, sklon=0.3))
    hl = [H.lebka(640), P_.cumacek(H, -0.92, 0.48, lambda P, N: B.plna("nos", len(P)))] + H.tvare()
    # usi vetsi nez cela hlava
    hl += M.oba(ucho(B, [(2.7, 2.2, 0.8, 2.1), (5.2, 5.8, 0.8, 3.7), (8.0, 10.0, 0.9, 3.4), (10.2, 13.8, 1.2, 1.7), (11.6, 16.4, 1.4, 0)], (0.22, 0.05, -1), 0.80, nt=9, tloustka=0.07))
    for y, l in ((-0.9, 2.9), (-2.1, 2.5)):  # licni chmyri
        hl += M.oba(P_.pero((4.5, y, -0.4), (1, -0.05 + 0.10 * y, 0.45), (0.45, 0, -1), l, 1.9, svetla(B)))
    hl += M.oba(P_.pero((0.2, 4.2, -1.2), (0.45, 1, -0.1), (0, 0.3, -1), 2.4, 1.5, srst(B))) + [P_.pero((0, 4.1, -1.6), (0, 1, -0.2), (0, 0.3, -1), 3.0, 1.7, srst(B, zaklad=0.6))]
    _, k = drahokam(B, H.f, (0, 0, 0), (0, 0.62, -1), 0.85, ram=False)
    hl += k
    d["Head"] = (H.bod(0, -2.6, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(100, 0.54)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.25, -1.72, 0.32, 0.50, 0.095, -1.2))
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, znak=(1.7 - P[:, 1]) * 5)
    d["Paw_FR"] = ((2.0, 2.9, -1.6), P_.noha(2.1, -1.8, 3.0, 0.82, False, kuze, 170))
    d["Paw_BR"] = ((2.6, 2.6, 3.2), P_.noha(2.7, 3.2, 2.8, 0.88, True, kuze, 170))
    d["Tail"] = ((0, 3.4, 4.6), [hunaty(B, [(0, 3.4, 4.2, 0.9), (-1.6, 3.6, 7.0, 1.5), (-4.4, 4.4, 8.8, 2.2), (-6.8, 6.4, 8.6, 1.9), (-7.8, 9.0, 7.6, 0)], 10, 9, 0.62)])
    return d


def junior():
    B = M.Barvy(PALETA, "junior")
    H = M.Hlava(B, M.tvar_hlavy(0.15, lebka=((0, 0.3, 0.3), (4.8, 4.1, 4.5)), tvar=((2.6, -1.2, -0.9), (2.7, 2.2, 3.0)),
                                cumak=((0, -1.2, -3.9), (1.9, 1.4, 2.5)), spicka=((0, -1.1, -6.0), (1.05, 0.85, 1.2)), hrbolky=None,
                                celist=((0, -2.2, -4.7), (1.05, 0.62, 2.2)), brada=((0, -2.3, -2.5), (1.6, 0.85, 1.7)),
                                brisko=((0, -2.0, -6.0), (2.4, 1.6, 3.8)), oko=(v(2.1, 0.55, -1.0), v(0.38, 0.03, -1)), oko_mira=(1.42, 1.74), oko_natoceni=8),
                (0, 14.4, -9.6), 1.08, -4)
    licha(H, ((3.4, -2.2, -2.2), (2.3, 1.6, 3.4)))
    # hravy poklon: hrud nizko, zadek vysoko
    telo = M.zrcadlo(M.spoj(3.2, M.koule((0, 6.8, -5.2), (3.9, 4.0, 4.2)), M.koule((0, 9.4, 0.4), (3.3, 3.3, 4.6), M.otoceni(-24)), M.koule((0, 12.2, 5.4), (4.0, 4.3, 4.6)), M.koule((0, 10.2, -7.6), (2.6, 2.7, 2.6))))
    sv = M.ton(8, 18)
    hrud = M.koule((0, 7.6, -9.4), (4.4, 5.2, 4.6))
    d = {}
    tb = [P_.sit(telo, 520, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, brisko=-hrud(P)), stin=P_.okoli(telo, H.sdf))]
    # prvni nacechrany limec
    osa = v(0, -0.75, 0.55)
    tb += P_.limec(telo, (0, 9.8, -6.4), osa, (0, 36, 72, 108, 144, 180), 6.0, 4.4, svetla(B), pryc=1.15, ohyb=-0.22, zapust=0.6, nahoru=(0, 1, 1), nt=4)

    d["Body"] = ((0, 9.4, 0.4), tb)
    hl = [H.lebka(720), P_.cumacek(H, -0.72, 0.52, lambda P, N: B.plna("nos", len(P)))]
    hl.append(ucho(B, [(2.4, 2.4, 0.9, 1.7), (4.2, 5.8, 1.0, 2.8), (6.2, 9.8, 1.2, 2.6), (7.6, 13.0, 1.8, 1.3), (8.4, 15.2, 2.4, 0)], (0.30, 0.05, -1), 0.70, nt=9))
    hl.append(ucho(B, [(-2.4, 2.4, 0.9, 1.7), (-4.0, 5.6, 1.0, 2.6), (-6.4, 8.8, 0.6, 2.4), (-10.0, 10.0, -0.6, 1.75), (-13.0, 8.4, -1.8, 1.05), (-14.2, 5.6, -2.6, 0)], (-0.30, 0.10, -1), 0.72, nt=11))
    for y, l, w in ((-0.5, 4.4, 2.2), (-1.9, 3.6, 2.0)):
        hl += M.oba(P_.pero((3.8, y, 0.0), (1, 0.05 + 0.12 * y, 0.55), (0.5, 0, -1), l, w, svetla(B)))
    hl += [P_.pero((0.3, 4.0, -1.0), (0.35, 1, -0.35), (0, 0.4, -1), 3.8, 2.0, srst(B, zaklad=0.6), bokem=0.3), P_.pero((-0.4, 4.0, -0.8), (-0.6, 1, -0.1), (0, 0.4, -1), 3.0, 1.7, srst(B)), P_.pero((0.8, 3.9, -0.4), (0.9, 0.8, 0.1), (0, 0.4, -1), 2.6, 1.5, srst(B))]
    z, k = drahokam(B, H.f, (0, 0, 0), (0, 0.55, -1), 0.95)
    hl += z + k
    d["Head"] = (H.bod(0, -2.6, 1.6), H.do(hl))
    d["Beak"] = (H.bod(0, -1.9, -0.8), H.do([H.celist(130, 0.58)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.55, -1.58, 0.32, 0.85, 0.10, -1.05))
    pon = lambda y: (lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02, znak=(y - P[:, 1]) * 3))
    d["Paw_FR"] = ((3.0, 6.0, -6.4), P_.noha(3.2, -7.8, 5.8, 1.00, False, pon(3.4), 210, chodidlo=1.35))
    d["Paw_BR"] = ((3.2, 10.4, 5.8), P_.noha(3.4, 6.0, 11.0, 1.16, True, pon(4.8), 260, tenka=0.92))
    oc = [(0, 14.0, 8.4, 1.4), (0.6, 17.0, 11.6, 2.4), (-0.6, 21.4, 13.4, 3.7), (-3.4, 26.2, 12.6, 3.8), (-6.6, 30.0, 10.0, 2.5), (-9.4, 31.8, 7.8, 0)]
    tl = [hunaty(B, oc, 18, 12, 0.64)]
    d["Tail"] = ((0, 13.6, 8.8), tl)
    return d


def adult():
    B = M.Barvy(PALETA, "adult")
    H = M.Hlava(B, M.tvar_hlavy(0.6, lebka=((0, 0.3, 0.4), (4.0, 3.5, 4.4)), tvar=((2.2, -0.9, -0.6), (2.3, 1.9, 3.2)),
                                cumak=((0, -0.9, -4.4), (1.7, 1.35, 3.2)), spicka=((0, -1.0, -7.6), (0.95, 0.80, 1.5)), prechod=1.6, hrbolky=None,
                                celist=((0, -1.95, -5.6), (0.95, 0.60, 3.0)), brada=((0, -2.0, -2.6), (1.7, 0.85, 2.2)),
                                brisko=((0, -2.0, -7.0), (2.0, 1.55, 5.0)), oboci=0.0,
                                oko=(v(1.8, 0.45, -1.0), v(0.42, 0.04, -1)), oko_mira=(1.30, 1.02), oko_natoceni=18, oko_obraz=1, oko_dilku=26,
                                lesky=((0.32, 0.26, 0.21, 12), (-0.30, -0.34, 0.11, 8))),
                (0, 42.6, -16.8), 1.34, 2)
    licha(H, ((3.2, -1.9, -2.4), (2.0, 1.5, 3.6)))
    trup = [M.koule((0, 22.4, -7.4), (4.8, 6.6, 6.4)), M.koule((0, 24.0, 2.0), (3.3, 3.8, 8.4)), M.koule((0, 23.8, 10.6), (4.2, 5.0, 5.8))]
    krk_b = [(0, 26.0, -9.0, 4.4), (0, 33.0, -12.4, 3.2), (0, 39.4, -14.6, 2.8)]
    krk = M.had(krk_b, 10)
    telo = M.zrcadlo(M.spoj(3.5, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(3.5, *trup, krk))
    sv = M.ton(20, 30)
    hrud = M.had([(0, 30, -15.0, 2.4), (0, 36.0, -16.4, 2.1), (0, 41.0, -18.4, 2.2)], 10)
    hrbet = lambda P, N: (N[:, 1] - 0.62) * 8 - 6 * (P[:, 2] < -9)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.05, brisko=-hrud(P), znak=hrbet(P, N))
    vse = P_.okoli(cely, H.sdf)
    d = {}
    tb = [P_.sit(telo, 700, kuze, stin=vse, jemnost=60)]
    # hriva ve trech vrstvach jako navate duny
    osa = v(0, -0.72, 0.62)
    lm = dict(ohyb=-0.10, zapust=1.0, nahoru=(0, 1, 1), nt=4, profil=(0.7, 1.0, 0.86, 0.48, 0), zlom=-0.22)
    delka = lambda a, b: (lambda u: a + (b - a) * u / 180)
    for c, uhly, l, w, dr, pr in (((0, 27.0, -9.4), (18, 54, 90, 126, 162), delka(10.6, 9.6), 7.0, "duna1", 0.62), ((0, 30.0, -11.0), (0, 36, 72, 108, 144, 180), delka(9.8, 9.0), 6.2, "duna2", 0.74), ((0, 33.0, -12.4), (18, 54, 90, 126, 162), delka(8.4, 8.0), 5.8, "duna3", 0.86)):
        tb += P_.limec(cely, c, osa, uhly, l, w, srst(B, dr), pryc=pr, **lm)
    d["Body"] = ((0, 23.4, 1.4), tb)
    d["Nape"] = ((0, 30.0, -11.0), [P_.sit(M.zrcadlo(krk), 300, kuze, stin=vse)])
    hl = [H.lebka(860), P_.cumacek(H, -0.72, 0.56, lambda P, N: B.plna("nos", len(P)))]
    hl += M.oba(ucho(B, [(2.0, 2.4, 0.8, 1.4), (3.2, 5.6, 1.2, 2.3), (4.6, 9.4, 1.8, 2.1), (5.6, 12.6, 2.8, 1.1), (6.2, 15.0, 3.8, 0)], (0.38, 0.05, -1), 0.52, nt=9))
    for y, l, w, dr in ((0.2, 5.8, 2.1, None), (-1.2, 5.6, 2.2, 1), (-2.4, 4.6, 2.0, 1)):
        hl += M.oba(P_.pero((3.1, y, 0.0), (0.85, 0.05 + 0.14 * y, 0.9), (0.8, 0, -0.6), l, w, svetla(B) if dr else srst(B)))
    for s in (-1, 1):  # licene oci: horni linka a slzna carka
        hl.append(M.cara(H.f, M.paprsek(H.f, np.array([(0.55 * s, 0.75, -1.0), (1.6 * s, 1.45, -1.0), (3.1 * s, 1.90, -0.5)]), v(0.38 * s, 0, -1), 14), 0.30, B.jedna("rasa"), n=7, stran=5, ven=0.08))
        hl.append(M.cara(H.f, M.paprsek(H.f, np.array([(1.35 * s, -0.25, -1.2), (1.05 * s, -0.75, -1.6), (0.75 * s, -1.0, -2.2)]), v(0.50 * s, 0, -1), 14), 0.17, B.jedna("rasa"), n=5, stran=3, ven=0.03))
    z, k = drahokam(B, H.f, (0, 0, 0), (0, 0.55, -1), 1.05)
    hl += z + k
    d["Head"] = (H.bod(0, -1.8, 2.0), H.do(hl))
    d["Beak"] = (H.bod(0, -1.6, -1.0), H.do([H.celist(150, 0.64)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.35, -1.55, 0.16, 0.60, 0.095, -1.05))
    pon = lambda y: (lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.03, znak=(y - P[:, 1]) * 2))
    d["Paw_FR"] = ((3.4, 21.2, -7.8), P_.noha(3.5, -8.0, 21.0, 1.12, False, pon(9.6), 270, tenka=0.84))
    d["Paw_BR"] = ((3.6, 21.8, 10.4), P_.noha(3.8, 10.2, 21.6, 1.30, True, pon(9.6), 300, tenka=0.80))
    oc = [(0, 24.6, 14.4, 1.7), (0.4, 23.6, 20.0, 2.4), (1.2, 21.6, 27.0, 4.2), (2.4, 21.8, 35.0, 5.4), (3.8, 25.6, 42.4, 4.8), (5.0, 31.6, 47.4, 2.8), (5.6, 37.0, 49.6, 0)]
    tl = [hunaty(B, oc, 16, 11, 0.64, 0.05)]
    tl += chmyri(B, oc, ((0.26, 0, 8.4, 5.0, 0), (0.30, 90, 8.0, 5.0, 0), (0.30, -90, 8.0, 5.0, 0), (0.42, 45, 8.4, 5.2, 0), (0.42, -45, 8.4, 5.2, 0), (0.62, 0, 7.4, 4.8, 1), (0.60, 100, 7.4, 4.8, 1), (0.60, -100, 7.4, 4.8, 1)))
    d["Tail"] = ((0, 24.4, 15.6), tl)
    return d


def vladce():
    B = M.Barvy(PALETA, "max")
    H = M.Hlava(B, M.tvar_hlavy(0.85, lebka=((0, 0.3, 0.4), (4.4, 3.8, 4.7)), tvar=((2.6, -1.0, -0.6), (2.6, 2.3, 3.4)),
                                cumak=((0, -0.9, -4.6), (2.1, 1.7, 3.3)), spicka=((0, -1.0, -7.8), (1.3, 1.05, 1.6)), prechod=1.7, hrbolky=None,
                                celist=((0, -2.25, -5.6), (1.3, 0.80, 3.0)), brada=((0, -2.5, -2.5), (2.2, 1.1, 2.3)),
                                brisko=((0, -2.1, -7.2), (2.4, 1.8, 5.0)), oboci=0.8, oboci_kde=(2.3, 1.85, -3.2), oboci_sklon=20,
                                oko=(v(2.0, 0.45, -1.2), v(0.44, 0.04, -1)), oko_mira=(1.45, 1.08), oko_natoceni=16, oko_obraz=2, oko_dilku=26,
                                lesky=((0.32, 0.22, 0.20, 12),)),
                (0, 64.0, -30.0), 2.45, -2)
    licha(H, ((3.4, -2.2, -2.4), (2.2, 1.7, 3.8)))
    trup = [M.koule((0, 38.0, -11.0), (13.4, 15.6, 14.0)), M.koule((0, 38.0, 5.0), (9.2, 9.6, 16)), M.koule((0, 37.4, 18.6), (10.6, 11.6, 11.8))]
    krk_b = [(0, 45.0, -14.6, 11.6), (0, 53.6, -20.6, 9.0), (0, 60.4, -24.8, 7.8)]
    krk = M.had(krk_b, 9)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(32, 46)
    hrud = M.had([(0, 24, -25, 6.6), (0, 40, -29, 7.6), (0, 56, -32, 5.4)], 8)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-hrud(P) * 0.6, znak=(N[:, 1] - 0.55) * 6)
    vse = P_.okoli(cely, H.sdf)
    zar, au = B.jedna("zar"), zlato(B)
    d = {}
    tb = [P_.sit(telo, 580, kuze, stin=vse)]
    lm = dict(zapust=1.8, nahoru=(0, 1, 1), nt=4, profil=(0.7, 1.0, 0.86, 0.48, 0), zlom=-0.22)
    osa = v(0, -0.62, 0.78)
    for c, uhly, l, w, dr, pr in (((0, 45.0, -13.4), (0, 32, 64, 96, 128), 23, 13.0, "duna1", 0.62), ((0, 50.0, -17.6), (16, 48, 80, 112), 21, 12.4, "duna2", 0.80)):
        tb += P_.limec(cely, c, osa, uhly, l, w, srst(B, dr), pryc=pr, ohyb=-0.12, **lm)
    # zlaty nahrdelnik: pas platu pres hrud, uprostred velky drahokam
    for u in (0, 22, 44, 66):
        a = np.radians(u)
        r = v(np.sin(a), 0, -np.cos(a))
        zv = 5.6 * (u / 66) ** 1.6
        k = M.stit(cely, (0, 45.5 + zv, -14), r, [(-2.5, 3.0), (2.5, 3.0), (2.7, -2.2), (0, -5.4), (-2.7, -2.2)], 1.3, lambda s: B.prechod("zlato", 0.25 + 0.75 * s, 0.95))
        tb += [k] if u == 0 else M.oba(k)
        if u:
            _, g = drahokam(B, cely, (0, 44.9 + zv, -14), r, 1.7, ram=False)
            g = [x.presun(r * 0.9) for x in g]
            tb += [y for x in g for y in M.oba(x)]
    for i, (z, l) in enumerate(((4.0, 11.0), (11.0, 11.0), (18.0, 10.0))):  # chomace na hrbete
        y = float(M.paprsek(cely, v(0, 37, z), v(0, 1, 0))[0][1])
        tb.append(P_.pero((0, y - 1.0, z), (0, 0.50, 1), (0, 1, -0.5), l, 7.4, srst(B, "duna1")))
    d["Body"] = ((0, 38.0, 1.6), tb)
    z, k = drahokam(B, cely, (0, 40.4, -14), (0, -0.08, -1), 3.6, 0.8)
    d["Body"][1].extend(x.presun((0, 0, -0.8)) for x in z)
    d["Glow"] = ((0, 38.0, 1.6), [x.presun((0, 0, -1.0)) for x in k])
    zar_uv(B, d["Glow"][1])
    nb = [P_.sit(M.zrcadlo(krk), 240, kuze, stin=vse)]
    nb += P_.limec(cely, (0, 58.6, -23.4), (0, -0.40, 1), (0, 34, 68, 102), 18, 10.6, srst(B, "duna3"), pryc=0.95, ohyb=-0.12, **{**lm, "nahoru": (0, 1, 0.3)})
    nb.append(P_.obruc(M.zrcadlo(krk), (0, 54.6, -21.3), M.norm(v(0, 6.8, -4.2)), 3.6, 1.0, au, 18))
    d["Nape"] = ((0, 48.0, -17.0), nb)
    hl = [H.lebka(850), P_.cumacek(H, -0.68, 0.70, lambda P, N: B.plna("nos", len(P)))]
    ub = [(2.3, 2.6, 0.8, 1.5), (4.0, 5.6, 1.0, 2.6), (6.2, 9.6, 1.4, 2.5), (8.0, 13.2, 2.2, 1.4), (9.2, 16.0, 3.0, 0)]
    hl += M.oba(ucho(B, ub, (0.34, 0.05, -1), 0.50, nt=9))
    # zlaty prsten na uchu
    q = M.krivka(ub, 60)[27]
    sm = M.norm(v(2.2, 3.9, 0.5))
    hl += M.oba(ouskovy_krouzek(q[:3], sm, q[3] * 1.10, au))
    for y, l, w, dr in ((0.0, 6.4, 2.4, "duna2"), (-1.4, 6.2, 2.4, "duna3"), (-2.6, 5.0, 2.2, "duna3")):
        hl += M.oba(P_.pero((3.4, y, 0.0), (0.85, 0.05 + 0.14 * y, 0.85), (0.8, 0, -0.6), l, w, srst(B, dr, 0.2)))
    # celenka: pas kolem cela, hrot vzadu nahoru
    au4 = lambda t, u, P, N: au(P, N)
    for s in (-1, 1):
        for zved, r in ((0.0, 0.34), (0.16, 0.20)):  # dve zlate obroucky od drahokamu dozadu
            smery = np.array([(x * s, 0.66 + zved + 0.10 * abs(x), zz) for x, zz in ((0.25, -1.0), (0.75, -0.85), (1.05, -0.35), (1.10, 0.25), (0.95, 0.9))])
            hl.append(M.cara(H.f, M.paprsek(H.f, np.tile(v(0, 0.2, 0.2), (5, 1)), M.norm(smery), 24), r, au4, n=9, stran=5, ven=0.05))
    z, k = drahokam(B, H.f, (0, 0.2, 0), (0, 0.62, -1), 1.35)
    hl += [x.presun((0, 0.1, -0.12)) for x in z]
    hz = [x.presun((0, 0.1, -0.2)) for x in k]
    zar_uv(B, hz)
    for s in (-1, 1):
        hl.append(M.cara(H.f, M.paprsek(H.f, np.array([(1.45 * s, -0.35, -1.2), (1.2 * s, -0.95, -1.6), (0.95 * s, -1.25, -2.2)]), v(0.50 * s, 0, -1), 14), 0.17, B.jedna("rasa"), n=5, stran=3, ven=0.03))
    d["Head"] = (H.bod(0, -2.0, 2.2), H.do(hl))
    d["Head_Glow"] = (H.bod(0, -2.0, 2.2), H.do(hz))
    d["Beak"] = (H.bod(0, -1.7, -1.0), H.do([H.celist(170, 0.68)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.7, -1.72, 0.18, 0.55, 0.11, -1.10))
    dr = lambda t: B.prechod("zlato", 0.3 + 0.7 * t, 0.95)
    for j, x, z, zadni in (("F", 10.6, -12.0, False), ("B", 9.8, 18.2, True)):
        k = P_.noha(x, z, 32.0, 3.1, zadni, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, znak=(13 - P[:, 1]) * 0.9), 310, dr, tenka=0.90)
        f, xt, _ = P_.noha_sdf(x, z, 32.0, 3.1, zadni, tenka=0.90)

        k += [naramek(f, xt, z, 13.0 if zadni else 12.0, au)]
        d["Paw_%sR" % j] = ((x * 0.96, 32.0, z), k)
    # vejir peti ocasu, spicky zari
    tl, gl = [], []
    for i, (u, l) in enumerate(((0, 64), (31, 60), (62, 53))):
        a = np.radians(u)
        s, c = np.sin(a), np.cos(a)
        zd = i * 1.6
        body = [(0.8 * i, 41.0 - i, 25.0, 3.0), (4 * s + i, 41.5 + 2 * c, 34.0 + zd, 4.0), (0.34 * l * s + i, 43 + 0.26 * l * c, 43.0 + zd, 6.0), (0.64 * l * s + i, 43 + 0.58 * l * c, 49.0 + zd, 8.0),
                (0.90 * l * s + i, 43 + 0.88 * l * c, 50.0 + zd, 6.8), (1.04 * l * s + i, 43 + 1.10 * l * c, 47.0 + zd, 3.6), (1.10 * l * s + i, 43 + 1.26 * l * c, 43.0 + zd, 0)]
        p = M.krivka(body, 61)
        rez = 46

        t1 = [trup_ocasu(B, p[:rez + 1], c, s)]
        t2 = [trup_ocasu(B, p[rez - 1:], c, s, zari=True)]

        tl += t1 if u == 0 else [y for x in t1 for y in M.oba(x)]
        gl += t2 if u == 0 else [y for x in t2 for y in M.oba(x)]
    svazek = M.had([(0, 40.6, 24.0, 4.4), (0, 41.6, 31.0, 5.6)], 4)
    tl += [M.trubka([(0, 40.4, 22.0, 4.6), (0, 41.0, 27.0, 5.5), (0, 41.6, 32.0, 5.7), (0, 42.2, 36.0, 0)], 7, 12, lambda t, u, P, N: B.kuze(0.42 + 0.15 * N[:, 1])), P_.obruc(M.zrcadlo(svazek), (0, 41.2, 28.6), (0, 0.14, 1), 3.4, 1.2, au, 16)]
    d["Tail"] = ((0, 40.6, 27.0), tl)
    d["Tail_Glow"] = ((0, 40.6, 27.0), gl)
    return d


def zar_uv(B, kusy):
    for k in kusy:
        k.uv = B.plna("zar", len(k.V))


def trup_ocasu(B, p, c, s, zari=False):
    """Kus zplosteleho ocasu z hotove krivky; u zarici spicky je jednobarevny."""
    n = 5 if zari else 11
    q = p[np.linspace(0, len(p) - 1, n).astype(int)].copy()
    if not zari:
        q = np.vstack([q, [*(q[-1, :3] + 0.02 * (q[-1, :3] - q[-2, :3])), 0]])  # uzavrena spicka schovana v zarici casti
    barva = (lambda t, b, P, N: B.plna("zar", len(t))) if zari else (lambda t, b, P, N: B.prechod("ocas", 0.02 + 0.96 * t, 0.72 + 0.26 * N[:, 1]))
    if zari:
        q[:-1, 3] *= 1.03
    return M.trubka(q, len(q), 9, barva, sirka=1.0, vyska=0.60, vztah=(c, -s, 0.01), kruhy=np.linspace(0, 1, len(q)), spodek=False)


def naramek(f, x, z, y, au):
    """Zlaty naramek kolmo na osu nohy ve vysce y."""
    zs = np.linspace(z - 9, z + 9, 181)
    stred = lambda yy: v(x, yy, zs[np.argmin(f(np.column_stack([np.full(181, x), np.full(181, yy), zs])))])
    return P_.obruc(f, stred(y), M.norm(M.norm(stred(y + 2) - stred(y - 2)) + v(0, 2.2, 0)), 3.6, 1.0, au, 14)


def ouskovy_krouzek(stred, osa, r, au):
    """Zlaty prsten navleceny na uchu: zploštely torus."""
    o = M.norm(np.array(osa, float))
    e1 = M.norm(np.cross(o, v(0, 0, -1))); e2 = np.cross(o, e1)
    u = np.linspace(0, 2 * np.pi, 17)
    b = np.array(stred, float) + np.outer(np.cos(u) * r, e1) + np.outer(np.sin(u) * r * 0.42, e2) - e2 * 0.0
    n, m = 16, 6
    V, N = [], []
    for i in range(n):
        ven = M.norm(np.cos(u[i]) * e1 * 0.42 + np.sin(u[i]) * e2)
        for j in range(m):
            a = 2 * np.pi * j / m
            q = ven * np.cos(a) * 0.30 + o * np.sin(a) * 0.55
            V.append(b[i] + q); N.append(M.norm(ven * np.cos(a) + o * np.sin(a) * 0.6))
    F = [(i * m + j, i * m + (j + 1) % m, ((i + 1) % n) * m + (j + 1) % m, ((i + 1) % n) * m + j) for i in range(n) for j in range(m)]
    k = M.Kus(V, F, None)
    if (k.N * np.array(N)).sum() < 0:
        k = M.Kus(V, [f[::-1] for f in F], None)
    k.N = np.array(N)
    k.uv = au(k.V, k.N)
    return k


if __name__ == "__main__":
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PALETA = paleta()
    P_.spust("Dunerake", VEN, PALETA, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA)
