"""Voltail (blesk): ctyri podoby, kazda s vlastni siluetou. Znak druhu je klikaty blesk.

  blender --background --factory-startup -t 4 --python tools/blender/peti_voltail.py -- [bez-exportu] [faze=1,3] [snimky=vse|rada|...]

1 Baby   = usate kote, sama hlava, citronove s fialovymi ponozkami, na ocasku jiskra
2 Junior = rozverne mlade se zadkem nahoru, zlate, obri ocas ve tvaru blesku
3 Adult  = dlouha nizka selma ve stihu, jantarova s fialovym hrbetem, usi a ploutve sesle dozadu
4 Max    = vladce bourky, tmave fialovy se zlatymi blesky, kridla a hriva z blesku, obri ocas
"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mazlici as M
import pomoc_c as P_
from mazlici import v

VEN = os.path.join(P_.KOREN, "voltail")
MERA = {1: 0.0670, 2: 0.0690, 3: 0.0940, 4: 0.0860}

FIALKY = [(0, 0xE9A6FF), (0.3, 0xA45BE8), (0.65, 0x5E2BB0), (1, 0x2A1158)]
ELEKTRO = [(0, 0xFFF9A8), (0.35, 0xFFD93A), (0.7, 0xFF9A1E), (1, 0x8A2E10)]


def paleta():
    KREM = [(0, 0xD9B27C), (0.35, 0xF6DDA0), (0.7, 0xFFF4D6), (1, 0xFFFCF0)]
    return M.Paleta(
        os.path.join(VEN, "Voltail_paleta.png"),
        kuze={
            "baby": ([(0, 0xE8CFA0), (0.35, 0xFFF0CC), (0.7, 0xFFFAEA), (1, 0xFFFFFF)], [(0, 0xE8AE3C), (0.25, 0xF6C94E), (0.5, 0xFFDF70), (0.75, 0xFFEB94), (1, 0xFFF4BC)],
                     [(0, 0x6E4BB4), (0.4, 0x8E68D2), (0.8, 0xA784E6), (1, 0xC0A2F4)], 0.03),
            "junior": (KREM, [(0, 0xD27A08), (0.25, 0xF09A10), (0.5, 0xFFB81E), (0.75, 0xFFCB34), (1, 0xFFDC5C)],
                       [(0, 0x3C2080), (0.4, 0x5632A2), (0.8, 0x6E46C0), (1, 0x8A62D8)], 0.03),
            "adult": (KREM, [(0, 0xB04A06), (0.25, 0xD86A08), (0.5, 0xF68A12), (0.75, 0xFFA024), (1, 0xFFB644)],
                      [(0, 0x1E1046), (0.4, 0x382068), (0.8, 0x4E2E8C), (1, 0x6A44B0)], 0.10),
            "max": ([(0, 0x9A80C8), (0.35, 0xC8B0EC), (0.7, 0xE8D8FF), (1, 0xF8F0FF)], [(0, 0x1C0E42), (0.25, 0x301A66), (0.5, 0x46288C), (0.75, 0x5A38A8), (1, 0x7450C8)],
                    [(0, 0x0C0624), (0.4, 0x180C3A), (0.8, 0x261452), (1, 0x38206E)], 0.12),
        },
        prechody={
            "blesk": [(0, 0xF07C10), (0.3, 0xFF9E1C), (0.6, 0xFFC62A), (0.85, 0xFFE24E), (1, 0xFFF7A8)],
            "obrys": [(0, 0x5632A2), (0.5, 0x46288C), (1, 0x382068)],
            "ucho_baby": [(0, 0xE49AD6), (0.5, 0xF4BCE4), (1, 0xFFDDF2)],
            "ucho": [(0, 0x38205F), (0.5, 0x6A42B8), (1, 0xA682E8)],
            "ucho_max": [(0, 0xE87A10), (0.5, 0xFFB422), (1, 0xFFE578)],
            "zlato": [(0, 0xD06408), (0.35, 0xF59A14), (0.7, 0xFFCB2E), (1, 0xFFF08A)],
            "hriva": [(0, 0x38206E), (0.35, 0x5E38A8), (0.65, 0xE88A1C), (0.85, 0xFFC62A), (1, 0xFFF3A0)],
            "drap": [(0, 0xE8D0A0), (0.5, 0xFFF4D6), (1, 0xFFFCF0)],
        },
        plne={"tma": 0x3A1038, "bila": 0xFFFFFF, "nos": 0x3C1C5C, "tvar": 0xFFB26A, "rasa": 0x2C1450, "zar": 0xFFF64A, "jazyk": 0xF07A9A},
        oci=[P_.malba_oka((0.52, 0.60), FIALKY), P_.malba_oka((0.20, 0.80), ELEKTRO, 0.62), P_.malba_oka((0.16, 0.80), [(0, 0xFFFFD0), (0.4, 0xFFF64A), (0.8, 0xFFB81E), (1, 0xC05A10)], 0.70)],
    )


PALETA = None


def barvy_blesku(B, stred="blesk", okraj="obrys", od=0.0, po=1.0):
    return lambda t: B.prechod(stred, od + (po - od) * np.asarray(t), 0.95), lambda t: B.prechod(okraj, t, 0.8)


def usi(B, body, normala, vnitrek, spicka=0.62, **jak):
    """Kocici usi: srst, fialova spicka a barevny vnitrek."""
    srst = lambda t, s, lic, N: B.kuze(0.62 + 0.18 * N[:, 1] + (0.06 if lic else -0.04), znak=(t - spicka - 0.05 * np.abs(s)) * 14)
    return M.oba(P_.ucho(body, normala, srst, lambda u: B.prechod(vnitrek, 0.05 + 0.9 * u, 0.9), **jak))


def chomace(B, *rady, svetlost=0.72, znak=None, brisko=None, **jak):
    """Chomac srsti v barve kuze; rady = (kde, smer, normala, delka, sirka)."""
    n = lambda x, k: None if x is None else np.full(k, float(x))
    od, po = (0.24, 0.62) if brisko else (svetlost - 0.16, 0.26)  # svetla srst ma u korene stin, jinak splyne
    barva = lambda t, s, lic, N: B.kuze(od + po * t - 0.10 * np.abs(s) * (1 - t) + 0.08 * N[:, 1], brisko=n(brisko, len(t)), znak=n(znak, len(t)))
    return [P_.pero(a, b, c, d, e, barva, **jak) for a, b, c, d, e in rady]


def svetla_srst(B):
    return lambda t, s, lic, N: B.kuze(0.24 + 0.62 * t - 0.10 * np.abs(s) * (1 - t) + 0.08 * N[:, 1], brisko=np.full(len(t), 9.0))


# ------------------------------------------------------------------ podoby

def baby():
    B = M.Barvy(PALETA, "baby")
    H = M.Hlava(B, M.tvar_hlavy(0.0, lebka=((0, 0.2, 0.2), (5.7, 4.7, 4.8)), tvar=((3.0, -1.6, -0.9), (3.1, 2.7, 3.2)),
                                cumak=((0, -1.5, -3.4), (2.1, 1.35, 1.8)), spicka=((0, -1.25, -4.4), (1.25, 0.8, 0.9)),
                                celist=((0, -2.5, -3.7), (1.25, 0.65, 1.6)), brada=((0, -2.5, -2.4), (1.5, 0.8, 1.5)),
                                brisko=((0, -2.1, -5.0), (2.9, 1.65, 2.4)), oko=(v(2.35, 0.25, -1.0), v(0.32, 0.02, -1)), oko_mira=(1.78, 2.20)),
                (0, 10.6, -1.4), 1.16, 0)
    telo = M.zrcadlo(M.spoj(2.5, M.koule((0, 4.4, 1.4), (3.9, 3.8, 4.5)), M.koule((0, 6.6, 0.0), (2.9, 2.6, 2.8))))
    sv = M.ton(4.5, 12)
    hrud = M.koule((0, 4.6, -3.0), (2.6, 3.0, 2.6))
    d = {}
    tb = [P_.sit(telo, 330, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-hrud(P)), stin=P_.okoli(telo, H.sdf))]
    tb += chomace(B, ((0, 5.6, -2.5), (0, -1, -0.62), (0, 0.3, -1), 3.0, 2.8), brisko=9)
    tb += M.oba(chomace(B, ((1.3, 5.6, -2.3), (0.35, -1, -0.55), (0.3, 0.3, -1), 2.5, 2.2), brisko=9)[0])
    d["Body"] = ((0, 4.6, 1.2), tb)
    hl = [H.lebka(640), P_.cumacek(H, -0.72, 0.52, lambda P, N: B.plna("nos", len(P)))]
    hl += usi(B, [(3.0, 2.6, 0.9, 2.1), (4.3, 5.0, 1.0, 2.5), (5.7, 7.6, 1.2, 1.7), (7.0, 10.2, 1.4, 0)], (0.30, 0.05, -1), "ucho_baby")
    # klikata patka na cele: blesk je znak druhu
    st, ok = barvy_blesku(B, od=0.15)
    hl.append(P_.blesk(P_.klik((0.5, 3.6, -2.0), (1, 0, 0), (0, 1, -0.10), [(3.0, -30), (1.7, 62), (3.6, -26)]), [1.05, 1.1, 0.95, 0], (0, 0.1, -1), st, ok, 0.5))
    for y, l in ((-1.0, 2.6), (-2.2, 2.2)):
        hl += M.oba(chomace(B, ((4.6, y, -0.4), (1, 0.05 - 0.16 * l * (y < -2), 0.35), (0.35, 0, -1), l, 1.7), svetlost=0.85)[0])
    d["Head"] = (H.bod(0, -2.6, 1.2), H.do(hl))
    d["Beak"] = (H.bod(0, -2.0, -0.6), H.do([H.celist(110, 0.54)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.55, -1.62, 0.42, 0.55, 0.10, -1.05))
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, znak=(2.2 - P[:, 1]) * 5)
    d["Paw_FR"] = ((2.3, 3.4, -1.7), P_.noha(2.4, -1.9, 3.6, 0.95, False, kuze, 170))
    d["Paw_BR"] = ((2.9, 3.0, 3.6), P_.noha(3.0, 3.6, 3.2, 1.0, True, kuze, 170))
    oc = [(0, 4.2, 4.8, 1.15), (-1.6, 4.2, 7.6, 1.05), (-5.4, 4.8, 9.0, 0.95), (-8.8, 7.2, 8.0, 0.85), (-10.2, 10.0, 6.8, 0.5)]
    d["Tail"] = ((0, 4.2, 5.2), [M.trubka(oc, 10, 8, lambda t, b, P, N: B.kuze(0.55 + 0.16 * N[:, 1], znak=(t - 0.62) * 12), spodek=False)])
    d["Tail_Glow"] = ((0, 4.2, 5.2), [P_.hvezda((-10.5, 12.6, 6.5), (-0.35, 0.1, -1), 3.4, 1.15, 0.95, B.jedna("zar"))])
    return d


def junior():
    B = M.Barvy(PALETA, "junior")
    H = M.Hlava(B, M.tvar_hlavy(0.1, lebka=((0, 0.3, 0.3), (5.0, 4.4, 4.6)), tvar=((2.7, -1.3, -0.9), (2.9, 2.5, 3.1)),
                                cumak=((0, -1.3, -3.6), (2.2, 1.5, 2.3)), spicka=((0, -1.0, -5.2), (1.5, 0.95, 1.1)),
                                celist=((0, -2.35, -4.2), (1.45, 0.72, 2.0)), brada=((0, -2.4, -2.5), (1.8, 0.95, 1.7)),
                                hrbolky=None, brisko=((0, -2.3, -5.8), (2.9, 1.75, 3.1)),
                                oko=(v(2.2, 0.55, -1.0), v(0.40, 0.04, -1)), oko_mira=(1.52, 1.80), oko_natoceni=8),
                (0, 17.6, -8.6), 1.10, 6, hrbet=lambda P, N: (P[:, 1] - 1.3 + 0.9 * np.abs(P[:, 2] + 2.5) * (P[:, 2] < -2.5) - 0.28 * P[:, 2] + 0.9 * np.abs(((P[:, 0] / 2.6) % 1) - 0.5)) * 3)
    telo = M.zrcadlo(M.spoj(3.5, M.koule((0, 9.4, -4.2), (4.5, 4.7, 4.4)), M.koule((0, 11.6, 5.4), (4.7, 4.9, 5.2)), M.koule((0, 10.4, 0.4), (3.7, 3.7, 5.0)), M.koule((0, 13.2, -6.6), (3.1, 3.2, 3.0))))
    sv = M.ton(8, 22)
    hrud = M.koule((0, 9.0, -8.6), (3.2, 5.0, 3.4))
    vlna = lambda z: 1.7 * (2 * np.abs(((z / 5.2) % 1) - 0.5) * 2 - 1)
    hrbet = lambda P: np.maximum(np.where(P[:, 1] > 11.5, 1.6 - np.abs(P[:, 0] - vlna(P[:, 2])), -9.0), P[:, 2] - 3.6 + 1.6 * np.abs(((P[:, 1] / 3.6) % 1) - 0.5) * 2)
    d = {}
    tb = [P_.sit(telo, 900, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, brisko=-hrud(P), znak=hrbet(P) * 2), stin=P_.okoli(telo, H.sdf), jemnost=64)]
    # fialovy klikaty pruh pres hrbet
    d["Body"] = ((0, 10.8, 0.6), tb)
    hl = [H.lebka(740), P_.cumacek(H, -0.42, 0.56, lambda P, N: B.plna("nos", len(P)))]
    # obri usi do stran, ruzne: prave stoji, leve ma ohnutou spicku
    srst = lambda t, s, lic, N: B.kuze(0.60 + 0.18 * N[:, 1], znak=(t - 0.60 - 0.05 * np.abs(s)) * 14)
    vn = lambda u: B.prechod("ucho", 0.1 + 0.9 * u, 0.9)
    hl.append(P_.ucho([(2.7, 2.6, 1.0, 2.0), (4.4, 6.0, 1.5, 2.5), (6.0, 9.6, 2.2, 1.7), (7.2, 13.0, 3.2, 0)], (0.35, 0.05, -1), srst, vn))
    hl.append(P_.ucho([(-2.7, 2.6, 1.0, 2.0), (-5.2, 5.4, 1.4, 2.5), (-8.2, 7.4, 1.4, 1.9), (-11.4, 6.4, 0.2, 0)], (-0.30, 0.25, -1), srst, vn))
    st, ok = barvy_blesku(B, od=0.1)
    hl.append(P_.blesk(P_.klik((0.7, 3.4, -1.6), (1, 0, 0), (0, 1, 0.25), [(3.2, -34), (2.0, 60), (3.4, -30), (1.6, 60), (3.0, -20)]), [1.2, 1.25, 1.1, 0.95, 0.75, 0], (0, 0.1, -1), st, ok, 0.5))
    for y, l, w in ((-0.4, 4.2, 2.3), (-1.9, 3.4, 2.0)):
        hl += M.oba(chomace(B, ((3.9, y, 0.4), (1, 0.12 + 0.12 * y, 0.65), (0.6, 0, -1), l, w), svetlost=0.80)[0])
    d["Head"] = (H.bod(0, -2.8, 1.6), H.do(hl))
    zoubek = [M.trubka([(1.0 * s, -1.75, -4.6, 0.30), (1.05 * s, -1.15, -4.95, 0.22), (1.05 * s, -0.8, -5.05, 0)], 4, 5, B.pas("drap", 0.5, 1), spodek=False) for s in (1,)]
    d["Beak"] = (H.bod(0, -2.0, -0.8), H.do([H.celist(130, 0.58)] + zoubek))
    P_.tvar_do(d, H, P_.usmev(H, 1.9, -1.55, 0.42, 0.85, 0.11, -0.80))
    kuze = lambda y: (lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02, znak=np.maximum((y + 0.5 * np.sin(P[:, 2] * 2.2) - P[:, 1]) * 5, hrbet(P) * 2)))
    d["Paw_FR"] = ((3.2, 8.4, -5.4), P_.noha(3.4, -5.6, 8.0, 1.16, False, kuze(4.4), 230))
    d["Paw_BR"] = ((3.6, 9.6, 6.0), P_.noha(3.9, 6.2, 10.0, 1.30, True, kuze(5.0), 260))
    # ocas = vztyceny blesk vetsi nez telo
    oc = [(0, 13.2, 8.4, 2.0), (0, 14.4, 11.4, 1.7), (0, 17.4, 13.4, 1.4), (0, 21.0, 13.8, 1.1)]
    st, ok = barvy_blesku(B, od=0.05)
    U, V = (1, 0, -0.25), (0, 1, 0.16)
    uz = P_.klik((0, 19.4, 13.6), U, V, [(5.0, -30), (3.4, 52), (6.0, -30), (3.4, 52), (8.4, -24)])
    vedl = P_.klik(uz[2], U, V, [(3.6, 28), (2.6, -46), (5.4, 34)])  # rozeklany: druha spicka na opacnou stranu
    d["Tail"] = ((0, 13.4, 9.0), [M.trubka(oc, 8, 8, lambda t, b, P, N: B.kuze(0.56 + 0.16 * N[:, 1], znak=np.full(len(t), 9.0)), spodek=False),
                                  P_.blesk(uz, [1.3, 1.8, 2.0, 1.9, 1.6, 0], np.cross(U, V), st, ok, 0.44), P_.blesk(vedl, [1.4, 1.5, 1.2, 0], np.cross(U, V), st, ok, 0.40)])
    return d


def adult():
    B = M.Barvy(PALETA, "adult")
    hrbet_h = lambda P, N: np.maximum((N[:, 1] - 0.55) * 7, -99)
    H = M.Hlava(B, M.tvar_hlavy(0.7, lebka=((0, 0.3, 0.4), (4.2, 3.4, 4.4)), tvar=((2.5, -1.0, -0.6), (2.4, 2.0, 3.2)),
                                cumak=((0, -1.1, -3.6), (2.0, 1.4, 2.6)), spicka=((0, -1.05, -5.4), (1.35, 0.95, 1.2)), prechod=1.7, hrbolky=None,
                                celist=((0, -2.1, -4.2), (1.45, 0.72, 2.4)), brada=((0, -2.1, -2.4), (2.0, 1.0, 2.2)),
                                brisko=((0, -2.4, -5.4), (2.7, 1.8, 4.0)), oboci=0.18, oboci_kde=(1.95, 1.35, -2.5), oboci_sklon=18,
                                oko=(v(1.75, 0.35, -1.1), v(0.42, 0.05, -1)), oko_mira=(1.38, 0.88), oko_natoceni=22, oko_obraz=1, oko_dilku=24,
                                lesky=((0.30, 0.20, 0.17, 10),)),
                (0, 34.6, -26.6), 1.34, 4, hrbet=hrbet_h)
    trup = [M.koule((0, 21.8, -9.4), (4.9, 7.0, 7.4)), M.koule((0, 24.4, 2.4), (3.2, 3.5, 9.6)), M.koule((0, 23.4, 13.2), (4.4, 5.2, 6.4))]
    krk_b = [(0, 25.0, -12.6, 4.6), (0, 29.6, -18.0, 3.5), (0, 33.0, -23.4, 3.1)]
    krk = M.had(krk_b, 10)
    telo = M.zrcadlo(M.spoj(3.5, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(3.5, *trup, krk))
    sv = M.ton(20, 26)
    hrud = M.had([(0, 14, -17.0, 3.2), (0, 23.4, -20.4, 2.6), (0, 28.0, -24.6, 2.3)], 8)
    # fialovy hrbet se zubatou hranou do blesku
    zub = lambda P: 1.5 * (2 * np.abs(((P[:, 2] / 6.0) % 1) - 0.5) * 2 - 1)
    hrbet = lambda P, N: (N[:, 1] - 0.50) * 9 + zub(P)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.04, brisko=-hrud(P), znak=hrbet(P, N))
    vse = P_.okoli(cely, H.sdf)
    d = {}
    tb = [P_.sit(telo, 900, kuze, stin=vse, jemnost=64)]
    tb += P_.naprsenka(cely, ((25.0, 6.2, 4.2), (21.6, 6.2, 4.2), (18.4, 5.6, 3.6)), 1.9, svetla_srst(B))
    st, ok = barvy_blesku(B, od=0.05)
    for z, l in ((-6.0, 6.2), (0.4, 5.4), (6.6, 4.6)):  # hreben: kratke zlate blesky dozadu
        y = float(M.paprsek(cely, v(0, 22, z), v(0, 1, 0))[0][1])
        tb.append(P_.blesk(P_.klik((0, y - 0.9, z), (0, 0, 1), (0, 1, 0), [(l * 0.42, 34), (l * 0.26, 100), (l * 0.62, 42)]), [1.1, 1.05, 0.8, 0], (1, 0, 0), st, ok, 0.6))
    d["Body"] = ((0, 23.0, 1.0), tb)
    nb = [P_.sit(M.zrcadlo(krk), 380, kuze, stin=vse)]
    nb += [P_.blesk(P_.klik((0, y, z), (0, 0, 1), (0, 1, 0), [(2.8, 40), (1.8, 104), (4.4, 48)]), [1.15, 1.1, 0.85, 0], (1, 0, 0), st, ok, 0.6) for y, z in ((34.4, -19.8), (31.0, -14.8))]
    d["Nape"] = ((0, 27.6, -15.0), nb)
    hl = [H.lebka(1000), P_.cumacek(H, -0.40, 0.62, lambda P, N: B.plna("nos", len(P)))]
    hl += usi(B, [(2.5, 2.0, 1.2, 1.5), (4.6, 4.2, 2.8, 1.9), (6.8, 6.2, 5.8, 1.4), (8.6, 8.0, 10.0, 0)], (0.45, 0.55, -0.85), "ucho", spicka=0.45)
    hl.append(P_.blesk(P_.klik((0, 3.2, -0.6), (0, 0.10, 1), (0, 1, 0.2), [(2.2, 40), (1.6, 100), (3.0, 55), (1.4, 105), (3.6, 62)]), [0.9, 1.0, 0.95, 0.85, 0.7, 0], (1, 0, 0), st, ok, 0.6))
    for y, l, w in ((0.2, 5.4, 1.9), (-1.4, 4.6, 1.8)):
        hl += M.oba(chomace(B, ((3.0, y, 0.6), (0.62, 0.06 + 0.1 * y, 1), (1, 0.1, -0.5), l, w), svetlost=0.78)[0])
    for s in (-1, 1):  # sikme tmave oboci a linka od oka ke koutku
        hl.append(M.cara(H.f, M.paprsek(H.f, np.array([(0.55 * s, 0.35, -1.1), (1.5 * s, 1.15, -1.1), (2.9 * s, 1.95, -0.6)]), v(0.38 * s, 0, -1), 14), 0.42, B.jedna("rasa"), n=7, stran=5, ven=0.10))
        hl.append(M.cara(H.f, M.paprsek(H.f, np.array([(1.5 * s, 0.1, -1.2), (1.35 * s, -0.5, -1.4), (1.1 * s, -1.0, -1.8)]), v(0.62 * s, 0, -1), 14), 0.17, B.jedna("rasa"), n=5, stran=3, ven=0.02))
    d["Head"] = (H.bod(0, -1.8, 2.2), H.do(hl))
    d["Beak"] = (H.bod(0, -1.6, -1.0), H.do([H.celist(170, 0.66)]))
    P_.tvar_do(d, H, P_.usmev(H, 1.55, -1.75, 0.22, 0.55, 0.10, -0.85))
    pon = lambda y: (lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.02, znak=(y + zub(P) * 0.8 - P[:, 1]) * 4))
    dr = lambda t: B.prechod("drap", t, 0.9)
    d["Paw_FR"] = ((3.8, 21.0, -10.4), P_.noha(3.9, -10.6, 20.0, 1.30, False, pon(8.4), 300, dr, tenka=0.88, stehno=0.92))
    d["Paw_BR"] = ((4.0, 21.6, 12.8), P_.noha(4.2, 12.8, 21.0, 1.44, True, pon(8.0), 330, dr, tenka=0.86, stehno=0.94))
    # ploutve z blesku polozene dozadu podel tela
    U, V = M.norm(v(0.55, 0.0, 1)), v(0.20, 1, 0.0)
    pl = []
    for y, z, k, u in ((26.6, -8.6, 1.0, 62), (24.6, -6.4, 0.76, 84)):
        pl.append(P_.blesk(P_.klik((3.4, y, z), U, V, [(7.4 * k, u - 16), (4.0 * k, u + 52), (8.6 * k, u - 16), (3.4 * k, u + 52), (8.0 * k, u - 12)]),
                           np.array([1.2, 1.8, 1.8, 1.6, 1.3, 0]) * k, np.cross(V, U), *barvy_blesku(B, od=0.0 if k == 1 else 0.0, po=1.0 if k == 1 else 0.7), 0.34))
    d["Wing_R"] = ((3.2, 26.0, -8.0), pl)
    # dlouhy ocas: chlupaty koren a rozeklany blesk daleko za telem
    oc = [(0, 24.6, 16.0, 2.6), (0, 24.0, 22.0, 1.9), (0, 21.6, 28.0, 1.5), (0, 20.8, 33.6, 1.3), (0, 22.6, 37.6, 1.1)]
    a, b = v(0, 0.10, 1), v(0.45, 1, 0)
    hlavni = P_.klik((0, 21.4, 35.6), a, b, [(6.0, 60), (4.4, -18), (7.0, 60), (4.0, -18), (9.4, 48)])
    vedl = P_.klik(hlavni[2], a, b, [(4.6, 8), (2.8, 80), (6.0, 12)])
    d["Tail"] = ((0, 24.4, 18.0), [M.trubka(oc, 12, 8, lambda t, b, P, N: B.kuze(0.54 + 0.14 * N[:, 1], znak=(t - 0.45) * 9 + (N[:, 1] - 0.2) * 3), spodek=False),
                                   P_.blesk(hlavni, [1.2, 2.1, 2.3, 2.1, 1.8, 0], np.cross(b, a), st, ok, 0.36),
                                   P_.blesk(vedl, [1.5, 1.4, 1.1, 0], np.cross(b, a), st, ok, 0.30)])
    return d


def vladce():
    B = M.Barvy(PALETA, "max")
    H = M.Hlava(B, M.tvar_hlavy(0.9, lebka=((0, 0.3, 0.4), (4.6, 3.9, 4.8)), tvar=((2.7, -1.2, -0.6), (2.9, 2.7, 3.5)),
                                cumak=((0, -1.0, -4.0), (2.7, 1.9, 3.0)), spicka=((0, -0.9, -6.2), (2.1, 1.35, 1.6)), prechod=1.8, hrbolky=None,
                                celist=((0, -2.6, -4.6), (2.2, 1.0, 2.9)), brada=((0, -2.8, -2.4), (2.8, 1.3, 2.4)),
                                brisko=((0, -2.6, -6.4), (3.4, 2.2, 4.2)), oboci=1.1, oboci_kde=(2.4, 1.95, -3.3), oboci_sklon=25,
                                oko=(v(2.2, 0.50, -1.3), v(0.52, 0.05, -1)), oko_mira=(1.55, 1.10), oko_natoceni=18, oko_obraz=2, oko_dilku=26,
                                lesky=((0.32, 0.20, 0.19, 12),)),
                (0, 65.0, -33.0), 2.80, -2, hrbet=lambda P, N: (N[:, 1] - 0.5) * 7)
    trup = [M.koule((0, 39.0, -12.0), (15.4, 17.0, 16.0)), M.koule((0, 38.0, 4.0), (10.4, 10.6, 16)), M.koule((0, 37.0, 19.0), (11.6, 12.0, 12.4))]
    krk_b = [(0, 46.0, -16.0, 13.4), (0, 55.0, -22.0, 11.0), (0, 61.0, -26.6, 9.4)]
    krk = M.had(krk_b, 9)
    telo = M.zrcadlo(M.spoj(6, *trup, M.had(krk_b[:2], 4)))
    cely = M.zrcadlo(M.spoj(6, *trup, krk))
    sv = M.ton(30, 46)
    hrud = M.had([(0, 24, -28, 7.0), (0, 40, -33, 8.6), (0, 56, -37, 6.0)], 8)
    kuze = lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.08, brisko=-hrud(P) * 0.6, znak=(N[:, 1] - 0.45) * 6)
    vse = P_.okoli(cely, H.sdf)
    zar = B.jedna("zar")
    zl, tm = barvy_blesku(B, "zlato", "obrys", 0.05, 1.0)
    d = {}
    tb = [P_.sit(telo, 760, kuze, stin=vse)]
    tb += P_.naprsenka(cely, ((49.0, 14.5, 10.4), (41.0, 14.0, 10.0), (33.0, 13.0, 9.0)), 5.4, svetla_srst(B), zapust=1.6)
    for z, l in ((-1.0, 15.0), (8.0, 13.0), (17.0, 11.0)):  # hreben
        y = float(M.paprsek(cely, v(0, 38, z), v(0, 1, 0))[0][1])
        tb.append(P_.blesk(P_.klik((0, y - 2.0, z), (0, 0, 1), (0, 1, 0), [(l * 0.45, 24), (l * 0.26, 94), (l * 0.62, 34)]), [2.6, 2.4, 1.8, 0], (1, 0, 0), zl, tm, 0.5))
    d["Body"] = ((0, 38.0, 1.0), tb)
    gl = []
    for t in ([(0, 47, 1), (0, 41.5, 5.4), (0, 40.5, 1.4), (0, 33, 6.0)], [(0, 45, 12), (0, 40.5, 15.6), (0, 39.4, 12.0), (0, 33, 15.6)]):
        gl += M.oba(M.trhlina(cely, t, (1, 0, 0), 1.0, zar, n=7))
    d["Glow"] = ((0, 38.0, 1.0), gl)
    # bourkova hriva: tri vrstvy ostrych pramenu, fialove koreny a zlate spicky
    nb = [P_.sit(M.zrcadlo(krk), 260, kuze, stin=vse)]
    pramen = lambda t, s, lic, N: B.prechod("hriva", t ** 1.1, 0.70 + 0.3 * N[:, 1])
    for c, uhly, l, w, pr in (((0, 61.0, -26.0), (0, 40, 80, 118), 25, 13.0, 1.25), ((0, 54.0, -21.0), (20, 60, 100), 27, 14.0, 1.0), ((0, 47.0, -15.0), (0, 42, 84), 28, 15.0, 0.85)):
        nb += P_.limec(cely, c, (0, -0.40, 1), uhly, lambda u: l * (1 - 0.0022 * u), w, pramen, pryc=pr, ohyb=-0.14, zapust=3.0, nahoru=(0, 1, 0.3), profil=(0.6, 1.0, 0.82, 0.44, 0), tloustka=0.34)
    d["Nape"] = ((0, 48.0, -17.0), nb)
    hl = [H.lebka(940), P_.cumacek(H, -0.25, 0.85, lambda P, N: B.plna("nos", len(P)))]
    hl += usi(B, [(3.2, 1.7, 1.2, 1.5), (5.4, 2.9, 2.6, 1.8), (7.4, 4.2, 4.6, 1.2), (9.2, 5.8, 7.4, 0)], (0.45, 0.45, -1), "ucho_max", spicka=0.5)
    # koruna: dva velke blesky jako rohy a jeden uprostred cela
    for s in (1,):
        hl += M.oba(P_.blesk(P_.klik((1.9, 2.8, 0.2), (1, 0, 0.15), (0, 1, 0.25), [(4.4, 34), (2.4, -42), (5.0, 32), (2.0, -42), (5.0, 14)]), [1.15, 1.3, 1.2, 1.05, 0.85, 0], (0, 0.25, -1), zl, tm, 0.55))
    hl.append(P_.blesk(P_.klik((0.4, 3.2, -2.2), (1, 0, 0), (0, 1, 0.10), [(2.6, -30), (1.6, 60), (3.8, -24)]), [0.95, 1.0, 0.85, 0], (0, 0.1, -1), zl, tm, 0.55))
    for y, l, w in ((-0.2, 5.6, 2.4), (-1.9, 4.8, 2.3)):
        hl += M.oba(P_.pero((3.8, y, 0.2), (1, 0.04 + 0.1 * y, 0.75), (0.7, 0.1, -1), l, w, pramen))
    d["Head"] = (H.bod(0, -2.0, 2.2), H.do(hl))
    tesaky = [M.trubka([(1.5 * s, -1.7, -6.2, 0.36), (1.6 * s, -2.7, -6.7, 0.26), (1.55 * s, -3.6, -6.6, 0)], 4, 5, B.pas("drap", 0.4, 1), spodek=False) for s in (-1, 1)]
    d["Head"][1].extend(H.do(tesaky))
    d["Beak"] = (H.bod(0, -1.8, -1.0), H.do([H.celist(180, 0.70)]))
    P_.tvar_do(d, H, P_.usmev(H, 2.2, -1.85, 0.25, 0.55, 0.12, -0.90))
    zub = lambda P: 2.2 * (2 * np.abs(((P[:, 2] / 9.0) % 1) - 0.5) * 2 - 1)
    dr = lambda t: B.prechod("zlato", 0.3 + 0.7 * t, 0.95)
    for j, x, z, h, s, zadni in (("F", 12.6, -13.0, 32.0, 3.9, False), ("B", 11.0, 18.6, 32.0, 3.8, True)):
        k = P_.noha(x, z, h, s, zadni, lambda P, N, ao: B.kuze(sv(P, N, ao) + 0.06, znak=(12 + zub(P) - P[:, 1]) * 2), 330, dr)
        kloub = (x * 0.96, 33.0, z)
        f, xt, _ = P_.noha_sdf(x, z, h, s, zadni)
        d["Paw_%sR" % j] = (kloub, k)
        d["Paw_%sR_Glow" % j] = (kloub, [M.trhlina(f, [(xt, 34, z - 2), (xt, 28.6, z + 2.2), (xt, 27.0, z - 2.4), (xt, 18, z + (1.6 if not zadni else 3.0))], (1, 0, 0), 1.0, zar, n=7)])
    # kridla: vejir ctyr velkych klikatych blesku
    U, V = M.norm(v(1, 0, 0.42)), v(0, 1, 0.08)
    nor = np.cross(V, U)
    kr, kg = [], []
    for i, (u, l, w) in enumerate(((20, 58, 5.6), (46, 56, 5.6), (72, 50, 5.2), (98, 40, 4.6))):
        st = v(9.0, 50.0 - i * 2.0, -7.0 + i * 1.8) + nor * (i * 0.9)
        uz = P_.klik(st, U, V, [(l * 0.27, u + 14), (l * 0.15, u - 58), (l * 0.29, u + 14), (l * 0.13, u - 58), (l * 0.33, u + 8)])
        kr.append(P_.blesk(uz, [2.4, w, w, w * 0.88, w * 0.76, 0], nor, zl, tm, 0.26, 0.72))
        # zarici jadro: uzky blesk ve stejne draze, vykukuje z obou stran
        kg.append(P_.blesk(np.vstack([uz[:-1], [uz[-2] + 0.55 * (uz[-1] - uz[-2])]]), np.array([0.9, 1.3, 1.3, 1.15, 0.95, 0]), nor, zar_t(B), zar_t(B), 1.25))
    d["Wing_R"] = ((8.6, 49.0, -6.0), kr)
    d["Wing_R_Glow"] = ((8.6, 49.0, -6.0), kg)
    oc = [(0, 39.0, 24.0, 6.4), (0, 37.0, 33.0, 5.0), (0, 32.0, 43.0, 4.0), (0, 31.0, 52.0, 3.4), (0, 35.0, 59.0, 2.8)]
    a, b = v(-0.45, 0.0, 1), v(-0.25, 1, 0)
    uz = P_.klik((0, 31.6, 56.0), a, b, [(14.0, 42), (9.0, -36), (18.0, 40), (8.6, -36), (24.0, 26)])
    vedl = P_.klik(uz[1], a, b, [(9.0, 78), (5.0, 10), (12.0, 70)])
    vedl2 = P_.klik(uz[3], a, b, [(8.0, 74), (4.6, 6), (11.0, 62)])
    nt = np.cross(b, a)
    d["Tail"] = ((0, 38.6, 26.0), [M.trubka(oc, 12, 9, lambda t, b, P, N: B.kuze(0.54 + 0.14 * N[:, 1], znak=(N[:, 1] - 0.3) * 4), spodek=False),
                                   P_.blesk(uz, [2.8, 5.2, 5.6, 5.2, 4.4, 0], nt, zl, tm, 0.34, 0.70),
                                   P_.blesk(vedl, [3.4, 3.2, 2.6, 0], nt, zl, tm, 0.30, 0.70), P_.blesk(vedl2, [3.2, 3.0, 2.4, 0], nt, zl, tm, 0.30, 0.70)])
    return d


def zar_t(B):
    return lambda t: B.plna("zar", len(t))


if __name__ == "__main__":
    os.makedirs(VEN, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PALETA = paleta()
    P_.spust("Voltail", VEN, PALETA, {1: baby, 2: junior, 3: adult, 4: vladce}, MERA)
