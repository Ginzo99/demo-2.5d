"""Texturas pixel art de la calle del instituto (32 px/m, triplanar en mundo salvo los rótulos):
ladrillo a la flamenca del instituto (sogas y tizones requemados), sillería labrada de pilastras y
portada, losas de hormigón de la acera escolar, asfalto más nuevo, bordillo de granito, pintura
vial gastada (se tiñe blanca o amarilla) y el rótulo «SLOW - SCHOOL» pintado en la calzada.
Con relieve (_n.png) y el acabado de build_relief_maps. Los textos van en inglés.
Uso: python tools/build_school_street_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/school_street/"


def hexc(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def save(img: np.ndarray, name: str, bevel: float, wear: int, strength: float, seed: int, keep_alpha: bool = False) -> None:
    rgba = finish(img.clip(0, 255).astype(np.uint8), bevel, wear, random.Random(seed))
    rgba[..., 3] = (img[..., 3] > 0) * 255 if keep_alpha else 255
    Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")
    normal_map(rgba, strength).save(OUT + name + "_n.png")


def noise_fill(w: int, h: int, base: str, amp: float, rng: random.Random) -> np.ndarray:
    img = np.zeros((h, w, 4), np.float32)
    img[:] = hexc(base)
    for y in range(h):
        for x in range(w):
            img[y, x, :3] *= 1.0 + rng.uniform(-amp, amp)
    return img


def brick() -> np.ndarray:
    """64 px = 2 m. Aparejo flamenco: soga (7 px) y tizón (3 px) alternos, tizones requemados."""
    rng = random.Random(51)
    img = np.zeros((64, 64, 4), np.float32)
    mortar = hexc("c2b49c")
    img[:] = mortar
    tones = ["8e3b2b", "98422f", "853628", "a04a33", "8a3d2e"]
    burnt = ["5e2a26", "6a2f29", "553029"]
    for row in range(22):
        y0 = row * 3
        x = -5 if row % 2 else 0
        k = 0
        while x < 64:
            w = 7 if k % 2 == 0 else 3
            tone = hexc(rng.choice(tones if w == 7 else burnt))
            for y in range(y0, min(y0 + 2, 64)):
                for xx in range(x, x + w):
                    if 0 <= xx < 64:
                        c = tone.copy()
                        c[:3] *= 1.0 + rng.uniform(-0.04, 0.04) + (0.06 if y == y0 else 0.0)
                        img[y, xx] = c
            x += w + 1
            k += 1
    return img


def ashlar() -> np.ndarray:
    """32 px = 1 m. Sillería labrada en hiladas de 8 px con sillares de 16 px y bujarda fina."""
    rng = random.Random(52)
    img = noise_fill(32, 32, "d8ccb6", 0.035, rng)
    joint = hexc("a89a84")
    for row in range(4):
        y0 = row * 8
        img[y0, :] = joint
        off = 8 if row % 2 else 0
        for x in range(off, 32 + off, 16):
            img[y0:y0 + 8, x % 32] = joint
        shade = 1.0 + rng.uniform(-0.05, 0.05)
        img[y0 + 1:y0 + 8, :, :3] *= shade
        img[y0 + 1, :, :3] *= 1.06
    for _ in range(40):
        x, y = rng.randrange(32), rng.randrange(32)
        img[y, x, :3] *= 0.9
    return img


def paving() -> np.ndarray:
    """64 px = 2 m. Losas de hormigón de 50 cm (16 px) con junta, alguna losa reparada y chicles."""
    rng = random.Random(53)
    img = noise_fill(64, 64, "b8b3aa", 0.04, rng)
    for sy in range(4):
        for sx in range(4):
            k = 1.0 + rng.uniform(-0.06, 0.06)
            img[sy * 16:(sy + 1) * 16, sx * 16:(sx + 1) * 16, :3] *= k
    img[:, ::16] = hexc("7f7a72")
    img[::16, :] = hexc("7f7a72")
    img[1::16, :, :3] *= 1.06
    for _ in range(18):
        x, y = rng.randrange(64), rng.randrange(64)
        img[y, x] = hexc(rng.choice(("8d8880", "6e6a64", "c9c4bb")))
    return img


def asphalt() -> np.ndarray:
    """64 px = 2 m. Asfalto oscuro reciente con árido claro y alguna junta sellada."""
    rng = random.Random(54)
    img = noise_fill(64, 64, "3b3e4c", 0.06, rng)
    for _ in range(260):
        x, y = rng.randrange(64), rng.randrange(64)
        img[y, x] = hexc(rng.choice(("565a6a", "4a4e5c", "6a6c76", "2f313c")))
    x = 40
    for y in range(64):
        x = (x + rng.choice((-1, 0, 0, 1))) % 64
        img[y, x] = hexc("23252e")
    return img


def curb() -> np.ndarray:
    """32 px = 1 m. Granito gris claro moteado con bisel superior más claro."""
    rng = random.Random(55)
    img = noise_fill(32, 32, "b9b8b4", 0.05, rng)
    for _ in range(90):
        x, y = rng.randrange(32), rng.randrange(32)
        img[y, x] = hexc(rng.choice(("8a8986", "d6d5d0", "6f6e6b")))
    img[:, 31, :3] *= 0.75
    return img


def paint() -> np.ndarray:
    """32 px = 1 m. Pintura vial neutra (se tiñe blanca o amarilla) desgastada por las ruedas."""
    rng = random.Random(56)
    img = noise_fill(32, 32, "f2f0ea", 0.04, rng)
    for _ in range(70):
        x, y = rng.randrange(32), rng.randrange(32)
        img[y, x, :3] *= rng.uniform(0.7, 0.85)
    return img


FONT = {  # 5x7
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
}


def road_text() -> np.ndarray:
    """Rótulo vial (UV, alfa), 80x64 (3.0x2.4 m): «SLOW» sobre «SCHOOL», alargados en profundidad
    para que se lean desde la cámara."""
    rng = random.Random(57)
    img = np.zeros((64, 80, 4), np.float32)
    col = hexc("f2f0ea")

    def word(s: str, y: int, sx: int, sy: int) -> None:
        w = len(s) * 6 * sx - sx
        x = (80 - w) // 2
        for ch in s:
            for gy, row in enumerate(FONT[ch]):
                for gx, bit in enumerate(row):
                    if bit == "1":
                        img[y + gy * sy:y + (gy + 1) * sy, x + gx * sx:x + (gx + 1) * sx] = col
            x += 6 * sx
    word("SLOW", 2, 2, 4)
    word("SCHOOL", 34, 2, 4)
    for _ in range(120):
        x, y = rng.randrange(80), rng.randrange(64)
        if img[y, x, 3] > 0:
            img[y, x, :3] *= rng.uniform(0.65, 0.85)
            if rng.random() < 0.25:
                img[y, x, 3] = 0
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(brick(), "school_street_brick", 0.0, 3, 1.6, 51)
    save(ashlar(), "school_street_ashlar", 0.0, 2, 1.2, 52)
    save(paving(), "school_street_paving", 0.0, 3, 1.4, 53)
    save(asphalt(), "school_street_asphalt", 0.0, 3, 1.2, 54)
    save(curb(), "school_street_curb", 0.0, 2, 1.0, 55)
    save(paint(), "school_street_paint", 0.0, 1, 0.5, 56)
    save(road_text(), "school_street_road_text", 0.0, 1, 0.5, 57, keep_alpha=True)
    print("ok")


if __name__ == "__main__":
    main()
