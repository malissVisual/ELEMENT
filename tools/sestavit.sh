#!/usr/bin/env bash
# Kontrola zdroje a zkusebni place do builds/zivot. Funguje na kazdem PC, kde je Python a Rojo (viz docs/Druhy pocitac).
set -e
cd "$(dirname "$0")/.."
rojo="$HOME/.rojo/bin/rojo.exe"; [ -f "$rojo" ] || rojo=rojo
[ -f "$rojo" ] && rojo=$(cygpath -w "$rojo")
py -3 -I tools/luau_check.py | tail -4
py -3 -I tools/studio_test.py "$rojo" | tail -1
f=$(ls -td builds/Element-Isles-*/ | head -1); t=$(date +%H%M%S); mkdir -p builds/zivot
cp "$f/LocalTest.rbxl" "builds/zivot/LocalTest-$t.rbxl"; echo "builds/zivot/LocalTest-$t.rbxl"
