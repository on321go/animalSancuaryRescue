"""How the pictures in art/animals/pixel were made (re-done 4 Dec 2026, evening).

Each source is a 1254 by 1254 pixel-style picture on a cream background. The
drawing has its own grid of big "pixels". This finds that grid for each
picture and writes one output pixel per drawn pixel, so outlines and small
details are kept as drawn. (The first version shrank every picture below its
grid, which thinned the outlines and lost cheeks, highlights and mouths.)
A cell that is a good part outline becomes outline, so lines never break.
All seven share one palette.

Usage: python3 tools/clean_pixel_animals.py <out dir> [--fine] name=source.png ...
The source pictures are not in the project.

--fine makes the close-up pictures in art/animals/pixel/fine (5 Dec 2026):
the same drawings at twice the detail, two pixels for each one of the usual
picture's. The drawings carry face detail (beaks, mouths, cheeks, the shine
in an eye) finer than their own big pixels, which only shows at this size.
The owl and hedgehog are simply not halved; the others are read at half
their grid. The game uses them on cards and other close-ups only.
"""
import sys, numpy as np
from PIL import Image
from collections import Counter
from scipy import ndimage

COLOURS = 96
# The size of one drawn pixel in each source, in source pixels (measured from
# the lengths of flat runs of colour). The owl and hedgehog were drawn finer,
# with outlines two of their pixels thick: they are read at their own grid and
# then halved (HALVE), so their outlines are one pixel thick like the others.
SIZE = dict(duckling=10.3, fox=9.0, owl=5.75, kitten=8.9, bunny=10.2, hedgehog=6.15, raccoon=8.0)
HALVE = dict(owl=(1, 1), hedgehog=(1, 0))   # where each pair of pixels starts, picked by eye
OUTLINE = 0.42   # this share of a cell being outline makes the cell outline


def is_dark(px):
    return px.sum(-1) < 250


def grid(profile, size):
    """Best (period, offset) for edge counts along one axis, close to `size`."""
    best = (-1e9, 0, 0)
    xs = np.arange(len(profile))
    for p in np.arange(size * 0.94, size * 1.06, 0.01):
        for o in np.arange(0, p, 0.25):
            d = np.abs(((xs - o + p / 2) % p) - p / 2)   # distance to nearest line
            score = profile[d <= 0.6].mean() - profile[d > 1.6].mean()
            if score > best[0]:
                best = (score, p, o)
    return best[1], best[2]


def crop(rgb, al):
    ys, xs = np.where(al > 0)
    sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    return rgb[sl], al[sl]


def clean(path, size, fine=False, box=None, holes=0, keep_cream=False):
    """`box` (left, top, right, bottom): read only that part of the picture.
    `holes`: paper shut inside the drawing (a rope's middle, a handle) of at least this many
    source pixels, flat like the paper round it, is left out too. `keep_cream`: but not if it
    is warmer than paper (a cream highlight on a white piece: a fridge, a bath, a vase)."""
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    if box:
        a = a[box[1]:box[3], box[0]:box[2]]
    bg = np.median(a[:40, :40].reshape(-1, 3), axis=0)
    lab, _ = ndimage.label(np.abs(a - bg).sum(2) < 34)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    fg = ~np.isin(lab, list(border))
    l2, c = ndimage.label(fg)
    fg = l2 == (1 + int(np.argmax(ndimage.sum(fg, l2, range(1, c + 1)))))
    if holes:
        for i in set(np.unique(lab[fg])) - {0}:
            shut = lab == i
            if shut.sum() >= holes and a[shut].std(0).max() < 6:
                if keep_cream and a[shut][:, 0].mean() - a[shut][:, 2].mean() > 8:
                    continue
                fg &= ~shut
    ys, xs = np.where(fg)
    x0, x1, y0, y1 = xs.min() - 14, xs.max() + 15, ys.min() - 14, ys.max() + 15
    box = a[y0:y1, x0:x1]; fgb = fg[y0:y1, x0:x1]
    ex = (np.abs(np.diff(box, axis=1)).sum(2) > 45).sum(0).astype(float)
    ey = (np.abs(np.diff(box, axis=0)).sum(2) > 45).sum(1).astype(float)
    px, ox = grid(ex, size); py, oy = grid(ey, size)
    if fine:   # the same grid, each cell cut in four
        px /= 2; py /= 2
    cols = np.arange(ox + 1 - px, box.shape[1], px); rows = np.arange(oy + 1 - py, box.shape[0], py)
    h, w = len(rows), len(cols)
    rgb = np.zeros((h, w, 3), np.uint8); al = np.zeros((h, w), np.uint8)
    for j in range(h):
        for i in range(w):
            ya, yb = max(int(round(rows[j])) + 1, 0), int(round(rows[j] + py)) - 1
            xa, xb = max(int(round(cols[i])) + 1, 0), int(round(cols[i] + px)) - 1
            m = fgb[ya:yb, xa:xb]
            if m.size == 0 or m.mean() < 0.5:
                continue
            pxs = box[ya:yb, xa:xb][m]
            dark = is_dark(pxs)
            if dark.mean() >= OUTLINE:
                pxs = pxs[dark]
            q = pxs // 12
            key = Counter(map(tuple, q)).most_common(1)[0][0]
            rgb[j, i] = pxs[(q == key).all(1)].mean(0); al[j, i] = 255
    return (*crop(rgb, al), (px, py))


def halve(rgb, al, phase):
    """Two by two into one, starting at `phase` (dy, dx). Two outline pixels
    in a block make it outline."""
    dy, dx = phase
    r = np.pad(rgb, ((dy, 2), (dx, 2), (0, 0))); a = np.pad(al, ((dy, 2), (dx, 2)))
    h, w = a.shape[0] // 2, a.shape[1] // 2
    r = r[: h * 2, : w * 2].reshape(h, 2, w, 2, 3).transpose(0, 2, 1, 3, 4).reshape(h, w, 4, 3).astype(int)
    a = a[: h * 2, : w * 2].reshape(h, 2, w, 2).transpose(0, 2, 1, 3).reshape(h, w, 4)
    out = np.zeros((h, w, 3), np.uint8); oa = np.zeros((h, w), np.uint8)
    for j in range(h):
        for i in range(w):
            on = a[j, i] > 0
            if on.sum() < 2:
                continue
            px = r[j, i][on]
            dark = px.sum(-1) < 330
            if dark.sum() >= 2:
                px = px[dark]
            q = px // 12
            key = Counter(map(tuple, q)).most_common(1)[0][0]
            out[j, i] = px[(q == key).all(1)].mean(0); oa[j, i] = 255
    return crop(out, oa)


def drop_shadow(rgb, al):
    """The kitten's drawn ground shadow: mauve, low down, open to the outside."""
    al = al.copy()
    mauve = (np.abs(rgb.astype(int) - (184, 133, 149)).sum(2) < 60) & (al > 0)
    mauve[: int(al.shape[0] * 0.7)] = False
    lab, c = ndimage.label(mauve)
    outside = ndimage.binary_dilation(al == 0) | np.pad(np.zeros((al.shape[0] - 1, al.shape[1]), bool), ((0, 1), (0, 0)), constant_values=True)
    for k in range(1, c + 1):
        if (outside & (lab == k)).any():
            al[lab == k] = 0
    lab, c = ndimage.label(al > 0)
    al[lab != 1 + int(np.argmax(ndimage.sum(al > 0, lab, range(1, c + 1))))] = 0
    return crop(rgb, al)


if __name__ == "__main__":
    fine = "--fine" in sys.argv
    args = [a for a in sys.argv[1:] if a != "--fine"]
    out_dir = args[0]; out = {}
    for arg in args[1:]:
        name, path = arg.split("=")
        # Fine: twice the detail. The owl and hedgehog are simply not halved;
        # the others are read at half their grid.
        rgb, al, g = clean(path, SIZE[name], fine and name not in HALVE)
        if name in HALVE and not fine:
            rgb, al = halve(rgb, al, HALVE[name])
        if name == "kitten":
            rgb, al = drop_shadow(rgb, al)
        out[name] = (rgb, al)
        print(name, rgb.shape[1], "x", rgb.shape[0], "grid %.2f %.2f" % g)
    allpx = np.concatenate([r[a_ > 0] for r, a_ in out.values()])
    pal = Image.fromarray(allpx.reshape(1, -1, 3)).quantize(COLOURS, method=Image.Quantize.MEDIANCUT, kmeans=3)
    for n, (rgb, al) in out.items():
        q = Image.fromarray(rgb).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
        Image.merge("RGBA", (*q.split(), Image.fromarray(al))).save(f"{out_dir}/{n}.png")
