"""Prepara el arte del combate a partir de tools/art_src: quita el fondo blanco (relleno desde los
bordes + limpieza de halo), recorta y reduce; el fondo se escala a 1600x900."""
from PIL import Image, ImageFilter
import numpy as np
from collections import deque

SRC = "tools/art_src/"
OUT = "assets/sprites/battle/"


def cutout(name: str, height: int) -> None:
    im = Image.open(SRC + name + ".jpg").convert("RGB")
    a = np.asarray(im).astype(int)
    h, w, _ = a.shape
    mx = a.max(axis=2)
    mn = a.min(axis=2)
    bg_like = (mn > 226) & ((mx - mn) < 22)  # solo blanco (el bisel gris de la calculadora no se toca)
    seen = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if bg_like[y, x]:
                seen[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if bg_like[y, x] and not seen[y, x]:
                seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and bg_like[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    # Sombra gris del suelo: solo en el último cuarto de la figura y pegada al fondo ya quitado.
    figure = ~seen
    rows = np.where(figure.any(axis=1))[0]
    floor_from = rows[0] + int((rows[-1] - rows[0]) * 0.78)
    shadow_like = (mn > 150) & ((mx - mn) < 24)
    shadow_like[:floor_from] = False
    q = deque(zip(*np.where(seen)))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and shadow_like[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    alpha = np.where(seen, 0, 255).astype(np.uint8)
    mask = Image.fromarray(alpha)
    # Erosiona 3 px para comerse el halo claro del borde y suaviza.
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    rgba = im.convert("RGBA")
    rgba.putalpha(mask)
    rgba = rgba.crop(rgba.getbbox())
    scale = height / rgba.height
    rgba = rgba.resize((max(1, round(rgba.width * scale)), height), Image.LANCZOS)
    # Alpha binario: bordes limpios sin puntos blancos.
    arr = np.asarray(rgba).copy()
    arr[..., 3] = np.where(arr[..., 3] > 140, 255, 0)
    out = Image.fromarray(arr)
    out.save(OUT + name + ".png")
    print(name, out.size)


def bust(name: str, height: int) -> None:
    """Quita el fondo verde y el borde blanco de pegatina de los retratos del cartel de VS."""
    im = Image.open(SRC + name + ".jpg").convert("RGB")
    a = np.asarray(im).astype(int)
    h, w, _ = a.shape
    green = (a[..., 1] > a[..., 0] + 25) & (a[..., 1] > a[..., 2] + 10) & (a[..., 1] < 140) & (a[..., 0] < 70)
    white = (a.min(axis=2) > 232) & ((a.max(axis=2) - a.min(axis=2)) < 16)
    candidate = green | white
    seen = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if candidate[y, x]: seen[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if candidate[y, x] and not seen[y, x]: seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and candidate[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    # El JPEG deja píxeles de transición que cortan el relleno: se eliminan también las
    # componentes blancas (borde de pegatina) que rozan el fondo ya quitado.
    from scipy import ndimage
    near = ndimage.binary_dilation(seen, iterations=4)
    lab, n = ndimage.label(white)
    touching = np.unique(lab[near & white])
    seen |= np.isin(lab, touching[touching > 0])
    seen |= ndimage.binary_dilation(seen, iterations=2) & ~(a.min(axis=2) < 150)
    keep = ~seen
    lab2, n2 = ndimage.label(keep)
    if n2 > 1:
        sizes = ndimage.sum(keep, lab2, range(1, n2 + 1))
        keep = lab2 == (int(np.argmax(sizes)) + 1)
    # Píxeles casi blancos pegados al borde exterior: restos del contorno de pegatina.
    edge = keep & ~ndimage.binary_erosion(keep, iterations=3)
    keep &= ~(edge & (a.min(axis=2) > 200) & ((a.max(axis=2) - a.min(axis=2)) < 40))
    seen = ~keep
    rgba = im.convert("RGBA")
    rgba.putalpha(Image.fromarray(np.where(seen, 0, 255).astype(np.uint8)))
    rgba = rgba.crop(rgba.getbbox())
    rgba = rgba.resize((round(rgba.width * height / rgba.height), height), Image.LANCZOS)
    arr = np.asarray(rgba).copy()
    arr[..., 3] = np.where(arr[..., 3] > 128, 255, 0)
    Image.fromarray(arr).save(OUT + name + ".png")
    print(name, rgba.size)


bust("evan_bust", 560)
bust("rival_bust", 560)
cutout("rival_full", 520)
cutout("bocadillo", 320)
cutout("calculadora", 340)
bg = Image.open(SRC + "fondo.jpg").convert("RGB").resize((1600, 900), Image.LANCZOS)
bg.save(OUT + "fondo_pasillo.png")
print("fondo", bg.size)
