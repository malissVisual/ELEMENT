"""Magmaw (lavovy krab): ctyri podoby, kazda s vlastni siluetou.

  blender --background --factory-startup -t 4 --python tools/blender/peti_magmaw.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

1 Baby   = kulaty koralovy krabik, sama hlava, pahylky, na zadech sopecka s plaminkem
2 Junior = rozpustily boxer: vzprimene telo, obri klepeta zdvizena nad hlavou, sopka preteka
3 Adult  = pancirnik na vysokych pavoucich nohach: siroky cedicovy stit s trny, mala hlava, uzka klepeta dolu
4 Max    = sopecny titan: hora na zadech, klepeta daleko od tela, pod cedicem zhne jadro

Dily: Wing_R/L = cela paze s klepetem (jako dnes "Wing"), Paw_FR/MR/BR a L = tri pary noh, Beak = spodni celist.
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

VEN = B_.slozka("magmaw")
MERA = {1: 0.072, 2: 0.086, 3: 0.102, 4: 0.0975}
ZLATA = [(0, 0xFFE25A), (0.3, 0xFFB02B), (0.6, 0xE8501F), (1, 0x5A1018)]
LAVA = [(0, 0xE8420E), (0.35, 0xFF7414), (0.7, 0xFFAA22), (1, 0xFFDC50)]
KREM = [(0, 0xD98A50), (0.35, 0xF6C084), (0.7, 0xFFE2B0), (1, 0xFFF4DA)]


def paleta():
    return M.Paleta(
        os.path.join(VEN, "Magmaw_paleta.png"),
        kuze={
            "baby": ([(0, 0xF0A878), (0.35, 0xFFD2A6), (0.7, 0xFFE9CC), (1, 0xFFF6E6)], [(0, 0xD44A38), (0.25, 0xEE6A4C), (0.5, 0xFF8C66), (0.75, 0xFFA880), (1, 0xFFC6A2)],
                     [(0, 0xE88A3A), (0.4, 0xFFB850), (0.8, 0xFFD47A), (1, 0xFFE8A8)], 0),
            "junior": (KREM, [(0, 0xB82C08), (0.25, 0xDE400C), (0.5, 0xFA5A14), (0.75, 0xFF7624), (1, 0xFF9848)],
                       [(0, 0xE8960E), (0.4, 0xFFC020), (0.8, 0xFFDA44), (1, 0xFFEC80)], 0),
            "adult": (KREM, [(0, 0x6E0C18), (0.25, 0x98141C), (0.5, 0xC22222), (0.75, 0xDA3628), (1, 0xEE5438)],
                      [(0, 0x221826), (0.4, 0x3A2A3C), (0.8, 0x584258), (1, 0x7A607A)], 0.04),
            "max": ([(0, 0xA0522C), (0.35, 0xCC7C48), (0.7, 0xECA86C), (1, 0xFFCC94)], [(0, 0x3A0A12), (0.25, 0x5C1016), (0.5, 0x84181A), (0.75, 0xA42820), (1, 0xC43E2A)],
                    [(0, 0x120C18), (0.4, 0x261C2C), (0.8, 0x403046), (1, 0x5E4A66)], 0.06),
            "sopka": (LAVA, [(0, 0x5A3440), (0.25, 0x74444E), (0.5, 0x90585E), (0.75, 0xA87070), (1, 0xC48C86)], [(0, 0x4A2A38), (0.5, 0x6A3E4A), (1, 0x8A5A62)], 0.05),
            "cedic": (LAVA, [(0, 0x16101C), (0.25, 0x281E30), (0.5, 0x3E3046), (0.75, 0x57465E), (1, 0x786480)], [(0, 0x3A2832), (0.5, 0x6A4A50), (1, 0x9A7470)], 0.10),
        },
        prechody={
            "ohen": [(0, 0x9E1B1E), (0.22, 0xDE3A1A), (0.45, 0xFF6A18), (0.68, 0xFFA024), (0.86, 0xFFD23C), (1, 0xFFF3A0)],
            "kost": [(0, 0xB8622F), (0.25, 0xE89A50), (0.6, 0xFFD890), (1, 0xFFF4D0)],
            "obsidian": [(0, 0x120C18), (0.35, 0x241A2C), (0.6, 0x3E2F46), (0.85, 0x64526C), (1, 0x9A88A2)],
            "lava_roh": [(0, 0x181018), (0.45, 0x32222C), (0.66, 0x7E1E18), (0.84, 0xF0641E), (1, 0xFFD050)],
            "drap": [(0, 0xE8C48C), (0.5, 0xFFF0CF), (1, 0xFFFBEE)],
        },
        plne={"tma": 0x4A1020, "bila": 0xFFFFFF, "nozdra": 0x6A1A18, "tvar": 0xFF5A5E, "rasa": 0x4E141C, "zlata": 0xFFC428, "lava": 0xFF6A14},
        oci=[B_.malba_oka((0.50, 0.56), ZLATA), B_.malba_oka((0.34, 0.66), ZLATA, 0.70), B_.malba_oka((0.20, 0.74), [(0, 0xFFF6A0), (0.4, 0xFFD02C), (0.8, 0xFF7A1C), (1, 0xC81C14)], 0.78)],
    )


PALETA = None

HLAVA = dict(  # krabi hlava: siroka, placata, bez cumaku
    lebka=((0, 0.1, 0.3), (6.0, 4.7, 4.6)), tvar=((3.0, -1.5, -0.9), (3.2, 2.6, 3.2)),
    cumak=((0, -1.4, -2.2), (3.4, 1.9, 2.4)), spicka=((0, -1.6, -3.2), (2.6, 1.3, 1.5)), hrbolky=None,
    celist=((0, -2.55, -2.9), (2.0, 0.85, 1.9)), brada=((0, -2.8, -1.6), (2.2, 1.0, 1.8)), brisko=((0, -2.9, -4.6), (4.0, 1.9, 2.6)),
    oko=(v(2.55, 0.35, -1.0), v(0.28, 0.02, -1)), usmev_uhel=44, usmev_z=-2.3)


def klepeto(B, kde, rot, mera, cil, tvar="kulate", spicky=9.4, spicka_glow=False):
    """Klepeto od zapesti ve smeru sve osy y; +x je vnejsi (velky) prst. Spicky maji barvu znaku."""
    if tvar == "kulate":
        f = M.spoj(1.2, M.koule((0, 3.2, 0), (3.5, 3.3, 2.7)), M.had([(1.4, 5.0, 0, 2.1), (2.6, 7.4, 0, 1.75), (2.0, 9.6, 0, 1.0), (0.9, 10.8, 0, 0.35)], 8))
        g = M.had([(-1.7, 4.8, 0, 1.6), (-2.6, 6.8, 0, 1.25), (-2.0, 8.6, 0, 0.7), (-1.2, 9.4, 0, 0.25)], 8)
        meze = (-5, -1, -4), (6, 12, 4)
    elif tvar == "velke":
        f = M.spoj(1.0, M.koule((0.3, 3.6, 0), (4.3, 3.9, 3.0)), M.had([(2.0, 5.6, 0, 2.5), (3.9, 8.6, 0, 2.2), (3.4, 11.6, 0, 1.35), (1.4, 14.0, 0, 0.3)], 9))
        g = M.had([(-2.0, 5.4, 0, 1.9), (-3.4, 7.8, 0, 1.6), (-2.9, 10.4, 0, 1.0), (-1.2, 12.2, 0, 0.25)], 8)
        meze = (-6, -1, -4), (7, 15, 4)
    else:  # uzke nuzky
        f = M.spoj(1.0, M.koule((0, 3.8, 0), (2.7, 4.0, 2.1)), M.had([(0.9, 6.4, 0, 1.6), (2.0, 10.0, 0, 1.25), (1.7, 13.4, 0, 0.8), (0.3, 16.4, 0, 0.15)], 9))
        g = M.had([(-1.1, 6.2, 0, 1.3), (-1.9, 9.4, 0, 1.0), (-1.6, 12.6, 0, 0.6), (-0.4, 15.0, 0, 0.15)], 8)
        meze = (-4, -1, -3), (5, 18, 3)
    s = M.spoj(0.7, f, g)
    def barva(P, N, ao):
        return B.kuze(0.50 + 0.17 * N[:, 1] + 0.10 * N[:, 0] - 0.10 * N[:, 2] - 0.35 * (1 - ao), znak=(P[:, 1] - spicky) * 2.0)
    return M.sit(s, *meze, cil, barva).presun(kde, rot, mera)


def noha(B, kycel, koleno, kotnik, pata, w, natoc=0.0, n=9, stran=7, spicka=0.80, koule=1.2):
    """Krabi noha do oblouku: tlusta v koleni, do spicky. Body [x, y], z a natoc = kam cela noha miri."""
    R = M.otoceni(0, natoc)
    k0 = np.array(kycel, float)
    b = lambda p: k0 + R @ v(p[0] - kycel[0], p[1] - kycel[1], 0)
    st = lambda a, c, m: [a[i] * (1 - m) + c[i] * m for i in (0, 1)]
    def oblouk(t):  # zaoblene koleno: mezi lomenou carou a parabolou
        rovne = st(kycel, koleno, 2 * t) if t < 0.5 else st(koleno, kotnik, 2 * t - 1)
        c = [2 * koleno[i] - (kycel[i] + kotnik[i]) / 2 for i in (0, 1)]
        return st(rovne, [(1 - t) ** 2 * kycel[i] + 2 * t * (1 - t) * c[i] + t * t * kotnik[i] for i in (0, 1)], 0.55)
    body = [(*b(oblouk(t)), w * m) for t, m in ((0, 0.95), (0.2, 0.95), (0.38, 1.08), (0.5, koule), (0.62, 1.10), (0.8, 0.92), (1, 0.78))]
    body += [(*b(st(kotnik, pata, 0.6)), w * 0.46), (*b(pata), 0)]
    return M.trubka(body, n, stran, lambda t, u, P, N: B.kuze(0.50 - 0.22 * t + 0.20 * N[:, 1], znak=(t - spicka) * 14), vztah=(0, 0, 1), spodek=False)


def potoky(f, R, z, uhly, barva, vyska=0.3, n=9):
    """Lava pres okraj krateru dolu po svahu. uhly = [(uhel od cela, y nahore, y dole, pulka sirky), ...]"""
    ven = []
    for u, y1, y0, w in uhly:
        a = math.radians(u)
        body = []
        for i, t in enumerate(np.linspace(0, 1, 5)):
            y = y1 + (y0 - y1) * t
            b = a + 0.10 * math.sin(i * 2.1 + u) * (t > 0)
            body.append((math.sin(b) * R(y), y, z - math.cos(b) * R(y)))
        ven.append(B_.stuha(f, body, [(0, w * 1.05), (0.35, w * 0.72), (0.78, w * 0.85), (0.93, w * 0.75), (1, 0.02)], barva, vyska=vyska, n=n))
    return ven


# ------------------------------------------------------------------ podoby

def baby():
    B, S = M.Barvy(PALETA, "baby"), M.Barvy(PALETA, "sopka")
    H = M.Hlava(B, M.tvar_hlavy(0.0, **{**HLAVA, "oko_mira": (1.75, 2.15), "koutky": 0.75}), (0, 7.6, -2.4), 1.22, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 5.0, 3.6), (7.2, 4.4, 7.0)), M.koule((0, 6.6, 2.0), (6.0, 4.6, 5.0))))
    sv = M.ton(5, 12)
    d = {}
    h, R = B_.hora((0, 4.6), [(3.0, 5.2), (6.5, 6.6), (9.0, 5.8), (12.2, 3.7), (15.6, 2.8)], (2.1, 1.7))
    lava = lambda t, q, P, N: S.kuze(0.55 + 0.30 * N[:, 1] + 0.10 * t, brisko=np.full(len(t), 9.0))
    tb = [M.sit(telo, (-8, 0, -4), (8, 13, 12), 330, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04), True, stin=B_.okoli(telo, H.sdf, h)),
          M.sit(h, (-8, 5.6, -3.5), (8, 17, 13), 400, lambda P, N, ao: S.kuze(0.46 + 0.22 * N[:, 1] + 0.02 * (P[:, 1] - 10) - 0.3 * (1 - ao), brisko=1.9 - np.hypot(np.hypot(P[:, 0], P[:, 2] - 4.6) , 0) - 9 * (P[:, 1] < 13)), True, stin=B_.okoli(h, telo))]
    tb += potoky(h, R, 4.6, [(-28, 15.7, 11.6, 0.85), (40, 15.7, 12.9, 0.7), (150, 15.7, 11.4, 0.9), (-110, 15.7, 12.6, 0.75)], lava, n=7)
    tb.append(B_.elipsoid((0, 14.7, 4.6), (2.3, 0.7, 2.3), lambda P, N: S.kuze(0.9 + 0 * P[:, 0], brisko=np.full(len(P), 9.0)), kruhu=4, dilku=10))
    tb.append(M.plamen((0, 14.8, 4.6), (0.04, 1, 0.1), 6.2, 3.6, B.ohen(0.42, 1.0), prohnuti=0.30, tloustka=0.95, n=8, stran=8))
    tb.append(M.plamen((0.5, 14.8, 4.9), (0.75, 1, 0.3), 3.3, 2.3, B.ohen(0.36, 0.92), prohnuti=-0.25, tloustka=0.9, n=6, stran=6, vztah=(0, 0, 1)))
    d["Body"] = ((0, 5.0, 2.6), tb)
    d["Head"] = (H.bod(0, -2.6, 1.6), H.do([H.lebka(830)] + H.tvare()
                 + [M.skvrna(H.f, (0, 0.5, 0.5), (0.34 * s, 1, -0.62), 0.62, 0.48, lambda a, b: B.kuze(np.full(len(a), 0.66), znak=np.full(len(a), 9.0)), dilku=10, posun=0.06) for s in (-1, 1)]))
    d["Beak"] = (H.bod(0, -2.3, -0.4), H.do([H.celist(110, 0.40)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    for j, z, natoc in (("F", -0.6, 22), ("M", 3.4, 0), ("B", 7.0, -26)):
        k = (4.6, 4.2, z)
        d["Paw_%sR" % j] = (k, [noha(B, k, (7.4, 4.6), (8.8, 2.0), (9.3, 0.0), 1.45, natoc, n=8, stran=7, spicka=0.72)])
    d["Wing_R"] = ((5.6, 4.8, -2.6), [M.trubka([(5.2, 5.0, -2.2, 1.5), (7.6, 4.0, -4.0, 1.4), (9.0, 4.0, -5.8, 1.5)], 5, 7, lambda t, u, P, N: B.kuze(0.48 + 0.15 * N[:, 1]), vztah=(0, 1, 0), spodek=False),
                                      klepeto(B, (8.9, 3.6, -5.6), M.otoceni(-14, 12, -20), 0.66, 230, spicky=8.0)])
    return d


def junior():
    B, S = M.Barvy(PALETA, "junior"), M.Barvy(PALETA, "sopka")
    H = M.Hlava(B, M.tvar_hlavy(0.1, **{**HLAVA, "lebka": ((0, 0.3, 0.3), (5.4, 4.8, 4.5)), "tvar": ((2.8, -1.7, -1.0), (3.2, 2.6, 3.0)), "oko_mira": (1.55, 2.0), "oko_natoceni": -5,
                                        "cumak": ((0, -1.4, -2.4), (3.6, 2.0, 2.4)), "koutky": 1.0, "usmev_uhel": 52, "usmev_sila": 0.14, "nozdry": None}),
                (0, 16.0, -4.6), 1.22, 2)
    telo = M.zrcadlo(M.spoj(3, M.koule((0, 9.8, 1.6), (6.4, 5.6, 6.6)), M.koule((0, 12.6, -1.4), (5.0, 4.6, 4.6))))
    sv = M.ton(7, 22)
    nahnuti = M.otoceni(17)
    c = v(0, 14.0, 4.6)
    h0, R = B_.hora((0, 0), [(-3.5, 6.2), (-0.5, 6.6), (4.0, 4.9), (10.5, 3.3)], (2.6, 2.6), vlny=0.05, pocet=5)
    h = M.presun(h0, c, nahnuti)
    lava = lambda t, q, P, N: S.kuze(0.55 + 0.30 * N[:, 1] + 0.12 * t, brisko=np.full(len(t), 9.0))
    d = {}
    brich = M.koule((0, 9.0, -5.4), (4.2, 4.6, 4.0))
    tb = [M.sit(telo, (-8, 3, -8), (8, 19, 10), 420, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.05, brisko=-brich(P)), True, stin=B_.okoli(telo, H.sdf, h)),
          M.sit(h0, (-8, -2.6, -8), (8, 12, 8), 460, lambda P, N, ao: S.kuze(0.42 + 0.24 * N[:, 1] + 0.02 * P[:, 1] - 0.35 * (1 - ao)), True, stin=h0).presun(c, nahnuti)]
    tb += [k.presun(c, nahnuti) for k in potoky(h0, R, 0, [(-35, 10.6, 3.0, 1.2), (30, 10.6, 5.4, 0.95), (90, 10.6, 1.4, 1.1), (150, 10.6, 3.6, 1.2), (-100, 10.6, 4.6, 1.0), (-155, 10.6, 1.6, 1.0)], lava, vyska=0.45, n=8)]
    plam = [B_.elipsoid((0, 9.6, 0), (2.8, 1.0, 2.8), lambda P, N: S.kuze(0.95 + 0 * P[:, 0], brisko=np.full(len(P), 9.0)), kruhu=4, dilku=10),
            M.plamen((0, 9.6, 0), (0.0, 1, 0.0), 7.6, 4.4, B.ohen(0.36, 1.0), prohnuti=0.35, tloustka=0.9, n=9, stran=8),
            M.plamen((0.9, 9.6, 0.2), (0.75, 1, 0.1), 5.0, 2.8, B.ohen(0.34, 0.95), prohnuti=-0.3, tloustka=0.85, n=7, stran=6, vztah=(0, 0, 1)),
            M.plamen((-0.9, 9.6, 0.2), (-0.7, 1, 0.2), 4.2, 2.6, B.ohen(0.34, 0.92), prohnuti=0.3, tloustka=0.85, n=7, stran=6, vztah=(0, 0, 1))]
    tb += [k.presun(c, nahnuti) for k in plam]
    d["Body"] = ((0, 9.8, 1.6), tb)
    zluta = lambda a, b: B.kuze(np.full(len(a), 0.70), znak=np.full(len(a), 9.0))
    hl = [H.lebka(720)] + H.tvare()
    hl += [M.skvrna(H.f, (0, 0.5, 0.5), sm, a, a * 0.8, zluta, dilku=10, posun=0.07) for sm, a in (((0, 1, -0.55), 0.75), ((0.52, 1, -0.45), 0.5), ((-0.52, 1, -0.45), 0.5))]
    hl += H.roh([(3.2, 3.0, 0.6, 1.0), (3.9, 4.4, 0.7, 0.9), (4.4, 5.4, 0.5, 0.62), (4.6, 5.9, 0.4, 0.3)], 0, n=6, stran=7)
    d["Head"] = (H.bod(0, -2.8, 1.4), H.do(hl))
    zoubek = M.trubka([(1.25, -2.2, -3.9, 0.40), (1.28, -1.55, -4.75, 0.30), (1.26, -0.9, -4.95, 0)], 4, 5, B.pas("drap", 0.5, 1), spodek=False)
    d["Beak"] = (H.bod(0, -2.3, -0.4), H.do([H.celist(130, 0.42), zoubek]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    for j, z, natoc in (("F", -1.6, 26), ("M", 2.4, 0), ("B", 5.8, -30)):
        k = (4.2, 8.6, z)
        d["Paw_%sR" % j] = (k, [noha(B, k, (9.0, 10.6), (11.0, 4.6), (12.2, 0.0), 1.35, natoc, n=10, stran=7)])
    # paze boxera: loket ven, klepeto nahoru nad hlavu
    d["Wing_R"] = ((4.8, 12.0, -1.6), [M.trubka([(4.0, 12.2, -1.4, 1.7), (9.0, 10.6, -3.6, 1.45), (13.2, 12.4, -5.6, 1.6), (13.8, 17.0, -6.6, 1.6)], 9, 7, lambda t, u, P, N: B.kuze(0.46 + 0.16 * N[:, 1]), vztah=(0, 0, 1), spodek=False),
                                       klepeto(B, (13.8, 16.0, -6.5), M.otoceni(-8, -14, -10), 1.22, 330, "velke", 11.2)])
    return d


def adult():
    B, S = M.Barvy(PALETA, "adult", rohy="lava_roh"), M.Barvy(PALETA, "cedic")
    H = M.Hlava(B, M.tvar_hlavy(0.6, **{**HLAVA, "lebka": ((0, 0.0, 0.3), (5.2, 3.7, 4.6)), "tvar": ((2.8, -1.2, -0.8), (2.9, 2.3, 3.2)),
                                        "cumak": ((0, -1.3, -2.8), (3.2, 1.7, 2.6)), "spicka": ((0, -1.5, -4.2), (2.4, 1.2, 1.6)),
                                        "celist": ((0, -2.4, -3.4), (2.1, 0.8, 2.2)), "brada": ((0, -2.5, -1.6), (2.4, 1.0, 2.0)), "brisko": ((0, -2.8, -4.8), (3.6, 1.6, 3.0)),
                                        "oboci": 1.0, "oboci_kde": (2.7, 1.75, -3.4), "oboci_sklon": 22, "oko": (v(2.4, 0.30, -1.2), v(0.42, 0.05, -1)), "oko_mira": (1.45, 1.15), "oko_natoceni": 13,
                                        "oko_obraz": 1, "oko_dilku": 24, "lesky": ((0.30, 0.26, 0.24, 12),), "koutky": 0, "usmev_uhel": 44, "usmev_sila": 0.13}),
                (0, 21.0, -13.6), 1.34, 4)
    telo = M.zrcadlo(M.spoj(4, M.koule((0, 23.0, 3.6), (13.0, 5.0, 13.0)), M.koule((0, 21.5, -5.0), (7.4, 4.6, 7.0))))
    stit = M.zrcadlo(M.spoj(2, M.koule((0, 25.4, 4.0), (14.8, 5.0, 14.2)), M.koule((0, 28.6, 4.6), (10.5, 4.4, 10.4))))
    h, R = B_.hora((0, 4.8), [(26.0, 13.0), (30.0, 10.4), (35.0, 7.2), (41.0, 5.6)], (4.7, 2.4), vlny=0.05, pocet=7)
    sv = M.ton(20, 30)
    kamen = lambda s: B.prechod("obsidian", s, 0.95)
    d = {}
    krunyr = lambda P, N, ao: S.kuze(0.42 + 0.26 * N[:, 1] - 0.45 * (1 - ao))
    tb = [M.sit(telo, (-15, 15, -14), (15, 30, 18), 380, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02), True, stin=B_.okoli(telo, stit)),
          M.sit(M.uber(0.8, stit, lambda P: P[:, 1] - 23.4), (-17, 22, -13), (17, 35, 21), 520, krunyr, True, stin=stit),
          M.sit(h, (-15, 26, -10), (15, 43, 20), 520, krunyr, True, stin=h)]
    # dva vence cedicovych desek
    obrys = [(-0.62, 0.95), (0.62, 0.95), (1.0, 0.1), (0.7, -0.9), (-0.7, -0.9), (-1.0, 0.1)]
    for u in (18, 54, 90, 126, 162):
        a = math.radians(u)
        tb += M.oba(M.stit(stit, (0, 26.0, 4.2), (math.sin(a), 0.10, -math.cos(a)), [(x * 4.3, y * 2.9) for x, y in obrys], 1.0, kamen))
    for z, l, u in ((0, 7.5, 62), (0, 8.6, 96), (0, 8.0, 130)):  # trny z okraje
        a = math.radians(u)
        kde = M.paprsek(stit, v(0, 25.6, 4.0), v(math.sin(a), 0.05, -math.cos(a)))[0]
        tb += M.oba(M.trubka([(*(kde - v(math.sin(a), 0, -math.cos(a))), 1.5), (*(kde + v(math.sin(a), 0.25, -math.cos(a)) * l * 0.45), 1.05), (*(kde + v(math.sin(a) * 0.9, 0.62, -math.cos(a) * 0.9) * l), 0)], 5, 6, B.roh, spodek=False))
    d["Body"] = ((0, 23.0, 3.4), tb)
    zar = B.jedna("lava")
    gl = [B_.elipsoid((0, 39.4, 4.8), (5.0, 0.9, 5.0), lambda P, N: B.plna("zlata", len(P)), kruhu=4, dilku=12)]
    gl += potoky(h, R, 4.8, [(-24, 40.8, 29.2, 1.0), (38, 40.8, 31.6, 0.9), (100, 40.8, 29.0, 1.0), (-88, 40.8, 30.8, 0.9), (165, 40.8, 29.6, 1.0)], zar, vyska=0.35, n=8)
    d["Glow"] = ((0, 36.0, 4.8), gl)
    d["Nape"] = ((0, 21.6, -5.6), [M.sit(M.had([(0, 22.0, -4.0, 4.8), (0, 21.4, -10.0, 4.2)]), (-6, 15, -16), (6, 28, 2), 120, lambda P, N, ao: B.kuze(sv(P, N, ao)), True)])
    hl = [H.lebka(760)]
    hl.append(M.stit(H.f, (0, 0.4, 0.2), (0, 1, -0.35), [(-2.6, 2.3), (0, 3.0), (2.6, 2.3), (2.3, -0.4), (0, -2.2), (-2.3, -0.4)], 0.7, kamen, nahoru=(0, 0.3, 1)))
    hl += H.roh([(3.2, 2.2, 1.2, 1.0), (4.6, 3.6, 1.4, 0.85), (5.6, 5.4, 0.9, 0.55), (5.6, 7.6, -0.2, 0)], 0, n=7, stran=6)
    hl += M.oba(M.trubka([(2.5, -2.6, -2.8, 0.75), (2.7, -3.4, -4.4, 0.6), (1.7, -3.9, -5.8, 0)], 6, 6, B.pas("kost", 0.1, 0.9), spodek=False))  # kusadla
    d["Head"] = (H.bod(0, -1.6, 2.4), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.4), H.do([H.celist(130, 0.48)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    for j, z, natoc in (("F", -2.6, 30), ("M", 4.4, 0), ("B", 10.6, -32)):
        k = (9.6, 22.6, z)
        n = [noha(B, k, (18.4, 32.0), (22.4, 14.0), (24.0, 0.0), 2.05, natoc, n=12, stran=8, spicka=0.74, koule=1.25)]
        f = M.had([(k[0], k[1], z, 1.9), (13.6, 29.2, z, 1.95), (18.2, 32.0, z, 2.4), (21.4, 25.0, z, 2.05), (22.4, 14.0, z, 1.6)], 14)
        Rn = M.otoceni(0, natoc)
        for (x, y), sm, a in (((18.0, 31.4), (0.7, 1, 0), (1.75, 2.6)), ((21.6, 23.0), (1, 0.18, 0), (1.45, 3.0))):
            q = M.stit(f, (x, y, z), sm, [(p * a[0], r * a[1]) for p, r in obrys], 0.8, kamen, nahoru=(-0.3, 1, 0))
            n.append(M.Kus((q.V - v(*k)) @ Rn.T + v(*k), q.F, q.uv, q.N @ Rn.T))
        d["Paw_%sR" % j] = (k, n)
    # dlouhe paze pred telem, nuzky miri dopredu a dolu
    ram = [(8.0, 22.0, -5.0, 2.4), (15.0, 24.4, -11.0, 2.2), (19.4, 22.0, -17.0, 2.5), (17.6, 16.6, -21.0, 2.0)]
    f = M.had(ram, 9)
    d["Wing_R"] = ((8.4, 22.0, -5.4), [M.trubka(ram, 10, 8, lambda t, u, P, N: B.kuze(0.46 + 0.16 * N[:, 1]), vztah=(0, 1, 0), spodek=False),
                                       M.stit(f, (18.8, 22.4, -16.0), (0.7, 0.9, -0.2), [(x * 2.6, y * 2.9) for x, y in obrys], 0.9, kamen),
                                       klepeto(B, (18.0, 17.6, -20.4), M.otoceni(-118, 10, 0), 1.22, 340, "uzke", 10.5)])
    return d


def titan():
    B, S = M.Barvy(PALETA, "max", rohy="lava_roh"), M.Barvy(PALETA, "cedic")
    H = M.Hlava(B, M.tvar_hlavy(1.0, **{**HLAVA, "lebka": ((0, 0.0, 0.4), (5.4, 3.9, 4.6)), "tvar": ((3.0, -1.6, -0.9), (3.3, 2.8, 3.4)),
                                        "cumak": ((0, -1.5, -2.8), (3.9, 2.1, 2.8)), "spicka": ((0, -1.6, -4.4), (3.2, 1.5, 1.7)), "prechod": 1.8,
                                        "celist": ((0, -3.0, -3.6), (3.0, 1.2, 2.8)), "brada": ((0, -3.3, -1.6), (3.3, 1.5, 2.2)), "brisko": ((0, -3.6, -4.8), (4.2, 2.1, 3.6)),
                                        "oboci": 1.3, "oboci_kde": (2.8, 1.85, -3.5), "oboci_sklon": 24, "oko": (v(2.5, 0.35, -1.4), v(0.42, 0.05, -1)), "oko_mira": (1.5, 1.05), "oko_natoceni": 15,
                                        "oko_obraz": 2, "oko_dilku": 26, "lesky": ((0.32, 0.20, 0.20, 12),), "koutky": 0, "usmev_uhel": 50, "usmev_z": -2.6, "usmev_sila": 0.17}),
                (0, 32.0, -25.0), 2.35, 0)
    telo = M.zrcadlo(M.spoj(6, M.koule((0, 29.0, 6.0), (20.0, 11.0, 21.0)), M.koule((0, 29.0, -10.0), (13.0, 10.0, 11.0))))
    jadro = M.zrcadlo(M.koule((0, 32.5, 7.5), (22.5, 10.5, 22.0)))
    h, R = B_.hora((0, 8.5), [(34.0, 21.0), (39.5, 18.6), (47.0, 15.8), (56.0, 12.8), (67.0, 9.8), (77.0, 8.6)], (6.9, 4.6), vlny=0.075, pocet=6, faze=0.5)
    sv = M.ton(24, 50)
    kamen = lambda s: B.prechod("obsidian", s, 0.95)
    zar, zlata = B.jedna("lava"), B.jedna("zlata")
    d = {}
    tb = [M.sit(telo, (-23, 14, -24), (23, 44, 30), 460, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02, znak=(N[:, 1] - 0.2) * 6), True, stin=B_.okoli(telo)),
          M.sit(h, (-28, 34, -20), (28, 80, 36), 920, lambda P, N, ao: S.kuze(0.30 + 0.24 * N[:, 1] + 0.005 * (P[:, 1] - 36) - 0.50 * (1 - ao), znak=(P[:, 1] - 70) * 0.6), False, stin=h)]
    obrys = [(-0.62, 0.95), (0.62, 0.95), (1.0, 0.1), (0.7, -0.9), (-0.7, -0.9), (-1.0, 0.1)]
    for i, u in enumerate((14, 44, 74, 104, 134, 165)):  # desky pod horou, mezi nimi zhne jadro
        a = math.radians(u)
        tb += M.oba(M.stit(jadro, (0, 32.5, 7.5), (math.sin(a), 0.02 + 0.10 * (i % 2), -math.cos(a)), [(x * 5.2, y * 4.6) for x, y in obrys], 2.6, kamen))
    for u, l, sir, zv in ((58, 15, 6.4, 0.75), (92, 19, 7.4, 0.65), (126, 21, 7.8, 0.7), (158, 17, 6.8, 0.85)):  # cedicove hroty do stran a dozadu
        a = math.radians(u)
        sm = v(math.sin(a), zv, -math.cos(a))
        kde = M.paprsek(jadro, v(0, 37.5, 7.5), v(math.sin(a), 0.2, -math.cos(a)))[0]
        tb += M.oba(B_.krystal(B, kde - sm * 2.0, sm, l, sir, "lava_roh", od=0.0, po=0.86, natoceni=u))
    d["Body"] = ((0, 29.0, 4.0), tb)
    gl = [M.sit(jadro, (-24, 21, -16), (24, 44, 31), 260, lambda P, N, ao: zar(P), True),
          B_.elipsoid((0, 74.5, 8.5), (7.6, 1.6, 7.6), lambda P, N: B.plna("zlata", len(P)), kruhu=4, dilku=12)]
    gl += potoky(h, R, 8.5, [(-20, 77, 42, 2.1), (30, 77, 54, 1.7), (72, 77, 41, 2.1), (-78, 77, 48, 1.9), (125, 77, 45, 2.0), (-130, 77, 40, 2.1), (178, 77, 52, 1.9)], zlata, vyska=0.7, n=9)
    d["Glow"] = ((0, 40.0, 7.5), gl)
    # vybuch: sloup ohne, oblouky lavy a odletujici kapky
    pl = [M.plamen((0, 74, 8.5), (0.03, 1, 0.05), 23, 13.0, B.ohen(0.24, 1.0), prohnuti=0.20, tloustka=0.95, n=9, stran=9, pata=0.7, plnost=1.6)]
    for u, l, s, zv in ((-62, 17, 6.6, 1.25), (38, 15, 6.0, 1.3), (110, 18, 6.6, 1.1), (-140, 15, 6.0, 1.3), (175, 14, 5.6, 1.2)):
        a = math.radians(u)
        sm = v(math.sin(a), zv, -math.cos(a))
        pl.append(M.plamen(v(math.sin(a) * 3.6, 74.5, 8.5 - math.cos(a) * 3.6), sm, l, s, B.ohen(0.16, 0.95), prohnuti=-0.30, tloustka=0.9, n=7, stran=6, vztah=(math.cos(a), 0, math.sin(a))))
    d["Flame"] = ((0, 74.0, 8.5), pl)
    kapky = [B_.elipsoid(p, (r, r * 1.35, r), lambda P, N: B.plna("zlata", len(P)), rot=M.otoceni(20, i * 50, 25), kruhu=4, dilku=6)
             for i, (p, r) in enumerate((((-15.5, 85, 2.5), 1.5), ((14.5, 88, 5.5), 1.3), ((11.5, 81, 19), 1.4), ((-9.5, 92, 13), 1.1), ((20.0, 79, 9), 1.0), ((-20.5, 77, 12), 1.1)))]
    d["Flame_Glow"] = ((0, 74.0, 8.5), kapky)
    d["Nape"] = ((0, 30.0, -12.0), [M.sit(M.had([(0, 31.0, -9.0, 10.0), (0, 31.0, -18.0, 8.8)]), (-11, 20, -28), (11, 43, 2), 150, lambda P, N, ao: B.kuze(sv(P, N, ao), znak=(N[:, 1] - 0.2) * 6), True)])
    hl = [H.lebka(790)]
    hl.append(M.stit(H.f, (0, 0.4, 0.2), (0, 1, -0.55), [(-2.9, 2.4), (0, 3.2), (2.9, 2.4), (2.4, -0.4), (0, -2.6), (-2.4, -0.4)], 0.85, kamen, nahoru=(0, 0.3, 1)))
    hl += H.roh([(3.0, 2.4, 0.8, 1.25), (4.2, 4.0, 1.4, 1.10), (5.2, 6.2, 1.3, 0.75), (5.0, 9.0, 0.0, 0)], 3, n=9, stran=7)
    hl += H.roh([(4.4, 0.9, 1.0, 1.05), (6.4, 1.6, 1.6, 0.9), (8.0, 3.0, 1.4, 0.55), (8.6, 5.0, 0.4, 0)], 2, n=7, stran=7)
    hl += M.oba(M.trubka([(3.3, -3.0, -2.8, 1.0), (3.9, -4.0, -4.8, 0.85), (2.6, -4.6, -6.8, 0)], 7, 6, B.roh, spodek=False))  # kusadla
    d["Head"] = (H.bod(0, -1.8, 2.4), H.do(hl))
    zuby = [M.trubka([(x * s, -2.5, -5.1, 0.5), (x * s, -1.6, -5.9, 0.36), (x * s, -0.6, -6.1, 0)], 4, 5, B.pas("drap", 0.4, 1), spodek=False) for s in (-1, 1) for x in (1.9,)]
    d["Beak"] = (H.bod(0, -2.4, -0.4), H.do([H.celist(150, 0.50)] + zuby))
    d["Smile"] = (None, [H.do(H.usmev())])
    B_.oci_do(d, H)
    for j, z, natoc in (("F", -4.0, 28), ("M", 7.0, 0), ("B", 17.0, -34)):
        k = (15.0, 27.0, z)
        n = [noha(B, k, (29.0, 39.0), (36.4, 15.0), (39.0, 0.0), 5.0, natoc, n=11, stran=8, spicka=0.70, koule=1.22)]
        f = M.had([(15.0, 27.0, z, 4.75), (22.4, 34.4, z, 5.0), (29.0, 39.0, z, 6.0), (34.0, 28.5, z, 5.1), (36.4, 15.0, z, 3.9)], 14)
        Rn = M.otoceni(0, natoc)
        tocit = lambda q: M.Kus((q.V - v(*k)) @ Rn.T + v(*k), q.F, q.uv, q.N @ Rn.T)
        for (x, y), sm, a in (((28.6, 37.6), (0.6, 1, 0), (4.2, 5.4)), ((34.0, 25.5), (1, 0.25, 0), (3.6, 5.2))):
            n.append(tocit(M.stit(f, (x, y, z), sm, [(p * a[0], r * a[1]) for p, r in obrys], 1.7, kamen, nahoru=(-0.3, 1, 0))))
        d["Paw_%sR" % j] = (k, n)
        a = v(33.9, 26.5, z)
        d["Paw_%sR_Glow" % j] = (k, [tocit(M.trhlina(f, [a + v(-1.5, 6.5, s * 0.6), a + v(-0.6, 2.5, s * 2.0), a + v(0.4, -1.5, s * 0.6), a + v(1.6, -7.0, s * 1.6)], (0.25, 0.1, s), 0.75, zlata, n=6)) for s in ((-1, 1) if j == "F" else (-1 if j == "M" else 1,))])
    ram = [(14.0, 31.0, -9.0, 5.8), (27.0, 31.0, -17.0, 5.4), (34.8, 26.5, -23.0, 6.4), (38.0, 32.0, -27.0, 5.0), (38.0, 38.0, -29.0, 5.0)]
    f = M.had(ram, 12)
    Rk, zap, mk = M.otoceni(-10, -10, -6), v(38.0, 35.5, -28.6), 2.6
    w = [M.trubka(ram, 13, 8, lambda t, u, P, N: B.kuze(0.44 + 0.18 * N[:, 1]), vztah=(0, 0, 1), spodek=False),
         M.stit(f, (35.6, 27.4, -23.4), (0.7, -0.35, -0.7), [(x * 5.4, y * 5.6) for x, y in obrys], 2.2, kamen),
         M.stit(f, (27.0, 31.0, -17.0), (0.1, 1, -0.5), [(x * 5.0, y * 4.6) for x, y in obrys], 1.9, kamen),
         klepeto(B, zap, Rk, mk, 430, "velke", 9.6)]
    # pancir na klepeti a trny na vnejsi hrane
    pal = M.koule((0.3, 3.6, 0), (4.3, 3.9, 3.0))
    prst = M.had([(2.0, 5.6, 0, 2.5), (3.9, 8.6, 0, 2.2), (3.4, 11.6, 0, 1.35), (1.4, 14.0, 0, 0.3)], 9)
    kl = [M.stit(pal, (0.4, 3.4, 0), (0.15, 0.1, -1), [(x * 2.5, y * 2.3) for x, y in obrys], 0.75, kamen), M.stit(pal, (0.3, 3.4, 0), (0.9, -0.1, 0.2), [(x * 2.0, y * 2.1) for x, y in obrys], 0.75, kamen)]
    for (x, y), l in (((3.6, 5.8), 2.8), ((5.2, 8.6), 2.6), ((4.4, 11.2), 2.0)):
        kl.append(M.trubka([(x, y, 0, 0.85), (x + l * 0.6, y + l * 0.2, 0, 0.55), (x + l, y + l * 0.75, 0, 0)], 4, 6, B.roh, spodek=False))
    w += [q.presun(zap, Rk, mk) for q in kl]
    d["Wing_R"] = ((14.6, 31.0, -9.6), w)
    pukl = [M.trhlina(M.spoj(1.0, pal, prst), t, (0, 0, s), 0.26, zlata, n=7) for s in (-1, 1) for t in ([(2.4, 5.4, 0), (3.6, 7.0, 0), (3.0, 8.4, 0), (4.0, 10.4, 0)], [(-1.4, 2.2, 0), (-2.4, 3.8, 0), (-1.6, 4.8, 0), (-2.2, 6.0, 0)])]
    d["Wing_R_Glow"] = ((14.6, 31.0, -9.6), [q.presun(zap, Rk, mk) for q in pukl])
    return d


if __name__ == "__main__":
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B_.neon((1, 0.40, 0.03))
    PALETA = paleta()
    B_.spust("Magmaw", VEN, {1: baby, 2: junior, 3: adult, 4: titan}, MERA, PALETA)
