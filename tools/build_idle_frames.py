"""Fotogramas de reposo con los dos pies en el suelo (antes eran un «paso» con un pie en el aire,
y el personaje parecía cojear al pararse).

Uso: python tools/build_idle_frames.py [player daniel mama ...]
- Frente y espaldas: la pierna apoyada se refleja sobre la otra (de cadera para abajo).
- Perfil: la pierna recta de delante del fotograma de zancada se pone vertical bajo la cadera.
Parte siempre de walk_*, así que se puede ejecutar las veces que haga falta.
"""
import sys
import numpy as np
from PIL import Image

HIP = 0.62       # Por debajo de las manos (fracción de la altura del cuerpo).
SHOE = 18        # Filas que ocupa el zapato.


def load(path: str) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGBA")).copy()


def bounds(a: np.ndarray) -> tuple:
    ys, xs = np.nonzero(a[..., 3])
    top, bot = int(ys.min()), int(ys.max())
    cx = int(round(float(np.median(xs[ys < top + (bot - top) * 0.45]))))
    return top, bot, cx


def front_back(folder: str, d: str) -> np.ndarray:
    # El fotograma de «paso» (1) tiene el torso centrado; solo hay que bajar el pie levantado.
    a = load(f"{folder}/walk_{d}_1.png")
    top, bot, _ = bounds(a)
    hip = top + int((bot - top) * HIP)
    xs = np.nonzero(a[hip:hip + 12, :, 3].any(axis=0))[0]
    cx = int(round((xs.min() + xs.max()) / 2.0))          # Eje entre las dos piernas.
    low = a[bot - 5:bot + 1, :, 3] > 0
    planted_left = low[:, :cx].sum() >= low[:, cx:].sum()
    out = a.copy()
    half = min(cx, a.shape[1] - cx)
    left = a[hip:, cx - half:cx]
    right = a[hip:, cx:cx + half]
    if planted_left:
        out[hip:] = 0
        out[hip:, cx - half:cx] = left
        out[hip:, cx:cx + half] = left[:, ::-1]
    else:
        out[hip:] = 0
        out[hip:, cx:cx + half] = right
        out[hip:, cx - half:cx] = right[:, ::-1]
    return out


def runs(row: np.ndarray) -> list:
    xs = np.nonzero(row)[0]
    if xs.size == 0:
        return []
    cuts = np.nonzero(np.diff(xs) > 1)[0] + 1
    return [(int(r[0]), int(r[-1]) + 1) for r in np.split(xs, cuts) if r.size >= 4]


def side(folder: str) -> np.ndarray:
    base = load(f"{folder}/walk_side_1.png")          # Torso en reposo.
    stride = max((load(f"{folder}/walk_side_{i}.png") for i in (0, 2)),
                 key=lambda a: np.ptp(np.nonzero(a[-30:, :, 3])[1]))
    top, bot, cx = bounds(base)
    s_top, s_bot, s_cx = bounds(stride)
    hip = top + int((bot - top) * HIP)
    base_xs = np.nonzero(base[hip, :, 3])[0]
    hip_left, hip_right = int(base_xs.min()), int(base_xs.max()) + 1
    ankle = bot - SHOE
    # Tramo de la pierna delantera (la de la derecha) en cada fila de la zancada.
    s_hip = s_top + int((s_bot - s_top) * HIP)
    spans = {}
    for y in range(s_hip, s_bot - SHOE + 1):
        r = runs(stride[y, :, 3])
        if r:
            spans[y] = r[-1]
    ankle_l, ankle_r = spans[max(spans)]
    width = min(max(ankle_r - ankle_l, 14), hip_right - hip_left)
    mid = (hip_left + hip_right) / 2.0
    out = base.copy()
    out[hip:] = 0
    for y in range(hip, ankle + 1):
        t = (y - hip) / float(max(ankle - hip, 1))
        left = int(round(hip_left + (mid - width / 2.0 - hip_left) * t))
        right = int(round(hip_right + (mid + width / 2.0 - hip_right) * t))
        sy = s_hip + int(round(t * (max(spans) - s_hip)))
        while sy not in spans:
            sy -= 1
        a, b = spans[sy]
        # Por encima de la entrepierna el tramo une las dos piernas: solo la parte de delante.
        a = max(a, b - int((ankle_r - ankle_l) * 1.15))
        idx = a + ((np.arange(right - left) + 0.5) * (b - a) / (right - left)).astype(int)
        out[y, left:right] = stride[sy, idx]
    # Zapato delantero, apoyado plano en el suelo bajo el tobillo.
    shoe = stride[s_bot - SHOE - 4:s_bot + 1].copy()
    sxs = np.nonzero(stride[s_bot - SHOE, :, 3])[0]
    front = runs(stride[s_bot - SHOE, :, 3])[-1] if sxs.size else (ankle_l, ankle_r)
    x0 = max(front[0] - 6, 0)
    patch = shoe[:, x0:]
    flat = np.zeros_like(patch)
    for x in range(patch.shape[1]):
        ys = np.nonzero(patch[:, x, 3])[0]
        if ys.size == 0:
            continue
        drop = min(patch.shape[0] - 1 - int(ys.max()), 7)        # Quita la inclinación de la puntera.
        flat[drop:, x] = patch[:patch.shape[0] - drop, x]
    dx = int(round(mid - width / 2.0)) - (front[0] - x0)
    y0 = bot + 1 - flat.shape[0]
    w = min(flat.shape[1], out.shape[1] - dx)
    region = out[y0:bot + 1, dx:dx + w]
    mask = flat[:, :w, 3] > 0
    region[mask] = flat[:, :w][mask]
    return out


def main() -> None:
    for name in sys.argv[1:] or ["player", "daniel", "mama"]:
        folder = f"assets/sprites/{name}"
        for d in ("down", "up"):
            Image.fromarray(front_back(folder, d)).save(f"{folder}/idle_{d}.png")
        Image.fromarray(side(folder)).save(f"{folder}/idle_side.png")
        print("ok", name)


if __name__ == "__main__":
    main()
