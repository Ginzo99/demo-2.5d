"""Prepara los sprites de conductor, gato y árbol a partir de las imágenes originales (fondo blanco).
Uso: python tools/prep_sprites.py <carpeta_imagenes>   (22.jpg árbol, 23.jpg gato, 24.jpg conductor)"""
import sys
from collections import Counter, deque
from PIL import Image
import numpy as np

SRC = sys.argv[1] if len(sys.argv) > 1 else "."


def remove_bg(im):
    a = np.array(im.convert("RGB")).astype(int)
    h, w, _ = a.shape
    near = (a.min(axis=2) > 232)
    seen = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            q.append((y, x))
    while q:
        y, x = q.popleft()
        if y < 0 or x < 0 or y >= h or x >= w or seen[y, x] or not near[y, x]:
            continue
        seen[y, x] = True
        q.extend(((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)))
    out = np.dstack([a, np.where(seen, 0, 255)]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def block_size(im):
    a = np.array(im.convert("RGB"))
    runs = Counter()
    for row in a[::7]:
        n = 1
        for i in range(1, len(row)):
            if (row[i] == row[i - 1]).all():
                n += 1
            else:
                if n > 3:
                    runs[n] += 1
                n = 1
    return runs.most_common(6)


def crop_to_pixels(im, block):
    """Recorta al contenido y reduce 1 bloque = 1 píxel (muestreo del centro del bloque)."""
    bbox = im.getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox()
    im = im.crop(bbox)
    w, h = im.size
    nw, nh = round(w / block), round(h / block)
    return im.resize((nw, nh), Image.NEAREST)


def load(n):
    return remove_bg(Image.open(f"{SRC}/{n}.jpg"))


if __name__ == "__main__":
    for n in (22, 23, 24):
        print(n, block_size(Image.open(f"{SRC}/{n}.jpg")))


def kill_whites(im, keep=None, thr=222):
    """Borra los blancos sueltos que dejó el fondo (salvo la zona `keep` = (x0, y0, x1, y1), el ojo)."""
    a = np.array(im)
    white = (a[..., :3].min(axis=2) > thr) & (a[..., 3] > 0)
    if keep is not None:
        x0, y0, x1, y1 = keep
        white[y0:y1, x0:x1] = False
    a[white, 3] = 0
    return Image.fromarray(a)


def build_all(out_driver="assets/sprites/bus", out_props="assets/sprites/props"):
    cell = 9.31
    # --- Árbol: resolución nativa (1 celda = 1 px).
    tree = kill_whites(crop_to_pixels(load(22), cell))
    tree.save(f"{out_props}/tree.png")
    # --- Gato: reducido a ~72 px de alto (misma densidad de píxel que los personajes).
    cat = crop_to_pixels(load(23), cell)
    k = 72.0 / cat.size[1]
    cat = cat.resize((round(cat.size[0] * k), 72), Image.BOX)
    a = np.array(cat)
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    cat = Image.fromarray(a)
    cat.save(f"{out_props}/cat_idle.png")
    # Parpadeo: los ojos (verdes) se cierran con una línea oscura.
    b = a.copy()
    r, g, bl = b[..., 0].astype(int), b[..., 1].astype(int), b[..., 2].astype(int)
    region = np.zeros(r.shape, bool)
    region[10:26, :] = True
    eye = region & (b[..., 3] > 0) & ((g > r - 25) | ((r + g + bl) < 250) | ((r > 225) & (g > 225)))
    # La nariz es rosa (r >> g) y no entra; el contorno oscuro de la cara tampoco (se filtra por filas del ojo).
    ys, xs = np.nonzero(eye)
    fur = np.array([228, 150, 80, 255], np.uint8)
    fur = b[30, 21].copy()
    for y, x in zip(ys, xs):
        b[y, x] = fur
    line = np.array([120, 60, 20, 255], np.uint8)
    for x in sorted(set(xs.tolist())):
        col = ys[xs == x]
        b[int(col.max()) - 1, x] = line
    Image.fromarray(b).save(f"{out_props}/cat_blink.png")
    # --- Conductor mirando a -x. Cuerpo completo + capa de cabeza (se mece sobre el cuello).
    drv = kill_whites(crop_to_pixels(load(24), 10.6).transpose(Image.FLIP_LEFT_RIGHT), keep=(55, 18, 85, 32), thr=205)
    drv.save(f"{out_driver}/driver_body.png")
    d = np.array(drv)
    head = np.zeros_like(d)
    yy, xx = np.mgrid[0:d.shape[0], 0:d.shape[1]]
    mask = (yy < 38) | ((yy < 47) & (xx < 80))
    head[mask] = d[mask]
    Image.fromarray(head).save(f"{out_driver}/driver_head.png")
    print("tree", tree.size, "cat", cat.size, "driver", drv.size)


if __name__ == "__main__" and len(sys.argv) > 2 and sys.argv[2] == "build":
    build_all()
