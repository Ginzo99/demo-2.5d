"""Variantes de color de los alumnos que caminan: pelo, ropa y calzado, conservando el sombreado.

Cada regla localiza una zona por tono/saturación/brillo y altura relativa del cuerpo (0 = coronilla,
1 = suela); el color nuevo mantiene las luces y sombras de cada píxel.
"""
import colorsys
import numpy as np
import scipy.ndimage as nd
from PIL import Image

FRAMES = 8
W = 128


def rgb_to_hsv(rgb) -> tuple:
    """(tono en grados, saturación, brillo) vectorizado."""
    mx, mn = rgb.max(axis=-1), rgb.min(axis=-1)
    d = mx - mn
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    safe = np.where(d > 0, d, 1.0)
    h = np.where(mx == r, (g - b) / safe % 6, np.where(mx == g, (b - r) / safe + 2, (r - g) / safe + 4))
    return np.where(d > 0, h * 60.0, 0.0), np.where(mx > 0, d / np.where(mx > 0, mx, 1.0), 0.0), mx


def hsv_to_rgb(h, s, v):
    """h en vueltas (0..1), como colorsys."""
    i = (h * 6.0).astype(int) % 6
    f = h * 6.0 - np.floor(h * 6.0)
    p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    table = np.stack([np.stack(c, -1) for c in ((v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q))])
    return table[i, np.arange(i.size)]


def hexc(h: str) -> tuple:
    return colorsys.rgb_to_hsv(*(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)))


def rules(name: str, h, s, v, y, dx) -> dict:
    face = (np.abs(dx) <= 13) & (y > 0.088) & (y < 0.2)
    if name == "chica":
        hair = (h >= 17) & (h <= 40) & (s > 0.62) & (v > 0.3) & (y < 0.48)
        scarf = ((h < 17) | (h > 345)) & (s > 0.55) & (v > 0.18) & (y > 0.13) & (y < 0.56)
        return {"hair": hair,
                "scarf": scarf,
                "coat": (h >= 18) & (h <= 42) & (s >= 0.2) & (s <= 0.62) & (y > 0.23) & (y < 0.56) & ~hair & (v > 0.2) & ~((np.abs(dx) > 17) & (y > 0.47) & (v > 0.75)),
                "legs": (h >= 175) & (h <= 250) & (s > 0.15) & (y > 0.4),
                "shoes": ((h < 22) | (h > 345)) & (s > 0.55) & (y > 0.86)}
    if name == "chico1":
        return {"hair": (y < np.where(np.abs(dx) > 9, 0.225, 0.2)) & (v < 0.46) & (v > 0.1) & ~((np.abs(dx) <= 12) & (y > 0.11) & (y < 0.19)),
                "top": (y > np.where(np.abs(dx) > 9, 0.225, 0.19)) & (y < 0.56) & (s < 0.36) & (v < 0.43) & (v > 0.1),
                "legs": (y > 0.56) & (y < 0.91) & (v < 0.55) & (v > 0.12) & (s > 0.12) & (s < 0.52)}
    if name == "chico2":
        blue = (h >= 190) & (h <= 250) & (s > 0.2) & (v > 0.1)
        return {"hair": (y < 0.175) & (h >= np.where(y < 0.095, 14, 29)) & (h <= 55) & (s > 0.2) & (v > 0.22) & ~(face & (y > 0.098)),
                "top": blue & (y > 0.16) & (y < 0.47),
                "legs": blue & (y >= 0.47) & (y < 0.72),
                "shoes": blue & (y > 0.84)}
    red = ((h < 14) | (h > 340)) & (s > 0.5) & (v > 0.18)
    return {"hair": (y < 0.2) & (v < 0.56) & (v > 0.1) & ~((np.abs(dx) <= 12) & (y > 0.105) & (y < 0.19)),
            "top": red & (y > 0.17) & (y < 0.6),
            "legs": (y > 0.5) & (y < 0.75) & (s < 0.2) & (v < 0.45) & (v > 0.1),
            "shoes": red & (y > 0.74)}


VARIANTS = {
    "chica": [
        {"hair": "3a241c", "scarf": "2f7f86", "coat": "7d8452", "legs": "2b2b33", "shoes": "2f6f86"},
        {"hair": "e8c36a", "scarf": "6e4a8e", "coat": "7e93ad", "legs": "5879a0", "shoes": "6e4a8e"},
        {"hair": "6b3a24", "scarf": "3f7a45", "coat": "8a3e48", "legs": "3c3c44", "shoes": "3f7a45"},
    ],
    "chico1": [
        {"hair": "7a4526", "top": "6e2f36", "legs": "2c3552"},
        {"hair": "c99a52", "top": "2f4f3a", "legs": "2a2a30"},
        {"hair": "1d1c24", "top": "40587a", "legs": "8a7650"},
    ],
    "chico2": [
        {"hair": "6a4028", "top": "9c2f32", "legs": "9c2f32", "shoes": "9c2f32"},
        {"hair": "2a2426", "top": "2f6a45", "legs": "2f6a45", "shoes": "2f6a45"},
        {"hair": "a3502c", "top": "5a3d7e", "legs": "332a4e", "shoes": "5a3d7e"},
    ],
    "chico3": [
        {"hair": "26222a", "top": "2f5f9e", "legs": "8c7a56", "shoes": "2f5f9e"},
        {"hair": "c69c58", "top": "d29a2c", "legs": "2c3a5c", "shoes": "34343c"},
        {"hair": "86391f", "top": "3d7a4e", "legs": "232329", "shoes": "3d7a4e"},
    ],
}


def variants(name: str, strip: Image.Image, direction: str) -> list:
    """[original, variante1, variante2, ...] de la tira completa."""
    a = np.asarray(strip.convert("RGBA")).astype(float) / 255.0
    h, s, v = rgb_to_hsv(a[..., :3])
    y = np.zeros(h.shape)
    dx = np.zeros(h.shape)
    for k in range(FRAMES):
        sl = slice(k * W, (k + 1) * W)
        ys, xs = np.nonzero(a[:, sl, 3] > 0)
        top, bot = ys.min(), ys.max()
        cx = np.median(xs[ys < top + (bot - top) * 0.45])
        y[:, sl] = (np.arange(a.shape[0])[:, None] - top) / float(bot - top)
        dx[:, sl] = np.arange(W)[None, :] - cx
    masks = rules(name, h, s, v, y, dx)
    opaque = a[..., 3] > 0
    if direction == "up":
        # De espaldas no hay cara que proteger: se recolorea toda la nuca (sin orejas ni cuello).
        ears = (np.abs(dx) > 13) & (y > 0.1) & (v > 0.6)
        if name == "chico2":
            masks["hair"] = (y < 0.16) & (h >= 15) & (h <= 55) & (s > 0.2) & (v > 0.15) & ~ears
        elif name == "chico3":
            masks["hair"] = (y < 0.175) & (v < 0.58) & (v > 0.08)
    if name == "chica":
        # Las sombras rojizas sueltas del pelo no son bufanda: solo las piezas grandes lo son.
        lab, n = nd.label(masks["scarf"] & opaque, structure=np.ones((3, 3)))
        if n:
            big = np.zeros(n + 1, bool)
            big[1:] = nd.sum(masks["scarf"] & opaque, lab, range(1, n + 1)) >= 60
            masks["hair"] = masks["hair"] | (masks["scarf"] & ~big[lab])
            masks["scarf"] = big[lab]
    out = [strip]
    for look in VARIANTS[name]:
        res = a.copy()
        for part, color in look.items():
            m = masks[part] & opaque
            if not m.any():
                continue
            th, ts, tv = hexc(color)
            ms, mv = np.median(s[m]), np.median(v[m])
            ns = np.clip(ts * (s[m] / max(ms, 0.05)) ** 0.5, 0, 1)
            nv = np.clip(v[m] * (tv / max(mv, 0.05)) ** (0.9 if tv < mv else 0.75), 0, 1)
            res[..., :3][m] = hsv_to_rgb(np.full(ns.shape, th), ns, nv)
        out.append(Image.fromarray((res * 255).astype(np.uint8), "RGBA"))
    return out
