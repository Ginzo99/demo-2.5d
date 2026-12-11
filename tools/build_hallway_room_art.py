"""Texturas pixel art de la estructura del pasillo de casa (32 px/m, triplanar en mundo salvo la
alfombra, que va por UV): papel pintado, friso de madera pintada, parquet en cesta, madera de las
puertas y alfombra de pasillo con flecos. Con relieve (_n.png) y el acabado de build_relief_maps.
Uso: python tools/build_hallway_room_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/hallway/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    if img.shape[2] == 4:
        rgba[..., 3] = (img[..., 3] > 0) * 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def wallpaper() -> np.ndarray:
    """64 px = 2 m. Crema cálido con celosía de rombos finos y una florecilla rosa en cada rombo."""
    w = h = 64
    img = np.zeros((h, w, 4), np.float32)
    base, base2, line = hexc("e8d3ad"), hexc("e3cca4"), hexc("d4b88e")
    rose, rose_d, leaf, dot = hexc("c27a66"), hexc("9e5a4a"), hexc("8f9a6a"), hexc("dcc29a")
    rng = random.Random(7)
    for y in range(h):
        for x in range(w):
            c = base if ((x // 4) + (y // 4)) % 2 else base2
            img[y, x] = c
            # celosía: diagonales cada 16 px
            if (x + y) % 16 == 0 or (x - y) % 16 == 0:
                img[y, x] = line if (x + y) % 2 == 0 else dot
    for cy in range(8, 64, 16):
        for cx in range(0, 64, 16):
            for (fx, fy, col) in ((0, -1, rose), (-1, 0, rose), (1, 0, rose), (0, 1, rose_d), (0, 0, dot)):
                img[(cy + fy) % h, (cx + fx) % w] = col
            img[(cy + 2) % h, (cx - 1) % w] = leaf
            img[(cy + 2) % h, (cx + 1) % w] = leaf
    for _ in range(120):
        x, y = rng.randrange(w), rng.randrange(h)
        img[y, x, :3] *= rng.uniform(0.94, 1.04)
    return img


def wainscot() -> np.ndarray:
    """32 px = 1 m. Friso de lamas verticales (12,5 cm) pintado verde salvia, con ranura y canto."""
    w = h = 32
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(9)
    base, groove, edge = hexc("7f9474"), hexc("4f5f48"), hexc("97ab89")
    for x in range(w):
        k = x % 4
        col = groove if k == 0 else (edge if k == 1 else base)
        for y in range(h):
            c = col.copy()
            if k > 1:
                c[:3] *= 1.0 + 0.025 * np.sin(y * 0.7 + x * 2.1) + rng.uniform(-0.015, 0.015)
            img[y, x] = c
    return img


def floor() -> np.ndarray:
    """64 px = 2 m. Parquet en cesta: celdas de 8 px con 4 lamas de 2 px, alternando dirección."""
    w = h = 64
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(13)
    tones = ["b98450", "a9743f", "c18d58", "a06d3b", "b27b46", "9c6838"]
    joint = hexc("74482a")
    for cy in range(8):
        for cx in range(8):
            horiz = (cx + cy) % 2 == 0
            for s in range(4):
                tone = hexc(rng.choice(tones))
                for a in range(8):
                    for b in range(2):
                        x = cx * 8 + (a if horiz else s * 2 + b)
                        y = cy * 8 + (s * 2 + b if horiz else a)
                        c = tone.copy()
                        c[:3] *= 1.0 + 0.05 * np.sin(a * 0.9 + s * 2.0) + rng.uniform(-0.02, 0.02)
                        if b == 1:
                            c[:3] *= 0.86  # junta entre lamas
                        img[y, x] = c
            img[cy * 8 + 7, cx * 8:cx * 8 + 8] = joint
            img[cy * 8:cy * 8 + 8, cx * 8 + 7] = joint
    return img


def door_wood() -> np.ndarray:
    """32 px = 1 m. Nogal oscuro de veta vertical para las puertas."""
    w = h = 32
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(17)
    base = hexc("6e4128")
    for x in range(w):
        shade = 1.0 + 0.07 * np.sin(x * 0.8) + rng.uniform(-0.03, 0.03)
        for y in range(h):
            c = base.copy()
            c[:3] *= shade + 0.04 * np.sin(y * 0.35 + x * 1.1)
            img[y, x] = c
    for _ in range(7):
        x, y0 = rng.randrange(w), rng.randrange(h)
        for k in range(rng.randrange(6, 16)):
            img[(y0 + k) % h, x, :3] *= 0.82
    return img


RUN_BODY, RUN_H, RUN_FRINGE = 304, 32, 8   # 9.6 m x 1.0 m (≈ 32 px/m) + flecos de 0.25 m


def runner() -> np.ndarray:
    """Alfombra de pasillo (UV): campo verde botella con medallones, cenefa granate y flecos."""
    img = np.zeros((RUN_H, RUN_BODY + RUN_FRINGE * 2, 4), np.float32)
    pal = {"edge": "2b1d1a", "red": "8e3a32", "red_l": "b2554a", "ochre": "d6a14a", "cream": "eadcbc",
           "green": "2f6b57", "green_d": "24543f", "green_l": "4a8a70", "navy": "2c3f63"}
    c = {k: hexc(v) for k, v in pal.items()}
    cy = (RUN_H - 1) / 2.0
    for y in range(RUN_H):
        for x in range(RUN_BODY):
            d = min(x, y, RUN_BODY - 1 - x, RUN_H - 1 - y)
            if d == 0:
                k = "edge"
            elif d <= 4:
                # cenefa granate con dientes de sierra ocre
                k = "ochre" if (d == 2 and (x + y) % 4 < 2) else ("red" if d != 4 else "red_l")
            elif d == 5:
                k = "cream"
            else:
                # medallones romboidales cada 38 px y crucecitas en el campo
                mx = x % 38 - 19
                m = abs(mx) / 1.4 + abs(y - cy)
                if m < 2:
                    k = "ochre"
                elif m < 4:
                    k = "red"
                elif m < 6:
                    k = "cream" if (x + y) % 2 else "ochre"
                elif m < 7:
                    k = "navy"
                elif (x % 6 == 0 and y % 6 == 3) or (y % 6 == 3 and x % 6 in (1, 5) and False):
                    k = "green_l"
                else:
                    k = "green" if (x * 5 + y * 11) % 17 else "green_d"
            img[y, RUN_FRINGE + x] = c[k]
    rng = random.Random(23)
    for x in range(RUN_FRINGE, RUN_FRINGE + RUN_BODY, 12):
        img[:, x:x + 12, :3] *= rng.uniform(0.95, 1.04)
    for y in range(1, RUN_H - 1, 2):
        for side in (0, 1):
            n = rng.choice((6, 7, 7, 8))
            for i in range(n):
                x = RUN_FRINGE - 1 - i if side == 0 else RUN_FRINGE + RUN_BODY + i
                img[y, x] = c["cream"] * (0.85 if i >= n - 1 else 1.0)
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(wallpaper(), "hallway_wallpaper", 0.0, 5, 0.9, 1)
    save(wainscot(), "hallway_wainscot", 0.12, 4, 2.0, 2)
    save(floor(), "hallway_floor", 0.12, 6, 2.4, 3)
    save(door_wood(), "hallway_door_wood", 0.0, 4, 1.6, 4)
    save(runner(), "hallway_runner", 0.0, 5, 2.0, 5)
    print("ok")


if __name__ == "__main__":
    main()
