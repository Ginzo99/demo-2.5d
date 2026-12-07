"""Sprites de los alumnos que caminan por el pasillo (vídeos de frente/espaldas con fondo claro).

Uso (numpy, pillow, scipy, imageio, imageio-ffmpeg):
    python tools/build_walker_sprites.py <carpeta_videos> [down|up]

Vídeos: <nombre>_caminando_de_frente.mp4 (o ..._de_espaldas.mp4 con `up`).
- Quita fondo y sombra, detecta un ciclo de paso completo y toma FRAMES fotogramas equiespaciados.
- Genera variantes de color (pelo / ropa / calzado) conservando el sombreado original.
- Salida: assets/sprites/walkers/<nombre>_<variante>_<down|up>.png (tira horizontal de FRAMES).
"""
import colorsys
import os
import sys
import numpy as np
import scipy.ndimage as nd
import imageio.v3 as iio
from PIL import Image

import build_walk_sprites as base
import build_npc_walk_sprites as npc

FRAMES = 8
CANVAS = base.CANVAS
OUT = "assets/sprites/walkers"
NAMES = ["chica", "chico1", "chico2", "chico3"]
HEIGHTS = {"chica": 244, "chico1": 244, "chico2": 254, "chico3": 240}


def mask_of(frame: np.ndarray) -> np.ndarray:
    """Fondo = zona clara y sin color conectada al borde (incluye sombras del suelo)."""
    a = frame.astype(float)
    lum = a.mean(axis=2)
    sat = a.max(axis=2) - a.min(axis=2)
    cand = (sat < 15) & (lum > 160)
    lab, _ = nd.label(cand)
    border = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    bg = np.isin(lab, border[border > 0])
    m = ~bg
    m = nd.binary_opening(m, iterations=1)
    lab, n = nd.label(m)
    sizes = nd.sum(m, lab, range(1, n + 1))
    m = lab == (int(np.argmax(sizes)) + 1)
    # Huecos de fondo encerrados (entre las piernas, brazo-torso): mismo color que el fondo de su fila.
    row_bg = np.median(np.concatenate([a[:, :40], a[:, -40:]], axis=1), axis=1)[:, None, :]
    diff = np.abs(a - row_bg).max(axis=2)
    gaps = m & (sat < 15) & (lum > 160)
    lab, n = nd.label(gaps)
    if n:
        idx = range(1, n + 1)
        hole = np.zeros(n + 1, bool)
        hole[1:] = (nd.sum(gaps, lab, idx) >= 30) & (nd.mean(diff, lab, idx) < 11)
        m &= ~hole[lab]
    return m


def open_leg_gaps(frame: np.ndarray, m: np.ndarray) -> np.ndarray:
    """Chico1: el hueco entre las perneras queda sombreado y encerrado; se vacía por altura."""
    a = frame.astype(float)
    top, bot, _ = box_of(m)
    zone = np.zeros_like(m)
    zone[top + int((bot - top) * 0.52):top + int((bot - top) * 0.9)] = True
    gaps = m & zone & (a.max(axis=2) - a.min(axis=2) < 24) & (a.mean(axis=2) > 165)
    lab, n = nd.label(gaps)
    if n:
        big = np.zeros(n + 1, bool)
        big[1:] = nd.sum(gaps, lab, range(1, n + 1)) >= 12
        m = m & ~nd.binary_dilation(big[lab], iterations=1) | (m & ~zone)
    return m


def steady_face(imgs: list) -> list:
    """Copia la cara del primer fotograma a todos (alineada): sin parpadeos ni bocas que bailan."""
    arr = [np.asarray(im).copy() for im in imgs]
    ref = arr[0]
    ys, xs = np.nonzero(ref[..., 3])
    top, bot = ys.min(), ys.max()
    height = bot - top
    cx = int(np.median(xs[ys < top + height * 0.45]))
    y0, y1, x0, x1 = top + int(height * 0.1), top + int(height * 0.175), cx - 10, cx + 11
    patch = ref[y0:y1, x0:x1].astype(float)
    for k in range(1, len(arr)):
        best = min(((np.abs(arr[k][y0 + j:y1 + j, x0 + i:x1 + i, :3] - patch[..., :3]).mean(), j, i)
                    for j in range(-7, 8) for i in range(-4, 5) if y0 + j >= 0), key=lambda t: t[0])
        _, j, i = best
        target = arr[k][y0 + j:y1 + j, x0 + i:x1 + i]
        both = (target[..., 3] > 0) & (patch[..., 3] > 0)
        target[both] = patch[both].astype(np.uint8)
    return [Image.fromarray(a, "RGBA") for a in arr]


def box_of(m: np.ndarray) -> tuple:
    ys, xs = np.nonzero(m)
    top, bot = ys.min(), ys.max()
    cx = np.median(xs[ys < top + (bot - top) * 0.45])
    return top, bot, float(cx)


def find_cycle(frames: np.ndarray) -> tuple:
    """Ciclo completo: la diferencia de altura entre el pie izquierdo y el derecho oscila una vez."""
    sig = []
    for f in frames:
        m = mask_of(f)
        top, bot, cx = box_of(m)
        c = int(cx)
        left = np.nonzero(m[:, :c].any(axis=1))[0].max()
        right = np.nonzero(m[:, c:].any(axis=1))[0].max()
        sig.append((left - right) / (bot - top))
    s = nd.gaussian_filter1d(np.array(sig), 1.2)
    s = s - nd.uniform_filter1d(s, 60)
    amp = np.percentile(np.abs(s), 90)
    # Cruces por cero ascendentes con histéresis: cada uno marca el inicio de un ciclo.
    starts, armed = [], False
    for i, v in enumerate(s):
        if v < -amp * 0.35:
            armed = True
        elif armed and v >= 0:
            starts.append(i)
            armed = False
    spans = [(a, b) for a, b in zip(starts, starts[1:]) if 14 <= b - a <= 70]
    if not spans:
        raise SystemExit("No se detecta un ciclo de paso.")
    # El ciclo más amplio (paso más marcado) cuya duración sea la habitual.
    med = np.median([b - a for a, b in spans])
    good = [(a, b) for a, b in spans if abs((b - a) - med) <= med * 0.2]
    return max(good, key=lambda ab: np.ptp(s[ab[0]:ab[1]]))


def cut_cycle(frames: np.ndarray, name: str, direction: str) -> tuple:
    height_px = HEIGHTS[name]
    a, b = find_cycle(frames)
    keys = [a + int(round(k * (b - a) / FRAMES)) for k in range(FRAMES)]
    masks = [mask_of(frames[i]) for i in keys]
    if name == "chico1":
        masks = [open_leg_gaps(frames[i], m) for i, m in zip(keys, masks)]
    boxes = [box_of(m) for m in masks]
    scale = height_px / float(np.median([bot - top for top, bot, _ in boxes]))
    out = []
    for i, m, (top, bot, cx) in zip(keys, masks, boxes):
        img = Image.fromarray(np.dstack([frames[i], (m * 255).astype(np.uint8)]), "RGBA")
        w, h = CANVAS[0] / scale, CANVAS[1] / scale
        box = (cx - w / 2, bot + 1 - h, cx + w / 2, bot + 1)
        out.append(base._downsample(img.transform((CANVAS[0] * 4, CANVAS[1] * 4), Image.EXTENT, box, Image.BILINEAR)))
    out = base.apply_palette(out)
    if direction == "down":
        out = steady_face(out)
    return out, (a, b)


def main() -> None:
    folder = sys.argv[1]
    direction = sys.argv[2] if len(sys.argv) > 2 else "down"
    suffix = "de_frente" if direction == "down" else "de_espaldas"
    base.clean_fringe = npc.clean_fringe
    os.makedirs(OUT, exist_ok=True)
    from walker_recolor import variants
    for name in NAMES:
        path = os.path.join(folder, f"{name}_caminando_{suffix}.mp4")
        if not os.path.exists(path):
            print("falta", path)
            continue
        imgs, cycle = cut_cycle(iio.imread(path), name, direction)
        strip = Image.new("RGBA", (CANVAS[0] * FRAMES, CANVAS[1]))
        for k, im in enumerate(imgs):
            strip.paste(im, (k * CANVAS[0], 0))
        for v, img in enumerate(variants(name, strip, direction)):
            img.save(f"{OUT}/{name}_{v}_{direction}.png")
        print(name, "ciclo", cycle, "fotogramas", cycle[1] - cycle[0])


if __name__ == "__main__":
    main()
