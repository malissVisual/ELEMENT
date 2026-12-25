"""Slozi sablony hladkych mazlicku pro hru: src/shared/PetiModely/<id druhu>.model.json

Vstupy: builds/modely-bloky/<druh>/ (dily.json a glb z tools/blender/pevni/<druh>.py) a tools/blender/nahrane.json s cisly
nahranych siti: { "Cindrake": { "textura": 123, "Baby": { "Body": { "sit": 456, "rozmer": [x, y, z] }, ... }, ... } }.
Bez nahranych siti druh vynecha a hra ho dal stavi z kostek.
Pouziti: py -3 -I tools/peti_modely.py [--zkouska SLOZKA]   (zkouska: vsech deset druhu s vymyslenymi cisly mimo src)
"""
import json, struct, sys
from io import BytesIO
from pathlib import Path
import numpy as np
from PIL import Image

KOREN = Path(__file__).resolve().parents[1]
MODELY = KOREN / 'builds/modely-bloky'
DRUHY = {'Cindrake': 'ohnivy', 'Puddlefin': 'vodni', 'Mossback': 'zemni', 'Zephyrl': 'vzdusny', 'Magmaw': 'lava',
         'Frostnip': 'led', 'Vapurr': 'para', 'Voltail': 'blesk', 'Bloomtail': 'priroda', 'Dunerake': 'pisek'}
PODOBY = ['Baby', 'Junior', 'Adult', 'Max']


def jmeno_ve_hre(druh, dil):
    """Jmena, podle kterych src/client/PohybMazlicka.luau pozna, s cim se dil hybe."""
    if dil == 'Head_Glow':
        return 'HeadGlow'  # hlava smi byt v modelu jen jedna
    zaklad = dil.split('_')[0]
    if zaklad == 'Nape':
        return 'Ruff'  # sije stoji s telem
    if zaklad == 'Wing' and druh == 'Magmaw':
        return 'Claw'
    if zaklad == 'Paw' and druh == 'Zephyrl':
        return 'Noha'  # dvounozec
    return zaklad


def barvy(glb):
    """Prumerna barva kazde site (0 az 1): barva zare, sochy a svetelne siluety pri promene."""
    b = glb.read_bytes()
    n = struct.unpack('<I', b[12:16])[0]
    j, data = json.loads(b[20:20 + n]), b[28 + n:]
    def pohled(i):
        p = j['bufferViews'][i]
        return data[p.get('byteOffset', 0):p.get('byteOffset', 0) + p['byteLength']]
    obraz = np.asarray(Image.open(BytesIO(pohled(j['images'][0]['bufferView']))).convert('RGB'), float) / 255
    v, s = obraz.shape[:2]
    ven = {}
    for uzel in j['nodes']:
        a = j['accessors'][j['meshes'][uzel['mesh']]['primitives'][0]['attributes']['TEXCOORD_0']]
        assert a['componentType'] == 5126 and 'byteStride' not in j['bufferViews'][a['bufferView']]
        uv = np.frombuffer(pohled(a['bufferView']), '<f4', a['count'] * 2, a.get('byteOffset', 0)).reshape(-1, 2)
        x, y = np.clip((uv * (s, v)).astype(int), 0, (s - 1, v - 1)).T
        ven[uzel['name']] = obraz[y, x].mean(0)
    return ven


def sablona(druh, nahrane):
    slozka = MODELY / druh.lower()
    dily = json.loads((slozka / (druh.lower() + '_dily.json')).read_text(encoding='utf-8'))
    podoby = []
    for i, podoba in enumerate(PODOBY, 1):
        p, barva, deti = dily[podoba], barvy(slozka / f'{druh}_{i}_{podoba}.glb'), []
        assert set(nahrane[podoba]) == set(p['dily']), (druh, podoba, set(nahrane[podoba]) ^ set(p['dily']))
        for dil, q in p['dily'].items():
            sit, zare = nahrane[podoba][dil], dil.endswith('Glow')
            vlastnosti = {
                'MeshId': f"rbxassetid://{sit['sit']}", 'InitialSize': sit['rozmer'], 'Size': q['velikost'],
                'Color': [round(float(c), 4) for c in barva[dil]], 'Material': 'Neon' if zare else 'SmoothPlastic',
                'Transparency': 1 if dil.startswith('Lid') else 0, 'Anchored': True, 'CanCollide': False, 'CanTouch': False, 'CanQuery': False,
                'CastShadow': dil.split('_')[0] in ('Body', 'Head', 'Nape', 'Paw', 'Wing', 'Tail') and not zare,
            }
            if not zare:  # Neon s texturou nesviti, zare ma jen barvu
                vlastnosti['TextureID'] = f"rbxassetid://{nahrane['textura']}"
            deti.append({'name': jmeno_ve_hre(druh, dil), 'className': 'MeshPart', 'properties': vlastnosti,
                         'attributes': {'Stred': {'Vector3': q['stred']}, 'Kloub': {'Vector3': q['pivot']}}})
        podoby.append({'name': str(i), 'className': 'Folder', 'attributes': {'Krok': {'Float64': p['krok']}}, 'children': deti})
    return {'className': 'Folder', 'children': podoby}


def main():
    zkouska = '--zkouska' in sys.argv
    if zkouska:
        cil, nahrane = Path(sys.argv[sys.argv.index('--zkouska') + 1]), {}
        for druh in DRUHY:
            d = json.loads((MODELY / druh.lower() / (druh.lower() + '_dily.json')).read_text(encoding='utf-8'))
            nahrane[druh] = {'textura': 1, **{p: {k: {'sit': 1, 'rozmer': q['velikost']} for k, q in d[p]['dily'].items()} for p in PODOBY}}
    else:
        cil, nahrane = KOREN / 'src/shared/PetiModely', json.loads((KOREN / 'tools/blender/nahrane.json').read_text(encoding='utf-8'))
    cil.mkdir(parents=True, exist_ok=True)
    for druh, cisla in nahrane.items():
        s = sablona(druh, cisla)
        (cil / (DRUHY[druh] + '.model.json')).write_text(json.dumps(s, separators=(',', ':')) + '\n', encoding='utf-8')
        print(druh, [len(p['children']) for p in s['children']])


main()
