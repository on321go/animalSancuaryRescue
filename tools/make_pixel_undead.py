"""Makes the undead's pictures in art/undead/pixel from Joey's pictures (15 Dec 2026).

Two of the eight creatures in `art_assets/undead` are used: the skeleton with
the red scarf (at the Bear Cave) and the skeleton in the red bandana (at the
Wolf Den), each standing (13 Dec) and attacking (14 Dec). The pictures are
1254 square, painted finer than any grid of big pixels, so the animals'
cleaner cannot read them: each is cut from its paper, its mauve ground shadow
and the paper shut in between its bones rubbed out, then shrunk by one
number for all four (SHRINK, which stands the scarfed skeleton 92 tall, a
little over the girl's 90), brought down to a few colours and given a dark
outline one pixel thick. The undead bear and wolf (the Bone Bear and the
Bone Wolf of the dens' boss rooms, 15 Dec, evening) are cut the same way and
shrunk by their own numbers (BEASTS), less than the skeletons, to stand as
big beside her as a bear and a wolf should; their ground shadow is looked
for only in the lowest fifth, as the wolf's coat is mauve too. `bones.png` is a stand-in until Joey makes one: the
scarfed skeleton's skull, cut from its picture, on a few bones drawn here in
its colours.

Run it from the project folder: `python3 tools/make_pixel_undead.py <folder with the pictures>`,
then Godot `--import`. The pictures are in `art_assets/undead` on Joey's Mac.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

PICTURES = {
    "skeleton": "ChatGPT Image Dec 13, 2026 at 10_59_37 AM-4.png",
    "skeleton_attack": "ChatGPT Image Dec 14, 2026 at 10_12_16 AM-4.png",
    "bandit": "ChatGPT Image Dec 13, 2026 at 10_59_38 AM-6.png",
    "bandit_attack": "ChatGPT Image Dec 14, 2026 at 10_12_19 AM-6.png",
}
## The beasts: the file and how much each is shrunk by.
BEASTS = {
    "bone_bear": ("ChatGPT Image Dec 13, 2026 at 10_59_39 AM-8.png", 5.6),
    "bone_bear_attack": ("ChatGPT Image Dec 14, 2026 at 10_12_20 AM-8.png", 5.6),
    "bone_wolf": ("ChatGPT Image Dec 13, 2026 at 10_59_39 AM-7.png", 6.6),
    "bone_wolf_attack": ("ChatGPT Image Dec 14, 2026 at 10_12_20 AM-7.png", 6.6),
}
SHRINK = 9.0
COLOURS = 40
OUTLINE = (52, 36, 40)
HOLE = 150   # paper shut inside the drawing, of at least this many source pixels


def cut(path, shadow_from=0.66, dark=False):
    """The figure alone: (rgb, on) at the picture's own size, cropped."""
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    paper = np.median(a[:40, :40].reshape(-1, 3), axis=0)
    flat = np.abs(a - paper).sum(2) < 40
    lab, _ = ndimage.label(flat)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    on = ~np.isin(lab, list(border))
    # Paper shut in between ribs, arms and legs.
    for i in set(np.unique(lab[on])) - {0}:
        shut = lab == i
        if shut.sum() >= HOLE and np.abs(a[shut].mean(0) - paper).sum() < 14:
            on &= ~shut
    # The ground shadow: mauve, in the lowest third. The red swipe drawn in
    # front of the bandit is kept: it is redder than it is blue.
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mauve = (b > g + 12) & (r > g + 4) & (b >= r - 28) & (r + g + b > 420) & (np.abs(r - b) < 45)
    if dark:
        # The attacking bear's shadow is darker than the rest; nothing of a bear is mauve.
        mauve |= (b > g + 6) & (np.abs(r - b) < 40) & (r + g + b > 240)
    ys = np.where(on.any(1))[0]
    mauve[: int(ys.min() + (ys.max() - ys.min()) * shadow_from)] = False
    on &= ~mauve
    on = ndimage.binary_opening(on, iterations=2)
    lab, count = ndimage.label(on)
    sizes = ndimage.sum(on, lab, range(1, count + 1))
    on = np.isin(lab, [1 + i for i in range(count) if sizes[i] >= 400])
    ys, xs = np.where(on)
    box = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    return a[box].astype(np.uint8), on[box]


def shrink(rgb, on, by=None):
    """One pixel for every SHRINK by SHRINK, a few colours, a dark outline."""
    by = by or SHRINK
    h, w = on.shape
    size = (max(1, round(w / by)), max(1, round(h / by)))
    alpha = Image.fromarray((on * 255).astype(np.uint8)).resize(size, Image.BOX)
    pre = Image.fromarray((rgb * on[..., None]).astype(np.uint8)).resize(size, Image.BOX)
    al = np.asarray(alpha).astype(float) / 255.0
    small = np.asarray(pre).astype(float) / np.maximum(al, 0.01)[..., None]
    solid = al >= 0.5
    small = np.clip(small, 0, 255).astype(np.uint8)
    # A little more contrast, as shrinking greys things.
    small = np.clip((small.astype(float) - 128.0) * 1.12 + 128.0, 0, 255).astype(np.uint8)
    flat = Image.fromarray(small[solid][None, :, :]).quantize(COLOURS, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    out = np.zeros(small.shape, np.uint8)
    out[solid] = np.asarray(flat)[0]
    edge = solid & ~ndimage.binary_erosion(solid, border_value=0)
    out[edge] = OUTLINE
    return out, (solid * 255).astype(np.uint8)


def bones(rgb, alpha):
    """A small pile: three bones drawn in the skeleton's bone colours, its skull on them."""
    solid = alpha > 0
    # The skull: the top of the standing skeleton, as far down as its jaw.
    top = slice(0, 30)
    cols = np.where(solid[top].any(0))[0]
    # Its head is the right-hand lump of the top rows.
    head = np.where(solid[4])[0]
    left = max(head.min() - 3, 0)
    skull = Image.fromarray(np.dstack([rgb[top, left: left + 30], alpha[top, left: left + 30]]), "RGBA")
    light, mid = (232, 220, 190), (196, 176, 140)
    pile = Image.new("RGBA", (46, 34), (0, 0, 0, 0))
    draw = ImageDraw.Draw(pile)
    for (x0, y0, x1, y1) in [(3, 27, 30, 30), (16, 30, 43, 27), (8, 22, 24, 29)]:
        draw.line((x0, y0, x1, y1), fill=OUTLINE + (255,), width=6)
        for (x, y) in [(x0, y0), (x1, y1)]:
            draw.ellipse((x - 4, y - 4, x + 4, y + 4), fill=OUTLINE + (255,))
    for (x0, y0, x1, y1) in [(3, 27, 30, 30), (16, 30, 43, 27), (8, 22, 24, 29)]:
        draw.line((x0, y0, x1, y1), fill=light + (255,), width=4)
        for (x, y) in [(x0, y0), (x1, y1)]:
            draw.ellipse((x - 3, y - 3, x + 3, y + 3), fill=light + (255,))
        draw.line((x0, y0 + 1, x1, y1 + 1), fill=mid + (255,), width=1)
    pile.alpha_composite(skull, (9, 0))
    return pile


def main() -> None:
    source = Path(sys.argv[1])
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("art/undead/pixel")
    out.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, file in PICTURES.items():
        rgb, alpha = shrink(*cut(source / file))
        made[name] = (rgb, alpha)
        Image.fromarray(np.dstack([rgb, alpha]), "RGBA").save(out / (name + ".png"))
        print(name, (rgb.shape[1], rgb.shape[0]))
    for name, (file, by) in BEASTS.items():
        rgb, alpha = shrink(*cut(source / file, 0.8, name.startswith("bone_bear")), by=by)
        Image.fromarray(np.dstack([rgb, alpha]), "RGBA").save(out / (name + ".png"))
        print(name, (rgb.shape[1], rgb.shape[0]))
    pile = bones(*made["skeleton"])
    pile.save(out / "bones.png")
    print("bones", pile.size)


if __name__ == "__main__":
    main()
