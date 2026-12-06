"""The townsfolk's pictures in art/town/pixel (5 Dec 2026).

    python3 tools/make_pixel_people.py [art_assets]

Reads Joey's ten front-facing figures in art_assets/town-people (not in git), each about
1000 px tall on a near-white ground, and for each one: cuts it from its ground, gives it its
skin tone, shrinks it so that it stands a little taller than the girl (SHRINK source pixels to
one picture pixel), cuts the colours down and darkens its outside edge as the girl's is.
Each also gets <name>_bust.png, from the waist up and about twice as fine, for cards.

Since 5 Dec 2026 (night) every figure keeps the skin it was drawn with (tone="light" for all):
Joey found the recoloured ones looked off and will make standard figures and clothing to
assemble instead. The recolouring below is kept, unused, for reference.

Skin: every source figure is light-skinned. The skin is found by colour (the face first, then
whatever on the head and the bare arms has the face's hue and is as strongly coloured) and is
multiplied from the face's colour to the tone wanted, so the shading stays. Hats, sleeves,
rope and bread are close to skin in colour, so each person says where their arms are and
which boxes are not skin. A new figure needs a line in PEOPLE and a look at the result.
Run Godot with --import afterwards.
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

SHRINK = 9.6
COLOURS = 40
WAIST = 0.52      # this share of a figure, from the top, is its waist up
BUST = 96         # how tall the waist-up picture is
BUST_FADE = 8     # its bottom rows fade out
SOURCE = "town-people/ChatGPT Image Dec 5, 2026 at %s.png"
TONES = {"light": None, "tan": (200, 144, 102), "brown": (160, 104, 72), "deep": (112, 70, 50)}
# name: source file, tone, hands = (top, bottom, how far from the middle) as shares of the
# figure, drop = boxes (x0, y0, x1, y1) of things that are skin-coloured but not skin.
PEOPLE = {
    "baker":       dict(src="10_49_47 AM-1", tone="light", hands=(0.47, 0.66, 0.2)),
    "gardener":    dict(src="10_49_48 AM-2", tone="light", hands=(0.455, 0.66, 0.2), drop=[(0.72, 0.15, 1, 0.3)]),
    "keeper":      dict(src="10_43_01 AM-4", tone="light", hands=(0.50, 0.62, 0.3), drop=[(0, 0.27, 0.33, 0.47), (0.33, 0.30, 0.7, 0.47)]),
    "librarian":   dict(src="10_43_02 AM-5", tone="light", hands=(0.50, 0.66, 0.2), drop=[(0.6, 0.5, 1, 0.6)]),
    "fisher":      dict(src="10_43_02 AM-6", tone="light", hands=(0.50, 0.62, 0.25)),
    "teacher":     dict(src="10_43_00 AM-2", tone="light", hands=(0.455, 0.66, 0.2)),
    "carpenter":   dict(src="10_43_03 AM-7", tone="light", hands=(0.47, 0.66, 0.2)),
    "mailcarrier": dict(src="10_43_04 AM-8", tone="light", hands=(0.47, 0.66, 0.2)),
    # Two with no home and no request yet: they stand in the square.
    "elder":       dict(src="10_43_00 AM-1", tone="light", hands=(0.50, 0.66, 0.25)),
    "cook":        dict(src="10_43_01 AM-3", tone="light", hands=(0.50, 0.64, 0.3), drop=[(0, 0, 1, 0.125)]),
}


def cut_out(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    ground = a[5, 5]
    lab, _ = ndi.label(np.abs(a - ground).sum(2) <= 40)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    figure = ~np.isin(lab, list(border))
    ys, xs = np.where(figure)
    box = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    a, figure, lab = a[box], figure[box], lab[box]
    # Ground caught between the legs is not joined to the border: take it out too.
    low = np.zeros(figure.shape, bool)
    low[int(figure.shape[0] * 0.6):] = True
    for i in np.unique(lab[(lab > 0) & figure & low]):
        if (lab == i).sum() > 60 and low[lab == i].all():
            figure[lab == i] = False
    return a.astype(float), figure


def hsv(a):
    r, g, b = [a[..., i] / 255.0 for i in range(3)]
    mx, mn = a.max(2) / 255.0, a.min(2) / 255.0
    d = mx - mn
    safe = np.where(d > 1e-6, d, 1)
    h = np.where(mx == r, (g - b) / safe, np.where(mx == g, 2 + (b - r) / safe, 4 + (r - g) / safe))
    return (h / 6.0 % 1.0) * 360, np.where(mx > 0, d / np.where(mx > 0, mx, 1), 0), mx


def skin_mask(a, figure, hands, drop=()):
    H, W = figure.shape
    h, s, v = hsv(a)
    cand = figure & (h >= 10) & (h <= 36) & (s >= 0.2) & (s <= 0.56) & (v >= 0.6)
    # The face: the big skin-coloured patch nearest the middle of the head.
    top = cand.copy()
    top[int(H * 0.30):] = False
    lab, n = ndi.label(ndi.binary_opening(top, iterations=2))
    best = None
    for i in range(1, n + 1):
        m = lab == i
        if m.sum() < 1500:
            continue
        ys, xs = np.where(m)
        score = m.sum() - abs(xs.mean() - W / 2) * 20 - (ys.mean() / H < 0.07) * 1e6
        if best is None or score > best[0]:
            best = (score, m)
    face = best[1]
    base = np.median(a[face], axis=0)
    near = cand & (np.abs(h - np.median(h[face])) <= 6) & (s >= np.median(s[face]) - 0.06)
    keep = np.zeros_like(near)
    lab, n = ndi.label(near)
    face_top = np.where(face)[0].min()
    for i in range(1, n + 1):
        m = lab == i
        if m.sum() < 120:
            continue
        ys, xs = np.where(m)
        if (m & face).any() or (ys.min() >= face_top and ys.mean() / H < 0.34 and abs(xs.mean() - W / 2) / W < 0.3):
            keep |= m          # the face, ears and neck
    yy, xx = np.mgrid[0:H, 0:W]
    lab, n = ndi.label(near & (yy > hands[0] * H) & (yy < hands[1] * H) & (np.abs(xx - W / 2) > hands[2] * W))
    for i in range(1, n + 1):
        if (lab == i).sum() >= 150:
            keep |= lab == i   # bare arms and hands
    for x0, y0, x1, y1 in drop:
        keep[int(y0 * H):int(y1 * H), int(x0 * W):int(x1 * W)] = False
    return keep, base


def shrink(a, figure, by=SHRINK):
    w, h = round(figure.shape[1] / by), round(figure.shape[0] / by)
    # Colour times cover, so nothing of the ground bleeds into the edge.
    pm = np.dstack([a * figure[..., None], figure * 255.0]).astype(np.uint8)
    small = np.asarray(Image.fromarray(pm, "RGBA").resize((w, h), Image.LANCZOS)).astype(float)
    cover = small[..., 3]
    rgb = np.where(cover[..., None] > 0, small[..., :3] * 255.0 / np.maximum(cover[..., None], 1), 0).clip(0, 255)
    solid = cover > 140
    im = Image.fromarray(rgb.astype(np.uint8), "RGB").filter(ImageFilter.UnsharpMask(radius=1, percent=80, threshold=0))
    out = np.asarray(im.quantize(COLOURS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")).copy()
    edge = solid & ~ndi.binary_erosion(solid)
    pale = edge & (out.sum(2) > 260)
    out[pale] = (out[pale] * 0.45).astype(np.uint8)
    im = Image.fromarray(np.dstack([out, solid * 255]).astype(np.uint8), "RGBA")
    return im.crop(im.getbbox())


def people(root, out):
    os.makedirs(out, exist_ok=True)
    made = {}
    for name, who in PEOPLE.items():
        a, figure = cut_out(os.path.join(root, SOURCE % who["src"]))
        tone = TONES[who["tone"]]
        if tone is not None:
            mask, base = skin_mask(a, figure, who["hands"], who.get("drop", ()))
            a[mask] = np.clip(a[mask] / np.maximum(base, 1) * np.array(tone), 0, 255)
        im = shrink(a, figure)
        im.save(os.path.join(out, name + ".png"))
        made[name] = im
        # For cards: from the waist up, BUST pixels tall, so the face can be seen.
        rows = int(figure.shape[0] * WAIST)
        cols = np.where(figure[:rows].any(0))[0]
        part = (slice(0, rows), slice(cols.min(), cols.max() + 1))
        bust = shrink(a[part], figure[part], rows / BUST)
        px = np.asarray(bust).copy()
        fade = min(BUST_FADE, bust.height)
        px[-fade:, :, 3] = (px[-fade:, :, 3] * np.linspace(1.0, 0.0, fade + 2)[1:-1, None]).astype(np.uint8)
        Image.fromarray(px, "RGBA").save(os.path.join(out, name + "_bust.png"))
    return made


if __name__ == "__main__":
    made = people(sys.argv[1] if len(sys.argv) > 1 else "art_assets", "art/town/pixel")
    print({name: im.size for name, im in made.items()})
