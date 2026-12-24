"""Build a clean Studio-only copy without profile storage or paid passes.
Usage: python tools/studio_test.py path/to/rojo.exe [--pets] [--probe]
The original source tree and previous snapshots are never modified.
"""
import collections, datetime, re, shutil, subprocess, sys, tempfile
from pathlib import Path
from xml.etree import ElementTree as ET

root = Path(__file__).resolve().parents[1]
rojo = sys.argv[1] if len(sys.argv)>1 else 'rojo'
def swap(path, left, right, value):
    s = path.read_text(encoding='utf-8-sig')
    assert s.count(left)==1 and s.count(right)==1, (path,left,right)
    a,b = s.index(left),s.index(right)
    assert a < b
    path.write_text(s[:a]+value+'\n\n'+s[b:],encoding='utf-8')
def sources(tree):
    return collections.Counter(p.read_text(encoding='utf-8-sig').strip() for p in tree.rglob('*.luau'))
def build(d, label):
    src = sources(d/'src')
    assert all(v.startswith('--!strict') for v in src)
    for extension in ['rbxlx', 'rbxl']:
        subprocess.run([rojo,'build','default.project.json','-o',label+'.'+extension],cwd=d,check=True)
    x=ET.parse(d/(label+'.rbxlx'))
    content = collections.Counter(v.text.strip() for v in x.findall('.//Item/Properties/*[@name="Source"]'))
    assert content==src and sources(d/'src')==src, 'Missing or changed script'
    assert (d/(label+'.rbxl')).read_bytes().startswith(b'<roblox!')
    print(label,sum(src.values()),'matching scripts')

with tempfile.TemporaryDirectory(prefix='Element-Isles-QA-') as tmp:
    d=Path(tmp)
    shutil.copytree(root/'src',d/'src')
    shutil.copy2(root/'default.project.json',d)
    before=sources(d/'src')
    config=d/'src/shared/Config.luau'
    version=re.search(r'VERZE = "([0-9.]+)"',config.read_text(encoding='utf-8'))[1]
    stamp=datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
    build(d,'Preview')
    data=d/'src/server/Systems/Data.luau'
    swap(data,'local function novyZamek(): string','local function nacist(hrac: Player)','local function ulozit(_hrac: Player, _vzdy: boolean?, _uvolnit: boolean?) end')
    swap(data,'local data: DataHrace\n\tlocal sklad = uloziste','if hrac.Parent ~= Players then\n\t\treturn -- odesel','local data: DataHrace = noveData()')
    swap(data,'function Data.init()','function Data.start()', '''function Data.init()
    print("[TEST] Local session only. Saving and purchases are disabled.")
end''')
    s=config.read_text(encoding='utf-8')
    s,n=re.subn(r'((?:RYCHLE_LIHNUTI|DVOJITE_JIDLO|DRUHA_LIHEN) = )\d+',r'\g<1>0',s)
    assert n==3
    config.write_text(s,encoding='utf-8')
    # The purchase windows live in client/OknoPassy and client/OknoHnizda. No copy for testing may open a Robux prompt.
    for f in (d/'src/client').rglob('*.luau'):
        t=f.read_text(encoding='utf-8')
        u=re.sub(r'MarketplaceService:Prompt(?:GamePass|Product)Purchase\([^()\n]*\)','return',t)
        if u!=t: f.write_text(u,encoding='utf-8')
    for code in sources(d/'src'):
        assert not any(token in code for token in [':GetDataStore(', ':SetAsync(', ':UpdateAsync(', ':GetAsync(', ':PromptGamePassPurchase(',':PromptProductPurchase('])
    build(d,'LocalTest')
    names=['Preview.rbxl','LocalTest.rbxl']
    if '--probe' in sys.argv[2:]:
        # Carries the course bot. In Edit: loadstring(game.ReplicatedStorage.Shared.Probe.Source)()
        shutil.copy2(root/'tools/blackwake-test.luau',d/'src/shared/Probe.luau')
        # Two clients visiting each other: the same with Shared.VisitProbe
        shutil.copy2(root/'tools/navsteva-test.luau',d/'src/shared/VisitProbe.luau')
        shutil.copy2(root/'tools/rybareni-test.luau',d/'src/shared/FishProbe.luau')
        build(d,'ProbeTest')
        names.append('ProbeTest.rbxl')
        (d/'src/shared/Probe.luau').unlink()
        (d/'src/shared/VisitProbe.luau').unlink()
    if '--pets' in sys.argv[2:]:
        # Only the disposable copy gets the example island. Use the actual profile loader.
        swap(data, 'local data: DataHrace = noveData()', 'if hrac.Parent ~= Players then\n\t\treturn -- odesel', '''local data: DataHrace = opravit({
        verze = 3, startHotov = true, zony = {0, 0, 0}, zahony = {}, hrad = 2,
        -- Earth has the free fourth spot. Try Hatch and Feed immediately.
        lihen = {druh = "zemni", konec = os.time(), cas = 45}, jidlo = 100,
        habitaty = {
            {id=1, element="Ohen", uroven=2, o=1, x=-16, z=-19},
            {id=2, element="Voda", uroven=2, o=1, x=16, z=-19},
            {id=3, element="Zeme", uroven=3, o=1, x=18, z=20},
            {id=4, element="Vzduch", uroven=1, o=1, x=-15, z=17},
        },
        tvorove = {
            {id=1, druh="ohnivy", level=1, domov=1},
            {id=2, druh="ohnivy", level=10, domov=1},
            {id=3, druh="para", level=5, domov=1},
            {id=4, druh="vodni", level=1, domov=2},
            {id=5, druh="priroda", level=6, domov=2},
            {id=6, druh="led", level=10, domov=2},
            {id=7, druh="zemni", level=4, domov=3},
            {id=8, druh="lava", level=7, domov=3},
            {id=9, druh="pisek", level=10, domov=3},
            {id=10, druh="vzdusny", level=2, domov=4},
            {id=11, druh="blesk", level=8, domov=4},
        },
    })''')
        build(d,'StudsShowcase')
        names.append('StudsShowcase.rbxl')
    assert before==sources(root/'src'), 'Game changed during build. Run again.'
    out=root/'builds'/('Element-Isles-'+version+'-'+stamp)
    out.mkdir(parents=True,exist_ok=False)
    for name in names:
        shutil.copy2(d/name,out/name)
    print(out)
