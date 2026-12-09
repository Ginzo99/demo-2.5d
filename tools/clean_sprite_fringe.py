"""Quita puntos y bordes blancos sueltos que dejó el borrado del fondo blanco en los sprites de Evan
(y Brock). Idempotente."""
import sys, glob
from PIL import Image
import numpy as np

def clean(path: str) -> int:
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im).copy()
    removed = 0
    for _ in range(3):
        al = a[..., 3] > 0
        pad = np.pad(al, 1)
        n4 = pad[:-2, 1:-1].astype(int) + pad[2:, 1:-1] + pad[1:-1, :-2] + pad[1:-1, 2:]
        edge = al & (n4 < 4)
        mn = a[..., :3].min(axis=2).astype(int)
        mx = a[..., :3].max(axis=2).astype(int)
        light = (mn > 150) & ((mx - mn) < 45)
        ys = np.where(al.any(axis=1))[0]
        head = np.zeros_like(al); head[ys[0]: ys[0] + int((ys[-1] - ys[0]) * 0.27)] = True
        kill = (al & (n4 <= 1)) | (edge & (mn > 236)) | (edge & light & head)
        removed += int(kill.sum())
        a[kill, 3] = 0
    Image.fromarray(a).save(path)
    return removed

for pattern in sys.argv[1:]:
    for p in glob.glob(pattern):
        print(p, clean(p))


def clean_islands(path: str) -> int:
    """Quita islotes claros sueltos en el cuerpo (restos del fondo entre brazo y torso)."""
    from scipy import ndimage
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im).copy()
    al = a[..., 3] > 0
    mn = a[..., :3].min(axis=2).astype(int)
    mx = a[..., :3].max(axis=2).astype(int)
    light = al & (mn > 185) & ((mx - mn) < 34)
    ys = np.where(al.any(axis=1))[0]
    top, bottom = ys[0], ys[-1]
    body_from = top + int((bottom - top) * 0.30)
    lab, n = ndimage.label(light)
    removed = 0
    for i in range(1, n + 1):
        comp = lab == i
        cy = np.where(comp.any(axis=1))[0]
        if cy[0] >= body_from and comp.sum() <= 160:
            a[comp, 3] = 0
            removed += int(comp.sum())
    Image.fromarray(a).save(path)
    return removed
