"""Coches (rojo, furgoneta, verde) y mochila a partir de las imágenes originales (fondo claro).
Los coches se espejan para mirar a -x (aparcados en el carril cercano). Uso:
python tools/prep_vehicles.py <carpeta_imagenes>"""
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, "tools")
import prep_sprites as P

OUT = "assets/sprites/props/"


def largest_part(img):
    """Se queda con el objeto principal (y trozos finos cercanos, como la antena); borra motas sueltas."""
    from scipy import ndimage
    a = np.array(img)
    solid = a[..., 3] > 128
    lab, n = ndimage.label(solid, structure=np.ones((3, 3)))
    if n == 0:
        return img
    sizes = ndimage.sum(solid, lab, range(1, n + 1))
    main = int(np.argmax(sizes)) + 1
    ys, xs = np.nonzero(lab == main)
    x0, x1, y0, y1 = xs.min() - 14, xs.max() + 14, ys.min() - 14, ys.max() + 14
    keep = lab == main
    for i in range(1, n + 1):
        if i == main or sizes[i - 1] < 3:
            continue
        yy, xx = np.nonzero(lab == i)
        if xx.min() >= x0 and xx.max() <= x1 and yy.min() >= y0 and yy.max() <= y1:
            keep |= lab == i
    a[..., 3] = np.where(keep, 255, 0)
    return Image.fromarray(a)


def trim(img, block):
    img = P.crop_to_pixels(img, block)
    a = np.array(img)
    a[..., 3] = np.where(a[..., 3] > 128, 255, 0)
    img = largest_part(Image.fromarray(a))
    return img.crop(img.getchannel("A").getbbox())


def fix_checker(img):
    """El coche verde trae el «transparente» dibujado en las ventanas: lo sustituye por cristal."""
    a = np.array(img).astype(int)
    h, w = a.shape[:2]
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = (r + g + b) / 3
    bluish = (b - r > 12) & (lum > 120) & (a[..., 3] > 0) & (np.arange(h)[:, None] < h * 0.55)
    ys, xs = np.nonzero(bluish)
    for y, x in zip(ys, xs):
        base = np.array([84, 118, 140]) + int(y / h * 40)
        if (x * 2 + y) % 17 < 2:
            base = base + 34 # Reflejo en diagonal.
        a[y, x, :3] = base
    return Image.fromarray(a.astype(np.uint8))


def vehicles():
    spec = {25: ("car_red", 8.3), 26: ("van_white", 9.36), 27: ("car_green", 9.36)}
    for n, (name, block) in spec.items():
        im = P.load(n)
        im = P.kill_whites(im, thr=250) if False else im
        im = trim(im, block)
        if name == "car_green":
            im = fix_checker(im)
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
        im.save(OUT + name + ".png")
        print(name, im.size)


def backpack():
    im = P.load(28)
    arr = np.array(im)
    white = (arr[..., :3].min(axis=2) > 225) & (arr[..., 3] > 0)
    arr[white, 3] = 0 # Huecos blancos (asa, tirante) también fuera.
    im = trim(Image.fromarray(arr), 10.6)
    a2 = np.array(im)
    a2[-2:, :, 3] = 0 # Sin la línea de suelo.
    im = Image.fromarray(a2)
    im = im.crop(im.getchannel("A").getbbox())
    im.save(OUT + "backpack_native.png")
    print("backpack", im.size)


if __name__ == "__main__":
    vehicles()
    backpack()
