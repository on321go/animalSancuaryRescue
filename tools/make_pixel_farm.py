#!/usr/bin/env python3
"""Makes the farm's pictures in art/farm/pixel from the farm pack
(craftpix-net-471853). From Plants.png: the carrot as a small sprout (a bed
that is planted) and grown with its root showing (a bed that is ready), and
the strawberry, tomato and pumpkin the same way, the last two with a middle
stage as well. From
Houses.png: the raised hut as the coop, with its door open (by day) and shut
(at night). Each is a box cut from the sheet, trimmed to what is drawn and
doubled like every pack piece: a pack pixel is two of the game's.

The hen is Joey's picture, art_assets/farm/hen.png: read at its own grid like
the animals (clean_pixel_animals.py), one pixel per drawn pixel, with its
drawn mauve shadow rubbed out. Each picture is made only if its source is
there, so one pack file is enough to remake its pieces.

Run it from the project folder: python3 tools/make_pixel_farm.py art_assets,
then Godot --import.
"""
import sys
from pathlib import Path

from PIL import Image

PACK = "craftpix-net-471853-top-down-farm-with-animals-pixel-art-asset-pack/PNG/"
# sheet -> name -> box in the sheet (left, top, right, bottom).
PIECES = {
    "Plants.png": {
        "carrot_sprout": (0, 80, 16, 112),
        "carrot_ready": (32, 80, 48, 112),
        # The other crops: a sprout, a middle stage for one that takes more
        # than a morning, and in fruit.
        "strawberry_sprout": (256, 80, 272, 112),
        "strawberry_ready": (288, 80, 304, 112),
        "tomato_sprout": (256, 0, 288, 48),
        "tomato_mid": (288, 0, 320, 48),
        "tomato_ready": (352, 0, 384, 48),
        "pumpkin_sprout": (128, 48, 160, 80),
        "pumpkin_mid": (160, 48, 192, 80),
        "pumpkin_ready": (192, 48, 224, 80),
    },
    "Houses.png": {
        "coop_open": (229, 16, 265, 76),
        "coop_shut": (421, 160, 457, 220),
    },
}
HEN = "farm/hen.png"
HEN_GRID = 13.0             # source pixels to one of hers: she comes out the duckling's size
HEN_SHADOW = (212, 149, 164)  # the mauve drawn under her


def main() -> None:
    packs = Path(sys.argv[1])
    out = Path("art/farm/pixel")
    out.mkdir(parents=True, exist_ok=True)
    for file, pieces in PIECES.items():
        if not (packs / PACK / file).exists():
            print("skipped, not there:", file)
            continue
        sheet = Image.open(packs / PACK / file).convert("RGBA")
        for name, box in pieces.items():
            piece = sheet.crop(box)
            piece = piece.crop(piece.getbbox())
            piece = piece.resize((piece.width * 2, piece.height * 2), Image.NEAREST)
            piece.save(out / f"{name}.png")
            print(name, piece.size)
    if (packs / HEN).exists():
        hen(packs / HEN).save(out / "hen.png")
    else:
        print("skipped, not there:", HEN)


def hen(source: Path) -> Image.Image:
    import numpy as np
    sys.path.insert(0, str(Path(__file__).parent))
    import clean_pixel_animals as cleaner

    rgb, alpha, _grid = cleaner.clean(str(source), HEN_GRID)
    # The shadow lies under her feet, and shows between her legs too.
    mauve = np.abs(rgb.astype(int) - HEN_SHADOW).sum(2) < 45
    mauve[: int(alpha.shape[0] * 0.7)] = False
    alpha = alpha.copy()
    alpha[mauve] = 0
    rgb, alpha = cleaner.crop(rgb, alpha)
    print("hen", (rgb.shape[1], rgb.shape[0]))
    return Image.fromarray(np.dstack([rgb, alpha]), "RGBA")


if __name__ == "__main__":
    main()
