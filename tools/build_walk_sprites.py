"""Genera los sprites de caminar del Player a partir de los vídeos de referencia (fondo claro).

Uso (requiere numpy, pillow, scipy, imageio, imageio-ffmpeg):
    python tools/build_walk_sprites.py <video_frente> <video_lateral_derecha> <video_espaldas> [carpeta_salida]

- Quita el fondo (comparado con el color de cada fila en los bordes) y la sombra del suelo.
- Toma 4 fotogramas clave por dirección: contacto → paso → contacto → paso (un ciclo completo).
- Recorte fijo por vídeo: se conserva el balanceo natural del cuerpo; el suelo queda en la última fila.
- Misma escala para las tres direcciones (altura de referencia común) y paleta compartida.
- El lateral mira a la derecha; el juego lo voltea (flip_h) para la izquierda.
- idle_* = el fotograma de «paso» (piernas juntas) de cada dirección, para que no haya salto al parar.
"""
import sys
import os
import numpy as np
import scipy.ndimage as nd
import imageio.v3 as iio
from PIL import Image

CANVAS = (128, 262)
BODY_HEIGHT = 252          # Altura del personaje en px (pelo → suela), como los sprites anteriores.
GROUND_Y = CANVAS[1] - 1
PALETTE_COLORS = 72

# (prefijo, fotogramas clave [contacto, paso, contacto, paso], índice del fotograma idle)
DIRECTIONS = {
    "down": ([36, 44, 52, 60], 1),
    "side": ([43, 50, 56, 63], 1),
    "up": ([79, 88, 97, 106], 1),
}


def mask_of(frame: np.ndarray) -> np.ndarray:
    a = frame.astype(float)
    row_bg = np.median(np.concatenate([a[:, :40], a[:, -40:]], axis=1), axis=1)[:, None, :]
    m = np.abs(a - row_bg).max(axis=2) > 14
    lab, n = nd.label(m)
    sizes = nd.sum(m, lab, range(1, n + 1))
    keep = np.zeros(n + 1, bool)
    keep[1:] = sizes > 400
    m = nd.binary_fill_holes(nd.binary_closing(keep[lab], iterations=5))
    # Sombra del suelo: grises claros en la franja de los pies.
    ys, _ = np.nonzero(m)
    top, bot = ys.min(), ys.max()
    ai = frame.astype(int)
    grey = (np.ptp(ai, axis=2) < 18) & (ai.mean(axis=2) > 150)
    zone = np.zeros_like(m)
    zone[bot - int((bot - top) * 0.06):] = True
    m &= ~(grey & zone)
    m = nd.binary_opening(m, iterations=1)
    lab, n = nd.label(m)
    if n > 1:
        sizes = nd.sum(m, lab, range(1, n + 1))
        keep = np.zeros(n + 1, bool)
        keep[1:] = sizes > 300
        m = keep[lab]
    return m


def cut_direction(frames: np.ndarray, keys: list) -> list:
    masks = [mask_of(frames[i]) for i in keys]
    tops, bots, cxs = [], [], []
    for m in masks:
        ys, xs = np.nonzero(m)
        top, bot = ys.min(), ys.max()
        tops.append(top)
        bots.append(bot)
        cxs.append(np.median(xs[ys < top + (bot - top) * 0.45]))
    ground = max(bots)
    height = ground - min(tops)
    scale = BODY_HEIGHT / height
    cx = float(np.median(cxs))
    out = []
    for i, m in zip(keys, masks):
        rgba = np.dstack([frames[i], (m * 255).astype(np.uint8)])
        img = Image.fromarray(rgba, "RGBA")
        # Recorte fijo centrado en el torso, con el suelo abajo.
        w_src = CANVAS[0] / scale
        h_src = CANVAS[1] / scale
        box = (cx - w_src / 2, ground + 1 - h_src + (CANVAS[1] - 1 - GROUND_Y) / scale, cx + w_src / 2, ground + 1)
        crop = img.transform((CANVAS[0] * 4, CANVAS[1] * 4), Image.EXTENT, box, Image.BILINEAR)
        out.append(_downsample(crop))
    return out


def _downsample(big: Image.Image) -> Image.Image:
    """Reduce ×4 con color premultiplicado (sin halos blancos) y alfa binaria nítida."""
    a = np.asarray(big).astype(float) / 255.0
    rgb = a[..., :3] * a[..., 3:4]
    h, w = a.shape[0] // 4, a.shape[1] // 4
    rgb = rgb.reshape(h, 4, w, 4, 3).mean(axis=(1, 3))
    alpha = a[..., 3].reshape(h, 4, w, 4).mean(axis=(1, 3))
    col = np.where(alpha[..., None] > 0.01, rgb / np.maximum(alpha[..., None], 1e-6), 0.0)
    solid = alpha > 0.45
    col = np.clip(col * 255, 0, 255)
    # Limpieza de halo: píxeles del borde casi blancos/grises (restos de fondo o sombra) fuera.
    lum = col.mean(axis=2)
    sat = col.max(axis=2) - col.min(axis=2)
    feet = np.zeros_like(solid)
    feet[-14:] = True
    for _ in range(3):
        edge = solid & ~nd.binary_erosion(solid)
        fringe = edge & (sat < 22) & ((lum > 215) | (feet & (lum > 150)))
        solid &= ~fringe
    solid = clean_fringe(col, solid)
    res = np.dstack([col, solid * 255]).astype(np.uint8)
    return Image.fromarray(res, "RGBA")


def clean_fringe(col: np.ndarray, solid: np.ndarray, passes: int = 4) -> np.ndarray:
    """Quita los puntitos claros del contorno (fondo mezclado con el borde oscuro) y los huecos
    claros pequeños encerrados entre zonas oscuras (fondo entre las piernas)."""
    lum = col.mean(axis=2)
    sat = col.max(axis=2) - col.min(axis=2)
    for _ in range(passes):
        inner = nd.binary_erosion(solid)
        edge = solid & ~inner
        # Luminancia media de los vecinos interiores (ventana 5×5).
        lum_in = nd.uniform_filter(np.where(inner, lum, 0.0), 5)
        cnt_in = nd.uniform_filter(inner.astype(float), 5)
        mean_in = np.where(cnt_in > 0.04, lum_in / np.maximum(cnt_in, 1e-6), lum)
        lighter = edge & (sat < 45) & (lum > mean_in + 28) & (lum > 95)
        # Píxeles sueltos (casi sin vecinos opacos).
        lonely = solid & (nd.uniform_filter(solid.astype(float), 3) < 0.4)
        removed = lighter | lonely
        if not removed.any():
            break
        solid = solid & ~removed
    # Rendijas finas de fondo dentro de zonas oscuras (entre las piernas): grises mucho más
    # claros que su entorno oscuro.
    for _ in range(2):
        lum_s = nd.uniform_filter(np.where(solid, lum, 0.0), 7)
        cnt_s = nd.uniform_filter(solid.astype(float), 7)
        mean_s = lum_s / np.maximum(cnt_s, 1e-6)
        streak = solid & (sat < 35) & (lum > mean_s + 45) & (mean_s < 95)
        if not streak.any():
            break
        solid = solid & ~streak
    # Huecos claros pequeños rodeados de oscuro (fondo entre las piernas).
    bright = solid & (lum > 200) & (sat < 20)
    lab, n = nd.label(bright)
    for i in range(1, n + 1):
        region = lab == i
        size = int(region.sum())
        if size > 60:
            continue
        ring = nd.binary_dilation(region, iterations=2) & ~region & solid
        if ring.any() and lum[ring].mean() < 95:
            solid = solid & ~region
    return solid


def apply_palette(images: list) -> list:
    """Paleta común a todos los fotogramas: menos ruido de compresión y sin parpadeo de color."""
    strip = Image.new("RGB", (CANVAS[0] * len(images), CANVAS[1]), (0, 0, 0))
    for k, im in enumerate(images):
        strip.paste(im.convert("RGB"), (k * CANVAS[0], 0), im)
    pal = strip.quantize(colors=PALETTE_COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    out = []
    for im in images:
        q = im.convert("RGB").quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
        res = np.dstack([np.asarray(q), np.asarray(im)[..., 3]])
        out.append(Image.fromarray(res, "RGBA"))
    return out


def main() -> None:
    videos = dict(zip(["down", "side", "up"], sys.argv[1:4]))
    out_dir = sys.argv[4] if len(sys.argv) > 4 else "assets/sprites/player"
    results = {}
    for direction, (keys, idle_index) in DIRECTIONS.items():
        frames = iio.imread(videos[direction])
        results[direction] = (cut_direction(frames, keys), idle_index)
    flat = [im for imgs, _ in results.values() for im in imgs]
    flat = apply_palette(flat)
    k = 0
    for direction, (imgs, idle_index) in results.items():
        for i in range(len(imgs)):
            flat[k + i].save(os.path.join(out_dir, f"walk_{direction}_{i}.png"))
        flat[k + idle_index].save(os.path.join(out_dir, f"idle_{direction}.png"))
        k += len(imgs)
    print("ok")


if __name__ == "__main__":
    main()
