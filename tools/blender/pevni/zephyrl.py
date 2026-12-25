"""Zephyrl ve stylu bloku: vetrne ptace."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha

MERA = {1: 0.0705, 2: 0.086, 3: 0.0808, 4: 0.0965}
BARVY = {"telo": 0xA9E4FF, "tmava": 0x5BB4F2, "bricho": 0xFFFFFF, "zobak": 0xFFB020, "tzobak": 0xE8801A, "kost": 0xFFB020, "modra": 0x3C7BEA, "bila": 0xFFFFFF, "obrys": 0x1E1030, "tvar": 0xFF9FB4}


def baby():
    d = {}
    d["Body"] = ((0, 5.4, 1), [blok((0, 5.6, 1), (8.0, 6.4, 7.8), "telo", 1.4, vrch=(.86, .86)), blok((0, 5.2, -2.8), (5.6, 5.0, 1.6), "bricho", .5, vrch=(.86, 1))])
    pr = [(-1.2, 0), (1.2, 0), (1.5, 2.6), (0, 5), (-1.5, 2.6)]
    d["Head"] = ((0, 9, .4), [blok((0, 12.6, -.8), (12.2, 9.8, 10.2), "telo", 2.1, vrch=(.84, .86)), blok((0, 10.6, -5.6), (10.0, 4.6, 1.4), "bricho", .5), hrot((0, 11.0, -5.8), (0, -.12, -1), 3.6, 3.4, "zobak", 2.4, pas=.1),
                              *oba(blok((4.6, 9.4, -6.2), (1.7, 1.0, .7), "tvar", .2)), *[deska(pr, 1.4, b, (x, 16.6, z), (r, 90, 0)) for x, z, r, b in ((0, -2.2, 0, "modra"), (0, 0, 0, "tmava"), (0, 2.0, 0, "telo"))]])
    d["Beak"] = ((0, 10, -5), [blok((0, 9.5, -6.9), (2.4, .8, 2.2), "tzobak", .25)])
    d["Smile"] = (None, [blok((0, 10.0, -6.6), (1.4, .2, .8), "obrys", .04)])
    B.oci(d, (3.5, 13.0, -6.0), 4.2, 5.0, 0, "modra", bok=8, hl=.7)
    d["Paw_FR"] = ((2, 3, .4), [spoj((2, .6, .6), (2, 3.4, .6), 1.0, 1.0, "zobak"), blok((2, .4, -.4), (2.6, .8, 3.0), "zobak", .25)])
    d["Wing_R"] = ((4, 7.6, 1), [deska([(0, 1.6), (.4, -2.6), (3.0, -4.4), (3.2, -2.8), (5.4, -3.2), (5.0, -1.4), (6.8, -.6), (4.0, 1.8)], 1.4, "tmava", (3.6, 7.4, 1.4), (0, -30, 0))])
    d["Tail"] = ((0, 5.4, 4.6), [deska(pr, 1.0, b, (x, 5.2, 4.6), (62, 0, -x * 16)) for x, b in ((-1.4, "tmava"), (1.4, "tmava"), (0, "modra"))])
    return d


if __name__ == "__main__":
    B.spust("Zephyrl", BARVY, {1: baby}, MERA)
