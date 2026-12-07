"""Paisaje de las ventanas y pizarra del aula a partir de las imágenes de tools/classroom_art_src/.
Uso: python tools/build_classroom_art.py"""
import random

import numpy as np
import scipy.ndimage as nd
from PIL import Image, ImageDraw, ImageFont

SRC = "tools/classroom_art_src/"
OUT = "assets/textures/classroom/"
# Factor de reducción: cada bloque del dibujo original queda en 1 píxel.
BLOCK = 8


def crisp(rgba: Image.Image, size) -> Image.Image:
    """Reduce con alfa duro (sin bordes translúcidos)."""
    small = np.array(rgba.resize(size, Image.BOX))
    small[..., 3] = np.where(small[..., 3] > 120, 255, 0)
    return Image.fromarray(small)


def cut_sky(im: Image.Image) -> Image.Image:
    """Hace transparente el cielo liso (también entre las casas)."""
    a = np.array(im.convert("RGB")).astype(int)
    sky = np.median(a[40:200, 40:200].reshape(-1, 3), axis=0)
    near = np.abs(a - sky).max(axis=2) < 22
    lab, n = nd.label(near)
    sizes = nd.sum(near, lab, range(1, n + 1))
    holes = {i + 1 for i, s in enumerate(sizes) if s > 400}
    alpha = np.where(np.isin(lab, list(holes)), 0, 255)
    return Image.fromarray(np.dstack([a, alpha]).astype(np.uint8), "RGBA")


def warm(rgba: Image.Image) -> Image.Image:
    """Da luz de mañana: más saturado, luces cálidas y sombras azuladas."""
    a = np.array(rgba).astype(float)
    rgb = a[..., :3]
    lum = rgb.mean(axis=2, keepdims=True)
    rgb = lum + (rgb - lum) * 1.22
    t = np.clip((lum - 60) / 160.0, 0, 1)
    rgb = rgb * (np.array([0.96, 0.97, 1.08]) * (1 - t) + np.array([1.09, 1.03, 0.94]) * t)
    a[..., :3] = np.clip(rgb, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def tree(d: ImageDraw.ImageDraw, rng, cx, base, r, color):
    d.rectangle([cx - 1, base - r, cx + 1, base], fill=(104, 72, 52, 255))
    top = base - r - r // 2
    blobs = [(0, 0, r), (-r * 0.6, r * 0.35, r * 0.65), (r * 0.6, r * 0.3, r * 0.7), (0, -r * 0.55, r * 0.65)]
    for k, tone in ((1.12, 0.62), (1.0, 1.0)):  # Contorno oscuro y copa.
        for dx, dy, rr in blobs:
            c = tuple(int(v * tone) for v in color) + (255,)
            d.ellipse([cx + dx - rr * k, top + dy - rr * k, cx + dx + rr * k, top + dy + rr * k], fill=c)
    light = tuple(min(255, int(v * 1.25)) for v in color) + (255,)
    for _ in range(r * 5):
        x, y = cx + rng.randint(-r, r // 2), top + rng.randint(-r, r // 3)
        if (x - cx) ** 2 + (y - top) ** 2 < r * r * 0.7:
            d.point((x, y), fill=light)
            d.point((x + 1, y), fill=light)


def outside() -> None:
    rng = random.Random(5)
    src = Image.open(SRC + "houses.jpg").convert("RGB")
    sw, sh = src.size
    full = cut_sky(src)
    # Casas (franja inferior) y nubes (resto), reducidas a su píxel nativo.
    house_top = int(sh * 0.54)
    houses = warm(crisp(full.crop((0, house_top, sw, sh)), (sw // BLOCK, (sh - house_top) // BLOCK)))
    clouds = crisp(full.crop((0, 0, sw, int(sh * 0.52))), (sw // BLOCK, int(sh * 0.52) // BLOCK))

    w, h = 560, 164
    ground = h - 12
    sky = np.zeros((h, w, 4), np.uint8)
    stops = [(0, (92, 158, 226)), (60, (140, 198, 240)), (100, (196, 224, 244)), (h, (255, 226, 190))]
    for y in range(h):
        for (y0, c0), (y1, c1) in zip(stops, stops[1:]):
            if y0 <= y <= y1:
                t = (y - y0) / (y1 - y0)
                sky[y, :] = [int(c0[i] + (c1[i] - c0[i]) * t) for i in range(3)] + [255]
    im = Image.fromarray(sky, "RGBA")
    d = ImageDraw.Draw(im)
    d.ellipse([60, 30, 78, 48], fill=(255, 244, 190, 255))
    d.ellipse([64, 34, 74, 44], fill=(255, 252, 226, 255))
    # Nubes del dibujo original, bajadas a la altura que se ve por las ventanas.
    cw = clouds.width
    for x, y in ((0, 14), (cw, 4)):
        layer = Image.new("RGBA", (w, h))
        layer.paste(clouds, (x, y), clouds)
        im.alpha_composite(layer)
    d = ImageDraw.Draw(im)
    # Colinas lejanas en dos capas.
    for base, amp, color, phase in ((ground - 54, 11, (150, 180, 206), 0.0), (ground - 38, 8, (122, 164, 160), 2.1)):
        pts = [(x, base + amp * np.sin(x / 47.0 + phase) + 3 * np.sin(x / 13.0 + phase * 3)) for x in range(0, w + 8, 8)]
        d.polygon(pts + [(w, h), (0, h)], fill=color + (255,))
    for _ in range(90):  # Arboleda detrás de las casas.
        cx, cy, r = rng.randint(0, w), ground - rng.randint(20, 30), rng.randint(5, 9)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=rng.choice([(86, 132, 112, 255), (96, 146, 118, 255), (76, 120, 108, 255)]))
    # Casas: la tira original repetida (la segunda en espejo).
    strip = Image.new("RGBA", (w, h))
    y = ground - houses.height + 3
    strip.paste(houses, (-30, y), houses)
    mirrored = houses.transpose(Image.FLIP_LEFT_RIGHT)
    strip.paste(mirrored, (-30 + houses.width, y), mirrored)
    im.alpha_composite(strip)
    d = ImageDraw.Draw(im)
    # Acera, césped, árboles y setos delante.
    d.rectangle([0, ground, w, ground + 4], fill=(198, 188, 170, 255))
    d.line([0, ground, w, ground], fill=(150, 140, 128, 255))
    d.rectangle([0, ground + 5, w, h], fill=(122, 164, 86, 255))
    for _ in range(500):
        x, yy = rng.randrange(w), rng.randrange(ground + 5, h)
        d.point((x, yy), fill=rng.choice([(146, 188, 100, 255), (100, 140, 74, 255)]))
    for x in (24, 118, 196, 292, 372, 458, 534):
        tree(d, rng, x + rng.randint(-5, 5), ground + 2, rng.randint(10, 15),
             rng.choice([(86, 146, 74), (108, 160, 70), (204, 138, 62)]))
    for x in range(0, w, 17):
        r = rng.randint(4, 6)
        d.ellipse([x - r, ground + 4 - r, x + r, ground + 4 + r], fill=(78, 130, 70, 255), outline=(54, 94, 58, 255))
        if rng.random() < 0.5:
            d.point((x, ground + 1), fill=(240, 120, 140, 255))
            d.point((x - 3, ground + 3), fill=(250, 220, 90, 255))
    for bx, by in ((150, 52), (162, 47), (172, 55), (402, 40), (414, 44)):
        d.line([bx - 3, by - 2, bx, by, bx + 3, by - 2], fill=(60, 70, 100, 255))
    garden(im, rng).convert("RGB").save(OUT + "outside.png")


def garden(top: Image.Image, rng: random.Random, extra: int = 84) -> Image.Image:
    """Alarga el paisaje hacia abajo: calle, aceras y patio con césped (tapa el vacío bajo las casas)."""
    w, h = top.size
    im = Image.new("RGBA", (w, h + extra), (116, 158, 82, 255))
    im.alpha_composite(top)
    d = ImageDraw.Draw(im)
    d.rectangle([0, h + 4, w, h + 8], fill=(198, 188, 170, 255))
    d.rectangle([0, h + 9, w, h + 28], fill=(108, 108, 122, 255))
    d.line([0, h + 9, w, h + 9], fill=(80, 80, 94, 255))
    for x in range(0, w, 22):
        d.rectangle([x, h + 18, x + 11, h + 19], fill=(232, 224, 196, 255))
    d.rectangle([0, h + 29, w, h + 33], fill=(190, 180, 162, 255))
    for _ in range(2600):
        x, y = rng.randrange(w), rng.randrange(h + 34, h + extra)
        d.line([x, y, x, y - rng.randint(1, 2)], fill=rng.choice([(146, 188, 100, 255), (92, 134, 70, 255)]))
    for x in range(6, w, 34):
        tree(d, rng, x + rng.randint(-6, 6), h + rng.randint(62, 76), rng.randint(9, 13),
             rng.choice([(78, 138, 72), (102, 154, 68), (196, 128, 60)]))
    return im


# ------------------------------------------------------------------ pizarra

def formula_masks():
    """Separa la foto de la pizarra en las cinco fórmulas (máscara de tiza)."""
    a = np.array(Image.open(SRC + "board.jpg").convert("RGB")).astype(float)
    chalk = np.clip((a[..., 0] - 90) / 130.0, 0, 1)
    lab, n = nd.label(chalk > 0.35)
    boxes = nd.find_objects(lab)
    k = a.shape[1] / 2576.0
    groups = {name: np.zeros(chalk.shape, bool) for name in ("integral", "sum", "derivative", "limit", "maxwell")}
    for i, box in enumerate(boxes):
        cy = (box[0].start + box[0].stop) / 2 / k
        cx = (box[1].start + box[1].stop) / 2 / k
        if cy > 1015:
            name = "maxwell"
        elif cy > 792 and 740 < cx < 1800:
            name = "limit"
        elif 960 < cx < 1612 and 325 < cy < 592:
            name = "sum"
        elif cy < 390:
            name = "integral"
        else:
            name = "derivative"
        groups[name][box] |= lab[box] == i + 1
    out = {}
    for name, mask in groups.items():
        grown = nd.binary_dilation(mask, iterations=3)
        ys, xs = np.nonzero(grown)
        crop = (chalk * grown)[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        out[name] = Image.fromarray((crop * 255).astype(np.uint8), "L")
    return out


def blackboard() -> None:
    rng = random.Random(9)
    w, h = 576, 224
    base = np.zeros((h, w, 3), float)
    base[:] = (38, 74, 58)
    noise = np.random.RandomState(4)
    smudge = nd.gaussian_filter(noise.rand(h, w), (7, 22))
    smudge = (smudge - smudge.mean()) / smudge.std()
    base += smudge[..., None] * np.array([3.0, 4.5, 3.6])
    base += (noise.rand(h, w) - 0.5)[..., None] * 8
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.clip(1.0 - np.minimum(np.minimum(xx, w - xx) / 60.0, np.minimum(yy, h - yy) / 34.0), 0, 1)
    base *= 1.0 - edge[..., None] * 0.22
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    def chalk(mask: Image.Image, x: int, y: int, color) -> None:
        m = np.array(mask).astype(float) / 255.0
        m = np.clip(m * 1.5, 0, 1) * (0.82 + 0.18 * noise.rand(*m.shape))
        dust = Image.fromarray((nd.gaussian_filter(m, 2.0) * 70).astype(np.uint8), "L")
        for alpha in (dust, Image.fromarray((m * 255).astype(np.uint8), "L")):
            layer = Image.new("RGBA", mask.size, color + (255,))
            layer.putalpha(alpha)
            im.alpha_composite(layer, (x, y))

    formulas = formula_masks()

    def place(name, cx, cy, height, color):
        src = formulas[name]
        size = (round(src.width * height / src.height), height)
        mask = src.resize(size, Image.LANCZOS)
        chalk(mask, cx - size[0] // 2, cy - height // 2, color)
        return size

    white, yellow, blue, pink = (238, 242, 234), (246, 222, 112), (160, 214, 244), (244, 170, 188)
    title = Image.new("L", (w, 30))
    td = ImageDraw.Draw(title)
    td.fontmode = "1"
    font = ImageFont.truetype("C:/Windows/Fonts/consolab.ttf", 24)
    td.text(((w - td.textlength("FINAL EXAM  ·  3B", font=font)) / 2, 2), "FINAL EXAM  ·  3B", font=font, fill=255)
    chalk(title, 0, 4, yellow)
    d = ImageDraw.Draw(im)
    d.line([170, 33, 406, 32], fill=yellow + (230,), width=2)
    place("integral", 160, 66, 56, white)
    place("sum", 430, 68, 60, blue)
    place("derivative", 166, 128, 42, white)
    place("limit", 450, 128, 44, yellow)
    size = place("maxwell", 288, 186, 40, white)
    d.rectangle([288 - size[0] // 2 - 7, 162, 288 + size[0] // 2 + 7, 209], outline=pink + (220,), width=2)
    # Detalles: carita del profesor, aviso y esquina borrada.
    d.ellipse([18, 190, 36, 208], outline=white + (210,))
    d.rectangle([22, 196, 26, 199], outline=white + (210,))
    d.rectangle([29, 196, 33, 199], outline=white + (210,))
    d.line([23, 204, 31, 203], fill=white + (210,))
    small = ImageFont.truetype("C:/Windows/Fonts/consolab.ttf", 12)
    d.fontmode = "1"
    d.text((40, 192), "<- robot", font=small, fill=(220, 226, 218, 230))
    d.text((494, 186), "NO PHONES", font=small, fill=pink + (255,))
    d.text((494, 198), "  !!!", font=small, fill=pink + (255,))
    for _ in range(260):  # Polvo de tiza en la parte baja.
        x, y = rng.randrange(w), h - 1 - int(abs(rng.gauss(0, 5)))
        d.point((x, y), fill=(220, 228, 220, rng.randint(50, 150)))
    im.convert("RGB").save(OUT + "blackboard.png")


if __name__ == "__main__":
    outside()
    blackboard()
    print("ok")
