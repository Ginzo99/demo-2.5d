"""Sprites de personas de pie (fondo claro) -> lienzo de 128 x 262 como los de los compañeros.
Uso: python tools/prep_people.py <carpeta_imagenes>"""
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, "tools")
import prep_sprites as P

OUT = "assets/sprites/kids/"
# archivo -> (nombre, alto del personaje en px del lienzo; Evan mide ~243).
SPEC = {
    "32.jpg": ("stand_hoodie", 236),   # Chico de la sudadera (pie en el bus).
    "31.jpg": ("stand_emily", 224),    # Pelirroja con chaqueta verde.
    "30.jpg": ("stand_chris", 240),    # Chico con chaqueta vaquera.
    "33.jpg": ("stand_sarah", 226),    # Chica con peto.
    "34.png": ("stand_chloe", 224),    # Chica de negro y rojo.
}
FEET_ROW = 254


def build(src, name, height):
    im = Image.open(f"{P.SRC}/{src}").convert("RGB")
    rgba = P.remove_bg(im)
    if name == "stand_chloe":
        rgba = P.kill_whites(rgba, thr=246)  # Hueco de fondo entre las piernas.
    a = np.array(rgba)
    a[..., 3] = np.where(a[..., 3] > 128, 255, 0)
    rgba = Image.fromarray(a)
    rgba = rgba.crop(rgba.getchannel("A").getbbox())
    w = round(rgba.width * height / rgba.height)
    # Remuestreo por caja desde el original: mantiene los bordes limpios.
    small = rgba.resize((w, height), Image.BOX)
    sa = np.array(small)
    sa[..., 3] = np.where(sa[..., 3] > 110, 255, 0)
    small = Image.fromarray(sa)
    canvas = Image.new("RGBA", (128, 262), (0, 0, 0, 0))
    canvas.alpha_composite(small, ((128 - w) // 2, FEET_ROW - height + 1))
    canvas.save(OUT + name + ".png")
    print(name, small.size)


for f, (n, h) in SPEC.items():
    build(f, n, h)
