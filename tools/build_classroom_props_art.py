"""Texturas pixel art del mobiliario del aula (paso B), a 32 px/m, neutras para teñir en el material
y proyectadas en triplanar local (siguen a la pieza si se mueve: sillas, papelera):
tablero laminado de haya, plástico granulado de sillas, lona de mochila y acero pintado.
Con relieve (_n.png) y el acabado de build_relief_maps.
Uso: python tools/build_classroom_props_art.py"""
import os
import random
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from build_classroom_room_art import hexc, save  # noqa: E402

OUT = "assets/textures/classroom/"


def laminate() -> np.ndarray:
    """32 px = 1 m: laminado de haya clara con veta larga y algún rayajo."""
    rng = random.Random(91)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("ead2ae")
    for y in range(32):
        k = 1.0 + 0.045 * np.sin(y * 0.8 + 0.4 * np.sin(y * 0.3)) + rng.uniform(-0.02, 0.02)
        img[y, :, :3] *= k
    for _ in range(10):
        x, y = rng.randrange(28), rng.randrange(32)
        img[y, x:x + rng.randint(3, 6), :3] *= 0.9
    for _ in range(3):
        x, y = rng.randrange(32), rng.randrange(32)
        for _ in range(rng.randint(3, 5)):
            img[y % 32, x % 32, :3] *= 0.8
            x += 1
            y += rng.choice((-1, 0, 0, 1))
    return img


def plastic() -> np.ndarray:
    """32 px = 1 m: plástico inyectado con granulado fino y marcas de uso."""
    rng = random.Random(92)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("eeeeee")
    for y in range(32):
        for x in range(32):
            img[y, x, :3] *= 1.0 + rng.uniform(-0.035, 0.035)
    for _ in range(5):
        x, y = rng.randrange(32), rng.randrange(32)
        img[y, x, :3] *= 0.84
        img[y, (x + 1) % 32, :3] *= 0.9
    return img


def fabric() -> np.ndarray:
    """32 px = 1 m: lona de poliéster con trama en damero y costuras cada 16 px."""
    rng = random.Random(93)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("e8e8e8")
    for y in range(32):
        for x in range(32):
            img[y, x, :3] *= (1.04 if (x + y) % 2 == 0 else 0.95) + rng.uniform(-0.02, 0.02)
    for y in (0, 16):
        img[y, ::2, :3] *= 0.85
    return img


def metal() -> np.ndarray:
    """32 px = 1 m: acero pintado al horno con pequeños desconchones."""
    rng = random.Random(94)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("e4e4e4")
    for y in range(32):
        img[y, :, :3] *= 1.0 + 0.02 * np.sin(y * 1.7) + rng.uniform(-0.012, 0.012)
    for _ in range(6):
        x, y = rng.randrange(31), rng.randrange(32)
        img[y, x:x + rng.randint(1, 2), :3] = hexc("8c8c8c")[:3]
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(laminate(), "classroom_laminate", 0.0, 3, 1.0, 91)
    save(plastic(), "classroom_plastic", 0.0, 2, 0.7, 92)
    save(fabric(), "classroom_fabric", 0.0, 2, 1.3, 93)
    save(metal(), "classroom_metal", 0.0, 3, 0.8, 94)
    print("ok")


if __name__ == "__main__":
    main()
