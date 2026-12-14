"""The attack test's pictures (13 Dec 2026).

    python3 tools/make_pixel_attack.py [art_assets]

Reads from art_assets (on Joey's Mac, not in git) and writes:

  art/player/pixel/girl_shoot.png   the girl with her bow arm out, facing right: Joey's
                                    action pose (actio-avatars, 07_54_05 PM-2), cut from its
                                    paper and its drawn shadow, on the girl's own pixel grid,
                                    then brought to the size of her standing picture's head
  art/combat/pixel/bow.png          the blue and gold bow with its string drawn, turned to
                                    shoot to the right, two source pixels to one
  art/combat/pixel/dummy.png        the Village pack's training dummy being hit: seven
                                    frames in a row, each cut to the same box
  art/player/pixel/girl_cast.png    the girl casting, her fist thrown out, facing right:
                                    Joey's action pose (07_54_06 PM-3), made the same way
  art/combat/pixel/staff.png        the staff with the blue crystal, the third of the weapon
                                    trio, upright, two source pixels to one
  art/player/pixel/girl_lunge.png   the girl lunging, both hands thrust out, facing right: Joey's
                                    action pose (07_54_19 PM-1), made the same way and kept
                                    at the bow-arm picture's scale (the Warrior's Charge)
  art/player/pixel/girl_raise.png   the girl with both fists over her head (07_54_04 PM-1),
                                    the same way (the Warrior's Stomp)
  art/combat/pixel/sword.png        the sword, the first of the weapon trio, point up, two
                                    source pixels to one
  art/effects/pixel/arrow_flight.png, arrow_hit.png, hit_spark.png, wood_splinter.png,
  static_burst.png, electrified.png, and the Mage's: fireball.png, fireball_hit.png,
  ice_shard.png, freeze_encase.png, ice_shatter.png, frost_nova.png, tornado.png,
  blink_out.png, teleport_in.png, and the Warrior's: sword_slash.png, spin_slash.png,
  ground_slam.png, speed_lines.png
                                    the PVFX Foundry pack's hard-edged sheets, as they are

Run Godot with --import afterwards.
"""
import os, shutil, sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clean_pixel_animals as cleaner

GIRL_SIZE = 7.4        # source pixels to one picture pixel, as for her other pictures
SHOOT_HEIGHT = 80      # her head then matches the standing picture's (90 tall, upright)
POSE = "actio-avatars/ChatGPT Image Dec 11, 2026 at 07_54_05 PM-2.png"
BOW = "actio-avatars/Drawn Ornate Bow with Taut String.png"
CAST = "actio-avatars/ChatGPT Image Dec 11, 2026 at 07_54_06 PM-3.png"
# The staff is the right-hand third of the trio's picture.
TRIO = "actio-avatars/Fantasy JRPG Weapon Trio.png"
STAFF_BOX = (990, 90, 1330, 960)
# The Warrior: two more of Joey's poses, and the sword, the left-hand third of the trio.
LUNGE = "actio-avatars/ChatGPT Image Dec 11, 2026 at 07_54_19 PM-1.png"
RAISE = "actio-avatars/ChatGPT Image Dec 11, 2026 at 07_54_04 PM-1.png"
SWORD_BOX = (150, 150, 470, 900)
DUMMY = "new-assets/Epic RPG World - The Village V2.2/NPCs/blacksmith/trainning dummy-hit1-noflash.png"
DUMMY_FRAME = 128
FX = "pvfx-foundry-thirteen-spritesheets/effects/%s/strict/grid/sprite-sheet.png"
EFFECTS = {
    "arrow_flight": "projectiles/arrow-flight",
    "arrow_hit": "projectiles/arrow-impact",
    "hit_spark": "impacts/hit-spark",
    "wood_splinter": "impacts/wood-splinter",
    # The shock trap: lying armed and going off, and what it stuns.
    "static_burst": "lightning/static-burst",
    "electrified": "status/electrified",
    # The Mage: the staff's bolt, Ice, Wind and Blink.
    "fireball": "projectiles/fireball-flight",
    "fireball_hit": "projectiles/fireball-impact",
    "ice_shard": "projectiles/ice-shard-flight",
    "freeze_encase": "ice/freeze-encase",
    "ice_shatter": "ice/ice-shatter",
    "frost_nova": "ice/frost-nova",
    "tornado": "wind/tornado",
    "blink_out": "arcane/blink-out",
    "teleport_in": "arcane/teleport-in",
    # The Warrior: the slash, Sweep, Stomp and Charge.
    "sword_slash": "melee/sword-combo",
    "spin_slash": "melee/spin-slash",
    "ground_slam": "impacts/ground-slam",
    "speed_lines": "movement/speed-lines",
}


def keep(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    print(path, im.size)


def girl(root, pose=POSE, out="art/player/pixel/girl_shoot.png", like=0):
    """`like`: the bow-arm picture's height before it was sized (what this returns):
    the picture is then kept at that one's scale, not brought to its height."""
    cleaner.OUTLINE = 0.30
    rgb, al = cleaner.clean(os.path.join(root, pose), GIRL_SIZE)[:2]
    rgb = rgb.astype(int)
    al = al.copy()
    # The drawn shadow under her and the paper caught between her legs: pale and low.
    low = np.zeros(al.shape, bool)
    low[int(al.shape[0] * 0.6):] = True
    pale = (rgb.min(2) > 150) & (rgb.max(2) - rgb.min(2) < 45) & low & (al > 0)
    lab, count = ndimage.label(pale)
    for i in range(1, count + 1):
        rows = np.where(lab == i)[0]
        if (lab == i).sum() > 40 or (rows.min() >= al.shape[0] - 14 and (lab == i).sum() > 2):
            al[lab == i] = 0
    # What is left of the shadow hangs off her by a corner: keep the biggest piece.
    lab, count = ndimage.label(al > 0)
    al[lab != 1 + int(np.argmax(ndimage.sum(al > 0, lab, range(1, count + 1))))] = 0
    im = Image.fromarray(np.dstack([rgb, al]).astype(np.uint8), "RGBA")
    im = im.crop(im.getbbox())
    native = im.height
    tall = round(native * SHOOT_HEIGHT / like) if like else SHOOT_HEIGHT
    im = im.resize((round(im.width * tall / im.height), tall), Image.NEAREST)
    keep(im, out)
    return native


def bow(root):
    cleaner.OUTLINE = 0.30
    rgb, al = cleaner.clean(os.path.join(root, BOW), 8.0, holes=400)[:2]
    rgb, al = cleaner.halve(rgb, al, (0, 0))
    im = Image.fromarray(np.dstack([rgb, al]).astype(np.uint8), "RGBA")
    im = im.crop(im.getbbox()).transpose(Image.FLIP_LEFT_RIGHT)
    keep(im, "art/combat/pixel/bow.png")


def staff(root):
    cleaner.OUTLINE = 0.30
    cut = "/tmp/staff_cut.png"
    Image.open(os.path.join(root, TRIO)).convert("RGB").crop(STAFF_BOX).save(cut)
    rgb, al = cleaner.clean(cut, 8.0, holes=400)[:2]
    rgb, al = cleaner.halve(rgb, al, (0, 0))
    im = Image.fromarray(np.dstack([rgb, al]).astype(np.uint8), "RGBA")
    keep(im.crop(im.getbbox()), "art/combat/pixel/staff.png")


def sword(root):
    cleaner.OUTLINE = 0.30
    cut = "/tmp/sword_cut.png"
    Image.open(os.path.join(root, TRIO)).convert("RGB").crop(SWORD_BOX).save(cut)
    rgb, al = cleaner.clean(cut, 8.0, holes=400)[:2]
    rgb, al = cleaner.halve(rgb, al, (0, 0))
    im = Image.fromarray(np.dstack([rgb, al]).astype(np.uint8), "RGBA")
    keep(im.crop(im.getbbox()), "art/combat/pixel/sword.png")


def dummy(root):
    sheet = Image.open(os.path.join(root, DUMMY)).convert("RGBA")
    frames = [sheet.crop((x, 0, x + DUMMY_FRAME, DUMMY_FRAME)) for x in range(0, sheet.width, DUMMY_FRAME)]
    boxes = [f.getbbox() for f in frames]
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    # The feet are the same row in every frame: the box's bottom is the ground.
    w, h = box[2] - box[0], box[3] - box[1]
    out = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        out.paste(f.crop(box), (i * w, 0))
    keep(out, "art/combat/pixel/dummy.png")
    print("dummy: %d frames of %dx%d, feet of frame 0 at x %s" % (len(frames), w, h, frames[0].crop(box).crop((0, h - 2, w, h)).getbbox()))


def effects(root):
    os.makedirs("art/effects/pixel", exist_ok=True)
    for name, source in EFFECTS.items():
        shutil.copyfile(os.path.join(root, FX % source), "art/effects/pixel/%s.png" % name)
        print("art/effects/pixel/%s.png" % name, Image.open("art/effects/pixel/%s.png" % name).size)


if __name__ == "__main__":
    root = sys.argv[1] if len(sys.argv) > 1 else "art_assets"
    shoot = girl(root)
    girl(root, CAST, "art/player/pixel/girl_cast.png")
    girl(root, LUNGE, "art/player/pixel/girl_lunge.png", shoot)
    girl(root, RAISE, "art/player/pixel/girl_raise.png", shoot)
    bow(root)
    staff(root)
    sword(root)
    dummy(root)
    effects(root)
