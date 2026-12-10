"""Sprites de caminar de Brock, Toby y Mr. Harris a partir de los vídeos de referencia.

Uso (desde la raíz; numpy, pillow, scipy, imageio, imageio-ffmpeg):
    python tools/build_post_exam_walkers.py <carpeta_videos> [brock|toby|harris ...]

Mismo proceso que Daniel y Evan (build_npc_walk_sprites.py): 4 fotogramas clave por dirección,
paleta común, contorno limpio. La altura del cuerpo y la fila del suelo se ajustan a cada actor para que
encajen con su `pixel_size` en school.tscn. Los laterales miran a la derecha; el juego los voltea (flip_h).
Salida: assets/sprites/post_exam/<npc>_{walk,idle}_<down|side|up>[_N].png
"""
import os
import sys

import imageio.v3 as iio
import numpy as np
import scipy.ndimage as nd
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_walk_sprites as base  # noqa: E402
import build_npc_walk_sprites as npc  # noqa: E402

OUT = os.path.join("assets", "sprites", "post_exam")

# actor -> (altura del cuerpo en px, fila del suelo)
BODY = {"brock": (236, 255), "toby": (240, 255), "harris": (247, 261)}

# actor -> dirección -> (vídeo, fotogramas [contacto, paso, contacto, paso], índice idle)
KEYS: dict = {
    "brock": {
        "down": ("brook_caminando_frente.mp4", [111, 117, 126, 131], 1),
        "side": ("brook_caminando_derecha.mp4", [71, 79, 87, 96], 1),
        # De espaldas el «paso» deja un talón levantado: idle = contacto.
        "up": ("brook_caminando_espaldas.mp4", [153, 164, 172, 183], 0),
    },
    # El vídeo lateral de Toby empieza de frente y no echa a andar hasta el fotograma ~260.
    # No hay vídeo de espaldas: el juego usa el lateral cuando Toby se aleja.
    "toby": {
        "down": ("toby_caminando_frente.mp4", [133, 139, 148, 154], 1),
        "side": ("toby_caminando_derecha.mp4", [384, 393, 402, 412], 1),
    },
    "harris": {
        "down": ("profesor_caminando_frente.mp4", [141, 148, 158, 164], 1),
        "up": ("profesor_caminando_espaldas.mp4", [107, 116, 124, 130], 0),
    },
}


FEET_ROWS = 38


def clean_feet(im):
    """Quita los restos de la sombra del suelo (líneas de 1 px pegadas a las zapatillas) con una apertura."""
    a = np.asarray(im).copy()
    solid = a[..., 3] > 0
    zone = solid[-FEET_ROWS:]
    opened = nd.binary_dilation(nd.binary_erosion(zone, structure=nd.generate_binary_structure(2, 1)),
                                structure=nd.generate_binary_structure(2, 1)) & zone
    # Se conserva lo que sigue siendo parte del cuerpo principal.
    lab, n = nd.label(opened)
    if n > 1:
        sizes = nd.sum(opened, lab, range(1, n + 1))
        keep = np.zeros(n + 1, bool)
        keep[1:] = sizes >= 12
        opened = keep[lab]
    a[-FEET_ROWS:, :, 3] = np.where(opened, a[-FEET_ROWS:, :, 3], 0)
    return Image.fromarray(a, "RGBA")


# Brock habla con la boca abierta en algunos fotogramas de los vídeos: se pega la boca cerrada de un
# fotograma de referencia, alineado por los ojos. dirección -> (fotograma de referencia, caja de la boca
# (x0, y0, x1, y1), caja de alineado (x0, y0, x1, y1) sobre pelo y ojos).
MOUTH = {
    "down": (1, (54, 60, 76, 76), (40, 24, 90, 56)),
    "side": (0, (66, 56, 92, 74), (50, 24, 96, 56)),
}


def close_mouth(imgs: list, direction: str) -> list:
    ref_index, mouth, align = MOUTH[direction]
    arrs = [np.asarray(im).astype(int) for im in imgs]
    ref = arrs[ref_index]
    ax0, ay0, ax1, ay1 = align
    out = []
    for k, arr in enumerate(arrs):
        if k == ref_index:
            out.append(imgs[k])
            continue
        best, shift = None, (0, 0)
        for dy in range(-5, 6):
            for dx in range(-5, 6):
                a = arr[ay0 + dy:ay1 + dy, ax0 + dx:ax1 + dx, :3]
                b = ref[ay0:ay1, ax0:ax1, :3]
                cost = np.abs(a - b).sum()
                if best is None or cost < best:
                    best, shift = cost, (dx, dy)
        dx, dy = shift
        mx0, my0, mx1, my1 = mouth
        res = np.asarray(imgs[k]).copy()
        patch = ref[my0:my1, mx0:mx1]
        region = res[my0 + dy:my1 + dy, mx0 + dx:mx1 + dx]
        solid = patch[..., 3] > 0
        region[solid] = patch[solid]
        out.append(Image.fromarray(res, "RGBA"))
    return out


def build(name: str, videos_dir: str) -> None:
    body_height, ground = BODY[name]
    base.BODY_HEIGHT = body_height
    base.GROUND_Y = ground
    base.mask_of = npc.mask_of
    base.clean_fringe = npc.clean_fringe
    results = {}
    for direction, (video, keys, idle_index) in KEYS[name].items():
        frames = iio.imread(os.path.join(videos_dir, video))
        imgs = base.cut_direction(frames, keys)
        if name == "brock":
            imgs = [clean_feet(im) for im in imgs]
            if direction in MOUTH:
                imgs = close_mouth(imgs, direction)
        results[direction] = (imgs, idle_index)
    flat = base.apply_palette([im for imgs, _ in results.values() for im in imgs])
    k = 0
    for direction, (imgs, idle_index) in results.items():
        for i in range(len(imgs)):
            flat[k + i].save(os.path.join(OUT, f"{name}_walk_{direction}_{i}.png"))
        flat[k + idle_index].save(os.path.join(OUT, f"{name}_idle_{direction}.png"))
        k += len(imgs)
    print(name, "ok")


def main() -> None:
    videos_dir = sys.argv[1]
    names = sys.argv[2:] or list(KEYS)
    for name in names:
        build(name, videos_dir)


if __name__ == "__main__":
    main()
