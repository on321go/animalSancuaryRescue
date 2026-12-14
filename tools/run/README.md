# Running the checks without a screen

For a cloud session on Linux (the Mac runs the game in Godot itself).

    export GODOT=/path/to/Godot_v4.7-stable_linux.x86_64
    $GODOT --headless --path . --import          # after a clone, or after pictures change
    tools/run/drive.sh drive_town 1 mytag        # one driver, phase 1
    tools/run/all.sh mytag > out.txt             # everything, about twelve minutes
    grep -v "FAILS 0 fail_lines=0" out.txt       # what needs looking at

Logs and pictures land in `$RUN_OUT/<tag>/<driver>/` (default `/tmp/sanctuary-runs`).

`look.sh` runs a script from `looks/` that walks the game somewhere and saves pictures, to see a
change with your own eyes:

    PLACES="a,264,83;b,270,89" TIMES="day,night" tools/run/look.sh tools/run/looks/shots.gd /tmp/look1
    tools/run/look.sh tools/run/looks/rooms.gd /tmp/look2

`shots.gd` takes a picture at each named cell at each time; `rain.gd` takes each named cell (PLACES) dry, in rain by day and in rain at night, then the room at the sanctuary and the settings while it rains; the others set up one feature (the
shop, the home's rooms, arranging furniture, the drawer, the townsfolk) and take pictures of it.

The picture sheet is rebuilt with `python3 tools/make_pixel_world.py <art_assets dir>` and the
townsfolk with `python3 tools/make_pixel_people.py <art_assets dir>`, and the attack test's pictures
(the girl's bow-arm, casting, lunge and raised-fists stances, the bow, the staff, the sword, the dummy, the effects) with
`python3 tools/make_pixel_attack.py <art_assets dir>`; all need the packs, which
are on Joey's Mac in `art_assets` and not in git. Run the import line above afterwards.
