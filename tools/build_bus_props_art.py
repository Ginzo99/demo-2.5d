"""Texturas pixel art del mobiliario del autobús (paso B), a 32 px/m como el resto del bus:
tapicería de asiento (moqueta de autobús urbano), plástico neutro (se tiñe en el material), metal
pintado de barras y asideros, pantalla LED de «próxima parada» y pictogramas (extintor, asiento
reservado, prohibido fumar). Con relieve (_n.png) salvo los rótulos.
Uso: python tools/build_bus_props_art.py"""
import os
import random
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from build_bus_structure_art import BG_LED, AMBER_LED, OUT, hexc, save, save_flat, small_text, small_width  # noqa: E402


def moquette() -> np.ndarray:
    """32 px = 1 m. Moqueta azul marino con trazos de color en diagonal (la típica del bus urbano)."""
    rng = random.Random(41)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("2b3f86")
    for y in range(32):
        for x in range(32):
            img[y, x, :3] *= 1.0 + rng.uniform(-0.05, 0.05)
            if (x + 2 * y) % 8 == 0:
                img[y, x, :3] *= 0.82
    marks = ("e0b23c", "d0566a", "47a6c8", "e8e4da")
    for i in range(22):
        x, y = rng.randrange(32), rng.randrange(32)
        c = hexc(marks[i % len(marks)])
        img[y, x] = c
        img[y, (x + 1) % 32] = c
    return img


def plastic() -> np.ndarray:
    """32 px = 1 m. Plástico inyectado claro, neutro, con textura de piel de naranja."""
    rng = random.Random(42)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("e4e2dc")
    for y in range(32):
        for x in range(32):
            img[y, x, :3] *= 1.0 + rng.uniform(-0.035, 0.035) - (0.03 if (x * 7 + y * 3) % 5 == 0 else 0)
    return img


def metal() -> np.ndarray:
    """32 px = 1 m. Metal pintado al horno, neutro, con roces más claros en vertical."""
    rng = random.Random(43)
    img = np.zeros((32, 32, 4), np.float32)
    img[:] = hexc("ecebe6")
    for x in range(32):
        k = 1.0 + rng.uniform(-0.03, 0.03)
        img[:, x, :3] *= k
    for _ in range(14):
        x, y = rng.randrange(32), rng.randrange(30)
        img[y:y + 3, x, :3] *= 1.08
    return img


def stop_led() -> np.ndarray:
    """Pantalla interior (UV, 8 px de alto a 32 px/m): tira «NEXT STOP: HARMONY HIGH SCHOOL» en ámbar
    con un hueco del ancho de la ventana (46 px), para que el shader led_sign la haga desfilar."""
    msg = "NEXT STOP: HARMONY HIGH SCHOOL"
    w = small_width(msg) + 46
    img = np.zeros((8, w, 4), np.float32)
    img[:] = hexc(BG_LED)
    small_text(img, msg, 0, 1, hexc(AMBER_LED))
    img[7, :] = hexc("2a2418")
    return img


def signs() -> np.ndarray:
    """Atlas UV 24x8: extintor (rojo), asiento reservado (azul) y prohibido fumar, 8x8 cada uno."""
    img = np.zeros((8, 24, 4), np.float32)
    red, white, blue, black = hexc("c8322e"), hexc("f2efe6"), hexc("2f62b8"), hexc("1d1b1f")
    img[:, 0:8] = red
    ext = ["........", "..ww....", "..wwww..", "..ww..w.", "..ww..w.", "..ww....", "..ww....", "........"]
    blu = ["........", "...ww...", "...ww...", "..wwww..", "...ww...", "...wwww.", "..w..w..", "........"]
    smk = ["........", "..rrrr..", ".r....r.", ".r...rr.", ".r.r..r.", ".rr...r.", "..rrrr..", "........"]
    img[:, 8:16] = blue
    img[:, 16:24] = white
    for y in range(8):
        for x in range(8):
            if ext[y][x] == "w":
                img[y, x] = white
            if blu[y][x] == "w":
                img[y, 8 + x] = white
            if smk[y][x] == "r":
                img[y, 16 + x] = red
    img[4, 18:22] = black
    for i in range(4):
        img[2 + i, 21 - i] = red
    img[0, :] = img[0, :] * 0.85
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    save(moquette(), "bus_moquette", 0.0, 2, 1.4, 41)
    save(plastic(), "bus_plastic", 0.0, 2, 0.8, 42)
    save(metal(), "bus_metal", 0.0, 1, 0.6, 43)
    save_flat(stop_led(), "bus_stopled")
    save_flat(signs(), "bus_signs")
    print("ok")


if __name__ == "__main__":
    main()
