"""Trocea el logo SAMEDAY (tools/art_src/n_title_logo.png) en su rejilla nativa y separa las piezas
animables en assets/ui/title/*.png (reloj sin manecillas, flechas, palabra, arco)."""
from PIL import Image
import numpy as np
from scipy import ndimage as ndi

CELL = 17.45
im = Image.open('tools/art_src/n_title_logo.png').convert('RGBA')
c = im.crop((265, 178, 2455, 1402))
w, h = round(c.width / CELL), round(c.height / CELL)
a = np.array(c.resize((w, h), Image.BOX))
a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
a[a[..., 3] == 0] = 0
lab, n = ndi.label(a[..., 3] > 0, structure=np.ones((3, 3)))
print('size', w, h)
def lab_at(x, y): return lab[y, x]
clock_l = lab[10, 60] or lab[1, 62]
masks = {}
yy, xx = np.mgrid[0:h, 0:w]
alpha = a[..., 3] > 0
clock = lab == lab[3, 62]
rarrow = lab == lab[22, 88]
masks['clock'] = clock
masks['arrow_r'] = rarrow
rest = alpha & ~clock & ~rarrow
masks['arrow_l'] = rest & (yy < 28) & (xx < 52)
masks['word'] = rest & (yy >= 28) & (yy < 50)
masks['arc'] = rest & (yy >= 50)
# El reloj sin manecillas: se borra lo que cae dentro del aro.
cx, cy = 63.0, 12.5
d = np.hypot(xx - cx, yy - cy)
hands = clock & (d < 9.2)
masks['clock'] = clock  # las manecillas del arte original se conservan
print('hand px', hands.sum())
for name, m in masks.items():
    ys, xs = np.where(m)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    part = a.copy(); part[~m] = 0
    Image.fromarray(part[y0:y1, x0:x1]).save(f'assets/ui/title/{name}.png')
    print(name, x0, y0, x1 - x0, y1 - y0)
