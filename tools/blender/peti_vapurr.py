"""Vapurr (parni kocka): ctyri podoby, kazda s vlastni siluetou.

  blender --background --factory-startup -t 4 --python tools/blender/peti_vapurr.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

1 Baby   = sedici kotatko, sama hlava, oblacek na temeni a chomacek na ocasku
2 Junior = vytahle kote: dlouhe tenke nohy, obri usi, prouzky, ocas rovne nahoru s oblackem
3 Adult  = stihla dlouha kocka: mala hlava na dlouhem krku, od krku a ocasu se dozadu vali para
4 Max    = kralovna pary: tmava, oblacna hriva vlajici dozadu, vejir peti ocasu se zhavymi konci

Dily jako Cindrake; para na krku a hriva = Nape, vsech pet ocasu = Tail. Kridla nema zadna podoba.
Souradnice: x doprava, y nahoru, celo -z, y = 0 zem. MERA prevadi na study.
"""
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
import pomoc_b as B_
from mazlici import v

VEN = B_.slozka("vapurr")
MERA = {1: 0.074, 2: 0.080, 3: 0.089, 4: 0.0960}
JANTAR = [(0, 0xFFE070), (0.3, 0xFFB03A), (0.6, 0xF46A2C), (1, 0x7A1E4A)]


def paleta():
    return M.Paleta(
        os.path.join(VEN, "Vapurr_paleta.png"),
        kuze={
            "baby": ([(0, 0xE0C4A8), (0.35, 0xF8E4CC), (0.7, 0xFFF6E6), (1, 0xFFFFFA)], [(0, 0x9C7CD4), (0.25, 0xB89CEC), (0.5, 0xD0B8FA), (0.75, 0xE2D0FF), (1, 0xF2E8FF)],
                     [(0, 0x8A64C8), (0.4, 0xA682E0), (0.8, 0xBC9CF0), (1, 0xD0B6FA)], 0),
            "junior": ([(0, 0xD8B898), (0.35, 0xF4DCBC), (0.7, 0xFFF1D8), (1, 0xFFFCF0)], [(0, 0x7C44C4), (0.25, 0x9A5CE0), (0.5, 0xB47AF4), (0.75, 0xCA98FF), (1, 0xE0BCFF)],
                       [(0, 0x54289C), (0.4, 0x6C38B8), (0.8, 0x8248D0), (1, 0x9C64E0)], 0),
            "adult": ([(0, 0xC4A2B8), (0.35, 0xE8CCDC), (0.7, 0xFAEAF2), (1, 0xFFF8FC)], [(0, 0x3E1C80), (0.25, 0x54289E), (0.5, 0x6E3ABE), (0.75, 0x8650D6), (1, 0xA474EC)],
                      [(0, 0x2A1258), (0.4, 0x3A1C74), (0.8, 0x4C288E), (1, 0x643CA8)], 0.08),
            "max": ([(0, 0x9C7CB8), (0.35, 0xCCACDC), (0.7, 0xEAD6F4), (1, 0xFAF0FF)], [(0, 0x1C0E40), (0.25, 0x2A165A), (0.5, 0x3C2278), (0.75, 0x523296), (1, 0x7450BC)],
                    [(0, 0x140A2C), (0.4, 0x1E103E), (0.8, 0x2C1A54), (1, 0x40286E)], 0.10),
        },
        prechody={
            "para": [(0, 0xCE94D8), (0.28, 0xF0B8E4), (0.52, 0xFBDCF4), (0.75, 0xFFF4FC), (1, 0xFFFFFF)],
            "para_max": [(0, 0x7A4AB4), (0.25, 0xBC84D8), (0.5, 0xF0BCE8), (0.75, 0xFFE8F8), (1, 0xFFFFFF)],
            "ucho": [(0, 0xE86A50), (0.5, 0xFF946E), (1, 0xFFB894)],
            "zar": [(0, 0xE8501C), (0.4, 0xFF8A1E), (0.8, 0xFFC040), (1, 0xFFE890)],
            "drap": [(0, 0xF0D8C0), (1, 0xFFFBF0)],
        },
        plne={"tma": 0x4A1838, "bila": 0xFFFFFF, "nozdra": 0x3A1C48, "tvar": 0xFF8CB0, "rasa": 0x2C1440, "zar": 0xFF9A24, "ruzovy": 0xF07090},
        oci=[B_.malba_oka((0.48, 0.58), JANTAR, obrys=0x22102E), B_.malba_oka((0.24, 0.70), JANTAR, 0.70, 0x1C0C28), B_.malba_oka((0.15, 0.78), [(0, 0xFFF4A0), (0.4, 0xFFC02C), (0.8, 0xFF7A1C), (1, 0xC8305A)], 0.70, 0x160A20)],
    )


PALETA = None

HLAVA = dict(  # kocici hlava: siroka, maly cumacek ze dvou polstarku
    lebka=((0, 0.3, 0.2), (5.5, 4.6, 4.7)), tvar=((2.8, -1.4, -1.1), (3.1, 2.6, 3.0)),
    cumak=((0, -1.2, -3.0), (2.3, 1.5, 2.3)), spicka=((0, -1.1, -4.2), (1.5, 1.1, 1.3)), hrbolky=((0.85, -1.35, -4.7), (1.1, 0.85, 0.95)),
    celist=((0, -2.05, -3.7), (1.15, 0.75, 1.8)), brada=((0, -2.2, -2.2), (1.4, 0.9, 1.6)), brisko=((0, -1.9, -5.2), (2.5, 1.6, 2.1)),
    oko=(v(2.35, 0.45, -1.0), v(0.30, 0.03, -1)), usmev_uhel=30)


def usi(B, koren, spicka, sirka, ohyb=(0.5, 0, 0), n=9, konec=None):
    """Par kocicich usi: zplosteny kuzel, vepredu mensi oranzovy vnitrek. konec = prechod pro tmavou / zhavou spicku."""
    a, b = v(*koren), v(*spicka)
    mid = (a + b) / 2 + v(*ohyb)
    r = sirka / 2
    vztah = (1, 0, 0.35)
    ven = M.trubka([(*(a - (b - a) * 0.30), r * 0.30), (*(a + (b - a) * 0.04), r * 0.86), (*mid, r * 0.62), (*(b * 0.8 + mid * 0.2), r * 0.24), (*b, 0)], n, 8,
                   lambda t, u, P, N: B.kuze(0.55 + 0.2 * N[:, 1] - 0.05 * t, znak=(t - 0.62) * 10 if konec is None else None), vztah=vztah, vyska=0.42, spodek=False)
    pred = v(-0.05, 0, -1) * r * 0.24
    k = lambda p, m: a + (p - a) * m
    uvnitr = M.trubka([(*(a + pred), r * 0.78), (*(k(mid, 0.92) + pred), r * 0.46), (*(k(b * 0.8 + mid * 0.2, 0.86) + pred * 0.8), r * 0.17), (*(k(b, 0.84) + pred * 0.4), 0)], n - 3, 6, B.pas("ucho", 0.15, 0.95), vztah=vztah, vyska=0.40, spodek=False)
    return M.oba(ven) + M.oba(uvnitr)


def noha(B, x, z, h, s, zadni, sv, cil, ponozka, drapy=None):
    """Stihla kocici noha se svetlou ponozkou. h = vyska ramene, s = tloustka."""
    if zadni:
        f = M.spoj(1.5 * s, M.koule((x * 0.90, h * 0.84, z - 0.5 * s), (2.0 * s, max(h * 0.30, 2.2 * s), 3.1 * s), M.otoceni(-14)),
                   M.had([(x, h * 0.66, z - 1.3 * s, 1.75 * s), (x, h * 0.44, z + 0.6 * s, 1.15 * s), (x, h * 0.30, z + 1.7 * s, 0.92 * s), (x, 1.2 * s, z + 1.0 * s, 0.88 * s)], 10))
        z += 0.9 * s
    else:
        f = M.spoj(1.5 * s, M.koule((x * 0.92, h * 0.90, z), (1.8 * s, max(h * 0.26, 2.0 * s), 2.5 * s), M.otoceni(8)),
                   M.had([(x, h * 0.70, z + 0.3 * s, 1.40 * s), (x, h * 0.42, z + 0.25 * s, 1.0 * s), (x, 1.2 * s, z + 0.1 * s, 0.90 * s)], 8))
    f = M.spoj(0.9 * s, f, M.koule((x, 0.95 * s, z - 0.8 * s), (1.45 * s, 1.10 * s, 1.85 * s)))
    prsty = [(-0.82, 0.15), (0, -0.12), (0.82, 0.15)]
    for dx, dz in prsty:
        f = M.spoj(0.35 * s, f, M.koule((x + dx * s, 0.62 * s, z + (-2.15 + dz) * s), (0.56 * s, 0.62 * s, 0.75 * s)))
    f = M.zem(f)
    ven = [M.sit(f, (x - 4 * s, -0.3 * s, z - 5 * s), (x + 4 * s, h * 1.4 + s, z + 5 * s), cil, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.12 * (P[:, 1] < ponozka), brisko=(ponozka - P[:, 1]) * 1.5 / s),
                 stin=lambda P: np.minimum(f(P), P[:, 1] + 0.1), krok=max(8.5 * s, h * 1.4) / 54)]
    if drapy:
        for dx, dz in prsty:
            o = v(x + dx * s, 0.62 * s, z + (-2.72 + dz) * s)
            ven.append(M.trubka([(*o, 0.34 * s), (*(o + v(0, 0.02, -0.5) * s), 0.28 * s), (o[0], 0.1 * s, o[2] - 1.15 * s, 0)], 4, 5, drapy, spodek=False))
    return ven


def ocas(B, body, n, stran, znak=None):
    return M.trubka(body, n, stran, lambda t, b, P, N: B.kuze(0.50 + 0.18 * N[:, 1], znak=znak(t) if znak else None), spodek=False)


def pruh(B, f, body, w, n=9):
    """Tygri prouzek polozeny na srst."""
    return B_.stuha(f, body, [(0, 0.05), (0.25, w * 0.8), (0.5, w), (0.75, w * 0.8), (1, 0.05)], lambda t, q, P, N: B.kuze(0.50 + 0.18 * N[:, 1], znak=np.full(len(t), 9.0)), vyska=0.10, n=n, sloupcu=2, zapust=0.05)


# ------------------------------------------------------------------ podoby

def baby():
    B = M.Barvy(PALETA, "baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0, **{**HLAVA, "oko_mira": (1.72, 2.12), "koutky": 0.6}), (0, 10.6, -1.6), 1.18, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 4.2, 2.2), (4.6, 4.2, 4.6)), M.koule((0, 6.6, 0.4), (3.2, 3.0, 3.2))))
    sv = M.ton(4, 13)
    brich = M.koule((0, 4.4, -2.6), (2.8, 3.8, 3.2))
    d = {}
    d["Body"] = ((0, 4.6, 1.8), [M.sit(telo, (-6, 0, -4), (6, 11, 8), 320, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-brich(P)), True, stin=B_.okoli(telo, H.sdf))])
    hl = [H.lebka(860)] + H.tvare() + B_.cumacek(H, B, (0.62, 0.42, 0.40), (0, -0.55, -3)) + B_.vousky(H, B, ((-1.3, 0.12), (-1.75, -0.15)), (2.3, 2.1), 0.07, "rasa")
    hl += usi(B, (3.2, 3.0, 0.4), (4.9, 7.6, 0.2), 5.2)
    # oblacek na temeni
    hl.append(B_.oblak([(0, 5.2, -0.6, 1.75), (-1.35, 4.9, -0.2, 1.25), (1.4, 5.0, -0.5, 1.2), (0.45, 6.7, -0.4, 1.15), (0.0, 4.9, 0.9, 1.3)], 330, B, k=0.45))
    hl.append(M.skvrna(H.f, (0, 0.6, 0), (0, 0.52, -1), 0.50, 0.85, B.jedna("zar"), dilku=12, posun=0.05))
    d["Head"] = (H.bod(0, -2.6, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(180, 0.52)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    d["Paw_FR"] = ((1.9, 4.6, -2.0), noha(B, 2.0, -2.2, 4.8, 0.86, False, sv, 170, 1.5))
    d["Paw_BR"] = ((3.4, 3.0, 2.6), noha(B, 3.7, 1.6, 3.0, 0.98, True, sv, 180, 1.4))
    d["Tail"] = ((0, 2.8, 6.0), [ocas(B, [(0, 2.8, 5.4, 1.3), (1.6, 2.4, 8.0, 1.15), (3.6, 4.2, 9.2, 1.0), (4.4, 6.8, 9.0, 0.9)], 8, 7),
                                 B_.oblak([(4.5, 8.0, 9.0, 1.8), (3.4, 9.2, 9.3, 1.35), (5.6, 9.2, 8.8, 1.3), (4.6, 10.4, 9.1, 1.2)], 230, B, k=0.45)])
    return d


def junior():
    B = M.Barvy(PALETA, "junior")
    H = M.Hlava(B, M.tvar_hlavy(0.12, **{**HLAVA, "lebka": ((0, 0.3, 0.2), (5.0, 4.2, 4.6)), "tvar": ((2.7, -1.2, -1.1), (2.9, 2.3, 2.9)), "cumak": ((0, -1.1, -3.4), (2.2, 1.5, 2.5)), "spicka": ((0, -1.0, -4.9), (1.5, 1.1, 1.3)),
                                         "hrbolky": ((0.95, -1.25, -5.3), (1.2, 0.9, 1.0)), "celist": ((0, -2.0, -4.2), (1.3, 0.75, 1.9)), "brisko": ((0, -1.8, -5.8), (2.7, 1.6, 2.4)),
                                         "oko": (v(2.25, 0.55, -1.0), v(0.36, 0.04, -1)), "oko_mira": (1.6, 1.9), "oko_natoceni": 6, "koutky": 0.9, "usmev_uhel": 36, "usmev_sila": 0.12}),
                (0, 21.4, -6.8), 1.26, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.had([(0, 13.6, 6.6, 3.2), (0, 16.4, 1.8, 2.9), (0, 14.4, -3.2, 3.3)], 10), M.had([(0, 14.6, -3.8, 3.0), (0, 18.4, -5.8, 2.4)])))
    sv = M.ton(11, 22)
    brich = M.koule((0, 13.6, -7.0), (2.2, 4.2, 3.4))
    d = {}
    tb = [M.sit(telo, (-6, 7, -9), (6, 23, 12), 460, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-brich(P)), True, stin=B_.okoli(telo, H.sdf))]
    for z, y in ((0.4, 19.6), (3.4, 18.9), (6.2, 17.0)):
        tb.append(pruh(B, telo, [(-3.4, y - 3.8, z + 0.9), (-2.0, y - 1.0, z), (0, y, z - 0.3), (2.0, y - 1.0, z), (3.4, y - 3.8, z + 0.9)], 0.62, 11))
    d["Body"] = ((0, 13.2, 1.6), tb)
    # limecek z pary
    d["Nape"] = ((0, 15.6, -4.6), [B_.oblak([(0, 14.6, -8.0, 1.9), (2.3, 15.2, -7.0, 1.8), (-2.3, 15.2, -7.0, 1.8), (3.3, 16.4, -4.6, 1.6), (-3.3, 16.4, -4.6, 1.6), (2.0, 17.2, -2.4, 1.8), (-2.0, 17.2, -2.4, 1.8), (0, 17.4, -1.4, 1.8)], 480, B, k=0.5)])
    hl = [H.lebka(740)] + H.tvare() + B_.cumacek(H, B, (0.66, 0.44, 0.42), (0, -0.45, -3.4)) + B_.vousky(H, B, ((-1.1, 0.16), (-1.6, -0.12)), (3.0, 2.8), 0.08)
    hl += usi(B, (2.9, 2.6, 0.4), (6.0, 9.6, 0.6), 6.4, (0.5, 0.3, 0), n=9)
    hl.append(B_.oblak([(0, 4.5, -0.4, 1.3), (0.9, 5.2, 0.4, 1.0), (-0.9, 4.7, 0.5, 1.0), (0.0, 5.9, 0.6, 0.85)], 160, B, k=0.4))
    for sm, a, b in (((0, 0.55, -1), 0.42, 0.95), ((0.34, 0.62, -1), 0.30, 0.65), ((-0.34, 0.62, -1), 0.30, 0.65)):  # znak na cele
        hl.append(M.skvrna(H.f, (0, 0.6, 0), sm, a, b, B.jedna("zar"), dilku=10, posun=0.05))
    d["Head"] = (H.bod(0, -2.4, 1.4), H.do(hl))
    d["Beak"] = (H.bod(0, -1.9, -0.6), H.do([H.celist(230, 0.52), M.trubka([(0.8, -1.8, -5.3, 0.26), (0.82, -1.3, -5.95, 0.18), (0.8, -0.85, -6.1, 0)], 4, 5, B.pas("drap"), spodek=False)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    d["Paw_FR"] = ((2.3, 12.4, -3.2), noha(B, 2.3, -3.6, 13.6, 0.94, False, sv, 210, 3.4))
    d["Paw_BR"] = ((2.4, 12.4, 5.6), noha(B, 2.6, 6.4, 13.2, 1.02, True, sv, 230, 3.4))
    d["Tail"] = ((0, 14.4, 8.8), [ocas(B, [(0, 14.6, 7.8, 1.5), (0, 15.6, 11.6, 1.2), (0, 20.4, 13.0, 1.1), (-0.4, 25.6, 11.8, 1.0)], 10, 7, lambda t: np.sin(t * 21) * 2 - 0.9),
                                  B_.oblak([(-0.4, 27.6, 11.6, 2.9), (1.9, 28.8, 12.0, 2.1), (-2.6, 29.0, 11.4, 2.1), (-0.4, 30.8, 11.8, 2.1), (0.2, 28.6, 13.8, 2.0)], 300, B, k=0.5)])
    return d


def adult():
    B = M.Barvy(PALETA, "adult")
    hrbet = lambda P, N: (N[:, 1] - 0.55) * 6
    H = M.Hlava(B, M.tvar_hlavy(0.45, **{**HLAVA, "lebka": ((0, 0.3, 0.3), (4.2, 3.7, 4.5)), "tvar": ((2.4, -0.9, -1.2), (2.3, 1.9, 2.6)), "cumak": ((0, -1.1, -3.9), (1.9, 1.4, 2.8)), "spicka": ((0, -1.1, -5.7), (1.4, 1.05, 1.4)),
                                         "hrbolky": ((0.8, -1.35, -6.1), (1.0, 0.8, 1.0)), "celist": ((0, -2.0, -4.8), (1.2, 0.7, 2.2)), "brada": ((0, -2.1, -2.4), (1.5, 0.9, 2.0)), "brisko": ((0, -1.9, -6.4), (2.2, 1.5, 2.6)),
                                         "oboci": 0.40, "oboci_kde": (1.9, 1.75, -3.2), "oboci_sklon": 20, "oko": (v(2.0, 0.45, -1.2), v(0.52, 0.05, -1)), "oko_mira": (1.5, 1.08), "oko_natoceni": 19,
                                         "oko_obraz": 1, "oko_dilku": 24, "lesky": ((0.30, 0.24, 0.22, 12),), "koutky": 0.35, "usmev_uhel": 34, "usmev_z": -4.6, "usmev_sila": 0.11}),
                (0, 36.6, -23.6), 1.30, 2)
    trup = [M.koule((0, 17.6, -9.0), (4.6, 5.8, 6.4)), M.koule((0, 19.0, 4.0), (3.1, 3.2, 12.5)), M.koule((0, 18.4, 15.6), (4.3, 4.6, 6.0))]
    krk = [(0, 20.6, -11.0, 4.2), (0, 27.4, -18.4, 3.0), (0, 34.4, -20.6, 2.6)]
    telo = M.zrcadlo(M.spoj(3, *trup, M.had(krk, 9)))
    sv = M.ton(16, 34)
    brich = M.had([(0, 14.0, -16.0, 3.0), (0, 21.6, -18.6, 2.8), (0, 31.0, -23.6, 2.6)], 8)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, znak=hrbet(P, N), brisko=-brich(P))
    d = {}
    tb = [M.sit(telo, (-7, 9, -27), (7, 39, 24), 960, kuze, True, stin=B_.okoli(telo, H.sdf))]
    for z in (4.5, 8.8, 13.0, 17.0):
        tb.append(pruh(B, telo, [(-3.6, 17.6, z + 1.4), (-2.4, 21.0, z), (0, 22.8, z - 0.4), (2.4, 21.0, z), (3.6, 17.6, z + 1.4)], 0.75, 11))
    d["Body"] = ((0, 18.4, 2.6), tb)
    # para z krku: limec a tri proudy dozadu
    d["Nape"] = ((0, 23.0, -12.6), [
        B_.oblak([(0, 18.8, -17.4, 2.6), (2.9, 20.4, -16.4, 2.6), (-2.9, 20.4, -16.4, 2.6), (4.2, 23.2, -13.6, 2.8), (-4.2, 23.2, -13.6, 2.8), (2.3, 25.6, -11.4, 2.9), (-2.3, 25.6, -11.4, 2.9)], 430, B, k=0.6),
        B_.oblak(B_.proud([(0, 29.6, -14.0, 3.4), (0, 30.0, -8.6, 4.4), (0.4, 29.6, -2.0, 3.8), (0, 31.0, 4.2, 2.8), (0, 33.0, 8.6, 1.8)], 7, 0.65, 0.75), 560, B, k=0.7),
        *M.oba(B_.oblak(B_.proud([(4.2, 24.6, -11.6, 3.1), (7.0, 25.0, -6.6, 3.1), (9.4, 26.2, -1.4, 2.5), (11.8, 28.4, 3.0, 1.9), (13.2, 30.2, 5.6, 1.25)], 7, 0.6), 340, B, k=0.6))])
    hl = [H.lebka(820)] + B_.cumacek(H, B, (0.62, 0.42, 0.42), (0, -0.55, -4)) + B_.vousky(H, B, ((-1.1, 0.22), (-1.6, -0.08)), (4.4, 4.0), 0.09)
    hl += usi(B, (2.4, 2.6, 0.6), (4.6, 8.4, 1.4), 4.9, (0.5, 0.2, -0.2), n=9)
    hl.append(M.skvrna(H.f, (0, 0.6, 0), (0, 0.62, -1), 0.36, 1.10, B.jedna("zar"), dilku=12, posun=0.05))
    hl += [M.skvrna(H.f, (0, 0.6, 0), (0.30 * s, 0.72, -1), 0.24, 0.75, B.jedna("zar"), dilku=10, posun=0.05, natoceni=-18 * s) for s in (-1, 1)]
    for s in (-1, 1):  # tmave linky od oka k uchu
        hl.append(B_.stuha(H.f, [(3.1 * s, 0.9, -2.9), (3.8 * s, 1.5, -1.6), (4.1 * s, 2.0, 0.0)], [(0, 0.34), (0.5, 0.26), (1, 0.02)], lambda t, q, P, N: B.plna("rasa", len(t)), vyska=0.06, n=6, sloupcu=2, zapust=0.04))
    d["Head"] = (H.bod(0, -1.8, 2.0), H.do(hl))
    d["Beak"] = (H.bod(0, -1.8, -0.8), H.do([H.celist(260, 0.50)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    d["Paw_FR"] = ((3.5, 15.8, -9.6), noha(B, 3.5, -9.8, 16.4, 1.36, False, sv, 260, 3.2))
    d["Paw_BR"] = ((3.6, 16.6, 15.0), noha(B, 3.7, 15.4, 17.2, 1.46, True, sv, 280, 3.2))
    d["Tail"] = ((0, 19.4, 19.8), [ocas(B, [(0, 19.2, 18.6, 2.0), (0, 17.6, 25.0, 1.6), (0, 12.0, 32.0, 1.45), (0, 10.4, 39.6, 1.35), (0, 15.6, 45.0, 1.25)], 13, 7, lambda t: (t - 0.55) * 6),
                                   B_.oblak(B_.proud([(0, 17.6, 45.8, 2.8), (0, 23.4, 47.0, 5.0), (0.4, 31.0, 46.6, 5.4), (-0.2, 39.0, 48.4, 4.0), (0, 45.0, 51.6, 2.5)], 7, 0.62, 0.74), 600, B, k=0.7)])
    return d


def kralovna():
    B = M.Barvy(PALETA, "max")
    hrbet = lambda P, N: (N[:, 1] - 0.5) * 5
    H = M.Hlava(B, M.tvar_hlavy(0.6, **{**HLAVA, "lebka": ((0, 0.3, 0.3), (4.4, 3.8, 4.6)), "tvar": ((2.6, -0.9, -1.2), (2.4, 2.0, 2.8)), "cumak": ((0, -1.1, -4.0), (2.1, 1.5, 2.9)), "spicka": ((0, -1.1, -5.9), (1.5, 1.1, 1.5)),
                                        "hrbolky": ((0.9, -1.4, -6.3), (1.1, 0.85, 1.05)), "celist": ((0, -2.15, -5.0), (1.35, 0.8, 2.4)), "brada": ((0, -2.3, -2.4), (1.8, 1.0, 2.2)), "brisko": ((0, -2.0, -6.6), (2.4, 1.6, 2.8)),
                                        "oboci": 0.65, "oboci_kde": (2.0, 1.8, -3.2), "oboci_sklon": 23, "oko": (v(2.1, 0.45, -1.2), v(0.50, 0.05, -1)), "oko_mira": (1.65, 1.02), "oko_natoceni": 21,
                                        "oko_obraz": 2, "oko_dilku": 26, "lesky": ((0.32, 0.20, 0.20, 12),), "koutky": 0.3, "usmev_uhel": 34, "usmev_z": -4.8, "usmev_sila": 0.13}),
                (0, 69.0, -28.0), 2.35, -2, hrbet=lambda P, N: (P[:, 1] - 2.6) * 2)
    trup = [M.koule((0, 38.0, -9.0), (9.6, 12.6, 11.4)), M.koule((0, 39.0, 6.0), (6.4, 7.2, 16.0)), M.koule((0, 38.4, 20.0), (8.4, 9.0, 9.6))]
    krk_b = [(0, 44.0, -13.0, 8.6), (0, 55.0, -20.0, 6.6), (0, 65.0, -23.6, 5.8)]
    krk = M.had(krk_b, 9)
    telo = M.zrcadlo(M.spoj(5, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(5, *trup, krk))
    sv = M.ton(36, 56)
    brich = M.had([(0, 32.0, -22.0, 6.0), (0, 46.0, -24.6, 5.6), (0, 60.0, -30.0, 5.0)], 8)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, znak=hrbet(P, N), brisko=-brich(P))
    zar = B.jedna("zar")
    oblak = lambda koule, cil, **q: B_.oblak(koule, cil, B, "para_max", **q)
    d = {}
    d["Body"] = ((0, 38.6, 3.0), [M.sit(telo, (-13, 22, -30), (13, 62, 32), 640, kuze, True, stin=B_.okoli(cely))])
    # zhave znaky na bocich
    gl = []
    for t in ([(0, 44, -1), (0, 41, 3.0), (0, 41.5, 7.0), (0, 38, 11)], [(0, 40, -3), (0, 37, 0.5), (0, 37.5, 4.0), (0, 34.6, 7)], [(0, 43, 17), (0, 40, 20.0), (0, 40.5, 23.0), (0, 36.5, 26)]):
        gl += M.oba(B_.stuha(cely, t, [(0, 0.05), (0.3, 0.75), (0.7, 0.65), (1, 0.03)], lambda t, q, P, N: zar(t), vyska=0.35, smer=(1, 0, 0), n=8, sloupcu=2))
    d["Glow"] = ((0, 38.6, 3.0), gl)
    # hriva: limec na hrudi, dva mohutne proudy do stran a dozadu, jeden od temene po krku
    nb = [M.sit(M.zrcadlo(krk), (-10, 34, -32), (10, 73, -2), 170, kuze, True, stin=B_.okoli(cely, H.sdf)),
          oblak([(0, 42.0, -23.4, 5.4), (5.6, 44.6, -21.0, 5.6), (-5.6, 44.6, -21.0, 5.6), (0, 36.6, -21.4, 3.6), (9.4, 48.6, -15.0, 5.8), (-9.4, 48.6, -15.0, 5.8), (6.6, 53.6, -10.0, 6.0), (-6.6, 53.6, -10.0, 6.0)], 480, k=1.2),
          *M.oba(oblak(B_.proud([(9.0, 54.0, -10.0, 8.0), (17.0, 55.0, -3.0, 9.6), (26.0, 58.0, 5.0, 8.0), (33.0, 63.4, 10.6, 5.4), (38.0, 69.6, 13.0, 3.2)], 6, 0.75, 0.74), 540, k=0.9)),
          oblak(B_.proud([(0, 70.0, -17.0, 6.6), (0, 66.0, -8.0, 9.0), (0, 62.0, 2.0, 8.0), (0, 62.0, 11.0, 5.4), (0, 65.0, 18.0, 2.6)], 6, 0.7, 0.74), 500, k=0.9)]
    d["Nape"] = ((0, 48.0, -15.0), nb)
    hl = [H.lebka(720)] + B_.cumacek(H, B, (0.66, 0.44, 0.44), (0, -0.55, -4)) + B_.vousky(H, B, ((-1.1, 0.24), (-1.6, -0.06)), (5.0, 4.6), 0.085)
    hl += usi(B, (2.5, 2.7, 0.6), (5.0, 9.4, 1.6), 5.2, (0.6, 0.2, -0.2), n=9, konec="zar")
    hl.append(H_oblak(H, oblak))
    for s in (-1, 1):
        hl.append(B_.stuha(H.f, [(3.3 * s, 1.0, -3.0), (4.0 * s, 1.7, -1.6), (4.3 * s, 2.4, 0.0)], [(0, 0.38), (0.5, 0.28), (1, 0.02)], lambda t, q, P, N: B.plna("rasa", len(t)), vyska=0.06, n=6, sloupcu=2, zapust=0.04))
    d["Head"] = (H.bod(0, -1.8, 2.0), H.do(hl))
    hg = [M.skvrna(H.f, (0, 0.6, 0), (0, 0.66, -1), 0.42, 1.25, zar, dilku=12, posun=0.06)]
    for s in (-1, 1):
        hg += [M.skvrna(H.f, (0, 0.6, 0), (0.30 * s, 0.76, -1), 0.28, 0.85, zar, dilku=10, posun=0.06, natoceni=-20 * s),
               M.skvrna(H.f, (0, 0.2, 0), (1.0 * s, -0.12, -0.62), 0.22, 0.62, zar, dilku=8, posun=0.06, natoceni=60 * s),
               M.skvrna(H.f, (0, -0.5, 0), (1.0 * s, -0.12, -0.55), 0.20, 0.50, zar, dilku=8, posun=0.06, natoceni=70 * s)]
    d["Head_Glow"] = (H.bod(0, -1.8, 2.0), H.do(hg))
    d["Beak"] = (H.bod(0, -1.9, -0.8), H.do([H.celist(240, 0.48)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    drapy = B.pas("zar", 0.1, 0.9)
    d["Paw_FR"] = ((7.4, 35.6, -10.4), noha(B, 7.6, -10.6, 36.0, 2.60, False, sv, 210, 1.0, drapy)
                   + [oblak([(7.6, 6.4, -13.4, 2.6), (10.2, 6.8, -10.8, 2.5), (5.0, 6.8, -10.8, 2.5), (7.6, 7.4, -8.0, 2.6)], 100, k=0.8)])
    d["Paw_BR"] = ((7.2, 36.6, 19.4), noha(B, 7.8, 20.0, 37.0, 2.70, True, sv, 240, 1.0, drapy)
                   + [oblak([(7.8, 6.6, 20.0, 2.6), (10.4, 7.0, 22.8, 2.5), (5.2, 7.0, 22.8, 2.5), (7.8, 7.6, 25.6, 2.6)], 100, k=0.8)])
    # vejir peti ocasu
    tl, tg = [], []
    for i, l in ((-2, 0.92), (-1, 1.02), (0, 1.10), (1, 1.02), (2, 0.92)):
        a = math.radians(i * 33)
        ven, nah = math.sin(a), math.cos(a)
        bod = lambda r, z: v(ven * r * l * 1.05, 38.0 + nah * r * l * 0.98 - (1 - nah) * 2, z)
        stopka = [(*bod(1, 25.0), 3.6), (*(bod(7, 35.0) - v(0, 4 * nah, 0)), 3.0), (*bod(19, 42.0), 2.7), (*bod(28, 43.0), 2.4)]
        tl.append(ocas(B, stopka, 8, 7, lambda t: (t - 0.6) * 7))
        tl.append(oblak(B_.proud([(*bod(28, 43.0), 3.8), (*bod(36, 43.6), 6.9), (*bod(45, 46.0), 5.6), (*bod(51, 49.0), 3.0)], 5, 0.62, zaklad=i), 270, k=0.9))
        s = M.norm(bod(54, 51) - bod(48, 47.5))
        tg.append(M.plamen(bod(51, 49.0) + s * 1.2, s, 8.5, 4.6, B.pas("zar", 0.2, 1.0), prohnuti=0.18, tloustka=0.9, n=6, stran=6, vztah=(nah, -ven, 0.01), plnost=1.4))
    d["Tail"] = ((0, 38.6, 27.0), tl)
    d["Tail_Glow"] = ((0, 38.6, 27.0), tg)
    return d


def H_oblak(H, oblak):
    """Oblacek mezi usima, navazuje na hrivu."""
    return oblak([(0, 4.2, 0.2, 1.5), (0.9, 4.9, 1.4, 1.3), (-0.9, 4.7, 1.6, 1.3), (0, 4.0, 3.2, 1.7)], 200, k=0.45)


if __name__ == "__main__":
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B_.neon((1, 0.42, 0.06))
    PALETA = paleta()
    B_.spust("Vapurr", VEN, {1: baby, 2: junior, 3: adult, 4: kralovna}, MERA, PALETA)
