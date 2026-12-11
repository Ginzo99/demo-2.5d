"""Utilidades de arte reutilizables (recorte de fondo, sprites de decorado, iconos de inventario).

Estilo de iconos de inventario (OBLIGATORIO para objetos y coleccionables nuevos):
  - Lienzo 128x128 transparente, rejilla pixel-art de 2 px (contenido real a 64x64 y escalado x2 Nearest).
  - Contenido encajado en 56x56 celdas, centrado y apoyado un poco abajo.
  - Contorno de 1 celda en tinta cálida (INK) y sombra suave desplazada (1,1) celdas.

Uso por línea de comandos:
  python tools/art_pipeline.py icon <origen> <salida.png> [bg=grey|white|none]
  python tools/art_pipeline.py restyle <icono_existente.png>   (re-estiliza un icono ya recortado)
"""
import sys
from collections import deque

import numpy as np
from PIL import Image

INK = (43, 30, 26)
GRID = 64
CONTENT = 56


def _bg_mask(a: np.ndarray, mode: str) -> np.ndarray:
    """Máscara de fondo por relleno desde los bordes (True = fondo)."""
    rgb = a[..., :3].astype(int)
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    lum = rgb.mean(-1)
    if mode == "white":
        cand = (lum > 228) & (mx - mn < 26)
    elif mode == "black":
        cand = (lum < 40)
    else:  # Gris moteado con halo.
        cand = (mx - mn < 34) & (lum > 78) & (lum < 212)
    h, w = cand.shape
    # Los bordes de las imágenes generadas traen ruido de color: banda exterior siempre fondo.
    band = max(2, int(min(h, w) * 0.035))
    cand[:band] = True
    cand[-band:] = True
    cand[:, :band] = True
    cand[:, -band:] = True
    seen = np.zeros_like(cand)
    q: deque = deque()
    for x in range(w):
        for y in (0, h - 1):
            if cand[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if cand[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and cand[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))
    return seen


def cutout(path: str, mode: str = "grey", work: int = 512) -> Image.Image:
    """Recorta el fondo y devuelve RGBA ajustado al contenido (a resolución original)."""
    src = Image.open(path).convert("RGBA")
    if mode == "none":  # Ya trae transparencia: binariza el alfa y recorta.
        a = np.asarray(src).copy()
        a[..., 3] = np.where(a[..., 3] > 128, 255, 0)
        img = Image.fromarray(a)
        return img.crop(img.getbbox())
    s = work / max(src.size)
    small = src.resize((max(1, int(src.width * s)), max(1, int(src.height * s))), Image.BOX)
    bg = _bg_mask(np.asarray(small), mode)
    # Quita islas pequeñas de fondo encerradas en el borde (halo) con una erosión ligera del objeto.
    alpha = Image.fromarray(((~bg) * 255).astype(np.uint8)).resize(src.size, Image.BILINEAR)
    a = np.asarray(alpha) > 127
    out = np.asarray(src).copy()
    out[..., 3] = np.where(a, 255, 0)
    img = Image.fromarray(out)
    return img.crop(img.getbbox())


def pixelate(img: Image.Image, size: tuple) -> Image.Image:
    """Reduce a la rejilla final con alfa binaria (pixel-art limpio)."""
    a = np.asarray(img.convert("RGBA")).astype(float)
    a[..., :3] *= a[..., 3:4] / 255.0  # Premultiplicado para no arrastrar color de fondo.
    pre = Image.fromarray(a.astype(np.uint8))
    small = np.asarray(pre.resize(size, Image.BOX)).astype(float)
    al = small[..., 3:4]
    rgb = np.where(al > 0, small[..., :3] * 255.0 / np.maximum(al, 1), 0)
    out = np.concatenate([rgb, np.where(al > 110, 255, 0)], -1).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out)


def replace_sprite(old_path: str, new_img: Image.Image, out_path: str, height_scale: float = 1.0) -> None:
    """Sustituye un sprite de decorado conservando altura del contenido y la base (pies en el borde inferior)."""
    old = Image.open(old_path).convert("RGBA")
    ob = old.getbbox()
    oh = int(round((ob[3] - ob[1]) * height_scale))
    nw = max(1, int(round(new_img.width * oh / new_img.height)))
    art = pixelate(new_img, (nw, oh))
    cw = max(old.width, nw + 2)
    ch = max(old.height, oh + (old.height - ob[3]))
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    bottom = ch - (old.height - ob[3])
    canvas.paste(art, ((cw - nw) // 2, bottom - oh), art)
    canvas.save(out_path)


def style_icon(content: Image.Image) -> Image.Image:
    """Aplica el estilo común de iconos de inventario a un recorte RGBA."""
    c = content.crop(content.getbbox())
    s = CONTENT / max(c.size)
    w, h = max(1, int(round(c.width * s))), max(1, int(round(c.height * s)))
    art = pixelate(c, (w, h))
    grid = Image.new("RGBA", (GRID, GRID), (0, 0, 0, 0))
    ox, oy = (GRID - w) // 2, (GRID - h) // 2 + 1
    a = np.zeros((GRID, GRID), bool)
    tmp = Image.new("RGBA", (GRID, GRID), (0, 0, 0, 0))
    tmp.paste(art, (ox, oy), art)
    a = np.asarray(tmp)[..., 3] > 0
    # Contorno de 1 celda (8 vecinos).
    ring = np.zeros_like(a)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ring |= np.roll(np.roll(a, dy, 0), dx, 1)
    ring &= ~a
    # Sombra (1,1) bajo silueta + contorno.
    sil = a | ring
    shadow = np.roll(np.roll(sil, 1, 0), 1, 1) & ~sil
    g = np.zeros((GRID, GRID, 4), np.uint8)
    g[shadow] = (0, 0, 0, 70)
    g[ring] = (*INK, 255)
    grid = Image.fromarray(g)
    grid.paste(tmp, (0, 0), tmp)
    return grid.resize((GRID * 2, GRID * 2), Image.NEAREST)


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "icon":
        mode = sys.argv[4] if len(sys.argv) > 4 else "grey"
        style_icon(cutout(sys.argv[2], mode)).save(sys.argv[3])
    elif cmd == "restyle":
        style_icon(Image.open(sys.argv[2]).convert("RGBA")).save(sys.argv[2])
