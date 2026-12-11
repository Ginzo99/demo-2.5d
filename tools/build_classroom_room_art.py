"""Texturas pixel art de la estructura del aula (paso A), a 32 px/m, triplanares en mundo:
parqué de roble en tablillas a la inglesa, enlucido cálido con roces, friso de madera machihembrada
en vertical y madera de marcos (neutra, se tiñe en el material). Con relieve (_n.png) y el acabado
de build_relief_maps.
Uso: python tools/build_classroom_room_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/classroom/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    rgba[..., 3] = 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def parquet() -> np.ndarray:
    """64 px = 2 m: tablas de roble de 12-15 cm (4-5 px) x 1 m a la inglesa, tono alterno y veta."""
    rng = random.Random(81)
    img = np.zeros((64, 64, 4), np.float32)
    tones = ("b5824f", "a8774a", "c08d58", "9c6c40", "b27c4a")
    x = 0
    while x < 64:
        w = 5 if (x // 4) % 2 else 4
        off = rng.randrange(32)
        for seg in range(-1, 3):
            y0 = seg * 32 + off
            base = hexc(rng.choice(tones))
            for y in range(y0, y0 + 32):
                for dx in range(w):
                    if 0 <= y < 64 and x + dx < 64:
                        k = 1.0 + 0.05 * np.sin(y * 0.9 + dx + seg) + rng.uniform(-0.03, 0.03)
                        img[y, x + dx] = base * k
            if 0 <= y0 < 64:
                img[y0, x:x + w] = hexc("5a3a22")
        if x + w < 64:
            img[:, x + w - 1, :3] *= 0.82
        x += w
    for _ in range(14):
        xx, yy = rng.randrange(63), rng.randrange(64)
        img[yy, xx:xx + 2, :3] *= 0.8
    return img


def plaster() -> np.ndarray:
    """64 px = 2 m: enlucido pintado crema con manchas suaves y alguna grieta fina."""
    rng = random.Random(82)
    img = np.zeros((64, 64, 4), np.float32)
    img[:] = hexc("f1e7d2")
    blot = np.zeros((64, 64), np.float32)
    for _ in range(22):
        cx, cy, r = rng.randrange(64), rng.randrange(64), rng.randint(3, 9)
        a = rng.uniform(-0.035, 0.03)
        for y in range(64):
            for x in range(64):
                dx, dy = min(abs(x - cx), 64 - abs(x - cx)), min(abs(y - cy), 64 - abs(y - cy))
                if dx * dx + dy * dy < r * r:
                    blot[y, x] += a
    for y in range(64):
        for x in range(64):
            img[y, x, :3] *= 1.0 + blot[y, x] + rng.uniform(-0.016, 0.016)
    for _ in range(3):
        x, y = rng.randrange(64), rng.randrange(64)
        for _ in range(rng.randint(4, 7)):
            img[y % 64, x % 64, :3] *= 0.87
            x += rng.choice((-1, 0, 1))
            y += 1
    return img


def panel() -> np.ndarray:
    """32 px = 1 m: friso machihembrado de tablas verticales de 12.5 cm (4 px) con junta en V."""
    rng = random.Random(83)
    img = np.zeros((32, 32, 4), np.float32)
    for b in range(8):
        x0 = b * 4
        base = hexc("d9b48a") * (1.0 + rng.uniform(-0.06, 0.06))
        for y in range(32):
            for dx in range(4):
                if x0 + dx < 32:
                    img[y, x0 + dx] = base * (1.0 + 0.05 * np.sin(y * 0.7 + b * 2) + rng.uniform(-0.03, 0.03))
        if x0 < 32:
            img[:, x0] = hexc("8a6240")
    return img


def wood() -> np.ndarray:
    """32 px = 1 m: madera de marco, clara y neutra para teñir, veta vertical."""
    rng = random.Random(84)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("e6cfac")
    for x in range(32):
        img[:, x, :3] *= 1.0 + 0.06 * np.sin(x * 1.1) + rng.uniform(-0.04, 0.04)
    for _ in range(16):
        x, y = rng.randrange(32), rng.randrange(28)
        img[y:y + rng.randint(2, 5), x, :3] *= 0.85
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(parquet(), "classroom_floor", 0.06, 5, 1.6, 81)
    save(plaster(), "classroom_plaster", 0.0, 3, 0.9, 82)
    save(panel(), "classroom_panel", 0.0, 4, 1.4, 83)
    save(wood(), "classroom_wood", 0.0, 3, 1.2, 84)
    print("ok")


if __name__ == "__main__":
    main()
