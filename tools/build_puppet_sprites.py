"""Divide el sprite idle_down del Player en una «marioneta» de dos piezas para las
animaciones de cama (tumbarse / incorporarse / levantarse).

Salida (mismo lienzo 128x262 que el sprite original, en assets/sprites/player/puppet/):
  torso.png / torso_sleep.png / legs.png                 de frente (idle_down): sentarse en el borde
  side_torso.png / side_torso_sleep.png / side_legs.png  de perfil mirando a la derecha (idle_side):
                                                         tumbado boca arriba e incorporado en la cama
  torso = cabeza + camiseta + brazos/manos (filas < HIP_ROW y manos por debajo)
  legs  = vaqueros + pies (desde OVERLAP_ROW: se solapa bajo el torso para no abrir hueco)

Uso: python tools/build_puppet_sprites.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/sprites/player/idle_down.png"
SRC_SIDE = ROOT / "assets/sprites/player/idle_side.png"
OUT = ROOT / "assets/sprites/player/puppet"

HIP_ROW = 146          # Pivote de la cadera (centro del cinturón).
OVERLAP_ROW = 136      # Las piernas empiezan algo más arriba (quedan tapadas por el torso).
HAND_ROWS = (136, 172)  # Manos colgando a los lados.
HAND_LEFT_MAX_X = 42
HAND_RIGHT_MIN_X = 86

# Ojos (filas 42-47) y línea de pestañas al cerrarlos.
EYES = [(55, 62), (68, 77)]
EYE_ROWS = (42, 47)
LASH_ROW = 46
# Perfil: el ojo (filas 42-47, x 72-78) y la mano delante del cuerpo (x 40-76).
SIDE_EYE = (72, 78)
SIDE_EYE_ROWS = (42, 47)
SIDE_HAND_X = (40, 76)


def is_jeans(p: tuple[int, int, int, int]) -> bool:
    r, g, b, a = p
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    return a > 0 and (lum < 70 or (b > r + 8 and lum < 110))


def split(img: Image.Image, side_view: bool = False) -> tuple[Image.Image, Image.Image]:
    w, h = img.size
    src = img.load()
    torso = Image.new("RGBA", (w, h))
    legs = Image.new("RGBA", (w, h))
    t, l = torso.load(), legs.load()
    for y in range(h):
        for x in range(w):
            p = src[x, y]
            if p[3] == 0:
                continue
            if side_view:
                side = SIDE_HAND_X[0] <= x <= SIDE_HAND_X[1]
            else:
                side = x <= HAND_LEFT_MAX_X or x >= HAND_RIGHT_MIN_X
            hand = HAND_ROWS[0] <= y <= HAND_ROWS[1] and side and not is_jeans(p)
            if y < HIP_ROW or hand:
                t[x, y] = p
            if y >= OVERLAP_ROW and not hand:
                l[x, y] = p
    return torso, legs


def close_eyes(torso: Image.Image) -> Image.Image:
    out = torso.copy()
    px = out.load()
    for x0, x1 in EYES:
        for x in range(x0, x1 + 1):
            # Piel de la mejilla justo debajo del ojo.
            skin = px[x, EYE_ROWS[1] + 3]
            if skin[3] == 0:
                continue
            for y in range(EYE_ROWS[0], EYE_ROWS[1] + 1):
                px[x, y] = skin
        # Pestañas: arco suave (extremos una fila más arriba).
        for x in range(x0 + 1, x1):
            edge = x in (x0 + 1, x1 - 1)
            y = LASH_ROW - (1 if edge else 0)
            px[x, y] = (58, 34, 26, 255)
    return out


def close_eye_side(torso: Image.Image) -> Image.Image:
    """Ojo de perfil cerrado: piel encima y una pestaña corta inclinada hacia abajo."""
    out = torso.copy()
    px = out.load()
    x0, x1 = SIDE_EYE
    for x in range(x0, x1 + 1):
        skin = px[x, SIDE_EYE_ROWS[1] + 2]
        for y in range(SIDE_EYE_ROWS[0], SIDE_EYE_ROWS[1] + 1):
            px[x, y] = skin
    lash = (58, 34, 26, 255)
    for i, x in enumerate(range(x0, x1)):
        px[x, 45 + (1 if i >= 4 else 0)] = lash
    return out


def patch_side_legs(legs: Image.Image) -> Image.Image:
    """Rellena con vaquero el hueco que deja la mano (estaba delante de la pierna)."""
    px = legs.load()
    w, _ = legs.size
    ref_row = HAND_ROWS[1] + 4
    left = min(x for x in range(w) if px[x, ref_row][3] > 0)
    for y in range(HIP_ROW, HAND_ROWS[1] + 1):
        row = [px[x, y] for x in range(w)]
        jeans = [x for x in range(left, w) if row[x][3] > 0 and is_jeans(row[x]) and row[x][0] < row[x][2] + 20]
        if not jeans:
            continue
        for x in range(left, jeans[-1]):
            p = row[x]
            reddish = p[3] > 0 and p[0] > p[2] + 20
            if p[3] == 0 or reddish:
                src = next((row[j] for j in range(x + 1, w) if row[j][3] > 0 and row[j][0] < row[j][2] + 20), None)
                if src is not None:
                    px[x, y] = (int(src[0] * 0.9), int(src[1] * 0.9), int(src[2] * 0.9), 255)
    return legs


def drop_specks(img: Image.Image, min_size: int = 6) -> Image.Image:
    """Quita islas de píxeles sueltas que deja el corte."""
    w, h = img.size
    px = img.load()
    seen: set[tuple[int, int]] = set()
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or px[x, y][3] == 0:
                continue
            comp, stack = [], [(x, y)]
            seen.add((x, y))
            while stack:
                cx, cy = stack.pop()
                comp.append((cx, cy))
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and px[nx, ny][3] > 0:
                        seen.add((nx, ny))
                        stack.append((nx, ny))
            if len(comp) < min_size:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)
    return img


def main() -> None:
    img = Image.open(SRC).convert("RGBA")
    torso, legs = split(img)
    torso, legs = drop_specks(torso), drop_specks(legs)
    OUT.mkdir(parents=True, exist_ok=True)
    torso.save(OUT / "torso.png")
    close_eyes(torso).save(OUT / "torso_sleep.png")
    legs.save(OUT / "legs.png")
    side = Image.open(SRC_SIDE).convert("RGBA")
    s_torso, s_legs = split(side, side_view=True)
    s_torso, s_legs = drop_specks(s_torso), drop_specks(patch_side_legs(s_legs))
    s_torso.save(OUT / "side_torso.png")
    close_eye_side(s_torso).save(OUT / "side_torso_sleep.png")
    s_legs.save(OUT / "side_legs.png")
    print("OK ->", OUT)


if __name__ == "__main__":
    main()
