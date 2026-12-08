#!/usr/bin/env python3
"""Makes the garden bed's crop pictures in art/farm/pixel from the farm pack's
Plants.png (craftpix-net-471853): the carrot as a small sprout (a bed that is
planted) and grown with its root showing (a bed that is ready). Each is a box
cut from the sheet, trimmed to what is drawn and doubled like every pack
piece: a pack pixel is two of the game's.

Run it from the project folder: python3 tools/make_pixel_farm.py art_assets,
then Godot --import.
"""
import sys
from pathlib import Path

from PIL import Image

PACK = "craftpix-net-471853-top-down-farm-with-animals-pixel-art-asset-pack/PNG/Plants.png"
# name -> box in the sheet (left, top, right, bottom).
CROPS = {
    "carrot_sprout": (0, 80, 16, 112),
    "carrot_ready": (32, 80, 48, 112),
}


def main() -> None:
    packs = Path(sys.argv[1])
    out = Path("art/farm/pixel")
    out.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(packs / PACK).convert("RGBA")
    for name, box in CROPS.items():
        piece = sheet.crop(box)
        piece = piece.crop(piece.getbbox())
        piece = piece.resize((piece.width * 2, piece.height * 2), Image.NEAREST)
        piece.save(out / f"{name}.png")
        print(name, piece.size)


if __name__ == "__main__":
    main()
