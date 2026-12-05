"""Make the four extra coats of each pixel animal from the picture as drawn.

Run from the project folder:  python3 tools/make_pixel_coats.py
Reads art/animals/pixel/<species>.png (coat 0, as drawn) and writes
<species>_1.png to <species>_4.png beside it. With --fine it does the same
in art/animals/pixel/fine, the close-up pictures. Only the fur colours listed for
a species (and shades close to them) are changed; outlines, eyes, pink ears and cheeks, beaks, feet and
cream bellies stay as drawn. Each fur colour keeps its place in the shading:
it takes the new coat's hue, and its lightness and strength are moved by as
much as the coat's main colour moved. To tune a coat, change its colour here
and run this again; to hand-paint one, just replace its PNG.
"""
import colorsys, sys
from PIL import Image

FINE = "--fine" in sys.argv
DIR = "art/animals/pixel/fine/" if FINE else "art/animals/pixel/"
ARGS = [a for a in sys.argv[1:] if a != "--fine"]
BIG = 3 if FINE else 6
CREAM_SHADE = [(235, 184, 163), (217, 166, 155), (202, 150, 147), (181, 142, 140)]
ORANGE = [(253, 161, 83), (253, 147, 73), (252, 182, 121), (251, 138, 67), (232, 135, 97)]
ORANGE_SHADE = [(205, 91, 75), (221, 103, 76), (166, 79, 84), (186, 103, 95), (200, 114, 104)]
# species: (main fur colour, every fur colour, the four extra coats)
COATS = {
    "duckling": ((254, 230, 189),
        [(254, 230, 189), (253, 231, 196), (253, 220, 183), (253, 219, 178), (253, 235, 209)] + CREAM_SHADE,
        [(255, 214, 92), (176, 128, 92), (176, 178, 190), (244, 172, 78)]),
    "bunny": ((253, 217, 175),
        [(253, 217, 175), (253, 219, 178), (253, 212, 171), (253, 220, 183), (253, 223, 190), (249, 198, 160),
         (246, 205, 176), (246, 187, 145)] + CREAM_SHADE,
        [(250, 246, 240), (168, 164, 172), (150, 104, 80), (240, 160, 96)]),
    "kitten": ((253, 161, 83), ORANGE + ORANGE_SHADE,
        [(246, 222, 176), (112, 108, 124), (150, 168, 196), (160, 110, 76)]),
    "fox": ((253, 147, 73), ORANGE + ORANGE_SHADE + [(249, 198, 160), (246, 187, 145)],
        [(190, 110, 70), (214, 74, 52), (150, 152, 166), (240, 232, 218)]),
    "hedgehog": ((141, 80, 87),
        [(141, 80, 87), (186, 103, 95), (200, 114, 104), (131, 66, 80), (107, 58, 80), (166, 79, 84),
         (135, 93, 106), (165, 113, 123)],
        [(96, 62, 58), (176, 120, 74), (206, 170, 120), (188, 186, 192)]),
    "owl": ((186, 103, 95),
        [(186, 103, 95), (232, 135, 97), (252, 182, 121), (166, 79, 84), (131, 66, 80), (141, 80, 87)],
        [(206, 150, 96), (128, 130, 146), (140, 172, 190), (236, 232, 224)]),
    "raccoon": ((181, 142, 140),
        [(181, 142, 140), (202, 150, 147), (165, 113, 123), (135, 93, 106)],
        [(168, 124, 92), (214, 140, 84), (150, 166, 190), (226, 208, 176)]),
}

# The other colours of each animal (outlines, eyes, ears, beaks, feet, bellies),
# from the first cleaning's palette. A pixel is fur when the nearest colour to
# it, among these and its fur colours, is a fur colour.
NOT_FUR = {
    "duckling": [(51, 16, 43), (52, 30, 58), (58, 19, 56), (66, 27, 65), (75, 33, 68), (80, 42, 73), (88, 48, 78), (107, 58, 80), (113, 74, 96), (165, 113, 123), (166, 79, 84), (205, 91, 75), (221, 103, 76), (226, 153, 143), (251, 138, 67), (251, 155, 39), (252, 251, 250)],
    "bunny": [(58, 19, 56), (66, 27, 65), (75, 33, 68), (80, 42, 73), (88, 48, 78), (107, 58, 80), (165, 113, 123), (166, 79, 84), (186, 103, 95), (200, 114, 104), (205, 91, 75), (212, 132, 120), (221, 103, 76), (226, 153, 143), (232, 135, 97), (248, 132, 125), (252, 251, 250), (253, 231, 196), (253, 235, 209), (253, 241, 219), (253, 244, 225)],
    "kitten": [(51, 16, 43), (58, 19, 56), (66, 27, 65), (75, 33, 68), (80, 42, 73), (107, 58, 80), (113, 74, 96), (131, 66, 80), (135, 93, 106), (141, 80, 87), (165, 113, 123), (202, 150, 147), (212, 132, 120), (217, 166, 155), (226, 153, 143), (235, 184, 163), (246, 205, 176), (248, 132, 125), (252, 251, 250), (253, 231, 196), (253, 235, 209), (253, 236, 212)],
    "fox": [(51, 16, 43), (58, 19, 56), (66, 27, 65), (75, 33, 68), (80, 42, 73), (88, 48, 78), (107, 58, 80), (131, 66, 80), (212, 132, 120), (217, 166, 155), (226, 153, 143), (235, 184, 163), (246, 205, 176), (248, 132, 125), (252, 251, 250), (253, 212, 171), (253, 223, 190), (253, 231, 196), (253, 235, 209), (253, 236, 212), (253, 241, 219), (253, 244, 225)],
    "hedgehog": [(52, 30, 58), (66, 41, 63), (75, 33, 68), (80, 42, 73), (88, 48, 78), (181, 142, 140), (202, 150, 147), (212, 132, 120), (226, 153, 143), (246, 187, 145), (248, 132, 125), (249, 198, 160), (252, 182, 121), (252, 251, 250), (253, 212, 171), (253, 217, 175), (253, 219, 178)],
    "owl": [(66, 27, 65), (66, 41, 63), (75, 33, 68), (80, 42, 73), (88, 48, 78), (107, 58, 80), (113, 74, 96), (165, 113, 123), (200, 114, 104), (202, 150, 147), (205, 91, 75), (212, 132, 120), (217, 166, 155), (226, 153, 143), (246, 187, 145), (249, 198, 160), (251, 155, 39), (252, 251, 250), (253, 212, 171), (253, 217, 175), (253, 219, 178), (253, 220, 183), (253, 223, 190), (253, 231, 196), (253, 244, 225)],
    "raccoon": [(51, 16, 43), (52, 30, 58), (58, 19, 56), (66, 27, 65), (66, 41, 63), (75, 33, 68), (80, 42, 73), (88, 48, 78), (107, 58, 80), (113, 74, 96), (166, 79, 84), (217, 166, 155), (235, 184, 163), (246, 205, 176), (248, 132, 125), (252, 251, 250), (253, 223, 190), (253, 231, 196), (253, 235, 209), (253, 236, 212), (253, 237, 217), (253, 241, 219), (253, 244, 225)],
}


def hsv(c):
    return colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)


def recolour(c, main, coat):
    h, s, v = hsv(c)
    mh, ms, mv = hsv(main)
    th, ts, tv = hsv(coat)
    s2 = min(1.0, max(0.0, ts + (s - ms) * 0.6))
    v2 = min(1.0, max(0.0, tv * v / mv))
    r, g, b = colorsys.hsv_to_rgb(th, s2, v2)
    return (round(r * 255), round(g * 255), round(b * 255))


for species, (main, fur, coats) in COATS.items():
    drawn = Image.open(DIR + species + ".png").convert("RGBA")
    known = [(c, True) for c in fur] + [(c, False) for c in NOT_FUR[species]]
    is_fur = {}
    for colour in set(p[:3] for p in drawn.get_flattened_data() if p[3]):
        is_fur[colour] = min(known, key=lambda k: sum((a - b) ** 2 for a, b in zip(k[0], colour)))[1]
    for index, coat in enumerate(coats, start=1):
        made = drawn.copy()
        px = made.load()
        for y in range(made.height):
            for x in range(made.width):
                r, g, b, a = px[x, y]
                if a and is_fur[(r, g, b)]:
                    px[x, y] = recolour((r, g, b), main, coat) + (a,)
        made.save(DIR + "%s_%d.png" % (species, index))

if ARGS:  # a sheet to look at: every species down, its five coats across
    sheet = Image.new("RGB", (5 * 430, len(COATS) * 370), (120, 170, 110))
    for row, species in enumerate(COATS):
        for index in range(5):
            name = species + (".png" if index == 0 else "_%d.png" % index)
            im = Image.open(DIR + name)
            big = im.resize((im.width * BIG, im.height * BIG), Image.NEAREST)
            sheet.paste(big, (index * 430 + 10, row * 370 + 5), big)
    sheet.save(ARGS[0])
