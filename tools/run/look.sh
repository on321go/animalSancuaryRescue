#!/bin/bash
# Run a picture-taking script (see tools/run/looks) and keep its pictures.
# usage: tools/run/look.sh <script.gd> <absolute out dir>   (env passes through)
# The script saves to the SHOTS directory. Always give an absolute out dir.
G=${GODOT:?set GODOT to the Godot 4.7 binary}
here=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$2"; cd "$here"; cp "$1" tools/drivers/_tmp.gd
XDG_DATA_HOME=$2/data SHOTS=$2 timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --rendering-driver opengl3 --resolution 1280x720 -s tools/drivers/_tmp.gd 2>&1 | grep -a -v "^$\|Godot Engine\|OpenGL\|ERR_CANT_OPEN\|at: \|ALSA"
rm -f tools/drivers/_tmp.gd tools/drivers/_tmp.gd.uid
