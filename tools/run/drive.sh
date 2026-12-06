#!/bin/bash
# Run one driver on a Linux machine with no screen (a cloud session).
# usage: tools/run/drive.sh <driver name without .gd> <phase 1|2> [tag]
# Needs GODOT (the Godot 4.7 binary) and xvfb-run. Logs and pictures go to
# $RUN_OUT/<tag>/<driver>/ (RUN_OUT defaults to /tmp/sanctuary-runs). Phase 1
# starts from an empty save; phase 2 reuses phase 1's save, so run it after.
G=${GODOT:?set GODOT to the Godot 4.7 binary}
here=$(cd "$(dirname "$0")/../.." && pwd)
d=$1; p=$2; tag=${3:-base}
D=${RUN_OUT:-/tmp/sanctuary-runs}/$tag/$d; [ "$p" = 1 ] && rm -rf "$D"; mkdir -p "$D/shots"
cd "$here"
XDG_DATA_HOME=$D SHOTS=$D/shots PHASE=$p timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --rendering-driver opengl3 --resolution 1280x720 -s tools/drivers/$d.gd > "$D/p$p.log" 2>&1
echo "$d p$p exit=$? $(grep -a -E '^FAILS' "$D/p$p.log" | tail -1) fail_lines=$(grep -a -c '^FAIL ' "$D/p$p.log")"
