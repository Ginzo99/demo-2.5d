"""Texturas pixel art del aula de matemáticas (res://assets/textures/classroom/).
Uso: python tools/build_classroom_textures.py"""
import math
import random

from PIL import Image, ImageDraw

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import build_school_textures as S  # noqa: E402

OUT = "assets/textures/classroom/"
S.OUT = OUT
INK, hexc, new, rect, outline, text, shade, noise, blotch, save = (
    S.INK, S.hexc, S.new, S.rect, S.outline, S.text, S.shade, S.noise, S.blotch, S.save)


def floor():
    """Parqué de tablillas con veta, juntas y rozaduras (128 px = 2 m)."""
    rng = random.Random(11)
    W = 128
    im = new(W, W)
    d = ImageDraw.Draw(im)
    pal = [hexc("a9713f"), hexc("b57c46"), hexc("9c6638"), hexc("bd8850"), hexc("a56b3a")]
    ph = 16
    for row in range(W // ph):
        x = -rng.randint(0, 40)
        while x < W:
            length = rng.randint(36, 64)
            c = shade(rng.choice(pal), rng.uniform(0.94, 1.06))
            for off in (0, W):  # Se repite para que la textura sea teselable.
                x0, x1, y0 = x + off, x + off + length, row * ph
                d.rectangle([x0, y0, x1 - 1, y0 + ph - 1], fill=c)
                d.line([x0, y0, x1, y0], fill=shade(c, 0.55))
                d.line([x0, y0 + 1, x1, y0 + 1], fill=shade(c, 1.16))
                d.line([x0, y0, x0, y0 + ph], fill=shade(c, 0.55))
                d.line([x0 + 1, y0 + 1, x0 + 1, y0 + ph - 1], fill=shade(c, 1.1))
            for _ in range(7):  # Veta.
                gx, gy = x + rng.randint(2, length - 8), row * ph + rng.randint(3, ph - 3)
                gl = rng.randint(6, 22)
                col = shade(c, rng.choice([0.86, 0.9, 1.1]))
                d.line([gx % W, gy, min(gx % W + gl, W - 1), gy + rng.choice([-1, 0, 0, 1])], fill=col)
            if rng.random() < 0.3:  # Nudo.
                kx, ky = (x + rng.randint(6, length - 6)) % W, row * ph + rng.randint(4, ph - 5)
                d.ellipse([kx, ky, kx + 3, ky + 2], fill=shade(c, 0.7), outline=shade(c, 0.85))
            x += length
    for _ in range(26):  # Rozaduras.
        x, y = rng.randint(2, W - 10), rng.randint(2, W - 3)
        d.line([x, y, x + rng.randint(2, 7), y + rng.randint(-1, 1)], fill=hexc("c99a66"))
    save(im, "floor")
    S.normal_from(im, "floor", 1.5)


def walls():
    rng = random.Random(12)
    im = new(64, 64, hexc("e9dfc2"))
    noise(im, rng, 5, p=0.4)
    blotch(im, rng, 6, 16)
    d = ImageDraw.Draw(im)
    for _ in range(12):
        x, y = rng.randint(1, 58), rng.randint(1, 62)
        d.line([x, y, x + rng.randint(1, 4), y], fill=hexc("d8cba6"))
    save(im, "plaster")
    S.normal_from(im, "plaster", 0.9)
    # Zócalo de madera: tablas verticales machihembradas.
    im = new(64, 64)
    base = hexc("6f4a30")
    d = ImageDraw.Draw(im)
    for k in range(8):
        x0 = k * 8
        c = shade(base, rng.uniform(0.9, 1.12))
        rect(im, x0, 0, x0 + 8, 64, c)
        rect(im, x0, 0, x0 + 1, 64, shade(c, 0.55))
        rect(im, x0 + 1, 0, x0 + 2, 64, shade(c, 1.28))
        rect(im, x0 + 6, 0, x0 + 8, 64, shade(c, 0.88))
        for _ in range(5):
            gx, gy = x0 + rng.randint(2, 5), rng.randint(0, 50)
            d.line([gx, gy, gx, gy + rng.randint(4, 14)], fill=shade(c, 0.85))
    save(im, "wood_panel")
    S.normal_from(im, "wood_panel", 1.8)


def paper():
    for name, filled in (("exam", False), ("notebook", True)):
        w, h = 16, 21
        im = new(w, h, hexc("fbf7e8"))
        d = ImageDraw.Draw(im)
        for y in range(5, h - 1, 3):
            d.line([1, y, w - 2, y], fill=hexc("a8c4e0"))
        d.line([3, 0, 3, h], fill=hexc("e08a8a"))
        if filled:
            for y in range(4, h - 3, 3):
                d.line([5, y, 5 + (y * 7) % 8 + 2, y], fill=hexc("3a4a8a"))
        else:
            d.rectangle([5, 1, 12, 3], fill=INK)
            d.ellipse([10, 13, 14, 17], outline=hexc("d03a3a"))
        outline(im, 0, 0, w, h, hexc("c9c2a8"))
        save(im, name)


def poster(name, w, h, bg, title, accent, art):
    rng = random.Random(len(name) * 7)
    im = new(w, h)
    rect(im, 0, 0, w, h, shade(bg, 0.6))
    rect(im, 1, 1, w - 1, h - 1, bg)
    noise(im, rng, 4, p=0.3)
    rect(im, 2, 2, w - 2, 13, accent)
    text(im, 2, 2, title, hexc("ffffff"), 8, center_w=w - 4)
    art(im, ImageDraw.Draw(im), w, h)
    for x in (3, w - 5):  # Chinchetas.
        rect(im, x, 0, x + 2, 2, hexc("d03a3a"))
    save(im, name)


def posters():
    def circle(im, d, w, h):
        cx, cy = w // 2, 40
        d.ellipse([cx - 20, cy - 20, cx + 20, cy + 20], outline=INK)
        d.line([cx - 24, cy, cx + 24, cy], fill=INK); d.line([cx, cy - 24, cx, cy + 24], fill=INK)
        d.line([cx, cy, cx + 14, cy - 14], fill=hexc("d03a3a"), width=2)
        d.line([cx + 14, cy - 14, cx + 14, cy], fill=hexc("2f6fd0"))
        d.arc([cx - 7, cy - 7, cx + 7, cy + 7], 315, 360, fill=hexc("3a8a4a"))
        text(im, 2, h - 10, "(cos,sin)", INK, 8, bold=False, center_w=w - 4)

    def pi(im, d, w, h):
        text(im, 2, 12, "π", hexc("2f5d9e"), 30, center_w=w - 4)
        digits = ["3.14159265", "35897932384", "62643383279", "50288419716", "93993751058"]
        for i, s in enumerate(digits):
            text(im, 3, 46 + i * 6, s, INK, 5, bold=False, center_w=w - 6)

    def calm(im, d, w, h):
        for i, (s, c, size) in enumerate([("KEEP", INK, 11), ("CALM", INK, 11), ("AND", INK, 7), ("FIND  X", hexc("d03a3a"), 11)]):
            text(im, 2, 17 + i * 12, s, c, size, center_w=w - 4)

    poster("poster_circle", 56, 76, hexc("e4f0f8"), "UNIT CIRCLE", hexc("2f5d9e"), circle)
    poster("poster_pi", 56, 80, hexc("f4ecd8"), "PI DAY", hexc("6a4a8a"), pi)
    poster("poster_calm", 52, 68, hexc("fbe3b0"), "MATH", hexc("3a8a7a"), calm)
def door():
    rng = random.Random(71)
    w, h = 40, 88
    col = hexc("5c8a86")
    im = new(w, h, col)
    em = new(w, h, (0, 0, 0, 255))
    d = ImageDraw.Draw(im)
    for x in range(w):
        if rng.random() < 0.35:
            rect(im, x, 0, x + 1, h, shade(col, rng.choice([0.94, 1.06])))
    noise(im, rng, 4, p=0.3)
    for y0, y1 in ((44, 60), (64, 82)):
        rect(im, 6, y0, 34, y1, shade(col, 0.9))
        d.line([6, y0, 33, y0], fill=shade(col, 0.65)); d.line([6, y1, 34, y1], fill=shade(col, 1.25))
    for y in range(10, 36):
        c = (int(238 - (y - 10) * 2), int(226 - (y - 10) * 2), int(190 - (y - 10)), 255)
        rect(im, 9, y, 31, y + 1, c)
        rect(em, 9, y, 31, y + 1, (c[0] // 2, c[1] // 2, c[2] // 3, 255))
    outline(im, 8, 9, 32, 37, INK)
    rect(im, 31, 46, 35, 49, hexc("f2c94c"))
    save(im, "door")
    save(em, "door_lit")


def glow_dot():
    w = 8
    im = new(w, w)
    px = im.load()
    for y in range(w):
        for x in range(w):
            r = math.hypot(x - 3.5, y - 3.5) / 3.5
            px[x, y] = (255, 236, 190, int(max(0.0, 1.0 - r) * 255))
    save(im, "mote")


def main():
    os.makedirs(OUT, exist_ok=True)
    floor(); walls(); paper(); posters()
    door(); glow_dot()
    print("ok")


if __name__ == "__main__":
    main()
