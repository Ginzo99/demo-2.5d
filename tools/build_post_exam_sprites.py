"""Genera los sprites de la secuencia post-examen (ciclos de andar, profesor de espaldas, criaturas).
Uso: python tools/build_post_exam_sprites.py   (desde la raíz del proyecto)"""
import random
from PIL import Image, ImageDraw

KIDS = "assets/sprites/kids/"
OUT = "assets/sprites/post_exam/"
BATTLE = "assets/sprites/battle/"


def load(path: str) -> Image.Image:
    return Image.open(path).convert("RGBA")


def shift_region(img: Image.Image, box: tuple, dx: int, dy: int) -> Image.Image:
    """Mueve una zona rectangular (y sobrescribe lo que había debajo de su nueva posición)."""
    out = img.copy()
    region = img.crop(box)
    clear = Image.new("RGBA", region.size, (0, 0, 0, 0))
    out.paste(clear, (box[0], box[1]))
    out.alpha_composite(region, (box[0] + dx, box[1] + dy))
    return out


def walk_cycle(base: Image.Image, hip_y: int, mid_x: int, lift: int = 6, stride: int = 4) -> list:
    """4 fotogramas: paso con una pierna, paso intermedio, paso con la otra, paso intermedio."""
    w, h = base.size
    frames = []
    for phase in range(4):
        f = base.copy()
        if phase in (0, 2):
            left = phase == 0
            x0, x1 = (0, mid_x) if left else (mid_x, w)
            # pierna adelantada: el pie baja un poco; pierna atrasada: se levanta y se retrasa
            f = shift_region(f, (x0, hip_y + 30, x1, h), -stride if left else stride, -lift)
            other = (mid_x, w) if left else (0, mid_x)
            f = shift_region(f, (other[0], hip_y + 30, other[1], h), stride if left else -stride, 0)
        bob = -1 if phase in (1, 3) else 0
        f = shift_region(f, (0, 0, w, h), 0, bob) if bob else f
        frames.append(f)
    return frames


def hair_back(front: Image.Image) -> Image.Image:
    """Profesor visto de espaldas: la cara se cubre de pelo, el cuello de la camisa y la corbata
    desaparecen bajo el jersey."""
    img = front.copy()
    px = img.load()
    rnd = random.Random(7)
    hair_all = sorted([px[x, y] for y in range(14, 34) for x in range(40, 90)
                       if px[x, y][3] > 200 and abs(px[x, y][0] - px[x, y][1]) < 14 and px[x, y][0] > 110], key=lambda c: c[0])
    hair = [hair_all[len(hair_all) // 2], hair_all[len(hair_all) * 3 // 5]]
    sw_all = sorted([px[x, y] for y in range(110, 130) for x in range(36, 60)
                     if px[x, y][3] > 200 and px[x, y][0] > px[x, y][2] + 25 and 80 < px[x, y][0] < 170], key=lambda c: c[0])
    sweater = [sw_all[len(sw_all) // 2], sw_all[len(sw_all) // 2 + len(sw_all) // 6]]

    def pick(pool: list, x: int, y: int) -> tuple:
        return pool[((x // 5) + (y // 4)) % len(pool)]
    # cara -> pelo canoso liso con variación mínima
    src = front.load()
    base = hair[0]
    for y in range(24, 72):
        for x in range(40, 90):
            if px[x, y][3] > 200 and ((x - 64) / 23.0) ** 2 + ((y - 50) / 24.0) ** 2 <= 1.0:
                d = ((x // 2 * 7 + y // 2 * 13) % 3 - 1) * 7
                px[x, y] = (min(max(base[0] + d, 0), 255), min(max(base[1] + d, 0), 255), min(max(base[2] + d, 0), 255), 255)
    # cuello de pico, camisa y corbata -> jersey (se copia la tela de la barriga, que es lisa)
    for y in range(66, 110):
        for x in range(46, 84):
            r, g, b, a = px[x, y]
            if a > 200 and (min(r, g, b) > 170 or (g > r and g > b) or (r > 150 and g > 105 and b < 130 and y < 90)):
                px[x, y] = src[70 + (x % 20), 106 + (y % 18)]
    for y in range(70, 106):
        for x in range(48, 82):
            if px[x, y][3] > 200:
                px[x, y] = src[70 + (x % 20), 106 + (y % 18)]
    # libro y mano del brazo delantero: de espaldas no se ven -> se copia la manga contraria
    for y in range(92, 138):
        for x in range(26, 62):
            if px[x, y][3] > 200 and not (66 < x < 70 and False):
                px[x, y] = src[127 - x, y]
    return img


def make_walkers() -> None:
    teacher = load("assets/sprites/classroom/teacher_idle_down.png")
    back = hair_back(teacher)
    back.save(OUT + "harris_idle_up.png")
    teacher.save(OUT + "harris_idle_down.png")
    for i, f in enumerate(walk_cycle(back, 140, 64)):
        f.save(OUT + "harris_walk_up_%d.png" % i)
    for i, f in enumerate(walk_cycle(teacher, 140, 64)):
        f.save(OUT + "harris_walk_down_%d.png" % i)
    for name, src, hip, mid in (("brock", "stand_hoodie", 142, 64), ("toby", "stand_chris", 138, 64)):
        base = load(KIDS + src + ".png")
        base.save(OUT + name + "_idle_down.png")
        for i, f in enumerate(walk_cycle(base, hip, mid)):
            f.save(OUT + "%s_walk_down_%d.png" % (name, i))


def rect(d: ImageDraw.ImageDraw, box: tuple, fill: tuple, outline: tuple = None) -> None:
    d.rectangle(box, fill=fill, outline=outline)


def calculator() -> Image.Image:
    img = Image.new("RGBA", (56, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ink = (22, 22, 32, 255)
    rect(d, (8, 4, 47, 59), (62, 68, 84, 255), ink)
    rect(d, (9, 5, 46, 7), (110, 118, 140, 255))
    rect(d, (9, 8, 10, 58), (84, 92, 110, 255))
    rect(d, (13, 10, 42, 26), (168, 208, 150, 255), ink)
    rect(d, (14, 11, 41, 13), (196, 232, 176, 255))
    # ojos y sonrisa en la pantalla
    rect(d, (19, 15, 22, 20), (24, 40, 24, 255))
    rect(d, (32, 15, 35, 20), (24, 40, 24, 255))
    rect(d, (21, 22, 33, 22), (24, 40, 24, 255))
    rect(d, (20, 21, 20, 21), (24, 40, 24, 255))
    rect(d, (34, 21, 34, 21), (24, 40, 24, 255))
    cols = [(160, 166, 180), (160, 166, 180), (160, 166, 180), (236, 150, 48)]
    for row in range(4):
        for col in range(4):
            x, y = 13 + col * 8, 30 + row * 7
            c = cols[col] if row < 3 else ((90, 200, 110) if col == 3 else (160, 166, 180))
            rect(d, (x, y, x + 5, y + 4), c + (255,), ink)
    rect(d, (14, 60, 20, 62), ink)
    rect(d, (35, 60, 41, 62), ink)
    return img


def sandwich() -> Image.Image:
    img = Image.new("RGBA", (64, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ink = (48, 28, 14, 255)
    # pan de arriba (con mordisco)
    d.ellipse((6, 4, 57, 26), fill=(214, 156, 84, 255), outline=ink)
    d.ellipse((8, 5, 50, 14), fill=(232, 182, 108, 255))
    for x, y in ((18, 9), (28, 7), (38, 10), (24, 14), (44, 13)):
        d.rectangle((x, y, x + 1, y), fill=(250, 232, 190, 255))
    d.ellipse((46, -2, 66, 14), fill=(0, 0, 0, 0))
    # lechuga, tomate, queso, jamón
    for i, x in enumerate(range(5, 58, 6)):
        d.ellipse((x, 25 + (i % 2), x + 9, 31 + (i % 2)), fill=(104, 176, 72, 255), outline=(52, 108, 44, 255))
    d.rectangle((8, 30, 55, 34), fill=(220, 70, 56, 255), outline=(120, 30, 24, 255))
    d.rectangle((6, 34, 57, 37), fill=(248, 206, 72, 255), outline=(150, 110, 20, 255))
    d.rectangle((8, 37, 55, 40), fill=(236, 140, 150, 255), outline=(150, 70, 84, 255))
    d.rounded_rectangle((7, 40, 56, 50), radius=4, fill=(206, 146, 76, 255), outline=ink)
    # cara pícara
    for ex in (21, 36):
        d.rectangle((ex, 31, ex + 5, 36), fill=(255, 255, 255, 255), outline=ink)
        d.rectangle((ex + 2, 33, ex + 4, 36), fill=ink)
    d.line((19, 29, 26, 31), fill=ink, width=1)
    d.line((41, 29, 34, 31), fill=ink, width=1)
    d.rectangle((26, 42, 37, 43), fill=ink)
    return img


def main() -> None:
    make_walkers()
    calculator().save(BATTLE + "calculadora.png")
    sandwich().save(BATTLE + "bocadillo.png")
    print("sprites generados")


main()
