"""Convierte las imágenes de tools/classroom_art_src/ (profesor, mapa, calendario, trofeo, globo y
cartel de silencio) en sprites y texturas del aula: quita el fondo blanco y reduce a pixel art.
El perfil del profesor andando sale de teacher_side.mp4 (mismo proceso que los demás personajes).
Uso (numpy, pillow, scipy, imageio, imageio-ffmpeg): python tools/build_classroom_images.py"""
import imageio.v3 as iio
import numpy as np
from PIL import Image
from scipy import ndimage

import build_npc_walk_sprites as npc
import build_walk_sprites as base

SRC = "tools/classroom_art_src/"
TEX = "assets/textures/classroom/"
SPRITES = "assets/sprites/classroom/"
SIDE_FRAMES = 8
## Fotograma del vídeo en el que está parado, de perfil.
SIDE_IDLE = 230


def cut(name: str, holes: bool = False, threshold: int = 238) -> Image.Image:
    """Fondo blanco -> transparente (con `holes`, también los huecos cerrados) y recorte."""
    a = np.array(Image.open(SRC + name + ".png").convert("RGBA"))
    white = a[..., :3].min(axis=2) >= threshold
    label, count = ndimage.label(white)
    edge = np.unique(np.concatenate([label[0], label[-1], label[:, 0], label[:, -1]]))
    background = np.isin(label, edge[edge > 0])
    if holes:
        sizes = np.bincount(label.ravel())
        background |= white & (sizes[label] > 400)
    a[..., 3][background] = 0
    im = Image.fromarray(a)
    return im.crop(im.getbbox())


def shrink(im: Image.Image, height: int) -> Image.Image:
    """Reduce con alfa duro, sin que el blanco del fondo manche el borde."""
    size = (max(1, round(im.width * height / im.height)), height)
    small = np.array(im.convert("RGBa").resize(size, Image.BOX).convert("RGBA"))
    small[..., 3] = np.where(small[..., 3] > 127, 255, 0)
    return Image.fromarray(small)


def clean_rim(im: Image.Image) -> Image.Image:
    a = np.array(im)
    solid = a[..., 3] > 0
    inner = ndimage.binary_erosion(solid, iterations=2)
    near = ndimage.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    inside = a[near[0], near[1], :3].astype(float)
    bad = solid & ~inner & (a[..., :3].astype(float).mean(axis=2) > inside.mean(axis=2) + 25)
    a[..., :3][bad] = (inside[bad] * 0.8).astype(np.uint8)
    return Image.fromarray(a)


def teacher() -> None:
    body = clean_rim(shrink(cut("teacher"), 247))
    stand = Image.new("RGBA", (128, 262), (0, 0, 0, 0))
    stand.alpha_composite(body, ((128 - body.width) // 2, 261 - body.height))
    stand.save(SPRITES + "teacher_idle_down.png")
    # Andar de frente: levanta un pie y luego el otro, con un pequeño bote al cruzarlos.
    knee, middle = 205, 64
    for i in range(4):
        frame = stand.copy()
        if i % 2 == 0:
            x0, x1 = (0, middle) if i == 0 else (middle, 128)
            leg = stand.crop((x0, knee, x1, 262))
            frame.paste((0, 0, 0, 0), (x0, knee, x1, 262))
            frame.alpha_composite(leg, (x0, knee - 5))
        else:
            frame = Image.new("RGBA", stand.size, (0, 0, 0, 0))
            frame.alpha_composite(stand.crop((0, 2, 128, 262)), (0, 0))
            frame.alpha_composite(stand.crop((0, 240, 128, 262)), (0, 240))
        frame.save(SPRITES + f"teacher_walk_down_{i}.png")


def side_cycle(frames: np.ndarray) -> tuple:
    """Un ciclo completo de perfil: dos zancadas (separación máxima de los pies)."""
    spread = []
    for f in frames:
        m = base.mask_of(f)
        ys = np.nonzero(m)[0]
        low = np.nonzero(m[ys.max() - int((ys.max() - ys.min()) * 0.12):ys.max()].any(axis=0))[0]
        spread.append(low.max() - low.min())
    s = ndimage.gaussian_filter1d(np.array(spread, float), 1.5)
    peaks = [i for i in range(6, len(s) - 6) if s[i] == s[i - 6:i + 7].max() and s[i] > np.percentile(s, 70)]
    spans = [(a, b) for a, b in zip(peaks, peaks[2:]) if 16 <= b - a <= 70]
    median = np.median([b - a for a, b in spans])
    return min(spans, key=lambda ab: abs((ab[1] - ab[0]) - median) + (0 if ab[0] > 30 else 100))


def fill_pages(im: Image.Image) -> Image.Image:
    """El canto blanco del libro se confunde con el fondo: se rellenan los huecos cerrados del torso."""
    a = np.array(im)
    solid = a[..., 3] > 0
    holes = ndimage.binary_fill_holes(solid) & ~solid
    holes[:80] = False
    holes[140:] = False
    a[holes] = (228, 218, 198, 255)
    return Image.fromarray(a)


def teacher_side() -> None:
    """Perfil mirando a la derecha; el juego lo voltea para andar hacia la izquierda."""
    base.mask_of = npc.mask_of
    base.clean_fringe = npc.clean_fringe
    base.BODY_HEIGHT = 247
    frames = iio.imread(SRC + "teacher_side.mp4")
    start, end = side_cycle(frames)
    keys = [start + int(round(k * (end - start) / SIDE_FRAMES)) for k in range(SIDE_FRAMES)]
    images = base.apply_palette(base.cut_direction(frames, keys) + base.cut_direction(frames, [SIDE_IDLE]))
    for i in range(SIDE_FRAMES):
        fill_pages(images[i]).save(SPRITES + f"teacher_walk_side_{i}.png")
    fill_pages(images[-1]).save(SPRITES + "teacher_idle_side.png")
    print("perfil: ciclo", (start, end))


def calendar() -> None:
    im = cut("calendar")
    a = np.array(im)
    # El hueco blanco entre la cuerda y el listón.
    bar = int(im.height * 0.12)
    a[:bar][a[:bar, :, :3].min(axis=2) >= 238, 3] = 0
    shrink(Image.fromarray(a), 190).save(TEX + "calendar.png")


def portraits() -> None:
    """Retratos del examen: la imagen va en una rejilla de 100x100 píxeles; se quita el marco."""
    for name in ("harris", "daniel"):
        im = Image.open(SRC + f"portrait_{name}.jpg").convert("RGB").resize((100, 100), Image.NEAREST)
        im.crop((6, 6, 94, 94)).save(SPRITES + f"portrait_{name}.png", optimize=True)


def main() -> None:
    portraits()
    teacher()
    teacher_side()
    calendar()
    Image.open(SRC + "map.png").convert("RGB").resize((256, 171), Image.BOX).save(TEX + "map.png")
    Image.open(SRC + "silence.png").convert("RGB").resize((132, 187), Image.BOX).save(TEX + "silence.png")
    clean_rim(shrink(cut("trophy", True), 64)).save(TEX + "trophy.png")
    clean_rim(shrink(cut("globe", True), 72)).save(TEX + "globe.png")
    print("imágenes del aula listas")


if __name__ == "__main__":
    main()
