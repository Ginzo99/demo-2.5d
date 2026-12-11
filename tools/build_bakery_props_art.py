"""Texturas pixel art del mobiliario de la panadería (paso B), triplanares en mundo y neutras o en su
color: mimbre trenzado (64 px/m), mármol de encimera, arpillera de sacos y felpudo, y pino claro
encalado de baldas y expositores. Con relieve (_n.png).
Uso: python tools/build_bakery_props_art.py"""
import os
import random
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from build_bakery_room_art import hexc, save  # noqa: E402


def wicker() -> np.ndarray:
    """32 px (a 64 px/m): trenzado de mimbre en cestería de 4 px, mechas alternas claras y oscuras."""
    rng = random.Random(111)
    img = np.zeros((32, 32, 4), np.float32)
    light, dark, gap = hexc("d6a466"), hexc("b07c44"), hexc("6e4624")
    for y in range(32):
        for x in range(32):
            cell = ((x // 4) + (y // 4)) % 2
            u, v = x % 4, y % 4
            base = light if cell == 0 else dark
            if (cell == 0 and v == 3) or (cell == 1 and u == 3):
                base = gap
            elif (cell == 0 and v == 0) or (cell == 1 and u == 0):
                base = base * 1.08
            img[y, x] = base * (1.0 + rng.uniform(-0.04, 0.04))
    return img


def marble() -> np.ndarray:
    """64 px = 2 m: mármol blanco con vetas grises suaves."""
    rng = random.Random(112)
    img = np.zeros((64, 64, 4), np.float32)
    img[:] = hexc("f6f2ec")
    for y in range(64):
        for x in range(64):
            img[y, x, :3] *= 1.0 + rng.uniform(-0.012, 0.012)
    for _ in range(4):
        x, y = rng.randrange(64), rng.randrange(64)
        for _ in range(40):
            img[y % 64, x % 64, :3] *= 0.9
            x += 1
            y += rng.choice((-1, 0, 0, 1))
    return img


def burlap() -> np.ndarray:
    """32 px = 1 m: arpillera / coco de trama abierta (neutra clara, se tiñe)."""
    rng = random.Random(113)
    img = np.zeros((32, 32, 4), np.float32)
    for y in range(32):
        for x in range(32):
            k = 1.0 if (x % 2 == 0) != (y % 2 == 0) else 0.88
            img[y, x] = hexc("eee6d6") * (k + rng.uniform(-0.04, 0.04))
    return img


def wood() -> np.ndarray:
    """32 px = 1 m: pino claro encalado, veta horizontal y algún nudo."""
    rng = random.Random(114)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("ecd7b6")
    for y in range(32):
        img[y, :, :3] *= 1.0 + 0.05 * np.sin(y * 1.2) + rng.uniform(-0.03, 0.03)
    for _ in range(2):
        x, y = rng.randrange(30), rng.randrange(30)
        img[y:y + 2, x:x + 2, :3] *= 0.78
    for _ in range(10):
        x, y = rng.randrange(27), rng.randrange(32)
        img[y, x:x + rng.randint(3, 5), :3] *= 0.9
    return img


def main() -> None:
    save(wicker(), "bakery_wicker", 0.0, 2, 1.5, 111)
    save(marble(), "bakery_marble", 0.0, 2, 0.5, 112)
    save(burlap(), "bakery_burlap", 0.0, 2, 1.4, 113)
    save(wood(), "bakery_wood", 0.0, 3, 1.1, 114)
    print("ok")


if __name__ == "__main__":
    main()
