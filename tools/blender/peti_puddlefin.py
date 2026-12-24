"""Puddlefin (vodni): ctyri podoby, kazda s vlastni siluetou.

  blender --background --factory-startup -t 4 --python tools/blender/peti_puddlefin.py -- [bez-exportu] [faze=1,3] [snimky=vse|siluety|...]

1 Baby   = nebesky modra kulicka: sama hlava, ouska z ploutvicek, tulene ploutvicky, maly rybi ocasek
2 Junior = rozverne stene: zadek nahoru, ocas s obri rybi ploutvi zvednuty nad zady, tyrkysove skvrny
3 Adult  = stihla selma: dlouhe nohy a krk, ploutevni limec kolem krku, supiny, dlouhy ocas dozadu
4 Max    = morsky vladce: mohutna hrud, vysoka plachta na zadech, koralova koruna, svitici kresba, ocas nad hlavou
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
import pomoc_a as A
from mazlici import v
from peti_cindrake import malba_oka

MERA = {1: 0.0705, 2: 0.086, 3: 0.0808, 4: 0.0965}
KREM = [(0, 0xD9BE92), (0.35, 0xF2DFB8), (0.7, 0xFFF3D6), (1, 0xFFFBEE)]
MORSKE = [(0, 0x9CFFF0), (0.3, 0x3FDCE0), (0.62, 0x2A86DC), (1, 0x1A2A78)]


def paleta():
    return M.Paleta(
        os.path.join(A.slozka("puddlefin"), "Puddlefin_paleta.png"),
        kuze={
            "baby": (KREM, [(0, 0x4C97DE), (0.25, 0x68B2F2), (0.5, 0x84C8FC), (0.75, 0xA2DAFF), (1, 0xC6ECFF)],
                     [(0, 0x35C2CC), (0.4, 0x5CE2DE), (0.8, 0x8CF6EA), (1, 0xB8FFF4)], 0),
            "junior": (KREM, [(0, 0x1D5FBE), (0.25, 0x2C80DC), (0.5, 0x3E9CF2), (0.75, 0x5AB2FA), (1, 0x86CCFF)],
                       [(0, 0x1FB0BE), (0.4, 0x38D6D4), (0.8, 0x66F0E2), (1, 0x9CFFF0)], 0),
            "adult": (KREM, [(0, 0x1B3C94), (0.25, 0x2450B4), (0.5, 0x2F68D0), (0.75, 0x3F82E2), (1, 0x62A6F2)],
                      [(0, 0x142A70), (0.4, 0x1C3C92), (0.8, 0x2850AE), (1, 0x3A6AC8)], 0.10),
            "max": ([(0, 0x8E9CC0), (0.35, 0xC4CEE4), (0.7, 0xE8EEF8), (1, 0xFFFFFF)], [(0, 0x10154A), (0.25, 0x18206A), (0.5, 0x222E8A), (0.75, 0x2E40A6), (1, 0x4660C4)],
                    [(0, 0x0A0C30), (0.4, 0x121848), (0.8, 0x1C2662), (1, 0x2A387E)], 0.10),
        },
        prechody={
            "pl_baby": [(0, 0x5AAEF0), (0.35, 0x5CCBF0), (0.7, 0x70EADF), (1, 0xC4FFF2)],
            "pl_junior": [(0, 0x2470D0), (0.3, 0x2C96E4), (0.6, 0x2FC8DA), (0.85, 0x5CF0DE), (1, 0xC0FFF0)],
            "pl_adult": [(0, 0x1C3C94), (0.3, 0x2266BC), (0.6, 0x2AAACC), (0.85, 0x4FE0DC), (1, 0xA6FFF4)],
            "pl_max": [(0, 0x141A5A), (0.3, 0x1E3A98), (0.55, 0x2272C0), (0.8, 0x26C2D8), (1, 0x7CFFF0)],
            "supina": [(0, 0x2450B4), (0.4, 0x2F74D4), (0.8, 0x4CA8EC), (1, 0x86DCF6)],
            "koral": [(0, 0xA82A54), (0.3, 0xE0486A), (0.65, 0xFF7A7C), (0.88, 0xFFA892), (1, 0xFFDCC4)],
            "kost": [(0, 0xC9AE84), (0.5, 0xF4E4C0), (1, 0xFFFBF0)],
            "drap": [(0, 0xE4D4B4), (0.5, 0xFFF4DC), (1, 0xFFFDF4)],
        },
        plne={"tma": 0x4A1838, "bila": 0xFFFFFF, "nozdra": 0x1B1F3A, "tvar": 0xFF9AA8, "rasa": 0x1B1F3A, "zare": 0x5CFFF0, "perla": 0xFFF4F8},
        oci=[malba_oka((0.50, 0.56), MORSKE), malba_oka((0.30, 0.62), [(0, 0xFFF6A0), (0.35, 0xFFD84A), (0.7, 0xF0A020), (1, 0x7A3A10)], 0.62),
             malba_oka((0.16, 0.78), [(0, 0xE8FFFC), (0.4, 0x7CFFF0), (0.8, 0x22B8DC), (1, 0x123A80)], 0.68)],
    )


def cumacek(B, H, sirka=0.72, vyska=0.46, y=-0.35, z=-4.5):
    """Tmavy cenich."""
    return M.oko(H.f, (0, y, z), (0, 0.35, -1), sirka, vyska, 0.26, B_nos(B), kruhu=2, dilku=10, posun=0.05)[0]


def B_nos(B):
    return lambda a, b: B.plna("nozdra", len(a))


def vousy(B, H, radky, r=0.07):
    ven = []
    for (x, y, z), (dx, dy, dz) in radky:
        p = M.paprsek(H.f, v(x * 0.4, y, z), v(1, 0, -0.5))[0]
        ven += M.oba(M.trubka([(*(p - v(0.15, 0, 0)), r), (*(p + v(dx, dy, dz) * 0.5 + v(0, 0.18, 0)), r * 0.8), (*(p + v(dx, dy, dz)), r * 0.25)], 4, 3, A.pruh(B, "kost", 0.5, 1), spodek=False))
    return ven


def znak_na(B, H, body, uv=None, posun=0.07):
    """Znamka druhu na cele: kapky (uhel do strany, uhel nahoru, sirka, vyska, natoceni)."""
    uv = uv or (lambda a, b: B.kuze(0.62 + 0.25 * b, znak=np.full(len(a), 9.0)))
    ven = []
    for x, y, s, h, nat in body:
        for sgn in ((1,) if x == 0 else (1, -1)):
            ven.append(M.skvrna(H.f, (0, 0, 0), (x * sgn, y, -1), s, h, uv, nat * sgn, kruhu=2, dilku=10, posun=posun))
    return ven


def supiny(B, f, x, radky, a, b, roztec):
    """Supiny na boku v radach pres sebe jako tasky: radky = [(y, z prvni, pocet), ...] odspodu nahoru."""
    ven = []
    uv = lambda x, y: B.prechod("supina", 0.46 - 0.55 * y, 0.95)
    for i, (y, z, n) in enumerate(radky):
        for j in range(n):
            ven.append(M.skvrna(f, (x, y, z + j * roztec), (1, 0.05, 0), a, b, uv, kruhu=1, dilku=9, posun=0.10 + 0.05 * i + 0.02 * (j % 2)))
    return ven


# ------------------------------------------------------------------ podoby

def baby(p):
    B = M.Barvy(p, "baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0, tvar=((2.7, -1.5, -1.0), (3.2, 2.8, 3.2)), cumak=((0, -1.0, -3.0), (2.3, 1.5, 2.4)), spicka=((0, -1.1, -4.2), (1.7, 1.15, 1.4)),
                                celist=((0, -1.95, -3.8), (1.3, 0.75, 1.8)), brisko=((0, -1.9, -5.2), (2.9, 1.65, 2.6)),
                                oko=(v(2.15, 0.35, -1.0), v(0.30, 0.03, -1)), usmev_z=-3.0, koutky=0.75), (0, 10.8, -1.4), 1.22, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 4.8, 1.4), (4.6, 4.1, 5.0)), M.koule((0, 3.9, 3.0), (4.6, 3.4, 4.2)), M.koule((0, 7.4, 0.2), (3.2, 2.6, 3.0))))
    sv = M.ton(4.5, 12)
    brich = M.koule((0, 4.4, -3.4), (3.3, 3.7, 3.6))
    d = {}
    d["Body"] = ((0, 4.9, 1.2), [M.sit(telo, (-6, 0, -5), (6, 11, 9), 330, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-brich(P)), True, stin=A.okoli(telo, H.sdf))])
    hl = [H.lebka(680), cumacek(B, H)] + H.tvare() + vousy(B, H, [((3.4, -1.0, -2.6), (2.0, 0.25, 0.1)), ((3.4, -1.6, -2.6), (1.8, -0.35, 0.2))])
    hl += znak_na(B, H, [(0, 0.95, 0.42, 0.85, 0), (0.30, 0.90, 0.30, 0.52, -22)])
    # ouska: zaoblene ploutvicky do stran a nahoru
    for r in A.ploutev(B, "pl_baby", A.paprsky((3.5, 2.6, 0.6), (0.42, 1, 0.1), (1, -0.42, 0.25), (-26, 4, 34, 64), (4.0, 5.2, 5.0, 3.6), ohyb=(0.05, 0, 0.18)), r=0.26, tl=0.3, vykroj=-0.10, ns=3, nt=4):
        hl += M.oba(r)
    # hrebinek: tri male ploutvicky na temeni
    hl += [M.plamen((0, 4.2, -0.9), (0, 1, 0.05), 3.4, 2.4, A.pruh(B, "pl_baby", 0.1, 1), prohnuti=0.35, tloustka=0.6, n=7, stran=6, pata=0.6, plnost=1.6),
           M.plamen((0, 4.0, 1.4), (0, 0.9, 0.7), 2.8, 2.0, A.pruh(B, "pl_baby", 0.1, 0.95), prohnuti=0.3, tloustka=0.6, n=6, stran=6, pata=0.6, plnost=1.6)]
    d["Head"] = (H.bod(0, -2.6, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(110, 0.6)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    for j, z, zadni in (("F", -1.7, False), ("B", 4.4, True)):
        d["Paw_%sR" % j] = ((3.0, 3.0, z), M.noha(3.1, z, 3.2, 1.0, zadni, B, sv, 138))
    d["Wing_R"] = ((4.0, 5.6, 1.6), A.ploutev(B, "pl_baby", A.paprsky((3.4, 5.6, 1.6), (1, 0.25, 0.35), (0, -0.7, 1), (-34, -4, 26, 56), (4.6, 5.8, 5.2, 3.6), ohyb=(0, 0.10, 0.05)), r=0.30, tl=0.3, vykroj=-0.10, ns=3, nt=4))
    d["Tail"] = ((0, 4.4, 5.8), [M.ocas(B, [(0, 4.2, 5.0, 2.2), (0, 4.0, 7.4, 1.6), (0, 5.2, 9.2, 1.1), (0, 6.8, 10.0, 0.8)], 7, 8)]
                 + A.ploutev(B, "pl_baby", A.paprsky((0, 6.2, 9.8), (0, 1, 0.45), (1, 0, 0), (-74, -48, -20, 20, 48, 74), (4.6, 5.8, 4.6, 4.6, 5.8, 4.6), ohyb=(0, 0.05, 0.05), roztec=0.3), r=0.28, tl=0.3, vykroj=-0.05, ns=2, nt=4))
    return d


def junior(p):
    B = M.Barvy(p, "junior")
    H = M.Hlava(B, M.tvar_hlavy(0.1, lebka=((0, 0.3, 0.3), (4.9, 4.4, 4.6)), tvar=((2.7, -1.5, -1.0), (2.9, 2.5, 3.0)), cumak=((0, -1.1, -3.4), (2.5, 1.7, 2.6)), spicka=((0, -1.1, -5.0), (2.0, 1.3, 1.5)),
                                celist=((0, -2.1, -4.4), (1.7, 0.85, 2.0)), brada=((0, -2.2, -2.6), (1.8, 1.0, 1.7)), brisko=((0, -1.9, -6.2), (2.9, 1.6, 3.2)),
                                oko=(v(2.15, 0.55, -1.0), v(0.34, 0.05, -1)), oko_mira=(1.55, 1.95), usmev_uhel=40, usmev_z=-3.8, koutky=0.9, usmev_sila=0.12), (0, 18.0, -8.6), 1.28, 4)
    trup = [M.koule((0, 9.4, -3.6), (5.0, 5.0, 5.0)), M.koule((0, 11.0, 2.0), (4.4, 4.2, 6.0)), M.koule((0, 11.6, 6.6), (5.0, 4.8, 4.8)), M.koule((0, 13.0, -6.0), (3.6, 4.2, 3.6))]
    telo = M.zrcadlo(M.spoj(3.5, *trup))
    sv = M.ton(8, 24)
    brich = M.zrcadlo(M.spoj(2, M.koule((0, 9.0, -8.6), (3.4, 5.4, 4.6)), M.koule((0, 5.6, 0), (2.8, 2.6, 9))))
    d = {}
    znak = lambda a, b: B.kuze(np.full(len(a), 0.7), znak=np.full(len(a), 9.0))
    tb = [M.sit(telo, (-7, 2, -12), (7, 19, 13), 560, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, brisko=-brich(P)), True, stin=A.okoli(telo, H.sdf))]
    for x, y, z, sm, a, b in ((0, 11, 5.6, (0.8, 1, 0.1), 1.3, 1.1), (0, 11, 3.0, (1, 0.7, -0.2), 0.95, 0.8), (0, 11, 7.4, (1, 0.25, 0.6), 0.9, 0.8), (0, 11, 0.4, (0.55, 1, -0.1), 0.85, 0.7)):
        tb += M.oba(M.skvrna(telo, (x, y, z), sm, a, b, znak, kruhu=2, dilku=11, posun=0.06))
    for z, l in ((0.0, 4.2), (4.6, 4.6)):
        y = A.vrch(telo, 0, 11, z)[1]
        tb.append(M.plamen((0, y, z), (0, 1, 0.7), l, 3.2, A.pruh(B, "pl_junior", 0.1, 1), prohnuti=0.22, tloustka=0.4, n=7, stran=6, pata=0.6, plnost=1.6))
    d["Body"] = ((0, 10.4, 1.6), tb)
    hl = [H.lebka(720), cumacek(B, H, 0.85, 0.55, z=-5.2)] + H.tvare() + vousy(B, H, [((3.2, -1.2, -3.0), (2.6, 0.5, 0.2)), ((3.2, -1.8, -3.0), (2.4, -0.3, 0.3))])
    hl += znak_na(B, H, [(0, 0.95, 0.46, 1.05, 0), (0.34, 0.95, 0.32, 0.70, -24)])
    for r in A.ploutev(B, "pl_junior", A.paprsky((3.4, 2.2, 0.8), (0.75, 1, 0.15), (1, -0.75, 0.45), (-24, 4, 32, 62), (5.4, 8.0, 7.0, 4.6), ohyb=(0.10, -0.10, 0.22)), r=0.28, tl=0.3, vykroj=0.03, ns=3, nt=4):
        hl += M.oba(r)
    hl += [M.plamen((0, 4.0, -1.0), (0, 1, 0.3), 4.6, 2.8, A.pruh(B, "pl_junior", 0.1, 1), prohnuti=0.4, tloustka=0.5, n=8, stran=6, pata=0.6, plnost=1.6),
           M.plamen((0, 4.0, 1.4), (0, 0.8, 0.9), 3.8, 2.4, A.pruh(B, "pl_junior", 0.1, 0.95), prohnuti=0.3, tloustka=0.5, n=7, stran=6, pata=0.6, plnost=1.6)]
    d["Head"] = (H.bod(0, -2.4, 1.6), H.do(hl))
    d["Beak"] = (H.bod(0, -1.9, -0.8), H.do([H.celist(140, 0.6)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    d["Paw_FR"] = ((3.6, 8.0, -5.4), M.noha(3.8, -5.8, 7.4, 1.25, False, B, sv, 150))
    d["Paw_BR"] = ((3.8, 9.4, 7.0), M.noha(4.0, 7.4, 9.4, 1.35, True, B, sv, 165))
    d["Wing_R"] = ((4.0, 11.4, -3.4), A.ploutev(B, "pl_junior", A.paprsky((3.6, 11.4, -3.6), (1, 0.25, 0.7), (0, -0.7, 0.6), (-30, 0, 30, 58), (7.0, 9.0, 7.6, 5.0), ohyb=(0, 0.06, 0.12)), r=0.36, tl=0.36, vykroj=0.02, ns=3, nt=4))
    d["Tail"] = ((0, 12.6, 9.8), [M.ocas(B, [(0, 12.2, 8.6, 3.0), (0, 13.0, 13.0, 2.4), (0, 16.4, 16.6, 1.9), (0, 21.0, 17.6, 1.5)], 9, 9)]
                 + A.ploutev(B, "pl_junior", A.paprsky((0, 20.0, 17.4), (0, 1, 0.1), (1, 0, 0), (-88, -62, -34, 0, 34, 62, 88), (9.0, 14.0, 12.8, 8.0, 12.8, 14.0, 9.0), ohyb=(0, 0.03, 0.10), roztec=0.8), r=0.55, tl=0.5, vykroj=0.0, ns=3, nt=5))
    return d


def adult(p):
    B = M.Barvy(p, "adult")
    hrbet = lambda P, N: (N[:, 1] - 0.55) * 7
    H = M.Hlava(B, M.tvar_hlavy(0.5, lebka=((0, 0.2, 0.3), (4.1, 3.5, 4.1)), tvar=((2.3, -1.1, -0.8), (2.4, 2.1, 2.8)), cumak=((0, -0.9, -3.3), (2.1, 1.5, 2.5)), spicka=((0, -1.0, -4.9), (1.8, 1.2, 1.4)), prechod=1.4,
                                celist=((0, -2.05, -4.0), (1.5, 0.75, 2.3)), brada=((0, -2.0, -2.4), (1.8, 1.0, 2.0)), brisko=((0, -2.1, -5.6), (2.6, 1.5, 3.8)), hrbolky=None,
                                oboci=0.55, oboci_kde=(2.1, 1.85, -2.9), oboci_sklon=22,
                                oko=(v(1.95, 0.45, -1.0), v(0.46, 0.06, -1)), oko_mira=(1.42, 1.08), oko_natoceni=16, oko_obraz=1, oko_dilku=24, lesky=((0.30, 0.24, 0.19, 10),),
                                koutky=0.25, usmev_uhel=34, usmev_z=-4.0, usmev_sila=0.10), (0, 38.6, -24.0), 1.62, 2, hrbet=hrbet)
    trup = [M.koule((0, 23.0, -8.0), (5.0, 7.4, 7.0)), M.koule((0, 25.2, 3.0), (3.2, 3.6, 9.0)), M.koule((0, 24.4, 12.0), (4.3, 5.0, 6.0))]
    krk_b = [(0, 26.4, -10.4, 5.2), (0, 30.6, -15.4, 4.2), (0, 34.4, -19.0, 3.7), (0, 37.4, -21.6, 3.6)]
    krk = M.had(krk_b, 12)
    telo = M.zrcadlo(M.spoj(3.5, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(3.5, *trup, krk))
    sv = M.ton(24, 40)
    vpredu = M.zrcadlo(M.spoj(2, M.koule((0, 24, -15.6), (3.0, 9.0, 4.6)), M.koule((0, 30, -21.0), (3.0, 9, 4.6))))
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, brisko=-vpredu(P), znak=hrbet(P, N))
    vse = A.okoli(cely, H.sdf)
    d = {}
    tb = [M.sit(telo, (-8, 10, -19), (8, 38, 20), 760, kuze, True, stin=vse)]
    for k in supiny(B, cely, 0, [(22.6, -1.4, 4), (24.8, -2.6, 4), (27.0, -1.4, 4)], 1.55, 1.7, 2.5):
        tb += M.oba(k)
    # nizky hreben podel zad
    zz = np.linspace(-6, 15, 8)
    tb += A.ploutev(B, "pl_adult", [[A.vrch(cely, 0, 25, z, hloub=0.6), A.vrch(cely, 0, 25, z) + v(0, h * 0.55, h * 0.35), A.vrch(cely, 0, 25, z) + v(0, h, h * 0.95)] for z, h in zip(zz, (3.6, 5.4, 6.2, 6.0, 5.4, 4.6, 3.8, 2.6))], r=0.34, tl=0.45, vykroj=0.26, ns=2, nt=3)
    d["Body"] = ((0, 23.6, 0.6), tb)
    # ploutevni limec: cely vejir kolem krku
    lim = []
    for i, a in enumerate(np.linspace(-142, 142, 13)):
        s = v(np.sin(np.radians(a)), np.cos(np.radians(a)), 0)
        os = M.norm(v(0, 0.55, -0.84)); nah = M.norm(v(0, 0.84, 0.55))
        sm = s[0] * v(1, 0, 0) + s[1] * nah
        l = (15.0 if i % 2 == 0 else 12.6) * (1 - 0.0026 * abs(a))
        k = v(0, 33.6, -18.2) + sm * 2.8
        lim.append([k, k + sm * l * 0.55 - os * l * 0.12, k + sm * l - os * l * 0.42])
    d["Nape"] = ((0, 29.0, -12.2), [M.sit(M.zrcadlo(krk), (-7, 19, -28), (7, 43, -3), 280, kuze, True, stin=vse)]
                 + A.ploutev(B, "pl_adult", lim, r=0.46, tl=0.4, vykroj=0.18, ns=2, nt=4))
    hl = [H.lebka(980), cumacek(B, H, 0.72, 0.46, y=-0.45, z=-5.2)] + vousy(B, H, [((2.4, -1.1, -4.0), (3.6, 0.5, 1.0)), ((2.4, -1.6, -3.8), (3.2, -0.6, 1.0))])
    hl += znak_na(B, H, [(0, 1.05, 0.34, 1.25, 0), (0.36, 0.98, 0.26, 0.85, -26)], uv=lambda a, b: B.prechod("pl_adult", 0.86 + 0.12 * b, 0.95))
    for r in A.ploutev(B, "pl_adult", A.paprsky((2.7, 2.0, 1.2), (0.55, 1, 0.35), (0.8, -0.5, 0.7), (-22, 6, 34, 62), (6.0, 8.6, 7.2, 4.6), ohyb=(0.05, 0.02, 0.22)), r=0.24, tl=0.36, vykroj=0.22, ns=2, nt=4):
        hl += M.oba(r)
    cel = [[v(0, y, z), v(0, y + h * 0.55, z + h * 0.35), v(0, y + h, z + h * 1.0)] for y, z, h in ((2.6, -2.2, 2.6), (3.0, -0.8, 5.0), (2.9, 0.9, 5.4), (2.4, 2.4, 4.4), (1.4, 3.6, 3.0))]
    hl += A.ploutev(B, "pl_adult", cel, r=0.22, tl=0.32, vykroj=0.24, ns=2, nt=3)
    d["Head"] = (H.bod(0, -1.8, 2.0), H.do(hl))
    d["Beak"] = (H.bod(0, -1.5, -1.0), H.do([H.celist(170, 0.66)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    for j, x, z, h, s, zadni, cil in (("F", 4.0, -8.6, 21.0, 1.42, False, 240), ("B", 4.2, 11.6, 21.4, 1.55, True, 260)):
        n = M.noha(x, z, h, s, zadni, B, sv, cil)
        n += supiny(B, M.noha_sdf(x, z, h, s, zadni)[0], x, [(17.8, z - 0.9, 2), (19.9, z - 2.0, 3), (22.0, z - 0.9, 2)], 1.35, 1.5, 2.1)
        n += A.ploutev(B, "pl_adult", A.paprsky((x + 0.6, 11.0, z + (2.6 if zadni else 1.4)), (0.25, 0.7, 1), (0, -1, 0.3), (-20, 14, 48), (4.4, 5.4, 3.6)), r=0.2, tl=0.36, vykroj=0.2, ns=2, nt=3)
        d["Paw_%sR" % j] = ((x, h, z), n)
    d["Wing_R"] = ((4.0, 26.0, -5.4), A.ploutev(B, "pl_adult", A.paprsky((3.2, 26.0, -5.6), (1, 0.42, 0.9), (0.1, -0.8, 0.7), (-22, 4, 30, 54), (18.0, 20.0, 14.5, 9.0), ohyb=(0, -0.12, 0.20)), r=0.62, tl=0.7, vykroj=0.24, ns=2, nt=5))
    oc = [(0, 24.6, 13.6, 4.0), (0, 22.6, 22.0, 3.0), (0, 17.6, 31.0, 2.3), (0, 15.4, 40.0, 1.8), (0, 18.6, 47.0, 1.35), (0, 22.6, 50.0, 1.1)]
    d["Tail"] = ((0, 24.4, 15.8), [M.ocas(B, oc, 14, 8, hrbet=True)]
                 + A.ploutev(B, "pl_adult", A.paprsky((0, 21.6, 49.4), (0, 0.72, 0.70), (0, 0.70, -0.72), (-72, -46, -20, 20, 46, 72), (12.0, 15.0, 9.5, 9.5, 17.0, 13.0), ohyb=(0, 0.06, 0.10), roztec=0.6), r=0.42, tl=0.5, vykroj=0.12, ns=2, nt=5))
    return d


def vladce(p):
    B = M.Barvy(p, "max")
    hrbet = lambda P, N: (N[:, 1] - 0.5) * 6
    H = M.Hlava(B, M.tvar_hlavy(0.8, lebka=((0, 0.2, 0.4), (4.6, 4.0, 4.7)), tvar=((2.6, -1.3, -0.7), (3.0, 2.7, 3.4)), cumak=((0, -0.8, -3.8), (2.9, 2.1, 3.4)), spicka=((0, -0.9, -6.4), (2.4, 1.6, 1.8)),
                                celist=((0, -2.5, -4.7), (2.3, 1.15, 3.4)), brada=((0, -2.7, -2.4), (2.8, 1.5, 2.6)), brisko=((0, -2.9, -6.0), (3.6, 1.95, 5.4)), hrbolky=None,
                                oboci=1.15, oboci_kde=(2.55, 1.95, -3.3), oboci_sklon=23,
                                oko=(v(2.35, 0.45, -1.3), v(0.52, 0.05, -1)), oko_mira=(1.5, 1.08), oko_natoceni=14, oko_obraz=2, oko_dilku=26, lesky=((0.32, 0.22, 0.19, 12),),
                                koutky=0, usmev_uhel=40, usmev_z=-3.8, usmev_sila=0.15), (0, 60.0, -41.6), 2.85, 0, hrbet=hrbet)
    trup = [M.koule((0, 38.0, -12.0), (14.0, 16.0, 15.0)), M.koule((0, 36.0, 5.0), (10.0, 11.0, 16)), M.koule((0, 35.0, 18.0), (10.6, 11.4, 12.0)), M.koule((9.6, 42, -12.0), (7.6, 9.6, 9.4))]
    krk_b = [(0, 45.0, -17.0, 12.0), (0, 52.0, -26.0, 10.0), (0, 57.4, -34.0, 9.0)]
    krk = M.had(krk_b, 9)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(30, 50)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, znak=hrbet(P, N))
    vse = A.okoli(cely, H.sdf)
    zar = B.jedna("zare")
    d = {}
    tb = [M.sit(telo, (-20, 16, -36), (20, 64, 32), 640, kuze, True, stin=vse),
          M.platy(cely, [(0, 46.0, -19.0, 14, 0.80), (0, 39.0, -15.0, 24, 1.0), (0, 36.0, -9.0, 60, 1.0), (0, 35.0, 3.0, 90, 0.95), (0, 35.4, 15.0, 96, 0.75)], 44, 9, B.platy, sloupcu=6, vyska=0.8, zapust=0.8)]
    # vysoka plachta: nejvyssi za rameny, dozadu klesa
    zz = np.linspace(-11, 24, 9)
    vysky = (24, 40, 51, 55, 52, 45, 35, 24, 14)
    plachta = []
    for z, h in zip(zz, vysky):
        k = A.vrch(cely, 0, 38, z)
        plachta.append([k - v(0, 1.5, 0), k + v(0, h * 0.55, h * 0.14), k + v(0, h, h * 0.52)])
    tb += A.ploutev(B, "pl_max", plachta, r=1.2, tl=0.9, vykroj=0.15, ns=2, nt=5)
    d["Body"] = ((0, 37.0, 1.0), tb)
    # svitici kresba: vlnovka na boku a perlicky pod ni
    gl = []
    for body in ([(0, 47, -7), (0, 42.5, 1), (0, 42.5, 10), (0, 39, 18), (0, 40, 25)],):
        P = M.paprsek(cely, np.array([(0, y, z) for _, y, z in M.krivka(body, 9)]), v(1, 0.05, 0), 40)
        gl += M.oba(M.trubka(np.column_stack([P, np.interp(np.linspace(0, 1, 9), [0, 0.2, 0.7, 1], [0.3, 1.0, 0.9, 0])]), 14, 4, zar, spodek=False))
    for y, z, r in ((36.5, -2, 1.15), (35, 4, 1.35), (36.5, 10, 1.15), (34.5, 16, 0.95)):
        gl += M.oba(M.skvrna(cely, (0, y, z), (1, 0, 0), r, r, zar, kruhu=2, dilku=9, posun=0.25))
    d["Glow"] = ((0, 37.0, 1.0), gl)
    nb = [M.sit(M.zrcadlo(krk), (-16, 30, -48), (16, 76, 0), 200, kuze, True, stin=vse),
          M.platy(cely, [(0, 56.6, -33.4, 24, 0.9), (0, 50.0, -26.0, 28, 0.95), (0, 43.6, -18.4, 22, 0.86)], 46, 6, B.platy, sloupcu=6, vyska=0.8, zapust=0.8)]
    for s in (-1, 1):  # limec ze dvou velkych ploutvi po stranach
        rays = []
        for a, l in zip((34, 58, 82, 106, 130), (19, 25, 26, 22, 15)):
            sm = v(s * np.sin(np.radians(a)), 0, 0) + np.cos(np.radians(a)) * M.norm(v(0, 0.75, 0.66))
            k = v(0, 50.5, -23.5) + sm * 8.4
            rays.append([k, k + sm * l * 0.55 + v(0, 0, 0.10 * l), k + sm * l + v(0, 0, 0.45 * l)])
        nb += A.ploutev(B, "pl_max", rays if s > 0 else rays[::-1], r=1.0, tl=0.9, vykroj=0.2, ns=2, nt=4)
    d["Nape"] = ((0, 49.0, -18.6), nb)
    hl = [H.lebka(860), cumacek(B, H, 0.95, 0.58, y=-0.3, z=-6.6)] + vousy(B, H, [((3.2, -1.2, -4.4), (4.6, 1.0, 2.2)), ((3.2, -1.9, -4.2), (4.0, -1.0, 2.2))], r=0.12)
    # koralova koruna: rozvetvene parohy a perly mezi nimi
    K = lambda od, po: A.pruh(B, "koral", od, po)
    def vetev(b, n=6, s=6, od=0.1):
        return M.trubka(b, n, s, K(od, 1.0), spodek=False)
    for b, od in (([(1.7, 2.9, 0.2, 0.95), (2.5, 5.4, 0.6, 0.78), (2.7, 8.0, 0.2, 0.60), (3.4, 10.6, 0.2, 0.42)], 0.05), ([(2.4, 5.2, 0.6, 0.62), (4.0, 6.8, 0.4, 0.50), (4.6, 8.8, 0.2, 0.36)], 0.3), ([(2.7, 7.6, 0.3, 0.48), (1.7, 9.2, 0.0, 0.40), (1.6, 10.6, -0.2, 0.30)], 0.4),
                  ([(3.6, 1.7, 1.0, 0.80), (5.6, 3.0, 1.6, 0.62), (6.6, 5.2, 1.8, 0.42)], 0.05), ([(5.4, 2.9, 1.6, 0.50), (7.2, 3.0, 2.0, 0.34)], 0.35)):
        hl += M.oba(vetev(b, od=od))
    hl += [vetev([(0, 3.6, -0.8, 0.85), (0, 5.8, -0.6, 0.66), (0, 8.2, -0.8, 0.42)])]
    for x, y, z, r in ((0, 3.4, -2.6, 0.80), (1.35, 3.3, -2.1, 0.55)):
        for s in ((1,) if x == 0 else (1, -1)):
            hl.append(M.sit(M.koule((x * s, y, z), r), (x * s - 1, y - 1, z - 1), (x * s + 1, y + 1, z + 1), 60, lambda P, N, ao: B.prechod("kost", 0.62 + 0.38 * N[:, 1], 1.0), krok=0.16))
    for r in A.ploutev(B, "pl_max", A.paprsky((3.8, 0.6, 1.8), (1, 0.55, 0.55), (0.1, -0.7, 0.8), (-26, 2, 30, 58), (5.6, 8.0, 7.2, 4.8), ohyb=(0, 0.05, 0.24)), r=0.3, tl=0.36, vykroj=0.22, ns=2, nt=4):
        hl += M.oba(r)
    d["Head"] = (H.bod(0, -2.0, 2.2), H.do(hl))
    d["Head_Glow"] = (H.bod(0, -2.0, 2.2), H.do(znak_na(B, H, [(0, 0.86, 0.42, 1.25, 0), (0.40, 0.84, 0.30, 0.85, -26)], uv=lambda a, b: B.plna("zare", len(a)), posun=0.12)))
    tesaky = [M.trubka([(1.7 * s, -1.75, -6.2, 0.36), (1.8 * s, -2.7, -6.5, 0.26), (1.75 * s, -3.6, -6.4, 0)], 4, 5, B.pas("drap", 0.4, 1), spodek=False) for s in (-1, 1)]
    d["Head"][1].extend(H.do(tesaky))
    d["Beak"] = (H.bod(0, -1.8, -1.0), H.do([H.celist(180, 0.70)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    for j, x, z, h, s, zadni, cil in (("F", 11.4, -13.0, 28.0, 3.8, False, 250), ("B", 10.0, 18.0, 28.4, 3.7, True, 250)):
        f, xt, zt = M.noha_sdf(x, z, h, s, zadni)
        n = M.noha(x, z, h, s, zadni, B, sv, cil)
        n += A.ploutev(B, "pl_max", A.paprsky((xt + 1.6, 15.0, zt + (5.4 if zadni else 3.2)), (0.55, 0.75, 1), (0, -1, 0.3), (-24, 8, 40, 66), (10.0, 13.0, 10.0, 6.5)), r=0.55, tl=0.8, vykroj=0.22, ns=2, nt=3)
        kloub = (x * 0.96, 29.0, z)
        d["Paw_%sR" % j] = (kloub, n)
        d["Paw_%sR_Glow" % j] = (kloub, [M.skvrna(f, (xt, y, zt + dz), (1, 0, -0.25), r, r * 1.15, zar, kruhu=2, dilku=9, posun=0.25) for y, dz, r in ((26, 0, 1.5), (21, 0.4, 1.2), (16.6, 1.0, 0.95))])
    # prsni ploutve jako kridla rejnoka
    kr = A.paprsky((8.0, 41.0, -8.0), (1, 0.20, 0.35), (0.05, -0.55, 1), (-24, -2, 20, 42, 64), (46, 47, 38, 29, 20), ohyb=(0, -0.10, 0.16))
    d["Wing_R"] = ((10.0, 41.0, -7.0), A.ploutev(B, "pl_max", kr, r=1.9, tl=1.3, vykroj=0.17, ns=3, nt=6))
    oc = [(0, 36.0, 20.0, 10.4), (0, 30.6, 34.0, 8.4), (0, 27.0, 48.0, 6.8), (0, 31.0, 61.0, 5.4), (0, 42.0, 69.0, 4.3), (0, 55.0, 70.0, 3.4)]
    fl = A.paprsky((0, 52.0, 70.0), (0, 1, 0.02), (1, 0, 0), (-80, -58, -36, -12, 12, 36, 58, 80), (24, 34, 36, 24, 24, 36, 34, 24), ohyb=(0, 0.04, 0.12), roztec=2.0)
    d["Tail"] = ((0, 36.0, 26.0), [M.ocas(B, oc, 13, 9, hrbet=True)] + A.ploutev(B, "pl_max", fl, r=1.3, tl=1.0, vykroj=0.10, ns=3, nt=5)
                 + [M.plamen((0, y, z), sm, l, l * 0.6, A.pruh(B, "pl_max", 0.2, 1), prohnuti=0.2, tloustka=0.35, n=6, stran=6, pata=0.6, plnost=1.5) for y, z, sm, l in ((38.6, 33, (0, 1, 0.8), 10), (33.2, 44, (0, 1, 0.6), 9), (33.0, 53, (0, 1, 0.1), 7.5))])
    d["Tail_Glow"] = ((0, 36.0, 26.0), [k for (y, z, rr, r) in ((28.6, 41, 7.5, 1.3), (27.4, 50.5, 6.5, 1.2), (31.6, 61.6, 5.3, 1.1), (41.6, 68.8, 4.3, 1.0)) for k in M.oba(M.skvrna(M.koule((0, y, z), rr), (0, y, z), (1, 0.12, -0.1), r, r, zar, kruhu=2, dilku=9, posun=0.3))])
    return d


if __name__ == "__main__":
    A.spust("Puddlefin", paleta, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA, (0.10, 0.90, 0.85))
