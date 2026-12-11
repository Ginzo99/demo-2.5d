"""Texturas pixel art del mobiliario de la calle del instituto (paso B), a 32 px/m:
metal pintado neutro (se tiñe en el material: bancos, marquesina, bolardos, aparcabicis),
cartel retroiluminado de la marquesina («OPEN DAY - HARMONY HIGH») y la señal de paso escolar
(triángulo con los niños + placa «SCHOOL»). Los textos van en inglés.
Uso: python tools/build_school_street_props_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_school_street_art import OUT, hexc, save  # noqa: E402

FONT3 = {  # 3x5 (M 5x5, N 4x5)
    "A": ["010", "101", "111", "101", "101"],
    "C": ["111", "100", "100", "100", "111"],
    "D": ["110", "101", "101", "101", "110"],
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
    "Y": ["101", "101", "010", "010", "010"],
    " ": ["00", "00", "00", "00", "00"],
}


def width3(s: str) -> int:
    return sum(len(FONT3[c][0]) + 1 for c in s) - 1


def text3(img: np.ndarray, s: str, y: int, col: np.ndarray, x: int = -1) -> None:
    if x < 0:
        x = (img.shape[1] - width3(s)) // 2
    for c in s:
        for gy, row in enumerate(FONT3[c]):
            for gx, bit in enumerate(row):
                if bit == "1":
                    img[y + gy, x + gx] = col
        x += len(FONT3[c][0]) + 1


def save_flat(img: np.ndarray, name: str) -> None:
    Image.fromarray(img.clip(0, 255).astype(np.uint8), "RGBA").save(OUT + name + ".png")


def metal() -> np.ndarray:
    """32 px = 1 m. Acero pintado al horno, claro y neutro, con vetas verticales y algún roce."""
    rng = random.Random(61)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("eceae4")
    for x in range(32):
        img[:, x, :3] *= 1.0 + rng.uniform(-0.035, 0.035)
    for _ in range(16):
        x, y = rng.randrange(32), rng.randrange(29)
        img[y:y + 3, x, :3] *= rng.choice((0.86, 1.07))
    return img


def poster() -> np.ndarray:
    """Cartel de la marquesina (UV), 32x48 = 0.96x1.44 m: jornada de puertas abiertas del instituto."""
    img = np.zeros((48, 32, 4), np.float32)
    img[:] = hexc("f3ead2")
    img[0:9] = hexc("2f5d9e")
    text3(img, "OPEN DAY", 2, hexc("fbf6e8"))
    # cielo de atardecer y sol
    for y in range(9, 30):
        k = (y - 9) / 21
        img[y] = hexc("f2b36b") * (1 - k) + hexc("f6dca8") * k
    for y in range(12, 19):
        for x in range(21, 28):
            if (x - 24) ** 2 + (y - 15) ** 2 <= 9:
                img[y, x] = hexc("fff1c4")
    # edificio de ladrillo con frontón y puerta
    img[19:31, 5:27] = hexc("a8503a")
    for x in range(5, 27):
        top = 19 - max(0, 5 - abs(x - 16) // 2)
        img[top:19, x] = hexc("a8503a")
    img[14:16, 15:18] = hexc("e8dcc2")
    for wx in (7, 11, 20, 24):
        img[21:24, wx:wx + 2] = hexc("ffd98a")
        img[26:29, wx:wx + 2] = hexc("ffd98a")
    img[25:31, 15:18] = hexc("6e2a22")
    img[31:33, 3:29] = hexc("8a8a86")
    text3(img, "HARMONY", 35, hexc("a8343a"))
    text3(img, "HIGH", 41, hexc("2f5d9e"))
    img[47] = hexc("2f5d9e")
    return img


def sign_school() -> np.ndarray:
    """Señal de paso escolar (UV, alfa), 30x32 = 0.94x1.0 m: triángulo rojo con dos niños y,
    debajo, placa blanca «SCHOOL»."""
    img = np.zeros((32, 30, 4), np.float32)
    red, white, ink = hexc("c8312c"), hexc("f4f1ea"), hexc("1d1c22")
    for y in range(21):
        half = y * 13 // 20 + 1
        img[y, 15 - half:15 + half] = red
        if 4 <= y <= 18:
            hi = max(0, half - 3)
            img[y, 15 - hi:15 + hi] = white
    big = ["0110", "0110", "0000", "1110", "1111", "1110", "0110", "0101", "1001", "1001"]
    small = ["010", "000", "111", "111", "010", "101", "101"]
    for gy, row in enumerate(big):
        for gx, bit in enumerate(row):
            if bit == "1":
                img[8 + gy, 10 + gx] = ink
    for gy, row in enumerate(small):
        for gx, bit in enumerate(row):
            if bit == "1":
                img[11 + gy, 16 + gx] = ink
    img[12, 14:16] = ink
    img[21:31, 1:29] = ink
    img[22:30, 2:28] = white
    text3(img, "SCHOOL", 24, ink)
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(metal(), "school_street_metal", 0.0, 2, 0.8, 61)
    save_flat(poster(), "school_street_poster")
    save_flat(sign_school(), "school_street_sign")
    print("ok")


if __name__ == "__main__":
    main()
