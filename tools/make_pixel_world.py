"""Makes the pictures for the pixel scene trial (4 Dec 2026) from the bought craftpix packs
and the blue-haired girl's four pictures, and writes where each piece sits in the sheet.

    python3 tools/make_pixel_world.py art_assets

Run from the project folder. Only the pieces named here are copied out of art_assets:
  art/world/pixel/things.png      trees, bushes, rocks, a log, a stump and small ground things, in one sheet
  ui/look/pixel_things.gd         the sheet's regions (class PixelThings), written by this script
  art/player/pixel/girl_*.png     the player: right (standing), step (mid-step), front, back

The packs are drawn at half the size the game needs (a tree is about 62 by 79), so every
piece is doubled: one pack pixel is two of the animals' pixels. The girl is shrunk to the
animals' pixel size the way the animals were cleaned, with her outlines kept.
"""
import colorsys, glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
import clean_pixel_animals as cleaner

SCALE = 2
# name in the game: (pack folder pattern, file). The first folder that matches is used.
TREES = "*top-down-trees*/PNG/Assets_separately/Trees_texture_shadow/"
BUSHES = "*top-down-bushes*/PNG/Assets_texture_shadow/"
GRASS = "*grassland*/PNG/Objects_separated/"
ROCKY = "*rocky-area*/PNG/Objects_separately/"
FOREST = "*forest-objects*/PNG/Assets/"
RUINS = "*top-down-ruins*/PNG/Assets_texture_shadow/"
SWAMP = "*swamp*/PNG/Objects_separated/"
SWAMP_SHEETS = "*swamp*/PNG/"
FARM = "*farm-with-animals*/Tiled_files/"
FARM_PNG = "*farm-with-animals*/PNG/"
THINGS = {
    "tree_0": TREES + "Tree1", "tree_1": TREES + "Moss_tree1", "tree_2": TREES + "Tree2",
    "pine_0": TREES + "Christmas_tree1", "pine_1": TREES + "Christmas_tree2",
    "bush_0": GRASS + "Bush5", "bush_1": BUSHES + "Bush_simple2_1", "bush_2": BUSHES + "Bush_simple1_1",
    "flower_bush_0": GRASS + "Bush1", "flower_bush_1": GRASS + "Bush6",
    "flower_bush_2": GRASS + "Bush3", "flower_bush_3": GRASS + "Bush14",
    "berry_bush": GRASS + "Bush2",
    "rock_0": GRASS + "Stone3_grass_shadow", "rock_1": GRASS + "Stone4_grass_shadow",
    "log": TREES + "Broken_tree4", "stump": TREES + "Broken_tree2",
    "tuft_0": GRASS + "grass_element1", "tuft_1": GRASS + "grass_element2", "tuft_2": GRASS + "grass_element3",
    "mushroom": ROCKY + "Orange_mushrooms1_grass_shadow",
    # Kind Woods (5 Dec 2026): the old tree, trees with lights in them, willows, big toadstools,
    # mossy rocks, the stone circle on the river island, and two more mushrooms to pick.
    "old_tree": FOREST + "Mega_tree1",
    "glow_tree_0": FOREST + "Luminous_tree1", "glow_tree_1": FOREST + "Luminous_tree2",
    "willow_0": FOREST + "Willow1", "willow_1": FOREST + "Willow2",
    "toadstool_0": FOREST + "White-red_mushroom1", "toadstool_1": FOREST + "White-red_mushroom2",
    "moss_rock_0": SWAMP + "Stone_grass_shadow2", "moss_rock_1": SWAMP + "Stone_grass_shadow3",
    "stone_circle": RUINS + "Brown-gray_ruins1",
    "mushroom_red": FOREST + "White-red_mushroom3", "mushroom_gold": FOREST + "Chanterelles1",
    # Duck Pond (5 Dec 2026): the ruined arch, bare twisted trees, giant marsh mushrooms,
    # cattails and reeds for the banks, and lily pads for the ponds. The lily pads are cut
    # from the first frame of a sheet: (file, box) in the sheet's own pixels.
    "arch": RUINS + "White_ruins2",
    # The dens (15 Dec 2026): the Bear Cave's mouth and the Wolf Den's stones.
    "bear_cave": ROCKY + "Cave_entrance3_grass_shadow", "wolf_den": RUINS + "Brown-gray_ruins3",
    "bare_tree_0": SWAMP + "Tree1_2", "bare_tree_1": SWAMP + "Tree1_4",
    "marsh_mushroom_0": SWAMP + "Musgroom1_1", "marsh_mushroom_1": SWAMP + "Musgroom1_2",
    "marsh_mushroom_2": SWAMP + "Mushroom2_2",
    "cattail_0": SWAMP + "Reeds1", "cattail_1": SWAMP + "Reeds2",
    "reed_0": SWAMP + "Reeds4", "reed_1": SWAMP + "Reeds6", "reed_2": SWAMP + "Reeds8",
    "lily_0": (SWAMP_SHEETS + "water_lilis", (14, 16, 32, 27)),
    "lily_1": (SWAMP_SHEETS + "water_lilis", (55, 42, 65, 52)),
    "lily_2": (SWAMP_SHEETS + "water_lilis", (50, 13, 68, 24)),
    "lily_3": (SWAMP_SHEETS + "water_lilis", (17, 44, 33, 58)),
    "lily_4": (SWAMP_SHEETS + "water_lilis", (10, 69, 32, 88)),
    # Sherman Mills (5 Dec 2026), all cut from the farm pack's sheets: the windmill, the barn
    # and the hay shed, fence pieces for the meadow, and trees at two younger ages.
    "windmill": (FARM_PNG + "Houses", (10, 0, 125, 144)),
    "barn": (FARM_PNG + "Houses", (403, 12, 494, 95)),
    "hay_shed": (FARM_PNG + "Houses", (133, 96, 204, 144)),
    "fence_h": (FARM + "ground_grass_bricks", (416, 244, 448, 256)),
    "fence_v": (FARM + "ground_grass_bricks", (411, 260, 417, 304)),
    "sapling_0": (FARM + "trees", (7, 57, 23, 78)), "sapling_1": (FARM + "trees", (33, 43, 61, 78)),
    "sapling_2": (FARM + "trees", (8, 217, 22, 238)), "sapling_3": (FARM + "trees", (36, 206, 61, 238)),
    "young_tree_0": (FARM + "trees", (78, 27, 114, 78)), "young_tree_1": (FARM + "trees", (75, 189, 116, 237)),
}
# A fish jumping out of a pond and back: nine frames, each kept at its full 32 by 32 so they line up.
for i in range(9):
    THINGS["fish_%d" % i] = (FARM_PNG + "fishes", (i * 32, 0, i * 32 + 32, 32))

# Roads, bridges and stepping stones (5 Dec 2026), from the second set of packs in
# art_assets/assets-pack-2. A road is laid from half-cell tiles: nine from one rounded
# square in the sheet (corners, edges, middle, numbered 0 to 8 row by row) and a second
# middle (9) for variety. Roads are sandy flagstones, trails brown earth, town streets
# pale cobbles.
ROADS2 = "assets-pack-2/*path-and-road*/PNG_Tiled/"
RIVER2 = "assets-pack-2/*river-tileset*/3 Animated Objects/"
for style, sheet_name in (("road", "Road3_grass"), ("trail", "Road4_grass"), ("street", "Road1_grass")):
    for i in range(9):
        left, top = 16 + 16 * (i % 3), 16 + 16 * (i // 3)
        THINGS["%s_%d" % (style, i)] = (ROADS2 + sheet_name, (left, top, left + 16, top + 16))
    THINGS["%s_9" % style] = (ROADS2 + sheet_name, (112, 32, 128, 48))
# A road bridge is three slices side by side (left end, middle, right end), each one cell
# wide. A slice is built top to bottom from parts of the first picture of the pack's wooden
# bridge: the far rail, two lengths of plain planks (the two cells the road crosses on),
# and the near rail with its posts in the water. A list of (file, box) is stacked like that.
for i, left in enumerate((0, 48, 96)):
    THINGS["bridge_h_%d" % i] = [
        (RIVER2 + "Bridge1", (left, 5, left + 32, 22)),
        (RIVER2 + "Bridge1", (left, 24, left + 32, 56)),
        (RIVER2 + "Bridge1", (left, 24, left + 32, 56)),
        (RIVER2 + "Bridge1", (left, 56, left + 32, 90)),
    ]
# A trail bridge is a plank walk in slices one cell long: far end, middle, near end.
for i, top in enumerate((0, 32, 64)):
    THINGS["bridge_v_%d" % i] = (RIVER2 + "Bridge6", (12, top, 53, top + 32))
for i, n in enumerate((1, 3, 6)):
    THINGS["stone_%d" % i] = (RIVER2 + "Stone%d" % n, (0, 0, 48, 48))
STONES = ("stone_0", "stone_1", "stone_2")

# Morgan Town (5 Dec 2026): three kinds of home, the shop's hall, the well and a picket fence.
HOME2 = "assets-pack-2/*main-characters-home*/PNG/"
LODGE2 = "assets-pack-2/*hunters-lodge*/PNG/"
TAVERN2 = "assets-pack-2/*tavern*/Tiled_files/"
THINGS["cottage_0"] = (HOME2 + "exterior", (14, 0, 145, 126))
THINGS["farmhouse_0"] = (FARM_PNG + "Houses", (277, 0, 398, 128))
THINGS["cabin"] = (LODGE2 + "Exterior_objects", (11, 119, 155, 265))
THINGS["hall"] = (TAVERN2 + "Exterior", (12, 6, 182, 160))
THINGS["well"] = (HOME2 + "exterior", (1, 498, 36, 538))
THINGS["picket"] = (TAVERN2 + "Exterior", (195, 312, 253, 327))
# The player's home, inside (5 Dec 2026), from the home pack: floor, wall, door, window and
# furniture. These are made three times their size, not twice: the player is tall beside the
# packs' furniture, and at three a bed is long enough to lie on.
INSIDE2 = HOME2 + "Interior"
ROOM2 = HOME2 + "walls_floor"
THINGS["room_floor"] = (ROOM2, (112, 64, 144, 96))
THINGS["room_wall"] = [(ROOM2, (48, 64, 80, 88)), (ROOM2, (0, 96, 32, 125))]
THINGS["room_door"] = (ROOM2, (117, 96, 139, 125))
THINGS["room_window"] = (ROOM2, (87, 67, 104, 87))
THINGS["bed"] = (INSIDE2, (51, 0, 74, 39))
THINGS["table_set"] = (INSIDE2, (9, 146, 72, 201))
THINGS["bookshelf"] = (INSIDE2, (163, 81, 189, 125))
THINGS["rug"] = (INSIDE2, (126, 297, 178, 359))
THINGS["house_plant"] = (INSIDE2, (8, 375, 24, 392))
THINGS["armchair"] = (INSIDE2, (91, 149, 109, 185))
THINGS["cupboard"] = (INSIDE2, (86, 2, 105, 29))
THINGS["drawers"] = (INSIDE2, (123, 7, 136, 26))
# Furniture the shop sells for the home, and the shop's own counter and goods (5 Dec 2026).
BAR2 = TAVERN2 + "Interior_1st_floor"
THINGS["flower_pot"] = (INSIDE2, (144, 377, 159, 393))
THINGS["leaf_plant"] = (BAR2, (69, 202, 87, 229))
THINGS["chair"] = (INSIDE2, (1, 241, 14, 264))
THINGS["herbs"] = (INSIDE2, (82, 201, 105, 233))
THINGS["nightstand"] = (INSIDE2, (176, 6, 189, 25))
THINGS["runner"] = (INSIDE2, (126, 256, 161, 288))
THINGS["low_shelf"] = (INSIDE2, (113, 80, 155, 124))
THINGS["pantry"] = (INSIDE2, (7, 84, 57, 140))
THINGS["sofa"] = (BAR2, (131, 104, 175, 143))
THINGS["rug_blue"] = (INSIDE2, (13, 280, 102, 358))
THINGS["counter"] = (BAR2, (129, 35, 289, 91))
THINGS["empty_shelf"] = (INSIDE2, (63, 84, 109, 137))
THINGS["barrel"] = (INSIDE2, (155, 1, 172, 26))
THINGS["keg"] = (BAR2, (66, 97, 96, 138))
# More for the shop (5 Dec 2026, evening): free-standing pieces from the tavern's upstairs and
# ground floor, the lodge and the home pack. The lodge's skins, heads and meat are left out.
UP2 = TAVERN2 + "Interior_2nd_floor"
DEN2 = LODGE2 + "Interior_objects"
THINGS["stool"] = (BAR2, (44, 128, 54, 144))
THINGS["vase"] = (INSIDE2, (65, 371, 77, 392))
THINGS["side_chair"] = (UP2, (71, 11, 84, 34))
THINGS["plant_bowl"] = (UP2, (297, 27, 314, 44))
THINGS["tall_plant"] = (UP2, (261, 6, 284, 44))
THINGS["chest"] = (UP2, (164, 50, 183, 68))
THINGS["cloth_table"] = (BAR2, (3, 99, 30, 124))
THINGS["bench"] = (BAR2, (278, 117, 330, 141))
THINGS["oval_table"] = (INSIDE2, (116, 175, 157, 211))
THINGS["dish_shelf"] = (DEN2, (259, 6, 288, 51))
THINGS["rug_square"] = (UP2, (87, 48, 155, 96))
THINGS["long_table"] = (UP2, (53, 4, 71, 46))
THINGS["red_bed"] = (UP2, (228, 0, 249, 38))
THINGS["big_bed"] = (UP2, (130, 0, 170, 38))
THINGS["fireplace"] = (LODGE2 + "Fireplace", (0, 0, 48, 64))
# The barn at the sanctuary, inside (7 Dec 2026), from the farm pack: plank wall, plank floor,
# the door in the back wall, and what stands about in it. Three times their size, like the
# rooms of the home. The wall is the pack's with seven rows of its planks again, so that it
# is as tall as the home's wall.
BARN_ROOM = FARM_PNG + "Interior_walls_floor"
BARN_IN = FARM_PNG + "Barn_interior"
THINGS["barn_floor"] = (BARN_ROOM, (80, 144, 96, 176))
THINGS["barn_wall"] = [(BARN_ROOM, (32, 208, 64, 227)), (BARN_ROOM, (32, 213, 64, 220)), (BARN_ROOM, (32, 227, 64, 254))]
THINGS["barn_door"] = (BARN_ROOM, (64, 259, 96, 286))
THINGS["barn_shelf"] = (BARN_IN, (3, 219, 46, 262))
THINGS["barn_bench"] = (BARN_IN, (86, 194, 122, 214))
THINGS["barn_carrots"] = (BARN_IN, (137, 162, 160, 189))
THINGS["barn_apples"] = (BARN_IN, (169, 160, 192, 189))
THINGS["barn_pumpkin"] = (BARN_IN, (56, 228, 74, 247))
SCALES = {name: 3 for name in (
    "room_floor", "room_wall", "room_door", "room_window", "bed", "table_set", "bookshelf", "rug",
    "house_plant", "armchair", "cupboard", "drawers",
    "stool", "vase", "side_chair", "plant_bowl", "tall_plant", "chest", "cloth_table", "bench", "oval_table",
    "dish_shelf", "rug_square", "long_table", "red_bed", "big_bed", "fireplace",
    "flower_pot", "leaf_plant", "chair", "herbs", "nightstand", "runner", "low_shelf", "pantry", "sofa",
    "rug_blue", "counter", "empty_shelf", "barrel", "keg",
    "barn_floor", "barn_wall", "barn_door", "barn_shelf", "barn_bench", "barn_carrots", "barn_apples",
    "barn_pumpkin",
)}
# The Bear Cave's mouth is drawn at four times, to stand three cells wide beside a bear.
SCALES["bear_cave"] = 4
# The Wolf Den: the grass seen through its stones becomes the dark of a mouth, in the Bear
# Cave's three browns. Where to start from, and the lowest row painted, in the piece's own pixels.
MOUTHS = {"wolf_den": ((28, 24), 38)}
MOUTH_BROWNS = ((43, 31, 29), (53, 38, 35), (66, 49, 44))


def mouth(im, start, lowest):
    """Paint the grass joined to `start`, down to row `lowest`, as a dark mouth."""
    px = im.load()
    green = lambda at: px[at][3] > 200 and px[at][1] > px[at][0] + 8 and px[at][1] > px[at][2] + 8
    todo, inside = [start], set()
    while todo:
        x, y = todo.pop()
        if (x, y) in inside or not (0 <= x < im.width and 0 <= y <= lowest) or not green((x, y)):
            continue
        inside.add((x, y))
        todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    top = min(y for _, y in inside)
    for x, y in inside:
        px[x, y] = MOUTH_BROWNS[min(2, (y - top) * 3 // (lowest - top + 1))] + (255,)
    return im
# Parts of a piece rubbed out, as boxes in the piece's own pixels: the hall's hanging tavern sign.
ERASED = {
    "hall": [(153, 88, 170, 154), (162, 60, 170, 90)],
    # The tavern's bottle shelves stand inside the bar's U; the pack's blue squares touch the rug.
    "counter": [(18, 0, 141, 25)],
    "sofa": [(38, 0, 44, 6)],
    "rug_blue": [(0, 0, 4, 9), (83, 0, 89, 9), (0, 71, 4, 78), (83, 71, 89, 78)],
}
# The same homes with the roof in another colour: (the home as drawn, which pixels are roof,
# how far round the colour wheel to turn them, and how much to change their strength and
# brightness). The cottage's roof is its red in the top seven tenths (below that is the door);
# the farmhouse's is its dark blue.
RECOLOURS = {
    "cottage_1": ("cottage_0", "red", 0.33, 0.75, 0.95), "cottage_2": ("cottage_0", "red", 0.6, 0.7, 1.0),
    "cottage_3": ("cottage_0", "red", 0.78, 0.7, 1.0), "cottage_4": ("cottage_0", "red", 0.09, 0.9, 1.05),
    "farmhouse_1": ("farmhouse_0", "blue", 0.4, 1.0, 1.15), "farmhouse_2": ("farmhouse_0", "blue", 0.72, 0.9, 1.0),
    "farmhouse_3": ("farmhouse_0", "blue", 0.2, 0.9, 1.1),
}


# Life in Morgan Town (5 Dec 2026): apple trees and odds and ends to stand about the streets,
# from the home pack's exterior, the tavern's and the lodge's.
OUT2 = HOME2 + "exterior"
THINGS["apple_tree_0"] = (OUT2, (0, 322, 62, 400))
THINGS["apple_tree_1"] = (OUT2, (134, 327, 186, 400))
THINGS["apple_bush"] = (OUT2, (209, 132, 233, 168))
THINGS["crates"] = (OUT2, (120, 465, 143, 500))
THINGS["scarecrow"] = (OUT2, (5, 547, 53, 598))
THINGS["sacks"] = (TAVERN2 + "Exterior", (11, 342, 46, 393))
THINGS["cafe_table"] = (TAVERN2 + "Exterior", (194, 72, 240, 98))
THINGS["street_barrel"] = (TAVERN2 + "Exterior", (327, 387, 344, 410))
THINGS["carrot_crate"] = (LODGE2 + "Exterior_objects", (102, 465, 120, 488))
THINGS["park_bench"] = (TAVERN2 + "Interior_1st_floor", (278, 117, 330, 141))
# The sanctuary's things (6 Dec 2026): the stone path is the farm pack's blue-grey stones
# (one cell of them), and the hedge round the land a small round bush from the home pack, set in a row. The pens and the fence use fence_h and
# fence_v, above; the house is cottage_0. The duck pond is made in pond(), below.
THINGS["path"] = (FARM_PNG + "ground_grass_bricks", (48, 272, 80, 304))
THINGS["hedge"] = (OUT2, (224, 225, 240, 239))
# Homes whose windows show a light at night: a second picture, <name>_lit, of the panes only.
# The farmhouse is blue all over, so its panes are given as boxes in the piece's own pixels.
LIT = {
    "cottage_0": None, "cabin": None, "hall": None,
    "farmhouse_0": [(106, 113, 129, 139), (20, 174, 43, 201), (70, 166, 93, 193), (144, 166, 167, 193), (192, 177, 215, 204)],
}


def lit_windows(im, boxes=None):
    """The window panes of a home (its light blue pixels), turned to lamplight; all else clear."""
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    src, px = im.load(), out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = src[x, y]
            if a == 0 or (boxes is not None and not any(x0 <= x < x1 and y0 <= y < y1 for x0, y0, x1, y1 in boxes)):
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            if 0.55 < h < 0.72 and s > 0.25 and v > 0.55:
                px[x, y] = (255, round(200 + 40 * v), round(110 + 60 * v), 255)
    return out


def recoloured(im, which, turn, strength, brightness):
    out = im.copy()
    px = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            if which == "red":
                roof = (h < 0.045 or h > 0.93) and s > 0.45 and y < im.height * 0.7
            else:
                roof = 0.55 < h < 0.72 and s > 0.28 and v < 0.62
            if roof:
                r2, g2, b2 = colorsys.hsv_to_rgb((h + turn) % 1.0, min(1.0, s * strength), min(1.0, v * brightness))
                px[x, y] = (round(r2 * 255), round(g2 * 255), round(b2 * 255), a)
    return out
for i, n in enumerate([1, 2, 4, 5, 7, 8, 9, 10]):
    THINGS["flower_%d" % i] = GRASS + "Flower%d" % n
# Drawn large in its pack: kept at its own size, so it is a small thing on the ground.
UNSCALED = {"mushroom", "mushroom_red", "mushroom_gold"}
GIRL = {"right": "stand_right", "step": "walk_left", "front": "front", "back": "back"}
GIRL_SIZE = 7.4      # source pixels to one picture pixel
GIRL_HEIGHT = 90     # every pose is brought to this height


# Joey's four pictures in art_assets/sanctuary (6 Dec 2026), each read at its own grid of
# drawn pixels as the animals were: (file, source pixels to one drawn pixel, halved, times).
# The building keeps every drawn pixel and is doubled, like a pack's building; the lantern
# and the beds are halved and not doubled, which brings them to a cell.
SANCTUARY = {
    "sanctuary": ("sanctuary/sanctuary.png", 6.1, False, 2),
    "lantern": ("sanctuary/lantern.png", 8.2, True, 1),
    # Not "bed": that is the bed in the player's home.
    "pet_bed": ("sanctuary/bed.png", 11.0, True, 1),
    "comfy_bed": ("sanctuary/comfy_bed.png", 10.6, True, 1),
    # The supply shed (7 Dec 2026): every drawn pixel kept, not doubled, under two cells wide.
    "shed": ("sanctuary/shed.png", 8.3, False, 1),
}
# The barn's crates and sacks (7 Dec 2026) from Joey's sheets of barn pieces, several to a
# picture: the same, with the box in the picture that holds the piece. Every drawn pixel
# kept and not doubled (Joey chose this over halved and doubled): each fills about a cell,
# with finer pixels than the pack's walls round them.
BARN_SHEET = "sanctuary/ChatGPT Image Dec 7, 2026 at 07_42_%s.png"
SANCTUARY.update({
    "barn_crate": (BARN_SHEET % "50 PM-1", 5.7, False, 1, (0, 603, 413, 1025)),
    "barn_crate_big": (BARN_SHEET % "50 PM-1", 5.7, False, 1, (992, 37, 1417, 526)),
    "barn_crate_small": (BARN_SHEET % "53 PM-4", 5.0, False, 1, (593, 582, 990, 947)),
    "barn_sack": (BARN_SHEET % "50 PM-1", 5.7, False, 1, (375, 542, 771, 1029)),
    "barn_sack_small": (BARN_SHEET % "50 PM-1", 5.7, False, 1, (726, 611, 1128, 1029)),
})
# The rest of Joey's barn pieces (8 Dec 2026), the same way: (sheet, grid, box). Paper shut
# inside a piece (a rope's middle, a handle, rungs, spokes) is left out (HOLES).
BARN_MORE = {
    "barn_hay_bales": ("50 PM-1", 5.7, (0, 44, 603, 524)),
    "barn_hay": ("50 PM-1", 5.7, (554, 149, 1024, 521)),
    "barn_churn": ("50 PM-1", 5.7, (1081, 541, 1448, 1034)),
    "barn_bucket": ("51 PM-2", 5.4, (24, 83, 349, 434)),
    "barn_watering_can": ("51 PM-2", 5.4, (323, 28, 834, 427)),
    "barn_wheelbarrow": ("51 PM-2", 5.4, (815, 17, 1448, 457)),
    "barn_shovel": ("51 PM-2", 5.1, (87, 467, 352, 1059)),
    "barn_rake": ("51 PM-2", 5.1, (376, 467, 724, 1043)),
    "barn_pitchfork": ("51 PM-2", 5.1, (763, 473, 1007, 1054)),
    "barn_broom": ("51 PM-2", 5.1, (1047, 462, 1372, 1059)),
    "barn_rope": ("52 PM-3", 6.0, (93, 126, 554, 551)),
    "barn_horseshoe": ("52 PM-3", 6.0, (581, 151, 973, 528)),
    "barn_lantern": ("52 PM-3", 6.0, (1013, 46, 1337, 563)),
    "barn_saddle": ("52 PM-3", 5.7, (0, 561, 470, 1000)),
    "barn_bridle": ("52 PM-3", 6.0, (415, 559, 695, 999)),
    "barn_trough": ("52 PM-3", 5.4, (640, 650, 1165, 994)),
    "barn_stool": ("52 PM-3", 5.7, (1117, 627, 1448, 993)),
    "barn_ladder": ("53 PM-4", 5.1, (32, 116, 448, 547)),
    "barn_boots": ("53 PM-4", 5.1, (410, 183, 781, 526)),
    "barn_workbench": ("53 PM-4", 5.1, (775, 89, 1448, 532)),
    "barn_toolbox": ("53 PM-4", 5.1, (0, 616, 372, 934)),
    "barn_seed_sack": ("53 PM-4", 5.1, (318, 575, 644, 944)),
    "barn_fence": ("53 PM-4", 5.4, (951, 608, 1448, 948)),
    "barn_wheel": ("53 PM-5", 4.8, (0, 116, 401, 522)),
    "barn_sunflower": ("53 PM-5", 5.1, (351, 89, 687, 514)),
    "barn_chest": ("53 PM-5", 4.8, (634, 178, 1033, 499)),
    "barn_hay_rack": ("53 PM-5", 6.0, (990, 148, 1448, 503)),
    "barn_hay_net": ("53 PM-5", 5.1, (5, 548, 348, 981)),
    "barn_logs": ("53 PM-5", 5.1, (295, 647, 735, 978)),
    "barn_water_tub": ("53 PM-5", 5.1, (681, 639, 1076, 980)),
    "barn_feed_tub": ("53 PM-5", 5.1, (1043, 639, 1438, 975)),
}
for _name, (_sheet, _size, _box) in BARN_MORE.items():
    SANCTUARY[_name] = (BARN_SHEET % _sheet, _size, False, 1, _box)
HOLES = 150   # source pixels: the smallest shut-in paper left out of a barn piece
# Joey's home furniture (8 Dec 2026): 23 pieces on four sheets in art_assets/home, cut the
# same way, all at one grid so that a chair and a table keep their sizes beside each other:
# (sheet, box). Several are cream on white paper (fridge, toilet, bath, stove, lampshades,
# cushions, pillows, doilies), so shut-in paper is left out only of the pieces in HOME_HOLES
# (slats, a hanger's triangle, a tap's loop), and never where it is warmer than the paper.
HOME_SHEET = "home/ChatGPT Image Dec 7, 2026 at 08_04_0%s.png"
HOME_GRID = 5.4
HOME = {
    "washstand": ("1 PM-1", (28, 37, 633, 516)),
    "toilet": ("1 PM-1", (648, 113, 883, 504)),
    "rug_oval": ("1 PM-1", (902, 127, 1419, 492)),
    "rug_green": ("1 PM-1", (35, 619, 627, 988)),
    "farm_chair": ("1 PM-1", (673, 587, 935, 1016)),
    "cosy_armchair": ("1 PM-1", (964, 570, 1419, 1016)),
    "loveseat": ("2 PM-2", (126, 31, 618, 364)),
    "green_sofa": ("2 PM-2", (681, 21, 1356, 364)),
    "book_ledge": ("2 PM-2", (189, 397, 679, 741)),
    "tall_bookcase": ("2 PM-2", (850, 366, 1284, 882)),
    "pink_flowers": ("2 PM-2", (165, 755, 411, 1052)),
    # Further left than it needs: the box's top left corner must be paper, and the ledge's
    # vine hangs over the plant's own corner.
    "broad_plant": ("2 PM-2", (400, 691, 788, 1068)),
    "hanging_basket": ("3 PM-3", (76, 53, 384, 507)),
    "dinner_table": ("3 PM-3", (407, 62, 914, 493)),
    "coffee_table": ("3 PM-3", (934, 191, 1408, 469)),
    "lamp_table": ("3 PM-3", (114, 568, 377, 989)),
    "floor_lamp": ("3 PM-3", (485, 523, 719, 998)),
    "sun_dresser": ("3 PM-3", (849, 540, 1341, 997)),
    "quilt_bed": ("4 PM-4", (52, 86, 529, 544)),
    "bathtub": ("4 PM-4", (556, 133, 1053, 527)),
    "fridge": ("4 PM-4", (1088, 87, 1370, 537)),
    "stove": ("4 PM-4", (262, 560, 630, 1004)),
    "painting": ("4 PM-4", (746, 571, 1155, 965)),
}
HOME_HOLES = ("farm_chair", "hanging_basket", "dinner_table", "bathtub", "painting", "broad_plant")
for _name, (_sheet, _box) in HOME.items():
    SANCTUARY[_name] = (HOME_SHEET % _sheet, HOME_GRID, False, 1, _box)


def specks(rgb, al, pale_from=215):
    """Pale paper left on a barn piece's edge: a pixel at the edge, near white and grey,
    goes, twice over. (The home pieces' specks are a little darker: `pale_from`.)"""
    for _ in range(2):
        clear = np.pad(al == 0, 1, constant_values=True)
        edge = clear[:-2, 1:-1] | clear[2:, 1:-1] | clear[1:-1, :-2] | clear[1:-1, 2:]
        pale = (rgb.min(2) > pale_from) & (rgb.max(2).astype(int) - rgb.min(2) < 25)
        al = np.where(edge & pale & (al > 0), 0, al).astype(np.uint8)
    return rgb, al


def joeys(root, name):
    file, size, halved, times = SANCTUARY[name][:4]
    box = SANCTUARY[name][4] if len(SANCTUARY[name]) > 4 else None
    barn = name.startswith("barn_")
    home = name in HOME
    holes = HOLES if barn or name in HOME_HOLES else 0
    rgb, al = cleaner.clean(os.path.join(root, file), size, box=box, holes=holes, keep_cream=home)[:2]
    if barn or home:
        rgb, al = specks(rgb, al, 200 if home else 215)
    if name == "lantern":
        # Paper shut in under the lamp's two brackets.
        al = np.where((rgb.min(2) > 238) & (al > 0), 0, al).astype(np.uint8)
    if halved:
        rgb, al = cleaner.halve(rgb, al, (0, 0))
    im = Image.fromarray(np.dstack([rgb, al]), "RGBA")
    return im.resize((im.width * times, im.height * times), Image.NEAREST)


def pond(root):
    """The duck pond: the farm pack has the near bank of a pond, wider than a cell. Its two
    ends are set side by side and the same again upside down above them, which makes a
    small round pond."""
    im = Image.open(find(root, FARM_PNG + "ground_grass_bricks")).convert("RGBA").crop((5, 304, 76, 317))
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not (a > 0 and b > r + 40 and b > g + 20 and r < 110):
                px[x, y] = (0, 0, 0, 0)   # the stones and grass beside it
    half = 16
    near = Image.new("RGBA", (half * 2, im.height), (0, 0, 0, 0))
    near.paste(im.crop((0, 0, half, im.height)), (0, 0))
    near.paste(im.crop((im.width - half, 0, im.width, im.height)), (half, 0))
    out = Image.new("RGBA", (half * 2, im.height * 2), (0, 0, 0, 0))
    out.paste(near.transpose(Image.FLIP_TOP_BOTTOM), (0, 0))
    out.paste(near, (0, im.height))
    return out


def find(root, pattern):
    hits = glob.glob(os.path.join(root, pattern + ".png"))
    if not hits:
        sys.exit("not found: " + pattern)
    return hits[0]


def keep(im, path):
    """Save a picture, unless the one already there has the same pixels."""
    if os.path.exists(path):
        old = Image.open(path).convert("RGBA")
        if old.size == im.size and old.tobytes() == im.convert("RGBA").tobytes():
            return
    im.save(path)


def things(root, out):
    pieces = {}
    for name, pattern in THINGS.items():
        if isinstance(pattern, list):
            parts = [Image.open(find(root, part)).convert("RGBA").crop(box) for part, box in pattern]
            im = Image.new("RGBA", (parts[0].width, sum(part.height for part in parts)), (0, 0, 0, 0))
            down = 0
            for part in parts:
                im.paste(part, (0, down))
                down += part.height
        else:
            box = None
            if isinstance(pattern, tuple):
                pattern, box = pattern
            im = Image.open(find(root, pattern)).convert("RGBA")
            im = im.crop(box if box else im.getbbox())
            for gone in ERASED.get(name, []):
                im.paste((0, 0, 0, 0), gone)
            if name in MOUTHS:
                im = mouth(im, *MOUTHS[name])
            if name in STONES:
                im = im.crop(im.getbbox())
        times = 1 if name in UNSCALED else SCALES.get(name, SCALE)
        pieces[name] = im.resize((im.width * times, im.height * times), Image.NEAREST)
    water = pond(root)
    pieces["pond"] = water.resize((water.width * SCALE, water.height * SCALE), Image.NEAREST)
    for name in SANCTUARY:
        pieces[name] = joeys(root, name)
    for name, (source, which, turn, strength, brightness) in RECOLOURS.items():
        pieces[name] = recoloured(pieces[source], which, turn, strength, brightness)
    # A home's windows alone, in lamplight: drawn over the home at night.
    for name, boxes in LIT.items():
        pieces[name + "_lit"] = lit_windows(pieces[name], boxes)
    # Shelves, tallest first, with a clear pixel round each piece.
    order = sorted(pieces, key=lambda n: -pieces[n].height)
    width, x, y, shelf, regions = 1024, 1, 1, 0, {}
    for name in order:
        im = pieces[name]
        if x + im.width + 1 > width:
            x, y, shelf = 1, y + shelf + 2, 0
        regions[name] = (x, y, im.width, im.height)
        x += im.width + 2
        shelf = max(shelf, im.height)
    sheet = Image.new("RGBA", (width, y + shelf + 1), (0, 0, 0, 0))
    for name, (px, py, _, _) in regions.items():
        sheet.paste(pieces[name], (px, py))
    os.makedirs(out, exist_ok=True)
    keep(sheet, os.path.join(out, "things.png"))
    lines = [
        "class_name PixelThings",
        "extends RefCounted",
        "## Where each piece sits in art/world/pixel/things.png. Written by",
        "## tools/make_pixel_world.py: change that, not this.",
        "",
        "const SHEET: String = \"res://art/world/pixel/things.png\"",
        "const REGIONS: Dictionary[StringName, Rect2] = {",
    ]
    for name in sorted(regions):
        lines.append("\t&\"%s\": Rect2(%d, %d, %d, %d)," % ((name,) + regions[name]))
    lines.append("}")
    with open("ui/look/pixel_things.gd", "w") as f:
        f.write("\n".join(lines) + "\n")
    return sheet


def girl(root, out):
    cleaner.OUTLINE = 0.30
    os.makedirs(out, exist_ok=True)
    made = {}
    for name, source in GIRL.items():
        rgb, al = cleaner.clean(os.path.join(root, "sources", "girl_blue_%s.png" % source), GIRL_SIZE)[:2]
        rgb = rgb.astype(int)
        if name == "step":
            # The walking picture has a drawn shadow under her and a patch of the
            # background caught between her legs: both pale, both low down.
            low = np.zeros(al.shape, bool)
            low[int(al.shape[0] * 0.6):] = True
            pale = (rgb.min(2) > 150) & (rgb.max(2) - rgb.min(2) < 45) & low & (al > 0)
            lab, count = ndimage.label(pale)
            for i in range(1, count + 1):
                rows = np.where(lab == i)[0]
                if (lab == i).sum() > 40 or (rows.min() >= al.shape[0] - 14 and (lab == i).sum() > 2):
                    al[lab == i] = 0
        im = Image.fromarray(np.dstack([rgb, al]).astype(np.uint8), "RGBA")
        im = im.crop(im.getbbox())
        if name == "step":
            im = im.transpose(Image.FLIP_LEFT_RIGHT)   # every side view faces right
        if im.height != GIRL_HEIGHT:
            im = im.resize((round(im.width * GIRL_HEIGHT / im.height), GIRL_HEIGHT), Image.NEAREST)
        keep(im, os.path.join(out, "girl_%s.png" % name))
        made[name] = im
    return made


if __name__ == "__main__":
    root = sys.argv[1] if len(sys.argv) > 1 else "art_assets"
    sheet = things(root, "art/world/pixel")
    made = girl(root, "art/player/pixel")
    print("things.png", sheet.size, " girl:", {n: im.size for n, im in made.items()})
