"""Convierte las imágenes nuevas del usuario (tools/art_src/n_*.jpg) en sprites y texturas.

Uso: python -I tools/build_new_art.py  (después: godot --headless --path . --import)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_user_art as u  # noqa: E402

DECOR = os.path.join("assets", "sprites", "decor")
COLL = os.path.join("assets", "ui", "collectibles")
HALL = os.path.join("assets", "textures", "hallway")
BED = os.path.join("assets", "textures", "bedroom")


def sprite(name: str) -> Image.Image:
    return u.defringe(u.native(f"n_{name}.jpg"), 2, 200)


LIVING = os.path.join("assets", "textures", "livingroom")
KITCHEN_BACK = (16, 16, 16)


def tint(im: Image.Image, target: tuple) -> Image.Image:
    """Cambia el rojo de las zapatillas por otro color conservando luces y sombras."""
    a = np.asarray(im).astype(np.float32)
    rgb = a[..., :3]
    red = (rgb[..., 0] > rgb[..., 1] * 1.5) & (rgb[..., 0] > 90)
    lum = rgb.max(axis=2) / 215.0
    out = a.copy()
    for c in range(3):
        out[..., c] = np.where(red, np.clip(target[c] * lum, 0, 255), rgb[..., c])
    return Image.fromarray(out.astype(np.uint8))


def calendar() -> None:
    cut = u.cut("n_calendar.jpg", holes=40)
    cut = cut.crop(cut.getbbox())
    # Día 14 rodeado con un círculo rojo (centro medido sobre el recorte).
    from PIL import ImageDraw
    cx, cy = 240, 314
    d = ImageDraw.Draw(cut)
    d.ellipse((cx - 33, cy - 27, cx + 33, cy + 27), outline=(214, 52, 44, 255), width=4)
    wall = u.shrink(cut, 96)
    u.save(wall, LIVING, "calendar.png")
    # Panel negro 540x410 (proporción de la caja de inspección) con el calendario grande y centrado.
    small = u.shrink(cut, 116)
    big = small.resize((small.width * 3, small.height * 3), Image.NEAREST)
    view = Image.new("RGBA", (540, 410), KITCHEN_BACK + (255,))
    view.alpha_composite(big, ((540 - big.width) // 2, (410 - big.height) // 2))
    u.save(view.convert("RGB"), LIVING, "calendar_view.png")


def shoes() -> None:
    pair = sprite("shoes")
    u.save(pair, DECOR, "shoes_red.png")
    u.save(tint(pair, (44, 44, 52)), DECOR, "shoes_black.png")
    u.save(tint(pair, (236, 234, 226)), DECOR, "shoes_white.png")
    u.save(tint(pair, (74, 120, 150)), DECOR, "shoes_slipper.png")


def jars() -> None:
    parts = u.pieces(sprite("jars"))
    for name, part in zip(("jar_blue", "jar_orange", "jar_red"), parts):
        u.save(part, DECOR, f"{name}.png")


def cloth() -> None:
    tex = u.native("n_cloth.jpg", holes=False).convert("RGB")
    u.save(tex.crop((0, 16, 48, 48)), DECOR, "tablecloth.png")


def street() -> None:
    """Camisetas tendidas, timbre, mapa y señal de parada, farola de la calle."""
    shirt = u.defringe(u.native("n_shirt.jpg", holes=False), 1, 250)
    for name, col in (("red", (232, 100, 90)), ("blue", (74, 127, 208)), ("yellow", (255, 207, 61))):
        a = np.asarray(shirt).astype(np.float32)
        out = a.copy()
        lum = a[..., :3].mean(axis=2) / 245.0
        for c in range(3):
            out[..., c] = np.clip(col[c] * np.clip(lum, 0.0, 1.0) ** 1.4, 0, 255)
        u.save(Image.fromarray(out.astype(np.uint8)), DECOR, f"shirt_{name}.png")
    u.save(sprite("doorbell"), DECOR, "doorbell.png")
    u.save(sprite("busmap"), DECOR, "bus_map.png")
    lamp = sprite("streetlamp")
    lamp = lamp.resize((round(lamp.width * 1.4), lamp.height), Image.NEAREST)  # Poste más grueso.
    u.save(lamp, DECOR, "street_lamp.png")
    # Señal de parada: el azul de la marquesina (2f6fc4) en vez del azul eléctrico original.
    sign = u.defringe(u.native("n_bussign.jpg", holes=False), 1, 250)  # Sin vaciar los blancos de la señal.
    # Poste más largo: se repite una fila del tramo liso (bajo el cartelito) para ganar altura.
    row = 70
    strip = sign.crop((0, row, sign.width, row + 1))
    longer = Image.new("RGBA", (sign.width, sign.height + 170), (0, 0, 0, 0))
    longer.paste(sign.crop((0, 0, sign.width, row)), (0, 0))
    for k in range(171):
        longer.paste(strip, (0, row + k))
    longer.paste(sign.crop((0, row + 1, sign.width, sign.height)), (0, row + 171))
    sign = longer
    a = np.asarray(sign).astype(np.float32)
    blue = (a[..., 2] > a[..., 0] + 40) & (a[..., 3] > 0)
    px = a[..., :3][blue]
    ref = float(np.median(px.mean(axis=1)))
    target = np.array([47, 111, 196], dtype=np.float32)
    t = (px.mean(axis=1) / ref)[:, None]
    dark = target * np.clip(t, 0, 1)
    light = target + (255.0 - target) * np.clip(t - 1.0, 0, 1) * 1.6
    a[..., :3][blue] = np.clip(np.where(t <= 1.0, dark, light), 0, 255)
    u.save(Image.fromarray(a.astype(np.uint8)), DECOR, "bus_sign.png")


def main() -> None:
    street()
    calendar()
    shoes()
    jars()
    cloth()
    for name, out in (("floorlamp", "floor_lamp"), ("tablelamp", "table_lamp"), ("basket", "laundry_basket"),
                      ("duck", "rubber_duck"), ("popcorn", "popcorn_bowl"), ("remote", "tv_remote"), ("mug", "coffee_mug")):
        u.save(sprite(name), DECOR, f"{out}.png")

    sock = sprite("sock")
    u.save(u.icon(sock), COLL, "icon_sock.png")

    cat = u.native("n_cat.jpg", holes=False).convert("RGB")
    u.save(cat, HALL, "painting_cat.png")

    # Cartel del baño: se recorta al dibujo y se pone sobre papel claro.
    sign = u.load("n_wcsign.jpg")
    a = np.asarray(sign).astype(np.int16)
    ink = a.min(axis=2) < 200
    ys, xs = np.where(ink)
    m = 40
    box = (max(0, xs.min() - m), max(0, ys.min() - m), min(sign.width, xs.max() + m), min(sign.height, ys.max() + m))
    sign = sign.crop(box)
    side = max(sign.size)
    paper = Image.new("RGB", (side, side), (250, 246, 232))
    paper.paste(sign, ((side - sign.width) // 2, (side - sign.height) // 2))
    # Las líneas son muy finas: se engrosan antes de reducir para que sigan leyéndose.
    paper = paper.filter(ImageFilter.MinFilter(13))
    u.save(paper.resize((96, 96), Image.BOX), HALL, "sign_bathroom.png")

    os.makedirs(BED, exist_ok=True)
    u.save(u.load("n_gta.jpg").resize((320, 180), Image.LANCZOS), BED, "tv_gta.png")


if __name__ == "__main__":
    main()
