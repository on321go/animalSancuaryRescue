# tools

Not part of the game. Godot ignores this folder (`.gdignore`), so nothing here is imported or exported.

## drivers/

Scripts that play the game by themselves to test it: they load `scenes/main.tscn`, send taps, and print `FAILS n`.
`drive_*.gd` each cover one feature; `measure*.gd` time the island rebuild and check the terrain cache.
`measure_draw.gd` stands the player at five places and prints how many things are drawn there, how many of them are ground, and the draw calls (the counts are the same on any machine; frame times here are from a software renderer and are not a phone's).
`drive_island.gd` checks the long home island: sections, rivers and crossings, that every run of every road and trail is straight with no cell joined only by a corner, that every part can be walked to,
the signs, and a walk from end to end. `drive_minimap.gd` checks the mini-map and how far the wagon's battery goes.
`drive_sleep.gd` checks the bedtime card with many animals in care. `drive_healing.gd` checks healing by stages and time played: a care round's last need starting a wait of four minutes (`CareSystem.MEND_SECONDS`), the ring under a mending animal filling (read from the screen), the next sun on its card and its dot on the bedtime card filling the same way, a night changing nothing and keeping a round part done, the stage ending and the animal turning ready in the middle of a day, a stage ending with nobody at the sanctuary (PHASE=2: the wait is saved, and a round finished under the old rules starts a full wait). `drive_rain.gd` checks rain as a look and a cycle: the weather's clock on its own (a dry spell of 10 to 20 minutes, a shower of 3 to 5, the fade over 20 seconds, a night's sleep changing nothing, what an older save gets), then read from the screen with everything paused and the node hidden and shown: streaks and splashes only while it rains, the grass wet (darker than the rain's light alone) while open water only loses the light, the cloud on the day dial, half the streaks half faded in, no fireflies or bats on a wet night, nothing and no dimming in the room at the sanctuary and the barn, the rain button in a debug build's settings, a new game starting dry (PHASE=2: rain and its time left come back from the save). `drive_wagon.gd` checks the wagon's seats. `drive_cart.gd` checks the wagon cart: one cart plan in the shop at a time,
building it from the tray onto the wagon, six then eight seats, riders along the cart, pals keeping clear of it, all eight
on an adopter's card, the wagon turning to face the way it drives with the cart, the seats and the pals' places mirrored,
and (PHASE=2) that the cart is saved. `drive_pals.gd` checks animal pals: the pal button and its question on a ready animal's card,
the pal space and its three spots, and (PHASE=2) that pals come back from the save and stay through a night.
`drive_pals_along.gd` checks the come-along button on a pal's card, pals following on foot, going through a sign
with the player, running beside the wagon, being sent home, and (PHASE=2) that who is along is saved. `drive_pals_back.gd` checks pals hanging back while a wild animal is out:
nothing given away while it hides, keeping their distance, no taps, and coming back once it is a friend or has hidden. `drive_pals_care.gd` checks the pet and treat buttons on a pal's card:
what makes a pal happy for the day and how it shows, that a berry is never wasted, a treat on an outing, and (PHASE=2)
that happy is saved and gone the next morning with nothing else changed. `drive_undo.gd` checks undoing a wrong adoption: the result screen changes nothing until it is closed,
the undo button goes back to choosing, the tick or a tap elsewhere makes it real, and (PHASE=2) a result left showing never happened. `drive_pixels.gd` checks that the game is pixel art with no other look:
no storybook sheet and no look to choose, the settings' three helper rows, the ground shader, the sheet and player pictures, all six species drawn from `art/animals/pixel`
with five coats each, a close-up picture for every coat and its use on the animal card but not in the world, and (PHASE=2) that it is the same after a relaunch and that an older save that named a look still loads.
`look_shots.gd` is not a test: it saves a picture at home, in the woods, in the marsh and in town, by day and by night, to look at.
`drive_kindwoods.gd` checks Kind Woods as filled in: the old tree and the stone circle in their places, blocking their cells, with clear ground round them and a way to walk there;
willows, light trees, toadstools and mossy rocks growing only there; 20 mushrooms each morning, picked into the bag by a tap and kept by the supply shed; and (PHASE=2) that they are saved.
`drive_duckpond.gd` checks Duck Pond as filled in: the ruined arch in its place between the lagoon and the sea, blocking its cells, with clear ground round it, a way to walk there and a way past it;
bare trees and giant marsh mushrooms growing only there, willows and mossy rocks there too, its bushes still there to hide in; and the cattail, reed and lily pad pictures in the sheet. No phase 2.
`drive_shermanmills.gd` checks Sherman Mills as filled in: the windmill, the barn and the hay shed in their places, blocking their cells, with clear ground round them and a way to walk there;
the fence on every cell round the meadow but the gate, the meadow open inside and reached only through the gate; saplings and young trees growing only there, beside grown trees and stumps. No phase 2.
`make_pixel_people.py <art_assets>` makes the townsfolk's pictures in `art/town/pixel` from the ten figures in `art_assets/town-people`: cut out, given a skin tone, shrunk to stand a little taller than the girl (each figure's arms and not-skin boxes are in its `PEOPLE` line; run Godot `--import` after). `drive_rooms.gd` checks the home's extra rooms: a shut door with a price in each side wall of the first room, a tap opens a card and the price adds the room, the fourth room only after the one it opens off, the doors light up and lead between the rooms, doorways are kept clear, indoors the view holds still on the room, a piece from the drawer is placed in the room the player is in, no lights are added (PHASE=2: the rooms and what is in them are saved, and a save from when the shop sold one room keeps it). `drive_arrange.gd` checks moving the furniture in the home: the hammer shows only there, a tap picks a piece and a tap on a marked place moves it, nothing may go on the doorway or shut the room off, rugs stay on the floor and wall pieces on the wall, the bed is slept in where it stands, what is bought waits in a drawer and is placed from it, a picked piece can be turned round or put away, but not the bed (PHASE=2: the places, the turn and what is put away are saved). `drive_store.gd` checks the shop: the hall's door leads into its room, black hides all but the room, the shopkeeper is tapped across the counter, it sells with no home in town too, a tile takes its price from the purse and stands the piece in the home, all ten leave every free square of the home reachable, mushrooms go into the purse, the drawer of pieces put away is beside the room, scrolls and shows all or one kind (PHASE=2: saved, and an older save's mushrooms move into the purse). `drive_town.gd` checks Morgan Town as redrawn: trees, bushes and odds and ends in the yards, the square and by the shop, trees and bushes on the town's grass round the streets with the roads in left open, an animal that bolts anywhere in town hiding in a bush in town, eight street lamps that leave the crossings open and add no lights, one or two of the morning's animals hiding in a yard corner, befriending allowed in town, a home's windows bright on the screen at night; every townsperson has a picture and two more stand in the square (cards show them from the waist up, from `<id>_bust.png`); eight townsfolk each at the gate of their own home and wishing, able between them to wish for all six kinds of animal; fourteen lots with a building and the square filling a grid five by three, no house walkable, the street in front of every lot reachable,
the square cobbled with the well and notice board, the shop found by a tap on the hall or the board at its door and opening, and a picture for every home. No phase 2.
`drive_copies.gd` checks more than one of a piece: twenty of a piece and no more, counting what the home starts with; each copy with its own id (`stool`, `stool#2`), place and turn;
the starter pieces' prices and the house plant sold as one piece; the store's tile no longer selling at twenty; copies waiting sharing one tile in the drawer; a place to sleep at every bed that is out,
and the last bed out not to be put away (PHASE=2: the copies, their places and the beds are saved, and a save from before copies loads as it was).
`drive_room.gd` checks the player's room at the sanctuary: there from the start with a bed, a rug and a house plant; the house door lights up and leads in, the door inside leads back out;
furniture is bought with no home in town and placed there; the room's last bed stays out, and its beds are counted apart from the home's; the bed opens the bedtime card and the next morning starts in the room
(PHASE=2: what was placed there is saved).
`drive_barn.gd` checks the barn at the sanctuary: always there and not one of the home's rooms; what stands in it blocks its cells and leaves every free square reachable; the barn's doors light up and lead in, the door inside leads back out to them;
the hammer shows there; the door between the barn and the player's room, both ways; the bell by the doors calls every animal in care in, but not one in the wagon; indoors they walk about, are fed by a tap, keep their beds, and a ready one's card offers no bed and no ride;
a newcomer stays outside; after a night they are still in the barn; the bell in the barn sends them back to their beds; one kept as a pal in the barn comes out to the pal space (PHASE=2: who is in the barn is saved).
`drive_barn_arrange.gd` checks arranging the barn: its 41 pieces are furniture (`Furniture.BARN`), each where it stood, 32 standing and 9 hanging; the hammer and the drawer's seventh kind;
a piece moved to the middle of the floor, turned and put away; a wall piece moved a column at a time at its own height, never over the door or the bell; no bed in the barn; shop furniture placed in the barn and a barn piece in the player's room;
any place offered leaves every free square reachable; the animals' way round a piece (`HomeRoom.barn_way`), none ever on a filled square, and one moving off a square a piece is put on (PHASE=2: all of it is saved).
`drive_newhome.gd` checks Joey's home furniture and what came with it: the 23 pieces each with a picture, a name of its own, a kind and a price from 2 to 15; all 41 barn pieces priced and on sale;
the drawer's eleven kinds in four rows of three with the pantry, dish shelf, fireplace and herbs moved; the shop's kind buttons, its pages within a kind and its arrows clear of the dots; a fridge and second hay bales bought by a tap;
pieces stood, hung and laid only where the room offers a place, every free square still reachable; a halo on each lamp and fire that is out, unseen by day and bright at night, with no light added; the quilt bed slept in and the last bed out; a fridge in the barn (PHASE=2: saved).
`drive_journey.gd` checks the adoption count: level 1 from the start and a level every 10 homes (2 at 10, 3 at 20), and at 20 the homes ticked with phase 1 going on until its checklist is done; the line ('7 of 20 homes found', '20 of 20 homes found', '23 homes found'); a pal not counted;
the line on the notice board's card and on the adoption result, which counts the home it shows before it is real, undo leaving the count alone; the bag's two tabs, the Journey page and the bag showing first (PHASE=2: the count, level and phase are saved, and an older save counts its adopted animals).
`drive_checklist.gd` checks phase 1's checklist (`GameState.CHECKLIST`): five rows on the Journey page, the card taller for them and whole on the screen, each row's tick read from the screen; 30 mushrooms picked in all (`mushrooms_picked`), spent or not, eggs sold not counting;
a piece of furniture bought with no home; a bed built and empty ticking nothing, planted ticking, taken away keeping its tick; a note for each tick at the top of the screen (`JourneyNote`, read from the screen, gone by itself, clear of a banner); the twentieth home with the list not done as 'Level 3!' and still phase 1, no keepsake;
the home bought at its card as the last tick: 'Welcome home!' first, then 'Phase 1 complete!' with the homes found at that moment when its banner is put away, once; the page's list then two rows on a shorter card, 'Phase 1 complete' ticked and phase 2's placeholder not (`BagCard.journey_rows`, read from the screen); a mushroom as the last tick; a save that has had the celebration staying complete with the ticks for what it has done and no note; a save from before the list counting the mushrooms it holds; one marked past phase 1 and never celebrated following the list (PHASE=2: the ticks and the mushrooms picked are saved).
The bed is planted by `GameState.plant_bed` and the mushrooms picked by `add_item`, not by taps (`drive_crops` and `drive_kindwoods` tap them).
`drive_bear.gd` checks phase 2's first slice, one bear visit (`Bear`, `Shovel`, `BearWarning`, `GameState.call_bear`): nothing of it in a new game; the warning following 'Phase 1 complete!' when its banner is put away, its card on the screen and the player held still; the shovel in its glow by the barn doors (read from the screen) and taken by a tap, with a note;
the bear walking out of the woods above the land owned towards the planted bed; Bang and Carrot in the action bar's place, Bang faded with no shovel; a bang out of range taking nothing; one in range taking a part of the ring (the dots over its head, read from the screen) with a flinch back; a part coming back after eight quiet seconds;
a carrot landing about three cells off on the side away from the bed, costing one, eaten for four seconds; six bangs and the bear running to the woods, one attack defended with its note, and the Journey page's four rows; the settings' bear button in a debug build; a bear left alone eating the bed's crop and leaving, not counted; one sniffing about with no bed planted; a second scared off ticking the row (its tick read from the screen); a morning ending a visit; the mini-map's marks (`MiniMap.bear_world`, `shovel_world`): the woods the bear will come from while the warning is up, the bear where it walks, the shovel's gold dot until it is taken, both read from the screen, and neither once gone (PHASE=2: the shovel, the count and the warning given are saved).
It brings the bear close to the bed (`hurry`) and stands the player beside it rather than waiting out its walk, and completes phase 1 by setting it. `tools/run/looks/bear.gd` is not a test: with `HEIGHT=130` or `180` it saves a picture of the bear beside the player at that height, and one of the warning.
`drive_wishes.gd` checks the townsfolk's wishes: every kind in `data/species` is in `GameState.SPECIES_IDS`; what each kind counts for in a new wish (a favourite twice, a kind nobody else on the board asks for four times);
over 400 first mornings every kind is wished for and a board names a spread of kinds; some wishes name no kind; a wish stays until met; the notice board's card lists only who is still looking. No phase 2.
`drive_reached.gd` checks the journey's celebrations: nothing while the tenth result shows or when it is undone; as it closes, the level's celebration (a pop of confetti, the jump,
no townsfolk or fireworks) and the banner 'Level 2!', '10 homes found', 'The farm is open'; the Farm sign at the first field; the twentieth after dark, as the last of the checklist, as the big one, once, with
'Phase 1 complete!'; the keepsake on its cell beside the gate and the Journey page it opens; 'Level 4!' at thirty with no farm line; an older save owed the biggest one, once; and (PHASE=2)
a save past 20 never celebrated: keepsake and sign at once, nothing behind the title card, the celebration when it is put away, and the save marked.
`drive_garden.gd` checks garden beds and the carrot stock: endless carrots with no count and no plan for sale before the farm opens; 30 as it opens, the count on the carrot button, the plan on the shop's shelf (nine rows, still on the screen) for 5 Heart Tokens;
a bed for 2 wood that blocks its cell, six and no more, no spots glowing for a seventh; a tap on an empty bed opens the row of crops and the carrot plants it, the next morning it is ready, a tap adds 5 and it is planted again; 60 at most, a full stock leaving the bed ready;
never below 3, shown in amber, with the real button; a bed moved keeps its crop, one taken away gives its wood back; an older save whose farm is open gets 30 the bag's card with no carrot pocket while carrots are endless and, once they are counted, a pocket under the slots that takes no slot ('30 of 60', amber at 3, looked for on the screen), a harvest bouncing the bag's button (PHASE=2: the stock, the beds and what grows in them are saved).
`drive_crops.gd` checks the other crops: strawberries, tomatoes and pumpkins beside carrots (`GameState.CROPS`), 1, 2 and 3 mornings, a harvest of 3, 4 and 2, sold for 1, 2 and 8 mushrooms, 20 held of each;
the row of four over a tapped bed (`CropRow`: on the screen over its bed, each crop's picture and a sun for each morning, read from the screen), put away by a tap elsewhere with nobody walking; a growing bed's crop ringed, another crop starting it over, the same one changing nothing;
sprouts, the middle stage from the second day and the fruit, each read from the screen as more green, then red or orange over the bed, and gone after a harvest; a harvest into the farm pocket with the bag's bounce, the same crop planted again, carrots still into their stock, a full pocket leaving the bed ready; a bed moved keeping its crop;
the bag's second pocket row ('20 of 20', each crop in its own third, no slot taken); the store's 'Sell farm goods' tile with only a bed's plan, selling eggs and crops in one tap and keeping the carrots; an older save's beds growing carrots (PHASE=2: the pocket, each bed's crop and how far along it is are saved).
`drive_fence.gd` checks the upright fence: its plan on the shelf under the fence's from the start for 3 Heart Tokens; a length for 2 wood that blocks its cell; by itself posts down its cell; in a pen of fences what each upright meets (`BuiltPiece.joins`),
and on the screen the short rail that closes a corner, the column unbroken, the posts reaching the rails above and below; a neighbour taken away and built again; moved, taken away for its wood, built by a tap from the tray; a fence never turned; an older save keeping its fences and finding the plan on sale (PHASE=2: saved, meeting their neighbours again).
`drive_coop.gd` checks the coop and its hens: no plan for sale and no 'Sell eggs' tile before the farm opens; the plan on the shop's shelf (ten rows, still on the screen) for 15 Heart Tokens;
a coop for 6 wood and 3 feathers that blocks its cell, two and no more, no spots glowing for a third; two hens to a coop, out by day, wandering within three cells over the sanctuary's open ground, blocking nothing; a tap on a hen gives a heart and no card;
two eggs a coop each morning, 6 at most; a tap takes them into the bag as a stack, as many as the bag has room for; a coop moved keeps its eggs and hens, one taken away gives its wood and feathers back; the barn's bell leaves hens alone;
at dusk they go in and cannot be tapped, at night the door is shut, in the morning they are out; the store's tile sells every egg for 2 mushrooms each and is washed out with none; an older save with the farm open gets no coop (PHASE=2: the coop, its eggs and the eggs in the bag are saved).
`drive_chicks.gd` checks chicks: three hatched together at a coop on its second morning with nothing tapped and no egg taken (`GameState.coop_chicks`, `coop_hens`, `coop_age`; the count is the coop's `brood` day); each following one of the coop's first two hens, never far from her over fifteen seconds,
yellow down read from the screen where each stands; a tap giving a hop and a heart and no card; in the coop with the hens at dusk and out the next morning; a coop moved keeping its count; seven mornings after hatching five hens and no chicks, five eggs a morning and 10 held, and no more chicks however long;
a coop taken away and built again starting over; an older save's coop starting its count on loading (PHASE=2: a coop with grown hens and one on its fourth morning are saved). The chick is drawn in code (`Chick.draw_chick`), in the packs' pixel size.
`drive_celebrate.gd` checks the buying celebrations: the home bought at its card (the player held still, confetti, the jump, townsfolk near by, no fireworks by day,
then the banner, which a tap or its tick puts away), fireworks after dark, a room added at its card (confetti and a jump, no banner), a piece bought in the store (stars round its tile),
and that nothing bought without a card celebrates. No phase 2.
`drive_home.gd` checks the player's home: the cottage for sale costs 30 picked mushrooms (too few buys nothing; the 30 come from the bag, then the shed), the sign opens its card,
the door then leads into the room, where the floor is walkable and reachable, the walls and furniture are not, and the wild-animal actions are off; the door inside leads back out; the bed opens the bedtime card
and the next morning starts in the room with the wagon at the gate and animals still hiding on the island; and (PHASE=2) the home is still owned after a relaunch.
`drive_joystick.gd` checks the joystick (`MoveStick`, the `joystick` helper): off in a new game with tap to move as it was; the settings card's fourth row under Controls, saved; the faint stick above the bag until first used and the ring and knob where the thumb lands (both read from the screen, with and without the stick drawn);
a pull walking at the usual speed, by the mouse and by a finger; no stick on the right, on a button or with a card open; a tap on bare ground doing nothing and a tap on the wagon walking over, in the stick's part of the screen too; a second finger pressing the bag or tapping the wagon while the first holds the stick;
the stick under a finger that is not the mouse; the wagon driven and parked (PHASE=2: saved, kept by a new game, switched off again, and off for a save from before it). Its taps go by where things are, so it can also be run at a phone's size like `drive_view`.
`drive_view.gd` checks the whole-number view: the camera's zoom brings the window's stretch to the nearest whole number, so a world pixel is 1, 2 or 3 screen pixels.
It checks whatever window size it is given: run it once as usual, and once at a phone's size with `-s "-screen 0 2556x1179x24"` and `--resolution 2556x1179`.
No phase 2, so run with PHASE=1 only: `drive_wishes`, `drive_card`, `drive_celebrate`, `drive_duckpond`, `drive_shermanmills`, `drive_town`, `drive_nightanimals`, `drive_nightlife`, `drive_pals_back`, `drive_wide` (the last two stop on an error and hang with PHASE=2).
`map_picture.gd` saves a picture of the whole island's terrain to
`SHOTS/island_map.png`; use it after changing any coordinates in `scenes/island/island.gd`.

Run one from the project folder (Linux, headless display):

    XDG_DATA_HOME=/some/scratch/dir SHOTS=/some/scratch/dir PHASE=1 \
      xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
      --resolution 1280x720 -s tools/drivers/drive_shop.gd

Some drivers have a PHASE=2 that reloads the save written by phase 1. Keep the window at 1280x720; the taps assume it.
Run them one or two at a time: several at once slow each other down and a few timing checks then fail.

## map/

`home-island-layout.png` is the agreed rough layout of the long home island (12 Nov 2026).
`home_island_layout.py` draws it; its coordinate lists (coast, river, roads, section patches) are the starting
numbers for the real map, in spots, on an island about 330 by 150.
The real map now lives in the constants at the top of `scenes/island/island.gd` (346 by 160 cells, same coordinates);
the picture still shows the working names from before the sections were named.

## clean_pixel_animals.py

How the pictures in `art/animals/pixel` were made from seven 1254 by 1254 pixel-style pictures (re-done 4 Dec 2026, evening).
Each drawing has its own grid of big pixels, about 8 to 10 source pixels each. The script finds that grid and writes
one picture pixel per drawn pixel, so outlines and small details stay as drawn; a cell that is a good part outline
becomes outline. The owl and hedgehog were drawn twice as fine, with outlines two pixels thick, and are halved.
All seven share one 96-colour palette. The kitten's drawn shadow is removed by a rule at the end.
The first version shrank every picture below its grid (32 to 40 tall), which thinned the outlines and lost detail;
the pictures are now 36 to 59 tall. The source pictures are not in the project: pass them as `name=file`.

With `--fine` the script writes the close-up pictures in `art/animals/pixel/fine` (5 Dec 2026): the same drawings at twice the detail,
two pixels for each one of the usual picture's, 70 to 118 tall. The drawings carry face detail finer than their own big pixels (beaks, mouths,
cheeks, the shine in an eye). The owl and hedgehog are simply not halved; the others are read at half their grid. The game draws them
only where one of the usual picture's pixels is four screen pixels or more (the animal card, Bath and Brush), at the same size; in the world
there are too few screen pixels for them to show.

## make_pixel_world.py

Makes the pictures for the pixel scene from the bought craftpix packs in `art_assets` and the blue-haired girl's
four pictures in `art_assets/sources`: `art/world/pixel/things.png` (trees, bushes, rocks, a log, a stump, flowers, tufts and a
mushroom in one sheet), `ui/look/pixel_things.gd` (where each piece sits in it) and `art/player/pixel/girl_*.png`.
Only the pieces named at the top of the script are copied. A list of (file, box) is stacked top to bottom into one piece (the road bridge). The second set of packs is read from `art_assets/assets-pack-2` (roads, bridges, stepping stones, the town's homes). `SCALES` makes a piece three times its size instead of twice (the home's inside). `RECOLOURS` makes a piece again with its roof in another colour, and `ERASED` rubs a box out of a piece. The sheet is 1024 wide so that it stays under 4096 tall. A piece is a whole file, or a box cut from a sheet (the lily pads). The packs are drawn at half the size the game needs, so each piece is doubled:
a pack pixel is two of the animals' pixels. The girl is shrunk like the animals (7.4 source pixels to one, outlines kept), the walking
picture's shadow and the patch between her legs are removed by rule, and all four are brought to 90 tall.
Run it from the project folder: `python3 tools/make_pixel_world.py art_assets`.

The sanctuary's things (6 Dec 2026) are in the same sheet: `path`, `hedge` and `pond` (made by `pond()` from the two ends of the farm pack's pond bank), with `fence_h`, `fence_v` and `cottage_0` used again for the fence, the pens and the house. `BuildIcons` draws them, in the sanctuary and on every button. Joey's four pictures in `art_assets/sanctuary` (`sanctuary.png`, `lantern.png`, `bed.png` as the piece `pet_bed`, `comfy_bed.png`, and `shed.png` as the supply shed) go into the sheet too (`SANCTUARY` and `joeys()` in the script): each read at its own grid like the animals; the building keeps every drawn pixel and is doubled, the lantern and the beds are halved to fit a cell.

The barn's inside (7 Dec 2026) is in the same sheet, from the farm pack's `Interior_walls_floor` and `Barn_interior`, three times their size like the home's rooms: `barn_wall`, `barn_floor`, `barn_door`, and `barn_shelf`, `barn_bench`, `barn_carrots`, `barn_apples` and `barn_pumpkin`. The three crates and two sacks (8 Dec 2026) are Joey's: cut from his sheets of barn pieces in `art_assets/sanctuary` (the `ChatGPT Image Dec 7, 2026 at 07_42_*.png` files), each by its box in the picture (a fifth item in its `SANCTUARY` line, passed to the cleaner's `box`), read at its own grid (5 to 5.7 source pixels to one), every drawn pixel kept and not doubled: `barn_crate` the crate, `barn_crate_big` the barrel, `barn_crate_small` the apple crate, `barn_sack` and `barn_sack_small` the grain sacks. The rest of his barn pieces (8 Dec 2026) are in `BARN_MORE` the same way, 31 of them from the hay bales to the feed tub: paper shut inside a piece of at least `HOLES` source pixels is left out (the cleaner's `holes`), and `specks()` takes pale paper off every barn piece's edge. Where each first stands or hangs in the barn is in `Furniture.BARN` (8 Dec 2026: they are furniture, arranged like the home's). The bells are drawn in code (`entities/props/barn_bell.gd`), in big pixels.

Joey's home furniture (8 Dec 2026) is in `HOME`: 23 pieces from the four sheets in `art_assets/home`, each by its box, all read at one grid (`HOME_GRID`, 5.4 source pixels to one) so they keep their sizes beside each other, every drawn pixel kept and not doubled. Many are cream on white paper (fridge, toilet, bath, stove, lampshades, cushions, pillows, doilies): shut-in paper is left out only of the pieces in `HOME_HOLES` (slats, a hanger's triangle, a tap's loop), and never where it is warmer than the paper (the cleaner's `keep_cream`), so no white is lost. `specks()` takes grey paper off their edges from a little darker (200). A box's top left corner must be paper: the cleaner reads the paper's colour there (the broad-leaf plant's box starts further left for that). Their names, prices, kinds and squares are in `data/furniture.gd`.

## make_pixel_farm.py

Makes the farm's pictures in `art/farm/pixel`. From the farm pack (craftpix-net-471853): out of `Plants.png` the carrot as a sprout (`carrot_sprout.png`, a planted bed) and grown with its root showing (`carrot_ready.png`, a ready bed), and the same for the strawberry, the tomato and the pumpkin (`<crop>_sprout.png`, `<crop>_ready.png`), the last two with a middle stage (`<crop>_mid.png`);
out of `Houses.png` the raised hut as the coop, with its door open (`coop_open.png`, by day) and shut (`coop_shut.png`, at night). Each is a box cut from the sheet, trimmed and doubled like every pack piece.
The hen (`hen.png`) is Joey's picture, `art_assets/farm/hen.png` (8 Dec 2026): read by the animals' cleaner at 13 source pixels to one, so she comes out the duckling's size (44 by 48), with her drawn mauve shadow rubbed out.
They are files of their own, not in the picture sheet, and each is made only if its source is there, so one file is enough to remake its pieces.
The bed's frame and soil are drawn in code (`GardenBed.draw_bed`), and so is an egg (`Coop.draw_egg`), in the packs' pixel size; the crops' little pictures for the row, the bag and the store are letters in `ItemIcons` (`PIXELS`). Run it from the project folder: `python3 tools/make_pixel_farm.py art_assets`, then Godot `--import`.

## make_pixel_bear.py

Makes the bear's two pictures in `art/animals/pixel` from Joey's pictures (10 Dec 2026): `bear_angry.png`, the bear coming, from the side ('ChatGPT Image Dec 8, 2026 at 12_35_03 PM-1.png', 6.1 source pixels to one, 140 by 130), and `bear_back.png`, the bear running off, from behind ('Chunky Pixel Bear from Behind-1.png', 11.4 to one and then doubled to sit beside the other, 126 by 158).
Each is read at its own grid by the animals' cleaner with every drawn pixel kept; the mauve ground shadow under the side view and the paper shut in between its legs are left out (`holes=900`, large enough to keep the white of its eye). The game draws both to one scale, set by `Bear.HEIGHT`.
Run it from the project folder: `python3 tools/make_pixel_bear.py art_assets/animals`, then Godot `--import`. The friendly bear ('12_29_59 PM-1') is not used yet.

## make_pixel_wagon.py

Makes the wagon's pictures in `art/wagon/pixel` from Joey's two side views in `art_assets/wagon` (`cart_side.png`, `trailer_side.png`): each read at its own grid
(6.2 source pixels to one), the paper and the drawn shadow rubbed out, turned to face right. Every picture comes whole and as `_front`, the parts that stand in front of
whoever rides (boxes at the top of the script, picked by eye). The small cart is the trailer with the stretch between its wheels cut out.
Run it from the project folder: `python3 tools/make_pixel_wagon.py art_assets`, then Godot `--import`. `tools/run/looks/wagon.gd` takes pictures of the wagon empty, driven, with each cart, facing left and at night.

## make_pixel_coats.py

Makes coats 2 to 5 of each pixel animal (`<species>_1.png` to `_4.png`) from the picture as drawn, by recolouring
only its fur colours (a pixel is fur when the nearest known colour to it is a fur colour). Each coat is one colour in the script. Run it from the project folder after changing one;
pass a file name to also save a sheet of every coat. The order matches each species' `coat_colors`. With `--fine` it makes the close-up coats in `art/animals/pixel/fine` the same way.
