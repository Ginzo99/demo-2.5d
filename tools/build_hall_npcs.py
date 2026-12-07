"""Alumnos quietos del pasillo (tools/school_art_src/npc_*.png, fondo blanco) -> assets/sprites/kids/.
Uso: python tools/build_hall_npcs.py"""
import numpy as np
import scipy.ndimage as nd
from PIL import Image

import build_walk_sprites as base
import build_npc_walk_sprites as npc

# nombre: píxeles de alto del dibujo completo (a 0.0068 m/px; Lily incluye los brazos en alto).
SPRITES = {"marcus": 244, "lily": 268}


def mask_of(rgb: np.ndarray) -> np.ndarray:
    a = rgb.astype(float)
    white = (a.max(axis=2) - a.min(axis=2) < 10) & (a.mean(axis=2) > 243)
    lab, n = nd.label(white)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    # Fondo exterior + huecos blancos grandes encerrados (entre los brazos en alto).
    sizes = nd.sum(white, lab, range(1, n + 1))
    holes = {i + 1 for i, s in enumerate(sizes) if s > 600}
    m = ~np.isin(lab, list(border | holes))
    m = nd.binary_opening(m, iterations=2)
    lab, n = nd.label(m)
    return lab == 1 + int(np.argmax(nd.sum(m, lab, range(1, n + 1))))


def main() -> None:
    base.clean_fringe = npc.clean_fringe
    for name, height in SPRITES.items():
        rgb = np.asarray(Image.open(f"tools/school_art_src/npc_{name}.png").convert("RGB"))
        m = mask_of(rgb)
        ys, xs = np.nonzero(m)
        top, bot = ys.min(), ys.max()
        scale = height / float(bot - top + 1)
        width = int(np.ceil((xs.max() - xs.min() + 1) * scale)) + 6
        canvas = (width + width % 2, height + 2)
        cx = (xs.min() + xs.max() + 1) / 2.0
        w, h = canvas[0] / scale, canvas[1] / scale
        img = Image.fromarray(np.dstack([rgb, (m * 255).astype(np.uint8)]), "RGBA")
        big = img.transform((canvas[0] * 4, canvas[1] * 4), Image.EXTENT, (cx - w / 2, bot + 1 - h, cx + w / 2, bot + 1), Image.BILINEAR)
        out = base._downsample(big)
        alpha = out.getchannel("A")
        out = out.convert("RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
        out.putalpha(alpha)
        out.save(f"assets/sprites/kids/stand_{name}.png")
        print(name, canvas)


main()
