"""Ikony UI: slozi archy z Canvy do jednoho obrazku pro Roblox a hlida, ze zadna ikona nechybi.

py -3 -I tools/ui_atlas.py slozit   archy builds/ui/ikony/arch1..4.png -> ui-atlas-1.png a nahled.png
py -3 -I tools/ui_atlas.py nove     ikony z Blenderu art/ui-bloky/ikony/*.png -> nahrat/ikony_nove.png a nahled_nove.png
py -3 -I tools/ui_atlas.py over     kazdy klic pouzity v src/client musi byt v src/client/IkonyAtlas.luau
"""
import re
import sys
from pathlib import Path

KOREN = Path(__file__).resolve().parent.parent
SLOZKA = KOREN / "builds" / "ui" / "ikony"
ATLAS = KOREN / "src" / "client" / "IkonyAtlas.luau"
STRANA, IKONA, SLOUPCU = 128, 116, 8

# Poradi poli v obrazku. Stejne cislo dostane ikona v IkonyAtlas.POLE.
ARCHY = [
    (4, "Build Obchod Farma Sbirka Souboj Hvezda Listek Krizeni Arena Chovna Most Hrad Hnizdo Zlato Gemy susenka".split()),
    (4, "bobule meloun dyne kukurice hvezda Kropeni Puda Strasak Pristav Domu Plachty Zamek Cas Ohen Voda Zeme".split()),
    (4, "Vzduch Kniha Fajfka Koruna Najit Lek Stit Meteor Kombo Omraceni Posila Dojo Beh Tanec Krumpac Sipka".split()),
    (3, "Mavani Jasot Sednout Petka Ryba Krystal Ukol Mapa".split()),
]
BILE = "Krizek Otocit Vlevo Vpravo Presun Potvrdit".split()  # kresli se tady, barvi je az hra
SEDE = {"HvezdaNe": "Hvezda", "KorunaNe": "Koruna"}
STEJNE = {"Passy": "Listek", "Plamen": "Ohen"}
PORADI = [k for _, jmena in ARCHY for k in jmena] + BILE + list(SEDE)


def klic(im):
    """Ruzovy podklad pryc, s mekkym okrajem a bez ruzoveho lemu."""
    import numpy as np

    c = np.asarray(im.convert("RGB")).astype(np.float32)
    kraj = np.concatenate([c[:6].reshape(-1, 3), c[-6:].reshape(-1, 3)])
    pozadi = np.median(kraj, axis=0)
    dalka = np.sqrt(((c - pozadi) ** 2).sum(axis=2))
    plne = dalka > 90
    jadro = plne.copy()
    for _ in range(5):  # okraj, kde se barva micha s podkladem
        j = jadro.copy()
        j[1:] &= jadro[:-1]
        j[:-1] &= jadro[1:]
        j[:, 1:] &= jadro[:, :-1]
        j[:, :-1] &= jadro[:, 1:]
        jadro = j
    barva, zname = np.where(jadro[..., None], c, 0), jadro.copy()
    for _ in range(14):  # barva jadra se rozlije ven pres okraj
        soucet, pocet = np.zeros_like(c), np.zeros(dalka.shape, np.float32)
        for osa, posun in ((0, 1), (0, -1), (1, 1), (1, -1)):
            z = np.roll(zname, posun, osa)
            soucet += np.roll(barva, posun, osa) * z[..., None]
            pocet += z
        nove = ~zname & (pocet > 0)
        barva[nove] = soucet[nove] / pocet[nove][:, None]
        zname |= nove
    smer = barva - pozadi
    alfa = ((c - pozadi) * smer).sum(axis=2) / np.maximum((smer**2).sum(axis=2), 1)
    alfa = np.where(jadro, 1, np.where(zname, np.clip((alfa - 0.08) / 0.84, 0, 1), 0))
    # Tenke casti (stebla, plachta) jadro nemaji: tam barva zustava, jen se z ni odecte podklad
    tenke = plne & ~zname
    alfa[tenke], barva[tenke] = 1, c[tenke]
    return np.dstack([barva, alfa * 255]).clip(0, 255).astype(np.uint8)


def ostrovy(alfa, krok=6):
    """Souvisle kusy masky jako (plocha, x1, y1, x2, y2) v px."""
    m = alfa[::krok, ::krok] > 60
    h, w = m.shape
    videno, ven = set(), []
    for y in range(h):
        for x in range(w):
            if not m[y, x] or (y, x) in videno:
                continue
            fronta, kus = [(y, x)], []
            videno.add((y, x))
            while fronta:
                b, a = fronta.pop()
                kus.append((b, a))
                for nb, na in ((b + 1, a), (b - 1, a), (b, a + 1), (b, a - 1)):
                    if 0 <= nb < h and 0 <= na < w and m[nb, na] and (nb, na) not in videno:
                        videno.add((nb, na))
                        fronta.append((nb, na))
            ys, xs = [k[0] for k in kus], [k[1] for k in kus]
            ven.append((len(kus), min(xs) * krok, min(ys) * krok, (max(xs) + 1) * krok, (max(ys) + 1) * krok))
    return ven


def do_pole(im):
    """Oriznout, zmensit na 116 px a dat doprostred pole 128 px."""
    from PIL import Image

    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 16 else 0).getbbox())
    m = IKONA / max(im.size)
    maly = im.convert("RGBa").resize((max(1, round(im.width * m)), max(1, round(im.height * m))), Image.LANCZOS).convert("RGBA")
    pole = Image.new("RGBA", (STRANA, STRANA), (0, 0, 0, 0))
    pole.paste(maly, ((STRANA - maly.width) // 2, (STRANA - maly.height) // 2))
    return pole


def bily(jmeno):
    from PIL import Image, ImageDraw

    s = 8  # kresli se osmkrat vetsi
    im = Image.new("L", (STRANA * s, STRANA * s), 0)
    d = ImageDraw.Draw(im)

    def cara(body, sila=17):
        p = [(x * s, y * s) for x, y in body]
        d.line(p, fill=255, width=sila * s, joint="curve")
        for x, y in p:
            r = sila * s / 2
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)

    if jmeno == "Krizek":
        cara([(34, 34), (94, 94)])
        cara([(94, 34), (34, 94)])
    elif jmeno == "Potvrdit":
        cara([(26, 68), (52, 94), (102, 36)], 19)
    elif jmeno in ("Vlevo", "Vpravo"):
        cara([(104, 64), (28, 64)])
        cara([(58, 32), (26, 64), (58, 96)])
        if jmeno == "Vpravo":
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
    elif jmeno == "Presun":
        cara([(64, 24), (64, 104)], 13)
        cara([(24, 64), (104, 64)], 13)
        for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            hrot = (64 + 46 * sx, 64 + 46 * sy)
            cara([(hrot[0] - 14 * sx + 14 * sy, hrot[1] - 14 * sy + 14 * sx), hrot, (hrot[0] - 14 * sx - 14 * sy, hrot[1] - 14 * sy - 14 * sx)], 12)
    elif jmeno == "Otocit":
        d.arc((26 * s, 28 * s, 102 * s, 104 * s), 20, 300, fill=255, width=16 * s)
        d.polygon([(70 * s, 12 * s), (108 * s, 34 * s), (72 * s, 60 * s)], fill=255)
    plny = Image.new("RGBA", im.size, (255, 255, 255, 255))
    plny.putalpha(im)
    return plny


def dopln(hotove):
    """K barevnym ikonam prida bile a sede."""
    from PIL import ImageEnhance

    for jmeno in BILE:
        hotove[jmeno] = do_pole(bily(jmeno))
    for jmeno, zdroj in SEDE.items():
        z = hotove[zdroj]
        sedy = ImageEnhance.Brightness(z.convert("RGB").convert("L").convert("RGB")).enhance(1.15).convert("RGBA")
        sedy.putalpha(z.getchannel("A").point(lambda v: int(v * 0.55)))
        hotove[jmeno] = sedy


def nove():
    """Ikony na miru z tools/blender/pevni/ikony.py a ikony_b.py ve stejnem poradi a poli jako stary atlas."""
    from PIL import Image, ImageDraw

    zdroj = KOREN / "art" / "ui-bloky" / "ikony"
    hotove, chybi = {}, []
    for jmeno in [k for _, jmena in ARCHY for k in jmena]:
        # Windows nerozlisuje Hvezda.png a hvezda.png, ovoce ma proto delsi jmeno
        cesta = zdroj / f"{'hvezda_ovoce' if jmeno == 'hvezda' else jmeno}.png"
        if cesta.exists():
            hotove[jmeno] = do_pole(Image.open(cesta).convert("RGBA"))
        else:
            chybi.append(jmeno)
    if chybi:
        sys.exit(f"chybi ikony: {chybi}")
    dopln(hotove)
    atlas = Image.new("RGBA", (STRANA * SLOUPCU, STRANA * SLOUPCU), (0, 0, 0, 0))
    for i, jmeno in enumerate(PORADI):
        atlas.paste(hotove[jmeno], (i % SLOUPCU * STRANA, i // SLOUPCU * STRANA))
    (SLOZKA / "nahrat").mkdir(exist_ok=True)
    atlas.save(SLOZKA / "nahrat" / "ikony_nove.png", optimize=True)

    # nahled: 116, 42 a 24 px na tmave svestkove a na barevne dlazdici
    sirka, vyska, sl = 256, 296, 8
    dlazdice = ["#C8702A", "#C9A02E", "#3E9A3A", "#7A4BC8", "#C83A34", "#C8508F", "#2F7BC8"]
    nahled = Image.new("RGB", (sirka * sl, vyska * ((len(PORADI) + sl - 1) // sl)), "#34163A")
    d = ImageDraw.Draw(nahled)
    for i, jmeno in enumerate(PORADI):
        x, y = i % sl * sirka, i // sl * vyska
        d.rounded_rectangle((x + 8, y + 142, x + sirka - 8, y + 268), 14, fill=dlazdice[i % len(dlazdice)])
        for dy in (8, 141):
            for v, px in ((IKONA, 12), (42, 142), (24, 204)):
                m = round(STRANA * v / IKONA)
                ik = hotove[jmeno].convert("RGBa").resize((m, m), Image.LANCZOS).convert("RGBA")
                nahled.paste(ik, (x + px, y + dy + (STRANA - m) // 2), ik)
        d.text((x + 14, y + 274), jmeno, fill="#FFE2A0")
    nahled.save(SLOZKA / "nahled_nove.png")
    print("ikon", len(PORADI), "->", SLOZKA / "nahrat" / "ikony_nove.png")


def slozit():
    from PIL import Image, ImageDraw

    hotove = {}
    for cislo, (n, jmena) in enumerate(ARCHY, 1):
        arch = Image.open(SLOZKA / f"arch{cislo}.png")
        a = klic(arch)
        im = Image.fromarray(a, "RGBA")
        w, h = im.size
        kusy = [k for k in ostrovy(a[..., 3]) if k[0] > 4]
        for i, jmeno in enumerate(jmena):
            sx, sy = i % n, i // n
            moje = [k for k in kusy if int((k[1] + k[3]) / 2 * n / w) == sx and int((k[2] + k[4]) / 2 * n / h) == sy]
            if not moje:
                sys.exit(f"arch{cislo}: {jmeno} chybi")
            hotove[jmeno] = do_pole(im.crop((min(k[1] for k in moje) - 6, min(k[2] for k in moje) - 6, max(k[3] for k in moje) + 6, max(k[4] for k in moje) + 6)))
    dopln(hotove)

    atlas = Image.new("RGBA", (STRANA * SLOUPCU, STRANA * SLOUPCU), (0, 0, 0, 0))
    for i, jmeno in enumerate(PORADI):
        atlas.paste(hotove[jmeno], (i % SLOUPCU * STRANA, i // SLOUPCU * STRANA))
    atlas.save(SLOZKA / "ui-atlas-1.png")

    nahled = Image.new("RGB", (1560, 90 * ((len(PORADI) + 11) // 12) + 20), "#FBFAF6")
    d = ImageDraw.Draw(nahled)
    for i, jmeno in enumerate(PORADI):
        x, y = i % 12 * 130 + 10, i // 12 * 90 + 10
        d.rounded_rectangle((x + 76, y, x + 120, y + 60), 10, fill="#1FA552" if jmeno not in BILE else "#2F7BE8")
        for v, px, py in ((42, 0, 0), (24, 48, 18), (24, 86, 18)):
            ik = hotove[jmeno].resize((v, v), Image.LANCZOS)
            nahled.paste(ik, (x + px, y + py), ik)
        d.text((x, y + 64), jmeno, fill="#23284A")
    nahled.save(SLOZKA / "nahled.png")
    print("ikon", len(PORADI), "->", SLOZKA / "ui-atlas-1.png")


def over():
    pole = set()
    if ATLAS.exists():
        telo = re.search(r"POLE = \{(.*?)\n\t\}", ATLAS.read_text(encoding="utf-8"), re.S)
        pole = set(re.findall(r"(\w+) = \d+", telo.group(1))) if telo else set()
    chce = set(PORADI) | set(STEJNE)
    volani = re.compile(r"(?:Obrazky\.(?:nastav|ikona|vedle)|Styl\.(?:znak|cip|tlacitko|hlavicka|titul)|Okna\.nove)\(")
    for soubor in (KOREN / "src" / "client").rglob("*.luau"):
        text = soubor.read_text(encoding="utf-8")
        for m in volani.finditer(text):
            radek = text[m.end() : text.find("\n", m.end())]
            chce |= {k for k in re.findall(r'"(\w+)"', radek) if k in PORADI or k in STEJNE}
        # stare vzory, dokud existuji
        chce |= set(re.findall(r"^(?:V|Vzory)\.(\w+) = ", text, re.M)) if soubor.name.startswith("Ikony") else set()
    chybi = sorted(chce - pole)
    print("chybi:", chybi)
    sys.exit(1 if chybi else 0)


if __name__ == "__main__":
    {"slozit": slozit, "nove": nove, "over": over}[sys.argv[1]]()
