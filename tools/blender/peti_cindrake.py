"""Cindrake (ohnivy): ctyri podoby, kazda s vlastni siluetou.

  blender --background --factory-startup -t 6 --python tools/blender/peti_cindrake.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

1 Baby   = drobecek, sama hlava, broskvovy
2 Junior = rozpustile baculate drace: velka hlava bez krku, kratke nohy, bricho, zaoblena kridelka, zlute skvrny
3 Adult  = stihly lovec: mala dlouha hlava, dlouhy krk, uzky pas, rohy dozadu, spicata kridla, cepel na ocasu
4 Max    = lavovy vladce: mohutna hrud, koruna z rohu, ohniva hriva, obsidianove platy, svitici praskliny

Souradnice jsou v "kostickach" dnesniho modelu (src/shared/PetiCindrake.luau): x doprava, y nahoru, celo -z, y = 0 zem.
MERA je prevede na study ve velikosti z vybehu (StudsPets.KROK), 1 jednotka v souboru = 1 stud.
"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
from mazlici import v

VEN = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "builds", "modely", "cindrake"))
JMENA = {1: "Baby", 2: "Junior", 3: "Adult", 4: "Max"}
KROK = {1: 0.095, 2: 0.16, 3: 0.21, 4: 0.44}                       # StudsPets.KROK
KOSTEK = {1: (19.8, 14.7), 2: (29, 15.6), 3: (52, 20), 4: (88, 19.3)}  # P.hotovo(d, vrch, vyska)
MERA = {f: KOSTEK[f][1] / KOSTEK[f][0] * KROK[f] for f in KROK}


def malba_oka(zorka, duha, svisle=1.0):
    """svisle < 1 = pro uzke oko: duhovka zustane kulata a vicka ji oriznou."""
    def f(X, Y):
        r = np.sqrt(X ** 2 + Y ** 2)
        d = np.sqrt(X ** 2 + (Y * svisle) ** 2) / (0.86 if svisle == 1 else 0.70)
        C = np.broadcast_to(M._rgb(0x1C0E1C), X.shape + (3,)).copy()
        barva = M._prechod(duha, np.clip((Y + 0.85) / 1.6, 0, 1))
        uvnitr = np.clip((0.86 - r) / 0.02, 0, 1)
        C = M._smichej(C, barva * (1 if svisle == 1 else 0.55), uvnitr)
        C = M._smichej(C, barva, uvnitr * np.clip((1 - d) / 0.04, 0, 1))
        C = M._smichej(C, barva * 0.62, np.clip((r - 0.76) / 0.05, 0, 1) * uvnitr)
        z = np.sqrt((X / zorka[0]) ** 2 + ((Y - 0.06) / zorka[1]) ** 2)
        return M._smichej(C, np.broadcast_to(M._rgb(0x150A16), C.shape), np.clip((1 - z) / 0.04, 0, 1))
    return f


BRISKO = [(0, 0xD99455), (0.35, 0xF3CC92), (0.7, 0xFFE9C0), (1, 0xFFF7E2)]
ZLATA = [(0, 0xFFD84A), (0.3, 0xFFA52B), (0.6, 0xE4551F), (1, 0x5E1220)]


def paleta():
    return M.Paleta(
        os.path.join(VEN, "Cindrake_paleta.png"),
        kuze={
            "baby": ([(0, 0xE9AE7C), (0.35, 0xFBDDB4), (0.7, 0xFFF1D8), (1, 0xFFFAEE)], [(0, 0xDC6630), (0.25, 0xF0823E), (0.5, 0xFF9E52), (0.75, 0xFFB66A), (1, 0xFFD292)],
                     [(0, 0xC04A2C), (0.4, 0xE46A3E), (0.8, 0xF4844E), (1, 0xFF9C62)], 0),
            "junior": (BRISKO, [(0, 0xBE420C), (0.25, 0xE4600C), (0.5, 0xFA7A10), (0.75, 0xFF9220), (1, 0xFFB038)],
                       [(0, 0xE09A10), (0.4, 0xFFC61E), (0.8, 0xFFDC3C), (1, 0xFFEA70)], 0),
            "adult": (BRISKO, [(0, 0x860C14), (0.25, 0xB01218), (0.5, 0xD81E1E), (0.75, 0xEC3626), (1, 0xF85A3C)],
                      [(0, 0x2C0812), (0.4, 0x4E0C18), (0.8, 0x741420), (1, 0x942028)], 0.10),
            "max": ([(0, 0xB06A44), (0.35, 0xDDA878), (0.7, 0xF4D2A4), (1, 0xFFE8C8)], [(0, 0x36060F), (0.25, 0x580A18), (0.5, 0x7C1020), (0.75, 0x981A2A), (1, 0xB83238)],
                    [(0, 0x1C0610), (0.4, 0x340A16), (0.8, 0x4C101E), (1, 0x641828)], 0.10),
        },
        prechody={
            "ohen": [(0, 0x8E1B1E), (0.22, 0xD2301F), (0.45, 0xF7601F), (0.68, 0xFF9C28), (0.86, 0xFFD23C), (1, 0xFFF3A0)],
            "kost": [(0, 0xA9672F), (0.25, 0xDBA35C), (0.6, 0xF8DDA6), (1, 0xFFF8E4)],
            "blana_baby": [(0, 0xC8502F), (0.3, 0xEA7A45), (0.6, 0xFFA55E), (0.85, 0xFFC878), (1, 0xFFE09A)],
            "blana_junior": [(0, 0xD04A10), (0.3, 0xF07014), (0.6, 0xFF9A20), (0.85, 0xFFC92C), (1, 0xFFE25A)],
            "blana_adult": [(0, 0x4A0A16), (0.3, 0x861218), (0.6, 0xC8241C), (0.85, 0xF05A22), (1, 0xFF8C2C)],
            "blana_max": [(0, 0x1E0810), (0.3, 0x3C0A18), (0.6, 0x74101E), (0.85, 0xC8301C), (1, 0xFF7A20)],
            "obsidian": [(0, 0x08060C), (0.35, 0x17121C), (0.6, 0x2A2232), (0.85, 0x4E4258), (1, 0x8A7A98)],
            "lava_roh": [(0, 0x120C14), (0.45, 0x2A1A22), (0.68, 0x7A1C18), (0.86, 0xF0641E), (1, 0xFFD050)],
            "drap": [(0, 0xE8C48C), (0.5, 0xFFF0CF), (1, 0xFFFBEE)],
        },
        plne={"tma": 0x4A1020, "bila": 0xFFFFFF, "nozdra": 0x6A1A18, "tvar": 0xFF6E58, "rasa": 0x5A1719, "zlata": 0xFFC428},
        oci=[malba_oka((0.50, 0.56), ZLATA), malba_oka((0.17, 0.80), ZLATA, 0.62), malba_oka((0.15, 0.80), [(0, 0xFFF08A), (0.4, 0xFFC02C), (0.8, 0xFF6A1C), (1, 0xB01C14)], 0.72)],
    )


PALETA = None  # nastavi se az po vycisteni sceny (nese obrazek)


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


# ------------------------------------------------------------------ podoby

def baby():
    B = M.Barvy(PALETA, "baby", kridla="blana_baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0), (0, 11.0, -1.4), 1.18, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 4.9, 1.2), (4.3, 4.0, 4.9)), M.koule((0, 3.9, 2.6), (4.5, 3.3, 4.2)), M.koule((0, 7.5, 0.2), (3.0, 2.6, 3.0))))
    sv = M.ton(4.5, 12)
    brich = M.koule((0, 4.6, -3.4), (3.1, 3.5, 3.4))
    d = {}
    d["Body"] = ((0, 4.9, 1.2), [M.sit(telo, (-6, 0, -5), (6, 11, 8), 320, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-brich(P)), True, stin=okoli(telo, H.sdf))]
                 + [M.plamen((0, 8.2 - i * 1.3, 4.4 + i * 1.35), (0, 0.75, 0.8), 2.3 - 0.3 * i, 2.0 - 0.2 * i, B.ohen(0.35, 0.9), n=6, stran=6) for i in (0, 1)])
    hl = [H.lebka(650)] + H.nozdry() + H.tvare()
    hl += H.roh([(2.7, 3.2, 0.5, 1.05), (3.15, 4.7, 0.6, 0.9), (3.5, 5.7, 1.0, 0.55), (3.55, 6.25, 1.35, 0)], 0, n=6, stran=7)
    hl += [M.plamen((0, 3.9, -1.2), (0.05, 1, 0.12), 4.6, 2.9, B.ohen(0.36, 1.0), prohnuti=0.30, tloustka=0.85, n=8, stran=7),
           M.plamen((0.2, 3.9, 0.9), (0.02, 0.8, 0.75), 3.7, 2.5, B.ohen(0.34, 0.95), prohnuti=0.3, tloustka=0.8, n=7, stran=6),
           M.plamen((0, 2.8, 3.2), (0, 0.8, 1), 2.8, 1.9, B.ohen(0.32, 0.9), prohnuti=0.3, tloustka=0.7, n=6, stran=6)]
    for y, sm, l in ((-0.2, (1, 0.42, 0.55), 3.1), (-1.7, (1, 0.0, 0.7), 2.3)):
        hl += M.oba(M.plamen((4.1, y, 1.3), sm, l, 2.0, B.ohen(0.38, 0.9), prohnuti=0.18, tloustka=0.5, n=5, stran=6, vztah=(0.5, 0, -1)))
    d["Head"] = (H.bod(0, -2.6, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(110, 0.54)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    oci_do(d, H)
    for j, z, zadni in (("F", -1.7, False), ("B", 4.2, True)):
        d["Paw_%sR" % j] = ((2.9, 3.0, z), M.noha(3.0, z, 3.2, 1.0, zadni, B, sv, 138))
    d["Wing_R"] = ((3.2, 7.4, 3.0), M.kridlo(B, (2.8, 7.2, 3.0), (4.2, 8.6, 3.6), (5.6, 10.0, 4.0), [((8.2, 11.6, 4.9), (10.4, 11.8, 6.3)), ((8.2, 9.2, 5.7), (10.1, 8.0, 7.2))],
                                             None, (5.2, 5.2, 7.0), 0.62, 0.34, ns=4, nt=4, stran=5, palec=0.55, vykroj=0.2))
    d["Tail"] = ((0, 4.4, 5.6), [M.ocas(B, [(0, 4.4, 4.8, 2.1), (0, 4.0, 7.0, 1.6), (0.3, 4.7, 9.0, 1.15), (0.5, 6.4, 10.0, 0.8), (0.5, 7.6, 10.1, 0.7)], 8, 8)]
                 + M.plamen_ocasu(B, (0.5, 7.6, 10.1), 4.9, 3.3, n=7, stran=7, vic=False))
    return d


def junior():
    B = M.Barvy(PALETA, "junior", kridla="blana_junior", kosti_kridel=False)
    H = M.Hlava(B, M.tvar_hlavy(0.12,
                                lebka=((0, 0.3, 0.3), (5.2, 4.6, 4.7)),
                                tvar=((2.7, -1.5, -1.3), (3.3, 2.7, 3.2)),
                                cumak=((0, -0.9, -3.6), (3.0, 1.9, 2.7)),
                                spicka=((0, -0.8, -5.6), (2.5, 1.45, 1.7)),
                                celist=((0, -2.05, -4.7), (2.2, 0.95, 2.5)), brada=((0, -2.2, -2.6), (2.2, 1.1, 1.9)),
                                brisko=((0, -2.5, -6.0), (3.0, 1.75, 3.4)),
                                hrbolky=((1.15, 0.1, -6.2), (0.8, 0.6, 0.8)),
                                nozdry=((1.1, 0.1, -5.5), (0.4, 0.3, -1), (0.30, 0.24)),
                                oko=(v(2.3, 0.75, -1.0), v(0.40, 0.06, -1)), oko_mira=(1.62, 1.98), oko_natoceni=-6, usmev_uhel=46, usmev_z=-4.0, koutky=0.9, usmev_sila=0.13),
                (0, 20.6, -5.2), 1.27, 3)
    telo = M.zrcadlo(M.spoj(4, M.koule((0, 8.8, 1.6), (7.2, 6.9, 7.0)), M.koule((0, 8.6, -1.6), (6.4, 5.8, 6.0)), M.koule((0, 14.8, -2.6), (4.3, 4.4, 4.2))))
    sv = M.ton(7, 24)
    d = {}
    tb = [M.sit(telo, (-9, 1, -9), (9, 19, 12), 480, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04), True, stin=okoli(telo, H.sdf))]
    tb.append(M.platy(telo, [(0, 15.0, -2.8, -4, 0.70), (0, 11.8, -2.0, 4, 0.95), (0, 9.2, -1.0, 16, 1.1), (0, 8.4, -0.4, 52, 1.1), (0, 8.6, 1.4, 88, 0.9)], 50, 6, B.platy, sloupcu=6, vyska=0.35, zapust=0.3))
    zluta = lambda n: B.kuze(np.full(n, 0.72), znak=np.full(n, 9.0))
    for x, y, z, sm, a, b in ((0, 9, 1.5, (0.30, 0.55, 1), 1.5, 1.2), (0, 9, 1.5, (0.95, 0.45, 0.75), 1.25, 1.0), (0, 12, -1, (1, 0.35, 0.15), 1.05, 0.85), (0, 9, 1.5, (0.9, 0.0, 1), 0.95, 0.8)):
        tb += M.oba(M.skvrna(telo, (x, y, z), sm, a, b, lambda a, b: zluta(len(a)), kruhu=2, dilku=11, posun=0.06))
    d["Body"] = ((0, 9.6, 1.8), tb)
    hl = [H.lebka(700)] + H.nozdry() + H.tvare()
    hl += H.roh([(3.1, 3.0, 1.0, 1.25), (4.2, 4.1, 1.2, 1.2), (4.9, 5.0, 1.2, 1.0), (5.2, 5.5, 1.1, 0.7)], 2, n=7, stran=8)
    # jeden rozcuchany plaminek: kudrna dopredu pres celo a dva odstavajici prameny z jednoho mista
    hl += [M.plamen((0, 4.3, -0.2), (-0.12, 1, 0.05), 5.0, 4.4, B.ohen(0.34, 1.0), prohnuti=0.50, tloustka=0.9, n=10, stran=8, vztah=(0.35, 0, 1), pata=0.45, plnost=2.3),
           M.plamen((0.7, 4.3, 0.2), (1.0, 0.85, 0.15), 4.3, 2.8, B.ohen(0.34, 0.95), prohnuti=-0.40, tloustka=0.85, n=8, stran=6, vztah=(0, 0, 1), pata=0.5, plnost=2.0),
           M.plamen((-0.8, 4.2, 0.4), (-1.0, 0.65, 0.35), 3.4, 2.4, B.ohen(0.34, 0.92), prohnuti=0.40, tloustka=0.85, n=7, stran=6, vztah=(0, 0, 1), pata=0.5, plnost=2.0)]
    hl += M.oba(M.plamen((4.4, -0.6, 1.0), (1, 0.10, 0.30), 5.0, 3.6, B.ohen(0.34, 0.90), prohnuti=-0.25, tloustka=0.42, n=7, stran=6, vztah=(0.5, 0, -1), plnost=1.3))
    for s in (-1, 1):  # pihy na cele
        hl.append(M.skvrna(H.f, (0, 0.5, 0.5), (0.36 * s, 1, -0.75), 0.62, 0.50, lambda a, b: zluta(len(a)), dilku=10, posun=0.07))
    d["Head"] = (H.bod(0, -2.8, 1.2), H.do(hl))
    zoubky = [M.trubka([(1.35 * s, -1.75, -6.0, 0.36), (1.38 * s, -1.15, -6.45, 0.26), (1.36 * s, -0.62, -6.62, 0)], 4, 5, B.pas("drap", 0.5, 1), spodek=False) for s in (-1, 1)]
    d["Beak"] = (H.bod(0, -1.9, -0.8), H.do([H.celist(150, 0.60)] + zoubky[1:]))  # jeden rozpustily zoubek
    d["Smile"] = (None, [H.do(H.usmev())])
    oci_do(d, H)
    d["Paw_FR"] = ((3.8, 7.8, -4.0), M.noha(4.0, -4.2, 7.4, 1.34, False, B, sv, 150))
    d["Paw_BR"] = ((4.6, 6.0, 4.2), M.noha(4.9, 4.4, 5.4, 1.66, True, B, sv, 165))
    # mala zaoblena kridelka nahoru: okraj blany je vypoukly
    d["Wing_R"] = ((3.2, 14.8, 0.8), M.kridlo(B, (2.8, 14.6, 0.8), (5.0, 16.6, 2.4), (6.8, 19.0, 2.8), [((9.0, 22.4, 3.4), (11.2, 24.6, 4.6)), ((10.8, 20.6, 4.6), (14.2, 21.2, 6.2)), ((9.8, 17.6, 5.2), (12.6, 16.6, 6.8))],
                                              None, (5.0, 12.8, 6.0), 0.95, 0.5, ns=3, nt=4, stran=5, palec=0.35, vykroj=-0.12))
    d["Tail"] = ((0, 6.8, 7.2), [M.ocas(B, [(0, 6.8, 5.6, 4.4), (-0.4, 5.0, 10.4, 3.7), (-1.0, 4.8, 15.0, 2.9), (-1.6, 7.0, 18.6, 2.1), (-1.8, 9.4, 19.6, 1.6)], 9, 9)]
                 + M.plamen_ocasu(B, (-1.8, 9.6, 19.6), 6.8, 5.6, n=7, stran=6, vic=True, r=1.6))
    return d


def adult():
    B = M.Barvy(PALETA, "adult", kridla="blana_adult")
    hrbet = lambda P, N: (N[:, 1] - 0.42) * 7
    H = M.Hlava(B, M.tvar_hlavy(0.85,
                                lebka=((0, 0.3, 0.4), (3.5, 3.1, 4.7)),
                                tvar=((1.8, -1.0, -0.4), (2.1, 2.1, 3.8)),
                                cumak=((0, -0.75, -5.2), (2.2, 1.6, 4.6)),
                                spicka=((0, -1.05, -10.2), (1.65, 1.15, 2.4)), prechod=1.8,
                                celist=((0, -2.0, -6.6), (1.6, 0.8, 5.0)), brada=((0, -2.1, -2.4), (2.2, 1.2, 2.8)),
                                brisko=((0, -2.9, -7.0), (3.0, 1.75, 8.0)),
                                hrbolky=((0.85, -0.1, -11.0), (0.65, 0.5, 0.9)),
                                nozdry=((0.85, -0.1, -10.6), (0.75, 0.3, -1), (0.32, 0.20)),
                                oboci=0.9, oboci_kde=(2.05, 1.62, -3.3), oboci_sklon=25,
                                oko=(v(1.7, 0.42, -1.2), v(0.80, 0.10, -1)), oko_mira=(1.45, 0.80), oko_natoceni=17, oko_obraz=1, oko_dilku=24,
                                lesky=((0.30, 0.18, 0.17, 10),), koutky=0, usmev_uhel=34, usmev_z=-5.4, usmev_sila=0.12),
                (0, 44.6, -27.0), 1.42, 2, hrbet=hrbet)
    trup = [M.koule((0, 22.4, -8.0), (5.6, 8.6, 7.6)), M.koule((0, 25.4, 3.4), (3.1, 3.4, 9.0)), M.koule((0, 24.0, 13.0), (4.5, 5.0, 6.0))]
    krk_b = [(0, 26.4, -10.6, 5.2), (0, 33.0, -16.2, 3.6), (0, 39.4, -17.4, 2.9), (0, 43.6, -22.6, 2.8)]
    krk = M.had(krk_b, 12)
    telo = M.zrcadlo(M.spoj(3.5, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(3.5, *trup, krk))
    sv = M.ton(24, 40)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, znak=hrbet(P, N))
    vse = okoli(cely, H.sdf)
    d = {}
    ostny = lambda *r: [M.osten(B.pas("lava_roh", 0.10, 0.80), (0, y, z), (0, 1, 0.55), l, l * 0.42, tloustka=0.5) for y, z, l in r]
    def hrbetni(*z):  # ostny presne na hrbetu
        ven = []
        for z, l in z:
            y = float(M.paprsek(cely, v(0, 25, z), v(0, 1, 0))[0][1])
            ven += ostny((y, z, l))
        return ven
    d["Body"] = ((0, 23.6, 0.6), [M.sit(telo, (-8, 10, -21), (8, 38, 21), 800, kuze, True, stin=vse),
                                  M.platy(cely, [(0, 29.6, -13.6, 20, 0.86), (0, 25.0, -9.8, 20, 1.0), (0, 21.6, -7.0, 62, 1.0), (0, 24.6, 1.6, 88, 0.85), (0, 24.6, 9.4, 92, 0.65)], 46, 9, B.platy, sloupcu=6, vyska=0.4, zapust=0.4)]
                 + hrbetni((-5.4, 6.0), (-0.8, 5.6), (3.8, 5.2), (8.4, 5.0), (13.0, 4.6)))
    d["Nape"] = ((0, 29.0, -12.6), [M.sit(M.zrcadlo(krk), (-7, 19, -29), (7, 48, -3), 340, kuze, True, stin=vse),
                                    M.platy(cely, [(0, 40.0, -18.2, 26, 0.86), (0, 37.6, -17.2, 14, 0.9), (0, 33.6, -16.4, 10, 0.88), (0, 28.0, -12.0, 20, 0.86)], 52, 8, B.platy, sloupcu=6, vyska=0.38, zapust=0.35)]
                 + ostny((42.6, -17.4, 4.4), (38.8, -14.6, 5.0), (34.6, -12.8, 5.6), (30.6, -9.2, 6.0)))
    hl = [H.lebka(1120)] + H.nozdry()
    hl += H.roh([(1.7, 2.3, 1.4, 1.0), (2.3, 3.6, 4.0, 0.92), (3.0, 4.5, 7.6, 0.74), (3.5, 4.9, 11.4, 0.48), (3.6, 6.0, 15.0, 0)], 5, n=11, stran=7)
    # uhlazeny plamen dozadu mezi rohy
    hl += [M.cepel(B.ohen(0.16, 1.0), (0, 2.7, 0.2), (0, 0.55, 1), 8.6, 2.6, prohnuti=0.18, tloustka=0.5, n=8)]
    hl += M.oba(M.cepel(B.ohen(0.12, 0.85), (2.6, -0.7, 2.2), (0.75, 0.22, 1), 6.2, 1.9, prohnuti=0.12, tloustka=0.35, n=6, vztah=(0.5, 0, -1)))
    d["Head"] = (H.bod(0, -1.8, 2.2), H.do(hl))
    tesaky = [M.trubka([(1.28 * s, -1.65, -9.6, 0.30), (1.34 * s, -2.3, -9.8, 0.2), (1.30 * s, -2.9, -9.7, 0)], 3, 5, B.pas("drap", 0.5, 1), spodek=False) for s in (-1, 1)]
    d["Head"][1].extend(H.do(tesaky))
    d["Beak"] = (H.bod(0, -1.5, -1.0), H.do([H.celist(180, 0.72)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    oci_do(d, H)
    d["Paw_FR"] = ((4.2, 21.0, -8.8), M.noha(4.2, -8.8, 20.0, 1.50, False, B, sv, 250))
    d["Paw_BR"] = ((4.3, 21.4, 12.4), M.noha(4.4, 12.4, 21.0, 1.72, True, B, sv, 270))
    # uzka spicata kridla do stran jako u sokola: prvni prst je nejdelsi
    d["Wing_R"] = ((3.6, 28.6, -5.2), M.kridlo(B, (3.2, 28.4, -5.4), (11.0, 34.0, 0.0), (19.0, 40.4, -6.0), [((32.0, 45.6, -2.6), (44.0, 45.0, 9.0)), ((29.0, 38.6, 4.4), (36.0, 33.6, 17.0)), ((23.4, 33.6, 7.4), (26.4, 26.4, 21.0))],
                                               (13.4, 24.8, 20.0), (3.6, 25.8, 13.4), 1.05, 0.42, ns=3, nt=4, stran=6, vykroj=0.32))
    oc = [(0, 24.2, 14.6, 4.2), (-0.6, 21.4, 23.0, 3.1), (-2.0, 15.4, 32.0, 2.3), (-4.2, 11.4, 41.0, 1.7), (-6.4, 12.2, 49.0, 1.25), (-7.6, 16.6, 54.0, 1.0)]
    d["Tail"] = ((0, 24.2, 16.6), [M.ocas(B, oc, 15, 8, hrbet=True)]
                 + [M.osten(B.pas("lava_roh", 0.10, 0.80), p, (0, 1, 0.75), l, l * 0.42, tloustka=0.5) for p, l in (((-0.2, 26.0, 19.0), 4.4), ((-0.9, 22.4, 26.0), 4.0), ((-2.2, 17.2, 32.4), 3.5), ((-3.6, 13.8, 38.0), 3.0))]
                 + [M.cepel(B.ohen(0.20, 1.0), (-7.6, 17.4, 54.6), (-0.12, 0.92, 0.55), 21.0, 8.6, prohnuti=-0.30, tloustka=0.26, n=11, stran=8, pata=0.24),
                    M.cepel(B.ohen(0.20, 0.92), (-7.6, 16.6, 54.4), (-0.05, 0.45, 1), 10.5, 4.6, prohnuti=0.24, tloustka=0.30, n=8, stran=6, pata=0.36)])
    return d


def vladce():
    B = M.Barvy(PALETA, "max", kridla="blana_max", rohy="lava_roh")
    hrbet = lambda P, N: (N[:, 1] - 0.45) * 6
    sirka = 2.7
    H = M.Hlava(B, M.tvar_hlavy(1.0,
                                lebka=((0, 0.2, 0.4), (4.9, 4.0, 4.8)),
                                tvar=((2.7, -1.5, -0.6), (3.2, 3.0, 3.6)),
                                cumak=((0, -0.5, -4.0), (3.5, 2.5, 3.6)),
                                spicka=((0, -0.6, -7.0), (3.1, 1.9, 2.2)),
                                celist=((0, -2.5, -4.8), (3.0, 1.4, 4.2)), brada=((0, -2.9, -2.4), (3.4, 1.7, 2.8)),
                                brisko=((0, -3.6, -6.0), (4.2, 2.5, 6.4)),
                                hrbolky=((1.5, 0.9, -7.9), (1.05, 0.75, 1.0)),
                                nozdry=((1.5, 0.85, -7.4), (0.6, 0.25, -1), (0.46, 0.32)),
                                oboci=1.25, oboci_kde=(2.7, 2.05, -3.5), oboci_sklon=24,
                                oko=(v(2.4, 0.55, -1.4), v(0.52, 0.05, -1)), oko_mira=(1.5, 1.05), oko_natoceni=15, oko_obraz=2, oko_dilku=26,
                                lesky=((0.32, 0.20, 0.19, 12),), koutky=0, usmev_uhel=44, usmev_z=-3.6, usmev_sila=0.16),
                (0, 64.0, -42.0), sirka, -4, hrbet=hrbet)
    trup = [M.koule((0, 40.0, -12.0), (15.0, 17.0, 16.0)), M.koule((0, 36.0, 5.0), (11.0, 11.4, 16)), M.koule((0, 36.0, 19.0), (11.4, 11.6, 12.0)), M.koule((11.0, 45, -12.0), (8.6, 10.0, 10.0))]
    krk_b = [(0, 48.0, -18.0, 13.0), (0, 55.6, -26.6, 11.0), (0, 61.0, -33.6, 9.4)]
    krk = M.had(krk_b, 9)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(30, 50)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, znak=hrbet(P, N))
    vse = okoli(cely, H.sdf)
    kamen = lambda s: B.prechod("obsidian", s, 0.95)
    hrot = lambda t, b, P, N: B.prechod("obsidian", 0.25 + 0.35 * N[:, 1] + 0.25 * N[:, 0] * np.sign(P[:, 0] + 0.01), 0.95)
    zar = B.jedna("zlata")
    deska = [(-0.55, 1.0), (0.55, 1.0), (1.0, 0.25), (0.62, -0.75), (0, -1.15), (-0.62, -0.75), (-1.0, 0.25)]
    obrys = lambda a, b: [(x * a, y * b) for x, y in deska]
    d = {}
    tb = [M.sit(telo, (-22, 16, -38), (22, 66, 34), 660, kuze, True, stin=vse),
          M.platy(cely, [(0, 47.0, -20.0, 14, 0.80), (0, 40.0, -15.0, 24, 1.0), (0, 37.0, -9.0, 60, 1.0), (0, 35.6, 3.0, 90, 0.95), (0, 36.0, 16.0, 96, 0.75)], 44, 9, B.platy, sloupcu=6, vyska=0.9, zapust=0.8)]
    for od, sm, a, b, h in (((10, 45, -12), (1, 0.75, -0.15), 7.6, 7.0, 2.6), ((10, 43, -13), (1, 0.05, -0.45), 6.0, 5.4, 2.0)):  # ramena
        tb += M.oba(M.stit(cely, od, sm, obrys(a, b), h, kamen, nahoru=(-0.3, 1, 0.2)))
    for x, y, z, sm, l, s in ((15.5, 53, -11, (0.75, 1, 0.15), 15, 6.0), (18.5, 47.5, -8, (1, 0.62, 0.35), 10, 4.8)):  # hroty na ramenou
        tb += M.oba(M.krystal(hrot, (x, y, z), sm, l, s))
    for z, l, s in ((-4, 15, 7.6), (5, 13.5, 7.0), (13.5, 12.0, 6.2), (21.5, 9.5, 5.2)):  # hrbet
        y = float(M.paprsek(cely, v(0, 38, z), v(0, 1, 0))[0][1])
        tb.append(M.krystal(hrot, (0, y - 1, z), (0, 1, 0.42), l, s))
    d["Body"] = ((0, 37.6, 1.0), tb)
    gl = []
    for t in ([(0, 52, -19), (0, 47, -24), (0, 43.5, -20.5), (0, 37, -24.5)], [(0, 45, -2), (0, 40.5, 2.5), (0, 38, -1.0), (0, 31, 3.5)], [(0, 45, 9), (0, 41, 12.6), (0, 38.0, 8.0), (0, 32.5, 10)],
              [(0, 41, 24), (0, 38, 20.5), (0, 35, 23.5)], [(0, 38.5, 2.5), (0, 36.5, 6.0)]):
        gl += M.oba(M.trhlina(cely, t, (1, 0, 0), 0.95, zar, n=7 if len(t) > 3 else 5))
    d["Glow"] = ((0, 37.6, 1.0), gl)
    # hriva: vejir plamenu kolem krku a zatylku
    nb = [M.sit(M.zrcadlo(krk), (-17, 32, -50), (17, 76, 0), 210, kuze, True, stin=vse),
          M.platy(cely, [(0, 61.0, -33.0, 18, 0.9), (0, 54.0, -26.6, 24, 0.95), (0, 46.0, -19.0, 20, 0.86)], 46, 6, B.platy, sloupcu=6, vyska=0.9, zapust=0.8)]
    for c, r, delka, sirka_pl, uhly, zpet in (((0, 63, -32), 7.0, 25, 12.5, (0, 36, 72, 106), 0.85), ((0, 55, -24), 8.6, 24, 13.0, (18, 54, 90), 1.15), ((0, 50, -15), 11.0, 21, 13.0, (0, 40), 1.6)):
        for u in uhly:
            a = np.radians(u)
            sm = v(np.sin(a), np.cos(a), 0)
            kde = v(*c) + sm * r
            l = delka * (1 - 0.0028 * u)
            k = M.plamen(kde, sm + v(0, 0.12, zpet), l, sirka_pl, B.ohen(0.10, 1.0), prohnuti=0.26, tloustka=0.55, n=7, stran=6, vztah=(np.cos(a), -np.sin(a), 0), plnost=1.2)
            nb += [k] if u == 0 else M.oba(k)
    d["Nape"] = ((0, 50.0, -19.6), nb)
    hl = [H.lebka(860)] + H.nozdry()
    # koruna: velky par, vnejsi par, bocni par a hrot uprostred
    hl += H.roh([(1.9, 2.9, 0.6, 1.25), (2.7, 5.0, 1.4, 1.15), (3.7, 7.2, 1.7, 0.85), (3.9, 9.4, 1.0, 0.45), (3.4, 11.2, -0.2, 0)], 4, n=9, stran=7)
    hl += H.roh([(3.5, 1.7, 1.2, 1.15), (5.2, 3.0, 2.0, 1.0), (7.0, 4.8, 2.4, 0.7), (7.8, 7.2, 1.8, 0)], 3, n=7, stran=7)
    hl += H.roh([(3.9, -0.9, 0.8, 0.95), (5.6, -1.0, 1.2, 0.8), (7.2, -0.2, 0.8, 0.5), (7.9, 1.0, 0.0, 0)], 2, n=6, stran=6)
    hl += [M.trubka([(0, 3.4, -0.6, 1.0), (0, 5.4, -0.2, 0.85), (0, 7.6, -0.4, 0)], 6, 6, B.roh, spodek=False)]
    hl.append(M.stit(H.f, (0, 0.6, 0), (0, 0.75, -1), [(-1.7, 1.5), (0, 2.1), (1.7, 1.5), (1.35, -0.2), (0, -2.2), (-1.35, -0.2)], 0.75, kamen))
    hl.append(M.stit(H.f, (0, 0, -6.0), (0, 1, -0.25), [(-0.8, 1.5), (0.8, 1.5), (0.95, -0.4), (0, -1.6), (-0.95, -0.4)], 0.5, kamen, nahoru=(0, 0.3, 1)))
    d["Head"] = (H.bod(0, -2.0, 2.2), H.do(hl))
    tesaky = [M.trubka([(2.2 * s, -1.9, -6.6, 0.50), (2.4 * s, -1.0, -7.3, 0.36), (2.35 * s, 0.1, -7.5, 0)], 4, 5, B.pas("drap", 0.4, 1), spodek=False) for s in (-1, 1)]
    d["Beak"] = (H.bod(0, -1.8, -1.0), H.do([H.celist(190, 0.70)] + tesaky))
    d["Smile"] = (None, [H.do(H.usmev())])
    oci_do(d, H)
    for j, x, z, h, s, zadni, cil in (("F", 12.4, -13.5, 29.0, 4.1, False, 260), ("B", 10.6, 18.6, 29.0, 3.9, True, 260)):
        f, xt, zt = M.noha_sdf(x, z, h, s, zadni)
        n = M.noha(x, z, h, s, zadni, B, sv, cil, drap="lava_roh")
        n.append(M.stit(f, (xt, 15.5, zt + (4 if zadni else 2)), (0.25, 0.05, -1), obrys(4.4, 5.0), 1.7, kamen))
        kloub = (x * 0.96, 30.0, z)
        d["Paw_%sR" % j] = (kloub, n)
        zz = zt + (3 if zadni else 1)
        d["Paw_%sR_Glow" % j] = (kloub, [M.trhlina(f, [(xt, 29, zz), (xt, 24.5, zz + 3.4), (xt, 20.5, zz - 1.4), (xt, 13, zz + 1.6)], (1, 0, 0), 0.85, zar, n=7),
                                         M.trhlina(f, [(xt, 10.5, zz - 1), (xt, 7.0, zz + 0.8), (xt, 4.0, zz - 1.8)], (1, 0, -0.35), 0.7, zar, n=5)])
    kr = M.kridlo(B, (9.4, 49.0, -5.0), (21.0, 58.0, 3.0), (29.0, 73.0, -2.0), [((40.0, 90.0, 3.0), (47.0, 98.0, 14.0)), ((45.0, 78.0, 8.0), (56.0, 78.0, 22.0)), ((43.0, 64.0, 11.0), (53.0, 55.0, 27.0)), ((36.0, 53.0, 13.0), (42.0, 40.0, 28.0))],
                  (26.0, 38.0, 26.0), (9.6, 40.0, 21.0), 2.5, 0.9, ns=3, nt=5, stran=6)
    d["Wing_R"] = ((9.6, 49.4, -4.6), kr)
    zily = []
    for k in kr:
        if hasattr(k, "mriz"):
            G = k.mriz
            zily.append(M.trubka([(*G[i, 1 + (i % 2)], r) for i, r in ((1, 0.35), (2, 0.95), (3, 0.95), (4, 0.1))], 5, 3, zar, spodek=False))
    d["Wing_R_Glow"] = ((9.6, 49.4, -4.6), zily)
    d["Tail"] = ((0, 37.0, 27.0), [M.ocas(B, [(0, 37.0, 20.0, 11.0), (-1.4, 30.4, 34.0, 8.8), (-6.0, 23.6, 46.0, 6.8), (-14.0, 21.0, 56.0, 5.2), (-22.0, 25.4, 62.0, 4.0), (-26.0, 34.0, 64.0, 3.2)], 14, 9, hrbet=True)]
                 + [M.krystal(hrot, p, (sx, 1, 0.6), l, l * 0.55) for p, sx, l in (((-0.6, 41.5, 29.5), 0, 9.5), ((-2.8, 35.5, 38.5), -0.1, 8.6), ((-7.0, 29.4, 47.0), -0.2, 7.4), ((-13.4, 26.0, 54.4), -0.3, 6.2))]
                 + M.plamen_ocasu(B, (-26.0, 34.6, 64.1), 34.0, 21.0, n=9, stran=8, vic=True, r=3.2))
    return d


if __name__ == "__main__":
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PALETA = paleta()
    M.spust(M.Druh("Cindrake", VEN, JMENA, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA, KROK), PALETA)
