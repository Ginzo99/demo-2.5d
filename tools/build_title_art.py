"""Dibuja el título «SAMEDAY» como pixel art real (rejilla 1:1, sin reescalar ni difuminar).
Fuente propia de 16x18 con trazo de 4 px, relleno degradado cálido, contorno y extrusión;
reloj sin manecillas (se dibujan en código), adornos y rombo. Salida: assets/ui/sameday_title.png.
Regiones (las usa scripts/ui/TitleLogo.gd): se imprimen al ejecutar."""
from PIL import Image
import numpy as np
from scipy import ndimage

W, H = 130, 68
DARK = (58, 34, 16)
MID = (126, 70, 30)
CREAM_ROWS = [(255, 251, 214)] + [(255, 240, 168)] * 4 + [(252, 224, 128)] * 5 + [(244, 192, 98)] * 4 + [(226, 152, 72)] * 3 + [(190, 112, 50)]

GLYPHS = {
    "S": [(2, 0, 15, 2), (0, 1, 2, 8), (2, 7, 13, 9), (13, 8, 15, 16), (0, 15, 13, 17), (13, 1, 15, 3), (0, 14, 2, 16)],
    "A": [(3, 0, 12, 2), (0, 1, 2, 17), (13, 1, 15, 17), (0, 9, 15, 11)],
    "M": [(0, 0, 2, 17), (13, 0, 15, 17), (3, 2, 4, 6), (11, 2, 12, 6), (5, 5, 10, 9)],
    "E": [(0, 0, 2, 17), (0, 0, 15, 2), (0, 7, 12, 9), (0, 15, 15, 17), (13, 3, 15, 4), (13, 13, 15, 14)],
    "D": [(0, 0, 2, 17), (0, 0, 11, 2), (0, 15, 11, 17), (13, 3, 15, 14), (12, 1, 14, 2), (12, 15, 14, 16)],
    "Y": [(0, 0, 2, 6), (13, 0, 15, 6), (2, 5, 5, 8), (10, 5, 13, 8), (4, 7, 7, 10), (8, 7, 11, 10), (6, 9, 9, 17)],
}
CUT = {"M": [(0, 0), (15, 0)], "A": [], "Y": []}


def glyph(ch):
    g = np.zeros((18, 16), bool)
    for x0, y0, x1, y1 in GLYPHS[ch]:
        g[y0:y1 + 1, x0:x1 + 1] = True
    for x, y in CUT.get(ch, []):
        g[y, x] = False
    return g


def shade(mask, rows):
    """Colorea una máscara con degradado vertical y luz arriba / sombra abajo en cada borde."""
    out = np.zeros(mask.shape + (3,), np.uint8)
    up = np.roll(mask, 1, 0); up[0] = False
    dn = np.roll(mask, -1, 0); dn[-1] = False
    ys, xs = np.nonzero(mask)
    top = ys.min()
    for y, x in zip(ys, xs):
        i = min(y - top, len(rows) - 1)
        c = np.array(rows[i], int)
        if not up[y, x]:
            c = np.minimum(c + 22, 255)
        elif not dn[y, x]:
            c = np.maximum(c - 38, 0)
        out[y, x] = c
    return out


sheet = np.zeros((H, W, 4), np.uint8)


def paint(mask, color, ox=0, oy=0):
    ys, xs = np.nonzero(mask)
    for y, x in zip(ys, xs):
        if 0 <= y + oy < H and 0 <= x + ox < W:
            sheet[y + oy, x + ox, :3] = color if len(color) == 3 and not isinstance(color, np.ndarray) or color.ndim == 1 else color
            sheet[y + oy, x + ox, 3] = 255


def stamp(fill_mask, colors, ox, oy, extrude=0):
    """Dibuja un objeto con extrusión, contorno y relleno sobre la hoja."""
    h, w = fill_mask.shape
    big = np.zeros((H, W), bool); f = np.zeros((H, W), bool)
    f[oy:oy + h, ox:ox + w] = fill_mask
    ext = np.zeros_like(f)
    for d in range(1, extrude + 1):
        ext |= np.roll(f, d, 0)
    if extrude:
        ext &= ~(ndimage.binary_fill_holes(f) & ~f)
        edge = ndimage.binary_dilation(f | ext, structure=np.ones((3, 3)))
        sheet[edge] = (*DARK, 255)
        sheet[ext & ~f] = (*MID, 255)
    outline = ndimage.binary_dilation(f, structure=np.ones((3, 3)))
    sheet[outline] = (*DARK, 255)
    col = np.zeros((H, W, 3), np.uint8)
    col[oy:oy + h, ox:ox + w] = colors
    sheet[f, :3] = col[f]; sheet[f, 3] = 255


# --- Palabra ---
word = "SAMEDAY"
WX, WY = 3, 30  # esquina del primer glifo (contorno a 1 px)
full = np.zeros((18, 16 * 7 + 2 * 6), bool)
for i, ch in enumerate(word):
    full[:, i * 18:i * 18 + 16] |= glyph(ch)
colors = np.zeros(full.shape + (3,), np.uint8)
for i, ch in enumerate(word):
    sl = slice(i * 18, i * 18 + 16)
    colors[:, sl] = shade(glyph(ch), CREAM_ROWS)
# degradado calculado por glifo para que cada letra tenga su luz
stamp(full, colors, WX, WY, extrude=2)

# --- Reloj ---
D = 28
cy_, cx_ = (D - 1) / 2, (D - 1) / 2
yy, xx = np.mgrid[0:D, 0:D]
dist = np.hypot(yy - cy_, xx - cx_)
disk = dist <= 13.2
rim = (dist > 10.6) & disk
face = np.zeros((D, D, 3), np.uint8)
for y in range(D):
    for x in range(D):
        if not disk[y, x]:
            continue
        t = y / (D - 1)
        base = np.array([255, 244, 180]) * (1 - t) + np.array([246, 196, 100]) * t
        if rim[y, x]:
            base = np.array([226, 160, 74]) if (x + y) > D else np.array([255, 226, 140])
        face[y, x] = base.astype(int)
for ang_x, ang_y in [(13, 2), (14, 2), (13, 25), (14, 25), (2, 13), (2, 14), (25, 13), (25, 14)]:
    face[ang_y, ang_x] = DARK
    face[ang_y + (1 if ang_y < 10 else -1 if ang_y > 17 else 0), ang_x + (1 if ang_x < 10 else -1 if ang_x > 17 else 0)] = DARK
CX0 = (W - D) // 2
stamp(disk, face, CX0, 0, extrude=0)
# base del reloj: sombra
sheet[D + 0:D + 1, CX0 + 8:CX0 + D - 8] = sheet[D + 0:D + 1, CX0 + 8:CX0 + D - 8]


# --- Adornos laterales (junto al reloj) ---
def side_line(x0, y0, mirror):
    xs = list(range(0, 23)); pts = []
    line = np.zeros((7, 31), bool)
    line[2:5, 0:23] = True
    line[2:5, 26:29] = True
    cols = np.zeros((7, 31, 3), np.uint8)
    for y in range(7):
        for x in range(31):
            cols[y, x] = (255, 236, 150) if y == 3 else (232, 170, 80)
    if mirror:
        line = line[:, ::-1]; cols = cols[:, ::-1]
    stamp(line, cols, x0, y0, 0)


side_line(CX0 - 36, 16, False)
side_line(CX0 + D + 6, 16, True)

# --- Adorno inferior ---
BY = 57
bar = np.zeros((3, 38), bool); bar[:, :] = True
barc = np.zeros((3, 38, 3), np.uint8); barc[:] = (238, 180, 86); barc[0] = (255, 232, 150)
stamp(bar, barc, 14, BY + 4, 0)
stamp(bar, barc, W - 14 - 38, BY + 4, 0)
for dx in (57, 72):
    d = np.ones((3, 3), bool); stamp(d, np.full((3, 3, 3), (255, 226, 140), np.uint8), dx - 1, BY + 4, 0)
dia = np.zeros((11, 11), bool)
for y in range(11):
    r = 5 - abs(y - 5)
    dia[y, 5 - r:5 + r + 1] = True
dc = np.zeros((11, 11, 3), np.uint8)
for y in range(11):
    dc[y, :] = (255, 238, 160) if y < 4 else (246, 196, 100) if y < 8 else (226, 150, 70)
stamp(dia, dc, (W - 11) // 2, BY - 1, 0)

Image.fromarray(sheet).save("assets/ui/sameday_title.png")
alpha = sheet[..., 3] > 0
lab, n = ndimage.label(alpha, structure=np.ones((3, 3)))
for i, sl in enumerate(ndimage.find_objects(lab)):
    print(i + 1, "x", sl[1].start, sl[1].stop - sl[1].start, "y", sl[0].start, sl[0].stop - sl[0].start)
print("sheet", W, H, "clock x", CX0)
