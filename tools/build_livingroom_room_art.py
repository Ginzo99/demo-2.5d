"""Texturas pixel art de la estructura del salón-cocina (32 px/m, triplanar en mundo salvo la
alfombra, que va por UV): papel pintado salvia con ramitas, tarima de roble en tablas largas,
baldosa de barro de la cocina, azulejo metro del frontal y alfombra kilim con flecos.
Con relieve (_n.png) y el acabado de build_relief_maps.
Uso: python tools/build_livingroom_room_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/livingroom/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    rgba[..., 3] = (img[..., 3] > 0) * 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def wallpaper() -> np.ndarray:
    """64 px = 2 m. Verde salvia suave con franjas crema y una ramita de tres hojas alterna."""
    w = h = 64
    img = np.zeros((h, w, 4), np.float32)
    base, base2, stripe, line = hexc("b9c2a2"), hexc("b3bc9b"), hexc("d6d2b4"), hexc("a3ad8a")
    leaf, leaf_d, berry = hexc("e8e2c6"), hexc("c9c7a6"), hexc("c47a5a")
    rng = random.Random(6)
    for x in range(w):
        k = x % 16
        col = stripe if k in (0, 1) else (line if k in (2, 15) else (base if (x // 2) % 2 else base2))
        img[:, x] = col
    for cy, cx in ((6, 8), (38, 8), (22, 24), (54, 24), (6, 40), (38, 40), (22, 56), (54, 56)):
        for dy in range(6):
            img[(cy + dy) % h, cx % w] = leaf_d
        for lx, ly in ((-1, 1), (-2, 2), (1, 2), (2, 3), (-1, 4), (1, 5)):
            img[(cy + ly) % h, (cx + lx) % w] = leaf
        img[(cy - 1) % h, cx % w] = berry
    for _ in range(120):
        x, y = rng.randrange(w), rng.randrange(h)
        img[y, x, :3] *= rng.uniform(0.95, 1.04)
    return img


def floor() -> np.ndarray:
    """64 px = 2 m. Tarima de roble: tablas de 6 px (19 cm) y 2 m de largo con testas escalonadas."""
    w = h = 64
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(12)
    tones = ["8a5530", "7f4d2b", "935c35", "784828", "8c5832", "83512d"]
    joint = hexc("3e2414")
    rows = [(y0, min(y0 + 6, h)) for y0 in range(0, h, 6)]
    rows[-1] = (rows[-1][0], h)
    for r, (y0, y1) in enumerate(rows):
        cut = (r * 23 + 11) % 52 + 6
        for a, b in ((0, cut), (cut, 64)):
            tone = hexc(rng.choice(tones))
            for y in range(y0, y1):
                for x in range(a, b):
                    c = tone.copy()
                    c[:3] *= 1.0 + 0.05 * np.sin(x * 0.28 + (y - y0) * 1.9 + r) + rng.uniform(-0.02, 0.02)
                    img[y, x] = c
            gy = y0 + rng.randrange(1, max(2, y1 - y0 - 1))
            for x in range(a, b):
                if rng.random() < 0.7:
                    img[gy % h, x, :3] *= 0.9
            if a > 0:
                img[y0:y1, a] = joint
        img[y1 - 1, :] = joint
        img[y0, :, :3] *= 1.07
    return img


def kitchen_tiles() -> np.ndarray:
    """32 px = 1 m. Baldosa de barro de 32 cm (10 px + 1 px de junta) con tonos cocidos."""
    w = h = 33
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(14)
    tones = ["b5573a", "a94f35", "bd6040", "a24a31", "b85c3d"]
    grout = hexc("d7c3a3")
    for ty in range(3):
        for tx in range(3):
            tone = hexc(rng.choice(tones))
            for y in range(10):
                for x in range(10):
                    c = tone.copy()
                    c[:3] *= 1.0 + rng.uniform(-0.04, 0.04)
                    if x == 0 or y == 0:
                        c[:3] *= 1.06
                    img[ty * 11 + y, tx * 11 + x] = c
            img[ty * 11 + 10, tx * 11:tx * 11 + 11] = grout
            img[ty * 11:ty * 11 + 11, tx * 11 + 10] = grout
    return img


def backsplash() -> np.ndarray:
    """32 px = 1 m. Azulejo metro blanco roto (5 x 2 px + junta) a matajunta."""
    w, h = 30, 32
    img = np.zeros((h, w, 4), np.float32)
    rng = random.Random(15)
    grout = hexc("b9b3a6")
    for row in range(h // 4):
        off = 3 if row % 2 else 0
        for x in range(w):
            for y in range(row * 4, row * 4 + 4):
                k = (x + off) % 6
                if y % 4 == 3 or k == 5:
                    img[y, x] = grout
                else:
                    c = hexc("efebe0")
                    c[:3] *= 1.05 if y % 4 == 0 else (0.97 if y % 4 == 2 else 1.0)
                    c[:3] *= 1.0 + rng.uniform(-0.015, 0.015)
                    img[y, x] = c
    return img


RUG_W, RUG_H, RUG_FRINGE = 122, 90, 5     # 3.8 m x 2.8 m (≈ 32 px/m) + flecos


def rug() -> np.ndarray:
    """Kilim: bandas transversales con zigzags y rombos escalonados, granate, mostaza y azul."""
    img = np.zeros((RUG_H, RUG_W + RUG_FRINGE * 2, 4), np.float32)
    c = {k: hexc(v) for k, v in {"edge": "3a1d1c", "red": "9a3b30", "red_d": "7a2c26", "mus": "d39b3e",
                                 "cream": "e9dcbd", "blue": "3f5b80", "blue_d": "2e4463", "terra": "c0663f"}.items()}
    for y in range(RUG_H):
        for x in range(RUG_W):
            d = min(x, y, RUG_W - 1 - x, RUG_H - 1 - y)
            if d == 0:
                k = "edge"
            elif d <= 3:
                k = "mus" if (x + y) % 6 < 3 and d == 2 else "red_d"
            else:
                # bandas a lo largo de x (la alfombra se ve de lado desde la cámara)
                band = (x - 4) % 38
                yc = abs(y - (RUG_H - 1) / 2.0)
                if band < 3:
                    k = "cream"
                elif band < 8:
                    k = "blue" if (y + band) % 4 < 2 else "blue_d"      # zigzag
                elif band < 10:
                    k = "mus"
                else:
                    m = abs(band - 23) + yc * 0.45
                    if m < 4:
                        k = "cream"
                    elif m < 7:
                        k = "terra"
                    elif m < 9:
                        k = "mus"
                    elif m < 11:
                        k = "blue_d"
                    else:
                        k = "red" if (x * 3 + y * 7) % 19 else "red_d"
            img[y, RUG_FRINGE + x] = c[k]
    rng = random.Random(25)
    for y in range(1, RUG_H - 1, 2):
        for side in (0, 1):
            n = rng.choice((4, 5, 5))
            for i in range(n):
                x = RUG_FRINGE - 1 - i if side == 0 else RUG_FRINGE + RUG_W + i
                img[y, x] = c["cream"] * (0.86 if i == n - 1 else 1.0)
    return img


def doily() -> np.ndarray:
    """Tapete de ganchillo ovalado de la abuela (UV, 28x42 px para 0.4x0.6 m): flor central,
    anillos calados, radios y borde festoneado. Los huecos van en alfa (alpha scissor)."""
    w, h = 28, 42
    img = np.zeros((h, w, 4), np.float32)
    cream, shade = hexc("f3ead6"), hexc("d8ccb2")
    for y in range(h):
        for x in range(w):
            u, v = (x + 0.5 - w / 2) / (w / 2), (y + 0.5 - h / 2) / (h / 2)
            r = np.hypot(u, v)
            a = np.arctan2(v, u)
            edge = 0.93 + 0.05 * np.cos(16 * a)
            if r > edge:
                continue
            spoke = abs(np.sin(8 * a)) < 0.28
            hole = (0.2 < r < 0.27 and abs(np.sin(6 * a)) > 0.5) or (0.36 < r < 0.5 and not spoke) \
                or (0.6 < r < 0.72 and abs(np.sin(12 * a)) > 0.45) or (0.8 < r < edge - 0.07 and abs(np.sin(16 * a)) > 0.6)
            if hole:
                continue
            c = shade if (r < 0.12 or 0.42 <= r < 0.47 or r > edge - 0.05) else cream
            img[y, x] = c
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(doily(), "livingroom_tapete", 0.0, 2, 1.6, 6)
    save(wallpaper(), "livingroom_wallpaper", 0.0, 5, 0.9, 1)
    save(floor(), "livingroom_floor", 0.12, 6, 2.4, 2)
    save(kitchen_tiles(), "livingroom_kitchen_tiles", 0.12, 4, 2.2, 3)
    save(backsplash(), "livingroom_backsplash", 0.1, 2, 2.0, 4)
    save(rug(), "livingroom_rug", 0.0, 5, 2.0, 5)
    print("ok")


if __name__ == "__main__":
    main()
