"""Genera los sprites de caminar de un NPC a partir de sus vídeos de referencia (fondo claro).

Uso (requiere numpy, pillow, scipy, imageio, imageio-ffmpeg):
    python tools/build_npc_walk_sprites.py <npc> <video_abajo> <video_derecha> <video_arriba> [carpeta_salida]

Mismo proceso que build_walk_sprites.py (Player), con dos diferencias:
- Fotogramas clave por NPC (NPC_KEYS), elegidos a mano evitando parpadeos y glitches del vídeo.
- Los huecos de fondo encerrados (entre las piernas, entre brazo y torso) se vacían en vez de
  rellenarse: los vídeos de los NPC tienen pasos más abiertos que los del Player.
Salida: walk_{down,side,up}_{0..3}.png + idle_{down,side,up}.png en assets/sprites/<npc>/.
"""
import sys
import os
import numpy as np
import scipy.ndimage as nd
import imageio.v3 as iio

import build_walk_sprites as base

_base_mask_of = base.mask_of

# npc -> dirección -> (fotogramas [contacto, paso, contacto, paso], índice idle)
NPC_KEYS = {
    "mama": {
        "down": ([37, 44, 52, 59], 1),
        "side": ([65, 74, 81, 90], 1),
        # De espaldas el «paso» tiene un pie levantado: idle = contacto.
        "up": ([58, 66, 74, 82], 0),
    },
    "daniel": {
        "down": ([14, 19, 28, 35], 1),
        "side": ([15, 22, 30, 38], 1),
        "up": ([182, 191, 200, 208], 1),
    },
}

BG_DIFF = 14
# Huecos de fondo más pequeños que esto (px a resolución de vídeo) se consideran ruido y se dejan.
MIN_GAP = 25
# Diferencia media con el fondo por debajo de la cual una zona clara encerrada es hueco.
# Los ribetes blancos de la camiseta rondan ~10; el fondo entre piernas/brazos, ≤ 7.5.
GAP_MEAN_DIFF = 8.5


def mask_of(frame: np.ndarray) -> np.ndarray:
    m = _base_mask_of(frame)
    a = frame.astype(float)
    row_bg = np.median(np.concatenate([a[:, :40], a[:, -40:]], axis=1), axis=1)[:, None, :]
    diff = np.abs(a - row_bg).max(axis=2)
    bg_like = diff <= BG_DIFF
    gaps = m & bg_like
    lab, n = nd.label(gaps)
    if n > 0:
        idx = range(1, n + 1)
        sizes = nd.sum(gaps, lab, idx)
        mean_diff = nd.mean(diff, lab, idx)
        is_gap = np.zeros(n + 1, bool)
        is_gap[1:] = (sizes >= MIN_GAP) & (mean_diff < GAP_MEAN_DIFF)
        hole = nd.binary_dilation(is_gap[lab], iterations=1) & bg_like
        m = m & ~hole
    # Restos de fondo pegados al contorno (halo claro de 1-2 px).
    halo = m & ~nd.binary_erosion(m, iterations=2) & (diff <= BG_DIFF * 0.6)
    return m & ~halo


_base_clean_fringe = base.clean_fringe
## Parte superior del sprite (desde el primer píxel opaco) donde se protegen los reflejos del pelo.
HEAD_FRACTION = 0.24


def clean_fringe(col: np.ndarray, solid: np.ndarray, passes: int = 4) -> np.ndarray:
    """Como la del Player, pero sin borrar los mechones claros del pelo: en la cabeza se
    restauran los píxeles quitados que no tocan el exterior (rendijas grises dentro del pelo)."""
    cleaned = _base_clean_fringe(col, solid, passes)
    removed = solid & ~cleaned
    rows = np.nonzero(solid.any(axis=1))[0]
    if rows.size == 0 or not removed.any():
        return cleaned
    head = np.zeros_like(solid)
    head[: rows[0] + int((rows[-1] - rows[0]) * HEAD_FRACTION)] = True
    # Exterior = transparente conectado al borde de la imagen.
    lab, _ = nd.label(~solid)
    border = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    outside = np.isin(lab, border[border > 0])
    near_outside = nd.binary_dilation(outside, iterations=1)
    lab_r, n = nd.label(removed)
    for i in range(1, n + 1):
        region = lab_r == i
        if (region & head).any() and not (region & near_outside).any():
            cleaned |= region
    return cleaned


def main() -> None:
    npc = sys.argv[1]
    videos = dict(zip(["down", "side", "up"], sys.argv[2:5]))
    out_dir = sys.argv[5] if len(sys.argv) > 5 else f"assets/sprites/{npc}"
    os.makedirs(out_dir, exist_ok=True)
    base.mask_of = mask_of  # cut_direction usa la máscara del módulo base.
    base.clean_fringe = clean_fringe  # Y _downsample, la limpieza de contorno.
    results = {}
    for direction, (keys, idle_index) in NPC_KEYS[npc].items():
        frames = iio.imread(videos[direction])
        results[direction] = (base.cut_direction(frames, keys), idle_index)
    flat = [im for imgs, _ in results.values() for im in imgs]
    flat = base.apply_palette(flat)
    k = 0
    for direction, (imgs, idle_index) in results.items():
        for i in range(len(imgs)):
            flat[k + i].save(os.path.join(out_dir, f"walk_{direction}_{i}.png"))
        flat[k + idle_index].save(os.path.join(out_dir, f"idle_{direction}.png"))
        k += len(imgs)
    print("ok")


if __name__ == "__main__":
    main()
