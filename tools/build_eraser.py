"""Borrador de pizarra: quita el fondo gris de tools/art_src/n_eraser2.png y lo pasa a su rejilla de pixeles nativa
(1 pixel del arte = 43 px del original) en assets/ui/chalk/eraser.png."""
from PIL import Image
import numpy as np
from scipy import ndimage as ndi
a = np.array(Image.open('tools/art_src/n_eraser2.png').convert('RGB')).astype(int)
sat = a.max(2) - a.min(2); lum = a.mean(2)
fg = ((sat > 45) & (a[..., 0] > a[..., 2] + 30)) | (lum < 95)
fg = ndi.binary_opening(fg, iterations=3)
lab, n = ndi.label(fg)
sizes = ndi.sum(fg, lab, range(1, n + 1))
m = ndi.binary_fill_holes(lab == np.argmax(sizes) + 1)
ys, xs = np.where(m)
x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
cell = 20.5
w, h = round((x1 - x0) / cell), round((y1 - y0) / cell)
cw, ch = (x1 - x0) / w, (y1 - y0) / h
out = np.zeros((h, w, 4), np.uint8)
for j in range(h):
    for i in range(w):
        cx = int(x0 + (i + 0.5) * cw); cy = int(y0 + (j + 0.5) * ch)
        block = a[max(cy - 3, 0):cy + 4, max(cx - 3, 0):cx + 4].reshape(-1, 3)
        if m[cy, cx]:
            out[j, i, :3] = np.median(block, axis=0); out[j, i, 3] = 255
Image.fromarray(out).save('assets/ui/chalk/eraser.png')
print(w, h)
