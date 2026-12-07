"""Alumnos sentados de espaldas, derivados de los sprites existentes. Salida en
res://assets/sprites/classroom/. Uso: python tools/build_classroom_sprites.py"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = "assets/sprites/classroom/"
PLAYER = "assets/sprites/player/"


# ------------------------------------------------------------------ sentados

def seated(src: Image.Image, amount: float = 1.0) -> Image.Image:
    """De pie de espaldas -> sentado: se quita el muslo y el tronco baja; las espinillas se quedan.
    `amount` entre 0 (de pie) y 1 (sentado) da los fotogramas intermedios."""
    x0, top, x1, bottom = src.getbbox()
    h = bottom - top
    hips = top + int(h * 0.66)
    knees = top + int(h * 0.80)
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    feet_shift = src.height - bottom
    out.alpha_composite(src.crop((0, knees, src.width, bottom)), (0, knees + feet_shift))
    drop = int(round((knees - hips) * amount))
    if drop < knees - hips:
        out.alpha_composite(src.crop((0, hips, src.width, knees - drop)), (0, hips + drop + feet_shift))
    out.alpha_composite(src.crop((0, 0, src.width, hips)), (0, drop + feet_shift))
    return out


def clean_hair(src: Image.Image) -> Image.Image:
    """Quita el halo claro que dejó el recorte alrededor de la melena (solo cabeza y hombros)."""
    a = np.array(src)
    solid = a[..., 3] > 150
    top = int(np.nonzero(solid)[0].min())
    zone = np.zeros_like(solid)
    zone[:top + 85] = True
    inner = ndimage.binary_erosion(solid, iterations=3)
    near = ndimage.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    inside = a[near[0], near[1], :3].astype(float)
    lum = a[..., :3].astype(float).mean(axis=2)
    bad = zone & solid & ~inner & (lum > inside.mean(axis=2) + 8)
    a[..., :3][bad] = (inside[bad] * 0.82).astype(np.uint8)
    rim = zone & solid & ~ndimage.binary_erosion(solid)
    a[..., :3][rim] = (a[..., :3][rim] * 0.72).astype(np.uint8)
    a[..., 3][zone] = np.where(solid, 255, 0)[zone]
    # Motas claras (restos de piel y fondo) a los lados de la melena: del color del pelo.
    rgb = a[..., :3].astype(float)
    hi = rgb.max(axis=2)
    sat = (hi - rgb.min(axis=2)) / np.maximum(hi, 1.0)
    crown = solid.copy()
    crown[top + 30:] = False
    base = np.median(rgb[crown], axis=0)
    head = solid.copy()
    head[top + 60:] = False
    speck = head & (sat < np.median(sat[crown]) * 0.8) & (rgb.mean(axis=2) > base.mean())
    a[..., :3][speck] = (base * 0.85).astype(np.uint8)
    return Image.fromarray(a)


def clean_edge(src: Image.Image) -> Image.Image:
    """Mismo halo claro en los demás: se repinta el borde de toda la figura."""
    a = np.array(src)
    solid = a[..., 3] > 150
    inner = ndimage.binary_erosion(solid, iterations=3)
    near = ndimage.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    inside = a[near[0], near[1], :3].astype(float)
    bad = solid & ~inner & (a[..., :3].astype(float).mean(axis=2) > inside.mean(axis=2) + 8)
    a[..., :3][bad] = (inside[bad] * 0.82).astype(np.uint8)
    rim = solid & ~ndimage.binary_erosion(solid)
    a[..., :3][rim] = (a[..., :3][rim] * 0.72).astype(np.uint8)
    a[..., 3] = np.where(solid, 255, 0)
    return Image.fromarray(a)


def build_seated() -> None:
    for name, path in (("evan", PLAYER + "idle_up.png"), ("daniel", "assets/sprites/daniel/idle_up.png")):
        stand = Image.open(path).convert("RGBA")
        seated(stand).save(OUT + f"sit_{name}.png")
        for i, amount in enumerate((0.0, 0.4, 0.75)):
            seated(stand, amount).save(OUT + f"sit_{name}_{i}.png")
    n = 0
    for look in ("chica", "chico2", "chico3"):
        for v in range(4):
            strip = Image.open(f"assets/sprites/walkers/{look}_{v}_up.png").convert("RGBA")
            frame = strip.crop((0, 0, strip.width // 8, strip.height))
            frame = clean_hair(frame) if look == "chica" else clean_edge(frame)
            seated(frame).save(OUT + f"sit_{n}.png")
            n += 1
    print("sentados:", n + 2)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    build_seated()


if __name__ == "__main__":
    main()
