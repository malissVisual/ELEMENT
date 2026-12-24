"""Kontrola Luau bez Studia: syntaxe, neznama jmena, pocet mistnich promennych (limit 200).

Pouziti:  py -3 -I tools/luau_check.py [soubory nebo slozky]   (vychozi src)
Typy jen preskoci. Nenahrazuje kontrolu typu ani Play ve Studiu.
"""
import re
import sys
from pathlib import Path

GLOBALY = set("""game workspace script plugin shared _G _VERSION Enum Instance Vector2 Vector3 Vector2int16 Vector3int16 CFrame Color3
BrickColor UDim UDim2 Ray Rect Region3 Region3int16 NumberRange NumberSequence NumberSequenceKeypoint ColorSequence
ColorSequenceKeypoint TweenInfo RaycastParams OverlapParams PhysicalProperties Random DateTime Font Axes Faces PathWaypoint
DockWidgetPluginGuiInfo CatalogSearchParams FloatCurveKey RotationCurveKey SharedTable Content Path2DControlPoint
assert error getfenv getmetatable ipairs loadstring newproxy next pairs pcall print rawequal rawget rawlen rawset require select
setfenv setmetatable tonumber tostring type typeof unpack warn xpcall tick time wait spawn delay elapsedTime settings UserSettings
math string table task os coroutine debug utf8 bit32 buffer vector""".split())
SLOVA = set("and break do else elseif end false for function if in local nil not or repeat return then true until while".split())
TOKEN = re.compile(r"""
 (?P<ws>\s+)|(?P<kom>--(?:\[(?P<eq>=*)\[.*?\](?P=eq)\]|[^\n]*))|(?P<dl>\[(?P<e2>=*)\[.*?\](?P=e2)\])
 |(?P<cis>0[xX][0-9a-fA-F_]+|0[bB][01_]+|(?:\d[\d_]*\.?[\d_]*|\.\d[\d_]*)(?:[eE][+-]?\d+)?)
 |(?P<jm>[A-Za-z_]\w*)|(?P<ret>"(?:\\z\s*|\\.|[^"\\\n])*"|'(?:\\z\s*|\\.|[^'\\\n])*')
 |(?P<op>\.\.\.|\.\.=|//=|\.\.|//|==|~=|<=|>=|->|::|\+=|-=|\*=|/=|%=|\^=|[-+*/%^\#=<>(){}\[\];:,.?|&@])
""", re.X | re.S)
VAZBA = {"or": (1, 2), "and": (3, 4), "<": (5, 6), ">": (5, 6), "<=": (5, 6), ">=": (5, 6), "~=": (5, 6), "==": (5, 6),
         "..": (9, 8), "+": (10, 11), "-": (10, 11), "*": (12, 13), "/": (12, 13), "//": (12, 13), "%": (12, 13), "^": (17, 16)}
PRIRAZENI = {"=", "+=", "-=", "*=", "/=", "//=", "%=", "^=", "..="}


class Chyba(Exception):
    pass


def tokeny(s, radek=1):
    out, i = [], 0
    while i < len(s):
        if s[i] == "`":  # vkladany retezec: vyrazy ve slozenych zavorkach se ctou zvlast
            casti, i, od = [], i + 1, radek
            while True:
                if i >= len(s) or s[i] == "\n":
                    raise Chyba(f"{radek}: neukonceny retezec `")
                if s[i] == "\\":
                    i += 2
                elif s[i] == "`":
                    i += 1
                    break
                elif s[i] == "{":
                    hl, j = 1, i + 1
                    while hl:
                        if j >= len(s):
                            raise Chyba(f"{radek}: neukoncena zavorka v `")
                        if s[j] in "\"'":
                            m = TOKEN.match(s, j)
                            if not m:
                                raise Chyba(f"{radek}: retezec v `")
                            j = m.end()
                            continue
                        if s[j] == "`":
                            k = j + 1
                            while s[k] != "`":
                                k += 1
                            j = k + 1
                            continue
                        hl += {"{": 1, "}": -1}.get(s[j], 0)
                        j += 1
                    casti.append(tokeny(s[i + 1:j - 1], radek))
                    i = j
                else:
                    i += 1
            out.append(("vlozeny", casti, od))
            continue
        m = TOKEN.match(s, i)
        if not m:
            raise Chyba(f"{radek}: necekany znak {s[i]!r}")
        druh = m.lastgroup if m.lastgroup not in ("eq", "e2") else ("kom" if m.group("kom") else "dl")
        if m.group("ws") is None and m.group("kom") is None:
            t = m.group()
            if m.group("jm"):
                out.append(("slovo" if t in SLOVA else "jm", t, radek))
            elif m.group("op"):
                out.append(("op", t, radek))
            else:
                out.append(("cis" if m.group("cis") else "ret", t, radek))
        radek += m.group().count("\n")
        i = m.end()
    out.append(("konec", "<konec>", radek))
    return out


class Cteni:
    def __init__(self, t):
        self.t, self.i, self.nalezy = t, 0, []
        self.rozsahy, self.pocty = [set()], [[0, 0]]

    def h(self, k=0):
        return self.t[min(self.i + k, len(self.t) - 1)]

    def je(self, *x):
        d, v, _ = self.h()
        return d in ("op", "slovo") and v in x

    def jm(self, v=None):
        return self.h()[0] == "jm" and (v is None or self.h()[1] == v)

    def dal(self):
        t = self.h()
        self.i += 1
        return t

    def vem(self, x):
        if self.je(x):
            return self.dal()
        return None

    def chci(self, x):
        if not self.je(x):
            raise Chyba(f"{self.h()[2]}: cekam '{x}', je tu '{self.h()[1]}'")
        return self.dal()

    def jmeno(self):
        if self.h()[0] != "jm":
            raise Chyba(f"{self.h()[2]}: cekam jmeno, je tu '{self.h()[1]}'")
        return self.dal()[1]

    def mistni(self, j):
        self.rozsahy[-1].add(j)
        p = self.pocty[-1]
        p[0] += 1
        if p[0] > 200 and p[1] <= 200:
            self.nalezy.append(f"{self.h()[2]}: vic nez 200 mistnich promennych v jedne funkci")
        p[1] = max(p[1], p[0])

    def blok(self, *konce, predem=(), po=None):
        self.rozsahy.append(set())
        pred = self.pocty[-1][0]
        for j in predem:
            self.mistni(j)
        while not (self.h()[0] == "konec" or self.je(*konce)):
            if self.je("return"):
                self.dal()
                if not (self.h()[0] == "konec" or self.je(";", *konce)):
                    self.vyrazy()
                self.vem(";")
                if not (self.h()[0] == "konec" or self.je(*konce)):
                    raise Chyba(f"{self.h()[2]}: prikaz za return")
                break
            self.prikaz()
            self.vem(";")
        if po:
            po()
        self.rozsahy.pop()
        self.pocty[-1][0] = pred

    def prikaz(self):
        while self.je("@"):
            self.dal()
            self.jmeno()
        if self.vem("local"):
            if self.vem("function"):
                self.mistni(self.jmeno())
                return self.funkce()
            jmena = [self.vazba()]
            while self.vem(","):
                jmena.append(self.vazba())
            if self.vem("="):
                self.vyrazy()
            for j in jmena:
                self.mistni(j)
        elif self.vem("if"):
            self.vyraz()
            self.chci("then")
            self.blok("elseif", "else", "end")
            while self.vem("elseif"):
                self.vyraz()
                self.chci("then")
                self.blok("elseif", "else", "end")
            if self.vem("else"):
                self.blok("end")
            self.chci("end")
        elif self.vem("while"):
            self.vyraz()
            self.chci("do")
            self.blok("end")
            self.chci("end")
        elif self.vem("do"):
            self.blok("end")
            self.chci("end")
        elif self.vem("repeat"):
            def podminka():
                self.chci("until")
                self.vyraz()
            self.blok("until", po=podminka)
        elif self.vem("for"):
            jmena = [self.vazba()]
            if self.vem("="):
                self.vyrazy()
            else:
                while self.vem(","):
                    jmena.append(self.vazba())
                self.chci("in")
                self.vyrazy()
            self.chci("do")
            self.blok("end", predem=jmena)
            self.chci("end")
        elif self.vem("function"):
            r = self.h()[2]
            j = self.jmeno()
            if self.je(".", ":"):
                self.zname(j, r)
            elif not any(j in x for x in self.rozsahy):
                self.nalezy.append(f"{r}: globalni funkce {j}")
            metoda = False
            while self.je(".", ":"):
                metoda = self.dal()[1] == ":"
                self.jmeno()
            self.funkce(metoda)
        elif self.vem("break"):
            pass
        elif self.jm("continue") and not (self.h(1)[0] in ("op", "ret") and self.h(1)[1] in ("=", ".", "(", ",", ":", "[")):
            self.dal()
        elif (self.jm("type") and self.h(1)[0] == "jm") or (self.jm("export") and self.h(1)[1] == "type"):
            if self.jm("export"):
                self.dal()
            self.dal()
            self.jmeno()
            self.generika()
            self.chci("=")
            self.typ()
        else:
            r = self.h()[2]
            volani = self.primarni()
            if self.je(","):
                while self.vem(","):
                    self.primarni()
                self.chci("=")
                self.vyrazy()
            elif self.h()[0] == "op" and self.h()[1] in PRIRAZENI:
                if volani:
                    raise Chyba(f"{r}: prirazeni do volani")
                self.dal()
                self.vyrazy()
            elif not volani:
                raise Chyba(f"{r}: vyraz neni prikaz (pobliz '{self.h()[1]}')")

    def vazba(self):
        j = self.jmeno()
        if self.vem(":"):
            self.typ()
        return j

    def funkce(self, metoda=False):
        self.generika()
        self.chci("(")
        par = ["self"] if metoda else []
        while not self.je(")"):
            if self.vem("..."):
                if self.vem(":"):
                    self.typ()
            else:
                par.append(self.vazba())
            if not self.vem(","):
                break
        self.chci(")")
        if self.vem(":"):
            self.navrat()
        self.pocty.append([0, 0])
        self.blok("end", predem=par)
        self.pocty.pop()
        self.chci("end")

    def zname(self, j, r):
        if j not in GLOBALY and not any(j in x for x in self.rozsahy):
            self.nalezy.append(f"{r}: nezname jmeno {j}")

    def vyrazy(self):
        self.vyraz()
        while self.vem(","):
            self.vyraz()

    def vyraz(self, nejmin=0):
        if self.je("not", "-", "#"):
            self.dal()
            self.vyraz(14)
        else:
            self.jednoduchy()
        while True:
            if self.je("::"):
                self.dal()
                self.typ()
                continue
            v = VAZBA.get(self.h()[1]) if self.h()[0] in ("op", "slovo") else None
            if not v or v[0] < nejmin:
                return
            self.dal()
            self.vyraz(v[1])

    def jednoduchy(self):
        d, v, r = self.h()
        if d in ("cis", "ret") or self.je("nil", "true", "false", "..."):
            self.dal()
        elif d == "vlozeny":
            self.vlozeny()
        elif self.vem("function"):
            self.funkce()
        elif self.je("{"):
            self.tabulka()
        elif self.vem("if"):
            self.vyraz()
            self.chci("then")
            self.vyraz()
            while self.vem("elseif"):
                self.vyraz()
                self.chci("then")
                self.vyraz()
            self.chci("else")
            self.vyraz()
        else:
            self.primarni()

    def vlozeny(self):
        for cast in self.dal()[1]:
            c = Cteni(cast)
            c.rozsahy, c.nalezy, c.pocty = self.rozsahy, self.nalezy, self.pocty
            c.vyraz()
            if c.h()[0] != "konec":
                raise Chyba(f"{c.h()[2]}: zbytek ve vlozenem retezci '{c.h()[1]}'")

    def tabulka(self):
        self.chci("{")
        while not self.je("}"):
            if self.vem("["):
                self.vyraz()
                self.chci("]")
                self.chci("=")
            elif self.h()[0] == "jm" and self.h(1)[:2] == ("op", "="):
                self.dal()
                self.dal()
            self.vyraz()
            if not (self.vem(",") or self.vem(";")):
                break
        self.chci("}")

    def primarni(self):
        d, v, r = self.h()
        if self.vem("("):
            self.vyraz()
            self.chci(")")
        elif d == "jm":
            self.dal()
            self.zname(v, r)
        else:
            raise Chyba(f"{r}: necekane '{v if d != 'vlozeny' else '`'}'")
        volani = False
        while True:
            if self.vem("."):
                self.jmeno()
                volani = False
            elif self.vem("["):
                self.vyraz()
                self.chci("]")
                volani = False
            elif self.je(":", "(", "{") or self.h()[0] in ("ret", "vlozeny"):
                if self.je("(") and self.i and self.h()[2] != self.t[self.i - 1][2]:
                    self.nalezy.append(f"{self.h()[2]}: radek zacina zavorkou, Luau ho cte jako volani predchoziho radku")
                if self.vem(":"):
                    self.jmeno()
                if self.vem("("):
                    if not self.je(")"):
                        self.vyrazy()
                    self.chci(")")
                elif self.je("{"):
                    self.tabulka()
                elif self.h()[0] == "vlozeny":
                    self.vlozeny()
                elif self.h()[0] == "ret":
                    self.dal()
                else:
                    raise Chyba(f"{self.h()[2]}: cekam volani metody")
                volani = True
            else:
                return volani

    # --- typy (jen preskocit) ---
    def generika(self):
        if self.vem("<"):
            while not self.je(">"):
                self.jmeno()
                self.vem("...")
                if self.vem("="):
                    self.typ()
                if not self.vem(","):
                    break
            self.chci(">")

    def navrat(self):
        self.typ()

    def typ(self):
        self.vem("|") or self.vem("&")
        while True:
            self.zaklad()
            while self.vem("?"):
                pass
            if not (self.vem("|") or self.vem("&")):
                return

    def zaklad(self):
        if self.je("<"):
            self.generika()
        if self.vem("..."):
            return self.typ()
        if self.vem("{"):
            while not self.je("}"):
                if self.vem("["):
                    self.typ()
                    self.chci("]")
                    self.chci(":")
                    self.typ()
                else:
                    if self.jm("read") or self.jm("write"):
                        if self.h(1)[0] == "jm" or self.h(1)[1] == "[":
                            self.dal()
                            continue
                    if self.h()[0] == "jm" and self.h(1)[:2] == ("op", ":"):
                        self.dal()
                        self.dal()
                    self.typ()
                if not (self.vem(",") or self.vem(";")):
                    break
            self.chci("}")
        elif self.vem("("):
            while not self.je(")"):
                if self.h()[0] == "jm" and self.h(1)[:2] == ("op", ":"):
                    self.dal()
                    self.dal()
                self.typ()
                if not self.vem(","):
                    break
            self.chci(")")
            if self.vem("->"):
                self.navrat()
        elif self.jm("typeof"):
            self.dal()
            self.chci("(")
            self.vyraz()
            self.chci(")")
        elif self.h()[0] == "ret" or self.je("nil", "true", "false"):
            self.dal()
        else:
            self.jmeno()
            if self.vem("."):
                self.jmeno()
            if self.vem("<"):
                while not self.je(">"):
                    self.typ()
                    if not self.vem(","):
                        break
                self.chci(">")


def main():
    cesty = [Path(a) for a in sys.argv[1:]] or [Path("src")]
    soubory = [f for c in cesty for f in (sorted(c.rglob("*.luau")) if c.is_dir() else [c])]
    chyb = 0
    for f in soubory:
        try:
            c = Cteni(tokeny(f.read_text(encoding="utf-8")))
            c.blok()
            if c.h()[0] != "konec":
                raise Chyba(f"{c.h()[2]}: prebyva '{c.h()[1]}'")
            nalezy = c.nalezy
        except Chyba as e:
            nalezy = [f"SYNTAXE {e}"]
        for n in nalezy:
            chyb += 1
            print(f"{f.as_posix()}:{n}")
    print(f"{len(soubory)} souboru, {chyb} nalezu")
    return 1 if chyb else 0


if __name__ == "__main__":
    sys.exit(main())
