"""Hojas pixel art de las plantas del aula: hojas en punta y curvadas (sin círculos ni bloques).
Uso: python tools/build_classroom_plants.py"""
import math
import random

from PIL import Image, ImageDraw

OUT = "assets/textures/classroom/"
OUTLINE = (24, 52, 40, 255)
GREENS = [((52, 112, 66), (70, 138, 76)), ((66, 134, 70), (94, 164, 82)), ((86, 156, 78), (126, 186, 92))]


def bezier(a, b, c, t):
    return tuple((1 - t) ** 2 * a[i] + 2 * (1 - t) * t * b[i] + t * t * c[i] for i in range(2))


def leaf(d, base, mid, tip, width, tone):
    """Hoja lanceolada: nace estrecha, se ensancha y acaba en punta; dos mitades y nervio."""
    n = 14
    spine = [bezier(base, mid, tip, i / n) for i in range(n + 1)]
    left, right = [], []
    for i, (x, y) in enumerate(spine):
        t = i / n
        ax, ay = spine[max(i - 1, 0)]
        bx, by = spine[min(i + 1, n)]
        length = math.hypot(bx - ax, by - ay) or 1.0
        nx, ny = -(by - ay) / length, (bx - ax) / length
        w = width * math.sin(math.pi * min(t * 0.92 + 0.04, 1.0)) ** 0.85 * (1.0 - 0.45 * t)
        if i == n:
            w = 0.0
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    dark, light = tone
    d.polygon(left + right[::-1], fill=dark + (255,), outline=OUTLINE)
    d.polygon(left[1:-1] + spine[1:-1][::-1], fill=light + (255,))
    d.line(left, fill=OUTLINE)
    rib = tuple(min(255, v + 46) for v in light) + (255,)
    d.line(spine[1:-2], fill=rib)
    for i in range(3, n - 3, 3):  # Nervios laterales.
        x, y = spine[i]
        for side in (left, right):
            ex, ey = side[i + 2]
            d.line([x, y, x + (ex - x) * 0.6, y + (ey - y) * 0.6], fill=rib)


def foliage(name, w, h, seed, count, width, stem=1):
    rng = random.Random(seed)
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    root = (w / 2, h - 1)
    leaves = []
    for i in range(count):
        side = -1 if i % 2 else 1
        level = i / max(count - 1, 1)
        reach = w * rng.uniform(0.28, 0.47) * (1.0 - 0.55 * level)
        base = (w / 2 + side * rng.uniform(1, w * 0.07), h * (0.78 - 0.5 * level) + rng.uniform(-4, 4))
        tip = (w / 2 + side * reach, base[1] - h * rng.uniform(-0.04, 0.2))
        mid = ((base[0] + tip[0]) / 2, min(base[1], tip[1]) - h * rng.uniform(0.1, 0.2))
        leaves.append((base, mid, tip, width * rng.uniform(0.8, 1.15), GREENS[min(2, int(level * 2.4 + rng.random() * 0.8))]))
    leaves.append(((w / 2, h * 0.34), (w * 0.44, h * 0.16), (w * 0.53, 2), width * 0.85, GREENS[2]))
    for base, mid, tip, lw, tone in leaves:
        d.line([root, ((root[0] + base[0]) / 2, (root[1] + base[1]) / 2 - 6), base], fill=OUTLINE, width=stem + 2)
        d.line([root, ((root[0] + base[0]) / 2, (root[1] + base[1]) / 2 - 6), base], fill=(76, 118, 58, 255), width=stem)
        leaf(d, base, mid, tip, lw, tone)
    im.save(OUT + name + ".png")


if __name__ == "__main__":
    for i in range(3):
        foliage("leaves_%d" % i, 104, 132, 20 + i, 11, 9.0, 2)
    foliage("sprout", 34, 30, 7, 6, 3.4, 1)
    print("ok")
