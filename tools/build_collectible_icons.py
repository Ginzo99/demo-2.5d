"""Genera los iconos de los coleccionables (128×128, fondo transparente) a partir de las imágenes POV.

Uso: python tools/build_collectible_icons.py <pov_movil.jpg> <pov_carta.jpg> [carpeta_salida]
"""
import sys
import os
import numpy as np
from PIL import Image, ImageDraw

SIZE = 128
F = 1.068  # Las coordenadas de recorte se midieron sobre la imagen mostrada a 2576 px de ancho.


def _skin(a: np.ndarray) -> np.ndarray:
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (r > 140) & (r > g + 25) & (g > b + 10) & (b < 140)


def card_icon(path: str) -> Image.Image:
    src = Image.open(path).convert("RGB")
    crop = src.crop((int(936 * F), int(234 * F), int(1628 * F), int(1152 * F)))
    a = np.asarray(crop).astype(int)
    h, w = a.shape[:2]
    # Dedos en el marco: se rellenan con el color del marco más cercano de la misma fila.
    band = np.zeros((h, w), bool)
    m = int(min(h, w) * 0.1)
    band[:m] = band[-m:] = True
    band[:, :m] = band[:, -m:] = True
    bad = _skin(a) & band
    out = a.copy()
    for y in range(h):
        xs = np.nonzero(bad[y])[0]
        if xs.size == 0:
            continue
        good = np.nonzero(~bad[y] & band[y])[0]
        if good.size == 0:
            continue
        for x in xs:
            out[y, x] = a[y, good[np.argmin(np.abs(good - x))]]
    card = Image.fromarray(out.astype(np.uint8))
    ch = SIZE - 8
    cw = int(round(ch * w / h))
    card = card.resize((cw, ch), Image.LANCZOS)
    mask = Image.new("L", (cw, ch), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, cw - 1, ch - 1), radius=5, fill=255)
    icon = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (cw, ch), (0, 0, 0, 90))
    icon.paste(shadow, ((SIZE - cw) // 2 + 3, 7), mask)
    icon.paste(card, ((SIZE - cw) // 2, 4), mask)
    return icon


def phone_icon(path: str) -> Image.Image:
    src = Image.open(path).convert("RGB")
    # Pantalla rota sin el pulgar (que tapa el lado derecho).
    screen = src.crop((int(720 * F), int(430 * F), int(1720 * F), int(1000 * F)))
    screen = screen.rotate(90, expand=True)  # Vertical.
    bw, bh = 62, 116
    body = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    x0 = (SIZE - bw) // 2
    y0 = (SIZE - bh) // 2
    d.rounded_rectangle((x0 + 3, y0 + 4, x0 + bw + 2, y0 + bh + 3), radius=10, fill=(0, 0, 0, 90))
    d.rounded_rectangle((x0, y0, x0 + bw - 1, y0 + bh - 1), radius=10, fill=(42, 42, 50, 255))
    d.rounded_rectangle((x0, y0, x0 + bw - 1, y0 + bh - 1), radius=10, outline=(118, 116, 128, 255), width=2)
    sw, sh = bw - 10, bh - 16
    scr = screen.resize((sw, sh), Image.LANCZOS)
    smask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(smask).rounded_rectangle((0, 0, sw - 1, sh - 1), radius=6, fill=255)
    body.paste(scr, (x0 + 5, y0 + 8), smask)
    d.rounded_rectangle((x0 + bw // 2 - 7, y0 + 3, x0 + bw // 2 + 7, y0 + 6), radius=2, fill=(20, 20, 24, 255))
    d.rectangle((x0 + bw - 1, y0 + 30, x0 + bw + 1, y0 + 44), fill=(90, 88, 98, 255))
    return body


def main() -> None:
    out_dir = sys.argv[3] if len(sys.argv) > 3 else "assets/ui/collectibles"
    phone_icon(sys.argv[1]).save(os.path.join(out_dir, "icon_phone.png"))
    card_icon(sys.argv[2]).save(os.path.join(out_dir, "icon_card.png"))
    print("ok")


if __name__ == "__main__":
    main()
