"""Obrazky okna Build k nahrani na Roblox: deska pro 9-slice a atlasy staveb.  py -3 -I obrazky.py
Polohy v atlasech cte src/client/ObrazkyOken.luau (vypise je tento skript)."""
from pathlib import Path
from PIL import Image, ImageDraw
import numpy as np
Z = Path(__file__).resolve().parent; VEN = Z.parents[2] / 'art/ui-bloky/okna'

def okraje(i, kroku=6):  # pruhledne body u kraje dostanou barvu sousedu, aby po zmenseni nebyl tmavy lem
    a = np.asarray(i).astype(float).copy(); plne = a[..., 3] > 0
    for _ in range(kroku):
        soucet = np.zeros_like(a[..., :3]); pocet = np.zeros(plne.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            m = np.roll(plne, (dy, dx), (0, 1)); soucet += np.roll(a[..., :3], (dy, dx), (0, 1)) * m[..., None]; pocet += m
        novy = ~plne & (pocet > 0); a[novy, :3] = soucet[novy] / pocet[novy][:, None]; plne |= novy
    return Image.fromarray(a.round().astype('uint8'), 'RGBA')

def zdroj(j):
    f = Z.parents[2] / 'builds/stavby-studs' / f'{j}.png'  # vykresli ren.py
    return Image.open(f).convert('RGBA')

# 1) deska: seriznuty levy horni a pravy dolni roh 32 px, strana 96
N, C, K = 96, 32, 8
m = Image.new('L', (N * K, N * K), 0)
ImageDraw.Draw(m).polygon([(C * K, 0), (N * K, 0), (N * K, (N - C) * K), ((N - C) * K, N * K), (0, N * K), (0, C * K)], fill=255)
d = Image.new('RGBA', (N, N), (255, 255, 255, 255)); d.putalpha(m.resize((N, N), Image.BOX)); d.save(VEN / 'deska.png')

# 2) velke stavby: vyrez [y0, y1] ctvercoveho snimku, dve pod sebou
Y0, Y1, W = .195, .86, 752; H = round(W * (Y1 - Y0))
for cislo, dva in ((1, ('Ohen', 'Voda')), (2, ('Zeme', 'Vzduch'))):
    a = Image.new('RGBA', (1024, 1024))
    for i, e in enumerate(dva):
        s = zdroj('habitat_' + e); n = s.width
        assert s.getbbox()[1] >= Y0 * n and s.getbbox()[3] <= Y1 * n, (e, s.getbbox(), n)
        a.paste(s.resize((W, W), Image.LANCZOS).crop((0, round(W * Y0), W, round(W * Y0) + H)), (4, 4 + i * (H + 8)))
        print(e, 'velke', cislo, (4, 4 + i * (H + 8), W, H))
    okraje(a).save(VEN / f'stavby_velke_{cislo}.png')
a = Image.new('RGBA', (1024, 1024))
for i, j in enumerate(('dojo', 'farma', 'arena', 'chovna')):
    a.paste(zdroj(j).resize((504, 504), Image.LANCZOS), (4 + i % 2 * 512, 4 + i // 2 * 512))
okraje(a).save(VEN / 'stavby_velke_3.png')

# 3) male dlazdice 4 x 4 po 256
a = Image.new('RGBA', (1024, 1024))
for i, j in enumerate(('habitat_Ohen', 'habitat_Voda', 'habitat_Zeme', 'habitat_Vzduch', 'dojo', 'farma', 'arena', 'chovna', 'strom')):
    a.paste(zdroj(j).resize((248, 248), Image.LANCZOS), (4 + i % 4 * 256, 4 + i // 4 * 256))
okraje(a).save(VEN / 'stavby_male.png')
