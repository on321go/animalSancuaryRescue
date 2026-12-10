#!/bin/bash
# Run every driver (phase 1, and phase 2 for those that have one), then the
# unit tests. About twelve minutes. usage: tools/run/all.sh [tag]
# A line that does not end "FAILS 0 fail_lines=0" needs looking at:
#   tools/run/all.sh mytag > out.txt; grep -v "FAILS 0 fail_lines=0" out.txt
G=${GODOT:?set GODOT to the Godot 4.7 binary}
here=$(cd "$(dirname "$0")/../.." && pwd)
tag=${1:-all}
cd "$here"
# The drivers with a phase 2 (the rest stop on an error or hang with PHASE=2).
P2="drive_beds drive_land drive_build drive_pals_along drive_cart drive_pals_care drive_kindwoods drive_pens drive_pond drive_shop drive_pals drive_undo drive_pen drive_shed drive_pixels drive_home drive_store drive_arrange drive_rooms drive_copies drive_room drive_barn drive_barn_arrange drive_newhome drive_journey drive_reached drive_garden drive_crops drive_coop drive_chicks drive_fence drive_healing drive_joystick drive_rain $EXTRA2"
for f in tools/drivers/drive_*.gd; do d=$(basename $f .gd); tools/run/drive.sh $d 1 $tag; if echo " $P2 " | grep -q " $d "; then tools/run/drive.sh $d 2 $tag; fi; done
for t in tests/test_*.gd; do echo "$t: $(timeout 300 "$G" --path . --headless -s $t 2>&1 | grep -a -i -E 'fail|pass|ok' | tail -1)"; done
