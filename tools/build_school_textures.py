"""Texturas pixel art del pasillo del instituto (res://assets/textures/school/).
Uso: python tools/build_school_textures.py   (40 px por metro: texel_size = 0.025)"""
import random
from PIL import Image, ImageDraw, ImageFont

OUT = "assets/textures/school/"
INK = (31, 34, 51, 255)
FONT = {}


def font(size, bold=True):
    k = (size, bold)
    if k not in FONT:
        FONT[k] = ImageFont.truetype("C:/Windows/Fonts/consolab.ttf" if bold else "C:/Windows/Fonts/consola.ttf", size)
    return FONT[k]


def new(w, h, c=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), c)


def hexc(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def shade(c, k):
    return (max(0, min(255, int(c[0] * k))), max(0, min(255, int(c[1] * k))), max(0, min(255, int(c[2] * k))), c[3] if len(c) > 3 else 255)


def rect(im, x0, y0, x1, y1, c):
    ImageDraw.Draw(im).rectangle([x0, y0, x1 - 1, y1 - 1], fill=c)


def outline(im, x0, y0, x1, y1, c=INK):
    ImageDraw.Draw(im).rectangle([x0, y0, x1 - 1, y1 - 1], outline=c)


def text(im, x, y, s, c=INK, size=8, bold=True, center_w=None):
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    f = font(size, bold)
    if center_w is not None:
        w = d.textlength(s, font=f)
        x = x + (center_w - w) / 2
    d.text((round(x), y), s, font=f, fill=c)


def noise(im, rng, amt=10, box=None, p=0.5):
    px = im.load()
    x0, y0, x1, y1 = box or (0, 0, im.width, im.height)
    for y in range(y0, y1):
        for x in range(x0, x1):
            if px[x, y][3] and rng.random() < p:
                d = rng.randint(-amt, amt)
                c = px[x, y]
                px[x, y] = (max(0, min(255, c[0] + d)), max(0, min(255, c[1] + d)), max(0, min(255, c[2] + d)), c[3])


def save(im, name):
    im.save(OUT + name + ".png")


# ------------------------------------------------------------------ suelo y paredes




# ------------------------------------------------------------------ puertas









import math
import zlib
import numpy as np


def normal_from(im, name, strength=1.6):
    """Mapa de normales a partir de la luminancia (relieve de juntas, rozaduras...)."""
    a = np.asarray(im.convert("L"), dtype=np.float32) / 255.0
    gx = (np.roll(a, -1, 1) - np.roll(a, 1, 1)) * strength * 2.0
    gy = (np.roll(a, -1, 0) - np.roll(a, 1, 0)) * strength * 2.0
    n = np.dstack([-gx, -gy, np.ones_like(a)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    out = ((n * 0.5 + 0.5) * 255).astype(np.uint8)
    Image.fromarray(out, "RGB").save(OUT + name + "_n.png")


def blotch(im, rng, amt=9, cell=16):
    """Manchas suaves de pintura/suciedad de baja frecuencia (teselable)."""
    w, h = im.size
    gw, gh = max(2, w // cell), max(2, h // cell)
    g = np.array([[rng.uniform(-amt, amt) for _ in range(gw)] for _ in range(gh)], dtype=np.float32)
    big = np.asarray(Image.fromarray(((g + 128).clip(0, 255)).astype(np.uint8)).resize((w, h), Image.BICUBIC), dtype=np.float32) - 128
    px = np.asarray(im).astype(np.float32)
    px[..., :3] += big[..., None]
    im.paste(Image.fromarray(px.clip(0, 255).astype(np.uint8), "RGBA"))


def floor():
    rng = random.Random(1)
    S, T = 128, 16
    im = new(S, S)
    d = ImageDraw.Draw(im)
    pal = [hexc("e3ddc6"), hexc("cfd6bf"), hexc("d9d2b9"), hexc("c6cdb6")]
    for ty in range(S // T):
        for tx in range(S // T):
            base = pal[(tx + ty) % 2 + (2 if (tx * 3 + ty * 5) % 7 == 0 else 0)]
            k = rng.uniform(0.95, 1.04)
            c = shade(base, k)
            rect(im, tx * T, ty * T, tx * T + T, ty * T + T, c)
            # Bisel: luz arriba-izquierda, sombra abajo-derecha, junta oscura.
            rect(im, tx * T + 1, ty * T + 1, tx * T + T - 1, ty * T + 2, shade(c, 1.1))
            rect(im, tx * T + 1, ty * T + 1, tx * T + 2, ty * T + T - 1, shade(c, 1.07))
            rect(im, tx * T + 1, ty * T + T - 2, tx * T + T - 1, ty * T + T - 1, shade(c, 0.88))
            rect(im, tx * T + T - 2, ty * T + 1, tx * T + T - 1, ty * T + T - 1, shade(c, 0.9))
            rect(im, tx * T, ty * T, tx * T + T, ty * T + 1, shade(c, 0.62))
            rect(im, tx * T, ty * T, tx * T + 1, ty * T + T, shade(c, 0.62))
            if (tx + ty) % 2 == 0:  # Greca interior de las baldosas claras.
                outline(im, tx * T + 4, ty * T + 4, tx * T + T - 4, ty * T + T - 4, shade(c, 0.93))
    # Terrazo: motas de colores.
    chips = [hexc("a8a290"), hexc("f2ede0"), hexc("b9b196"), hexc("8d9a8a"), hexc("c4a98a")]
    px = im.load()
    for _ in range(300):
        x, y = rng.randrange(S), rng.randrange(S)
        px[x, y] = rng.choice(chips)
        if rng.random() < 0.3:
            px[(x + 1) % S, y] = px[x, y]
    blotch(im, rng, 7, 24)
    d = ImageDraw.Draw(im)
    for _ in range(16):  # Rozaduras de suelas y marcas de ruedas.
        x, y = rng.randint(2, S - 12), rng.randint(2, S - 4)
        c = hexc("8f8a79") if rng.random() < 0.6 else hexc("a79a7a")
        d.line([x, y, x + rng.randint(3, 9), y + rng.randint(-2, 2)], fill=c)
    for _ in range(5):  # Manchas redondas (café, zumo).
        x, y = rng.randint(6, S - 8), rng.randint(6, S - 8)
        r = rng.randint(2, 4)
        d.ellipse([x - r, y - r, x + r, y + r], fill=hexc("b7aa8a"))
        d.ellipse([x - r + 1, y - r + 1, x + r - 1, y + r - 1], fill=hexc("c6b998"))
    for _ in range(4):  # Chicles pisados.
        x, y = rng.randint(4, S - 6), rng.randint(4, S - 6)
        d.ellipse([x, y, x + 2, y + 1], fill=hexc("6d6a60"))
    save(im, "floor")
    normal_from(im, "floor", 1.8)


def wall():
    rng = random.Random(2)
    im = new(64, 64, hexc("efe3c4"))
    noise(im, rng, 5, p=0.35)
    blotch(im, rng, 6, 16)
    d = ImageDraw.Draw(im)
    for _ in range(10):  # Roces y arañazos de la pared.
        x, y = rng.randint(1, 58), rng.randint(1, 62)
        d.line([x, y, x + rng.randint(2, 5), y + rng.randint(-1, 1)], fill=hexc("d6c8a4"))
    for _ in range(3):  # Grietas finas.
        x, y = rng.randint(4, 58), rng.randint(2, 40)
        for _k in range(rng.randint(5, 9)):
            d.point((x, y), fill=hexc("b8a982"))
            x += rng.randint(-1, 1); y += 1
    save(im, "wall_upper")
    normal_from(im, "wall_upper", 0.9)
    # Zócalo de azulejo brillante 8x8 (0.25 m) con biseles y juntas.
    S = 64
    im = new(S, S)
    base = hexc("3f8f8a")
    for ty in range(8):
        for tx in range(8):
            c = shade(base, rng.uniform(0.9, 1.1))
            x0, y0 = tx * 8, ty * 8
            rect(im, x0, y0, x0 + 8, y0 + 8, c)
            rect(im, x0 + 1, y0 + 1, x0 + 7, y0 + 2, shade(c, 1.3))
            rect(im, x0 + 1, y0 + 1, x0 + 2, y0 + 7, shade(c, 1.18))
            rect(im, x0 + 1, y0 + 6, x0 + 7, y0 + 7, shade(c, 0.8))
            rect(im, x0 + 6, y0 + 1, x0 + 7, y0 + 7, shade(c, 0.85))
            rect(im, x0, y0, x0 + 8, y0 + 1, hexc("cfe0dc"))
            rect(im, x0, y0, x0 + 1, y0 + 8, hexc("cfe0dc"))
            if rng.random() < 0.12:
                rect(im, x0 + 2, y0 + 3, x0 + 6, y0 + 5, shade(c, 1.2))
    for _ in range(30):  # Roces de escobas y zapatos.
        x, y = rng.randint(0, S - 4), rng.randint(0, S - 1)
        ImageDraw.Draw(im).line([x, y, x + 3, y], fill=hexc("2f6f6a"))
    save(im, "wainscot")
    normal_from(im, "wainscot", 2.0)
    # Techo: placas acústicas perforadas de 0,5 m.
    S = 64
    im = new(S, S, hexc("d9d6cc"))
    for t in range(2):
        for u in range(2):
            x0, y0 = t * 32, u * 32
            c = shade(hexc("d9d6cc"), rng.uniform(0.95, 1.03))
            rect(im, x0, y0, x0 + 32, y0 + 32, c)
            for gy in range(y0 + 4, y0 + 30, 3):
                for gx in range(x0 + 3 + (gy // 3) % 2 * 1, x0 + 30, 3):
                    ImageDraw.Draw(im).point((gx, gy), fill=hexc("a39f93"))
            rect(im, x0, y0, x0 + 32, y0 + 1, hexc("8d897d"))
            rect(im, x0, y0, x0 + 1, y0 + 32, hexc("8d897d"))
    d = ImageDraw.Draw(im)
    d.ellipse([40, 8, 50, 16], fill=hexc("cdc3a6"))
    save(im, "ceiling")
    normal_from(im, "ceiling", 1.4)


# ------------------------------------------------------------------ puertas (solo hoja: marco y relieve van en 3D)
def door(name, color, lit=True, w=36, h=80):
    rng = random.Random(zlib.crc32(name.encode()) % 997)
    im = new(w, h, shade(color, 1.0))
    em = new(w, h, (0, 0, 0, 255))
    for x in range(w):  # Veta vertical de la madera/lacado.
        if rng.random() < 0.35:
            rect(im, x, 0, x + 1, h, shade(color, rng.choice([0.94, 1.05])))
    noise(im, rng, 5, p=0.3)
    rect(im, 0, 0, w, 1, shade(color, 1.2)); rect(im, 0, 0, 1, h, shade(color, 1.12))
    rect(im, w - 1, 0, w, h, shade(color, 0.75))
    # Cristal con la luz del aula.
    gx0, gy0, gx1, gy1 = 8, 12, 28, 36
    for y in range(gy0, gy1):
        t = (y - gy0) / (gy1 - gy0)
        c = (int(250 - 40 * t), int(236 - 30 * t), int(180 - 40 * t), 255) if lit else (int(58 + 30 * t), int(76 + 22 * t), int(104 + 14 * t), 255)
        rect(im, gx0, y, gx1, y + 1, c)
        if lit:
            rect(em, gx0, y, gx1, y + 1, (int(c[0] * 0.8), int(c[1] * 0.7), int(c[2] * 0.5), 255))
    if lit:  # Siluetas de alumnos dentro del aula.
        for sx in (gx0 + 3, gx0 + 12):
            rect(im, sx, gy1 - 8, sx + 5, gy1, hexc("8b6f55"))
            rect(im, sx + 1, gy1 - 11, sx + 4, gy1 - 8, hexc("d9b48f"))
    else:   # Reflejo diagonal en el cristal apagado.
        ImageDraw.Draw(im).line([gx0 + 3, gy1 - 2, gx0 + 12, gy0 + 2], fill=hexc("8aa3bd"))
    # Zona baja: roces de patadas.
    for _ in range(6):
        x, y = rng.randint(3, w - 8), rng.randint(60, 78)
        ImageDraw.Draw(im).line([x, y, x + rng.randint(2, 5), y], fill=shade(color, 0.72))
    save(im, name)
    save(em, name + "_lit")


def note(name, lines, tilt_color=None, w=24, h=14, paper="fffbe8"):
    """Hoja pegada a la puerta (sobre el panel en relieve)."""
    im = new(w, h)
    rect(im, 0, 0, w, h, hexc("b8b08a"))
    rect(im, 1, 1, w - 1, h - 1, hexc(paper))
    rect(im, w // 2 - 1, 0, w // 2 + 1, 2, hexc("d03a3a"))
    for i, ln in enumerate(lines):
        text(im, 1, 1 + i * 5, ln, tilt_color if (i == 0 and tilt_color) else INK, 5, bold=(i == 0), center_w=w - 2)
    save(im, name)


def plate(name, label, w=44, h=8, bg="1e3a5f", fg="fff4cf", size=7):
    im = new(w, h)
    rect(im, 0, 0, w, h, INK)
    rect(im, 1, 1, w - 1, h - 1, hexc(bg))
    rect(im, 1, 1, w - 1, 2, shade(hexc(bg), 1.4))
    text(im, 0, -1, label, hexc(fg), size, center_w=w)
    save(im, name)


def big_door():
    w, h = 88, 88
    im = new(w, h)
    em = new(w, h, (0, 0, 0, 255))
    col = hexc("a45d3a")
    rng = random.Random(4)
    for x in range(w):
        rect(im, x, 0, x + 1, h, shade(col, rng.choice([0.95, 1.0, 1.0, 1.06])))
    noise(im, rng, 4, p=0.3)
    for k in range(2):
        x0 = 6 + k * 44 - (0 if k == 0 else 0)
        lx = k * 44
        rect(im, lx, 0, lx + 1, h, shade(col, 1.15))
        rect(im, lx + 43, 0, lx + 44, h, shade(col, 0.78))
        gx = 8 + k * 44
        ImageDraw.Draw(im).rectangle([gx, 12, gx + 27, 40], fill=INK)
        for y in range(12, 41):
            t = (y - 12) / 28
            c = (int(255 - 30 * t), int(240 - 40 * t), int(190 - 40 * t), 255)
            rect(im, gx, y, gx + 28, y + 1, c)
            rect(em, gx, y, gx + 28, y + 1, (int(c[0] * .85), int(c[1] * .75), int(c[2] * .5), 255))
        rect(im, gx + 3, 16, gx + 25, 28, hexc("2f5d4a"))                 # Pizarra al fondo
        text(im, gx + 2, 14, "x²+y²", hexc("f4f4f4"), 6, bold=False)
        text(im, gx + 4, 21, "= ???", hexc("f4d84d"), 5, bold=False)
    save(im, "door_math")
    save(em, "door_math_lit")


def window(name="window"):
    w, h = 60, 64
    im = new(w, h)
    em = new(w, h, (0, 0, 0, 255))
    for y in range(0, h):
        t = y / h
        c = (int(255 - 20 * t), int(196 + 30 * t), int(140 + 90 * t), 255)  # Cielo de amanecer
        rect(im, 0, y, w, y + 1, c)
        rect(em, 0, y, w, y + 1, (int(c[0] * .9), int(c[1] * .85), int(c[2] * .75), 255))
    d = ImageDraw.Draw(im)
    d.ellipse([40, 6, 52, 18], fill=hexc("fff1b0"))                          # Sol
    for cx, cy, r in [(14, 44, 9), (24, 48, 11), (44, 46, 10), (34, 40, 8)]:   # Copas de árboles
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=hexc("5a8a4a"))
        d.ellipse([cx - r + 2, cy - r + 1, cx + r - 3, cy], fill=hexc("6fa35a"))
    rect(im, 0, 54, w, h, hexc("7a8a6a"))
    for x in range(0, w, 4):  # Valla del patio
        rect(im, x, 50, x + 1, 56, hexc("c9c2a8"))
    save(im, name)
    save(em, name + "_lit")


def bulletin(name, seed, title, notes):
    rng = random.Random(seed)
    w, h = 72, 48
    im = new(w, h)
    rect(im, 0, 0, w, h, hexc("6b4a2f"))
    rect(im, 2, 2, w - 2, h - 2, hexc("c79a62"))
    noise(im, rng, 12, box=(2, 2, w - 2, h - 2), p=0.5)
    text(im, 2, 1, title, INK, 7, center_w=w - 4)
    cols = [hexc("fffbe8"), hexc("ffe27a"), hexc("ffb3c7"), hexc("a8e0ff"), hexc("c6f0a0")]
    pos = [(5, 12), (27, 12), (49, 12), (6, 29), (28, 29), (50, 29)]
    for i, (x, y) in enumerate(pos):
        c = cols[(i + seed) % len(cols)]
        rect(im, x, y, x + 18, y + 14, c)
        outline(im, x, y, x + 18, y + 14, shade(c, 0.7))
        rect(im, x + 8, y - 1, x + 10, y + 1, hexc("d03a3a"))
        if i < len(notes):
            for j, ln in enumerate(notes[i]):
                text(im, x + 1, y + 1 + j * 5, ln, INK, 5, bold=False)
    save(im, name)


def poster(name, w, h, bg, title, lines, accent, art=None, seed=0):
    rng = random.Random(seed)
    im = new(w, h)
    rect(im, 0, 0, w, h, shade(bg, 0.6))
    rect(im, 1, 1, w - 1, h - 1, bg)
    noise(im, rng, 5, p=0.3)
    rect(im, 2, 2, w - 2, 12, accent)
    text(im, 2, 1, title, hexc("ffffff"), 7, center_w=w - 4)
    y = 14
    if art:
        art(im, w, h)
        y = h - 6 * len(lines) - 4
    for ln in lines:
        text(im, 3, y, ln, INK, 6, bold=False)
        y += 6
    rect(im, w // 2 - 1, -1, w // 2 + 1, 1, hexc("d03a3a"))
    save(im, name)


def art_runner(im, w, h):
    d = ImageDraw.Draw(im)
    cx = w // 2
    d.ellipse([cx - 4, 18, cx + 3, 25], fill=INK)
    d.line([cx, 25, cx, 38], fill=INK, width=2)
    d.line([cx, 28, cx - 7, 32], fill=INK, width=2); d.line([cx, 28, cx + 7, 24], fill=INK, width=2)
    d.line([cx, 38, cx - 8, 46], fill=INK, width=2); d.line([cx, 38, cx + 7, 48], fill=INK, width=2)
    d.ellipse([cx - 16, 14, cx + 16, 50], outline=hexc("d03a3a"), width=2)
    d.line([cx - 11, 40, cx + 11, 20], fill=hexc("d03a3a"), width=2)


def art_pen(im, w, h):
    d = ImageDraw.Draw(im)
    d.rectangle([w // 2 - 2, 16, w // 2 + 1, 38], fill=hexc("2f6fd0"), outline=INK)
    d.polygon([(w // 2 - 2, 38), (w // 2 + 1, 38), (w // 2 - 1, 43)], fill=INK)
    d.rectangle([w // 2 - 2, 14, w // 2 + 1, 16], fill=hexc("c0c8d4"))
    text(im, 3, 46, "HELP!", hexc("d03a3a"), 7, center_w=w - 6)


def art_cat(im, w, h):
    d = ImageDraw.Draw(im)
    cx = w // 2
    d.ellipse([cx - 9, 24, cx + 9, 42], fill=hexc("e08a3a"), outline=INK)
    d.polygon([(cx - 9, 28), (cx - 6, 20), (cx - 2, 26)], fill=hexc("e08a3a"), outline=INK)
    d.polygon([(cx + 9, 28), (cx + 6, 20), (cx + 2, 26)], fill=hexc("e08a3a"), outline=INK)
    d.rectangle([cx - 5, 31, cx - 3, 33], fill=INK); d.rectangle([cx + 3, 31, cx + 5, 33], fill=INK)
    d.line([cx - 2, 36, cx + 2, 36], fill=INK)
    d.line([cx - 10, 16, cx + 10, 16], fill=INK, width=2)           # Rama de la que cuelga
    d.line([cx - 7, 16, cx - 7, 26], fill=hexc("e08a3a"), width=2); d.line([cx + 7, 16, cx + 7, 26], fill=hexc("e08a3a"), width=2)


def art_clock(im, w, h):
    pass


def clock():
    w = 28
    im = new(w, w)
    d = ImageDraw.Draw(im)
    d.ellipse([0, 0, w - 1, w - 1], fill=INK)
    d.ellipse([2, 2, w - 3, w - 3], fill=hexc("f4efe0"))
    for k in range(12):
        import math
        a = k / 12 * 2 * math.pi
        d.line([14 + 9 * math.sin(a), 14 - 9 * math.cos(a), 14 + 11 * math.sin(a), 14 - 11 * math.cos(a)], fill=INK)
    d.line([14, 14, 14 + 6, 14 - 1], fill=INK, width=2)   # 3 y cuarto: «8:15 eterno»
    d.line([14, 14, 14, 14 - 10], fill=hexc("c0392b"), width=1)
    rect(im, 13, 13, 16, 16, INK)
    save(im, "clock")


def trophy():
    w, h = 64, 52
    im = new(w, h)
    em = new(w, h, (0, 0, 0, 255))
    rect(im, 0, 0, w, h, hexc("5c3d26"))
    rect(im, 3, 3, w - 3, h - 3, hexc("2b3a4a"))
    for y in range(3, h - 3):
        rect(im, 3, y, w - 3, y + 1, (int(52 + 20 * (1 - y / h)), int(72 + 24 * (1 - y / h)), int(90 + 26 * (1 - y / h)), 255))
    rect(im, 3, 20, w - 3, 22, hexc("a9855c")); rect(im, 3, 38, w - 3, 40, hexc("a9855c"))
    d = ImageDraw.Draw(im)
    gold, gold2 = hexc("f2c94c"), hexc("b88a1e")
    d.polygon([(10, 8), (22, 8), (20, 16), (12, 16)], fill=gold, outline=gold2); d.rectangle([14, 16, 18, 19], fill=gold2)
    d.polygon([(30, 12), (40, 12), (38, 19), (32, 19)], fill=hexc("d8dde6"), outline=hexc("8a93a6"))
    d.ellipse([46, 8, 56, 18], fill=gold, outline=gold2)
    d.rectangle([8, 28, 16, 36], fill=hexc("c0392b"), outline=INK)  # Un «trofeo» de cartón
    text(im, 6, 26, "CHESS", hexc("fff4cf"), 5, bold=False)
    d.polygon([(30, 28), (42, 28), (40, 36), (32, 36)], fill=gold, outline=gold2)
    text(im, 5, 41, "BEST ATTENDANCE: JANITOR", hexc("fff4cf"), 5, bold=False)
    rect(im, 44, 44, 60, 48, hexc("fff4cf"))
    text(im, 44, 42, "1998", INK, 5)
    rect(im, 3, 3, 8, 24, (255, 255, 255, 40))
    save(im, "trophy")
    save(em, "trophy_lit")






def extinguisher():
    w, h = 24, 44
    im = new(w, h)
    rect(im, 0, 0, w, h, hexc("c0392b")); outline(im, 0, 0, w, h)
    rect(im, 2, 2, w - 2, h - 2, hexc("f4efe0")); outline(im, 2, 2, w - 2, h - 2, hexc("8a93a6"))
    d = ImageDraw.Draw(im)
    d.rectangle([8, 16, 15, 38], fill=hexc("d03a3a"), outline=INK)
    d.rectangle([9, 10, 14, 16], fill=hexc("2a2f3a"))
    d.line([14, 12, 19, 18], fill=INK, width=1)
    rect(im, 3, 3, 21, 9, hexc("c0392b"))
    text(im, 3, 2, "FIRE", hexc("ffffff"), 5, center_w=18)
    save(im, "extinguisher")
    # Cartel
    w, h = 54, 22
    im = new(w, h)
    rect(im, 0, 0, w, h, hexc("c0392b")); outline(im, 0, 0, w, h)
    rect(im, 2, 2, w - 2, h - 2, hexc("f4efe0"))
    text(im, 3, 3, "IN CASE OF EXAM:", hexc("c0392b"), 5, center_w=w - 6)
    text(im, 3, 9, "break the glass", INK, 5, bold=False, center_w=w - 6)
    text(im, 3, 14, "and run", INK, 5, bold=False, center_w=w - 6)
    save(im, "sign_exam")


def lostfound():
    w, h = 44, 36
    im = new(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 8, 41, 34], fill=hexc("b0804e"), outline=INK)
    d.rectangle([3, 9, 8, 33], fill=hexc("c99762"))
    d.rectangle([4, 10, 39, 12], fill=hexc("8e6338"))
    # Objetos que asoman.
    d.rectangle([10, 3, 13, 9], fill=hexc("2f6fd0"), outline=INK)        # bolígrafo
    d.ellipse([18, 2, 30, 10], fill=hexc("e8a0b8"), outline=INK)           # gorro
    d.rectangle([32, 4, 38, 10], fill=hexc("f2f0e6"), outline=hexc("a49c84"))  # calcetín
    rect(im, 8, 18, 36, 30, hexc("fffbe8"))
    outline(im, 8, 18, 36, 30, hexc("b8b08a"))
    text(im, 8, 17, "LOST &", INK, 5, center_w=28); text(im, 8, 22, "FOUND", INK, 5, center_w=28)
    text(im, 8, 27, "(forever)", hexc("c0392b"), 4, bold=False, center_w=28)
    save(im, "lostfound")


def doormat():
    w, h = 64, 28
    im = new(w, h)
    rect(im, 0, 0, w, h, INK)
    rect(im, 1, 1, w - 1, h - 1, hexc("8b3a3a"))
    for x in range(2, w - 2, 3):
        rect(im, x, 2, x + 1, h - 2, hexc("a64d4d"))
    rect(im, 4, 4, w - 4, h - 4, hexc("5c2a2a"))
    text(im, 4, 3, "WELCOME", hexc("f4efe0"), 8, center_w=w - 8)
    text(im, 4, 14, "(not really)", hexc("e6c9a0"), 6, bold=False, center_w=w - 8)
    save(im, "doormat")


def sign_hang(name, lines, color, w=64, h=22):
    im = new(w, h)
    rect(im, 0, 0, w, h, INK)
    rect(im, 1, 1, w - 1, h - 1, color)
    for i, ln in enumerate(lines):
        text(im, 2, 2 + i * 7, ln, hexc("fff4cf"), 6, center_w=w - 4)
    save(im, name)


def wet_floor():
    w, h = 22, 32
    im = new(w, h)
    d = ImageDraw.Draw(im)
    d.polygon([(11, 1), (21, 31), (1, 31)], fill=hexc("ffd84d"), outline=INK)
    d.polygon([(11, 9), (17, 29), (5, 29)], fill=hexc("fff1a0"))
    text(im, 4, 14, "WET!", hexc("c0392b"), 5)
    text(im, 3, 21, "floor", INK, 4, bold=False)
    text(im, 3, 26, "(I think)", INK, 4, bold=False)
    save(im, "wet_floor")




def banner():
    w, h = 120, 20
    im = new(w, h)
    rect(im, 0, 0, w, h, INK)
    rect(im, 1, 1, w - 1, h - 1, hexc("2f5d9e"))
    text(im, 1, 0, "HARMONY HIGH SCHOOL", hexc("fff4cf"), 9, center_w=w - 2)
    text(im, 1, 10, "Where learning happens (in theory)", hexc("ffd84d"), 6, bold=False, center_w=w - 2)
    save(im, "banner")


def rays():
    w, h = 48, 96
    im = new(w, h)
    px = im.load()
    for y in range(h):
        for x in range(w):
            a = max(0.0, 1.0 - abs((x - 24) / 24.0)) ** 1.4 * (1.0 - y / h * 0.75)
            px[x, y] = (255, 230, 170, int(a * 120))
    save(im, "light_shaft")


def main():
    floor(); wall(); big_door(); window(); extinguisher(); banner(); rays()
    door("door_1a", hexc("5c9a7a")); door("door_2b", hexc("5c7a9a")); door("door_3a", hexc("9a7a5c"))
    door("door_staff", hexc("7a5c9a"), lit=False); door("door_library", hexc("8a5a3a"))
    plate("plate_1a", "ROOM 1A"); plate("plate_2b", "ROOM 2B"); plate("plate_3a", "ROOM 3A")
    plate("plate_staff", "STAFF ROOM", bg="4a2f6a"); plate("plate_library", "LIBRARY", bg="5a3a1f")
    plate("plate_stairs", "UPSTAIRS >>", w=64, h=10, bg="2f5d9e", fg="fff4cf", size=8)
    plate("plate_math", "ROOM 3B  -  MATH", w=96, h=12, bg="1e3a5f", fg="ffd84d", size=9)
    note("note_1a", ["Today: exam", "on whatever"])
    note("note_2b", ["Silence:", "sleeping", "in progress"], h=17)
    note("note_staff", ["DO NOT", "DISTURB", "There's coffee.", "And grudges."], tilt_color=hexc("c0392b"), w=34, h=22, paper="fff2a8")
    note("note_library", ["SHHH", "No loud", "breathing"], tilt_color=hexc("c0392b"), h=17)
    bulletin("board_a", 3, "NOTICE BOARD", [["For sale:", "math book", "(unused)"], ["Chess", "club: 2", "members"], ["Lost: my", "dignity", "Room 3A"], ["Looking", "for group", "partner"], ["Canteen:", "mash", "surprise"], ["Class rep", "quits", "again"]])
    bulletin("board_b", 7, "NOTICES", [["Trip:", "museum (2)", "pay now"], ["No paper", "planes", "please"], ["Cat seen", "in the", "yard"], ["Nap", "tutoring", "available"], ["Locker", "12 smells", "WEIRD"], ["Class", "photo: do", "not smile!"]])
    poster("poster_cat", 36, 56, hexc("ffd9a8"), "CHEER UP", ["Hang in", "there, not", "long left"], hexc("e08a3a"), art_cat, 7)
    poster("poster_food", 36, 52, hexc("e8f0d0"), "CANTEEN", ["Today: mash", "Tomorrow: mash", "Friday:", "SURPRISE!", "(it is mash)"], hexc("5a8a4a"), None, 8)
    poster("poster_chess", 32, 44, hexc("d8e4f4"), "CHESS", ["Club with", "2 members.", "One is the", "janitor."], hexc("3a79b8"), None, 9)
    sign_hang("sign_quiet", ["QUIET:", "studying", "(or faking)"], hexc("2f5d9e"), 48, 24)
    sign_hang("sign_math_hint", ["MATH ROOM", "straight on", "good luck..."], hexc("8a3a3a"), 48, 24)


if __name__ == "__main__":
    main()


def sun_patch():
    w, h = 56, 72
    im = new(w, h)
    px = im.load()
    panes = [(4, 4, 26, 32), (30, 4, 52, 32), (4, 36, 26, 68), (30, 36, 52, 68)]
    for x in range(w):
        for y in range(h):
            a = 0.0
            for x0, y0, x1, y1 in panes:
                dx = min(x - x0, x1 - x) / 4.0
                dy = min(y - y0, y1 - y) / 4.0
                a = max(a, max(0.0, min(1.0, min(dx, dy))))
            px[x, y] = (255, 214, 150, int(a * 255))
    save(im, "sun_patch")


def blade(name, label, color, w=30):
    h = 16
    im = new(w, h)
    rect(im, 0, 0, w, h, INK)
    rect(im, 1, 1, w - 1, h - 1, color)
    rect(im, 1, 1, w - 1, 3, shade(color, 1.2))
    text(im, 0, 1, label, hexc("fff4cf"), 9, center_w=w)
    save(im, name)


def extras():
    sun_patch()
    blade("blade_1a", "1A", hexc("2f7a5a")); blade("blade_2b", "2B", hexc("2f5d9e"))
    blade("blade_3a", "3A", hexc("8a5a3a")); blade("blade_staff", "STAFF", hexc("6a4a8a"), 34)
    blade("blade_lib", "LIBRARY", hexc("7a4a2a"), 44)


if __name__ == "__main__":
    extras()
