"""Zephyrl (vzdusny): ctyri podoby, kazda s vlastni siluetou.

  blender --background --factory-startup -t 4 --python tools/blender/peti_zephyrl.py -- [bez-exportu] [faze=1,3] [snimky=vse|siluety|...]

1 Baby   = kulate kuratko: hlava a telo jedna koule, chmyri na hlave, pahylky kridel, kratke nozky
2 Junior = mlady ptak: hruska na vyssich nohach, velka chocholka, prvni pera na zvednutych kridlech a vejir ocasu
3 Adult  = dravec: dlouhy krk, dlouhe nohy, mala hlava s hakem, dlouha srpovita kridla dozadu, rozeklany ocas
4 Max    = nebesky orel: obri kridla do V, bily limec, zlata koruna, ocas z dlouhych ozdobnych per se sviticimi oky
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
import pomoc_a as A
from mazlici import v
from peti_cindrake import malba_oka

MERA = {1: 0.0680, 2: 0.0800, 3: 0.0780, 4: 0.0965}
SNIH = [(0, 0xA9C6E4), (0.35, 0xD6E8F8), (0.7, 0xF4FAFF), (1, 0xFFFFFF)]


def paleta():
    return M.Paleta(
        os.path.join(A.slozka("zephyrl"), "Zephyrl_paleta.png"),
        kuze={
            "baby": (SNIH, [(0, 0x55B8E6), (0.25, 0x74D0F6), (0.5, 0x92E2FE), (0.75, 0xB0EEFF), (1, 0xD6F8FF)], [(0, 0x3FA0DC), (1, 0x7CCBF8)], 0.1),
            "junior": (SNIH, [(0, 0x1F80CC), (0.25, 0x2E9AE2), (0.5, 0x46B4F4), (0.75, 0x62C6FC), (1, 0x90DCFF)], [(0, 0x1C5CB0), (0.5, 0x2F7FD6), (1, 0x5CA6EE)], 0.1),
            "adult": (SNIH, [(0, 0x163C86), (0.25, 0x1F52A8), (0.5, 0x2A6CC6), (0.75, 0x3A86DC), (1, 0x64AAF0)], [(0, 0x142C68), (0.5, 0x1E4590), (1, 0x3566B8)], 0.1),
            "max": (SNIH, [(0, 0x0E1C4C), (0.25, 0x162A66), (0.5, 0x203C86), (0.75, 0x2C52A6), (1, 0x4878CC)], [(0, 0x0A1238), (0.5, 0x142256), (1, 0x263C80)], 0.1),
        },
        prechody={
            "pero_baby": [(0, 0x8ADCFC), (0.4, 0x62C4F4), (0.75, 0x46A6EA), (1, 0x3A8CDC)],
            "pero_junior": [(0, 0x2A86DA), (0.35, 0x3FA8F0), (0.7, 0x7ADFFA), (1, 0xE4FBFF)],
            "pero_adult": [(0, 0x5CB4F2), (0.3, 0x2F7FCD), (0.65, 0x234E9E), (1, 0x162A62)],
            "pero_max": [(0, 0x141E50), (0.35, 0x20408C), (0.65, 0x2F7FCD), (0.85, 0x45C8F1), (1, 0x9CFFF6)],
            "zobak": [(0, 0xC8660C), (0.3, 0xF09A12), (0.6, 0xFFBE22), (0.85, 0xFFD85A), (1, 0xFFF0A8)],
            "bila": [(0, 0x9CBEE2), (0.35, 0xD0E6F8), (0.7, 0xF4FAFF), (1, 0xFFFFFF)],
            "chochol": [(0, 0x2F8FE0), (0.4, 0x54C4F8), (0.75, 0xB4F2FE), (1, 0xFFFFFF)],
            "drap": [(0, 0x5A3A20), (0.5, 0x3A2A2A), (1, 0x221A22)],
        },
        plne={"tma": 0x7A2030, "bila": 0xFFFFFF, "nozdra": 0x8A4A0C, "tvar": 0xFF9CAC, "rasa": 0x1E2748, "zare": 0x5CFFF4, "zlata": 0xFFC83A},
        oci=[malba_oka((0.50, 0.56), [(0, 0xBFF6FF), (0.3, 0x5CB8FF), (0.62, 0x5560E0), (1, 0x2A1C70)]), malba_oka((0.40, 0.56), [(0, 0xFFF08A), (0.35, 0xFFC62C), (0.7, 0xF08A14), (1, 0x7A2E08)], 0.66),
             malba_oka((0.34, 0.56), [(0, 0xFFFFFF), (0.4, 0x8CFFF6), (0.8, 0x22A8F0), (1, 0x14307C)], 0.70)],
    )


def ptaci_hlava(m, **zmeny):
    """Hlava bez cumaku: ten nahradi zobak."""
    return M.tvar_hlavy(m, **{**dict(cumak=((0, -0.6, -2.0), (2.2, 1.7, 2.4)), spicka=((0, -0.7, -2.8), (1.5, 1.2, 1.6)), hrbolky=None, celist=((0, 0, 0), (1, 1, 1)), brada=((0, 0, 0), (1, 1, 1))), **zmeny})


def pirka(B, f, body, smer, a, b, uv):
    """Drobna peri na hrudi: oblouky pres sebe odspodu nahoru."""
    return [M.skvrna(f, (x, y, z), smer(x), a, b, uv, kruhu=1, dilku=9, posun=0.08 + 0.05 * r) for x, y, z, r in body]


# ------------------------------------------------------------------ podoby

def baby(p):
    B = M.Barvy(p, "baby")
    H = M.Hlava(B, ptaci_hlava(0.0, lebka=((0, 0.2, 0.1), (5.4, 4.7, 5.0)), tvar=((2.5, -1.5, -0.8), (3.2, 2.9, 3.3)), oko=(v(2.2, 0.15, -1.0), v(0.30, 0.02, -1)), oko_mira=(1.70, 2.10)), (0, 12.4, -0.8), 1.28, 0)
    H.brisko = M.zrcadlo(M.spoj(1.0, M.koule((2.4, -1.4, -4.6), (2.7, 2.2, 3.2)), M.koule((0, -2.4, -4.4), (2.4, 1.9, 2.6))))
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 6.6, 0.6), (5.6, 4.7, 5.6)), M.koule((0, 9.0, 0.2), (4.8, 3.6, 4.8)), M.koule((0, 6.4, 4.6), (2.4, 2.0, 2.6))))
    sv = M.ton(6, 12)
    brich = M.koule((0, 5.6, -4.6), (4.2, 4.0, 3.6))
    d = {}
    d["Body"] = ((0, 6.4, 0.6), [M.sit(telo, (-7, 1, -6), (7, 13, 9), 340, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, brisko=-brich(P)), True, stin=A.okoli(telo, H.sdf))])
    zob, dolni, usmev = A.zobak(B, H, [(0, -0.75, -3.6, 1.15), (0, -0.85, -5.2, 0.85), (0, -1.25, -6.3, 0.30)], [(0, -1.65, -3.6, 0.85), (0, -1.70, -4.9, 0.58), (0, -1.62, -5.6, 0.25)], cara_=(-1.42, 0.42, 34, -2.6, 0.10))
    hl = [H.lebka(640)] + zob + H.tvare()
    # chmyri: tri kudrnky
    ch = lambda od, po: A.pruh(B, "chochol", od, po)
    hl += [M.plamen((0, 4.3, -0.4), (0.10, 1, -0.05), 3.6, 2.3, ch(0.25, 1), prohnuti=0.42, tloustka=0.8, n=8, stran=7, pata=0.55, plnost=1.8),
           M.plamen((0.6, 4.3, 0.2), (0.85, 0.9, 0.2), 2.7, 1.8, ch(0.25, 0.95), prohnuti=-0.35, tloustka=0.8, n=7, stran=6, vztah=(0, 0, 1), pata=0.55, plnost=1.6),
           M.plamen((-0.6, 4.3, 0.2), (-0.85, 0.8, 0.3), 2.5, 1.7, ch(0.25, 0.95), prohnuti=0.35, tloustka=0.8, n=7, stran=6, vztah=(0, 0, 1), pata=0.55, plnost=1.6)]
    d["Head"] = (H.bod(0, -3.0, 0.6), H.do(hl))
    d["Beak"] = (H.bod(0, -1.5, -3.2), H.do([dolni]))
    d["Smile"] = (None, [H.do(usmev)])
    A.oci_do(d, H)
    d["Paw_FR"] = ((2.6, 3.4, 0.4), A.ptaci_noha(B, (2.5, 4.4, 0.4), (2.7, -0.2), 0.62, (2.6, 2.6, 0.2, 1.5), 90, sv, prst=3.0))
    kost = [(4.4, 8.2, -0.2, 1.7), (6.6, 8.4, 0.6, 1.5), (8.2, 7.8, 1.4, 0.8)]
    d["Wing_R"] = ((4.6, 8.4, 0.0), A.kridlo_per(B, kost, [(0.25, -1, 0.5), (0.7, -0.7, 0.5), (1, 0.05, 0.4)], (0.35, 0.4, -1),
                                                 [dict(n=4, od=0.35, po=1, delky=(3.4, 4.0, 3.4), sirka=(2.6, 2.4), pruh="pero_baby", b_od=0.1, tl=0.5, stran=6)], A.pruh(B, "pero_baby", 0, 0.2), n_kost=5, stran=8))
    d["Tail"] = ((0, 6.6, 5.6), [A.pero(A.pruh(B, "pero_baby", 0.1, 1), (0, 6.4, 5.2), (0.55 * s, 0.75, 1), 4.4 if s else 5.0, 2.4, lic=(0, 1, -0.6), prohnuti=0.18, tl=0.4, stran=6) for s in (-1, 0, 1)])
    return d


def junior(p):
    B = M.Barvy(p, "junior")
    H = M.Hlava(B, ptaci_hlava(0.05, lebka=((0, 0.2, 0.2), (4.7, 4.4, 4.6)), tvar=((2.1, -1.5, -0.7), (2.8, 2.5, 3.0)), oko=(v(2.05, 0.45, -1.0), v(0.36, 0.04, -1)), oko_mira=(1.52, 1.90)), (0, 22.6, -2.6), 1.22, 2)
    H.brisko = M.zrcadlo(M.spoj(1.0, M.koule((2.4, -1.5, -4.0), (2.4, 1.9, 3.2)), M.koule((0, -2.6, -4.0), (2.2, 1.8, 2.4))))
    trup = [M.koule((0, 11.0, 0.6), (5.8, 5.6, 5.8)), M.koule((0, 15.6, -1.0), (4.0, 4.0, 4.0)), M.koule((0, 11.0, 5.0), (2.8, 2.6, 3.4))]
    telo = M.zrcadlo(M.spoj(3.2, *trup))
    sv = M.ton(9, 22)
    brich = M.koule((0, 11.6, -5.6), (3.9, 6.6, 4.4))
    d = {}
    tb = [M.sit(telo, (-7, 4, -7), (7, 21, 10), 470, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02, brisko=-brich(P)), True, stin=A.okoli(telo, H.sdf))]
    uv = lambda a, b: B.prechod("bila", 0.50 - 0.45 * b, 0.96)
    tb += pirka(B, telo, [(x, y, 0, r) for r, y in enumerate((8.6, 10.8, 13.0)) for x in ((-1.9, 0, 1.9) if r % 2 == 0 else (-0.95, 0.95))], lambda x: (x * 0.02, -0.02, -1), 1.15, 1.35, uv)
    d["Body"] = ((0, 10.6, 0.6), tb)
    zob, dolni, usmev = A.zobak(B, H, [(0, -0.6, -3.2, 1.25), (0, -0.65, -5.2, 0.95), (0, -1.2, -6.8, 0.42), (0, -1.75, -7.2, 0.14)], [(0, -1.6, -3.2, 0.85), (0, -1.65, -4.8, 0.62), (0, -1.60, -5.9, 0.25)], cara_=(-1.38, 0.50, 36, -2.4, 0.10))
    hl = [H.lebka(620)] + zob + H.tvare()
    # chocholka: vejir peti per dozadu a nahoru
    ch = lambda od, po: A.pruh(B, "chochol", od, po)
    for sm, l, b in (((0, 1, 0.05), 6.6, 2.4), ((0, 1, 0.75), 7.6, 2.4), ((0, 0.6, 1.1), 6.2, 2.1)):
        hl.append(A.pero(ch(0, 1), (0, 3.6, -0.8 + 2.0 * sm[2]), sm, l, b, lic=(1, 0, 0), prohnuti=0.0, tl=0.42, n=6, stran=6, spicka=0.22, pata=0.45))
    for s in (-1, 1):
        hl.append(A.pero(ch(0, 1), (0.9 * s, 3.7, 0.0), (0.55 * s, 1, 0.45), 5.4, 2.0, lic=(s, -0.4, 0.2), prohnuti=0.10, tl=0.42, n=6, stran=6, spicka=0.22))
        hl.append(A.pero(ch(0.05, 0.9), (4.2 * s, -0.6, 1.4), (0.75 * s, 0.25, 1), 3.6, 1.9, lic=(s, 0, -0.6), prohnuti=0.05, tl=0.4, n=5, stran=6))
    d["Head"] = (H.bod(0, -3.0, 1.0), H.do(hl))
    d["Beak"] = (H.bod(0, -1.5, -2.8), H.do([dolni]))
    d["Smile"] = (None, [H.do(usmev)])
    A.oci_do(d, H)
    d["Paw_FR"] = ((3.0, 8.4, 0.8), A.ptaci_noha(B, (2.9, 8.6, 1.0), (3.2, 0.0), 0.72, (3.1, 5.4, 0.8, 2.1), 110, sv, prst=3.6))
    kost = [(4.0, 15.4, -0.4, 1.7), (7.6, 17.4, 1.0, 1.45), (10.6, 20.4, 1.4, 0.8)]
    smery = [(0.55, -0.75, 0.7), (1, -0.10, 0.6), (0.9, 0.85, 0.35)]
    d["Wing_R"] = ((4.2, 15.4, -0.4), A.kridlo_per(B, kost, smery, (0.3, 0.35, -1),
                                                   [dict(n=6, od=0.25, po=1, delky=(5.0, 7.0, 7.6), sirka=(2.5, 2.3), pruh="pero_junior", tl=0.26),
                                                    dict(n=5, od=0.12, po=0.9, delky=(4.2, 4.8), sirka=(3.0, 2.4), pruh="pero_junior", b_od=0.0, b_po=0.45, tl=0.85, nazad=0.75)], A.pruh(B, "pero_junior", 0.1, 0.3), n_kost=5, stran=8))
    d["Tail"] = ((0, 11.0, 7.2), [A.pero(A.pruh(B, "pero_junior", 0, 1), (0.35 * a, 11.0 - 0.12 * abs(a), 6.6), (0.34 * a, 0.75 - 0.10 * abs(a), 1), 8.4 - 0.7 * abs(a), 2.9, lic=(0, 1, -0.7), prohnuti=0.12, tl=0.26, n=6, stran=4) for a in (-2, -1, 0, 1, 2)])
    return d


def adult(p):
    B = M.Barvy(p, "adult")
    hrbet = lambda P, N: (N[:, 1] - 0.35) * 6
    H = M.Hlava(B, ptaci_hlava(0.6, lebka=((0, 0.2, 0.2), (3.7, 3.3, 4.5)), tvar=((1.7, -0.9, -0.8), (2.1, 2.0, 3.0)), cumak=((0, -0.5, -2.2), (1.9, 1.6, 2.6)), spicka=((0, -0.6, -3.0), (1.3, 1.1, 1.6)),
                               oboci=0.75, oboci_kde=(1.9, 1.65, -2.7), oboci_sklon=22, oko=(v(1.85, 0.45, -0.9), v(0.62, 0.06, -1)), oko_mira=(1.28, 0.94), oko_natoceni=14, oko_obraz=1, oko_dilku=24, lesky=((0.30, 0.24, 0.19, 10),)),
                (0, 47.6, -13.4), 1.42, 0, hrbet=hrbet)
    H.brisko = M.zrcadlo(M.spoj(1.2, M.koule((1.8, -1.6, -2.0), (2.6, 1.7, 4.4)), M.koule((0, -2.6, -1.0), (2.6, 1.6, 4.0))))
    trup = [M.koule((0, 25.0, -3.4), (5.8, 7.6, 6.4)), M.koule((0, 22.0, 4.0), (4.6, 5.2, 7.0)), M.koule((0, 21.6, 10.0), (2.8, 2.8, 4.0))]
    krk_b = [(0, 29.6, -5.0, 4.6), (0, 35.4, -9.0, 3.3), (0, 41.4, -9.4, 2.8), (0, 46.4, -12.0, 2.9)]
    krk = M.had(krk_b, 12)
    telo = M.zrcadlo(M.spoj(3.5, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(3.5, *trup, krk))
    sv = M.ton(20, 40)
    vpredu = M.zrcadlo(M.spoj(2, M.koule((0, 26, -10.0), (3.8, 9.0, 5.0)), M.had([(0, 32, -14.0, 3.6), (0, 40, -14.4, 3.2), (0, 46, -16, 3.0)], 6)))
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, brisko=-vpredu(P), znak=hrbet(P, N))
    vse = A.okoli(cely, H.sdf)
    d = {}
    uv = lambda a, b: B.prechod("bila", 0.46 - 0.45 * b, 0.96)
    tb = [M.sit(telo, (-8, 13, -14), (8, 38, 17), 640, kuze, True, stin=vse)]
    tb += pirka(B, cely, [(x, y, -3, r) for r, y in enumerate((20.0, 22.6, 25.2, 27.8, 30.4)) for x in ((-2.1, 0, 2.1) if r % 2 == 0 else (-1.05, 1.05))], lambda x: (x * 0.03, 0, -1), 1.3, 1.6, uv)
    d["Body"] = ((0, 22.4, 1.0), tb)
    d["Nape"] = ((0, 31.0, -6.0), [M.sit(M.zrcadlo(krk), (-6, 24, -18), (6, 51, 1), 320, kuze, True, stin=vse)]
                 + [A.pero(A.pruh(B, "pero_adult", 0.05, 0.7), (0, y, z), (0, 0.55, 1), l, 2.8, lic=(1, 0, 0), prohnuti=0, tl=0.35, n=6, stran=4, spicka=0.10) for y, z, l in ((43.0, -9.6, 8.6), (38.0, -9.0, 8.4), (33.4, -6.6, 8.0))])
    zob, dolni, usmev = A.zobak(B, H, [(0, -0.35, -2.6, 1.45), (0, -0.25, -5.0, 1.20), (0, -0.85, -7.2, 0.72), (0, -2.4, -8.0, 0.16)], [(0, -1.55, -2.6, 0.95), (0, -1.60, -4.6, 0.72), (0, -1.55, -6.2, 0.30)], cil=(170, 90), cara_=(-1.30, 0.20, 40, -2.4, 0.09), nozdra=(0.0, -4.2, 0.34))
    hl = [H.lebka(720)] + zob
    ch = lambda od, po: A.pruh(B, "chochol", od, po)
    for y, sm, l, b in ((2.9, (0, 0.50, 1), 9.6, 2.3), (2.0, (0, 0.18, 1), 11.0, 2.2)):
        hl.append(A.pero(ch(0, 1), (0, y, 1.2), sm, l, b, lic=(1, 0, 0), prohnuti=0, tl=0.4, n=7, stran=4, spicka=0.10))
    for s in (-1, 1):
        hl.append(A.pero(ch(0, 1), (1.9 * s, 1.9, 1.4), (0.36 * s, 0.34, 1), 8.6, 2.0, lic=(s, 0.3, 0), prohnuti=0.05, tl=0.35, n=6, stran=4, spicka=0.10))
        hl.append(A.pero(A.pruh(B, "bila", 0.4, 1), (3.0 * s, -0.9, 0.6), (0.5 * s, 0.0, 1), 5.0, 2.0, lic=(s, 0, -0.5), prohnuti=0.05, tl=0.35, n=5, stran=4, spicka=0.12))
    d["Head"] = (H.bod(0, -2.0, 1.6), H.do(hl))
    d["Beak"] = (H.bod(0, -1.4, -2.2), H.do([dolni]))
    d["Smile"] = (None, [H.do(usmev)])
    A.oci_do(d, H)
    d["Paw_FR"] = ((3.8, 20.4, 3.0), A.ptaci_noha(B, (3.6, 21.0, 3.2), (4.4, 0.6), 1.0, (4.2, 11.6, 2.6, 3.2), 170, sv, prst=4.4, kalhoty=0.95))
    kost = [(4.2, 29.6, -3.0, 2.3), (9.6, 36.0, -2.4, 2.1), (16.0, 39.6, -1.0, 1.7), (21.6, 37.0, 0.6, 1.0)]
    smery = [(0.30, -1, 0.55), (0.42, -1, 0.42), (0.85, -0.85, 0.36), (1.0, -0.34, 0.34)]
    d["Wing_R"] = ((4.6, 29.4, -2.6), A.kridlo_per(B, kost, smery, (0.32, 0.30, -1),
                                                   [dict(n=9, od=0.10, po=1, delky=(12.0, 17.0, 23.0, 22.0), sirka=(5.2, 4.8, 4.0), pruh="pero_adult", b_od=0.12, tl=0.17, spicka=0.14, prohnuti=0.05),
                                                    dict(n=8, od=0.08, po=0.97, delky=(8.0, 10.0, 10.0), sirka=(4.8, 3.8), pruh="pero_adult", b_od=0.0, b_po=0.5, tl=0.42, nazad=0.5),
                                                    dict(n=7, od=0.06, po=0.96, delky=(5.4, 5.6, 4.6), sirka=(4.8, 3.4), pruh="bila", b_od=0.3, b_po=0.95, tl=0.78, nazad=0.8)], A.pruh(B, "bila", 0.6, 0.7), n_kost=6, stran=6))
    d["Tail"] = ((0, 21.8, 11.4), [A.pero(A.pruh(B, "pero_adult", 0.1, 1), (0.6 * a, 21.4, 10.0), (0.20 * a, -0.48 + 0.10 * abs(a), 1), 15.0 + 4.2 * abs(a), 4.6, lic=(0, 1, 0.45), prohnuti=0.10, tl=0.18, n=7, stran=4, spicka=0.14) for a in (-2, -1, 0, 1, 2)]
                 + [A.pero(A.pruh(B, "bila", 0.3, 1), (0.8 * a, 22.4, 9.6), (0.24 * a, -0.36, 1), 8.0, 4.0, lic=(0, 1, 0.2), prohnuti=0.06, tl=0.3, n=5, stran=4) for a in (-1, 0, 1)])
    return d


def orel(p):
    B = M.Barvy(p, "max")
    hrbet = lambda P, N: (N[:, 1] - 0.4) * 6
    H = M.Hlava(B, ptaci_hlava(0.9, lebka=((0, 0.2, 0.2), (4.4, 3.9, 4.7)), tvar=((2.1, -1.1, -0.9), (2.6, 2.4, 3.2)), cumak=((0, -0.5, -2.4), (2.4, 2.0, 2.6)), spicka=((0, -0.6, -3.0), (1.7, 1.4, 1.6)),
                               oboci=1.2, oboci_kde=(2.35, 1.85, -3.0), oboci_sklon=23, oko=(v(2.25, 0.45, -1.1), v(0.56, 0.05, -1)), oko_mira=(1.45, 1.06), oko_natoceni=14, oko_obraz=2, oko_dilku=26, lesky=((0.32, 0.22, 0.19, 12),)),
                (0, 62.0, -20.0), 2.45, -2, hrbet=None)
    H.brisko = lambda P: np.full(len(P), -9.0)  # cela hlava je bila jako u orla
    trup = [M.koule((0, 36.0, -5.0), (13.5, 15.5, 12.6)), M.koule((0, 29.0, 6.0), (9.4, 10.0, 11.0)), M.koule((0, 28.0, 15.0), (6.0, 6.0, 8.0)), M.koule((9.6, 43, -3.0), (7.0, 7.4, 7.4))]
    krk_b = [(0, 45.0, -8.0, 11.0), (0, 53.0, -13.6, 8.6), (0, 60.0, -17.6, 8.0)]
    krk = M.had(krk_b, 8)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(26, 46)
    vpredu = M.zrcadlo(M.spoj(3, M.koule((0, 37.0, -17.0), (8.6, 17.0, 9.0)), M.koule((0, 54, -10), (15, 9.0, 16))))
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, brisko=-vpredu(P), znak=hrbet(P, N))
    vse = A.okoli(cely, H.sdf)
    zar = B.jedna("zare")
    d = {}
    uv = lambda a, b: B.prechod("bila", 0.44 - 0.45 * b, 0.96)
    tb = [M.sit(telo, (-19, 12, -24), (19, 58, 26), 620, kuze, True, stin=vse)]
    tb += pirka(B, cely, [(x, y, -6, r) for r, y in enumerate((24.6, 29.4, 34.2, 39.0)) for x in ((-4.6, 0, 4.6) if r % 2 == 0 else (-6.6, -2.3, 2.3, 6.6))], lambda x: (x * 0.022, 0, -1), 2.8, 3.2, uv)
    d["Body"] = ((0, 31.6, 1.0), tb)
    # bily limec: dve rady per kolem krku
    nb = [M.sit(M.zrcadlo(krk), (-14, 32, -30), (14, 70, 6), 160, lambda P, N, ao: B.kuze(0.75 + 0.15 * N[:, 1] - 0.4 * (1 - ao), brisko=np.full(len(P), 9.0)), True, stin=vse)]
    for c, r, l, b, n, od in (((0, 47.6, -9.6), 8.0, 14.0, 9.4, 12, 0.20), ((0, 53.0, -13.2), 6.4, 11.0, 8.0, 11, 0.35)):
        for i in range(n):
            a = 2 * np.pi * (i + (0.5 if n == 11 else 0)) / n
            sm = v(np.sin(a), 0, 0) + np.cos(a) * M.norm(v(0, 0.55, 0.84))
            nb.append(A.pero(A.pruh(B, "bila", od, 1), v(*c) + sm * r, sm + v(0, -0.95, 0.12), l, b, lic=sm + v(0, 0.5, -0.1), prohnuti=0.14, tl=0.30, n=5, stran=4, spicka=0.12))
    d["Nape"] = ((0, 48.0, -9.6), nb)
    zob, dolni, usmev = A.zobak(B, H, [(0, -0.35, -2.8, 1.75), (0, -0.15, -5.0, 1.50), (0, -0.75, -7.4, 0.95), (0, -2.6, -8.5, 0.20)], [(0, -1.75, -2.8, 1.15), (0, -1.85, -4.8, 0.88), (0, -1.80, -6.4, 0.36)], cil=(190, 100), cara_=(-1.42, 0.15, 42, -2.4, 0.11), nozdra=(0.1, -4.4, 0.40))
    hl = [M.sit(H.f, (-7, -6, -12), (7, 7, 7), 740, lambda P, N, ao: B.kuze(0.66 + 0.05 * P[:, 1] + 0.12 * N[:, 1] - 0.5 * (1 - ao), brisko=np.full(len(P), 9.0)), True)] + zob
    # zlata koruna z peti per a vlajici modra chocholka
    zl = A.pruh(B, "zobak", 0.25, 1.0)
    hl += [A.pero(zl, (0, 3.5, -1.8), (0, 1, -0.02), 5.4, 1.9, lic=(0, 0, -1), prohnuti=-0.10, tl=0.45, n=6, stran=6, spicka=0.05)]
    for s in (-1, 1):
        hl += [A.pero(zl, (1.5 * s, 3.3, -1.5), (0.42 * s, 1, 0.02), 4.6, 1.7, lic=(0, 0, -1), prohnuti=-0.10, tl=0.45, n=6, stran=6, spicka=0.05),
               A.pero(zl, (2.7 * s, 2.6, -0.9), (0.95 * s, 1, 0.10), 3.8, 1.5, lic=(0, 0, -1), prohnuti=-0.10, tl=0.45, n=6, stran=6, spicka=0.05)]
        hl += [A.pero(A.pruh(B, "pero_max", 0.2, 1), (1.6 * s, 2.6, 2.0), (0.34 * s, 0.30, 1), 9.4, 2.6, lic=(s, 0.4, 0), prohnuti=0.08, tl=0.3, n=6, stran=4, spicka=0.08),
               A.pero(A.pruh(B, "bila", 0.4, 1), (3.4 * s, -0.8, 1.0), (0.62 * s, 0.05, 1), 6.0, 2.6, lic=(s, 0, -0.5), prohnuti=0.06, tl=0.3, n=5, stran=4, spicka=0.08)]
    hl += [A.pero(A.pruh(B, "pero_max", 0.2, 1), (0, 3.0, 1.6), (0, 0.55, 1), 11.0, 2.8, lic=(1, 0, 0), prohnuti=0, tl=0.3, n=7, stran=4, spicka=0.08)]
    d["Head"] = (H.bod(0, -2.0, 2.0), H.do(hl))
    d["Head_Glow"] = (H.bod(0, -2.0, 2.0), H.do([M.skvrna(H.f, (0, 0, 0), (0, 0.72, -1), 0.62, 1.0, zar, kruhu=2, dilku=8, posun=0.25)]))
    d["Beak"] = (H.bod(0, -1.5, -2.4), H.do([dolni]))
    d["Smile"] = (None, [H.do(usmev)])
    A.oci_do(d, H)
    d["Paw_FR"] = ((7.4, 27.0, 4.0), A.ptaci_noha(B, (7.0, 27.6, 4.6), (8.6, 0.6), 2.7, (8.2, 13.0, 3.4, 7.0), 190, sv, prst=3.8, stran=7))
    # kridla do V
    kost = [(9.0, 44.0, -1.0, 5.4), (20.0, 53.0, 3.0, 4.8), (29.0, 66.0, 1.0, 3.8), (37.0, 78.0, 2.0, 2.2)]
    smery = [(0.75, -0.80, 0.70), (1, -0.35, 0.55), (1, 0.15, 0.40), (0.95, 0.75, 0.25), (0.62, 1, 0.12)]
    lic = (0.35, 0.25, -1)
    vr = [dict(n=12, od=0.10, po=1, delky=(18.0, 26.0, 31.0, 31.0, 25.0), sirka=(10.0, 9.0, 7.6), pruh="pero_max", b_od=0.05, b_po=0.86, tl=0.16, spicka=0.12, seg=6),
          dict(n=9, od=0.10, po=0.97, delky=(15.0, 19.0, 17.5), sirka=(9.0, 7.2), pruh="pero_max", b_od=0.0, b_po=0.55, tl=0.46, nazad=0.5),
          dict(n=9, od=0.04, po=0.95, delky=(11.0, 11.0, 8.6), sirka=(10.0, 8.6, 5.6), pruh="bila", b_od=0.30, b_po=1, tl=0.80, nazad=0.85)]
    d["Wing_R"] = ((9.4, 44.4, -0.6), A.kridlo_per(B, kost, smery, lic, vr, A.pruh(B, "bila", 0.55, 0.75), n_kost=7, stran=8))
    # svitici spicky letek
    K = M.krivka([np.array(q, float) for q in kost], 60)
    gl = []
    ln = M.norm(v(*lic))
    for i in range(3, 12):
        q = i / 11
        t = 0.10 + 0.90 * q
        k, s = K[int(t * 59)], M.norm(A._mezi(smery, t))
        l, b = A._mezi([[x] for x in vr[0]["delky"]], q)[0], A._mezi([[x] for x in vr[0]["sirka"]], q)[0]
        k3 = k[:3] - s * k[3] * 0.3 + ln * (0.10 if i % 2 else -0.10) * b
        gl.append(A.pero(zar, k3 + s * l * 0.735 + ln * 0.05 * l * 0.735 ** 2, s + ln * 0.08, l * 0.29, b * 0.80, lic=ln, prohnuti=0.0, tl=0.26, n=6, stran=4, spicka=0.12, pata=0.12))
    d["Wing_R_Glow"] = ((9.4, 44.4, -0.6), gl)
    # ozdobny ocas: dlouha pera obloukem dolu a zpet nahoru, na konci terce se sviticim okem
    oc, og = [], []
    for a in (-3, -2, -1, 0, 1, 2, 3):
        l = 40 - 3.2 * abs(a)
        body = [(1.1 * a, 28.0, 17.0, 1.7), (2.8 * a, 25.0 + 0.4 * abs(a), 17.0 + l * 0.34, 1.3), (5.2 * a, 27.0 + 0.8 * abs(a), 17.0 + l * 0.70, 1.1), (7.8 * a, 36.0 + 0.2 * abs(a), 17.0 + l, 0.9)]
        oc.append(M.trubka(body, 7, 4, A.pruh(B, "pero_max", 0.1, 0.7), sirka=1.5, vyska=0.6, spodek=False))
        k, s = v(*body[-1][:3]), M.norm(v(*body[-1][:3]) - v(*body[-2][:3]) + v(0, 3, 0))
        li = v(0, 0.75, -1)
        oc.append(A.pero(A.pruh(B, "pero_max", 0.35, 1), k - s * 3, s, 14.0, 9.0, lic=li, prohnuti=0.08, tl=0.22, n=6, stran=6, spicka=0.12))
        li2 = M.norm(li - (li @ s) * s)
        for z in (1, -1):
            og.append(M.cocka(lambda P, k=k, s=s, li2=li2, z=z: ((P - k - s * 4.6) @ li2) * z - 1.15, k + s * 4.6 + li2 * z * 1.2, li2 * z, 2.1, 0.25, zar, dilku=9, kruhu=1))
    for a in (-1, 0, 1):
        oc.append(A.pero(A.pruh(B, "bila", 0.3, 1), (2.6 * a, 31.0, 14.6), (0.26 * a, -0.02, 1), 17.0, 7.0, lic=(0, 1, 0), prohnuti=0.10, tl=0.3, n=5, stran=4, spicka=0.12))
    d["Tail"] = ((0, 28.6, 17.0), oc)
    d["Tail_Glow"] = ((0, 28.6, 17.0), og)
    return d


if __name__ == "__main__":
    A.spust("Zephyrl", paleta, {1: baby, 2: junior, 3: adult, 4: orel}, MERA, (0.10, 0.90, 0.90))
