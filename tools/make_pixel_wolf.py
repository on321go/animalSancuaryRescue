"""Makes the wolf's pictures in art/animals/pixel from Joey's pictures (11 Dec 2026).

`wolf_angry.png` is the wolf coming, from the side ('ChatGPT Image Dec 8, 2026 at
12_35_05 PM-2.png'), and `wolf_back.png` the wolf running off, from behind
('Chunky Pixel-Art Wolf Sprite-2.png'; the file names in that folder do not
match what they show). Each is read at its own grid by the animals' cleaner
(6.1 and 5.2 source pixels to one). Both were drawn twice as fine as the wolf
is big, with outlines two pixels thick, so both are halved like the owl and
the hedgehog: the picture is then 63 tall (the game draws it at `Wolf.TALL`). The mauve
ground shadow under the side view is rubbed out as the bear's is.
The friendly wolf ('ChatGPT Image Dec 8, 2026 at 12_30_04 PM-6.png') is kept
beside them for befriending later and is not made into a picture yet.

Run it from the project folder: `python3 tools/make_pixel_wolf.py <folder with the two pictures>`,
then Godot `--import`. The pictures are in `art_assets/animals` on Joey's Mac.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import clean_pixel_animals as cleaner
import make_pixel_bear as bear

ANGRY = ("ChatGPT Image Dec 8, 2026 at 12_35_05 PM-2.png", 6.1)
BACK = ("Chunky Pixel-Art Wolf Sprite-2.png", 5.2)


def main() -> None:
    source = Path(sys.argv[1])
    out = Path("art/animals/pixel")
    rgb, alpha, _grid = cleaner.clean(str(source / ANGRY[0]), ANGRY[1], holes=900)
    rgb, alpha = bear.no_shadow(rgb, alpha)
    rgb, alpha = cleaner.halve(rgb, alpha, (0, 0))
    Image.fromarray(np.dstack([rgb, alpha]), "RGBA").save(out / "wolf_angry.png")
    print("wolf_angry", (rgb.shape[1], rgb.shape[0]))
    rgb, alpha, _grid = cleaner.clean(str(source / BACK[0]), BACK[1])
    rgb, alpha = cleaner.halve(rgb, alpha, (0, 0))
    Image.fromarray(np.dstack([rgb, alpha]), "RGBA").save(out / "wolf_back.png")
    print("wolf_back", (rgb.shape[1], rgb.shape[0]))


if __name__ == "__main__":
    main()
