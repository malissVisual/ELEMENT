"""Puddlefin ve stylu bloku: vodni drobek."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bloky as B
from bloky import blok, deska, hrot, spoj, retez, oba, noha

MERA = {1: 0.0705, 2: 0.086, 3: 0.0808, 4: 0.0965}
BARVY = {"telo": 0x35A8F5, "tmava": 0x1B6FD0, "bricho": 0xE8F7FF, "ploutev": 0x27D6D0, "svetla": 0x9FF3EC, "kost": 0xFFFFFF, "bila": 0xFFFFFF, "obrys": 0x1E1030, "nos": 0x17305E, "tvar": 0xFF8FA8}
VEJIR = [(-1.6, 0), (1.6, 0), (4.2, 3.6), (3.2, 5.8), (1.6, 5.2), (0, 7.4), (-1.6, 5.2), (-3.2, 5.8), (-4.2, 3.6)]


def vejir(stred, m, rot, tl=1.2):
    return [deska([(x * m, y * m) for x, y in VEJIR], tl, "ploutev", stred, rot), deska([(x * m * .52, y * m * .62 + .5 * m) for x, y in VEJIR], tl * 1.5, "svetla", stred, rot, svetlost=.05)]


def baby():
    d = {}
    d["Body"] = ((0, 5, 1), [blok((0, 4.7, 1.2), (8.2, 6.2, 8.4), "telo", 1.3, vrch=(.84, .84)), blok((0, 4.2, -2.9), (5.4, 4.6, 1.6), "bricho", .5, vrch=(.86, 1))])
    h = [blok((0, 11.8, -1.2), (13.0, 9.6, 10.6), "telo", 2.0, vrch=(.86, .86)), blok((0, 9.7, -6.7), (6.6, 3.8, 2.4), "bricho", .8, vrch=(.86, .8)), blok((0, 11.2, -7.9), (2.0, 1.2, 1.2), "nos", .35),
         *oba(blok((4.8, 9.2, -6.3), (1.8, 1.0, .7), "tvar", .2)), *oba(vejir((4.9, 15.0, .2), .92, (0, -14, -36))), *vejir((0, 16.0, .6), .72, (0, 90, 0), 1.3)]
    d["Head"] = ((0, 8.2, .4), h)
    d["Beak"] = ((0, 8, -4), [blok((0, 7.7, -5.8), (4.6, 1.2, 2.8), "bricho", .35, svetlost=-.1)])
    d["Smile"] = (None, B.usmev((0, 8.8, -7.95), 3.4, .6, .34))
    B.oci(d, (3.7, 12.2, -6.35), 4.2, 5.0, 0, "ploutev", bok=8, hl=.7)
    for j, z in (("F", -1.8), ("B", 4.0)):
        d["Paw_%sR" % j] = ((2.8, 3.4, z), noha(2.8, z, 3.4, 2.0, "telo", "tmava", zadni=j == "B"))
    d["Wing_R"] = ((4, 6.4, 1.6), vejir((3.9, 6.0, 1.6), .62, (0, -24, -78), .9))
    d["Tail"] = ((0, 4.4, 5), retez([(0, 4.2, 4.6, 3.6), (0, 4.6, 8, 2.4)], "telo") + vejir((0, 4.8, 8.0), .86, (-62, 180, 0)))
    return d


if __name__ == "__main__":
    B.spust("Puddlefin", BARVY, {1: baby}, MERA)
