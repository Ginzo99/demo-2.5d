"""Texturas pixel art de los muebles del dormitorio (32 px/m, con relieve _n.png).
Las neutras (fabric, canvas, plastic, metal, shade) se tiñen con albedo_color en cada material;
la de las cortinas va por UV y ya trae su color.
Uso: python tools/build_bedroom_props_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/bedroom/"


def grey(v: float) -> np.ndarray:
    return np.array([v, v, v, 255.0], dtype=np.float32)


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), 0.0, wear, random.Random(seed))
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def fabric() -> np.ndarray:
    """Tejido de sarga claro (cojines, ropa)."""
    img = np.zeros((32, 32, 4), np.float32)
    for y in range(32):
        for x in range(32):
            v = 228 if (x + y) % 4 < 2 else 206
            if (x - y) % 8 == 0:
                v -= 14
            img[y, x] = grey(v)
    return img


def canvas() -> np.ndarray:
    """Lona de mochila: trama cruzada marcada."""
    img = np.zeros((32, 32, 4), np.float32)
    rng = random.Random(3)
    for y in range(32):
        for x in range(32):
            v = 232 if (x % 2 == 0) ^ (y % 2 == 0) else 204
            v += rng.uniform(-6, 6)
            img[y, x] = grey(v)
    return img


def plastic() -> np.ndarray:
    """Plástico mate: grano muy suave."""
    img = np.zeros((32, 32, 4), np.float32)
    rng = random.Random(5)
    for y in range(32):
        for x in range(32):
            img[y, x] = grey(236 + rng.uniform(-7, 7))
    return img


def metal() -> np.ndarray:
    """Metal cepillado: vetas horizontales."""
    img = np.zeros((32, 32, 4), np.float32)
    rng = random.Random(7)
    rows = [rng.uniform(-14, 14) for _ in range(32)]
    for y in range(32):
        for x in range(32):
            img[y, x] = grey(214 + rows[y] + rng.uniform(-4, 4))
    return img


def shade() -> np.ndarray:
    """Lino de pantalla de lámpara: fibras verticales."""
    img = np.zeros((32, 32, 4), np.float32)
    rng = random.Random(9)
    cols = [rng.uniform(-10, 10) for _ in range(32)]
    for y in range(32):
        for x in range(32):
            img[y, x] = grey(232 + cols[x] + (6 if y % 5 == 0 else 0))
    return img


def curtain() -> np.ndarray:
    """64 px = 2 m por UV (u a lo ancho de la tela, v a lo alto). Mostaza con listas finas."""
    img = np.zeros((64, 64, 4), np.float32)
    rng = random.Random(11)
    base, dark, light, line = hexc("d99a3c"), hexc("c4842e"), hexc("e8b257"), hexc("a86a26")
    for y in range(64):
        for x in range(64):
            c = base.copy() if (x + y) % 3 else dark.copy()
            if x % 16 in (7, 8):
                c = light.copy()
            if x % 16 == 0:
                c = line.copy()
            c[:3] *= rng.uniform(0.97, 1.03)
            img[y, x] = c
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(fabric(), "props_fabric", 3, 1.4, 1)
    save(canvas(), "props_canvas", 4, 1.6, 2)
    save(plastic(), "props_plastic", 2, 0.6, 3)
    save(metal(), "props_metal", 2, 0.8, 4)
    save(shade(), "props_shade", 2, 0.9, 5)
    save(curtain(), "props_curtain", 3, 1.2, 6)
    print("ok")


if __name__ == "__main__":
    main()
