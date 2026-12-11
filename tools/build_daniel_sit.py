"""Daniel sentado: recorta el fondo blanco de tools/art_src/daniel_sit.jpg y lo escala a la medida de sus
sprites (pelo ~50 px de ancho) en assets/sprites/daniel/sit_down.png (lienzo 160x262, pies abajo)."""
from PIL import Image
import numpy as np
from scipy import ndimage as ndi
src = Image.open('tools/art_src/daniel_sit.jpg').convert('RGB')
a = np.array(src).astype(int)
sat = a.max(2) - a.min(2); lum = a.mean(2)
white = (lum > 228) & (sat < 25)
lab, n = ndi.label(white)
sz = ndi.sum(white, lab, range(1, n + 1))
fg = ~np.isin(lab, np.where(sz > 5000)[0] + 1)
fg = ndi.binary_opening(fg, iterations=2)
lab2, n2 = ndi.label(fg)
s2 = ndi.sum(fg, lab2, range(1, n2 + 1))
fg = lab2 == np.argmax(s2) + 1
ys, xs = np.where(fg)
x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
HEAD_X = 840.0
SCALE = 50.0 / 436.0 * 0.92  # 8 % más pequeño que la medida de la cabeza
rgba = np.dstack([a, np.where(fg, 255, 0)]).astype(np.uint8)
crop = Image.fromarray(rgba).crop((x0, y0, x1, y1))
# Premultiplica para que el borde no arrastre blanco.
arr = np.array(crop).astype(float)
arr[..., :3] *= arr[..., 3:4] / 255.0
w, h = round(crop.width * SCALE), round(crop.height * SCALE)
small = np.array(Image.fromarray(arr.astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(float)
al = small[..., 3:4]
small[..., :3] = np.where(al > 0, small[..., :3] * 255.0 / np.maximum(al, 1), 0)
small[..., 3] = np.where(small[..., 3] > 110, 255, 0)
small = np.clip(small, 0, 255).astype(np.uint8)
# Paleta como la de sus otros sprites: algo menos saturada y más oscura.
hsv = np.array(Image.fromarray(small[..., :3]).convert('HSV')).astype(float)
hsv[..., 1] *= 0.82
hsv[..., 2] *= 0.88
small[..., :3] = np.array(Image.fromarray(np.clip(hsv, 0, 255).astype(np.uint8), 'HSV').convert('RGB'))
CW, CH = 160, 262
out = Image.new('RGBA', (CW, CH))
px = round(CW / 2 - (HEAD_X - x0) * SCALE)
out.alpha_composite(Image.fromarray(small), (px, CH - h - 2))
out.save('assets/sprites/daniel/sit_down.png')
print(w, h, px)
