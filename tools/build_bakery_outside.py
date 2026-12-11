"""Calle de enfrente de la panadería (textura del escaparate).

Uso: python tools/build_bakery_outside.py <imagen_fuente> [--sunset]

- Recorta la fuente a la proporción del plano exterior (14 x 7.5 m).
- La reduce a su rejilla nativa de pixel-art (mediana por celda, sin mezclar colores).
- Por defecto la grada a luz de mediodía suave (coherente con bakery.tscn):
  cielo despejado y claro, ventanas que reflejan en lugar de estar encendidas
  y ladrillo sin la dominante naranja del atardecer. Con --sunset conserva el ocaso.
"""
import sys
import warnings

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = "assets/textures/bakery/outside.png"
W, H = 320, 171  # 14 x 7.5 m -> 1.87:1, rejilla nativa de la fuente (~8.5 px por celda).
warnings.filterwarnings("ignore", category=RuntimeWarning)
LUMA = np.array([0.299, 0.587, 0.114], np.float32)


def pixelate(a: np.ndarray) -> np.ndarray:
	sh, sw = a.shape[:2]
	out = np.zeros((H, W, 3), np.uint8)
	for j in range(H):
		y0, y1 = int(j * sh / H), int((j + 1) * sh / H)
		cy0, cy1 = y0 + (y1 - y0) // 4, y1 - (y1 - y0) // 4
		for i in range(W):
			x0, x1 = int(i * sw / W), int((i + 1) * sw / W)
			# Núcleo central de la celda: evita contaminar con la celda vecina.
			cx0, cx1 = x0 + (x1 - x0) // 4, x1 - (x1 - x0) // 4
			out[j, i] = np.median(a[cy0:cy1, cx0:cx1].reshape(-1, 3), axis=0)
	return out


def flood(ok: np.ndarray, seeds: np.ndarray, step: np.ndarray | None = None, f: np.ndarray | None = None, tol: float = 0.0) -> np.ndarray:
	"""Relleno 4-conexo desde seeds por los píxeles ok (y con salto de color < tol si se da f)."""
	mask = seeds & ok
	while True:
		grow = np.zeros_like(mask)
		for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			nb = np.roll(mask, (dy, dx), axis=(0, 1))
			if dy == 1: nb[0] = False
			if dy == -1: nb[-1] = False
			if dx == 1: nb[:, 0] = False
			if dx == -1: nb[:, -1] = False
			if f is not None:
				d = np.abs(f - np.roll(f, (dy, dx), axis=(0, 1))).sum(axis=2)
				nb &= d < tol
			grow |= nb
		new = mask | (grow & ok)
		if (new == mask).all():
			return mask
		mask = new


def sky_mask(img: np.ndarray) -> np.ndarray:
	f = img.astype(np.float32)
	seeds = np.zeros(img.shape[:2], bool)
	seeds[0] = True
	sky = flood(np.ones(img.shape[:2], bool), seeds, f=f, tol=30.0)
	# Quita las fugas por los bordes de los edificios: lo que no se parece al cielo de alrededor.
	for _ in range(2):
		ref = np.stack([ndimage.generic_filter(np.where(sky, f[..., k], np.nan), np.nanmedian, size=9, mode="nearest") for k in range(3)], axis=2)
		lum = f @ LUMA
		sky &= (np.abs(f - ref).sum(axis=2) < 45.0) | (lum > 215.0)
		sky = flood(sky, seeds)
	# El sol y su halo entre los edificios: claros y cálidos, unidos al cielo.
	lum = f @ LUMA
	bright = (lum > 175.0) & ((f[..., 0] - f[..., 2]) > 20.0)
	sky = flood(sky | bright, sky)
	return ndimage.binary_fill_holes(sky)


def window_glass(img: np.ndarray, sky: np.ndarray) -> np.ndarray:
	"""Cristales encendidos por el ocaso: zonas cálidas cerradas por el marco oscuro, del tamaño de una ventana."""
	f = img.astype(np.float32) / 255.0
	r, g, b = f[..., 0], f[..., 1], f[..., 2]
	lum = f @ LUMA
	warm = (r > 0.55) & ((r - b) > 0.16) & (lum > 0.36) & ~sky
	lab, n = ndimage.label(warm)
	near = ndimage.binary_dilation(sky, iterations=3)
	dark = lum < 0.30
	out = np.zeros_like(warm)
	for k, sl in enumerate(ndimage.find_objects(lab), start=1):
		hgt, wid = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
		comp = lab[sl] == k
		if wid <= 12 and hgt <= 20 and comp.sum() >= 3 and not near[sl][comp].any():
			# Debe estar rodeada sobre todo por el marco oscuro de la ventana (no hojas ni ladrillo).
			full = lab == k
			ring = ndimage.binary_dilation(full, iterations=1) & ~full
			if ((r - b)[sl][comp] > 0.28).any() and dark[ring].mean() > 0.3:
				out[sl] |= comp
	return out


def midday(img: np.ndarray, sky: np.ndarray, glass: np.ndarray, rim: np.ndarray) -> np.ndarray:
	h, w = img.shape[:2]
	f = img.astype(np.float32) / 255.0
	lum = f @ LUMA
	# Balance de blancos: quita la dominante naranja y desatura un poco.
	f = f * np.array([0.90, 0.96, 1.10], np.float32)
	grey = (f @ LUMA)[..., None]
	f = grey + (f - grey) * 0.82
	# Canto de los edificios que daba al sol: sin el contraluz naranja.
	grey = (f @ LUMA)[..., None]
	# rim es un peso 0..1 que cae con la distancia al hueco del sol.
	rw = rim[..., None]
	f = f + ((grey * 0.94 + (f - grey) * 0.45) - f) * rw
	f = np.clip(f * 1.04 + 0.015, 0.0, 1.0)
	# Ventanas encendidas por el ocaso -> cristal de día que refleja el cielo.
	glass_dark = np.array([0.44, 0.52, 0.60], np.float32)
	glass_lit = np.array([0.74, 0.83, 0.89], np.float32)
	t = np.clip((lum - 0.55) / 0.4, 0.0, 1.0)[..., None]
	f = np.where(glass[..., None], glass_dark + (glass_lit - glass_dark) * t, f)
	# Cielo de mediodía: azul claro arriba, bruma pálida en el horizonte, en bandas de 2 texels.
	rows = np.where(sky.any(axis=1))[0]
	bottom = rows.max() if len(rows) else h - 1
	v = np.clip(np.arange(h, dtype=np.float32) / max(bottom, 1), 0.0, 1.0)
	v = np.floor(v * bottom / 2.0) * 2.0 / max(bottom, 1)
	top = np.array([0.60, 0.77, 0.90], np.float32)
	hor = np.array([0.88, 0.91, 0.89], np.float32)
	grad = top + (hor - top) * v[:, None]
	f = np.where(sky[..., None], np.broadcast_to(grad[:, None, :], (h, w, 3)), f)
	return (f * 255.0 + 0.5).astype(np.uint8)


def main() -> None:
	src = Image.open(sys.argv[1]).convert("RGB")
	sw, sh = src.size
	ch = round(sw * H / W)
	# Se recorta arriba (cielo) y se conserva la calle y los árboles.
	top = max(0, sh - ch - 20)
	img = pixelate(np.asarray(src.crop((0, top, sw, top + ch))))
	if "--sunset" not in sys.argv:
		sky = sky_mask(img)
		glass = window_glass(img, sky)
		f = img.astype(np.float32) / 255.0
		# Contraluz naranja junto al hueco del sol: peso suave por distancia, sin tocar el follaje.
		dist = ndimage.distance_transform_edt(~sky)
		warmth = np.clip(((f[..., 0] - f[..., 2]) - 0.12) / 0.2, 0.0, 1.0)
		foliage = f[..., 1] > f[..., 0]
		rim = np.clip(1.0 - dist / 22.0, 0.0, 1.0) * warmth * ~(sky | glass | foliage)
		rim = rim.astype(np.float32)
		img = midday(img, sky, glass, rim)
		print("sky", int(sky.sum()), "glass", int(glass.sum()))
	Image.fromarray(img, "RGB").save(OUT)
	print("ok", W, H)


if __name__ == "__main__":
	main()
