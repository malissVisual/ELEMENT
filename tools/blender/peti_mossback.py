"""Mossback (zemni zelva): ctyri podoby, kazda s vlastni siluetou.

  blender --background --factory-startup -t 4 --python tools/blender/peti_mossback.py -- [bez-exportu] [faze=1,3] [snimky=vse|siluety|...]

1 Baby   = zelvicka pri zemi: velka hlava, kulaty krunyrek s velkymi stitky a na nem listek
2 Junior = zveda se vpredu: delsi krk, nohy, krunyr jako batoh sikmo na zadech a na nem kvetouci ker
3 Adult  = mechovy kopec: siroka kopule, sloupove nohy, hlava na dlouhem krku nizko vpredu, nahore strom
4 Max    = prastary obr: skaly, les a svitici krystaly na zadech, vousy z listi, drevene rohy, kamenny ocas
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
import pomoc_a as A
from mazlici import v
from peti_cindrake import malba_oka

MERA = {1: 0.0800, 2: 0.0890, 3: 0.0800, 4: 0.1040}
PISEK = [(0, 0xC08A3E), (0.35, 0xE6B565), (0.7, 0xF9D795), (1, 0xFFEFC4)]


def paleta():
    return M.Paleta(
        os.path.join(A.slozka("mossback"), "Mossback_paleta.png"),
        kuze={
            "baby": ([(0, 0xB4C46A), (0.35, 0xDCEB9A), (0.7, 0xF2FBC4), (1, 0xFBFFE2)], [(0, 0x6FAE44), (0.25, 0x8ACA54), (0.5, 0xA6E068), (0.75, 0xBEEE82), (1, 0xDCFAAE)], [(0, 0x5C9E3C), (0.5, 0x7EC24E), (1, 0xA0DC6A)], 0),
            "junior": (PISEK, [(0, 0x3E8A3A), (0.25, 0x54A644), (0.5, 0x6CC04E), (0.75, 0x86D25E), (1, 0xA8E47C)], [(0, 0x2F7A3A), (0.5, 0x48983F), (1, 0x6AB850)], 0),
            "adult": (PISEK, [(0, 0x24604A), (0.25, 0x327654), (0.5, 0x46905E), (0.75, 0x5CA868), (1, 0x80C27C)], [(0, 0x1C4A3C), (0.5, 0x2C6A4C), (1, 0x44865A)], 0.1),
            "max": ([(0, 0x7C6A44), (0.35, 0xB49C68), (0.7, 0xDCC892), (1, 0xF2E6BE)], [(0, 0x173A34), (0.25, 0x21504A), (0.5, 0x2E6656), (0.75, 0x3E7C62), (1, 0x5C9874)], [(0, 0x122C2A), (0.5, 0x1E443E), (1, 0x305E50)], 0.1),
        },
        prechody={
            "list": [(0, 0x2F7D3A), (0.35, 0x55AD36), (0.65, 0x86D23E), (0.85, 0xB4EC58), (1, 0xDCFA8C)],
            "mech": [(0, 0x2E6E30), (0.35, 0x4A9A36), (0.65, 0x70BE40), (0.85, 0x98D850), (1, 0xC0EE74)],
            "jehlici": [(0, 0x12463C), (0.35, 0x1F6B52), (0.65, 0x35946A), (0.85, 0x5AB87E), (1, 0x90DAA0)],
            "krunyr_baby": [(0, 0x8A4E2A), (0.35, 0xB87440), (0.65, 0xE0A05C), (0.85, 0xF4C27C), (1, 0xFFE0A8)],
            "krunyr": [(0, 0x3E2418), (0.35, 0x6B4029), (0.65, 0x96603A), (0.85, 0xBC8450), (1, 0xDCAE74)],
            "krunyr_max": [(0, 0x1E1A1C), (0.35, 0x3C3230), (0.65, 0x5E5044), (0.85, 0x84745E), (1, 0xAA9A7C)],
            "skala": [(0, 0x3A444E), (0.35, 0x566169), (0.6, 0x76838A), (0.85, 0x9AA5A6), (1, 0xCCD4D0)],
            "kura": [(0, 0x3A2018), (0.4, 0x6B4029), (0.7, 0x8E5C38), (1, 0xC08E5A)],
            "lem": [(0, 0xA0682C), (0.3, 0xCF9348), (0.55, 0xEFB765), (0.8, 0xF9D795), (1, 0xFFF2D0)],
        },
        plne={"tma": 0x5A2430, "bila": 0xFFFFFF, "nozdra": 0x2E4A2A, "tvar": 0xFF9A8C, "rasa": 0x24301E, "zare": 0xC8FF3C, "kvet": 0xFF85A0, "zluta": 0xFFD84A},
        oci=[malba_oka((0.50, 0.56), [(0, 0xFFE08A), (0.35, 0xE89A36), (0.7, 0x94541E), (1, 0x3E2212)]), malba_oka((0.36, 0.58), [(0, 0xFFE27A), (0.35, 0xF2B02C), (0.7, 0xC87414), (1, 0x5E3008)], 0.62),
             malba_oka((0.24, 0.72), [(0, 0xFBFFD8), (0.4, 0xD8FF4C), (0.8, 0x86C020), (1, 0x2E5A18)], 0.68)],
    )


def skvrnky(B, f, stred, body, uv=None):
    uv = uv or (lambda a, b: B.kuze(0.55 + 0.1 * b, znak=np.full(len(a), 9.0)))
    return [k for sm, a, b in body for k in M.oba(M.skvrna(f, stred, sm, a, b, uv, kruhu=2, dilku=10, posun=0.06))]


# ------------------------------------------------------------------ podoby

def baby(p):
    B = M.Barvy(p, "baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0, lebka=((0, 0.2, 0.2), (5.4, 4.6, 4.9)), cumak=((0, -1.1, -2.8), (2.9, 1.8, 2.6)), spicka=((0, -1.2, -4.0), (2.3, 1.35, 1.6)), celist=((0, -2.25, -3.7), (1.9, 0.85, 2.1)),
                                brisko=((0, -2.3, -4.6), (4.4, 1.7, 4.0)), oko=(v(2.2, 0.45, -1.0), v(0.30, 0.03, -1)), nozdry=((0.55, -0.35, -4.2), (0.25, 0.35, -1), (0.24, 0.18)), usmev_uhel=38, usmev_z=-2.6, koutky=0.8), (0, 8.8, -5.4), 1.16, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 4.4, 2.0), (5.0, 3.0, 6.4)), M.koule((0, 6.0, -2.4), (3.0, 2.8, 3.2))))
    sv = M.ton(4.5, 12)
    d = {}
    K = A.Krunyr(B, (6.5, 7.2, 6.8), (0, 5.6, 4.4), 8, "krunyr_baby")
    sk = [K.kopule(200, 0.05, 0.25), K.lem(1.15, 25)]
    sk += K.stitky([(0, 90, 2.8, 2.8, 6)] + [(a, 33, 2.95, 3.0, 6) for a in (30, 90, 150, 210, 270, 330)], 0.60, od=0.95, po=0.42)
    # listek: stonek a dva listy
    v0 = K.povrch(0, 0)
    sk += [M.trubka([(*(v0 - v(0, 0.5, 0)), 0.55), (0.2, v0[1] + 1.8, -0.2, 0.42), (0, v0[1] + 3.2, -0.3, 0.36)], 5, 6, A.pruh(B, "list", 0.2, 0.5), spodek=False),
           A.list_(B, (0.1, v0[1] + 3.0, -0.3), (1, 0.75, -0.1), 5.4, 3.6, lic=(-0.6, 1, -0.5), prohnuti=-0.20, n=7, stran=6),
           A.list_(B, (-0.1, v0[1] + 3.0, -0.3), (-0.9, 0.95, -0.1), 4.4, 3.0, lic=(0.6, 1, -0.5), prohnuti=-0.20, n=7, stran=6, od=0.45)]
    d["Body"] = ((0, 4.8, 1.2), [M.sit(telo, (-6, 0, -7), (6, 10, 10), 260, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06), True, stin=A.okoli(telo, H.sdf))] + K.do(sk))
    hl = [H.lebka(680)] + H.nozdry() + H.tvare() + skvrnky(B, H.f, (0, 0.5, 0.5), [((0.42, 1, -0.45), 0.75, 0.62), ((0.75, 1, 0.1), 0.55, 0.48)])
    d["Head"] = (H.bod(0, -1.8, 2.4), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(110, 0.44)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    for j, z, zadni in (("F", -1.6, False), ("B", 7.6, False)):
        d["Paw_%sR" % j] = ((4.4, 3.4, z), M.noha(4.6, z, 3.2, 1.08, zadni, B, sv, 140, drap="lem"))
    d["Tail"] = ((0, 3.8, 9.6), [M.ocas(B, [(0, 4.2, 8.6, 1.7), (0, 3.6, 11.0, 1.25), (0, 4.2, 13.0, 0.7), (0, 5.0, 13.8, 0)], 7, 8)])
    return d


def junior(p):
    B = M.Barvy(p, "junior")
    H = M.Hlava(B, M.tvar_hlavy(0.12, lebka=((0, 0.2, 0.2), (4.8, 4.4, 4.5)), tvar=((2.4, -1.5, -1.0), (2.9, 2.5, 3.0)), cumak=((0, -1.0, -3.3), (2.8, 1.8, 2.6)), spicka=((0, -1.0, -5.0), (2.3, 1.4, 1.7)),
                                celist=((0, -2.1, -4.4), (1.9, 0.9, 2.3)), brisko=((0, -2.5, -5.6), (3.6, 1.75, 3.6)), oko=(v(2.15, 0.7, -1.0), v(0.36, 0.05, -1)), oko_mira=(1.50, 1.85), hrbolky=None,
                                nozdry=((0.8, -0.1, -5.2), (0.35, 0.35, -1), (0.28, 0.20)), usmev_uhel=44, usmev_z=-3.4, koutky=0.95, usmev_sila=0.12), (0, 21.8, -9.4), 1.16, 3)
    trup = [M.koule((0, 9.6, 1.6), (5.6, 5.0, 7.2)), M.koule((0, 12.0, -3.0), (4.8, 5.0, 4.6)), M.had([(0, 13.0, -4.0, 3.8), (0, 17.6, -7.6, 3.1), (0, 20.0, -8.4, 3.0)], 6)]
    telo = M.zrcadlo(M.spoj(3, *trup))
    sv = M.ton(8, 24)
    d = {}
    K = A.Krunyr(B, (7.4, 7.0, 8.8), (0, 11.2, 4.6), 26, "krunyr")
    sk = [K.kopule(200, 0.10, 0.30), K.lem(1.3, 25)]
    sk += K.stitky([(a, 26, 2.9, 3.0, 6) for a in (0, 52, 100, 152, 208, 260, 308)], 0.6, od=0.90, po=0.36)
    sk.append(K.mech(1, 0.66, [(5, 0.10, 0.4), (3, 0.05, 1.2)], 290, 0.55))
    v0 = K.povrch(0, 0.4)
    # kvetouci ker: roste rovne nahoru, proto az ve svete
    k0 = K.bod(*v0)
    ker = [A.koruna(B, k0 + v(0, -0.5, 0.2), [(0, 0.6, 0, 1.25), (1.15, 0.4, 0.3, 0.95), (-1.15, 0.5, -0.1, 1.0), (0.3, 1.7, 0.2, 1.05), (-0.5, 1.4, 0.8, 0.8), (0.2, 0.4, -0.9, 0.85), (0.1, 0.4, 1.1, 0.9)], 3.1, 300, "list", 0.05, 0.95, spojeni=0.7)]
    for sm in ((-0.75, 0.75, -0.8), (0.75, 1.0, -0.5), (-0.15, 1, 0.8)):
        c = k0 + v(0, -0.5, 0.2) + v(0, 0.75, 0.1) * 3.1
        fk = M.spoj(2.2, *[M.koule(k0 + v(0, -0.5, 0.2) + v(*q[:3]) * 3.1, (q[3] * 3.1, q[3] * 0.86 * 3.1, q[3] * 3.1)) for q in ((0, 0.6, 0, 1.25), (1.15, 0.4, 0.3, 0.95), (-1.15, 0.5, -0.1, 1.0), (0.3, 1.7, 0.2, 1.05), (-0.5, 1.4, 0.8, 0.8), (0.2, 0.4, -0.9, 0.85), (0.1, 0.4, 1.1, 0.9))])
        P = M.paprsek(fk, c, v(*sm), 40)[0]
        ker += A.kvet(B, P, M.norm(M.gradient(fk, P[None]))[0], 1.4)
    platy = M.platy(telo, [(0, 17.0, -7.4, 10, 0.75), (0, 13.4, -4.4, 10, 0.9), (0, 10.6, -2.4, 30, 1.0), (0, 9.4, 0.0, 72, 1.0)], 50, 6, B.platy, sloupcu=6, vyska=0.35, zapust=0.3)
    d["Body"] = ((0, 10.0, 1.4), [A.odrizni(M.sit(telo, (-8, 2, -14), (8, 24, 11), 420, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04), True, stin=A.okoli(telo, H.sdf)), K.sdf, 0.8), platy] + K.do(sk) + ker)
    hl = [H.lebka(530)] + H.nozdry() + H.tvare() + skvrnky(B, H.f, (0, 0.5, 0.5), [((0.40, 1, -0.6), 0.70, 0.58), ((0.95, 0.75, 0.2), 0.75, 0.62), ((0.30, 1, 0.5), 0.60, 0.5)])
    hl += [A.list_(B, (0, 4.2, -0.4), (0.55, 1, -0.1), 3.4, 2.0, lic=(-0.6, 0.6, -0.6)), A.list_(B, (0, 4.2, -0.4), (-0.75, 0.9, -0.1), 2.8, 1.8, lic=(0.6, 0.6, -0.6), od=0.45)]
    d["Head"] = (H.bod(0, -2.6, 1.6), H.do(hl))
    d["Beak"] = (H.bod(0, -1.9, -0.8), H.do([H.celist(140, 0.6)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    d["Paw_FR"] = ((5.0, 9.4, -2.6), M.noha(5.4, -3.2, 9.0, 1.50, False, B, sv, 150, drap="lem"))
    d["Paw_BR"] = ((5.4, 7.0, 8.0), M.noha(5.8, 8.2, 6.4, 1.62, True, B, sv, 150, drap="lem"))
    d["Tail"] = ((0, 6.4, 11.0), [M.ocas(B, [(0, 6.8, 9.6, 2.6), (0, 4.8, 13.6, 2.0), (0, 4.8, 17.4, 1.3), (0, 6.8, 20.0, 0.7), (0, 8.2, 20.8, 0)], 9, 8)])
    return d


def adult(p):
    B = M.Barvy(p, "adult")
    hrbet = lambda P, N: (N[:, 1] - 0.5) * 6
    H = M.Hlava(B, M.tvar_hlavy(0.6, lebka=((0, 0.2, 0.3), (4.1, 3.6, 4.6)), tvar=((2.3, -1.2, -0.7), (2.5, 2.3, 3.2)), cumak=((0, -0.8, -3.6), (2.6, 1.9, 3.0)), spicka=((0, -0.9, -5.8), (2.1, 1.45, 1.8)),
                                celist=((0, -2.3, -4.4), (1.9, 0.95, 3.2)), brada=((0, -2.4, -2.4), (2.4, 1.2, 2.4)), brisko=((0, -2.7, -5.4), (3.4, 1.7, 5.2)), hrbolky=None,
                                oboci=0.65, oboci_kde=(2.2, 1.9, -3.0), oboci_sklon=16, oko=(v(2.0, 0.55, -1.1), v(0.52, 0.05, -1)), oko_mira=(1.30, 1.00), oko_natoceni=10, oko_obraz=1, oko_dilku=24, lesky=((0.30, 0.24, 0.19, 10),),
                                nozdry=((0.9, 0.2, -5.6), (0.55, 0.4, -0.8), (0.30, 0.22)), koutky=0.3, usmev_uhel=40, usmev_z=-3.6, usmev_sila=0.12), (0, 31.0, -33.0), 1.70, 2, hrbet=hrbet)
    krk_b = [(0, 17.6, -10.0, 6.4), (0, 19.4, -19.0, 5.0), (0, 24.6, -26.0, 4.3), (0, 29.6, -30.4, 4.3)]
    krk = M.had(krk_b, 12)
    trup = [M.koule((0, 15.6, 3.0), (11.4, 7.4, 15.6)), M.koule((0, 16.4, -8.0), (8.0, 6.6, 7.0))]
    telo = M.zrcadlo(M.spoj(4, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(4, *trup, krk))
    sv = M.ton(16, 40)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, znak=hrbet(P, N))
    vse = A.okoli(cely, H.sdf)
    d = {}
    K = A.Krunyr(B, (15.0, 13.6, 18.0), (0, 18.0, 4.0), 3, "krunyr")
    sk = [K.kopule(300, 0.08, 0.30), K.lem(2.1, 33, vlny=16)]
    sk += K.stitky([(a, 20, 5.0, 4.6, 6) for a in range(0, 360, 36)], 1.1, od=0.92, po=0.36)
    sk.append(K.mech(1, 0.56, [(5, 0.11, 0.4), (3, 0.07, 1.2), (8, 0.03, 0)], 520, 1.0))
    sk += [q for x, z, h, r in ((5.4, -8.6, 3.0, 1.5), (7.4, -6.6, 2.2, 1.1), (-8.2, 1.6, 2.6, 1.35)) for q in A.houba(B, K.povrch(x, z, -0.8), h, r)]
    # strom: silny zahnuty kmen a vrstvena koruna
    z0 = K.bod(*K.povrch(0.5, 2.0, 0.6))
    strom = [M.trubka([(*(z0 + v(0, -0.6, 0)), 3.0), (*(z0 + v(-0.3, 1.6, 0)), 1.9), (*(z0 + v(-1.2, 6.0, 0.4)), 1.45), (*(z0 + v(0.4, 10.6, 0.2)), 1.3)], 7, 8, A.pruh(B, "kura", 0.15, 0.8), spodek=False),
             M.trubka([(*(z0 + v(-1.0, 5.4, 0.4)), 1.0), (*(z0 + v(2.6, 7.8, 0.2)), 0.8), (*(z0 + v(5.0, 10.4, 0)), 0.7)], 5, 6, A.pruh(B, "kura", 0.4, 0.8), spodek=False),
             A.koruna(B, z0 + v(-0.6, 13.6, 0.6), [(0, 0, 0, 1.35), (1.25, -0.25, 0.2, 0.95), (-1.35, -0.25, 0.1, 1.0), (0.1, 1.0, 0.1, 1.05), (0.1, -0.2, -1.15, 0.95), (-0.1, -0.2, 1.2, 0.95), (1.0, 0.65, 0.4, 0.75), (-0.95, 0.65, -0.3, 0.75)], 6.0, 440, "list", 0.02, 0.92, spojeni=0.6)]
    d["Body"] = ((0, 17.0, 1.0), [A.odrizni(M.sit(telo, (-14, 6, -26), (14, 27, 21), 440, kuze, True, stin=vse), K.sdf, 1.2),
                                  M.platy(cely, [(0, 18.6, -18.4, 58, 0.9), (0, 16.6, -9.0, 78, 1.0), (0, 15.6, 3.0, 90, 1.0), (0, 15.6, 12.0, 94, 0.8)], 46, 6, B.platy, sloupcu=6, vyska=0.5, zapust=0.4)] + K.do(sk) + strom)
    d["Nape"] = ((0, 18.6, -15.6), [M.sit(M.zrcadlo(krk), (-9, 9, -37), (9, 36, -2), 320, kuze, True, stin=vse),
                                    M.platy(cely, [(0, 29.0, -31.0, 34, 0.8), (0, 24.6, -26.2, 34, 0.95), (0, 20.0, -20.0, 50, 0.95)], 48, 5, B.platy, sloupcu=6, vyska=0.45, zapust=0.4)])
    # zahnuty zobak
    zob, _, _ = A.zobak(B, H, [(0, -0.55, -5.0, 1.75), (0, -0.70, -6.8, 1.30), (0, -1.5, -8.0, 0.72), (0, -2.7, -8.2, 0.14)], [(0, 0, 0, 1), (0, 0, 1, 1)], cil=(150, 20), pruh_z="lem")
    hl = [H.lebka(780)] + zob + H.nozdry() + skvrnky(B, H.f, (0, 0.5, 0.8), [((0.36, 1, -0.75), 0.85, 0.7), ((0.34, 1, 0.0), 0.95, 0.8), ((1, 0.75, 0.25), 0.9, 0.75), ((1, 0.1, 0.55), 0.8, 0.7)])
    hl += M.oba(A.pero(A.pruh(B, "mech", 0.3, 0.9), (3.2, 1.0, 1.6), (0.75, 0.30, 1), 4.2, 2.2, lic=(-0.4, 1, 0), prohnuti=0.05, tl=0.45, n=5, stran=6, spicka=0.1))
    d["Head"] = (H.bod(0, -1.8, 2.4), H.do(hl))
    d["Beak"] = (H.bod(0, -1.8, -1.0), H.do([H.celist(170, 0.66)]))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    for j, x, z, h, s, cil in (("F", 10.6, -8.6, 14.0, 2.6, 230), ("B", 10.8, 15.0, 13.6, 2.6, 230)):
        n = M.noha(x, z, h, s, False, B, sv, cil - 20, drap="lem")
        f = M.noha_sdf(x, z, h, s, False)[0]
        n += [M.skvrna(f, (x, y, z + dz), (1, 0.1, -0.4), 1.5, 1.2, lambda a, b: B.kuze(0.50 + 0.1 * b, znak=np.full(len(a), 9.0)), kruhu=2, dilku=10, posun=0.12) for y, dz in ((10.6, 0.6), (7.6, -0.8))]
        d["Paw_%sR" % j] = ((x * 0.95, 14.6, z), n)
    d["Tail"] = ((0, 14.0, 19.0), [M.ocas(B, [(0, 14.4, 16.6, 5.0), (0, 11.0, 24.0, 3.8), (0, 8.4, 31.0, 2.6), (0, 8.8, 37.0, 1.5), (0, 11.0, 40.4, 0)], 10, 9, hrbet=True)]
                 + [M.osten(A.pruh(B, "krunyr", 0.5, 1), (0, y, z), (0, 1, 0.5), l, l * 0.8, tloustka=0.55, stran=6) for y, z, l in ((14.4, 23.0, 3.8), (11.0, 29.0, 3.2), (10.4, 34.6, 2.6))])
    return d


def obr(p):
    B = M.Barvy(p, "max", rohy="kura")
    hrbet = lambda P, N: (N[:, 1] - 0.45) * 6
    H = M.Hlava(B, M.tvar_hlavy(0.95, lebka=((0, 0.2, 0.4), (4.9, 4.1, 4.8)), tvar=((2.8, -1.5, -0.7), (3.1, 2.9, 3.5)), cumak=((0, -0.7, -3.8), (3.4, 2.4, 3.4)), spicka=((0, -0.8, -6.4), (2.8, 1.8, 2.0)),
                                celist=((0, -2.7, -4.7), (2.7, 1.3, 3.8)), brada=((0, -3.0, -2.4), (3.2, 1.6, 2.7)), brisko=((0, -3.4, -5.6), (4.0, 2.0, 5.8)), hrbolky=None,
                                oboci=1.3, oboci_kde=(2.7, 2.0, -3.4), oboci_sklon=20, oko=(v(2.45, 0.45, -1.4), v(0.52, 0.05, -1)), oko_mira=(1.45, 1.05), oko_natoceni=12, oko_obraz=2, oko_dilku=26, lesky=((0.32, 0.22, 0.19, 12),),
                                nozdry=((1.3, 0.55, -6.6), (0.6, 0.4, -0.8), (0.44, 0.30)), koutky=0, usmev_uhel=44, usmev_z=-3.6, usmev_sila=0.16), (0, 41.0, -46.0), 3.05, 0, hrbet=hrbet)
    krk_b = [(0, 31.0, -18.0, 13.0), (0, 34.0, -29.0, 11.0), (0, 39.0, -38.0, 10.0)]
    krk = M.had(krk_b, 9)
    trup = [M.koule((0, 28.0, 4.0), (21.0, 13.0, 26.0)), M.koule((0, 29.0, -14.0), (16.0, 12.0, 12.0))]
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(28, 50)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.05, znak=hrbet(P, N))
    vse = A.okoli(cely, H.sdf)
    zar = B.jedna("zare")
    d = {}
    K = A.Krunyr(B, (26.0, 21.0, 28.0), (0, 33.0, 5.0), 3, "krunyr_max")
    sk = [K.kopule(300, 0.10, 0.35), K.lem(4.0, 33, vlny=16, pruh_="krunyr")]
    sk += K.stitky([(a, 17, 8.6, 7.0, 6) for a in range(0, 360, 36)], 2.2, od=0.95, po=0.34)
    sk.append(K.mech(1, 0.50, [(5, 0.13, 0.4), (3, 0.07, 1.2), (8, 0.04, 0)], 520, 1.8))
    # skalni hreben: tri stity vyrustajici z mechu
    def skala(body, cil):
        fs = M.spoj(3.0, *[M.had([(x, y0, z, r), (x + dx, y0 + h * 0.6, z + dz, r * 0.62), (x + 1.4 * dx, y0 + h, z + 1.4 * dz, r * 0.12)], 6) for x, y0, z, r, h, dx, dz in body])
        P = np.array([(x, y0, z, r, h) for x, y0, z, r, h, _, _ in body])
        lo, hi = (P[:, :3] - P[:, 3:4]).min(0) - 4, (P[:, :3] + P[:, 3:4]).max(0) + 4
        hi[1] = (P[:, 1] + P[:, 4]).max() + 5
        lo[1] = P[:, 1].min() - 1
        k = M.sit(fs, lo, hi, cil, lambda P, N, ao: B.prechod("skala", 0.5 + 0 * P[:, 0], 0.95), krok=float((hi - lo).max()) / 36)
        N0 = M.Kus(k.V, k.F, k.uv).hrany()  # brousene plochy jako obsidian u Cindrake
        T = N0.V.reshape(-1, 3, 3).mean(1).repeat(3, 0)
        n = N0.N
        N0.uv = B.prechod("skala", np.clip(0.30 + 0.34 * n[:, 1] + 0.12 * n[:, 0] - 0.10 * n[:, 2] + 0.28 * (T[:, 1] - lo[1]) / (hi[1] - lo[1]), 0, 1), 0.95)
        return N0
    sk.append(skala([(1, 14, 9, 11.0, 39, 0.4, 1.0), (-9, 13, 12, 8.4, 27, -1.8, 1.2), (11, 13, 12, 7.8, 22, 2.0, 0.8), (5, 14, 0, 6.4, 19, 1.2, -1.4)], 260))
    # les
    svet = []
    for x, z, h, s, pat in ((-9, -10, 30, 17, 3), (-18, 4, 23, 14, 3), (11, -12, 23, 14, 3), (-11, 21, 21, 13, 3), (19, 2, 17, 11, 2)):
        svet += A.smrk(B, K.bod(*K.povrch(x, z, 0.5)), h, s, "jehlici", pater=pat, stran=7)
    z0 = K.bod(*K.povrch(12, 19, 0.6))
    svet += [M.trubka([(*z0, 2.0), (*(z0 + v(1.0, 5, 0.6)), 1.5), (*(z0 + v(0.4, 10, 0.4)), 1.3)], 4, 6, A.pruh(B, "kura", 0.2, 0.8), spodek=False),
             A.koruna(B, z0 + v(0.4, 13, 0.4), [(0, 0, 0, 1.3), (1.1, -0.2, 0.1, 0.9), (-1.1, -0.2, 0.2, 0.9), (0.1, 0.9, 0, 0.95), (0, -0.2, 1.1, 0.85), (0, -0.2, -1.0, 0.85)], 5.2, 230, "list", 0.02, 0.9, spojeni=0.6)]
    d["Body"] = ((0, 30.0, 1.0), [A.odrizni(M.sit(telo, (-26, 10, -44), (26, 48, 34), 420, kuze, True, stin=vse), K.sdf, 2.0),
                                  M.platy(cely, [(0, 32.0, -28.0, 50, 0.9), (0, 29.0, -14.0, 72, 1.0), (0, 28.0, 4.0, 90, 1.0)], 44, 5, B.platy, sloupcu=6, vyska=0.9, zapust=0.8)] + K.do(sk) + svet)
    # svitici krystaly: trsy na skale, u okraje a na hrbetu
    gl = []
    gl += A.trs(B, K.bod(*K.povrch(1, -7, 0.5)), (0.1, 1, -0.45), 15.0, 5)
    gl += A.trs(B, K.bod(*K.povrch(19, 10, 0.8)), (0.9, 0.8, 0.1), 13.5, 4) + A.trs(B, K.bod(*K.povrch(-20, 13, 0.8)), (-0.9, 0.8, 0.2), 12.5, 4) + A.trs(B, K.bod(*K.povrch(20, -9, 0.8)), (0.9, 0.8, -0.5), 10.0, 4) + A.trs(B, K.bod(*K.povrch(1, 23, 0.4)), (0, 0.8, 0.8), 11.0, 4)
    d["Glow"] = ((0, 30.0, 1.0), gl)
    d["Nape"] = ((0, 32.0, -23.0), [M.sit(M.zrcadlo(krk), (-18, 15, -52), (18, 54, -4), 240, kuze, True, stin=vse),
                                    M.platy(cely, [(0, 39.0, -38.0, 44, 0.8), (0, 35.6, -31.0, 52, 0.9), (0, 32.0, -24.0, 62, 0.9)], 44, 4, B.platy, sloupcu=6, vyska=0.8, zapust=0.8),
                                    ] + [k for x, y, z, sm, l in ((5.6, 44, -29, (0.5, 1, 0.4), 7.5), (9.6, 40, -26, (1, 0.7, 0.4), 6.5)) for k in M.oba(M.osten(A.pruh(B, "krunyr", 0.3, 1), (x, y, z), sm, l, l * 0.75, stran=6, tloustka=0.7))])
    zob, _, _ = A.zobak(B, H, [(0, -0.35, -5.4, 2.35), (0, -0.55, -7.4, 1.75), (0, -1.6, -8.9, 0.95), (0, -3.3, -9.2, 0.18)], [(0, 0, 0, 1), (0, 0, 1, 1)], cil=(170, 20), pruh_z="lem")
    hl = [H.lebka(790)] + zob + H.nozdry() + skvrnky(B, H.f, (0, 0.5, 0.8), [((0.36, 1, -0.4), 1.0, 0.8), ((0.95, 0.35, 0.5), 1.0, 0.8)])
    # drevene rohy s listim a mechove oboci
    hl += H.roh([(3.0, 2.6, 1.6, 1.35), (5.2, 4.0, 3.0, 1.15), (7.4, 3.4, 3.6, 0.90), (8.6, 1.4, 2.4, 0.62), (8.9, -0.2, 0.4, 0)], 4, n=9, stran=7)
    hl += M.oba(M.trubka([(5.4, 4.0, 3.0, 0.75), (6.6, 5.8, 3.6, 0.55), (7.0, 7.6, 3.4, 0)], 5, 6, B.roh, spodek=False))
    for k, sm, l, b in (((6.7, 6.2, 3.6), (1, 0.6, 0.3), 2.8, 1.7), ((6.4, 5.4, 3.5), (-0.6, 1, 0.5), 2.6, 1.6)):
        hl += M.oba(A.list_(B, k, sm, l, b, lic=(0, 0.5, -1), n=5, stran=4))
    hl += M.oba(A.pero(A.pruh(B, "mech", 0.35, 0.9), (1.0, 2.2, -4.7), (1, 0.42, 0.42), 4.6, 1.9, lic=(-0.3, 1, -0.4), prohnuti=-0.06, tl=0.75, n=6, stran=6, spicka=0.15))
    hl += [A.koruna(B, (0, 3.6, 0.6), [(0, 0, 0, 1.0), (0.9, -0.1, 0.5, 0.75), (-0.9, -0.1, 0.5, 0.75), (0, 0.1, 1.1, 0.8)], 1.9, 150, "mech", 0.2, 0.95, spojeni=0.8)]
    d["Head"] = (H.bod(0, -2.0, 2.4), H.do(hl))
    vous = []
    for x, z, l, b in ((0, -6.6, 6.0, 2.4), (1.2, -6.0, 5.4, 2.2), (-1.2, -6.0, 5.4, 2.2), (2.1, -4.8, 4.6, 2.0), (-2.1, -4.8, 4.6, 2.0), (0.6, -4.8, 6.6, 2.3), (-0.6, -4.8, 6.6, 2.3)):
        vous.append(A.list_(B, (x, -3.0, z), (x * 0.10, -1, 0.10 - 0.02 * z), l, b, pruh_listi="mech", lic=(x * 0.3, 0.1, -1), prohnuti=0.12, od=0.15, po=0.95, n=6, stran=4))
    d["Beak"] = (H.bod(0, -2.0, -1.0), H.do([H.celist(180, 0.70)] + vous))
    d["Smile"] = (None, [H.do(H.usmev())])
    A.oci_do(d, H)
    for j, x, z, h, s, cil in (("F", 20.0, -14.0, 25.0, 5.2, 250), ("B", 20.0, 24.0, 25.0, 5.2, 250)):
        f, xt, zt = M.noha_sdf(x, z, h, s, False)
        n = M.noha(x, z, h, s, False, B, sv, cil, drap="skala")
        n += [A.polstar(f, (xt, y, zt + 1.0 + dz), (1, 0.15, -0.55), A.ovalek(a, b, 6), 1.3, lambda q, N: B.prechod("krunyr_max", 0.90 - 0.55 * q ** 1.5 + 0.12 * N[:, 1], 0.95)) for y, dz, a, b in ((21.0, 0, 5.0, 4.4), (13.4, 0, 4.0, 3.6))]
        d["Paw_%sR" % j] = ((x * 0.95, 26.0, z), n)
    kam = lambda t, w, P, N: B.prechod("skala", np.clip(0.42 + 0.35 * N[:, 1] + 0.15 * N[:, 0], 0, 1), 0.95)
    d["Tail"] = ((0, 26.0, 30.0), [M.ocas(B, [(0, 26.0, 24.0, 9.6), (0, 20.0, 35.0, 7.6), (0, 14.6, 45.0, 5.8), (0, 14.0, 54.0, 4.6), (0, 17.0, 60.0, 4.0)], 11, 9, hrbet=True)]
                 + [M.krystal(kam, (0, 17.6, 61.0), sm, l, b, stran=6) for sm, l, b in (((0, 1, 0.5), 12, 8.5), ((0.95, 0.5, 0.6), 10, 7.5), ((-0.95, 0.5, 0.6), 10, 7.5), ((0, -0.15, 1), 10, 8), ((0.7, -0.5, 0.3), 7, 7), ((-0.7, -0.5, 0.3), 7, 7))]
                 + [M.osten(A.pruh(B, "krunyr", 0.3, 1), (0, y, z), (0, 1, 0.5), l, l * 0.8, tloustka=0.6, stran=6) for y, z, l in ((26.4, 36.0, 8.0), (19.4, 46.5, 7.0), (17.6, 56.0, 5.6))])
    d["Tail_Glow"] = ((0, 26.0, 30.0), A.trs(B, (0, 21.6, 62.0), (0, 1, 0.3), 10.0, 3))
    return d


if __name__ == "__main__":
    A.spust("Mossback", paleta, {1: baby, 2: junior, 3: adult, 4: obr}, MERA, (0.42, 0.95, 0.10))
