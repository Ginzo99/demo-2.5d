"""Sprites de pasajeros sentados (fondo claro) -> PNG a su tamaño final, base del personaje abajo.
Uso: python tools/prep_sitters.py <carpeta_imagenes>"""
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, "tools")
import prep_sprites as P

OUT = "assets/sprites/kids/"
# archivo -> (nombre, alto en px, umbral de blancos).
SPEC = {
    "35.jpg": ("sit_hoodie", 150, 247),   # Capucha gris, ojos cerrados, piernas cruzadas.
    "36.jpg": ("sit_flowers", 166, 247),  # Rubia con falda, piernas colgando.
    "37.jpg": ("sit_stripes", 150, 247),  # Camiseta de rayas con móvil, descalza.
    "38.jpg": ("sit_phone", 172, 247),    # Chico con móvil, pierna cruzada.
}


def build(src, name, height, thr):
    im = Image.open(f"{P.SRC}/{src}").convert("RGB")
    rgba = P.kill_whites(P.remove_bg(im), thr=thr)
    a = np.array(rgba)
    a[..., 3] = np.where(a[..., 3] > 128, 255, 0)
    rgba = Image.fromarray(a)
    rgba = rgba.crop(rgba.getchannel("A").getbbox())
    w = round(rgba.width * height / rgba.height)
    small = rgba.resize((w, height), Image.BOX)
    sa = np.array(small)
    sa[..., 3] = np.where(sa[..., 3] > 110, 255, 0)
    canvas = Image.new("RGBA", (max(w + 2, 160), height), (0, 0, 0, 0))
    canvas.alpha_composite(Image.fromarray(sa), ((canvas.width - w) // 2, 0))
    canvas.save(OUT + name + ".png")
    print(name, canvas.size)


for f, (n, h, t) in SPEC.items():
    build(f, n, h, t)
