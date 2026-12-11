"""Sprite de la panadera (assets/sprites/bakery/baker_idle.png) a partir de la ilustración pixel art
escalada (JPG con fondo blanco): quita el fondo por relleno desde los bordes (no toca el blanco de la
chaquetilla, que está cerrado por su contorno), reduce a la densidad de los personajes (0,0068 m/px)
tomando la mediana de cada celda y lo coloca en el lienzo de 128 x 262 con los pies en la última fila
(el Sprite3D está centrado a 0,8908 m: así apoya en el suelo sin tocar la escena).
Uso: python tools/build_baker_sprite.py <origen.jpg>"""
import sys
from collections import deque

import numpy as np
from PIL import Image

OUT = "assets/sprites/bakery/baker_idle.png"
CANVAS = (128, 262)
BODY_ROWS = 240  # 240 px * 0,0068 = 1,63 m


def background_mask(rgb: np.ndarray) -> np.ndarray:
    h, w, _ = rgb.shape
    light = (rgb.min(2) > 214) & ((rgb.max(2).astype(int) - rgb.min(2)) < 30)
    bg = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if light[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if light[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and light[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    return bg


def main(src: str) -> None:
    rgb = np.asarray(Image.open(src).convert("RGB"))
    bg = background_mask(rgb)
    ys, xs = np.where(~bg)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    cell = (y1 - y0) / BODY_ROWS
    cols = int(round((x1 - x0) / cell))
    out = np.zeros((BODY_ROWS, cols, 4), np.uint8)
    for r in range(BODY_ROWS):
        for c in range(cols):
            a, b = int(y0 + (r + 0.2) * cell), int(y0 + (r + 0.8) * cell) + 1
            d, e = int(x0 + (c + 0.2) * cell), int(x0 + (c + 0.8) * cell) + 1
            m = ~bg[a:b, d:e]
            if m.mean() < 0.5:
                continue
            px = rgb[a:b, d:e][m]
            out[r, c, :3] = np.median(px, axis=0)
            out[r, c, 3] = 255
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    canvas.paste(Image.fromarray(out, "RGBA"), ((CANVAS[0] - cols) // 2, CANVAS[1] - BODY_ROWS))
    canvas.save(OUT)
    print("ok", cols, "x", BODY_ROWS, "cell", round(cell, 2))


if __name__ == "__main__":
    main(sys.argv[1])
