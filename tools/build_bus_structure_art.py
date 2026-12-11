"""Texturas pixel art de la estructura del autobús urbano (32 px/m, triplanar en el objeto salvo
los rótulos, que van por UV): suelo de vinilo antideslizante, panel interior de plástico, techo
perforado, pintura de carrocería (neutra, se tiñe en el material), letrero LED de destino y rótulo
lateral. Con relieve (_n.png) y el acabado de build_relief_maps.
Uso: python tools/build_bus_structure_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/bus/"

FONT = {  # 5x7
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "P": ["11110", "10001", "10001", "10001", "11110", "10000", "10000"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    " ": ["00000"] * 7,
}


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int, keep_alpha: bool = False) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    rgba[..., 3] = (img[..., 3] > 0) * 255 if keep_alpha else 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def save_flat(img: np.ndarray, name: str) -> None:
    Image.fromarray(img.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")


def text(img: np.ndarray, s: str, x: int, y: int, col: np.ndarray, scale: int = 1) -> None:
    for ch in s:
        g = FONT[ch]
        for gy, row in enumerate(g):
            for gx, bit in enumerate(row):
                if bit == "1":
                    img[y + gy * scale:y + (gy + 1) * scale, x + gx * scale:x + (gx + 1) * scale] = col
        x += 6 * scale


def floor() -> np.ndarray:
    """64 px = 2 m. Vinilo gris azulado con virutas de color y botones antideslizantes."""
    rng = random.Random(31)
    img = np.zeros((64, 64, 4), np.float32)
    img[:] = hexc("5d6474")
    for y in range(64):
        for x in range(64):
            img[y, x, :3] *= 1.0 + rng.uniform(-0.035, 0.035)
    for _ in range(160):
        x, y = rng.randrange(64), rng.randrange(64)
        img[y, x] = hexc(rng.choice(("7c8494", "4b5160", "8a7f6a", "6f7a8c")))
    for y in range(2, 64, 4):
        for x in range((y // 4) % 2 * 2, 64, 4):
            img[y, x, :3] *= 1.18
            img[(y + 1) % 64, x, :3] *= 0.85
    return img


def panel() -> np.ndarray:
    """32 px = 1 m. Plástico interior gris cálido con punteado fino."""
    rng = random.Random(32)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("c9c6c0")
    for y in range(32):
        for x in range(32):
            img[y, x, :3] *= 1.0 + rng.uniform(-0.03, 0.03) + (0.02 if (x + y) % 3 == 0 else 0)
    return img


def ceiling() -> np.ndarray:
    """32 px = 1 m. Panel de techo crema con perforaciones en rejilla."""
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("e6e2d8")
    for y in range(1, 32, 3):
        for x in range(1, 32, 3):
            img[y, x, :3] *= 0.8
    img[:, 0, :3] *= 0.88
    return img


def paint() -> np.ndarray:
    """32 px = 1 m. Pintura de carrocería neutra con grano muy suave y una junta de panel."""
    rng = random.Random(33)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("eeeeee")
    for y in range(32):
        for x in range(32):
            img[y, x, :3] *= 1.0 + rng.uniform(-0.02, 0.02)
    img[:, 31, :3] *= 0.82
    return img


SMALL = {  # 3x5 (M 5x5, N 4x5): legible a 32 px/m tras el pixelado global
    "A": ["010", "101", "111", "101", "101"],
    "C": ["111", "100", "100", "100", "111"],
    "E": ["111", "100", "110", "100", "111"],
    "G": ["111", "100", "101", "101", "111"],
    "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"],
    "L": ["100", "100", "100", "100", "111"],
    "M": ["10001", "11011", "10101", "10001", "10001"],
    "N": ["1001", "1101", "1011", "1001", "1001"],
    "O": ["111", "101", "101", "101", "111"],
    "P": ["110", "101", "110", "100", "100"],
    "R": ["110", "101", "110", "101", "101"],
    "S": ["111", "100", "111", "001", "111"],
    "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"],
    "X": ["101", "101", "010", "101", "101"],
    "Y": ["101", "101", "010", "010", "010"],
    "7": ["111", "001", "010", "010", "010"],
    ":": ["0", "1", "0", "1", "0"],
    " ": ["00", "00", "00", "00", "00"],
}
AMBER_LED, DIV_LED, BG_LED = "ffb238", "5a3a14", "141216"


def small_width(s: str) -> int:
    return sum(len(SMALL[ch][0]) + 1 for ch in s) - 1


def small_text(img: np.ndarray, s: str, x: int, y: int, col: np.ndarray) -> int:
    for ch in s:
        g = SMALL[ch]
        for gy, row in enumerate(g):
            for gx, bit in enumerate(row):
                if bit == "1" and 0 <= x + gx < img.shape[1]:
                    img[y + gy, x + gx] = col
        x += len(g[0]) + 1
    return x


def destination() -> np.ndarray:
    """Letrero LED de destino (UV), 56x14: dos fotogramas de 56x7 (1.76x0.22 m a 32 px/m) que el
    shader led_sign alterna: «7 | HARMONY» y «7 | HIGH SCHOOL»."""
    img = np.zeros((14, 56, 4), np.float32)
    img[:] = hexc(BG_LED)
    for f, word in enumerate(("HARMONY", "HIGH SCHOOL")):
        y = 1 + 7 * f
        small_text(img, "7", 2, y, hexc(AMBER_LED))
        img[y:y + 5, 6] = hexc(DIV_LED)
        x0 = 8 + (56 - 8 - small_width(word)) // 2
        small_text(img, word, x0, y, hexc(AMBER_LED))
    return img


def livery() -> np.ndarray:
    """Rótulo lateral (UV, con alfa): «SUPER BUS» blanco con sombra amarilla, 128x20."""
    img = np.zeros((20, 128, 4), np.float32)
    text(img, "SUPER BUS", 13, 4, hexc("e8c23a"), 2)
    text(img, "SUPER BUS", 11, 2, hexc("f7f5ee"), 2)
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(floor(), "bus_floor", 0.0, 3, 1.8, 1)
    save(panel(), "bus_panel", 0.0, 2, 0.8, 2)
    save(ceiling(), "bus_ceiling", 0.0, 1, 1.2, 3)
    save(paint(), "bus_paint", 0.0, 2, 0.8, 4)
    save_flat(destination(), "bus_destination")
    save_flat(livery(), "bus_livery")
    print("ok")


if __name__ == "__main__":
    main()
