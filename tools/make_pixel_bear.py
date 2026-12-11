"""Makes the bear's pictures in art/animals/pixel from Joey's pictures (10 Dec 2026).

`bear_angry.png` is the bear coming, from the side ('ChatGPT Image Dec 8, 2026 at
12_35_03 PM-1.png'), and `bear_back.png` the bear running off, from behind
('Chunky Pixel Bear from Behind-1.png'). Each is read at its own grid by the
animals' cleaner, every drawn pixel kept. The side view was drawn fine (6.1
source pixels to one) and the back view coarse (11.4), so the back view is
doubled to sit beside it. The mauve ground shadow under the side view is rubbed
out, and so is the paper shut in between its legs. The game draws them at a size of its own (`Bear.HEIGHT`).

Run it from the project folder: `python3 tools/make_pixel_bear.py <folder with the two pictures>`,
then Godot `--import`. The pictures are in `art_assets/animals` on Joey's Mac.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
import clean_pixel_animals as cleaner

ANGRY = ("ChatGPT Image Dec 8, 2026 at 12_35_03 PM-1.png", 6.1)
BACK = ("Chunky Pixel Bear from Behind-1.png", 11.4)
SHADOW = (186, 140, 160)   # the mauve drawn under the side view


def no_shadow(rgb, alpha):
    """Mauve, low down and open to the outside is the ground shadow."""
    alpha = alpha.copy()
    mauve = (np.abs(rgb.astype(int) - SHADOW).sum(2) < 70) & (alpha > 0)
    mauve[: int(alpha.shape[0] * 0.7)] = False
    alpha[mauve] = 0
    lab, count = ndimage.label(alpha > 0)
    alpha[lab != 1 + int(np.argmax(ndimage.sum(alpha > 0, lab, range(1, count + 1))))] = 0
    return cleaner.crop(rgb, alpha)


def main() -> None:
    source = Path(sys.argv[1])
    out = Path("art/animals/pixel")
    rgb, alpha, _grid = cleaner.clean(str(source / ANGRY[0]), ANGRY[1], holes=900)
    rgb, alpha = no_shadow(rgb, alpha)
    Image.fromarray(np.dstack([rgb, alpha]), "RGBA").save(out / "bear_angry.png")
    print("bear_angry", (rgb.shape[1], rgb.shape[0]))
    rgb, alpha, _grid = cleaner.clean(str(source / BACK[0]), BACK[1])
    back = Image.fromarray(np.dstack([rgb, alpha]), "RGBA")
    back = back.resize((back.width * 2, back.height * 2), Image.NEAREST)
    back.save(out / "bear_back.png")
    print("bear_back", back.size)


if __name__ == "__main__":
    main()
