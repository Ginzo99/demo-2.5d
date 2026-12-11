"""Texturas pixel art de la estructura de la calle de casa (32 px/m, triplanar en mundo):
asfalto con árido y grietas, acera de panot de pastillas, bordillo de granito, ladrillo,
estuco neutro (se tiñe por casa en el material), sillería del zócalo, molduras, teja árabe y
madera de carpintería. Con relieve (_n.png) y el acabado de build_relief_maps.
Uso: python tools/build_street_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/street/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    rgba[..., 3] = 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def noise_fill(w: int, h: int, base: str, amp: float, rng: random.Random) -> np.ndarray:
    img = np.zeros((h, w, 4), np.float32)
    img[:] = hexc(base)
    for y in range(h):
        for x in range(w):
            img[y, x, :3] *= 1.0 + rng.uniform(-amp, amp)
    return img


def asphalt() -> np.ndarray:
    """64 px = 2 m. Asfalto azul pizarra con árido claro, parche de reparación y grieta."""
    rng = random.Random(21)
    img = noise_fill(64, 64, "3b3d4a", 0.05, rng)
    for _ in range(170):
        x, y = rng.randrange(64), rng.randrange(64)
        img[y, x, :3] *= rng.choice((1.25, 1.35, 0.8))
    for y in range(40, 54):                      # parche más oscuro
        for x in range(6, 26):
            if (x - 16) ** 2 / 110 + (y - 47) ** 2 / 50 < 1:
                img[y, x, :3] *= 0.86
    x, y = 40, 4                                 # grieta
    for _ in range(26):
        img[y % 64, x % 64, :3] = hexc("24252e")[:3]
        y += 1
        x += rng.choice((-1, 0, 0, 1))
    return img


def paving() -> np.ndarray:
    """64 px = 2 m. Panot de pastillas: losas de 40 cm (12 px + junta) con 3x3 pastillas."""
    rng = random.Random(22)
    w = h = 65
    img = np.zeros((h, w, 4), np.float32)
    grout = hexc("6d6a6f")
    tones = ["a8a3a0", "a29d9b", "ada8a3", "9d9895"]
    for ty in range(5):
        for tx in range(5):
            tone = hexc(rng.choice(tones))
            for y in range(12):
                for x in range(12):
                    c = tone.copy()
                    c[:3] *= 1.0 + rng.uniform(-0.03, 0.03)
                    if x % 4 in (1, 2) and y % 4 in (1, 2):
                        c[:3] *= 1.12 if (x % 4 == 1 and y % 4 == 1) else 1.04
                    elif x % 4 == 3 or y % 4 == 3:
                        c[:3] *= 0.92
                    img[ty * 13 + y, tx * 13 + x] = c
            img[ty * 13 + 12, tx * 13:tx * 13 + 13] = grout
            img[ty * 13:ty * 13 + 13, tx * 13 + 12] = grout
    for _ in range(40):
        x, y = rng.randrange(w), rng.randrange(h)
        img[y, x, :3] *= 0.85
    return np.ascontiguousarray(img[:64, :64])


def curb() -> np.ndarray:
    """32 px = 1 m. Granito gris claro moteado, piezas de 1 m."""
    rng = random.Random(23)
    img = noise_fill(32, 32, "c4c1bb", 0.04, rng)
    for _ in range(90):
        x, y = rng.randrange(32), rng.randrange(32)
        img[y, x, :3] *= rng.choice((0.7, 0.8, 1.12))
    img[:, 31] = hexc("7d7a78")
    return img


def brick() -> np.ndarray:
    """64 px = 2 m. Ladrillo a soga (7x2 px + llaga) en rojos cocidos variados."""
    rng = random.Random(24)
    img = np.zeros((64, 64, 4), np.float32)
    mortar = hexc("b5a892")
    tones = ["9c4632", "a44c36", "8f3f2d", "ab5439", "96432f", "b0583c"]
    for row in range(64 // 3 + 1):
        off = 4 if row % 2 else 0
        for bx in range(-1, 64 // 8 + 1):
            tone = hexc(rng.choice(tones))
            for y in range(row * 3, min(row * 3 + 2, 64)):
                for x in range(bx * 8 + off, bx * 8 + off + 7):
                    if 0 <= x < 64:
                        c = tone.copy()
                        c[:3] *= 1.0 + rng.uniform(-0.04, 0.04) + (0.05 if y == row * 3 else 0.0)
                        img[y, x] = c
            for y in range(row * 3, min(row * 3 + 3, 64)):
                x = bx * 8 + off + 7
                if 0 <= x < 64:
                    img[y, x] = mortar
        if row * 3 + 2 < 64:
            img[row * 3 + 2, :] = mortar
    return img


def plaster() -> np.ndarray:
    """64 px = 2 m. Estuco neutro (blanco cálido) con grano, manchas de humedad y desconchón."""
    rng = random.Random(25)
    img = noise_fill(64, 64, "e9e4da", 0.025, rng)
    for _ in range(14):
        cx, cy, r = rng.randrange(64), rng.randrange(64), rng.uniform(2.5, 6)
        for y in range(64):
            for x in range(64):
                dx = min(abs(x - cx), 64 - abs(x - cx))
                dy = min(abs(y - cy), 64 - abs(y - cy))
                if dx * dx + dy * dy < r * r:
                    img[y, x, :3] *= 0.975
    for x in range(64):                          # chorretones verticales suaves
        if rng.random() < 0.12:
            y0 = rng.randrange(64)
            for y in range(y0, y0 + rng.randrange(6, 18)):
                img[y % 64, x, :3] *= 0.96
    for y, x in ((40, 20), (40, 21), (41, 20), (41, 21), (41, 22), (42, 21)):
        img[y, x, :3] = hexc("b9ab98")[:3]
    return img


def stone() -> np.ndarray:
    """64 px = 2 m. Sillería del zócalo: bloques de 50x25 cm (15x7 px) en piedra beige grisácea."""
    rng = random.Random(26)
    img = np.zeros((64, 64, 4), np.float32)
    joint = hexc("6f6a64")
    tones = ["a39d92", "9b958a", "aaa498", "948e84"]
    for row in range(8):
        off = 8 if row % 2 else 0
        for bx in range(-1, 5):
            tone = hexc(rng.choice(tones))
            for y in range(row * 8, row * 8 + 7):
                for x in range(bx * 16 + off, bx * 16 + off + 15):
                    if 0 <= x < 64:
                        c = tone.copy()
                        c[:3] *= 1.0 + rng.uniform(-0.05, 0.05)
                        img[y, x] = c
            for y in range(row * 8, row * 8 + 8):
                x = bx * 16 + off + 15
                if 0 <= x < 64:
                    img[y, x] = joint
        img[row * 8 + 7, :] = joint
    return img


def trim() -> np.ndarray:
    """32 px = 1 m. Moldura de mortero liso crema con grano fino."""
    rng = random.Random(27)
    img = noise_fill(32, 32, "ece4d2", 0.02, rng)
    for x in range(32):
        img[0, x, :3] *= 1.05
        img[31, x, :3] *= 0.94
    return img


def roof() -> np.ndarray:
    """64 px = 2 m. Teja árabe: canales de 5 px con lomo claro y solape cada 12 px."""
    rng = random.Random(28)
    img = np.zeros((64, 64, 4), np.float32)
    tones = ["a5503a", "9a4a36", "b05a40", "8f4332"]
    for row in range(64 // 12 + 1):
        off = 2 if row % 2 else 0
        for col in range(13):
            tone = hexc(rng.choice(tones))
            for y in range(row * 12, min(row * 12 + 12, 64)):
                for k in range(5):
                    x = (col * 5 + k + off) % 64
                    c = tone.copy()
                    c[:3] *= (0.78, 0.95, 1.12, 1.02, 0.86)[k] * (1.0 + rng.uniform(-0.03, 0.03))
                    if y == row * 12:
                        c[:3] *= 0.7
                    img[y, x] = c
    return img


def wood() -> np.ndarray:
    """32 px = 1 m. Madera de carpintería neutra (se tiñe en el material): veta vertical."""
    rng = random.Random(29)
    img = np.zeros((32, 32, 4), np.float32)
    base = hexc("d8c6ac")
    for x in range(32):
        k = 1.0 + 0.06 * np.sin(x * 1.3) + rng.uniform(-0.03, 0.03)
        for y in range(32):
            c = base.copy()
            c[:3] *= k * (1.0 + 0.03 * np.sin(y * 0.4 + x))
            img[y, x] = c
    for x in (7, 15, 23, 31):
        img[:, x, :3] *= 0.82
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(asphalt(), "street_asphalt", 0.0, 4, 1.4, 1)
    save(paving(), "street_paving", 0.12, 4, 2.4, 2)
    save(curb(), "street_curb", 0.0, 3, 1.2, 3)
    save(brick(), "street_brick", 0.12, 5, 2.6, 4)
    save(plaster(), "street_plaster", 0.0, 4, 1.0, 5)
    save(stone(), "street_stone", 0.12, 5, 2.4, 6)
    save(trim(), "street_trim", 0.0, 2, 0.8, 7)
    save(roof(), "street_roof", 0.1, 4, 2.4, 8)
    save(wood(), "street_wood", 0.0, 3, 1.4, 9)
    print("ok")


if __name__ == "__main__":
    main()
