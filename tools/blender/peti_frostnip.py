"""Frostnip (ledovy tulen): ctyri podoby, kazda s vlastni siluetou.

  blender --background --factory-startup -t 4 --python tools/blender/peti_frostnip.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

1 Baby   = bila kulicka na bryse, ploutvicky do stran, jediny krystalek na temeni
2 Junior = vzprimeny lachtan: hrud nahoru, zadek na zemi, dlouhe predni ploutve, ocas nahoru, prvni krystaly a zoubky
3 Adult  = tezky mroz: mohutny hrb, hlava nizko vpredu, dlouhe kly, ctyri silne nohy, ledovy hreben
4 Max    = ledovy vladce: vztyceny krk, koruna, krystaly z ramen daleko do stran, zdvizeny ocas s lopatou

Dily jako Cindrake; Baby nema Paw_B* (zadni ploutvicky jsou v Tail), kridla nema zadna podoba.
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

VEN = B_.slozka("frostnip")
MERA = {1: 0.082, 2: 0.086, 3: 0.090, 4: 0.0975}
MODRE = [(0, 0x9CF4FF), (0.3, 0x4CC4F8), (0.6, 0x2A78D8), (1, 0x1A2E78)]


def paleta():
    return M.Paleta(
        os.path.join(VEN, "Frostnip_paleta.png"),
        kuze={
            "baby": ([(0, 0xD8C8B0), (0.35, 0xF6E8D0), (0.7, 0xFFF8E8), (1, 0xFFFFFF)], [(0, 0x8CB8DC), (0.25, 0xB4D8F0), (0.5, 0xD8F0FC), (0.75, 0xEEFAFF), (1, 0xFFFFFF)],
                     [(0, 0x5C9CD4), (0.4, 0x84C4F0), (0.8, 0xA8DEFC), (1, 0xC8EEFF)], 0.10),
            "junior": ([(0, 0xA8C4DC), (0.35, 0xDCEEF8), (0.7, 0xF6FCFF), (1, 0xFFFFFF)], [(0, 0x1C64B4), (0.25, 0x2E88D8), (0.5, 0x4EAEF4), (0.75, 0x74C8FF), (1, 0xA4E0FF)],
                       [(0, 0x164C94), (0.4, 0x2468BC), (0.8, 0x3480D4), (1, 0x549CE4)], 0),
            "adult": ([(0, 0xB49468), (0.35, 0xDCC498), (0.7, 0xF6E6C4), (1, 0xFFF6E2)], [(0, 0x14306C), (0.25, 0x1F4690), (0.5, 0x2E62B4), (0.75, 0x447CCC), (1, 0x68A0E4)],
                      [(0, 0x0E1E48), (0.4, 0x183064), (0.8, 0x24447E), (1, 0x365C9C)], 0.10),
            "max": ([(0, 0x7CA8D0), (0.35, 0xB8DCF4), (0.7, 0xE8F8FF), (1, 0xFFFFFF)], [(0, 0x10184A), (0.25, 0x1A2868), (0.5, 0x283E90), (0.75, 0x3A56B0), (1, 0x5878D0)],
                    [(0, 0x0A0E30), (0.4, 0x121A48), (0.8, 0x1E2C64), (1, 0x304280)], 0.10),
        },
        prechody={
            "krystal": [(0, 0x2E7CD0), (0.3, 0x4CB0F0), (0.6, 0x86E2FF), (0.85, 0xC8F6FF), (1, 0xFFFFFF)],
            "krystal_max": [(0, 0x14348C), (0.3, 0x2260C8), (0.55, 0x34A4F0), (0.8, 0x6CE8FF), (1, 0xD8FFFF)],
            "kel": [(0, 0xC8A470), (0.3, 0xEEDCB0), (0.65, 0xFFF8E4), (1, 0xDFF8FF)],
            "kel_max": [(0, 0xB8C8E0), (0.45, 0xF2FAFF), (0.7, 0xA8F0FF), (1, 0x38E8F8)],
            "srst": [(0, 0x7CB4E0), (0.35, 0xBEE2F8), (0.7, 0xF0FAFF), (1, 0xFFFFFF)],
        },
        plne={"tma": 0x24224A, "bila": 0xFFFFFF, "nozdra": 0x1E2238, "tvar": 0xFF8CAC, "rasa": 0x222848, "zar": 0x4CF8F4, "jazyk": 0xF07C94},
        oci=[B_.malba_oka((0.54, 0.60), MODRE, obrys=0x141830), B_.malba_oka((0.40, 0.66), MODRE, 0.72, 0x101428), B_.malba_oka((0.20, 0.72), [(0, 0xFFFFFF), (0.4, 0x7CFCF8), (0.8, 0x24B8EC), (1, 0x1650B4)], 0.78, 0x0A0C20)],
    )


PALETA = None

HLAVA = dict(  # tuleni hlava: kulata, na konci dva polstarky pod cumackem
    lebka=((0, 0.2, 0.2), (5.4, 4.8, 4.9)), tvar=((2.5, -1.5, -1.1), (3.2, 2.8, 3.2)),
    cumak=((0, -1.0, -3.0), (2.7, 1.8, 2.6)), spicka=((0, -0.9, -4.5), (1.8, 1.3, 1.5)), hrbolky=((1.05, -1.15, -5.0), (1.35, 1.0, 1.15)),
    celist=((0, -2.05, -4.0), (1.35, 0.8, 2.0)), brada=((0, -2.2, -2.4), (1.5, 0.9, 1.6)), brisko=((0, -1.6, -5.6), (3.0, 1.9, 2.4)),
    oko=(v(2.3, 0.45, -1.0), v(0.30, 0.03, -1)))


def noha(B, x, z, h, s, natoc, prsty, sv, cil, lem=0.72, drapy=None, siroke=1.0):
    """Silna noha zakoncena ploutvi z prstu do vejire. Vrati kusy; drapy = jmeno prechodu pro ledove nehty."""
    f = M.spoj(1.8 * s, M.koule((x * 0.94, h * 0.94, z), (2.5 * s * siroke, max(h * 0.40, 2.2 * s), 3.2 * s)),
               M.had([(x, h * 0.70, z + 0.1 * s, 2.0 * s), (x * 1.04, h * 0.36, z + 0.5 * s, 1.55 * s), (x * 1.08, 1.3 * s, z, 1.5 * s)], 8))
    x *= 1.08
    konce = []
    for u, l in prsty:
        a = math.radians(natoc + u)
        k = v(x + math.sin(a) * l * s, 0.62 * s, z - math.cos(a) * l * s)
        f = M.spoj(0.8 * s, f, M.had([(x, 0.95 * s, z, 1.25 * s), (*(v(x, 0.8 * s, z) * 0.45 + k * 0.55), 0.95 * s), (*k, 0.72 * s)]))
        konce.append((k, v(math.sin(a), 0, -math.cos(a))))
    f = M.zem(f)
    dosah = max(l for _, l in prsty) * s
    R = lambda P: np.hypot(P[:, 0] - x, P[:, 2] - z) - 4 * np.clip(P[:, 1] - 2.4 * s, 0, 99)
    ven = [M.sit(f, (x - dosah - 2 * s, -0.3 * s, z - dosah - 2 * s), (x + dosah + 2 * s, h * 1.5 + s, z + max(4 * s, 0.6 * dosah)), cil,
                 lambda P, N, ao: B.kuze(sv(P, N, ao), znak=(R(P) - lem * dosah) * 1.6 / s), stin=lambda P: np.minimum(f(P), P[:, 1] + 0.1), krok=max(2 * dosah + 4 * s, h * 1.5) / 54)]
    if drapy:
        for k, sm in konce:
            ven.append(M.trubka([(*(k + sm * 0.45 * s), 0.42 * s), (*(k + sm * 1.0 * s), 0.34 * s), (*(k + sm * 1.7 * s - v(0, 0.45 * s, 0)), 0)], 4, 5, B.pas(drapy, 0.45, 1.0), spodek=False))
    return ven


# ------------------------------------------------------------------ podoby

def baby():
    B = M.Barvy(PALETA, "baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0, **{**HLAVA, "oko_mira": (1.72, 2.08), "koutky": 0.55, "usmev_uhel": 30, "usmev_sila": 0.11}), (0, 8.4, -3.0), 1.26, 0)
    telo = M.zrcadlo(M.spoj(3, M.koule((0, 5.4, 3.4), (6.7, 5.4, 7.6)), M.koule((0, 3.6, 8.6), (3.6, 3.0, 4.6))))
    sv = M.ton(4, 14)
    d = {}
    skv = lambda a, b: B.kuze(np.full(len(a), 0.75), znak=np.full(len(a), 9.0))
    tb = [M.sit(telo, (-8, 0, -6), (8, 12, 15), 420, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.12), True, stin=B_.okoli(telo, H.sdf))]
    for p, sm, a in (((0, 6, 4), (0.35, 1, 0.55), 1.3), ((0, 6, 4), (-0.45, 1, 0.9), 1.0), ((0, 6, 4), (0.95, 0.6, 0.35), 0.9), ((0, 6, 4), (-1.0, 0.7, 0.2), 1.1), ((0, 5, 7), (0.2, 1, 0.9), 0.75)):
        tb.append(M.skvrna(telo, p, sm, a, a * 0.85, skv, dilku=11, kruhu=2, posun=0.05))
    d["Body"] = ((0, 5.2, 3.2), tb)
    hl = [H.lebka(880)] + H.tvare() + B_.cumacek(H, B, (0.85, 0.60, 0.5)) + B_.vousky(H, B, ((-1.45, 0.02), (-1.9, -0.25)), (1.9, 1.7), 0.075, "rasa")
    hl += [B_.krystal(B, (0, 4.4, 0.0), (0.10, 1, 0.16), 3.5, 2.0, stran=6, od=0.15)]
    d["Head"] = (H.bod(0, -2.6, 1.4), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(110, 0.52)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    lem = lambda P, N, ao, q: B.kuze(0.62 + 0.2 * N[:, 2] - 0.2 * (1 - ao), znak=(q - 0.52) * 9)
    pl = B_.vejir(((-24, 5.0), (0, 5.8), (24, 5.2)), 1.5, 1.0, 0.62, 170, lem)
    d["Paw_FR"] = ((5.4, 3.0, -1.4), [pl.presun((5.0, 2.3, -1.4), M.otoceni(0, -62) @ M.otoceni(-104))])
    z = [B_.vejir(((-20, 4.2), (12, 4.8)), 1.4, 1.05, 0.6, 130, lem)]
    d["Tail"] = ((0, 3.4, 11.0), [M.trubka([(0, 3.4, 9.6, 2.6), (0, 3.2, 12.4, 1.7), (0, 3.9, 14.0, 1.1)], 5, 8, lambda t, u, P, N: B.kuze(0.55 + 0.2 * N[:, 1]), spodek=False)]
                 + [k.presun((0.5 * s, 3.6, 13.0), M.otoceni(52, 26 * s)) for s in (1, -1) for k in z])
    return d


def junior():
    B = M.Barvy(PALETA, "junior")
    H = M.Hlava(B, M.tvar_hlavy(0.15, **{**HLAVA, "lebka": ((0, 0.3, 0.3), (4.8, 4.4, 4.8)), "tvar": ((2.3, -1.4, -1.2), (2.9, 2.5, 3.2)),
                                         "cumak": ((0, -0.9, -3.8), (2.6, 1.8, 2.8)), "spicka": ((0, -0.7, -5.8), (1.8, 1.35, 1.6)), "hrbolky": ((1.1, -0.95, -6.2), (1.4, 1.05, 1.25)),
                                         "celist": ((0, -2.0, -5.0), (1.7, 0.85, 2.2)), "brada": ((0, -2.2, -2.8), (1.7, 1.0, 1.8)), "brisko": ((0, -1.8, -6.6), (3.1, 2.1, 3.4)),
                                         "oko": (v(2.1, 0.75, -1.0), v(0.36, 0.05, -1)), "oko_mira": (1.6, 1.95), "oko_natoceni": -4, "koutky": 0.85, "usmev_uhel": 38, "usmev_z": -4.4, "usmev_sila": 0.13}),
                (0, 21.6, -5.6), 1.18, 2)
    hr = [(0, 5.4, 9.0, 4.6), (0, 7.6, 3.0, 6.0), (0, 12.6, -1.6, 5.4), (0, 17.6, -3.8, 4.2)]
    telo = M.zrcadlo(M.had(hr, 16))
    sv = M.ton(6, 26)
    brich = M.had([(0, 4.0, -4.6, 4.0), (0, 10.0, -7.6, 3.9), (0, 16.5, -9.0, 3.6)], 8)
    d = {}
    tb = [M.sit(telo, (-7.5, 0, -10), (7.5, 23, 15), 640, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, brisko=-brich(P)), True, stin=B_.okoli(telo, H.sdf))]
    skv = lambda a, b: B.kuze(np.full(len(a), 0.7), znak=np.full(len(a), 9.0))
    for y, z, sm, a in ((9, 3, (0.55, 0.7, 0.8), 1.5), (9, 3, (-0.7, 0.8, 0.7), 1.2), (12, 0, (0.8, 0.4, 0.8), 1.0), (12, 0, (-0.9, 0.3, 0.6), 1.3), (6, 8, (0.5, 1, 0.4), 1.0), (6, 7, (-0.95, 0.7, 0.2), 0.9)):
        tb.append(M.skvrna(telo, (0, y, z), sm, a, a * 0.8, skv, dilku=11, kruhu=2, posun=0.06))
    for y, z, l, s in ((13.0, 0, 5.6, 2.8), (9.6, 4, 4.4, 2.3)):
        p = M.paprsek(telo, v(0, y, z), v(0, 0.75, 1))[0]
        tb.append(B_.krystal(B, p, (0, 0.8, 0.9), l, s))
    d["Body"] = ((0, 9.0, 2.0), tb)
    hl = [H.lebka(800)] + H.tvare() + B_.cumacek(H, B, (1.0, 0.68, 0.6), (0, 0.15, -4)) + B_.vousky(H, B, ((-0.8, 0.20), (-1.3, -0.10)), (2.9, 2.6), 0.09)
    hl += [B_.krystal(B, (0, 4.3, 0.2), (0, 1, 0.35), 5.4, 2.4), *M.oba(B_.krystal(B, (2.0, 3.9, 0.4), (0.55, 1, 0.35), 3.6, 1.9))]
    d["Head"] = (H.bod(0, -2.8, 1.6), H.do(hl))
    H_zuby = [M.trubka([(0.95 * s, -1.75, -6.5, 0.40), (0.98 * s, -2.7, -6.75, 0.32), (0.95 * s, -3.4, -6.6, 0)], 4, 5, B.pas("kel", 0.45, 0.9), spodek=False) for s in (-1, 1)]
    d["Head"][1].extend(H.do(H_zuby))
    d["Beak"] = (H.bod(0, -1.9, -0.8), H.do([H.celist(140, 0.50)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    # predni ploutve: vzpera od ramene do strany, na zemi siroka lopatka
    lem = lambda P, N, ao, q: B.kuze(0.50 + 0.2 * N[:, 2] - 0.3 * (1 - ao), znak=(q - 0.55) * 9)
    pl = B_.vejir(((-30, 6.4), (-4, 7.8), (22, 7.0)), 1.7, 1.1, 0.5, 180, lem, k=1.4)
    d["Paw_FR"] = ((4.6, 11.0, -3.0), [M.trubka([(1.8, 12.8, -2.2, 1.6), (4.4, 10.6, -3.0, 2.9), (7.0, 6.6, -4.2, 2.2), (8.5, 3.0, -4.8, 1.7), (8.8, 1.0, -5.0, 1.1)], 9, 9, lambda t, u, P, N: B.kuze(0.50 - 0.1 * t + 0.16 * N[:, 1]), vztah=(0, 0, 1), spodek=False),
                                       pl.presun((8.0, 1.05, -4.4), M.otoceni(0, -42) @ M.otoceni(-91))])
    zl = B_.vejir(((-22, 5.0), (8, 5.8), (34, 5.0)), 1.5, 1.0, 0.55, 140, lem, k=1.2)
    d["Paw_BR"] = ((3.6, 3.4, 8.6), [zl.presun((3.6, 1.6, 8.0), M.otoceni(0, -70) @ M.otoceni(-96))])
    oc = [(0, 5.4, 10.0, 4.0), (0, 4.0, 15.0, 2.7), (0, 6.0, 19.4, 1.9), (0, 10.4, 21.0, 1.4)]
    lop = B_.vejir(((-58, 7.4), (-34, 7.0), (0, 4.2), (34, 7.0), (58, 7.4)), 1.7, 1.35, 0.5, 230, lem, k=1.8)
    d["Tail"] = ((0, 5.0, 11.4), [M.ocas(B, oc, 9, 9), lop.presun((0, 9.8, 20.8), M.otoceni(-8))])
    return d


def adult():
    B = M.Barvy(PALETA, "adult")
    hrbet = lambda P, N: (N[:, 1] - 0.45) * 6
    H = M.Hlava(B, M.tvar_hlavy(0.6, **{**HLAVA, "lebka": ((0, 0.2, 0.4), (4.8, 4.2, 4.8)), "tvar": ((2.3, -1.2, -1.0), (2.8, 2.5, 3.4)),
                                        "cumak": ((0, -0.9, -4.0), (3.0, 2.1, 3.2)), "spicka": ((0, -0.8, -6.2), (2.4, 1.6, 1.7)), "hrbolky": ((1.7, -1.35, -6.4), (1.95, 1.65, 1.6)),
                                        "celist": ((0, -2.8, -4.8), (1.7, 0.9, 2.4)), "brada": ((0, -2.8, -2.4), (2.4, 1.2, 2.4)), "brisko": ((0, -1.9, -7.0), (4.4, 2.3, 3.4)),
                                        "oboci": 1.0, "oboci_kde": (2.4, 2.15, -3.4), "oboci_sklon": 20, "oko": (v(2.2, 0.75, -1.4), v(0.46, 0.05, -1)), "oko_mira": (1.3, 1.15), "oko_natoceni": 10,
                                        "oko_obraz": 1, "oko_dilku": 24, "lesky": ((0.30, 0.28, 0.24, 12),), "koutky": 0, "usmev_uhel": 30, "usmev_z": -5.0, "usmev_sila": 0.12}),
                (0, 29.0, -21.6), 1.62, 4, hrbet=lambda P, N: (P[:, 1] - 2.2) * 2)
    trup = [M.koule((0, 25.0, -5.0), (12.6, 13.0, 12.4)), M.koule((0, 22.4, 7.0), (10.2, 9.8, 12.0)), M.koule((0, 20.4, 16.0), (8.4, 8.0, 8.4))]
    krk = [(0, 27.0, -10.0, 9.4), (0, 28.6, -18.0, 7.6)]
    telo = M.zrcadlo(M.spoj(5, *trup, M.had(krk)))
    sv = M.ton(18, 34)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.05, znak=hrbet(P, N), brisko=-M.koule((0, 16.0, -14.0), (8.4, 11.0, 8.6))(P))
    d = {}
    tb = [M.sit(telo, (-14, 9, -27), (14, 40, 26), 900, kuze, True, stin=B_.okoli(telo, H.sdf))]
    for z, l, s, x in ((-7.0, 12.5, 5.6, 0), (0.5, 11.0, 5.0, 0), (7.6, 9.4, 4.4, 0), (14.4, 7.4, 3.6, 0), (-3.4, 7.0, 3.6, 3.6), (4.2, 6.2, 3.2, 3.4), (11.0, 5.2, 2.8, 3.0)):
        p = M.paprsek(telo, v(x * 0.4, 22, z), v(x * 0.07, 1, 0.1))[0]
        k = B_.krystal(B, p, (x * 0.13, 1, 0.55), l, s, natoceni=z, od=0.14)
        tb += M.oba(k) if x else [k]
    # svetla hriva kolem krku
    for u, l, z in ((0, 9, -15), (26, 9.4, -15), (52, 9.4, -15), (78, 9.4, -15), (13, 9.4, -11.5), (39, 9.8, -11.5), (65, 9.8, -11.5), (91, 9.4, -11.5)):
        a = math.radians(u)
        sm = v(math.sin(a), math.cos(a), 0)
        kde = M.paprsek(telo, v(0, 28.0, z), sm)[0] - sm * 1.0
        k = M.plamen(kde, sm * 0.72 + v(0, -0.15, 1.0), l, 6.0, B.pas("srst", 0.12, 1.0), prohnuti=0.16, tloustka=0.5, n=6, stran=6, vztah=(math.cos(a), -math.sin(a), 0), plnost=1.5)
        tb += [k] if u == 0 else M.oba(k)
    d["Body"] = ((0, 23.0, 2.0), tb)
    hl = [H.lebka(980)] + B_.cumacek(H, B, (1.35, 0.85, 0.8), (0, 0.45, -4.5), (0, 0.15, -1))
    hl += B_.vousky(H, B, ((-0.9, 0.25), (-1.5, 0.0), (-2.1, -0.25)), (3.4, 3.4, 3.0), 0.12)
    for s in (-1, 1):  # kly
        hl.append(M.trubka([(1.75 * s, -1.9, -6.2, 0.85), (2.0 * s, -4.4, -6.9, 0.80), (2.15 * s, -7.4, -6.8, 0.58), (1.8 * s, -10.4, -5.8, 0)], 8, 7, B.pas("kel", 0.1, 1.0), spodek=False))
        for x, y in ((2.4, -1.0), (2.7, -1.7), (1.9, -1.6)):
            hl.append(M.skvrna(H.f, (x * s * 0.8, y, -4.5), (0.35 * s, 0, -1), 0.17, 0.17, B.jedna("nozdra"), dilku=6, posun=0.05))
    d["Head"] = (H.bod(0, -1.6, 2.6), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.8), H.do([H.celist(130, 0.42)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    d["Paw_FR"] = ((9.4, 20.0, -8.0), noha(B, 9.6, -8.0, 19.0, 2.35, -18, ((-34, 3.1), (0, 3.6), (34, 3.2)), sv, 330, drapy="kel"))
    d["Paw_BR"] = ((8.0, 18.0, 14.4), noha(B, 8.0, 14.4, 17.0, 2.1, -20, ((-34, 2.8), (0, 3.2), (34, 2.9)), sv, 290, drapy="kel"))
    lem = lambda P, N, ao, q: B.kuze(0.55 + 0.2 * N[:, 2] - 0.3 * (1 - ao), znak=(q - 0.6) * 9)
    lop = B_.vejir(((-60, 9.0), (-34, 8.4), (0, 5.0), (34, 8.4), (60, 9.0)), 2.3, 1.7, 0.5, 220, lem, k=2.2)
    d["Tail"] = ((0, 20.6, 21.6), [M.ocas(B, [(0, 20.6, 19.0, 6.0), (0, 18.6, 27.0, 4.0), (0, 17.0, 33.0, 2.6)], 7, 9, hrbet=True), lop.presun((0, 17.2, 31.6), M.otoceni(74))])
    return d


def vladce():
    B = M.Barvy(PALETA, "max")
    hrbet = lambda P, N: (N[:, 1] - 0.5) * 5
    H = M.Hlava(B, M.tvar_hlavy(0.8, **{**HLAVA, "lebka": ((0, 0.2, 0.4), (4.7, 4.1, 4.9)), "tvar": ((2.3, -1.2, -1.0), (2.8, 2.6, 3.6)),
                                        "cumak": ((0, -0.8, -4.2), (2.9, 2.1, 3.4)), "spicka": ((0, -0.8, -6.6), (2.3, 1.6, 1.8)), "hrbolky": ((1.6, -1.25, -6.9), (1.8, 1.45, 1.6)),
                                        "celist": ((0, -2.7, -5.0), (1.8, 0.95, 2.6)), "brada": ((0, -2.8, -2.4), (2.5, 1.3, 2.6)), "brisko": ((0, -2.0, -7.4), (4.2, 2.1, 3.6)),
                                        "oboci": 1.25, "oboci_kde": (2.5, 2.0, -3.5), "oboci_sklon": 25, "oko": (v(2.2, 0.62, -1.4), v(0.52, 0.05, -1)), "oko_mira": (1.5, 1.05), "oko_natoceni": 16,
                                        "oko_obraz": 2, "oko_dilku": 26, "lesky": ((0.32, 0.20, 0.20, 12),), "koutky": 0, "usmev_uhel": 34, "usmev_z": -5.2, "usmev_sila": 0.14}),
                (0, 65.0, -25.0), 2.35, 2, hrbet=lambda P, N: (P[:, 1] - 2.4) * 2)
    trup = [M.koule((0, 36.0, -9.0), (16.0, 17.0, 15.0)), M.koule((0, 32.0, 7.0), (11.0, 11.0, 15.0)), M.koule((0, 32.0, 20.0), (12.0, 11.4, 11.0))]
    krk_b = [(0, 44.0, -14.0, 13.0), (0, 53.0, -18.0, 10.6), (0, 61.0, -20.0, 9.0)]
    krk = M.had(krk_b, 9)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(28, 56)
    brich = M.koule((0, 32.0, -24.0), (11.0, 18.0, 11.0))
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, znak=hrbet(P, N), brisko=-brich(P))
    zar = B.jedna("zar")
    kr = lambda *a, **k: B_.krystal(B, *a, jmeno="krystal_max", **k)
    d = {}
    tb = [M.sit(telo, (-19, 16, -34), (19, 60, 33), 820, kuze, True, stin=B_.okoli(cely))]
    gl = []
    def krystal(p, sm, l, s, dvakrat=True, nat=0.0):  # spicka sviti: zapusteny jasny hrot
        sm = M.norm(v(*sm))
        k = [kr(p, sm, l, s, natoceni=nat, po=0.9)]
        g = [kr(v(*p) + sm * l * 0.60, sm, l * 0.44, s * 0.80, natoceni=nat, spicka=0.45)]
        for q in g:
            q.uv = zar(q.V)
        if dvakrat:
            k, g = M.oba(k[0]), M.oba(g[0])
        gl.extend(g)
        return k
    # ramena: tri mohutne krystaly od tela
    tb += krystal((11.0, 45.0, -10.0), (1, 0.85, 0.15), 41, 11.0, nat=0.4)
    tb += krystal((13.0, 39.0, -7.0), (1, 0.28, 0.35), 31, 9.0, nat=1.0)
    tb += krystal((8.6, 48.0, -4.0), (0.62, 1, 0.55), 26, 7.6, nat=0.2)
    for z, l, s in ((-1, 19, 7.0), (7.5, 16.5, 6.4), (15.5, 14, 5.8), (23.0, 11, 5.0)):  # hreben
        y = float(M.paprsek(cely, v(0, 34, z), v(0, 1, 0))[0][1])
        tb += krystal((0, y - 1, z), (0, 1, 0.62), l, s, False, z)
    d["Body"] = ((0, 33.0, 3.0), tb)
    d["Glow"] = ((0, 33.0, 3.0), gl)
    # krk s bilou hrivou splyvajici na hrud
    nb = [M.sit(M.zrcadlo(krk), (-14, 30, -34), (14, 71, 0), 200, kuze, True, stin=B_.okoli(cely, H.sdf))]
    for y, z, r, uhly, l, s in ((58.5, -19.5, 0, (100, 135, 168), 15, 9.0), (50.0, -17.0, 0, (84, 116, 148, 180), 17, 10.5), (42.5, -14.0, 0, (112, 146, 180), 16, 10.5)):
        for u in uhly:
            a = math.radians(u)
            sm = v(math.sin(a), 0, math.cos(a))
            kde = M.paprsek(cely, v(0, y, z), sm)[0] - sm * 1.6
            k = M.plamen(kde, sm * 0.62 + v(0, -1.0, 0), l, s, B.pas("srst", 0.10, 1.0), prohnuti=-0.20, tloustka=0.6, n=6, stran=6, vztah=(math.cos(a), 0, -math.sin(a)), plnost=1.5)
            nb += [k] if u == 180 else M.oba(k)
    d["Nape"] = ((0, 46.0, -14.0), nb)
    hl = [H.lebka(940)] + B_.cumacek(H, B, (1.3, 0.8, 0.75), (0, 0.4, -4.5), (0, 0.15, -1))
    hl += B_.vousky(H, B, ((-0.9, 0.25), (-1.6, -0.05)), (3.8, 3.6), 0.11)
    for s in (-1, 1):
        hl.append(M.trubka([(1.7 * s, -1.9, -6.6, 0.85), (2.2 * s, -4.4, -7.6, 0.78), (2.6 * s, -7.4, -8.2, 0.56), (2.3 * s, -10.6, -8.2, 0)], 8, 7, B.pas("kel_max", 0.05, 1.0), spodek=False))
    # koruna: obruc a pet hrotu, prostredni nejvyssi
    hl.append(B_.stuha(H.f, [(-4.4, 1.6, 1.2), (-2.8, 3.4, -0.9), (0, 4.0, -1.7), (2.8, 3.4, -0.9), (4.4, 1.6, 1.2)], [(0, 0.5), (0.5, 0.8), (1, 0.5)], lambda t, q, P, N: B.prechod("krystal_max", 0.55 + 0.35 * N[:, 1]), vyska=0.8, n=11))
    hg = []
    for p, sm, l, s in (((0, 3.6, -1.6), (0, 1, 0.12), 9.4, 2.9), ((2.3, 3.2, -1.0), (0.32, 1, 0.12), 7.0, 2.4), ((3.9, 1.9, 0.6), (0.72, 1, 0.20), 5.6, 2.1)):
        sm = M.norm(v(*sm))
        k, g = kr(p, sm, l, s, po=0.92), kr(v(*p) + sm * l * 0.60, sm, l * 0.43, s * 0.80, spicka=0.45)
        g.uv = zar(g.V)
        hl += [k] if p[0] == 0 else M.oba(k)
        hg += [g] if p[0] == 0 else M.oba(g)
    d["Head"] = (H.bod(0, -1.8, 2.4), H.do(hl))
    d["Head_Glow"] = (H.bod(0, -1.8, 2.4), H.do(hg))
    d["Beak"] = (H.bod(0, -2.0, -0.8), H.do([H.celist(130, 0.42)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    d["Paw_FR"] = ((12.6, 31.0, -11.0), noha(B, 12.8, -11.0, 30.0, 3.6, -16, ((-42, 3.2), (-14, 3.8), (14, 3.8), (42, 3.2)), sv, 330, drapy="kel_max"))
    d["Paw_BR"] = ((10.6, 30.0, 20.0), noha(B, 10.8, 20.0, 29.0, 3.3, -18, ((-34, 2.9), (0, 3.4), (34, 3.0)), sv, 290, drapy="kel_max"))
    # zdvizeny ocas a siroka lopata
    oc = [(0, 33.0, 24.0, 9.0), (0, 30.0, 38.0, 7.0), (0, 36.0, 50.0, 5.4), (0, 49.0, 55.0, 4.4), (0, 62.0, 52.6, 4.6)]
    lem = lambda P, N, ao, q: B.kuze(0.60 + 0.25 * N[:, 2] - 0.4 * (1 - ao), znak=(0.42 - q) * 9)
    pap = ((-72, 27.0), (-48, 26.0), (-24, 20.0), (24, 20.0), (48, 26.0), (72, 27.0))
    lop, Rl, kl = B_.vejir((*pap, (0, 12.0)), 5.0, 3.6, 0.40, 430, lem, k=4.0), M.otoceni(-10), v(0, 57.5, 52.6)
    d["Tail"] = ((0, 33.0, 29.0), [M.ocas(B, oc, 13, 9, hrbet=True), lop.presun(kl, Rl)])
    sp = []
    for u, l in pap:  # svitive spicky lopaty
        a = math.radians(u)
        s = v(math.sin(a), math.cos(a), 0)
        sp.append(M.trubka([(*(s * (l - 0.5)), 3.3), (*(s * (l + 2.6)), 3.6), (*(s * (l + 10.0)), 0)], 5, 6, zar, vztah=(0, 0, 1), vyska=1.0, sirka=0.75, spodek=False).presun(kl, Rl))
    d["Tail_Glow"] = ((0, 33.0, 29.0), sp)
    return d


if __name__ == "__main__":
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B_.neon((0.10, 0.92, 0.95))
    PALETA = paleta()
    B_.spust("Frostnip", VEN, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA, PALETA)
