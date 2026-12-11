"""Texturas pixel art de la estructura del pasillo del instituto (paso A), a 32 px/m, triplanares en
mundo y neutras o casi (se tiñen en el material): terrazo en losas de 50 cm, azulejo vidriado del
zócalo en hiladas a soga, enlucido pintado con roces, placas de techo acústico con perfilería,
madera barnizada de marcos y metal pintado. Con relieve (_n.png) y el acabado de build_relief_maps.
Uso: python tools/build_school_hall_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/school/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    rgba[..., 3] = 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def terrazzo() -> np.ndarray:
    """64 px = 2 m: losas de terrazo de 50 cm (16 px) con árido de colores y tono alterno."""
    rng = random.Random(71)
    img = np.zeros((64, 64, 4), np.float32)
    chips = ("b4aea2", "c9c2b4", "a7aeb2", "d4bfa2", "bcc6c8", "f2eee4")
    for ty in range(4):
        for tx in range(4):
            base = hexc("e2ddd2") * (1.0 + rng.uniform(-0.035, 0.035))
            if (tx + ty) % 2:
                base = base * 0.955
            for y in range(ty * 16, ty * 16 + 16):
                for x in range(tx * 16, tx * 16 + 16):
                    img[y, x] = base * (1.0 + rng.uniform(-0.025, 0.025))
                    if rng.random() < 0.09:
                        img[y, x] = hexc(rng.choice(chips)) * (1.0 + rng.uniform(-0.05, 0.05))
            img[ty * 16, tx * 16:tx * 16 + 16] = hexc("9c968c")
            img[ty * 16:ty * 16 + 16, tx * 16] = hexc("9c968c")
    for _ in range(10):  # marcas de goma de zapato
        x, y = rng.randrange(62), rng.randrange(63)
        img[y, x:x + rng.randint(2, 3), :3] *= 0.78
    return img


def wall_tiles() -> np.ndarray:
    """32 px = 1 m: azulejo vidriado de 25x12.5 cm (8x4 px) a soga, claro para teñir, con brillo
    en la arista superior de cada pieza."""
    rng = random.Random(72)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("8f9a96")
    for row in range(8):
        off = 4 if row % 2 else 0
        for col in range(-1, 5):
            x0 = col * 8 + off
            k = 1.0 + rng.uniform(-0.06, 0.06)
            for y in range(row * 4 + 1, row * 4 + 4):
                for x in range(x0 + 1, x0 + 8):
                    if 0 <= x < 32:
                        img[y, x] = hexc("eef2ee") * k
            for x in range(x0 + 2, x0 + 6):
                if 0 <= x < 32:
                    img[row * 4 + 1, x] = hexc("ffffff")
    return img


def plaster() -> np.ndarray:
    """64 px = 2 m: enlucido pintado (blanco roto), con manchas suaves, grietas finas y roces."""
    rng = random.Random(73)
    img = np.zeros((64, 64, 4), np.float32)
    img[:] = hexc("efe8da")
    blot = np.zeros((64, 64), np.float32)
    for _ in range(26):
        cx, cy, r = rng.randrange(64), rng.randrange(64), rng.randint(3, 9)
        a = rng.uniform(-0.035, 0.035)
        for y in range(64):
            for x in range(64):
                dx, dy = min(abs(x - cx), 64 - abs(x - cx)), min(abs(y - cy), 64 - abs(y - cy))
                if dx * dx + dy * dy < r * r:
                    blot[y, x] += a
    for y in range(64):
        for x in range(64):
            img[y, x, :3] *= 1.0 + blot[y, x] + rng.uniform(-0.018, 0.018)
    for _ in range(3):
        x, y = rng.randrange(64), rng.randrange(64)
        for _ in range(rng.randint(4, 8)):
            img[y % 64, x % 64, :3] *= 0.86
            x += rng.choice((-1, 0, 1))
            y += 1
    for _ in range(8):
        x, y = rng.randrange(60), rng.randrange(64)
        img[y, x:x + rng.randint(2, 4), :3] *= 0.92
    return img


def ceiling() -> np.ndarray:
    """32 px = 1 m: placas acústicas de 50 cm con perfil en T y punteado de fisuras."""
    rng = random.Random(74)
    img = np.zeros((32, 32, 4), np.float32)
    for ty in range(2):
        for tx in range(2):
            k = 1.0 + rng.uniform(-0.03, 0.03)
            for y in range(ty * 16, ty * 16 + 16):
                for x in range(tx * 16, tx * 16 + 16):
                    img[y, x] = hexc("ece9e0") * k * (1.0 + rng.uniform(-0.02, 0.02))
                    if rng.random() < 0.12:
                        img[y, x, :3] *= 0.9
    img[0::16, :] = hexc("c9c6bd")
    img[:, 0::16] = hexc("c9c6bd")
    img[1::16, :, :3] *= 0.93
    return img


def wood() -> np.ndarray:
    """32 px = 1 m: madera barnizada de veta vertical, clara para teñir."""
    rng = random.Random(75)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("e8d2b0")
    for x in range(32):
        k = 1.0 + 0.06 * np.sin(x * 1.3) + rng.uniform(-0.04, 0.04)
        img[:, x, :3] *= k
    for _ in range(18):
        x, y = rng.randrange(32), rng.randrange(28)
        img[y:y + rng.randint(2, 5), x, :3] *= 0.84
    return img


def metal() -> np.ndarray:
    """32 px = 1 m: chapa pintada al horno, neutra, con vetas y roces."""
    rng = random.Random(76)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("eceae4")
    for x in range(32):
        img[:, x, :3] *= 1.0 + rng.uniform(-0.03, 0.03)
    for _ in range(12):
        x, y = rng.randrange(32), rng.randrange(29)
        img[y:y + 3, x, :3] *= rng.choice((0.88, 1.06))
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(terrazzo(), "hall_terrazzo", 0.1, 4, 1.4, 71)
    save(wall_tiles(), "hall_tiles", 0.08, 2, 1.2, 72)
    save(plaster(), "hall_plaster", 0.0, 3, 0.9, 73)
    save(ceiling(), "hall_ceiling", 0.06, 1, 0.9, 74)
    save(wood(), "hall_wood", 0.0, 3, 1.2, 75)
    save(metal(), "hall_metal", 0.0, 2, 0.8, 76)
    print("ok")


if __name__ == "__main__":
    main()
