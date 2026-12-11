"""Texturas pixel art de la estructura del baño (32 px/m, triplanar en mundo): azulejo menta
vidriado, pintura crema de la parte alta y suelo de baldosa octogonal con taquito azul.
Con relieve (_n.png) y el acabado de build_relief_maps.
Uso: python tools/build_bathroom_room_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/bathroom/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def wall_tiles() -> np.ndarray:
    """48 px = 1.5 m. Azulejo cuadrado de 18,75 cm (5 px + 1 px de junta) menta vidriado."""
    w = h = 48
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(3)
    tones = ["9fcbbb", "a7d1c1", "96c3b3", "a3cebe", "9ac8b6"]
    grout = hexc("d9d6cc")
    for ty in range(8):
        for tx in range(8):
            tone = hexc(rng.choice(tones))
            for y in range(5):
                for x in range(5):
                    c = tone.copy()
                    if x == 0 or y == 0:
                        c[:3] *= 1.07          # canto con brillo del vidriado
                    if x == 4 or y == 4:
                        c[:3] *= 0.93
                    if (x, y) == (1, 1):
                        c[:3] = np.minimum(c[:3] * 1.12, 255)  # reflejo
                    img[ty * 6 + y, tx * 6 + x] = c
            img[ty * 6 + 5, tx * 6:tx * 6 + 6] = grout
            img[ty * 6:ty * 6 + 6, tx * 6 + 5] = grout
    return img


def paint() -> np.ndarray:
    """32 px = 1 m. Pintura plástica crema con un leve rastro de rodillo."""
    w = h = 32
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(5)
    base = hexc("e6dcc4")
    for y in range(h):
        for x in range(w):
            c = base.copy()
            c[:3] *= 1.0 + 0.018 * np.sin(x * 0.55 + y * 0.05) + rng.uniform(-0.012, 0.012)
            img[y, x] = c
    return img


def floor_tiles() -> np.ndarray:
    """32 px = 1 m. Baldosa octogonal crema (8 px) con taquito azul en las esquinas."""
    w = h = 32
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(8)
    cream = ["ece4d2", "e6ddc9", "efe8d8", "e2d8c2"]
    blue, blue_d, grout = hexc("5f7fae"), hexc("4f6c98"), hexc("bdb5a5")
    for ty in range(4):
        for tx in range(4):
            tone = hexc(rng.choice(cream))
            for y in range(8):
                for x in range(8):
                    gx, gy = tx * 8 + x, ty * 8 + y
                    # junta en x/y = 0; octógono de 7 px con las esquinas cortadas; taquito en el cruce
                    corner = x in (1, 7) and y in (1, 7)
                    if (x == 0 and y == 0) or corner:
                        img[gy, gx] = blue if not corner else blue_d
                    elif x == 0 or y == 0:
                        img[gy, gx] = grout
                    else:
                        c = tone.copy()
                        if x == 2 or y == 2:
                            c[:3] *= 1.05
                        if x == 7 or y == 7:
                            c[:3] *= 0.95
                        img[gy, gx] = c
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(wall_tiles(), "bathroom_wall_tiles", 0.1, 3, 2.2, 1)
    save(paint(), "bathroom_paint", 0.0, 3, 0.6, 2)
    save(floor_tiles(), "bathroom_floor_tiles", 0.1, 4, 2.2, 3)
    print("ok")


if __name__ == "__main__":
    main()
