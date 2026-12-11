"""Alfombra del dormitorio: textura pixel art de la alfombra completa (no repetida), por UV.
Cenefa con motivo escalonado, medallón central, esquinas y flecos con transparencia (~49 px/m).
Uso: python tools/build_bedroom_rug_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

OUT = "assets/textures/bedroom/"
BODY_W, BODY_H = 128, 80   # 2.6 m x 1.6 m
FRINGE = 4                 # px de flecos a cada lado corto
W = BODY_W + FRINGE * 2

PAL = {
    "edge": "3a1f2a", "navy": "2c3f73", "navy_d": "1f2c52", "ochre": "d9a441", "ochre_d": "a8792c",
    "cream": "efe2c4", "red": "b5483c", "red_d": "8c3330", "red_l": "c9604a", "teal": "4f8a7a",
}


def col(name: str) -> np.ndarray:
    h = PAL[name]
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], dtype=np.float32)


def body() -> np.ndarray:
    img = np.zeros((BODY_H, BODY_W, 4), dtype=np.float32)
    cx, cy = (BODY_W - 1) / 2.0, (BODY_H - 1) / 2.0
    for y in range(BODY_H):
        for x in range(BODY_W):
            d = min(x, y, BODY_W - 1 - x, BODY_H - 1 - y)   # distancia al borde
            if d <= 1:
                c = "edge"
            elif d <= 3:
                c = "ochre" if (x + y) % 4 else "ochre_d"
            elif d <= 11:
                # Cenefa: rombos escalonados a lo largo del borde.
                horiz = y < 12 or y > BODY_H - 13
                vert = x < 12 or x > BODY_W - 13
                if horiz and vert:
                    # Esquina de la cenefa: rombo centrado en el cuadrado de la esquina.
                    qx = x if x < 12 else BODY_W - 1 - x
                    qy = y if y < 12 else BODY_H - 1 - y
                    k = abs(qx - 7.5) + abs(qy - 7.5)
                else:
                    along = (x - 2) if horiz else (y - 4)
                    k = abs((along % 12) - 6) + abs(d - 7.5) * 1.2
                if k < 2.5:
                    c = "red"
                elif k < 3.6:
                    c = "cream"
                elif k < 4.4:
                    c = "ochre"
                else:
                    c = "navy" if (x + y + d) % 7 else "navy_d"
            elif d <= 13:
                c = "ochre"
            elif d == 14:
                c = "edge"
            else:
                c = field(x, y, cx, cy)
            img[y, x] = col(c)
    return img


def field(x: int, y: int, cx: float, cy: float) -> str:
    # Medallón: rombo escalonado (distancia manhattan anisótropa) con capas concéntricas.
    m = abs(x - cx) / 1.6 + abs(y - cy)
    if m < 3:
        return "ochre"
    if m < 5:
        return "red_d"
    if m < 9:
        return "cream" if (int(x) + int(y)) % 2 else "ochre"
    if m < 11:
        return "navy"
    if m < 13:
        return "teal" if abs(x - cx) < 2 or abs(y - cy) < 1 else "red_l"
    if m < 14:
        return "cream"
    # Esquinas del campo: cuartos de rombo.
    ex = min(x - 15, BODY_W - 16 - x)
    ey = min(y - 15, BODY_H - 16 - y)
    if ex / 1.6 + ey < 9:
        return "cream" if ex / 1.6 + ey > 7.5 else ("navy" if (x + y) % 3 else "navy_d")
    # Fondo: celosía suave de crucecitas.
    if (x % 8 == 4 and y % 8 in (3, 4, 5)) or (y % 8 == 4 and x % 8 in (3, 5)):
        return "red_l" if (x // 8 + y // 8) % 2 else "ochre_d"
    return "red_d" if (x * 7 + y * 13) % 23 == 0 else "red"


def main() -> None:
    rng = random.Random(41)
    img = np.zeros((BODY_H, W, 4), dtype=np.float32)
    img[:, FRINGE:FRINGE + BODY_W] = body()
    # Abrash: bandas de tinte ligeramente distintas, como lana teñida a mano.
    for x in range(FRINGE, FRINGE + BODY_W, 9):
        img[:, x:x + 9, :3] *= rng.uniform(0.94, 1.04)
    cream = col("cream")
    for y in range(BODY_H):
        if y % 2:
            continue
        for side in (0, 1):
            n = rng.choice((3, 4, 4))
            for i in range(n):
                x = FRINGE - 1 - i if side == 0 else FRINGE + BODY_W + i
                img[y, x] = cream * (0.88 if i == n - 1 else 1.0)
    rgba = finish(img.clip(0, 255).astype(np.uint8), 0.0, 6, rng)
    rgba[..., 3] = (img[..., 3] > 0) * 255
    Image.fromarray(rgba.astype(np.uint8), "RGBA").save(OUT + "rug_bedroom.png")
    normal_map(rgba, 2.0).save(OUT + "rug_bedroom_n.png")
    print("ok", rgba.shape)


if __name__ == "__main__":
    main()
