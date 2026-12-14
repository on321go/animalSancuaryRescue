"""Makes the Hunter's dog's pictures in art/animals/pixel from Joey's pictures (14 Dec 2026).

The dog is the Rottweiler. `dog.png` is the dog at her side, from the side
('ChatGPT Image Dec 8, 2026 at 12_30_08 PM-10.png'), `dog_angry.png` the dog
barking at a bear or a wolf ('ChatGPT Image Dec 8, 2026 at 12_35_06 PM-4.png'),
`dog_back.png` the dog walking away from the viewer ('Chibi Rottweiler Back
View Sprite-9.png') and `dog_angry_back.png` the same while it runs in
('Menacing Pixel Rottweiler from Behind-4.png'). Each is read at its own grid
by the animals' cleaner (5.95, 6.9, 9.05 and 12.8 source pixels to one). The
two side views were drawn twice as fine as the dog is big, with outlines two
pixels thick, so both are halved like the wolf's; the back views are kept as
drawn. All four come out 55 to 63 tall (the game draws them at `Dog.TALL`).
The mauve ground shadow under the side views is rubbed out as the bear's is.
The Doberman's pictures are beside them and are not made into pictures yet.

Run it from the project folder: `python3 tools/make_pixel_dog.py <folder with the four pictures>`,
then Godot `--import`. The pictures are in `art_assets/new-animals` on Joey's Mac.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import clean_pixel_animals as cleaner
import make_pixel_bear as bear

SIDES = {
    "dog": ("ChatGPT Image Dec 8, 2026 at 12_30_08 PM-10.png", 5.95),
    "dog_angry": ("ChatGPT Image Dec 8, 2026 at 12_35_06 PM-4.png", 6.9),
}
BACKS = {
    "dog_back": ("Chibi Rottweiler Back View Sprite-9.png", 9.05),
    "dog_angry_back": ("Menacing Pixel Rottweiler from Behind-4.png", 12.8),
}


def main() -> None:
    source = Path(sys.argv[1])
    out = Path("art/animals/pixel")
    for name, (file, size) in SIDES.items():
        rgb, alpha, _grid = cleaner.clean(str(source / file), size, holes=900)
        rgb, alpha = bear.no_shadow(rgb, alpha)
        rgb, alpha = cleaner.halve(rgb, alpha, (0, 0))
        Image.fromarray(np.dstack([rgb, alpha]), "RGBA").save(out / (name + ".png"))
        print(name, (rgb.shape[1], rgb.shape[0]), _grid)
    for name, (file, size) in BACKS.items():
        rgb, alpha, _grid = cleaner.clean(str(source / file), size)
        Image.fromarray(np.dstack([rgb, alpha]), "RGBA").save(out / (name + ".png"))
        print(name, (rgb.shape[1], rgb.shape[0]), _grid)


if __name__ == "__main__":
    main()
