"""Bloomtail (kvetinovy kralik): ctyri podoby, kazda s vlastni siluetou. Znak druhu je kvet a dlouhe usi.

  blender --background --factory-startup -t 4 --python tools/blender/peti_bloomtail.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

1 Baby   = kulaty kralicek, jedno ucho klopi, na hlave zavrene poupe, bledounce matovy
2 Junior = sedi vzprimene na zadnich, dlouhe usi nahoru, vetvicky misto ruzku, prvni kvet na ocase
3 Adult  = vysoky stihly zajic s nohama srnce, listovy limec a rozkvetle paruzky, usi sesle dozadu
4 Max    = lesni kral: vetvene parozi, plast z listu az k zemi, ocas z velkych kvetu
"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
import pomoc_c as P_
from mazlici import v

VEN = os.path.join(P_.KOREN, "bloomtail")
MERA = {1: 0.0640, 2: 0.0640, 3: 0.0620, 4: 0.0830}

MALINA = [(0, 0xFFC2DC), (0.3, 0xF76FA6), (0.65, 0xC02C6C), (1, 0x5A1038)]


def paleta():
    KREM = [(0, 0xCDB98A), (0.35, 0xF3DDB0), (0.7, 0xFFF1CF), (1, 0xFFFBEE)]
    return M.Paleta(
        os.path.join(VEN, "Bloomtail_paleta.png"),
        kuze={
            "baby": ([(0, 0xE4DCBC), (0.35, 0xFFF6E0), (0.7, 0xFFFDF4), (1, 0xFFFFFF)], [(0, 0x86D8B4), (0.25, 0xA0E8C8), (0.5, 0xBDF5DC), (0.75, 0xD0FAE6), (1, 0xE6FFF4)],
                     [(0, 0x54BC94), (0.4, 0x74D2AC), (0.8, 0x92E2C0), (1, 0xACEED2)], 0.03),
            "junior": (KREM, [(0, 0x3CA878), (0.25, 0x56C48E), (0.5, 0x72DAA2), (0.75, 0x8CE8B4), (1, 0xACF4CA)],
                       [(0, 0x14705A), (0.4, 0x1C8C70), (0.8, 0x2CA484), (1, 0x44B898)], 0.04),
            "adult": (KREM, [(0, 0x0E6654), (0.25, 0x18806A), (0.5, 0x249A80), (0.75, 0x38B092), (1, 0x5CC6A8)],
                      [(0, 0x0A3A34), (0.4, 0x0F4F45), (0.8, 0x146B57), (1, 0x208068)], 0.10),
            "max": ([(0, 0xB49A5C), (0.35, 0xE0CC90), (0.7, 0xF8E8BC), (1, 0xFFF6DC)], [(0, 0x0A3A2A), (0.25, 0x105038), (0.5, 0x186848), (0.75, 0x248058), (1, 0x3C9A6C)],
                    [(0, 0x24160E), (0.4, 0x402818), (0.8, 0x5C3C24), (1, 0x7A5234)], 0.10),
        },
        prechody={
            "list": [(0, 0x2F8341), (0.35, 0x55AE3C), (0.7, 0x86D544), (1, 0xC6F86A)],
            "list_tm": [(0, 0x0F4F45), (0.4, 0x168E60), (0.75, 0x3CB04C), (1, 0x86D544)],
            "list_zl": [(0, 0x55AE3C), (0.4, 0x9CCC38), (0.75, 0xE4DC4A), (1, 0xFFF08A)],
            "platek": [(0, 0xD8285E), (0.35, 0xF96086), (0.7, 0xFF8CAC), (1, 0xFFC4D6)],
            "platek_sv": [(0, 0xFF86B0), (0.4, 0xFFB4CC), (0.8, 0xFFDCE8), (1, 0xFFF4F8)],
            "drevo": [(0, 0x5A3622), (0.4, 0x8A5A38), (0.8, 0xB98654), (1, 0xDDB884)],
            "ucho_baby": [(0, 0xF8A6BC), (0.5, 0xFFC4D0), (1, 0xFFE0E4)],
            "ucho": [(0, 0x86D544), (0.5, 0xB3F25A), (1, 0xDCFFA0)],
            "stonek": [(0, 0x2F8341), (0.5, 0x55AE3C), (1, 0x86D544)],
        },
        plne={"tma": 0x5A1830, "bila": 0xFFFFFF, "nos": 0xF0688E, "tvar": 0xFF9DB8, "rasa": 0x173A34, "zar": 0xFF6FC4, "zluta": 0xFFD34D},
        oci=[P_.malba_oka((0.52, 0.60), MALINA, okraj=0x1E1420), P_.malba_oka((0.36, 0.74), [(0, 0xFFE2A0), (0.35, 0xFF9DB8), (0.7, 0xD83C78), (1, 0x5A1038)], 0.70, okraj=0x14201E),
             P_.malba_oka((0.30, 0.76), [(0, 0xFFFFC0), (0.4, 0xE8F85A), (0.8, 0x86D544), (1, 0x1E6A38)], 0.72, okraj=0x14100C)],
    )


PALETA = None


def listu(B, druh="list", od=0.0, po=1.0):
    """Barva listu: tmavsi okraj, svetla zilka uprostred."""
    return lambda t, s, lic, N: B.prechod(druh, od + (po - od) * t, 0.62 + 0.30 * (np.abs(s) < 0.01) + 0.14 * N[:, 1] - (0.0 if lic else 0.12))


def list_(B, kde, smer, normala, delka, sirka, druh="list", ohyb=-0.12, nt=4, **jak):
    return P_.pero(kde, smer, normala, delka, sirka, listu(B, druh), ohyb=ohyb, profil=P_.PROFIL_LISTU, zlom=0.22, tloustka=0.10, nt=nt, **jak)


def platku(B, druh="platek"):
    return lambda t, s, lic, N: B.prechod(druh, 0.08 + 0.9 * t, 0.78 + 0.16 * N[:, 1] - (0.0 if lic else 0.10))


def kvetina(B, kde, smer, r, druh="platek", **jak):
    return P_.kvet(kde, smer, r, platku(B, druh), lambda P, N: B.plna("zluta", len(P)), **jak)


def poupe(B, kde, smer, delka, sirka):
    """Zavrene poupe: kapka se stocenymi platky a kalichem ze ctyr listku."""
    k, n = v(*kde), M.norm(v(*smer))
    a = M.norm(np.cross(n, v(0.2, 0.31, 1))); b = np.cross(n, a)
    telo = M.trubka([(*(k + n * delka * t), sirka / 2 * r) for t, r in ((0, 0.45), (0.22, 0.95), (0.45, 1.0), (0.72, 0.66), (1, 0))], 8, 12,
                    lambda t, u, P, N: B.prechod("platek", 0.20 + 0.55 * t + 0.28 * (((u / (2 * np.pi) * 3 + t * 1.3) % 1) > 0.5), 0.80 + 0.18 * N[:, 1]), spodek=True)
    kalich = []
    for i in range(4):
        r = a * np.cos(i * np.pi / 2) + b * np.sin(i * np.pi / 2)
        kalich.append(P_.pero(k + r * sirka * 0.20 - n * 0.15, n * 0.42 + r, n - r, delka * 0.62, sirka * 0.62, listu(B), ohyb=0.45, profil=P_.PROFIL_LISTU, zlom=0.15, tloustka=0.12, nt=4))
    return [telo] + kalich


def vetev(B, body, n=6, stran=6, od=0.0, po=1.0):
    return M.trubka(body, n, stran, lambda t, b, P, N: B.prechod("drevo", od + (po - od) * t, 0.70 + 0.28 * N[:, 1]), spodek=False)


def ucho(B, body, normala, vnitrek="ucho", tmave=0.55, **jak):
    srst = lambda t, s, lic, N: B.kuze(0.58 + 0.18 * N[:, 1] + (0.05 if lic else 0), znak=(t - tmave) * 10)
    return P_.ucho(body, normala, srst, lambda u: B.prechod(vnitrek, 0.05 + 0.9 * u, 0.88), miska=0.40, tloustka=0.16, okraj=0.62, **jak)


def zoubky(B, H, y, r):
    c = M.paprsek(H.f, v(0, y, 0), v(0, 0, -1))[0]
    return [P_.kulicka(c + v(0.52 * r * s, -0.55 * r, 0.10 * r), (0.52 * r, 0.95 * r, 0.30 * r), lambda P, N: B.plna("bila", len(P)), dilku=8, kruhu=4) for s in (-1, 1)]


# ------------------------------------------------------------------ podoby

def baby():
    B = M.Barvy(PALETA, "baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0, lebka=((0, 0.35, 0.25), (5.35, 4.8, 4.85)), tvar=((3.0, -1.7, -1.0), (3.1, 2.8, 3.2)),
                                cumak=((0.7, -1.5, -3.6), (1.6, 1.25, 1.6)), spicka=((0, -1.0, -4.0), (1.2, 0.9, 0.9)),
                                celist=((0, -2.6, -3.5), (1.2, 0.62, 1.5)), brada=((0, -2.6, -2.4), (1.5, 0.8, 1.5)),
                                brisko=((0, -2.2, -5.0), (2.7, 1.6, 2.4)), oko=(v(2.45, 0.30, -1.0), v(0.36, 0.02, -1)), oko_mira=(1.66, 2.10)),
                (0, 10.4, -1.6), 1.16, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 5.0, 1.8), (5.0, 4.7, 5.4)), M.koule((0, 7.0, -0.4), (3.2, 2.6, 2.8))))
    sv = M.ton(4.5, 12)
    hrud = M.koule((0, 4.4, -4.0), (3.0, 3.2, 3.0))
    d = {}
    d["Body"] = ((0, 5.0, 1.4), [P_.sit(telo, 380, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-hrud(P)), stin=P_.okoli(telo, H.sdf))])
    hl = [H.lebka(700), P_.cumacek(H, -0.62, 0.46, lambda P, N: B.plna("nos", len(P)))] + H.tvare() + zoubky(B, H, -1.95, 0.42)
    # prave ucho stoji, leve se klopi pres hlavu do strany
    hl.append(ucho(B, [(1.9, 3.6, 0.6, 1.3), (2.6, 6.4, 0.9, 1.9), (3.3, 9.4, 1.3, 1.9), (3.8, 12.0, 1.9, 0)], (0.2, 0, -1), "ucho_baby", 0.72))
    hl.append(ucho(B, [(-1.9, 3.6, 0.6, 1.3), (-3.8, 6.6, 0.6, 1.8), (-6.6, 7.0, 0.0, 2.0), (-8.8, 4.0, -0.6, 1.6), (-9.6, 1.6, -0.9, 0)], (-0.25, 0.30, -1), "ucho_baby", 0.72, nt=10))
    # zavrene poupe se dvema listky
    hl.append(M.trubka([(0, 4.0, -1.0, 0.42), (0, 5.4, -1.2, 0.36), (0, 6.2, -1.3, 0.36)], 4, 6, lambda t, b, P, N: B.prechod("stonek", t), spodek=False))
    hl += poupe(B, (0, 6.0, -1.3), (0, 1, -0.10), 5.2, 3.8)
    hl += M.oba(list_(B, (0.1, 5.0, -1.2), (1, 0.45, -0.25), (0, 1, -0.4), 3.2, 1.9))
    d["Head"] = (H.bod(0, -2.6, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(110, 0.54)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.45, -1.55, 0.40, 0.50, 0.10, -0.95))
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, znak=(1.7 - P[:, 1]) * 4)
    d["Paw_FR"] = ((2.3, 3.2, -2.2), P_.noha(2.3, -2.6, 3.2, 0.92, False, kuze, 170))
    d["Paw_BR"] = ((3.4, 3.4, 3.2), P_.noha(3.6, 3.2, 3.6, 1.12, True, kuze, 190, chodidlo=1.45, stehno=1.05))
    f = M.zrcadlo(M.spoj(0.9, M.koule((0, 5.6, 7.8), 2.0), M.koule((1.0, 6.4, 8.4), 1.3), M.koule((0.9, 4.8, 8.6), 1.3), M.koule((0, 7.0, 8.0), 1.2)))
    d["Tail"] = ((0, 5.4, 6.4), [P_.sit(f, 180, lambda P, N, ao: B.kuze(0.62 + 0.2 * N[:, 1] - 0.2 * (1 - ao), brisko=np.full(len(P), 9.0)))])
    return d


def junior():
    B = M.Barvy(PALETA, "junior")
    H = M.Hlava(B, M.tvar_hlavy(0.1, lebka=((0, 0.3, 0.3), (4.8, 4.5, 4.6)), tvar=((2.6, -1.4, -1.0), (2.8, 2.6, 3.1)),
                                cumak=((0.7, -1.3, -3.9), (1.7, 1.35, 1.8)), spicka=((0, -0.8, -4.6), (1.25, 0.95, 1.0)), hrbolky=None,
                                celist=((0, -2.45, -3.9), (1.3, 0.68, 1.7)), brada=((0, -2.4, -2.5), (1.7, 0.9, 1.6)),
                                brisko=((0, -2.2, -5.4), (2.7, 1.8, 2.8)), oko=(v(2.20, 0.50, -1.0), v(0.40, 0.03, -1)), oko_mira=(1.48, 1.88), oko_natoceni=6),
                (0, 22.8, -3.6), 1.14, 2)
    telo = M.zrcadlo(M.spoj(4.0, M.koule((0, 7.4, 3.0), (6.3, 6.6, 6.6)), M.koule((0, 13.4, -0.6), (4.5, 6.0, 4.6)), M.koule((0, 18.0, -2.4), (3.1, 3.0, 3.0))))
    sv = M.ton(8, 24)
    hrud = M.koule((0, 10.4, -6.6), (3.9, 8.2, 4.4))
    d = {}
    tb = [P_.sit(telo, 520, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, brisko=-hrud(P)), stin=P_.okoli(telo, H.sdf))]
    # satek ze dvou rad listu
    tb += P_.limec(telo, (0, 17.4, -2.2), (0, -1, 0), (0, 36, 72, 108, 144, 180), 5.6, 4.2, listu(B, "list_tm"), pryc=0.85, ohyb=-0.25, zapust=0.6, nahoru=(0, 0, 1), profil=P_.PROFIL_LISTU, zlom=0.22, tloustka=0.10)
    tb += P_.limec(telo, (0, 18.6, -2.4), (0, -1, 0), (18, 54, 90, 126, 162), 4.4, 3.6, listu(B, "list"), pryc=1.1, ohyb=-0.28, zapust=0.6, nahoru=(0, 0, 1), profil=P_.PROFIL_LISTU, zlom=0.22, tloustka=0.10)
    d["Body"] = ((0, 9.0, 2.0), tb)
    hl = [H.lebka(700), P_.cumacek(H, -0.40, 0.50, lambda P, N: B.plna("nos", len(P)))] + H.tvare() + zoubky(B, H, -1.80, 0.46)
    hl += M.oba(ucho(B, [(1.6, 3.6, 1.0, 1.1), (2.6, 7.4, 1.6, 1.8), (3.7, 11.8, 2.2, 2.0), (4.9, 15.4, 3.4, 1.3), (5.8, 17.8, 4.8, 0)], (0.25, 0, -1), tmave=0.62, nt=9, ns=4))
    # vetvicky s pupeny misto ruzku
    vt = [vetev(B, [(2.6, 3.0, -1.2, 0.62), (3.9, 4.8, -1.8, 0.52), (4.7, 6.8, -2.0, 0.42), (5.9, 8.4, -1.8, 0.0)], 6),
          vetev(B, [(4.3, 5.6, -1.9, 0.42), (5.6, 6.2, -2.3, 0.34), (7.0, 6.4, -2.4, 0.0)], 5, 5, 0.3)]
    for k in vt:
        hl += M.oba(k)
    hl += M.oba(list_(B, (5.6, 8.0, -1.8), (0.9, 0.7, -0.2), (-0.2, 0.6, -1), 2.8, 1.8)) + M.oba(list_(B, (4.6, 6.8, -2.0), (-0.7, 0.8, -0.3), (0.2, 0.4, -1), 2.4, 1.5))
    hl += M.oba(P_.kulicka((7.1, 6.5, -2.4), 0.72, lambda P, N: B.prechod("platek", 0.45 + 0.4 * N[:, 1], 0.9), dilku=8, kruhu=5))
    d["Head"] = (H.bod(0, -2.8, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.7), H.do([H.celist(120, 0.58)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.6, -1.45, 0.42, 0.70, 0.105, -0.75))
    pon = lambda y: (lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02, znak=(y - P[:, 1]) * 3))
    d["Paw_FR"] = ((2.9, 11.0, -3.4), P_.noha(3.0, -4.4, 11.4, 1.02, False, pon(4.0), 210, tenka=0.95))
    d["Paw_BR"] = ((4.8, 6.6, 3.4), P_.noha(5.2, 4.6, 7.4, 1.50, True, pon(2.3), 260, stehno=1.18, chodidlo=1.80))
    # stonek s prvnim kvetem
    konec = v(-3.6, 15.0, 15.2)
    d["Tail"] = ((0, 6.0, 8.6), [M.trubka([(0, 6.0, 8.0, 0.85), (-0.4, 6.8, 11.4, 0.72), (-1.8, 10.0, 14.4, 0.62), (*konec, 0.55)], 9, 6, lambda t, b, P, N: B.prechod("stonek", t, 0.75 + 0.2 * N[:, 1]), spodek=False),
                                 list_(B, (-0.6, 7.6, 12.2), (0.9, 0.5, 0.6), (0, 1, -0.6), 5.0, 3.0), list_(B, (-1.4, 9.4, 13.9), (-1, 0.35, 0.3), (0, 1, -0.6), 4.6, 2.8, "list_tm")]
                 + kvetina(B, konec, (-0.25, 0.55, -0.85), 5.4, otevreni=0.72, pocet=6, jadro_r=0.32))
    return d


def adult():
    B = M.Barvy(PALETA, "adult")
    H = M.Hlava(B, M.tvar_hlavy(0.5, lebka=((0, 0.3, 0.4), (4.0, 3.8, 4.5)), tvar=((2.1, -1.1, -0.7), (2.4, 2.2, 3.3)),
                                cumak=((0.5, -1.0, -4.0), (1.7, 1.5, 2.5)), spicka=((0, -0.7, -5.6), (1.35, 1.1, 1.3)), prechod=1.6, hrbolky=None,
                                celist=((0, -2.2, -4.4), (1.35, 0.72, 2.2)), brada=((0, -2.2, -2.4), (1.9, 0.95, 2.0)),
                                brisko=((0, -2.2, -6.0), (2.6, 1.9, 3.8)), oboci=0.0,
                                oko=(v(1.85, 0.40, -1.0), v(0.40, 0.04, -1)), oko_mira=(1.38, 1.30), oko_natoceni=14, oko_obraz=1, oko_dilku=26,
                                lesky=((0.32, 0.30, 0.24, 12), (-0.30, -0.36, 0.12, 8))),
                (0, 47.4, -17.6), 1.36, 2, hrbet=lambda P, N: (P[:, 1] - 2.3 - 0.35 * P[:, 2]) * 2)
    trup = [M.koule((0, 24.6, -7.0), (5.6, 7.4, 6.8)), M.koule((0, 26.0, 2.6), (4.1, 4.6, 8.6)), M.koule((0, 26.0, 11.4), (5.2, 6.2, 6.6))]
    krk_b = [(0, 28.6, -8.6, 5.0), (0, 36.4, -12.6, 3.5), (0, 44.0, -15.0, 3.0)]
    krk = M.had(krk_b, 10)
    telo = M.zrcadlo(M.spoj(3.5, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(3.5, *trup, krk))
    sv = M.ton(22, 34)
    hrud = M.had([(0, 18, -15.0, 3.6), (0, 27.6, -15.6, 3.4), (0, 37.0, -17.4, 2.4), (0, 44.0, -19.0, 2.2)], 10)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, brisko=-hrud(P))
    vse = P_.okoli(cely, H.sdf)
    d = {}
    lst = dict(profil=P_.PROFIL_LISTU, zlom=0.22, tloustka=0.10, nt=4)
    tb = [P_.sit(telo, 590, kuze, stin=vse, jemnost=60)]
    # limec ze tri vrstev listu, spodni sirsi
    osa = v(0, -0.95, 0.30)
    for c, uhly, l, w, dr, pr in (((0, 31.0, -9.8), (0, 36, 72, 108, 144, 180), 11.0, 8.0, "list_tm", 0.62), ((0, 33.0, -10.9), (18, 54, 90, 126, 162), 9.4, 7.2, "list", 0.85), ((0, 35.0, -11.9), (0, 36, 72, 108, 144, 180), 7.4, 5.2, "list_zl", 1.15)):
        tb += P_.limec(cely, c, osa, uhly, l, w, listu(B, dr), pryc=pr, ohyb=-0.24, zapust=0.9, nahoru=(0, 0, 1), **lst)
    for z, l, w in ((3.0, 9.0, 5.6), (8.6, 9.6, 5.6), (13.6, 9.6, 5.2)):  # par listu na hrbete
        y = float(M.paprsek(cely, v(0, 25, z), v(0, 1, 0))[0][1])
        tb.append(list_(B, (0, y - 0.4, z), (0, 0.42, 1), (0, 1, -0.4), l, w, "list_tm"))
    d["Body"] = ((0, 25.4, 1.4), tb)
    d["Nape"] = ((0, 32.6, -10.8), [P_.sit(M.zrcadlo(krk), 270, kuze, stin=vse)])
    hl = [H.lebka(770), P_.cumacek(H, -0.10, 0.56, lambda P, N: B.plna("nos", len(P)))]
    hl += M.oba(ucho(B, [(2.3, 2.6, 1.6, 1.0), (4.2, 4.0, 4.4, 1.7), (6.4, 4.4, 8.2, 1.9), (8.4, 3.4, 12.2, 1.2), (9.4, 1.8, 15.0, 0)], (0.75, 0.65, -0.35), tmave=0.45, nt=8, ns=4))
    # rozkvetle paruzky
    kus = [vetev(B, [(1.8, 3.2, -0.6, 0.72), (3.2, 5.8, -0.6, 0.62), (5.4, 8.2, 0.2, 0.52), (6.4, 11.4, 0.4, 0.42), (5.6, 14.4, -0.4, 0.30)], 9),
           vetev(B, [(3.0, 5.5, -0.6, 0.48), (3.0, 7.6, -2.2, 0.38), (2.6, 9.4, -3.4, 0.28)], 5, 5, 0.2),
           vetev(B, [(5.2, 8.0, 0.2, 0.48), (7.8, 8.8, 0.2, 0.38), (9.8, 10.4, -0.2, 0.28)], 5, 5, 0.3)]
    kus += kvetina(B, (5.5, 14.5, -0.5), (0.1, 0.65, -0.8), 2.8, otevreni=0.70) + kvetina(B, (9.9, 10.5, -0.3), (0.6, 0.5, -0.8), 2.5, "platek_sv", otevreni=0.70) + kvetina(B, (2.6, 9.5, -3.5), (-0.1, 0.5, -0.9), 2.0, "platek_sv", otevreni=0.70)
    kus += [list_(B, (6.3, 11.0, 0.4), (1, 0.4, -0.1), (0, 0.6, -1), 2.8, 1.7), list_(B, (4.2, 7.2, -0.2), (-0.7, 0.8, -0.2), (0, 0.4, -1), 2.6, 1.6, "list_tm")]
    for k in kus:
        hl += M.oba(k)
    for y, l in ((-0.4, 3.6), (-1.8, 3.2)):
        hl += M.oba(P_.pero((3.4, y, 0.2), (0.75, 0.05 + 0.12 * y, 1), (1, 0.1, -0.5), l, 1.8, lambda t, s, lic, N: B.kuze(0.55 + 0.25 * t + 0.08 * N[:, 1])))
    for s in (-1, 1):  # jemna linka vicka
        hl.append(M.cara(H.f_oko, M.paprsek(H.f, np.array([(0.80 * s, 1.35, -1.0), (1.7 * s, 1.85, -1.0), (2.9 * s, 1.70, -0.6)]), v(0.36 * s, 0, -1), 14), 0.22, B.jedna("rasa"), n=7, stran=4, ven=0.12))
    d["Head"] = (H.bod(0, -1.8, 2.0), H.do(hl))
    d["Beak"] = (H.bod(0, -1.8, -0.9), H.do([H.celist(150, 0.62)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.35, -1.45, 0.26, 0.45, 0.095, -0.50))
    pon = lambda y: (lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02, znak=(y - P[:, 1]) * 2))
    d["Paw_FR"] = ((4.0, 23.6, -7.6), P_.noha(4.1, -7.8, 23.4, 1.20, False, pon(8.6), 260, tenka=0.82, stehno=0.95))
    d["Paw_BR"] = ((4.6, 24.0, 11.4), P_.noha(4.8, 11.0, 23.8, 1.56, True, pon(9.4), 280, tenka=0.76, stehno=1.06, chodidlo=1.55))
    konec = v(5.6, 41.0, 31.0)
    d["Tail"] = ((0, 26.6, 16.6), [M.trubka([(0, 26.6, 15.4, 1.5), (0.4, 26.6, 21.0, 1.15), (1.8, 30.0, 27.0, 0.95), (4.0, 35.4, 30.4, 0.85), (*konec, 0.75)], 10, 6, lambda t, b, P, N: B.prechod("stonek", t, 0.75 + 0.2 * N[:, 1]), spodek=False),
                                   list_(B, (0.6, 27.2, 22.4), (-1, 0.45, 0.7), (0, 1, -0.6), 8.0, 4.4), list_(B, (2.2, 31.2, 28.0), (1, 0.3, 0.5), (0, 1, -0.6), 7.4, 4.2, "list_tm"), list_(B, (3.8, 35.0, 30.2), (-1, 0.5, 0.1), (0, 0.7, -1), 6.4, 3.8, "list_zl")]
                 + kvetina(B, konec, (0.30, 0.50, -0.80), 9.0, otevreni=0.74, pocet=7, vrstvy=2, jadro_r=0.28))
    return d


def lesni_kral():
    B = M.Barvy(PALETA, "max")
    H = M.Hlava(B, M.tvar_hlavy(0.8, lebka=((0, 0.3, 0.4), (4.4, 4.0, 4.7)), tvar=((2.5, -1.2, -0.7), (2.7, 2.6, 3.4)),
                                cumak=((0.6, -1.0, -4.2), (2.2, 1.8, 2.8)), spicka=((0, -0.6, -6.2), (1.8, 1.35, 1.5)), prechod=1.8, hrbolky=None,
                                celist=((0, -2.5, -4.6), (1.8, 0.95, 2.6)), brada=((0, -2.7, -2.4), (2.5, 1.2, 2.3)),
                                brisko=((0, -2.3, -6.6), (3.1, 2.3, 4.0)), oboci=0.45, oboci_kde=(2.4, 2.15, -3.0), oboci_sklon=4,
                                oko=(v(2.05, 0.45, -1.2), v(0.42, 0.04, -1)), oko_mira=(1.52, 1.40), oko_natoceni=8, oko_obraz=2, oko_dilku=26,
                                lesky=((0.32, 0.26, 0.21, 12), (-0.30, -0.34, 0.11, 8))),
                (0, 66.0, -31.0), 2.35, -2, hrbet=lambda P, N: (P[:, 1] - 3.0 - 0.45 * P[:, 2]) * 2)
    trup = [M.koule((0, 40.0, -11.0), (14.0, 16.0, 14.6)), M.koule((0, 40.0, 5.0), (11.0, 11.4, 16)), M.koule((0, 39.0, 19.0), (12.0, 13.0, 12.6))]
    krk_b = [(0, 47.0, -14.6, 12.0), (0, 55.6, -21.0, 9.2), (0, 62.0, -25.6, 7.8)]
    krk = M.had(krk_b, 9)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(32, 48)
    hrud = M.had([(0, 26, -26, 7.0), (0, 42, -30, 8.4), (0, 58, -33, 5.6)], 8)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.10, brisko=-hrud(P) * 0.6)
    vse = P_.okoli(cely, H.sdf)
    zar = lambda t, s, lic, N: B.plna("zar", len(t))
    lst = dict(profil=P_.PROFIL_LISTU, zlom=0.22, tloustka=0.10, nt=4)
    d = {}
    tb = [P_.sit(telo, 380, kuze, stin=vse)]
    # plast: rady listu pres hrbet, po stranach visi dolu
    for z, uhly, l, w, dr in ((21.0, (0, 34, 68, 98), 24, 14.5, "list_tm"), (12.0, (17, 51, 85), 23, 14.0, "list"), (4.0, (0, 34, 68, 100), 21, 13.5, "list_tm"), (-3.5, (17, 51, 85), 18, 12.5, "list")):
        for u in uhly:
            a = np.radians(u)
            r = v(np.sin(a), np.cos(a), 0)
            kde = M.paprsek(cely, v(0, 40, z), r)[0] - r * 1.2
            sm = v(0, 0, 1) * (1 - 0.45 * np.sin(a)) + v(np.cos(a), -np.sin(a), 0) * np.sin(a) * 1.05 + r * 0.34
            k = P_.pero(kde, sm, r, l * (1 + 0.16 * np.sin(a)), w, listu(B, dr), ohyb=-0.16, **lst)
            tb += [k] if u == 0 else M.oba(k)
    osa = v(0, -0.90, 0.42)
    for c, uhly, l, w, dr, pr in (((0, 49.0, -16.0), (0, 34, 68, 102, 136, 168), 19, 12.0, "list_tm", 0.70), ((0, 53.0, -19.2), (17, 51, 85, 119, 152), 16, 10.6, "list_zl", 0.95)):
        tb += P_.limec(cely, c, osa, uhly, l, w, listu(B, dr), pryc=pr, ohyb=-0.22, zapust=1.6, nahoru=(0, 0.3, 1), **lst)
    d["Body"] = ((0, 40.0, 2.0), tb)
    nb = [P_.sit(M.zrcadlo(krk), 170, kuze, stin=vse)]
    nb += P_.limec(cely, (0, 60.0, -24.2), (0, -0.62, 0.8), (0, 36, 72, 106), 17, 9.6, listu(B, "list"), pryc=0.75, ohyb=-0.20, zapust=1.6, nahoru=(0, 1, 0.3), **lst)
    d["Nape"] = ((0, 50.0, -17.4), nb)
    hl = [H.lebka(710), P_.cumacek(H, 0.10, 0.72, lambda P, N: B.plna("nos", len(P)))]
    hl += M.oba(ucho(B, [(3.0, 1.9, 1.4, 1.0), (5.6, 2.2, 3.2, 1.7), (8.8, 1.4, 5.4, 2.0), (11.6, -0.8, 7.6, 1.3), (12.8, -3.2, 8.8, 0)], (0.35, 0.55, -1), tmave=0.45, nt=8, ns=4))
    vous = [list_(B, (0, -2.9, -4.4), (0, -1, -0.25), (0, 0.2, -1), 5.4, 2.8, "list"), *M.oba(list_(B, (1.2, -2.8, -3.8), (0.45, -1, -0.1), (0.3, 0.2, -1), 4.4, 2.5, "list_tm"))]  # vous z listu jde s celisti
    # parozi: kmen do stran a vzhuru, z nej vyhony, na koncich kvety
    A = [[(1.7, 3.3, 0.0, 1.05), (4.2, 5.4, 0.8, 0.98), (7.6, 7.0, 1.4, 0.88), (10.2, 10.2, 1.2, 0.74), (10.8, 14.2, 0.2, 0.58), (9.4, 17.8, -1.4, 0.36)],
         [(3.6, 5.0, 0.6, 0.80), (3.6, 8.0, -0.8, 0.66), (4.6, 11.0, -2.0, 0.48), (4.2, 13.6, -3.2, 0.30)],
         [(7.2, 6.8, 1.3, 0.78), (10.8, 6.8, 0.8, 0.62), (14.0, 8.4, 0.0, 0.46), (15.8, 11.2, -0.8, 0.30)],
         [(10.3, 10.6, 1.2, 0.62), (13.0, 12.8, 1.4, 0.46), (14.8, 16.0, 1.0, 0.30)],
         [(10.0, 9.6, 1.2, 0.60), (8.0, 11.6, 1.8, 0.44), (7.4, 14.2, 2.0, 0.28)]]
    for i, body in enumerate(A):
        hl += M.oba(vetev(B, body, 8 if i == 0 else 5, 6 if i == 0 else 4, 0.0 if i == 0 else 0.25))
    zl = []
    for (kde, sm, r, co) in (((9.4, 17.9, -1.5), (-0.1, 0.65, -0.8), 3.1, "zar"), ((4.2, 13.7, -3.3), (-0.1, 0.55, -0.8), 2.5, "platek"), ((15.9, 11.3, -0.9), (0.6, 0.45, -0.8), 2.9, "zar"), ((14.9, 16.1, 1.0), (0.4, 0.7, -0.7), 2.5, "platek"), ((7.4, 14.3, 2.0), (-0.2, 0.8, -0.6), 2.2, "platek_sv")):
        k = P_.kvet(kde, sm, r, zar if co == "zar" else platku(B, co), None if co == "zar" else (lambda P, N: B.plna("zluta", len(P))), otevreni=0.68)
        if co == "zar":
            hl += M.oba(P_.kulicka(v(*kde) + M.norm(v(*sm)) * r * 0.16, r * 0.30, lambda P, N: B.plna("zluta", len(P)), dilku=7, kruhu=4))
        for x in k:
            (zl if co == "zar" else hl).extend(M.oba(x))
    for kde, sm, dr in (((10.8, 13.6, 0.4), (1, 0.4, -0.2), "list"), ((5.6, 6.2, 1.0), (0.3, -1, -0.3), "list_tm"), ((12.6, 7.4, 0.4), (0.3, -1, -0.2), "list_zl"), ((4.4, 10.6, -1.8), (-1, 0.4, -0.2), "list")):
        hl += M.oba(list_(B, kde, sm, (0, 0.3, -1), 3.6, 2.0, dr))
    d["Head"] = (H.bod(0, -2.0, 2.2), H.do(hl))
    d["Head_Glow"] = (H.bod(0, -2.0, 2.2), H.do(zl))
    d["Beak"] = (H.bod(0, -1.9, -1.0), H.do([H.celist(160, 0.66)] + vous))
    P_.tvar_do(d, H, P_.usmev(H, 1.8, -1.55, 0.28, 0.45, 0.11, -0.45))

    for j, x, z, zadni in (("F", 11.2, -12.0, False), ("B", 11.0, 18.6, True)):
        k = P_.noha(x, z, 34.0, 3.4, zadni, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, znak=(12 - P[:, 1]) * 0.8), 228, None, tenka=0.92, chodidlo=1.35 if zadni else 1.0)
        f, xt, _ = P_.noha_sdf(x, z, 34.0, 3.4, zadni, tenka=0.92, chodidlo=1.35 if zadni else 1.0)
        # listove manzety nad tlapami
        k += [P_.pero(M.paprsek(f, v(xt, 14.5, z + (4 if zadni else 1)), r)[0] - r * 0.8, v(0, -1, 0) + r * 0.75, r, 9.0, 6.0, listu(B, "list"), ohyb=-0.15, **lst)
              for r in (v(np.sin(a), 0, np.cos(a)) for a in np.radians((0, 72, 144, 216, 288)))]
        d["Paw_%sR" % j] = ((x * 0.96, 34.0, z), k)
    # ocas: tri velke kvety na silnem stonku
    st = lambda body, n=8, s=7: M.trubka(body, n, s, lambda t, b, P, N: B.prechod("stonek", t, 0.72 + 0.22 * N[:, 1]), spodek=False)
    k1, k2, k3 = v(0, 78, 60), v(-19, 60, 58), v(19, 58, 56)
    tl = [st([(0, 41, 27, 4.2), (0, 42, 38, 3.4), (0, 52, 50, 2.8), (0, 66, 57, 2.4), (*k1, 2.0)], 9, 6), st([(0, 45.5, 43.4, 2.2), (-7, 48.6, 52, 1.9), (-14, 53.6, 57, 1.6), (*k2, 1.4)], 7, 5), st([(0, 44.6, 42, 2.2), (7, 46.4, 50, 1.9), (14, 51.0, 55, 1.6), (*k3, 1.4)], 7, 5)]
    tl += [list_(B, (0, 43, 40), (sx, 0.3, 0.8), (0, 1, -0.6), 19, 10, dr_) for sx, dr_ in ((-0.9, "list"), (0.9, "list_tm"))] + [list_(B, (0, 60, 54.5), (sx, 0.45, 0.4), (0, 0.8, -1), 15, 8, dr_) for sx, dr_ in ((-1, "list_zl"), (1, "list"))]
    smery = ((k1, (0, 0.45, -0.75), 17.5), (k2, (-0.55, 0.40, -0.70), 13), (k3, (0.55, 0.40, -0.70), 13))
    gl = []
    for c, sm, r in smery:
        tl += kvetina(B, c, sm, r, otevreni=0.80, pocet=7, jadro_r=0.24, sirka=0.86)
        gl += P_.kvet(c + M.norm(v(*sm)) * r * 0.10, sm, r * 0.62, zar, None, otevreni=0.62, pocet=5, natoceni=20)
    d["Tail"] = ((0, 41.0, 29.0), tl)
    d["Tail_Glow"] = ((0, 41.0, 29.0), gl)
    return d


if __name__ == "__main__":
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PALETA = paleta()
    P_.spust("Bloomtail", VEN, PALETA, {1: baby, 2: junior, 3: adult, 4: lesni_kral}, MERA)
