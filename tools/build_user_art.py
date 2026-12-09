"""Convierte las imágenes de tools/art_src/ en sprites y texturas del juego.

Uso: python -I tools/build_user_art.py  (después: godot --headless --path . --import)
"""
import colorsys
import os

import numpy as np
from PIL import Image, ImageDraw

SRC = os.path.join("tools", "art_src")
PROPS = os.path.join("assets", "sprites", "decor")
KIDS = os.path.join("assets", "sprites", "kids")


def load(name: str) -> Image.Image:
    return Image.open(os.path.join(SRC, name)).convert("RGB")


def cut(name: str, holes: int = 0) -> Image.Image:
    """Quita el fondo blanco conectado al borde. holes > 0 vacía también los huecos
    blancos cerrados de al menos `holes` píxeles (a la resolución de trabajo)."""
    im = load(name)
    im.thumbnail((1024, 1024), Image.LANCZOS)
    a = np.asarray(im).astype(np.int16)
    white = (a.min(axis=2) > 232) & ((a.max(axis=2) - a.min(axis=2)) < 16)
    mask = Image.fromarray(np.where(white, 255, 0).astype(np.uint8)).copy()
    pad = Image.new("L", (mask.width + 2, mask.height + 2), 255)
    pad.paste(mask, (1, 1))
    ImageDraw.floodfill(pad, (0, 0), 128)
    m = np.asarray(pad)[1:-1, 1:-1].copy()
    alpha = np.where(m == 128, 0, 255).astype(np.uint8)
    if holes > 0:
        pure = (a.min(axis=2) > 244) & (alpha == 255)
        work = Image.fromarray(np.where(pure, 255, 0).astype(np.uint8)).copy()
        while True:
            w = np.asarray(work)
            found = np.argwhere(w == 255)
            if found.size == 0:
                break
            y, x = found[0]
            ImageDraw.floodfill(work, (int(x), int(y)), 100)
            region = np.asarray(work) == 100
            if region.sum() >= holes:
                alpha[region] = 0
            work = Image.fromarray(np.where(region, 0, np.asarray(work)).astype(np.uint8)).copy()
    out = im.convert("RGBA")
    out.putalpha(Image.fromarray(alpha))
    return out.crop(out.getbbox())


def grid(values: np.ndarray) -> tuple:
    """Tamaño y fase de la rejilla de píxeles de un dibujo ampliado, a partir de sus bordes."""
    n = np.arange(values.size)
    periods = np.arange(9.0, 45.0, 0.02)
    spectrum = np.array([np.sum(values * np.exp(2j * np.pi * n / p)) for p in periods])
    strength = np.abs(spectrum)
    # El periodo más grande entre los picos fuertes (evita quedarse con un submúltiplo).
    best = np.where(strength > strength.max() * 0.7)[0][-1]
    while best + 1 < periods.size and strength[best + 1] > strength[best]:
        best += 1
    period = float(periods[best])
    phase = (np.angle(spectrum[best]) / (2 * np.pi) * period) % period
    return period, phase


def native(name: str, holes: bool = True) -> Image.Image:
    """Recupera el pixel art original (un píxel por celda) y le quita el fondo sin halos blancos."""
    im = load(name)
    a = np.asarray(im).astype(np.float32)
    gray = a.sum(axis=2)
    px, fx = grid(np.abs(np.diff(gray, axis=1)).sum(axis=0))
    py, fy = grid(np.abs(np.diff(gray, axis=0)).sum(axis=1))
    period = (px + py) * 0.5

    def centers(phase: float, size: int) -> list:
        start = (phase + 1.0) % period - period
        out = []
        k = 0
        while start + (k + 1) * period <= size + period * 0.5:
            c = start + (k + 0.5) * period
            if 0 <= c < size:
                out.append(int(c))
            k += 1
        return out

    xs, ys = centers(fx, im.width), centers(fy, im.height)
    r = max(1, int(period * 0.2))
    cells = np.zeros((len(ys), len(xs), 3), np.uint8)
    for j, y in enumerate(ys):
        for i, x in enumerate(xs):
            block = a[max(0, y - r):y + r + 1, max(0, x - r):x + r + 1].reshape(-1, 3)
            cells[j, i] = np.median(block, axis=0)
    white = (cells.astype(np.int16).min(axis=2) > 247)
    mask = Image.new("L", (len(xs) + 2, len(ys) + 2), 255)
    mask.paste(Image.fromarray(np.where(white, 255, 0).astype(np.uint8)), (1, 1))
    ImageDraw.floodfill(mask, (0, 0), 128)
    m = np.asarray(mask)[1:-1, 1:-1]
    alpha = np.where((m == 128) | (holes & white), 0, 255).astype(np.uint8)
    out = Image.fromarray(cells).convert("RGBA")
    out.putalpha(Image.fromarray(alpha))
    return out.crop(out.getbbox())


def defringe(im: Image.Image, passes: int = 3, floor: int = 190) -> Image.Image:
    """Elimina el halo casi blanco que queda pegado al borde tras recortar."""
    a = np.asarray(im).copy()
    rgb = a[..., :3].astype(np.int16)
    pale = (rgb.min(axis=2) > floor) & (rgb.max(axis=2) - rgb.min(axis=2) < 36)
    for _ in range(passes):
        clear = np.pad(a[..., 3] == 0, 1, constant_values=True)
        edge = clear[:-2, 1:-1] | clear[2:, 1:-1] | clear[1:-1, :-2] | clear[1:-1, 2:]
        a[edge & pale & (a[..., 3] > 0), 3] = 0
    out = Image.fromarray(a)
    return out.crop(out.getbbox())


def trim_edge(im: Image.Image, keep, rows: float = 0.0) -> Image.Image:
    """Quita (una pasada) los píxeles del borde que no cumplen `keep`, de la fila `rows` hacia abajo."""
    a = np.asarray(im).copy()
    clear = np.pad(a[..., 3] == 0, 1, constant_values=True)
    edge = clear[:-2, 1:-1] | clear[2:, 1:-1] | clear[1:-1, :-2] | clear[1:-1, 2:]
    edge[:int(a.shape[0] * rows)] = False
    a[edge & ~keep(a[..., :3].astype(np.int16)), 3] = 0
    out = Image.fromarray(a)
    return out.crop(out.getbbox())


def icon(im: Image.Image, size: int = 128, fill: int = 112) -> Image.Image:
    """Miniatura cuadrada del inventario, con píxeles nítidos."""
    k = fill / max(im.width, im.height)
    scaled = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.NEAREST)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2))
    return canvas


def shrink(im: Image.Image, height: int) -> Image.Image:
    width = max(1, round(im.width * height / im.height))
    # Alfa premultiplicado para que el blanco del fondo no manche el borde.
    small = im.convert("RGBa").resize((width, height), Image.BOX).convert("RGBA")
    a = np.asarray(small).copy()
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
    return Image.fromarray(a)


def save(im: Image.Image, folder: str, name: str) -> None:
    os.makedirs(folder, exist_ok=True)
    im.save(os.path.join(folder, name))
    print(name, im.size)


def pieces(im: Image.Image) -> list:
    """Separa por columnas vacías (panes, desayuno)."""
    a = np.asarray(im)[..., 3] > 0
    cols = a.any(axis=0)
    out, start = [], None
    for x, on in enumerate(list(cols) + [False]):
        if on and start is None:
            start = x
        elif not on and start is not None:
            if x - start > 8:
                part = im.crop((start, 0, x, im.height))
                out.append(part.crop(part.getbbox()))
            start = None
    return out


def standing(name: str, out: str, height: int) -> None:
    """Personaje en el mismo lienzo y escala que Evan (128x262, pies en la fila 254)."""
    fig = shrink(defringe(cut(name, holes=60), 1), height)
    canvas = Image.new("RGBA", (128, 262), (0, 0, 0, 0))
    canvas.paste(fig, ((128 - fig.width) // 2, 254 - fig.height))
    save(canvas, KIDS, out)


def recolor(im: Image.Image, hue: float, sat: float = 1.0, val: float = 1.0) -> Image.Image:
    """Cambia el tono de la tapa turquesa; anillas, hojas y etiqueta se quedan igual."""
    a = np.asarray(im).copy()
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            r, g, b, al = a[y, x] / 255.0
            h, s, v = colorsys.rgb_to_hsv(r, g, b)
            if al > 0 and 0.45 < h < 0.62 and s > 0.35:
                rgb = colorsys.hsv_to_rgb(hue, min(1.0, s * sat), min(1.0, v * val))
                a[y, x, :3] = [round(c * 255) for c in rgb]
    return Image.fromarray(a)


def main() -> None:
    for key, height in (("a", 116), ("b", 128), ("c", 80)):
        save(shrink(cut(f"plant_{key}.jpg", holes=40), height), PROPS, f"plant_{key}.png")
    # En el pie del perchero los huecos blancos mezclan color: ahí todo el borde es madera.
    rack = defringe(native("coat_rack.jpg"), 2, 214)
    rack = trim_edge(rack, lambda c: c[..., 2] < 125, 0.86)
    rack = trim_edge(rack, lambda c: c[..., 2] < 125, 0.86)
    save(rack, PROPS, "coat_rack.png")
    save(shrink(cut("bin.jpg", holes=60), 108), PROPS, "bin.png")
    save(shrink(defringe(cut("hydrant.jpg", holes=40)), 96), PROPS, "hydrant.png")
    extinguisher = defringe(cut("extinguisher.jpg", holes=200)).transpose(Image.FLIP_LEFT_RIGHT)
    save(shrink(extinguisher, 72), PROPS, "extinguisher.png")
    save(trim_edge(defringe(native("padlock.jpg"), 1, 214), lambda c: c.sum(axis=2) < 200), PROPS, "padlock.png")

    for i, bread in enumerate(pieces(cut("breads.jpg"))):
        save(shrink(bread, max(10, round(bread.height * 0.4))), PROPS, f"bread_{i}.png")

    # Las dos fotos comparten escala para que al cambiar nada "salte".
    for name in ("breakfast_full", "breakfast_done"):
        im = cut(f"{name}.jpg")
        save(shrink(im, round(im.height * 100 / im.width)), PROPS, f"{name}.png")

    notebook = shrink(cut("notebook.jpg"), 40)
    colors = [(0.52, 1.0, 1.0), (0.0, 1.0, 1.0), (0.12, 1.1, 1.2), (0.30, 0.8, 0.95), (0.76, 0.7, 1.0), (0.93, 0.7, 1.15)]
    for i, (hue, sat, val) in enumerate(colors):
        save(recolor(notebook, hue, sat, val) if i else notebook, PROPS, f"notebook_{i}.png")

    standing("npc_red.jpg", "stand_red.png", 240)
    standing("npc_beanie.jpg", "stand_beanie.png", 248)
    standing("npc_green.jpg", "stand_green.png", 242)

    env = os.path.join("assets", "textures", "environment")
    save(load("poster_sintes.jpg").resize((240, 320), Image.LANCZOS), env, "poster_sintes.png")
    save(load("poster_captain.jpg").resize((120, 215), Image.LANCZOS), env, "poster_captain.png")

    # Hoja de mates: se recorta el fondo gris (el papel es claro y cálido).
    sheet = load("math_sheet.png")
    a = np.asarray(sheet).astype(np.int16)
    paper = (a.min(axis=2) > 190) & (a[..., 0] >= a[..., 2])
    cols = np.where(paper.mean(axis=0) > 0.45)[0]
    rows = np.where(paper.mean(axis=1) > 0.35)[0]
    sheet = sheet.crop((int(cols[0]), int(rows[0]), int(cols[-1]) + 1, int(rows[-1]) + 1))
    ratio = sheet.height / sheet.width
    # 282 px de ancho = tamaño al que lo muestra DialogueBox (sin remuestreo).
    save(sheet.resize((282, round(282 * ratio)), Image.LANCZOS), os.path.join("assets", "ui", "inspect"), "homework_closeup.png")
    pov_path = os.path.join("assets", "ui", "collectibles", "pov_homework.png")
    pov = Image.new("RGBA", (816, 456), Image.open(pov_path).convert("RGBA").getpixel((0, 0)))
    big = sheet.resize((round(432 / ratio), 432), Image.LANCZOS).convert("RGBA")
    pov.paste(big, ((816 - big.width) // 2, 12))
    save(pov, os.path.join("assets", "ui", "collectibles"), "pov_homework.png")
    save(sheet.resize((64, round(64 * ratio)), Image.BOX), os.path.join("assets", "textures", "props"), "paper_homework.png")

    living = os.path.join("assets", "textures", "livingroom")
    save(load("tv_news.jpg").resize((320, 180), Image.LANCZOS), living, "tv_news.png")
    beach = Image.new("RGB", (166, 126), (246, 242, 230))
    beach.paste(load("photo_beach.jpg").resize((160, 120), Image.LANCZOS), (3, 3))
    save(beach, living, "family_photo.png")

    # Miniaturas del inventario.
    ui = os.path.join("assets", "ui", "collectibles")
    bag = native("backpack.jpg", holes=False)
    bag_alpha = defringe(cut("backpack.jpg", holes=200))
    save(icon(bag_alpha.resize((bag.width, bag.height), Image.NEAREST)), ui, "icon_backpack.png")
    back = Image.open(os.path.join(ui, "pov_backpack.png")).convert("RGBA").getpixel((0, 0))
    view = Image.new("RGBA", (816, 456), back)
    large = bag_alpha.resize((round(bag_alpha.width * 400 / bag_alpha.height), 400), Image.LANCZOS)
    view.alpha_composite(large, ((816 - large.width) // 2, 28))
    save(view, ui, "pov_backpack.png")
    paper_thumb = sheet.resize((round(120 / ratio), 120), Image.LANCZOS).convert("RGBA")
    save(icon(paper_thumb, 128, 120), ui, "icon_homework.png")

    photo = load("pc_photo.png")
    w = round(photo.height * 1120 / 640)
    left = (photo.width - w) // 2
    save(photo.crop((left, 0, left + w, photo.height)).resize((1120, 640), Image.LANCZOS),
         os.path.join("assets", "ui", "computer"), "wallpaper_selfie.png")


if __name__ == "__main__":
    main()
