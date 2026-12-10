"""Texturas pixel art de la calle de casa (res://assets/textures/street/v2/), 32 px por metro.
Uso: python tools/build_street_textures.py"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = "assets/textures/street/v2/"
S = 128  # 4 m


def hexc(s):
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), 255)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


def new(w, h, c=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), c)


def rect(im, x0, y0, x1, y1, c):
    ImageDraw.Draw(im).rectangle([x0, y0, x1 - 1, y1 - 1], fill=c)


def blotch(im, rng, amt, cell):
    w, h = im.size
    g = np.array([[rng.uniform(-amt, amt) for _ in range(w // cell)] for _ in range(h // cell)])
    g = np.tile(g, (3, 3))
    big = Image.fromarray((g + 128).clip(0, 255).astype(np.uint8)).resize((w * 3, h * 3), Image.BICUBIC)
    big = np.asarray(big, dtype=np.float32)[h:2 * h, w:2 * w] - 128
    px = np.asarray(im).astype(np.float32)
    px[..., :3] += big[..., None]
    im.paste(Image.fromarray(px.clip(0, 255).astype(np.uint8), "RGBA"))


def grain(im, rng, amt, p):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if rng.random() < p:
                d = rng.randint(-amt, amt)
                c = px[x, y]
                px[x, y] = tuple(max(0, min(255, v + d)) for v in c[:3]) + (c[3],)


def normal(height, name, strength):
    a = np.asarray(height.convert("L"), dtype=np.float32) / 255.0
    gx = (np.roll(a, -1, 1) - np.roll(a, 1, 1)) * strength
    gy = (np.roll(a, -1, 0) - np.roll(a, 1, 0)) * strength
    n = np.dstack([-gx, gy, np.ones_like(a)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8), "RGB").save(OUT + name + "_n.png")


def save(im, name, strength=0.0):
    im.save(OUT + name + ".png")
    if strength:
        normal(im, name, strength)


def plaster(name, base, seed):
    rng = random.Random(seed)
    im = new(S, S, hexc(base))
    blotch(im, rng, 11, 16)
    grain(im, rng, 9, 0.4)
    d = ImageDraw.Draw(im)
    c = hexc(base)
    for _ in range(18):  # Desconchones y grietas finas.
        x, y = rng.randrange(4, S - 8), rng.randrange(4, S - 8)
        pts = [(x, y)]
        for _ in range(rng.randint(2, 5)):
            x, y = x + rng.randint(-1, 2), y + rng.randint(1, 2)
            pts.append((x, y))
        d.line(pts, fill=shade(c, 0.82))
        d.line([(a + 1, b) for a, b in pts], fill=shade(c, 1.08))
    save(im, name, 1.4)


def brick():
    rng = random.Random(7)
    im = new(S, S, hexc("d9c8ae"))
    cols = ["b0573f", "bd6246", "a24c39", "c27050", "96463a"]
    for row in range(S // 8):
        off = 8 if row % 2 else 0
        for i in range(S // 16):
            x = i * 16 + off
            c = shade(hexc(rng.choice(cols)), rng.uniform(0.93, 1.07))
            for dx in (0, -S):
                rect(im, x + dx + 1, row * 8 + 1, x + dx + 16, row * 8 + 8, c)
                rect(im, x + dx + 1, row * 8 + 1, x + dx + 16, row * 8 + 2, shade(c, 1.16))
                rect(im, x + dx + 1, row * 8 + 7, x + dx + 16, row * 8 + 8, shade(c, 0.76))
    grain(im, rng, 12, 0.3)
    save(im, "brick", 2.4)


def blocks(name, base, bw, bh, seed, mortar=0.62):
    """Sillares biselados (zócalo, escalones, cornisas)."""
    rng = random.Random(seed)
    im = new(S, S)
    for row in range(S // bh):
        off = (bw // 2) if row % 2 else 0
        for i in range(S // bw):
            c = shade(hexc(base), rng.uniform(0.9, 1.08))
            for dx in (0, -S):
                x, y = i * bw + off + dx, row * bh
                rect(im, x, y, x + bw, y + bh, c)
                rect(im, x, y, x + bw, y + 1, shade(c, mortar))
                rect(im, x, y, x + 1, y + bh, shade(c, mortar))
                rect(im, x + 1, y + 1, x + bw - 1, y + 2, shade(c, 1.14))
                rect(im, x + 1, y + bh - 1, x + bw, y + bh, shade(c, 0.84))
    grain(im, rng, 10, 0.35)
    save(im, name, 2.0)


def wood():
    rng = random.Random(11)
    im = new(S, S, hexc("e8e8e8"))  # Casi blanca: el color lo pone el material.
    for i in range(S // 8):
        c = shade(hexc("e8e8e8"), rng.uniform(0.9, 1.06))
        rect(im, i * 8, 0, i * 8 + 8, S, c)
        rect(im, i * 8, 0, i * 8 + 1, S, shade(c, 0.7))
        rect(im, i * 8 + 1, 0, i * 8 + 2, S, shade(c, 1.12))
        for _ in range(9):
            x, y = i * 8 + rng.randint(2, 6), rng.randrange(S)
            rect(im, x, y, x + 1, min(S, y + rng.randint(4, 18)), shade(c, rng.uniform(0.84, 0.92)))
    save(im, "wood", 1.2)


def sidewalk():
    rng = random.Random(3)
    T = 16
    im = new(S, S)
    pal = ["c4bcae", "b5aea3", "cbc2b0", "aaa59d"]
    for ty in range(S // T):
        for tx in range(S // T):
            c = shade(hexc(pal[(tx + ty) % 2 + (2 if (tx * 3 + ty * 5) % 7 == 0 else 0)]), rng.uniform(0.94, 1.05))
            x, y = tx * T, ty * T
            rect(im, x, y, x + T, y + T, c)
            rect(im, x + 1, y + 1, x + T - 1, y + 2, shade(c, 1.13))
            rect(im, x + 1, y + 1, x + 2, y + T - 1, shade(c, 1.08))
            rect(im, x + 1, y + T - 2, x + T - 1, y + T - 1, shade(c, 0.86))
            rect(im, x + T - 2, y + 1, x + T - 1, y + T - 1, shade(c, 0.9))
            rect(im, x, y, x + T, y + 1, shade(c, 0.56))
            rect(im, x, y, x + 1, y + T, shade(c, 0.56))
            if (tx + ty) % 2 == 0:
                ImageDraw.Draw(im).rectangle([x + 4, y + 4, x + T - 5, y + T - 5], outline=shade(c, 0.9))
    blotch(im, rng, 10, 32)
    grain(im, rng, 14, 0.18)
    save(im, "paving", 2.2)


def asphalt():
    rng = random.Random(5)
    im = new(S, S, hexc("585c6e"))
    blotch(im, rng, 8, 32)
    grain(im, rng, 16, 0.6)
    px = im.load()
    for _ in range(420):
        px[rng.randrange(S), rng.randrange(S)] = hexc(rng.choice(["8d91a3", "34374a", "76706a"]))
    save(im, "road", 1.3)


def font(size):
    return ImageFont.truetype("assets/fonts/Silkscreen-Regular.ttf", size)


def sign(name, label, w, h, bg, fg, size):
    im = new(w, h, hexc(bg))
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    d.rectangle([1, 1, w - 2, h - 2], outline=hexc(fg))
    f = font(size)
    box = d.textbbox((0, 0), label, font=f)
    d.text(((w - (box[2] - box[0])) // 2 - box[0], (h - (box[3] - box[1])) // 2 - box[1]), label, font=f, fill=hexc(fg))
    save(im, name)


def room(name, wall, light, seed):
    """Interior que se ve tras una ventana: pared cálida, cortinas y algún objeto."""
    rng = random.Random(seed)
    w, h = 32, 40
    im = new(w, h, hexc(wall))
    d = ImageDraw.Draw(im)
    for r, k in ((20, 1.08), (13, 1.18), (7, 1.32)):
        d.ellipse([w // 2 - r, 4 - r // 2, w // 2 + r, 4 + r], fill=shade(hexc(wall), k))
    rect(im, w // 2 - 4, 6, w // 2 + 4, 11, hexc(light))  # Lámpara.
    rect(im, w // 2, 0, w // 2 + 1, 6, hexc("3a2c33"))
    rect(im, 0, 34, w, h, shade(hexc(wall), 0.55))
    for side in (0, 1):  # Cortinas.
        for i in range(7):
            cx = i if side == 0 else w - 1 - i
            hh = h - 6 if i < 4 else 16 - (i - 4) * 4
            rect(im, cx, 0, cx + 1, hh, hexc("f0d9c0") if i % 3 else hexc("c9a98f"))
    save(im, name)


def dark_glass():
    w, h = 32, 40
    im = new(w, h)
    for y in range(h):
        t = y / (h - 1)
        c = (int(146 - 90 * t), int(150 - 80 * t), int(196 - 90 * t), 255)
        rect(im, 0, y, w, y + 1, c)
    d = ImageDraw.Draw(im)
    for x0 in (4, 8, 22):
        d.line([x0, 22, x0 + 12, 2], fill=hexc("cfd4f2"))
    save(im, "glass_sky")


def leaves():
    rng = random.Random(21)
    for name, cols in (("ivy", ["3f7a45", "56964f", "6fae5a", "2f5c3a"]), ("flowers", ["e8645a", "ffcf3d", "e27a9a", "56964f", "3f7a45"])):
        im = new(32, 24)
        for _ in range(110):
            x, y = int(rng.gauss(16, 7)), int(rng.gauss(12, 5))
            if 0 <= x < 30 and 0 <= y < 22:
                c = hexc(rng.choice(cols))
                rect(im, x, y, x + 3, y + 2, c)
                rect(im, x, y, x + 2, y + 1, shade(c, 1.2))
        save(im, name)


def posters():
    for name, bg, fg, top, bottom in (("poster_gig", "e8d27a", "7a2f4f", "CONCIERTO", "SABADO"), ("poster_cat", "e6e1d2", "2b2d42", "SE BUSCA", "MICHI")):
        im = new(44, 56, hexc(bg))
        d = ImageDraw.Draw(im)
        d.fontmode = "1"
        for text, y in ((top, 2), (bottom, 45)):
            d.text(((44 - d.textlength(text, font=font(8))) // 2, y), text, font=font(8), fill=hexc(fg))
        if name == "poster_cat":
            d.ellipse([12, 20, 32, 40], fill=hexc("d98a45"))
            d.polygon([(12, 28), (13, 14), (21, 21)], fill=hexc("d98a45"))
            d.polygon([(32, 28), (31, 14), (23, 21)], fill=hexc("d98a45"))
            for x in (17, 25):
                d.rectangle([x, 27, x + 2, 30], fill=hexc(fg))
        else:
            for i, c in enumerate(("c4473f", "3f6fc4", "4f9a5a")):
                d.ellipse([6 + i * 9, 16 + i * 4, 22 + i * 9, 32 + i * 4], fill=hexc(c))
        save(im, name)


def decals():
    rng = random.Random(9)
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 30, 30], fill=hexc("565a66"), outline=hexc("2b2d38"))
    d.ellipse([4, 4, 27, 27], outline=hexc("7d8190"))
    for y in range(8, 26, 4):
        d.line([8, y, 23, y], fill=hexc("383b46"))
    save(im, "manhole")
    im = new(32, 32)
    for _ in range(22):
        x, y = rng.randrange(28), rng.randrange(28)
        c = hexc(rng.choice(["d9823a", "c4573f", "e0b04a", "9a6a3a"]))
        rect(im, x, y, x + 3, y + 2, c)
        rect(im, x + 1, y + 2, x + 2, y + 3, shade(c, 0.7))
    save(im, "dry_leaves")


def main():
    os.makedirs(OUT, exist_ok=True)
    plaster("plaster_cream", "f0e2c4", 1)
    plaster("plaster_blue", "8fbdd4", 2)
    plaster("plaster_ochre", "e8bb68", 4)
    plaster("plaster_rose", "dfa08c", 6)
    brick()
    blocks("stone", "a8a099", 32, 16, 13)
    blocks("trim", "e6ddcb", 64, 16, 15, 0.8)
    blocks("roof", "b8553f", 16, 8, 17)
    wood()
    sidewalk()
    asphalt()
    sign("sign_bakery", "BAKERY", 96, 18, "4a2c22", "f6dc9a", 12)
    sign("sign_offer", "FRESH BREAD", 72, 14, "f6ecd2", "a83a2e", 8)
    sign("sign_school", "HARMONY HIGH SCHOOL", 160, 18, "2c3a5a", "f2e6c0", 10)
    sign("sign_stationery", "STATIONERY STORE", 96, 18, "22406a", "f2f1ec", 8)
    room("room_warm", "d99a55", "fff0b0", 31)
    room("room_pink", "c77f78", "ffe6c0", 32)
    dark_glass()
    leaves()
    posters()
    decals()
    print("ok")


if __name__ == "__main__":
    main()
