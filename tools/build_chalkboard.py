"""Genera las texturas de la pizarra: blackboard_clean.png (sin tiza), 
y blackboard_chalk.png (solo la tiza, con alfa; es la capa que borra el minijuego)."""
from PIL import Image, ImageDraw
import numpy as np
from scipy import ndimage as ndi

SRC = 'assets/textures/classroom/blackboard.png'
im = Image.open(SRC).convert('RGB')



# --- Máscara de tiza = lo que difiere del fondo verde.
a = np.array(im).astype(float)
bg = np.median(a.reshape(-1, 3), axis=0)
lum = a.mean(axis=2)
bglum = lum.mean()
chalk = (a.max(axis=2) - a.min(axis=2) > 60) | (lum > np.percentile(lum, 70) + 18)
# La verdadera referencia del fondo: los píxeles más oscuros/verdes.
dist = np.linalg.norm(a - bg, axis=2)
chalk = dist > 26
chalk_d = ndi.binary_dilation(chalk, iterations=3)
# Fondo limpio: relleno suave con la media local de los píxeles de fondo.
valid = (~chalk_d).astype(float)
num = ndi.gaussian_filter(a * valid[..., None], (28, 28, 0))
den = ndi.gaussian_filter(valid, 28)[..., None]
fill = num / np.maximum(den, 1e-3)
clean = fill.copy()
rng = np.random.default_rng(3)
# Ruido de pizarra y marcas tenues de borrador.
clean += rng.normal(0, 3.0, clean.shape[:2])[..., None]
smear = ndi.gaussian_filter(rng.normal(0, 1, clean.shape[:2]), (2, 9)) * 14
clean += smear[..., None]
clean = np.clip(clean, 0, 255).astype(np.uint8)
Image.fromarray(clean).save('assets/textures/classroom/blackboard_clean.png')
# Capa de tiza (RGBA).
rgba = np.zeros(a.shape[:2] + (4,), np.uint8)
rgba[..., :3] = np.array(im)
rgba[..., 3] = np.where(chalk_d, 255, 0)
Image.fromarray(rgba).save('assets/textures/classroom/blackboard_chalk.png')
print('chalk px', int(chalk_d.sum()), 'of', chalk_d.size)
