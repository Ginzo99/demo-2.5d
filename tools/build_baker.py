"""Panadera de la panadería del barrio: parte del sprite de mamá (idle_down) y lo transforma para que sea
otra persona: pelo canoso con pañuelo pastel de lunares, gafas, blusa menta y delantal crema con bolsillo
y harina. Salida: assets/sprites/bakery/baker_idle.png (128x262, mismo encuadre que los demás PNJ).
Uso: python tools/build_baker.py"""
import colorsys
import os

import numpy as np
from PIL import Image

SRC = 'assets/sprites/mama/idle_down.png'
OUT = 'assets/sprites/bakery/baker_idle.png'

img = np.array(Image.open(SRC).convert('RGBA')).astype(float)
H, W = img.shape[:2]
rgb = img[..., :3] / 255.0
alpha = img[..., 3]
hsv = np.zeros_like(rgb)
for y in range(H):
    for x in range(W):
        hsv[y, x] = colorsys.rgb_to_hsv(*rgb[y, x])
hue, sat, val = hsv[..., 0], hsv[..., 1], hsv[..., 2]
ys, xs = np.mgrid[0:H, 0:W]
solid = alpha > 0


def shade(base: str, lum: np.ndarray) -> np.ndarray:
    """Color `base` con la luminancia relativa `lum` (1 = tono base)."""
    c = np.array([int(base[i:i + 2], 16) for i in (0, 2, 4)], float) / 255.0
    return np.clip(c[None, :] * lum[:, None], 0, 1)


# --- Zonas del sprite original.
pink = solid & (((hue > 0.92) | (hue < 0.02)) & (sat > 0.3) & (val > 0.45)) & (ys > 60) & (ys < 140)
hair = solid & (ys < 70) & (val < 0.5) & ~pink & ((hue < 0.12) | (hue > 0.5))
# Ojos, cejas y boca se quedan como están: elipse de la cara.
face = ((xs - 65.5) / 12.5) ** 2 + ((ys - 44.0) / 16.0) ** 2 < 1.0
hair &= ~face
# Brillos sueltos del pelo castaño rodeados de pelo: también canosos.
for _ in range(2):
    near = sum(np.roll(np.roll(hair, dy, 0), dx, 1).astype(int)
               for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx)
    hair |= solid & ~face & (ys < 64) & (near >= 5) & ~pink
jeans = solid & (ys > 125) & (hue > 0.5) & (hue < 0.7) & (sat > 0.2)

out = rgb.copy()

# --- Pelo canoso (gris con un punto lila), conservando el volumen.
lum = np.sqrt(val[hair] / max(val[hair].mean(), 1e-3))
out[hair] = shade('a59fb2', np.clip(lum, 0.5, 1.22))

# --- Pañuelo pastel en la parte alta de la cabeza (lunares blancos) .
top = hair & (ys < 22)
lum = np.clip(val[top] / max(val[top].mean(), 1e-3), 0.7, 1.25)
out[top] = shade('f2a7bb', lum)
for (dy, dx) in [(14, 52), (12, 60), (15, 68), (12, 76), (18, 56), (18, 72), (17, 64)]:
    if top[dy, dx]:
        out[dy, dx] = [0.99, 0.95, 0.96]
# Borde inferior del pañuelo, algo más oscuro.
edge = top & ~np.roll(top, -1, axis=0)
out[edge] = shade('c97a92', np.ones(edge.sum()))

# --- Blusa menta en vez de la camiseta rosa.
lum = np.clip(val[pink] / max(val[pink].mean(), 1e-3), 0.55, 1.3)
out[pink] = shade('9ed2bf', lum)

# --- Gafas redondas finas (montura granate).
frame = np.array([0.42, 0.2, 0.24])
for cx in (59, 71):
    cy = 40
    for a in np.linspace(0, 2 * np.pi, 40, endpoint=False):
        px, py = int(round(cx + 4.2 * np.cos(a))), int(round(cy + 3.6 * np.sin(a)))
        out[py, px] = frame
out[39, 64:67] = frame

# --- Delantal crema: peto, tirantes al cuello, bolsillo y harina.
apron = np.zeros((H, W), bool)
for y in range(78, H):
    half = 15 + min(y - 78, 40) * 0.12
    x0, x1 = int(64 - half), int(64 + half)
    for x in range(x0, x1 + 1):
        if solid[y, x] and (pink[y, x] or jeans[y, x] or y > 125):
            apron[y, x] = True
# Los brazos (piel) no se tapan a la altura del peto.
skin = solid & (hue > 0.05) & (hue < 0.12) & (sat > 0.2) & (val > 0.5)
apron &= ~(skin & (ys < 150))
apron &= ys < 215
# Sombreado suave: más oscuro hacia los lados (volumen) y bajo el pecho.
side = np.abs(xs[apron] - 64) / 22.0
cream = shade('f6eedd', np.clip(0.97 - side * side * 0.12 - ((ys[apron] > 96) & (ys[apron] < 100)) * 0.05, 0.8, 1.0))
out[apron] = cream
# Contorno del delantal.
border = apron & ~(np.roll(apron, 1, 1) & np.roll(apron, -1, 1) & np.roll(apron, 1, 0) & np.roll(apron, -1, 0))
out[border] = shade('cdbfa6', np.ones(border.sum()))
# Tirantes del cuello.
for y in range(64, 79):
    for x in (56 + (78 - y) // 5, 72 - (78 - y) // 5):
        out[y, x:x + 2] = [0.94, 0.9, 0.82]
        alpha[y, x:x + 2] = 255
# Lazo de la cintura.
out[104:106, 48:81][apron[104:106, 48:81]] = shade('e8a3b5', np.ones(apron[104:106, 48:81].sum()))
# Bolsillo con ribete rosa.
for y in range(112, 124):
    for x in range(57, 72):
        if apron[y, x]:
            out[y, x] = [0.93, 0.87, 0.77] if (y in (112, 123) or x in (57, 71)) else out[y, x] * 0.97
out[112, 57:72] = [0.91, 0.6, 0.7]
# Harina: unas manchitas blancas.
for (dy, dx) in [(88, 60), (89, 61), (95, 70), (96, 69), (130, 55), (131, 56), (84, 75)]:
    if apron[dy, dx]:
        out[dy, dx] = [1.0, 1.0, 0.98]

res = np.dstack([np.clip(out * 255.0, 0, 255), alpha]).astype(np.uint8)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
Image.fromarray(res).save(OUT)
print('ok', OUT, hair.sum(), pink.sum(), apron.sum())
