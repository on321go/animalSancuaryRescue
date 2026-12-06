"""Makes the wagon's pictures in art/wagon/pixel from Joey's two side views in
art_assets/wagon: cart_side.png (the buggy) and trailer_side.png (the cart
hitched on behind). Each is read at its own grid of drawn pixels, as the
animals were (clean_pixel_animals.py), so a drawn pixel is one picture pixel.
The cream paper showing through the open cab and the drawn ground shadow are
rubbed out, and the pictures are turned to face right, as the game draws them.

Every picture comes in two: the whole thing, drawn behind whoever rides, and
`_front`, the parts that stand in front of them (FRONT below, picked by eye,
in the source picture's own pixels before it is turned round).

  wagon.png, wagon_front.png            the buggy: roof, windscreen, wheel and body in front
  cart_big.png, cart_big_front.png      the trailer as drawn (five seats)
  cart_small.png, cart_small_front.png  the same with the stretch between its wheels cut out (three)

Usage, from the project folder: python3 tools/make_pixel_wagon.py art_assets
then run Godot with --import.
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clean_pixel_animals as cleaner

SIZE = 6.2                 # source pixels to one drawn pixel, both pictures
PAPER = (253, 246, 238)    # the background, which also shows through the cab
SHADOW = (226, 194, 177)   # the drawn ground shadow
# In front of the riders, in the buggy: the roof and its trim, everything
# forward of the seats (windscreen, steering wheel, bonnet), the body from
# the seat cushions down, and the rear post and tail.
WAGON_FRONT = dict(roof=28, nose=66, wheel=73, wheel_low=70, belt=80, tail=166)
# In the trailer: everything from the near rim down.
CART_RIM = 18
# The columns between the trailer's wheel arches, left out of the small cart.
CART_CUT = (88, 124)


def cut_out(path):
    rgb, al = cleaner.clean(path, SIZE)[:2]
    c = rgb.astype(int)
    al = al.copy()
    # Paper: any big patch of it, or one open to the outside. Small specks of
    # the same white (wheel hubs, the battery sign) are part of the drawing.
    paper = (np.abs(c - PAPER).sum(2) < 30) & (al > 0)
    lab, n = ndimage.label(paper)
    outside = ndimage.binary_dilation(al == 0)
    for k in range(1, n + 1):
        patch = lab == k
        if patch.sum() >= 14 or (patch & outside).any():
            al[patch] = 0
    low = np.zeros(al.shape, bool)
    low[int(al.shape[0] * 0.75):] = True
    al[low & (np.abs(c - SHADOW).sum(2) < 48)] = 0
    lab, n = ndimage.label(al > 0)
    al[lab != 1 + int(np.argmax(ndimage.sum(al > 0, lab, range(1, n + 1))))] = 0
    ys, xs = np.where(al > 0)
    # Keep the columns as they are (FRONT is measured in them); trim rows only.
    return rgb[: ys.max() + 1], al[: ys.max() + 1]


def save(rgb, al, path):
    im = Image.fromarray(np.dstack([rgb, al]), "RGBA").transpose(Image.FLIP_LEFT_RIGHT)
    im.save(path)
    return im.size


def main(root, out):
    os.makedirs(out, exist_ok=True)
    made = {}
    rgb, al = cut_out(os.path.join(root, "wagon", "cart_side.png"))
    ys, xs = np.mgrid[: al.shape[0], : al.shape[1]]
    f = WAGON_FRONT
    front = (ys < f["roof"]) | (xs < f["nose"]) | ((xs < f["wheel"]) & (ys < f["wheel_low"])) | (ys >= f["belt"]) | (xs >= f["tail"])
    made["wagon"] = save(rgb, al, os.path.join(out, "wagon.png"))
    save(rgb, np.where(front, al, 0).astype(np.uint8), os.path.join(out, "wagon_front.png"))
    rgb, al = cut_out(os.path.join(root, "wagon", "trailer_side.png"))
    a, b = CART_CUT
    for name, keep in (("cart_big", slice(None)), ("cart_small", np.r_[0:a, b:al.shape[1]])):
        r, m = rgb[:, keep], al[:, keep]
        rows = np.arange(m.shape[0])[:, None] >= CART_RIM
        made[name] = save(r, m, os.path.join(out, name + ".png"))
        save(r, np.where(rows, m, 0).astype(np.uint8), os.path.join(out, name + "_front.png"))
    return made


if __name__ == "__main__":
    print(main(sys.argv[1] if len(sys.argv) > 1 else "art_assets", "art/wagon/pixel"))
