"""Mossback ve stylu bloku: zelva s kerem na zadech."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha

MERA = {1: 0.0800, 2: 0.0890, 3: 0.0800, 4: 0.1040}
BARVY = {"telo": 0x6CC63A, "tmava": 0x3E8F2C, "bricho": 0xFFE6A0, "krunyr": 0xA5632E, "lem": 0xE8A548, "stitek": 0xC9803C, "list": 0x2F9E3C, "svlist": 0xA8E83E, "kvet": 0xFF6FA8, "zluta": 0xFFE04A, "kost": 0xFFF1D0, "bila": 0xFFFFFF, "obrys": 0x1E1030, "tvar": 0xFF8F7A}


def junior():
    d = {}
    osm = lambda a, b, r=.34: [(a * (1 - r), -b), (a, -b * (1 - r)), (a, b * (1 - r)), (a * (1 - r), b), (-a * (1 - r), b), (-a, b * (1 - r)), (-a, -b * (1 - r)), (-a * (1 - r), -b)]
    sk = (62, 0, 0)  # krunyr sikmo na zadech
    st = [blok((0, 14.8, 5.2), (6.4, 6.0, 5.6), "stitek", 1.1, rot=(-26, 0, 0), vrch=(.74, .74))]
    d["Body"] = ((0, 8, 1), [blok((0, 8.2, 1.4), (11.6, 8.6, 14.4), "telo", 1.7), blok((0, 7.6, -5.8), (8.0, 7.0, 2.2), "bricho", .6, vrch=(.84, 1)),
                              blok((0, 10.4, 3.2), (16.4, 3.2, 17.4), "lem", 1.0, rot=(-14, 0, 0)), blok((0, 14.0, 3.6), (14.4, 7.4, 15.2), "krunyr", 2.0, rot=(-14, 0, 0), vrch=(.62, .62)),
                              blok((0, 17.6, 3.0), (6.4, 1.6, 6.8), "stitek", .5, rot=(-14, 0, 0)), *oba(blok((5.4, 14.6, 3.8), (1.6, 4.6, 6.4), "stitek", .5, rot=(-14, 0, 33))),
                              blok((0, 21.0, 4.4), (8.0, 5.6, 7.6), "list", 1.6, vrch=(.7, .7)), *oba(blok((3.9, 19.6, 5.2), (4.4, 4.2, 5.4), "tmava", 1.1, vrch=(.7, .7))),
                              *[deska([(-1.0, -1), (1.0, -1), (1.3, 1), (0, 2), (-1.3, 1)], 1.0, "kvet", (0 + 2.0 * m, 21.6 + 2.0 * n, .4), (0, 0, a)) for a, m, n in ((0, 0, .55), (72, -.52, .17), (144, -.32, -.45), (216, .32, -.45), (288, .52, .17))], blok((0, 21.6, -.1), (1.5, 1.5, 1.4), "zluta", .3)])
    h = [spoj((0, 9.6, -5), (0, 17.6, -9), 6.2, 6.0, "telo"), blok((0, 21.4, -9.6), (11.8, 9.0, 10.2), "telo", 1.8, vrch=(.84, .84)), blok((0, 19.2, -15.0), (8.2, 4.6, 3.0), "telo", .9, vrch=(.86, .8)), blok((0, 12.6, -9.6), (4.2, 6.6, 1.6), "bricho", .4, rot=(26, 0, 0)),
         *oba(blok((1.4, 20.5, -16.4), (.8, .6, .5), "tmava", .1)), *oba(blok((4.9, 18.9, -14.4), (1.6, 1.0, .8), "tvar", .2)),
         deska([(-.5, 0), (.5, 0), (.6, 3), (-.6, 3)], .9, "tmava", (0, 25.4, -9.6), (0, 0, 0), .15), deska([(0, 0), (3.2, .4), (4.8, 2.8), (2.4, 3.4), (.2, 2.0)], 1.0, "svlist", (0, 27.6, -9.6), (0, 0, 10)), deska([(0, 0), (-.2, 2.0), (-2.4, 3.4), (-4.8, 2.8), (-3.2, .4)], 1.0, "list", (0, 27.6, -9.6), (0, 0, -6))]
    d["Head"] = ((0, 16, -8.6), h)
    d["Beak"] = ((0, 17.4, -11), [blok((0, 16.6, -13.8), (7.0, 1.7, 4.6), "bricho", .45, svetlost=-.06)])
    d["Smile"] = (None, B.usmev((0, 18.2, -16.6), 4.8, .8, .42))
    B.oci(d, (3.9, 22.4, -14.5), 3.8, 4.6, 0, "lem", zlost=.0, bok=10, hl=.75)
    d["Paw_FR"] = ((5.4, 7.4, -3.6), noha(5.8, -4.0, 7.4, 3.0, "telo", "tmava"))
    d["Paw_BR"] = ((5.4, 6.4, 6.4), noha(5.8, 7.0, 6.4, 3.2, "telo", "tmava", zadni=True))
    d["Tail"] = ((0, 7, 8.6), retez([(0, 7.0, 8.0, 4.0), (0, 5.6, 12.4, 2.8), (0, 6.2, 15.4, 1.6)], "telo"))
    return d


if __name__ == "__main__":
    B.spust("Mossback", BARVY, {2: junior}, MERA)
