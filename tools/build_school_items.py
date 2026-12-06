"""Iconos e imágenes en primera persona de la mochila y los deberes (assets/ui/collectibles/).
Las manos salen de pov_sock.png. Uso: python tools/build_school_items.py (tras prep_vehicles.py)."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont

UI = "assets/ui/collectibles/"
PROPS = "assets/sprites/props/"


def hands():
    """Capas de mano derecha e izquierda extraídas del pov del calcetín (solo píxeles de piel)."""
    a = np.array(Image.open(UI + "pov_sock.png").convert("RGBA")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    skin = ((r - g) > 38) & (r > 95) & ((r - b) > 60)
    a[..., 3] = np.where(skin, 255, 0)
    right = a.copy(); right[:, :470] = 0
    left = a.copy(); left[:300, :] = 0; left[:, 470:] = 0; left[:, :90] = 0
    return Image.fromarray(right.astype(np.uint8)), Image.fromarray(left.astype(np.uint8))


def icon(img, size=128, fit=118):
    s = min(fit / img.width, fit / img.height)
    s = int(s) if s >= 1 else s
    w, h = max(1, round(img.width * s)), max(1, round(img.height * s))
    im = img.resize((w, h), Image.NEAREST)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(im, ((size - w) // 2, (size - h) // 2))
    return out


def pov(item, item_pos, hands_pair):
    bg = Image.new("RGBA", (816, 456), (6, 6, 8, 255))
    bg.alpha_composite(item, item_pos)
    for h in hands_pair:
        bg.alpha_composite(h)
    return bg


def backpack():
    bag = Image.open(PROPS + "backpack_native.png")
    icon(bag).save(UI + "icon_backpack.png")
    big = bag.resize((bag.width * 4, bag.height * 4), Image.NEAREST)  # 372 x 432
    # Sin manos: solo el objeto, centrado (las manos son solo para los coleccionables).
    pov(big, ((816 - big.width) // 2, (456 - big.height) // 2), ()).save(UI + "pov_backpack.png")


def font(size):
    try:
        return ImageFont.truetype("C:/Windows/Fonts/consola.ttf", size)
    except Exception:
        return ImageFont.load_default()


def sheet(w, h, lines=True):
    """Hoja de papel de píxeles gruesos con texto de mates y «EXAMEN EL VIERNES» subrayado."""
    s = 4
    cw, ch = w // s, h // s
    im = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, cw - 1, ch - 1], fill=(236, 230, 210, 255), outline=(120, 110, 100, 255))
    d.rectangle([1, ch - 3, cw - 2, ch - 2], fill=(208, 200, 180, 255))
    d.line([(5, 3), (5, ch - 4)], fill=(210, 120, 120, 255))  # Margen rojo.
    for y in range(12, ch - 6, 5):
        d.line([(1, y), (cw - 2, y)], fill=(176, 196, 222, 255))
    fnt = ImageFont.load_default()
    d.text((9, 2), "Tema 5", fill=(40, 50, 120, 255), font=fnt)
    for i, t in enumerate(["2x + 3 = 11", "x = 4 ?", "x2 - 5x + 6", "(x-2)(x-3)"]):
        d.text((9, 14 + i * 10), t, fill=(50, 60, 130, 255), font=fnt)
    ty = int(ch * 0.56)
    d.text((22, ty), "EXAMEN", fill=(210, 40, 40, 255), font=fnt)
    d.text((22, ty + 10), "EL VIERNES", fill=(210, 40, 40, 255), font=fnt)
    for k in range(3):
        yy = ty + 21 + k * 2
        d.line([(20, yy + (k % 2)), (cw - 12, yy - (k == 2))], fill=(210, 40, 40, 255))
    return im.resize((cw * s, ch * s), Image.NEAREST)


def homework():
    # Icono: carpeta azul con hojas asomando y banda roja.
    ic = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(ic)
    d.rectangle([5, 6, 24, 25], fill=(236, 230, 210, 255), outline=(110, 100, 90, 255))
    d.rectangle([8, 3, 27, 22], fill=(244, 238, 220, 255), outline=(110, 100, 90, 255))
    for y in (7, 10, 13):
        d.line([(10, y), (25, y)], fill=(80, 100, 170, 255))
    d.rectangle([3, 12, 28, 28], fill=(52, 96, 168, 255), outline=(24, 48, 96, 255))
    d.rectangle([4, 13, 27, 15], fill=(84, 128, 200, 255))
    d.rectangle([12, 19, 19, 23], fill=(222, 70, 60, 255), outline=(120, 30, 30, 255))
    ic = ic.resize((128, 128), Image.NEAREST)
    ic.save(UI + "icon_homework.png")
    paper = sheet(340, 420)
    pov(paper, ((816 - paper.width) // 2, (456 - paper.height) // 2), ()).save(UI + "pov_homework.png")


backpack()
homework()
print("ok")
