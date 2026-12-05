"""Genera el sprite del Player sentado (de frente) a partir de una imagen con fondo claro.

Uso: python tools/build_sit_sprite.py <imagen_sentado> [salida.png]

Mismo lienzo que el resto (128×262, pies en la última fila) y misma escala: se iguala el ancho
de la camiseta (hombro a hombro) con el de idle_down.png.
"""
import sys
import os
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_walk_sprites import CANVAS, mask_of, _downsample  # noqa: E402

IDLE_REF = "assets/sprites/player/idle_down.png"


def shirt_width(rgb: np.ndarray, alpha: np.ndarray) -> float:
    """Ancho máximo (percentil 90 por filas) de la zona blanca de la camiseta."""
    lum = rgb.mean(axis=2)
    sat = rgb.max(axis=2) - rgb.min(axis=2)
    white = (alpha > 0) & (lum > 200) & (sat < 30)
    widths = []
    for row in white:
        xs = np.nonzero(row)[0]
        if xs.size > 3:
            widths.append(xs.max() - xs.min())
    return float(np.percentile(widths, 90)) if widths else 1.0


def remove_enclosed_background(src: np.ndarray, m: np.ndarray) -> np.ndarray:
    """Quita los huecos de fondo encerrados (p. ej. entre las piernas cruzadas): zonas grandes
    casi idénticas al color del fondo que el relleno de huecos había dado por opacas."""
    import scipy.ndimage as nd
    a = src.astype(float)
    row_bg = np.median(np.concatenate([a[:, :40], a[:, -40:]], axis=1), axis=1)[:, None, :]
    bg_like = np.abs(a - row_bg).max(axis=2) < 7
    lab, n = nd.label(m & bg_like)
    for i in range(1, n + 1):
        region = lab == i
        if region.sum() > 1500:
            m = m & ~nd.binary_dilation(region, iterations=2)
    return m


def main() -> None:
    src_path = sys.argv[1]
    out_path = sys.argv[2] if len(sys.argv) > 2 else "assets/sprites/player/sit_down.png"
    src = np.asarray(Image.open(src_path).convert("RGB"))
    m = remove_enclosed_background(src, mask_of(src))
    ref = np.asarray(Image.open(IDLE_REF).convert("RGBA")).astype(float)
    ref_w = shirt_width(ref[..., :3], ref[..., 3])
    src_w = shirt_width(src.astype(float), m.astype(float))
    scale = ref_w / src_w
    ys, xs = np.nonzero(m)
    ground = ys.max()
    cx = (xs.min() + xs.max()) / 2.0
    w_src = CANVAS[0] / scale
    h_src = CANVAS[1] / scale
    rgba = Image.fromarray(np.dstack([src, (m * 255).astype(np.uint8)]), "RGBA")
    box = (cx - w_src / 2, ground + 1 - h_src, cx + w_src / 2, ground + 1)
    big = rgba.transform((CANVAS[0] * 4, CANVAS[1] * 4), Image.EXTENT, box, Image.BILINEAR)
    _downsample(big).save(out_path)
    print("escala %.4f (camiseta ref %.0f px, origen %.0f px) -> %s" % (scale, ref_w, src_w, out_path))


if __name__ == "__main__":
    main()
