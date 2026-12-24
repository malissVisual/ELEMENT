#!/usr/bin/env bash
# Kontrola zdroje a zkusebni place do builds/zivot. Windows (Git Bash) i Mac, viz docs/Druhy pocitac.
set -e
cd "$(dirname "$0")/.."
if command -v py >/dev/null; then python="py -3 -I"; else python="python3 -I"; fi
rojo=rojo
[ -f "$HOME/.rojo/bin/rojo.exe" ] && rojo=$(cygpath -w "$HOME/.rojo/bin/rojo.exe")
$python tools/luau_check.py | tail -4
$python tools/studio_test.py "$rojo" | tail -1
f=$(ls -td builds/Element-Isles-*/ | head -1); t=$(date +%H%M%S); mkdir -p builds/zivot
cp "$f/LocalTest.rbxl" "builds/zivot/LocalTest-$t.rbxl"; echo "builds/zivot/LocalTest-$t.rbxl"
