"""Texturas pixel art (80 px/m, tinta oscura) para el mobiliario 3D del pasillo: taquillas, fuente y extintor.
Uso: python tools/build_school_props_tex.py"""
import random
from PIL import Image, ImageDraw

OUT = "assets/textures/school/"
INK = (31, 34, 51, 255)


def hexc(s, a=255):
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def sh(c, k):
    return (max(0, min(255, int(c[0] * k))), max(0, min(255, int(c[1] * k))), max(0, min(255, int(c[2] * k))), 255)


def R(d, x0, y0, x1, y1, c):
    d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=c)


def bevel(d, x0, y0, x1, y1, base, k=0.12, up=True):
    """Panel en relieve: luz arriba-izquierda y sombra abajo-derecha (o hundido si up=False)."""
    hi, lo = (1.0 + k * 2, 1.0 - k * 2.2) if up else (1.0 - k * 2.2, 1.0 + k * 2)
    R(d, x0, y0, x1, y1, base)
    R(d, x0, y0, x1, y0 + 1, sh(base, hi)); R(d, x0, y0, x0 + 1, y1, sh(base, hi))
    R(d, x0, y1 - 1, x1, y1, sh(base, lo)); R(d, x1 - 1, y0, x1, y1, sh(base, lo))


BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def dither_fill(d, x0, y0, x1, y1, base, k_left=1.14, k_right=0.84, levels=4, seed=0):
    """Degradado horizontal tramado (Bayer 4x4): sombreado pixel art mínimo, luz a la izquierda."""
    w = max(1, x1 - x0)
    for y in range(y0, y1):
        for x in range(x0, x1):
            t = (x - x0) / w
            v = (k_left + (k_right - k_left) * t)
            q = (v - k_right) / (k_left - k_right) * (levels - 1)   # 0..levels-1
            lo = int(q)
            frac = q - lo
            step = lo + (1 if frac * 16 > BAYER[y % 4][x % 4] else 0)
            k = k_right + (k_left - k_right) * min(step, levels - 1) / (levels - 1)
            d.point((x, y), fill=sh(base, k))


def locker(name, base, variant, seed):
    rng = random.Random(seed)
    w, h = 26, 144
    im = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(im)
    dither_fill(d, 0, 0, w, h, base, 1.16, 0.82)
    R(d, 1, 1, w - 1, 2, sh(base, 1.22))                         # Canto superior iluminado
    # Rejillas: solo tres ranuras arriba.
    for k in range(3):
        y = 16 + k * 5
        R(d, 6, y, w - 6, y + 2, sh(base, 0.42))
    # Junta suave y tirador pequeño de acero.
    R(d, 3, 70, w - 3, 71, sh(base, 0.72))
    R(d, w - 8, 82, w - 5, 94, hexc("6f7886"))
    R(d, w - 7, 83, w - 6, 93, hexc("dfe5ee"))
    R(d, 9, 5, 17, 8, hexc("e8c25a"))                          # Chapa de número
    if variant == 1:
        R(d, 6, 100, 12, 106, hexc("ffd84d")); d.rectangle([6, 100, 11, 105], outline=sh(base, 0.4))
    elif variant == 2:
        for _ in range(4):
            x, y = rng.randint(5, 18), rng.randint(96, 128)
            d.line([x, y, x + 3, y + 1], fill=sh(base, 1.35))
    elif variant == 3:
        R(d, 6, 104, 18, 114, hexc("fffbe8")); d.rectangle([6, 104, 17, 113], outline=hexc("b8b08a"))
        R(d, 8, 107, 16, 108, hexc("6a7080")); R(d, 8, 110, 13, 111, hexc("6a7080"))
    d.rectangle([0, 0, w - 1, h - 1], outline=sh(base, 0.3))
    for (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        im.putpixel((x, y), (0, 0, 0, 0))
    im.save(OUT + name + ".png")


def fountain():
    w, h = 40, 59
    im = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(im)
    dither_fill(d, 0, 0, w, h, hexc("aeb8c6"), 1.12, 0.8)
    R(d, 1, 1, w - 1, 2, hexc("dfe6f0"))
    R(d, 8, 24, w - 8, 26, hexc("5a6270")); R(d, 8, 29, w - 8, 31, hexc("5a6270")); R(d, 8, 34, w - 8, 36, hexc("5a6270"))
    R(d, 8, 7, 14, 13, hexc("c0392b")); d.rectangle([8, 7, 13, 12], outline=INK)       # Pulsador
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    im.save(OUT + "fountain_front.png")
    w, h = 72, 80
    im = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(im)
    for ty in range(5):
        for tx in range(4):
            x0, y0 = tx * 18, ty * 16
            base = hexc("3f9a94") if (tx + ty) % 2 == 0 else hexc("3a918b")
            dither_fill(d, x0, y0, x0 + 18, y0 + 16, base, 1.08, 0.94, 3)
            R(d, x0 + 17, y0, x0 + 18, y0 + 16, hexc("cfe0dc")); R(d, x0, y0 + 15, x0 + 18, y0 + 16, hexc("cfe0dc"))
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    im.save(OUT + "fountain_tiles.png")
    w, h = 46, 37
    im = Image.new("RGBA", (w, h), hexc("d6dde8")); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    d.ellipse([6, 6, w - 7, h - 7], fill=hexc("5a8cc8"), outline=INK)
    d.ellipse([10, 10, w - 20, h - 20], fill=hexc("9cccff"))
    im.save(OUT + "fountain_top.png")


def extinguisher():
    w, h = 64, 46
    im = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(im)
    red = hexc("c4302b")
    # Sombreado tramado alrededor del cilindro con la luz hacia x=16.
    for x in range(w):
        for y in range(h):
            a = min(abs(x - 16), 64 - abs(x - 16)) / 32.0
            v = 1.22 - a * 0.7
            step = max(0, min(3, int((v - 0.52) / 0.7 * 4 + (0.5 if BAYER[y % 4][x % 4] > 7 else 0))))
            d.point((x, y), fill=sh(red, 0.58 + 0.2 * step))
    R(d, 0, 6, w, 8, hexc("e3b02a"))
    R(d, 7, 14, 25, 34, hexc("f4efe0")); d.rectangle([7, 14, 24, 33], outline=INK)
    R(d, 14, 19, 18, 28, hexc("ff8a2a")); R(d, 15, 17, 17, 20, hexc("ff8a2a"))
    im.save(OUT + "ext_tank.png")
    w, h = 29, 62
    im = Image.new("RGBA", (w, h), hexc("f4efe0")); d = ImageDraw.Draw(im)
    R(d, 0, 0, w, 10, hexc("c4302b"))
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    im.save(OUT + "ext_plate.png")


def stairs():
    # Huella (0,4 x 1,4 m): linóleo gris azulado con tramado, ranuras antideslizantes y canto amarillo.
    w, h = 112, 32
    im = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(im)
    dither_fill(d, 0, 0, w, h, hexc("9aa6b8"), 1.06, 0.92, 3)
    for k in range(5):
        R(d, 0, 8 + k * 4, w, 9 + k * 4, hexc("7e8a9e"))
    R(d, 0, 0, w, 4, hexc("e3b02a")); R(d, 0, 4, w, 5, hexc("a8801a"))      # Canto de seguridad
    for x in range(0, w, 8):
        R(d, x, 0, x + 4, 4, hexc("2a2f3a"))
    R(d, 0, 0, w, 1, INK)
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    im.save(OUT + "stair_tread.png")
    # Contrahuella (0,4 x 0,2 m).
    w, h = 32, 16
    im = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(im)
    dither_fill(d, 0, 0, w, h, hexc("6f7a8e"), 1.1, 0.88, 3)
    R(d, 0, 0, w, 2, hexc("c9d1dc"))
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    im.save(OUT + "stair_riser.png")
    # Costado del zócalo de la escalera (azulejo azul oscuro), se repite en vertical.
    w, h = 32, 16
    im = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(im)
    dither_fill(d, 0, 0, w, h, hexc("3a8782"), 1.1, 0.9, 3)
    R(d, 0, 15, w, 16, hexc("b9c9c4")); R(d, 15, 0, 16, 16, hexc("b9c9c4"))
    R(d, 2, 2, 8, 3, hexc("7fc0b8")); R(d, 18, 2, 24, 3, hexc("7fc0b8"))
    d.rectangle([0, 0, w - 1, h - 1], outline=INK)
    im.save(OUT + "stair_side.png")


def main():
    spec = {"blue": hexc("3a79b8"), "red": hexc("c0504a"), "green": hexc("4a9a6a"), "yellow": hexc("d8a53a")}
    for i, (n, c) in enumerate(spec.items()):
        for v in range(4):
            locker(f"locker_{n}_{v}", c, v, 100 + i * 10 + v)
    fountain(); extinguisher(); stairs()


main()
