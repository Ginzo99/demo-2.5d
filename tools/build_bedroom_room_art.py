"""Texturas pixel art (32 px/m, triplanar en mundo) de la estructura del dormitorio de Evan:
papel pintado cálido, tablas del suelo y madera de la puerta, con relieve (_n.png) y acabado
del pasillo del instituto (finish de build_relief_maps).
Uso: python tools/build_bedroom_room_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/bedroom/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def wallpaper() -> np.ndarray:
    """64 px = 2 m. Rayas anchas crema/miel y una ramita con flor terracota entre rayas."""
    w = h = 64
    img = np.zeros((h, w, 4), np.float32)
    base, stripe, line = hexc("e2c595"), hexc("d4b07c"), hexc("c49a66")
    for x in range(w):
        col = stripe if (x % 16) < 6 else base
        img[:, x] = col
        if x % 16 in (6, 15):
            img[:, x] = line
    rng = random.Random(4)
    flower, flower_d, leaf, leaf_d, heart = hexc("c7674a"), hexc("a2503a"), hexc("8a9a64"), hexc("6e7d4d"), hexc("f0d27a")
    for cy, cx in ((8, 11), (40, 11), (24, 27), (56, 27), (8, 43), (40, 43), (24, 59), (56, 59)):
        # tallo y dos hojas
        for dy in range(0, 6):
            img[(cy + dy) % h, cx % w] = leaf_d
        for (lx, ly) in ((-1, 3), (-2, 3), (1, 4), (2, 4)):
            img[(cy + ly) % h, (cx + lx) % w] = leaf
        # flor: cruz de 4 pétalos + centro
        for (fx, fy) in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            img[(cy + fy - 1) % h, (cx + fx) % w] = flower
        img[(cy - 1 - 2) % h, cx % w] = flower_d
        img[(cy - 1) % h, cx % w] = heart
    # motas suaves de envejecimiento
    for _ in range(90):
        x, y = rng.randrange(w), rng.randrange(h)
        img[y, x, :3] *= rng.uniform(0.94, 1.04)
    return img


def floor() -> np.ndarray:
    """64 px = 2 m. Tablas de 8 px (0.25 m) a lo largo de X, juntas escalonadas, veta y nudos."""
    w = h = 64
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(11)
    tones = ["a86a3c", "9a5f34", "b07444", "94582f", "a3673a", "8e552e", "ab6e40", "9d6236"]
    joint = hexc("4a2a16")
    for row in range(8):
        y0 = row * 8
        cut = (row * 27 + 9) % 56 + 4  # una testa por tabla y fila: tablas de 2 m escalonadas
        cuts = [0, cut, 64]
        for a, b in zip(cuts, cuts[1:]):
            tone = hexc(rng.choice(tones))
            for y in range(y0, y0 + 8):
                for x in range(a, b):
                    c = tone.copy()
                    grain = np.sin((x * 0.35 + rng.random() * 0.4) + (y - y0) * 1.7) * 6
                    c[:3] += grain
                    img[y, x] = c
            # veta larga
            gy = y0 + rng.randrange(2, 7)
            for x in range(a, b):
                if rng.random() < 0.75:
                    img[gy, x, :3] *= 0.88
            # nudo
            if b - a > 14 and rng.random() < 0.6:
                kx, ky = rng.randrange(a + 3, b - 3), y0 + rng.randrange(2, 6)
                img[ky, kx, :3] *= 0.7
                img[ky, kx - 1, :3] *= 0.85
                img[ky, kx + 1, :3] *= 0.85
            # junta vertical (testa)
            if a > 0:
                img[y0:y0 + 8, a] = joint
        img[y0 + 7, :] = joint
        img[y0, :, :3] *= 1.08  # canto iluminado
    return img


def door_wood() -> np.ndarray:
    """32 px = 1 m. Madera de puerta: veta vertical cálida."""
    w = h = 32
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(21)
    base = hexc("8c5632")
    for x in range(w):
        shade = 1.0 + 0.06 * np.sin(x * 0.9) + rng.uniform(-0.03, 0.03)
        for y in range(h):
            c = base.copy()
            c[:3] *= shade + 0.04 * np.sin(y * 0.4 + x * 1.3)
            img[y, x] = c
    for _ in range(6):
        x = rng.randrange(w)
        y0 = rng.randrange(h)
        for k in range(rng.randrange(6, 14)):
            img[(y0 + k) % h, x, :3] *= 0.85
    return img


def duvet() -> np.ndarray:
    """64 px = 2 m (UV de la manta: u a lo largo, v a lo ancho). Punto azul con franjas mostaza."""
    w = h = 64
    img = np.zeros((h, w, 4), np.float32)
    base, dark, light = hexc("3f5f9e"), hexc("324d85"), hexc("5274b4")
    stripe, stripe_d = hexc("e0b24a"), hexc("b98a2e")
    for y in range(h):
        for x in range(w):
            c = base.copy()
            if (x + (y // 2)) % 4 == 0:
                c = dark.copy()
            elif (x * 3 + y) % 7 == 0:
                c = light.copy()
            band = y % 32
            if band in (10, 11):
                c = stripe.copy()
            elif band in (9, 12):
                c = stripe_d.copy()
            elif band == 22:
                c = light.copy()
            img[y, x] = c
    return img


def cuff() -> np.ndarray:
    """32 px = 1 m. Embozo de la sábana: crema con un ribete azul."""
    w = h = 32
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(31)
    for y in range(h):
        for x in range(w):
            c = hexc("eee8da")
            c[:3] *= rng.uniform(0.97, 1.02)
            if y % 16 in (3,):
                c = hexc("7f98c6")
            img[y, x] = c
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(wallpaper(), "bedroom_wallpaper", 0.0, 5, 0.9, 1)
    save(floor(), "bedroom_floor", 0.14, 6, 2.4, 2)
    save(door_wood(), "bedroom_door_wood", 0.0, 4, 1.6, 3)
    save(duvet(), "bedroom_duvet", 0.0, 3, 1.6, 4)
    save(cuff(), "bedroom_sheet_cuff", 0.0, 2, 1.0, 5)
    print("ok")


if __name__ == "__main__":
    main()
