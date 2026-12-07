"""Importa el arte hecho a mano del pasillo (tools/school_art_src/*.jpg) -> assets/textures/school/*.png.
Quita el fondo claro conectado a los bordes, recorta y reduce a 90 px por metro (texel 0.0111).
Uso: python tools/import_school_art.py"""
import numpy as np
from collections import deque
from PIL import Image
from scipy import ndimage

SRC = "tools/school_art_src/"
OUT = "assets/textures/school/"
PPM = 90
# nombre: (alto o ancho objetivo en metros, 'h'|'w', quitar_fondo)
ITEMS = {
    "wet_floor": (0.8, "h", True), "lostfound": (1.45, "w", True), "poster_run": (1.25, "h", True),
    "poster_pen": (0.95, "h", False), "clock": (0.8, "w", True), "trophy": (1.5, "w", True), "doormat": (1.5, "w", True),
}


def enclosed_gaps(rgb, bg, top_fraction=0.35):
    """Huecos de fondo encerrados en la parte alta (el asa del cartel de suelo mojado)."""
    a = rgb.astype(np.float32)
    sat = (a.max(2) - a.min(2)) / np.maximum(a.max(2), 1)
    cand = (a.mean(2) > 196) & (sat < 0.13) & ~bg
    solid, count = ndimage.label(~bg)            # El cartel es la pieza más grande (ignora motas sueltas).
    biggest = 1 + int(np.argmax(ndimage.sum(~bg, solid, range(1, count + 1))))
    ys = np.where(solid == biggest)[0]
    limit = ys.min() + int((ys.max() - ys.min()) * top_fraction)
    lab, n = ndimage.label(cand)
    keep = [i for i in range(1, n + 1) if (lab == i).sum() > 200 and np.where(lab == i)[0].max() < limit]
    return np.isin(lab, keep)


def background_mask(rgb):
    """Fondo = píxeles claros y poco saturados conectados con el borde."""
    a = rgb.astype(np.float32)
    mx, mn = a.max(2), a.min(2)
    lum = a.mean(2)
    sat = (mx - mn) / np.maximum(mx, 1)
    cand = (lum > 196) & (sat < 0.13)
    lab, _ = ndimage.label(cand)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    return np.isin(lab, list(edge))


def main():
    for name, (meters, axis, cut) in ITEMS.items():
        im = Image.open(SRC + name + ".jpg").convert("RGB")
        rgb = np.asarray(im)
        if cut:
            bg = background_mask(rgb)
            if name == "wet_floor":
                bg |= enclosed_gaps(rgb, bg)
            bg = ndimage.binary_dilation(bg, iterations=1)
            alpha = np.where(bg, 0, 255).astype(np.uint8)
        else:
            lum = rgb.astype(np.float32).mean(2)
            alpha = np.full(lum.shape, 255, np.uint8)
        out = np.dstack([rgb, alpha])
        img = Image.fromarray(out, "RGBA")
        if cut:
            bbox = img.getchannel("A").point(lambda v: 255 if v > 0 else 0).getbbox()
        else:  # Papel: recorta al contenido oscuro con margen.
            dark = (rgb.astype(np.float32).mean(2) < 170)
            ys, xs = np.where(dark)
            m = 60
            bbox = (max(xs.min() - m, 0), max(ys.min() - m, 0), min(xs.max() + m, rgb.shape[1]), min(ys.max() + m, rgb.shape[0]))
        img = img.crop(bbox)
        w, h = img.size
        px = round(meters * PPM)
        size = (px, round(h * px / w)) if axis == "w" else (round(w * px / h), px)
        img = img.resize(size, Image.BOX)
        # Alfa binario (pixel art): sin bordes semitransparentes.
        a = np.asarray(img).copy()
        a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
        Image.fromarray(a, "RGBA").save(OUT + name + ".png")
        print(name, size)


main()
