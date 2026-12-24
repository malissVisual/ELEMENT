"""Dokonci dily UI z Blenderu: symboly zivlu na medailony, sklo na tlacitka, svetlo a tmavy stred pozadi. Vystup builds/ui/ikony/zivly/."""
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageEnhance
import os
Z = 'builds/ui/zivly/'; OUT = 'builds/ui/ikony/zivly/'; os.makedirs(OUT, exist_ok=True)
at = Image.open('builds/ui/ikony/nahrat/ikony_nove.png').convert('RGBA')
def ikona(i, v): i -= 1; return at.crop((i % 8 * 128, i // 8 * 128, i % 8 * 128 + 128, i // 8 * 128 + 128)).resize((v, v), Image.LANCZOS)
def obla(w, h, r, k=4):
    m = Image.new('L', (w * k, h * k)); ImageDraw.Draw(m).rounded_rectangle((0, 0, w * k - 1, h * k - 1), r * k, fill=255); return m.resize((w, h), Image.LANCZOS)
ram = Image.open(Z + 'ram.png').convert('RGBA')
for i, x, y in ((30, 140, 140), (31, 884, 140), (32, 140, 884), (33, 884, 884)):
    v = 84; ic = ikona(i, v); a = ic.split()[3]
    st = Image.new('RGBA', ram.size); st.paste((20, 5, 20, 150), (x - v // 2, y - v // 2 + 5), a); ram.alpha_composite(st.filter(ImageFilter.GaussianBlur(4))); ram.alpha_composite(ic, (x - v // 2, y - v // 2))
    # odlesk skla pres symbol
    od = Image.new('RGBA', ram.size); ImageDraw.Draw(od).ellipse((x - 42, y - 51, x + 42, y - 9), fill=(255, 255, 255, 80)); ram.alpha_composite(od.filter(ImageFilter.GaussianBlur(3)))
ram.save(OUT + 'ram.png')
def sklo(jm, okraj, r):
    """Pruhledny prekryv: svetlo nahore, stin dole, zlaty okraj. Barva tlacitka prosvita ze hry."""
    o = Image.open(Z + jm + '.png').convert('RGBA'); w, h = o.size; x = okraj; W, H = w - 2 * x, h - 2 * x; m = obla(W, H, r)
    g = Image.new('RGBA', (W, H)); px = ImageDraw.Draw(g)
    for j in range(H):
        u = j / H; px.line((0, j, W, j), fill=(255, 255, 255, int(120 - 170 * u)) if u < .48 else (0, 0, 0, int(26 + 60 * max(0, (u - .6) / .4) ** 1.5)))
    g.putalpha(ImageChops.multiply(g.split()[3], m)); vn = ImageChops.subtract(m, m.filter(ImageFilter.GaussianBlur(9))); st = Image.new('RGBA', (W, H), (0, 0, 0, 0)); st.putalpha(vn.point(lambda q: int(q * 1.1))); g.alpha_composite(st)
    lesk = Image.new('L', (W, H)); ImageDraw.Draw(lesk).rounded_rectangle((r * .55, H * .10, W - r * .55, H * .24), H * .07, fill=120); g.alpha_composite(Image.merge('RGBA', [Image.new('L', (W, H), 255)] * 3 + [lesk.filter(ImageFilter.GaussianBlur(3))]))
    v = Image.new('RGBA', (w, h)); v.alpha_composite(g, (x, x)); v.alpha_composite(o); v.save(OUT + jm + '.png')
sklo('tlacitko', 16, 55); sklo('dlazdice', 16, 55)
for n in ('karta', 'lista', 'mena'): Image.open(Z + n + '.png').save(OUT + n + '.png')
# pozadi okna: ztlumeny stred, at je obsah citelny; karty zustavaji plne barevne
for e, sila in (('Ohen', .62), ('Voda', .30), ('Zeme', .34), ('Vzduch', .22)):
    b = Image.open(Z + 't_' + e + '.png').convert('RGB'); w, h = b.size; m = Image.new('L', (w, h)); ImageDraw.Draw(m).rounded_rectangle((w * .13, h * .16, w * .87, h * .84), 90, fill=int(255 * sila)); m = m.filter(ImageFilter.GaussianBlur(75))
    tm = {'Ohen': (34, 8, 14), 'Voda': (5, 22, 70), 'Zeme': (6, 32, 16), 'Vzduch': (18, 44, 120)}[e]; b = Image.composite(Image.new('RGB', (w, h), tm), b, m); b.resize((1024, 576), Image.LANCZOS).save(OUT + 't_' + e + '.png')
    k = Image.open(Z + 'k_' + e + '.png').convert('RGB'); w, h = k.size; l = Image.new('L', (w, h)); ImageDraw.Draw(l).ellipse((w * .14, h * .16, w * .86, h * .72), fill=125 if e == 'Ohen' else 90); l = l.filter(ImageFilter.GaussianBlur(60))
    sv = {'Ohen': (255, 170, 70), 'Voda': (120, 225, 255), 'Zeme': (190, 240, 110), 'Vzduch': (225, 245, 255)}[e]; k = Image.composite(Image.new('RGB', (w, h), sv), k, l); k.save(OUT + 'k_' + e + '.png')
# ---- Obrazky k nahrani: builds/ui/ikony/nahrat/. Polohy vyrezu opisuje client/Zivly.luau.
N = 'builds/ui/ikony/nahrat/'; os.makedirs(N, exist_ok=True); ZD = 'art/ui-zivly/zdroj/'
def otevri(p): return Image.open(p).convert('RGBA')
def lepsi(im):  # barva pod pruhlednymi okraji, jinak ma obrazek ve hre tmavy lem
    a = im.split()[3]; b = im.copy()
    for r in (2, 4, 8): bl = im.filter(ImageFilter.GaussianBlur(r)); k = bl.split()[3].point(lambda q: 255 if q > 3 else 0); b = Image.composite(b, bl, a.point(lambda q: 255 if q > 128 else 0)) if r == 2 else b
    b.putalpha(a); return b
otevri(OUT + 'ram.png').save(N + 'ram.png', optimize=True)
for e in ('Ohen', 'Voda', 'Zeme', 'Vzduch'): Image.open(OUT + 't_' + e + '.png').convert('RGB').save(N + 't_' + e + '.png', optimize=True)
d = Image.new('RGBA', (1024, 1024))
for n, x, y in (('karta', 0, 0), ('tlacitko', 512, 0), ('dlazdice', 512, 192), ('mena', 0, 520), ('lista', 0, 656)): d.paste(otevri(OUT + n + '.png'), (x, y))
d.save(N + 'dily.png', optimize=True)
k = Image.new('RGB', (1024, 1024))
for i, e in enumerate(('Ohen', 'Voda', 'Zeme', 'Vzduch')): k.paste(Image.open(OUT + 'k_' + e + '.png').convert('RGB').resize((512, 512), Image.LANCZOS), (i % 2 * 512, i // 2 * 512))
k.save(N + 'karty.png', optimize=True)
# uvod: ctyri sikme pruhy pres 2048 x 1024, rozdelene na dve pulky
W, H = 2048, 1024; u = Image.new('RGB', (W, H)); SK = 73
for i, e in enumerate(('Ohen', 'Voda', 'Zeme', 'Vzduch')):
    b = Image.open(Z + 'k_' + e + '.png').convert('RGB'); v = 512 + 2 * SK + 60; b = b.resize((int(H * b.width / b.height), H), Image.LANCZOS); x0 = (b.width - v) // 2 if b.width > v else 0; b = b.crop((x0, 0, x0 + v, H))
    m = Image.new('L', (W, H)); x = i * 512; ImageDraw.Draw(m).polygon([(x + SK if i else -9, 0), (x + 512 + SK if i < 3 else W + 9, 0), (x + 512 - SK if i < 3 else W + 9, H), (x - SK if i else -9, H)], fill=255)
    c = Image.new('RGB', (W, H)); c.paste(b, (x - SK - 30, 0)); u = Image.composite(c, u, m)
st = Image.new('RGBA', (W * 2, H * 2)); q = ImageDraw.Draw(st)
for i in (1, 2, 3):
    x = i * 1024
    for s, c in ((17, (70, 30, 8)), (13, (168, 98, 24)), (9, (240, 180, 70)), (4, (255, 240, 185))): q.line((x + 2 * SK - (3 if s < 9 else 0), -9, x - 2 * SK - (3 if s < 9 else 0), 2 * H + 9), fill=c + (255,), width=s)
st = st.resize((W, H), Image.LANCZOS); zare = Image.new('RGBA', (W, H), (255, 190, 80, 0)); zare.putalpha(st.split()[3].filter(ImageFilter.GaussianBlur(16)).point(lambda a: min(255, int(a * 1.6))))
u = u.convert('RGBA'); u.alpha_composite(zare); u.alpha_composite(st)
sp = Image.new('RGBA', (W, H)); q = ImageDraw.Draw(sp)
for y in range(H): q.line((0, y, W, y), fill=(10, 4, 18, int(215 * max(0, (y / H - .62) / .38) ** 1.2)))
u.alpha_composite(sp); u = u.convert('RGB'); u.crop((0, 0, 1024, 1024)).save(N + 'uvod_L.png', optimize=True); u.crop((1024, 0, 2048, 1024)).save(N + 'uvod_P.png', optimize=True)
p = Image.new('RGBA', (1024, 1024)); lo = otevri(ZD + 'logo.png'); bb = lo.getbbox(); lo = lo.crop(bb); lo = lo.resize((740, int(lo.height * 740 / lo.width)), Image.LANCZOS); print('logo', lo.size); p.paste(lo, (142, 2))
for i, n in enumerate(('Cindrake_3_Adult', 'Puddlefin_3_Adult', 'Mossback_3_Adult', 'Zephyrl_4_Max')):
    o = otevri(ZD + n + '.png'); o = o.crop(o.getbbox()); f = min(336 / o.width, 330 / o.height) if False else min(500 / o.width, 326 / o.height); o = o.resize((int(o.width * f), int(o.height * f)), Image.LANCZOS); p.paste(o, (i % 2 * 512 + (512 - o.width) // 2, 356 + i // 2 * 334 + 330 - o.height))
p.save(N + 'uvod_pety.png', optimize=True)
