"""Sprites y texturas del interior del autobús a partir de tools/art_src/n_bus_*.jpg.

Uso: python -I tools/build_bus_art.py  (después: godot --headless --path . --import)
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_user_art as u  # noqa: E402

BUS = os.path.join("assets", "sprites", "bus")


def main() -> None:
    st = u.native("n_bus_stickers.jpg", holes=False)
    parts = u.pieces(st) if hasattr(u, "pieces") else [st]
    print("stickers:", [p.size for p in parts])
    u.save(u.defringe(parts[0], 1, 250), BUS, "sticker_smile.png")
    u.save(u.defringe(parts[1], 1, 250), BUS, "sticker_heart.png")
    u.save(u.defringe(u.native("n_bus_bottle.jpg", holes=True), 2, 200), BUS, "bottle.png")
    u.save(u.defringe(u.native("n_bus_puddle.jpg", holes=True), 2, 200), BUS, "puddle.png")
    u.save(u.defringe(u.native("n_bus_badger.jpg", holes=True), 1, 230), BUS, "graffiti_badger.png")
    kids = os.path.join("assets", "sprites", "kids")
    for src, out in (("glasses", "bus_sit_glasses"), ("brown", "bus_sit_brown"), ("redhead", "bus_stand_redhead"), ("purple", "bus_sit_purple")):
        im = u.defringe(u.native(f"n_bus_{src}.jpg", holes=True), 2, 225)
        print(out, im.size)
        u.save(im, kids, f"{out}.png")
    # Suciedad: manchas sobre fondo transparente (el blanco se quita celda a celda).
    dirt = u.native("n_bus_dirt.jpg", holes=True)
    a = np.asarray(dirt).copy()
    print("dirt:", dirt.size)
    u.save(Image.fromarray(a), BUS, "floor_dirt.png")


if __name__ == "__main__":
    main()
