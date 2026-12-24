#!/bin/sh
# Sestaveni pracovni slozky pro foceni a zkousky: src + fotosceny jako Shared.Fotky, vysledek v builds/zivot.
# Pouziti: sh tools/fotky-build.sh <docasna slozka>
S="$1"
rm -rf "$S/src" "$S/tools"; mkdir -p "$S" builds/zivot
cp -r src tools default.project.json "$S/"
{ echo "--!strict"; echo "--!nocheck"; cat tools/fotky.luau; } > "$S/src/shared/Fotky.luau"
O=$(cd "$S" && py -3 -I tools/studio_test.py /c/Users/malis/.rojo/bin/rojo --probe | tail -1)
T=$(date +%H%M%S)
for f in LocalTest ProbeTest; do cp "$(cygpath -u "$O")/$f.rbxl" "builds/zivot/$f-$T.rbxl" && echo "builds/zivot/$f-$T.rbxl"; done
