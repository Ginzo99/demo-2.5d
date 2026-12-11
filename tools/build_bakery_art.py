"""Arte de la panadería del barrio (interior pastel):
- assets/sprites/bakery/: bollería pixel art (cruasán, cupcake, dónut, palmera, magdalena, macarons,
  tarta, galleta) con el mismo contorno oscuro y sombreado que los panes de assets/sprites/decor/bread_*.
- assets/textures/bakery/: suelo ajedrezado, zócalo de friso, frente del mostrador (con relieve _n),
  pizarra de precios (solo dibujos y cifras: nada que traducir), foto antigua de la fachada, banderines,
  faldón de toldo y la calle vista por el escaparate (sale de la tira del autobús).
- assets/ui/items/icon_bread.png: icono de la barra para el inventario.
Uso: python tools/build_bakery_art.py"""
import os
import random
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_relief_maps import finish, normal_map  # noqa: E402

SPR = 'assets/sprites/bakery/'
TEX = 'assets/textures/bakery/'
os.makedirs(SPR, exist_ok=True)
os.makedirs(TEX, exist_ok=True)


def hexc(h: str, a: float = 1.0) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)] + [a])


def canvas(w: int, h: int) -> np.ndarray:
    return np.zeros((h, w, 4))


def ell(w: int, h: int, cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
    ys, xs = np.mgrid[0:h, 0:w]
    return ((xs + 0.5 - cx) / rx) ** 2 + ((ys + 0.5 - cy) / ry) ** 2 <= 1.0


def paint(img: np.ndarray, mask: np.ndarray, base: str, light: str, dark: str, cy: float, ry: float) -> None:
    """Rellena `mask` con tres tonos según la altura (luz arriba, sombra abajo)."""
    ys = np.mgrid[0:img.shape[0], 0:img.shape[1]][0] + 0.5
    t = (ys - (cy - ry)) / max(2.0 * ry, 1e-3)
    col = np.where((t < 0.33)[..., None], hexc(light), np.where((t > 0.72)[..., None], hexc(dark), hexc(base)))
    img[mask] = col[mask]


def outline(img: np.ndarray, factor: float = 0.42) -> np.ndarray:
    """Contorno de 1 px por fuera, del color vecino oscurecido (como los panes)."""
    a = img[..., 3] > 0.5
    out = img.copy()
    h, w = a.shape
    for y in range(h):
        for x in range(w):
            if a[y, x]:
                continue
            for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                yy, xx = y + dy, x + dx
                if 0 <= yy < h and 0 <= xx < w and a[yy, xx]:
                    out[y, x, :3] = img[yy, xx, :3] * factor
                    out[y, x, 3] = 1.0
                    break
    return out


def save(img: np.ndarray, path: str, pad: int = 1) -> None:
    img = outline(np.pad(img, ((pad, pad), (pad, pad), (0, 0))))
    Image.fromarray((img.clip(0, 1) * 255).astype(np.uint8), 'RGBA').save(path)


def px(img: np.ndarray, x: int, y: int, c: str) -> None:
    if 0 <= y < img.shape[0] and 0 <= x < img.shape[1]:
        img[y, x] = hexc(c)


# ------------------------------------------------------------------ Bollería

def croissant() -> np.ndarray:
    w, h = 36, 20
    img = canvas(w, h)
    # Cinco gajos a lo largo de un arco, más gruesos en el centro.
    segs = [(5.5, 13.0, 4.0, 3.6), (11.0, 9.2, 5.2, 5.0), (18.0, 7.6, 6.0, 6.2), (25.0, 9.2, 5.2, 5.0), (30.5, 13.0, 4.0, 3.6)]
    for i, (cx, cy, rx, ry) in enumerate(segs):
        m = ell(w, h, cx, cy, rx, ry)
        paint(img, m, 'd6914a', 'f0bd72', 'a3602a', cy, ry)
        # Separación con el gajo anterior.
        if i > 0:
            pcx = segs[i - 1][0]
            sx = int(round((pcx + cx) / 2 + (1 if i < 3 else -1)))
            for y in range(h):
                if m[y, sx]:
                    img[y, sx, :3] = hexc('8f5222')[:3]
    # Brillo de horno.
    for (x, y) in [(15, 4), (16, 4), (17, 3), (20, 4), (10, 6), (26, 6)]:
        px(img, x, y, 'fbe0a6')
    return img


def cupcake(frost: str, frost_l: str, frost_d: str, wrap: str, wrap_d: str) -> np.ndarray:
    w, h = 22, 28
    img = canvas(w, h)
    # Cápsula: trapecio con pliegues.
    for y in range(17, 28):
        half = 7 + (27 - y) * 0.18
        for x in range(w):
            if abs(x + 0.5 - 11) <= half:
                img[y, x] = hexc(wrap_d if (x % 3 == 0) else wrap)
    # Crema en espiral: tres pisos.
    for (cy, rx, ry) in [(16.0, 10.0, 3.6), (12.0, 8.0, 3.2), (8.5, 5.5, 2.8)]:
        paint(img, ell(w, h, 11, cy, rx, ry), frost, frost_l, frost_d, cy, ry)
    # Cereza con brillo.
    paint(img, ell(w, h, 11, 4.0, 2.6, 2.6), 'd8344a', 'f06a78', '9a1e30', 4.0, 2.6)
    px(img, 10, 3, 'ffd6dc')
    px(img, 12, 0, '5a7a3a')
    px(img, 12, 1, '5a7a3a')
    rng = random.Random(len(frost))
    for _ in range(6):
        x, y = rng.randint(4, 17), rng.randint(9, 16)
        if img[y, x, 3] > 0:
            img[y, x] = hexc(rng.choice(['ffffff', '8fd3c8', 'f7e08a', 'b9a6e6']))
    return img


def donut(glaze: str, glaze_l: str, glaze_d: str) -> np.ndarray:
    w, h = 26, 17
    img = canvas(w, h)
    ring = ell(w, h, 13, 8.5, 12.5, 8.0) & ~ell(w, h, 13, 7.6, 4.0, 2.4)
    paint(img, ring, 'd9a05a', 'ecbe7c', 'a96f33', 8.5, 8.0)
    ys, xs = np.mgrid[0:h, 0:w]
    wave = 10.5 + np.sin(xs * 0.9) * 0.9
    top = ring & (ys < wave)
    paint(img, top, glaze, glaze_l, glaze_d, 6.0, 6.0)
    rng = random.Random(glaze)
    for _ in range(14):
        x, y = rng.randint(2, 23), rng.randint(1, 9)
        if top[y, x]:
            img[y, x] = hexc(rng.choice(['ffffff', 'f7e08a', '8fd3c8', 'e86a8a', '9ec5f0']))
    return img


def palmera() -> np.ndarray:
    w, h = 30, 22
    img = canvas(w, h)
    left = ell(w, h, 9.5, 9.0, 8.5, 8.0)
    right = ell(w, h, 20.5, 9.0, 8.5, 8.0)
    ys, xs = np.mgrid[0:h, 0:w]
    point = (ys > 8) & (np.abs(xs + 0.5 - 15) < (21 - ys) * 1.1)
    shape = left | right | point
    paint(img, shape, 'dba15a', 'f2c983', 'a8692e', 10, 10)
    # Espirales de hojaldre.
    for cx in (9.5, 20.5):
        for r in (2.5, 5.0, 7.0):
            for a in np.linspace(0, 2 * np.pi, int(r * 7), endpoint=False):
                x, y = int(cx + r * np.cos(a)), int(9 + r * 0.92 * np.sin(a))
                if 0 <= y < h and 0 <= x < w and shape[y, x] and (int(a * 3) % 2 == 0):
                    img[y, x, :3] = img[y, x, :3] * 0.8
    # Media palmera bañada en chocolate.
    choc = shape & (ys > 11 + np.sin(xs * 0.7) * 0.8)
    paint(img, choc, '6a3b26', '8c5236', '4a2617', 15, 6)
    px(img, 12, 14, 'a8704f')
    px(img, 19, 15, 'a8704f')
    return img


def muffin() -> np.ndarray:
    w, h = 22, 22
    img = canvas(w, h)
    for y in range(10, 22):
        half = 7.5 + (21 - y) * 0.12
        for x in range(w):
            if abs(x + 0.5 - 11) <= half:
                img[y, x] = hexc('f3ead8' if x % 2 else 'e2d4b8')
    paint(img, ell(w, h, 11, 9.0, 10.0, 7.5) & (np.mgrid[0:h, 0:w][0] < 12), 'd6964a', 'eab868', 'a8662c', 6, 6)
    rng = random.Random(3)
    for _ in range(9):
        x, y = rng.randint(4, 17), rng.randint(3, 9)
        if img[y, x, 3] > 0:
            img[y, x] = hexc('fff6e2')
    return img


def macarons() -> np.ndarray:
    w, h = 18, 26
    img = canvas(w, h)
    colors = [('f4a6c0', 'fbd0de', 'cf7896'), ('a8dcc8', 'd3f0e4', '76b49c'), ('c7b4ec', 'e4d9f8', '9a86c8'), ('f6dd8a', 'fff0bb', 'd2b25a')]
    for i, (b, l, d) in enumerate(colors):
        cy = 22.0 - i * 6.0
        paint(img, ell(w, h, 9, cy + 1.6, 8.0, 2.2), b, l, d, cy + 1.6, 2.2)
        img[int(cy) + 0, 2:16] = hexc('fff8f0')
        paint(img, ell(w, h, 9, cy - 1.2, 8.0, 2.2), b, l, d, cy - 1.2, 2.2)
    return img


def cookie() -> np.ndarray:
    w, h = 17, 13
    img = canvas(w, h)
    paint(img, ell(w, h, 8.5, 6.5, 8.0, 6.0), 'd4a066', 'e8c08a', 'a87442', 6.5, 6.0)
    for (x, y) in [(5, 4), (10, 3), (8, 7), (12, 8), (4, 8), (13, 5)]:
        px(img, x, y, '4a2a1a')
        px(img, x + 1, y, '6a3b26')
    return img


def cake() -> np.ndarray:
    """Tarta de fresa de dos pisos sobre su pie de cristal."""
    w, h = 46, 42
    img = canvas(w, h)
    ys, xs = np.mgrid[0:h, 0:w]
    # Pie y plato.
    stand = (ys >= 35) & (np.abs(xs + 0.5 - 23) < 3)
    img[stand] = hexc('e6f0f4')
    img[(ys >= 40) & (np.abs(xs + 0.5 - 23) < 9)] = hexc('cfdde4')
    plate = ell(w, h, 23, 34.5, 21.5, 2.4)
    paint(img, plate, 'eef6f8', 'ffffff', 'c4d4dc', 34.5, 2.4)
    # Bizcocho: cilindro (rectángulo + tapa elíptica) con capas.
    body = (ys >= 14) & (ys <= 33) & (np.abs(xs + 0.5 - 23) <= 19)
    body |= ell(w, h, 23, 33.0, 19.0, 2.6)
    img[body] = hexc('fbe7ee')
    for y0, c in ((19, 'f3a7bd'), (20, 'e07f9c'), (26, 'f3a7bd'), (27, 'e07f9c')):
        img[(ys == y0) & body] = hexc(c)
    # Sombra lateral para dar volumen.
    img[body & (xs > 37)] = img[body & (xs > 37)] * np.array([0.9, 0.88, 0.9, 1.0])
    img[body & (xs < 8)] = img[body & (xs < 8)] * np.array([0.95, 0.94, 0.95, 1.0])
    top = ell(w, h, 23, 14.0, 19.0, 3.4)
    paint(img, top, 'fff4f7', 'ffffff', 'f2d2dc', 14.0, 3.4)
    # Goterones de nata en el borde.
    for x in range(5, 42, 3):
        drip = 2 + (x * 7) % 4
        img[15:15 + drip, x:x + 2][body[15:15 + drip, x:x + 2]] = hexc('fff4f7')
    # Fresas y rosetones de nata.
    for i, x in enumerate(range(8, 40, 6)):
        cy = 11.5 + (1 if i % 2 else 0)
        paint(img, ell(w, h, x, cy + 1, 2.4, 2.0), 'fffaf2', 'ffffff', 'eadfd4', cy + 1, 2.0)
        paint(img, ell(w, h, x + 2, cy - 1.5, 2.2, 2.4), 'd8344a', 'f06a78', '9a1e30', cy - 1.5, 2.4)
        px(img, x + 2, int(cy) - 4, '5a8a3a')
        px(img, x + 1, int(cy) - 2, 'fbd27a')
    return img


def bun_basket() -> np.ndarray:
    """Cesto de mimbre (frente) para los panecillos del expositor."""
    w, h = 40, 16
    img = canvas(w, h)
    for y in range(h):
        half = 19.5 - y * 0.25
        for x in range(w):
            if abs(x + 0.5 - 20) <= half:
                weave = ((x // 2) + (y // 2)) % 2
                img[y, x] = hexc('c8955a' if weave else 'a87442')
    img[0:2, :] = np.where((img[0:2, :, 3] > 0)[..., None], hexc('e0b27a'), img[0:2, :])
    return img


for name, fn in {
    'croissant': croissant,
    'cupcake_pink': lambda: cupcake('f4a6c0', 'fbd0de', 'cf7896', 'a8dcc8', '86bfa9'),
    'cupcake_mint': lambda: cupcake('a8dcc8', 'd3f0e4', '76b49c', 'f4c6cf', 'dba0ac'),
    'cupcake_lilac': lambda: cupcake('c7b4ec', 'e4d9f8', '9a86c8', 'f6e6a8', 'd8c47a'),
    'donut_pink': lambda: donut('f29ab4', 'fbc8d8', 'cc6f8d'),
    'donut_choc': lambda: donut('6a3b26', '8c5236', '4a2617'),
    'donut_lilac': lambda: donut('c7b4ec', 'e4d9f8', '9a86c8'),
    'palmera': palmera,
    'muffin': muffin,
    'macarons': macarons,
    'cookie': cookie,
    'cake': cake,
    'basket': bun_basket,
}.items():
    save(fn(), SPR + name + '.png')


# ------------------------------------------------------------------ Texturas (32 px/m)

def tex_floor() -> np.ndarray:
    """Baldosas de 0,5 m (16 px) crema y rosa empolvado, con junta."""
    a = np.zeros((64, 64, 4))
    rng = random.Random(7)
    for ty in range(4):
        for tx in range(4):
            base = hexc('f4ebdf') if (tx + ty) % 2 == 0 else hexc('edcdd2')
            tint = 1.0 + rng.uniform(-0.025, 0.025)
            a[ty * 16:(ty + 1) * 16, tx * 16:(tx + 1) * 16] = base * np.array([tint, tint, tint, 1])
    a[::16, :, :3] = hexc('b89a92')[:3]
    a[:, ::16, :3] = hexc('b89a92')[:3]
    return (a * 255).astype(np.uint8)


def tex_wainscot() -> np.ndarray:
    """Friso de lamas verticales (8 px) en rosa pastel."""
    a = np.zeros((64, 64, 4))
    a[...] = hexc('f2c6ce')
    for x in range(0, 64, 8):
        a[:, x, :3] = hexc('c98f9b')[:3]
        a[:, x + 1, :3] = hexc('fbe0e5')[:3]
    rng = random.Random(3)
    for _ in range(40):
        x, y = rng.randint(0, 63), rng.randint(0, 63)
        a[y, x, :3] *= 0.97
    return (a * 255).astype(np.uint8)


def tex_counter() -> np.ndarray:
    """Frente del mostrador: cuarterones en azul pastel con moldura blanca (64 px = 2 m)."""
    a = np.zeros((32, 64, 4))
    a[...] = hexc('b7d4ea')
    for x0 in (3, 35):
        a[4:28, x0:x0 + 26] = hexc('fbf7ef')
        a[6:26, x0 + 2:x0 + 24] = hexc('a6c6df')
        a[7:25, x0 + 3:x0 + 23] = hexc('bad7ec')
        a[6, x0 + 2:x0 + 24] = hexc('8fb0ca')
        a[6:26, x0 + 2] = hexc('8fb0ca')
    return (a * 255).astype(np.uint8)


def save_tex(name: str, rgba: np.ndarray, bevel: float, wear: int, strength: float) -> None:
    done = finish(rgba, bevel, wear, random.Random(name))
    Image.fromarray(done, 'RGBA').save(TEX + name + '.png')
    normal_map(done, strength).save(TEX + name + '_n.png')


def tex_wood_light() -> np.ndarray:
    """Madera clara encalada: tablas horizontales de 8 px con vetas suaves."""
    a = np.zeros((64, 64, 4))
    rng = random.Random(11)
    for row in range(8):
        tone = hexc('ead2b0') * np.array([1 + rng.uniform(-0.03, 0.03)] * 3 + [1])
        a[row * 8:(row + 1) * 8] = tone
        a[row * 8, :, :3] = hexc('c8a47e')[:3]
        for _ in range(5):
            x, y, ln = rng.randint(0, 63), row * 8 + rng.randint(2, 6), rng.randint(5, 14)
            a[y, x:x + ln, :3] *= 0.94
    return (a * 255).astype(np.uint8)


def door_glass() -> Image.Image:
    """Cristal de la puerta: cielo de tarde degradado, la acera de enfrente borrosa y dos reflejos."""
    w, h = 32, 40
    a = np.zeros((h, w, 4))
    for y in range(h):
        t = y / (h - 1)
        a[y] = hexc('cfe4f0') * (1 - t) + hexc('f6dcc0') * t
        a[y, :, 3] = 1.0
    a[26:34, 2:14, :3] = hexc('c9b8a4')[:3]
    a[24:34, 17:30, :3] = hexc('b7cde0')[:3]
    a[34:, :, :3] = hexc('d9c2a8')[:3]
    for k in range(10):
        a[4 + k * 2:6 + k * 2, 6 + k, :3] = np.minimum(a[4 + k * 2:6 + k * 2, 6 + k, :3] + 0.12, 1.0)
        a[8 + k * 2:9 + k * 2, 18 + k, :3] = np.minimum(a[8 + k * 2:9 + k * 2, 18 + k, :3] + 0.08, 1.0)
    return Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8), 'RGBA')


door_glass().save(TEX + 'door_glass.png')
save_tex('wood_light', tex_wood_light(), 0.08, 3, 1.4)
save_tex('floor', tex_floor(), 0.1, 5, 1.8)
save_tex('wainscot', tex_wainscot(), 0.0, 3, 1.2)
save_tex('counter', tex_counter(), 0.0, 3, 1.6)

# Dígitos 3x5 para la pizarra.
DIGITS = {
    '0': ['111', '101', '101', '101', '111'], '1': ['010', '110', '010', '010', '111'],
    '2': ['110', '001', '010', '100', '111'], '3': ['110', '001', '010', '001', '110'],
    '4': ['101', '101', '111', '001', '001'], '5': ['111', '100', '110', '001', '110'],
    '6': ['011', '100', '111', '101', '111'], '7': ['111', '001', '010', '010', '010'],
    '8': ['111', '101', '111', '101', '111'], '9': ['111', '101', '111', '001', '110'],
    ',': ['000', '000', '000', '010', '100'], ' ': ['000', '000', '000', '000', '000'],
}


def chalk_text(img: Image.Image, text: str, x: int, y: int, color: tuple) -> None:
    for ch in text:
        rows = DIGITS[ch]
        for ry, row in enumerate(rows):
            for rx, bit in enumerate(row):
                if bit == '1':
                    img.putpixel((x + rx, y + ry), color)
        x += 4


def menu_board() -> Image.Image:
    """Pizarra con dibujos de los productos y su precio (sin palabras)."""
    w, h = 96, 70
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    a = np.zeros((h, w, 4))
    a[...] = hexc('7a5236')
    a[3:h - 3, 3:w - 3] = hexc('34413b')
    rng = random.Random(5)
    for _ in range(260):
        x, y = rng.randint(4, w - 5), rng.randint(4, h - 5)
        a[y, x, :3] = a[y, x, :3] * 1.12
    a[1, :, :3] = hexc('9a6c48')[:3]
    img = Image.fromarray((a * 255).astype(np.uint8), 'RGBA')
    chalk = (236, 232, 222, 255)
    # Espiga de trigo como cabecera.
    for i in range(9):
        img.putpixel((44 + i, 8), chalk)
    for k in range(4):
        for (dx, dy) in ((0, 0), (1, -1), (0, 1), (1, 2)):
            img.putpixel((45 + k * 2 + dx, 6 + dy), (240, 214, 150, 255))
    items = [('croissant', '1,20'), ('donut_pink', '1,10'), ('cupcake_pink', '1,50'),
             ('palmera', '1,30'), ('muffin', '0,90'), ('cake', '18,00')]
    icon_bread = Image.open('assets/sprites/decor/bread_1.png').convert('RGBA')
    rows = [('bread', '0,80')] + items
    for i, (name, price) in enumerate(rows):
        col, row = i % 2, i // 2
        x0, y0 = 8 + col * 46, 14 + row * 13
        src = icon_bread if name == 'bread' else Image.open(SPR + name + '.png').convert('RGBA')
        icon = src.resize((max(1, src.width * 10 // src.height), 10), Image.NEAREST)
        # Dibujo a tiza: solo la silueta, blanqueada.
        ia = np.asarray(icon).astype(float)
        ia[..., :3] = ia[..., :3] * 0.35 + 255 * 0.6
        img.alpha_composite(Image.fromarray(ia.clip(0, 255).astype(np.uint8), 'RGBA'), (x0, y0))
        for d in range(3):
            img.putpixel((x0 + 17 + d * 2, y0 + 6), (200, 196, 186, 255))
        chalk_text(img, price, x0 + 24, y0 + 3, (247, 226, 150, 255) if name == 'bread' else chalk)
    # Corazón rosa en la esquina.
    for (x, y) in [(86, 60), (88, 60), (85, 61), (86, 61), (87, 61), (88, 61), (89, 61), (86, 62), (87, 62), (88, 62), (87, 63)]:
        img.putpixel((x, y), (240, 150, 175, 255))
    return img


menu_board().save(TEX + 'menu_board.png')


def photo() -> Image.Image:
    """Foto antigua de la fachada (de la tira del autobús) en sepia, con paspartú y marco."""
    strip = Image.open('assets/textures/bus/outside_strip.png').convert('RGB')
    shop = strip.crop((28, 30, 192, 204)).resize((40, 44), Image.BOX)
    g = np.asarray(shop).astype(float) @ np.array([0.3, 0.59, 0.11])
    g = (g - g.min()) / max(g.max() - g.min(), 1) * 0.8 + 0.15
    sep = np.dstack([g * 236, g * 204, g * 160]).clip(0, 255)
    w, h = 52, 56
    a = np.zeros((h, w, 4))
    a[...] = hexc('6e4a30')
    a[2:h - 2, 2:w - 2] = hexc('f4ecdc')
    a[6:50, 6:46, :3] = sep / 255.0
    a[6:50, 6:46, 3] = 1.0
    # Viñeteado.
    ys, xs = np.mgrid[0:44, 0:40]
    v = 1.0 - (((xs - 20) / 22.0) ** 2 + ((ys - 22) / 24.0) ** 2) * 0.35
    a[6:50, 6:46, :3] *= v[..., None]
    return Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8), 'RGBA')


photo().save(TEX + 'photo.png')


def bunting() -> Image.Image:
    """Guirnalda de banderines pastel con su cordel (fondo transparente)."""
    w, h = 160, 18
    a = np.zeros((h, w, 4))
    colors = ['f4a6c0', 'a8dcc8', 'f6dd8a', 'b7d4ea', 'c7b4ec']
    sag = lambda x: 2.0 + 3.0 * np.sin(np.pi * x / w)
    for x in range(w):
        y = int(sag(x))
        a[y, x] = hexc('8a6a5a')
    for i, x0 in enumerate(range(3, w - 10, 13)):
        top = int(sag(x0 + 5)) + 1
        c = hexc(colors[i % len(colors)])
        for yy in range(11):
            half = 5.0 * (1.0 - yy / 11.0)
            for xx in range(11):
                if abs(xx - 5) <= half and top + yy < h:
                    shade = 0.9 if xx > 6 else 1.0
                    a[top + yy, x0 + xx] = c * np.array([shade, shade, shade, 1])
    return Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8), 'RGBA')


bunting().save(TEX + 'bunting.png')


def valance() -> Image.Image:
    """Faldón de toldo a rayas rosa y crema, con ondas abajo (se repite en horizontal)."""
    w, h = 32, 14
    a = np.zeros((h, w, 4))
    for x in range(w):
        c = hexc('f29ab4') if (x // 4) % 2 == 0 else hexc('fbf3ea')
        bottom = 10 + int(round(2.5 * np.sin(np.pi * (x % 8) / 8.0)))
        a[0:bottom, x] = c
        a[0:bottom, x, :3] *= 1.0 if (x % 4) else 0.92
        a[bottom - 1, x, :3] *= 0.8
    a[0:2, :, :3] = hexc('d8708e')[:3]
    return Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8), 'RGBA')


valance().save(TEX + 'valance.png')

# La acera de enfrente, tal como se ve por el escaparate (casas azul y de ladrillo).
strip = Image.open('assets/textures/bus/outside_strip.png').convert('RGBA')
strip.crop((205, 0, 615, 220)).save(TEX + 'outside.png')

# Icono de inventario: la barra de pan, ampliada sin suavizado y centrada en 128x128.
bread = Image.open('assets/sprites/decor/bread_1.png').convert('RGBA')
big = bread.resize((bread.width * 26 // 10, bread.height * 26 // 10), Image.NEAREST)
icon = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
icon.alpha_composite(big, ((128 - big.width) // 2, (128 - big.height) // 2))
icon.save('assets/ui/items/icon_bread.png')
print('ok')
