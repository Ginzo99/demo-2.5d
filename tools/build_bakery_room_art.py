"""Texturas pixel art de la estructura de la panadería (paso A), a 32 px/m, triplanares en mundo:
baldosa hidráulica en damero crema/rosa, enlucido de cal menta, friso de lamas rosas con junta de
media caña y madera pintada para marcos (neutra, se tiñe en el material). Con relieve (_n.png).
Uso: python tools/build_bakery_room_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/bakery/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    rgba[..., 3] = 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def floor() -> np.ndarray:
    """64 px = 2 m: baldosas de 25 cm (8 px) en damero crema/rosa con llaga fina y algún desconchón."""
    rng = random.Random(101)
    img = np.zeros((64, 64, 4), np.float32)
    cream, rose, grout = hexc("f6ecdc"), hexc("e6bcc4"), hexc("c7a7a6")
    for ty in range(8):
        for tx in range(8):
            base = (cream if (tx + ty) % 2 == 0 else rose) * (1.0 + rng.uniform(-0.03, 0.03))
            for y in range(8):
                for x in range(8):
                    c = base * (1.0 + rng.uniform(-0.018, 0.018))
                    if x == 0 or y == 0:
                        c = grout
                    elif x == 1 or y == 1:
                        c = base * 1.04
                    elif x == 7 or y == 7:
                        c = base * 0.95
                    img[ty * 8 + y, tx * 8 + x] = c
            if rng.random() < 0.12:
                img[ty * 8 + rng.randint(2, 6), tx * 8 + rng.randint(2, 6), :3] *= 0.9
    return img


def plaster() -> np.ndarray:
    """64 px = 2 m: enlucido de cal menta con nubes suaves de tono y poros."""
    rng = random.Random(102)
    img = np.zeros((64, 64, 4), np.float32)
    img[:] = hexc("cfe9da")
    blot = np.zeros((64, 64), np.float32)
    for _ in range(26):
        cx, cy, r = rng.randrange(64), rng.randrange(64), rng.randint(3, 10)
        a = rng.uniform(-0.03, 0.03)
        for y in range(64):
            for x in range(64):
                dx, dy = min(abs(x - cx), 64 - abs(x - cx)), min(abs(y - cy), 64 - abs(y - cy))
                if dx * dx + dy * dy < r * r:
                    blot[y, x] += a
    for y in range(64):
        for x in range(64):
            img[y, x, :3] *= 1.0 + blot[y, x] + rng.uniform(-0.014, 0.014)
    for _ in range(30):
        img[rng.randrange(64), rng.randrange(64), :3] *= 0.93
    return img


def wainscot() -> np.ndarray:
    """32 px = 1 m: friso de lamas verticales de 12.5 cm (4 px) en rosa, con junta y bisel claro."""
    rng = random.Random(103)
    img = np.zeros((32, 32, 4), np.float32)
    for b in range(8):
        base = hexc("f0c3cb") * (1.0 + rng.uniform(-0.025, 0.025))
        for y in range(32):
            for dx in range(4):
                c = base * (1.0 + rng.uniform(-0.015, 0.015))
                if dx == 0:
                    c = hexc("c98f9c")
                elif dx == 1:
                    c = base * 1.05
                img[y, b * 4 + dx] = c
    return img


def trim() -> np.ndarray:
    """32 px = 1 m: madera pintada (neutra, para teñir) con veta apenas marcada bajo la pintura."""
    rng = random.Random(104)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("f4efe6")
    for x in range(32):
        img[:, x, :3] *= 1.0 + 0.025 * np.sin(x * 1.3) + rng.uniform(-0.015, 0.015)
    for _ in range(8):
        x, y = rng.randrange(32), rng.randrange(29)
        img[y:y + rng.randint(2, 4), x, :3] *= 0.93
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(floor(), "bakery_floor", 0.06, 4, 1.4, 101)
    save(plaster(), "bakery_plaster", 0.0, 3, 0.8, 102)
    save(wainscot(), "bakery_wainscot", 0.0, 3, 1.3, 103)
    save(trim(), "bakery_trim", 0.0, 2, 0.8, 104)
    print("ok")


if __name__ == "__main__":
    main()
