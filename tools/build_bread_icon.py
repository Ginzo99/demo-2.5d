"""Icono de inventario de la barra de pan.

Uso: python tools/build_bread_icon.py <imagen_fuente> [celdas]

La fuente es pixel-art ampliado sobre fondo claro en una rejilla regular
(por defecto 24 x 24 celdas). Se lee el color del centro de cada celda,
el fondo pasa a transparente y el resultado se amplía con vecino más cercano
a un múltiplo entero, centrado en un lienzo de 128 x 128.
"""
import sys

import numpy as np
from PIL import Image

OUT = "assets/ui/items/icon_bread.png"
CANVAS = 128
FILL = 104  # Margen alrededor para que no llene la casilla.


def main() -> None:
	src = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.int32)
	cells = int(sys.argv[2]) if len(sys.argv) > 2 else 24
	h, w = src.shape[:2]
	bg = np.median(np.concatenate([src[:8].reshape(-1, 3), src[-8:].reshape(-1, 3)]), axis=0)
	px = np.zeros((cells, cells, 4), np.uint8)
	for j in range(cells):
		for i in range(cells):
			y0, y1 = int((j + 0.3) * h / cells), int((j + 0.7) * h / cells)
			x0, x1 = int((i + 0.3) * w / cells), int((i + 0.7) * w / cells)
			c = np.median(src[y0:y1, x0:x1].reshape(-1, 3), axis=0)
			if np.abs(c - bg).sum() > 30:
				px[j, i, :3] = c
				px[j, i, 3] = 255
	ys, xs = np.where(px[..., 3] > 0)
	px = px[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
	ph, pw = px.shape[:2]
	scale = FILL // max(ph, pw)
	img = Image.fromarray(px, "RGBA").resize((pw * scale, ph * scale), Image.NEAREST)
	out = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
	out.paste(img, ((CANVAS - img.width) // 2, (CANVAS - img.height) // 2))
	out.save(OUT)
	print("ok", pw, ph, "x", scale)


if __name__ == "__main__":
	main()
