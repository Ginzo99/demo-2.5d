"""Capas de suciedad (PNG con alfa) para la calzada y la acera de la calle.
Se colocan como planos sobre el suelo (scenes/props/StreetGrime.tscn). 16 px por metro.
Uso: python tools/build_street_grime.py"""
import numpy as np
from PIL import Image, ImageDraw

PPM = 16
OUT = "assets/textures/street/"
rng = np.random.default_rng(7)


def noise(w, h, scale, seed):
    r = np.random.default_rng(seed)
    gw, gh = max(2, w // scale + 2), max(2, h // scale + 2)
    g = r.random((gh, gw))
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(im).astype(float) / 255.0


def blob(a, cx, cy, rx, ry, color, alpha, jag=0.25, seed=0):
    h, w = a.shape[:2]
    r = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w]
    ang = np.arctan2((yy - cy) / ry, (xx - cx) / rx)
    wob = 1.0 + jag * np.sin(ang * 3 + r.random() * 6) * 0.5 + jag * np.sin(ang * 5 + r.random() * 6) * 0.35
    d = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2) / wob
    m = np.clip(1.0 - d, 0, 1)
    m = np.where(m > 0, np.minimum(1.0, m * 3.0), 0) * alpha
    over(a, m, color)


def over(a, mask, color):
    """Composición normal de `color` con alfa `mask` sobre el RGBA float `a`."""
    ca = a[..., 3]
    na = mask + ca * (1 - mask)
    for i in range(3):
        a[..., i] = np.where(na > 0, (color[i] * mask + a[..., i] * ca * (1 - mask)) / np.maximum(na, 1e-6), 0)
    a[..., 3] = na


def crack(a, x, y, length, seed, color=(0.10, 0.10, 0.12), alpha=0.85):
    r = np.random.default_rng(seed)
    h, w = a.shape[:2]
    ang = r.random() * 6.28
    for i in range(length):
        ix, iy = int(x), int(y)
        if 0 <= ix < w and 0 <= iy < h:
            m = np.zeros((h, w)); m[iy, ix] = alpha
            over(a, m, color)
        ang += (r.random() - 0.5) * 0.9
        x += np.cos(ang); y += np.sin(ang)
        if r.random() < 0.04 and length - i > 6:
            crack(a, x, y, (length - i) // 2, int(r.integers(1e6)), color, alpha)


def speckle(a, count, colors, alpha, region, seed, size=1):
    r = np.random.default_rng(seed)
    h, w = a.shape[:2]
    x0, y0, x1, y1 = region
    for _ in range(count):
        x = int(r.integers(x0, x1)); y = int(r.integers(y0, y1))
        c = colors[int(r.integers(len(colors)))]
        m = np.zeros((h, w)); m[y:y + size, x:x + size] = alpha
        over(a, m, c)


def quantize(a, levels=24):
    rgb = np.clip(a[..., :3], 0, 1)
    rgb = np.round(rgb * levels) / levels
    al = np.round(np.clip(a[..., 3], 0, 1) * 8) / 8  # alfa en escalones: look pixel-art.
    out = np.dstack([rgb, al])
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")


def road():
    w, h = 34 * PPM, 7 * PPM
    a = np.zeros((h, w, 4)); a[..., :3] = 0.1
    # Rodadas: dos bandas oscuras y pulidas por carril + borde de la calzada sucio junto al bordillo.
    n = noise(w, h, 14, 1)
    for zc in (2.0, 5.3):
        yy = np.arange(h)[:, None]
        for dz in (-0.55, 0.55):
            band = np.exp(-((yy / PPM - (zc + dz)) ** 2) / (2 * 0.16 ** 2))
            over(a, np.broadcast_to(band * (0.22 + 0.2 * n), (h, w)) * 0.5, (0.30, 0.30, 0.37))
    gut = np.exp(-((np.arange(h)[:, None] / PPM - 0.18) ** 2) / (2 * 0.22 ** 2))
    over(a, np.broadcast_to(gut * (0.45 + 0.45 * noise(w, h, 6, 2)), (h, w)) * 0.9, (0.26, 0.21, 0.16))
    # Parches de asfalto reparado.
    for i, (px, pz, pw, ph) in enumerate([(5.2, 4.4, 2.6, 1.2), (21.0, 2.0, 1.8, 2.4), (28.5, 5.6, 3.0, 0.9), (12.4, 1.3, 1.5, 1.0)]):
        m = np.zeros((h, w)); m[int(pz * PPM):int((pz + ph) * PPM), int(px * PPM):int((px + pw) * PPM)] = 0.7
        over(a, m, (0.14, 0.15, 0.18) if i % 2 == 0 else (0.36, 0.37, 0.43))
        edge = np.zeros((h, w)); y0, y1, x0, x1 = int(pz * PPM), int((pz + ph) * PPM), int(px * PPM), int((px + pw) * PPM)
        edge[y0:y1, x0:x0 + 1] = edge[y0:y1, x1 - 1:x1] = edge[y0:y0 + 1, x0:x1] = edge[y1 - 1:y1, x0:x1] = 0.85
        over(a, edge, (0.06, 0.06, 0.07))
    # Manchas de aceite bajo donde aparca el coche y donde para el bus.
    for i, (cx, cz, rx, rz) in enumerate([(-6.0, 1.9, 0.55, 0.28), (-5.2, 2.3, 0.3, 0.18), (9.8, 2.3, 0.7, 0.3), (-12.5, 3.1, 0.4, 0.22), (14.5, 4.6, 0.35, 0.2)]):
        blob(a, (cx + 17) * PPM, cz * PPM, rx * PPM, rz * PPM, (0.03, 0.03, 0.05), 0.85, 0.35, 10 + i)
        blob(a, (cx + 17) * PPM + 2, cz * PPM, rx * PPM * 0.5, rz * PPM * 0.45, (0.16, 0.2, 0.3), 0.35, 0.3, 30 + i)
    # Charcos con reflejo del cielo del amanecer.
    for i, (cx, cz, rx, rz) in enumerate([(-1.0, 4.9, 1.1, 0.38), (17.0 - 4.0, 3.6, 0.8, 0.3), (24.0 - 17.0, 6.4, 0.7, 0.25)]):
        blob(a, (cx + 17) * PPM, cz * PPM, rx * PPM, rz * PPM, (0.26, 0.28, 0.4), 0.85, 0.45, 50 + i)
        blob(a, (cx + 17) * PPM - 3, cz * PPM - 1, rx * PPM * 0.55, rz * PPM * 0.4, (0.85, 0.62, 0.66), 0.7, 0.4, 70 + i)
    # Grietas.
    for i, (cx, cz, ln) in enumerate([(3.0, 3.8, 46), (14.0, 5.8, 38), (26.0, 2.4, 52), (8.0, 1.6, 26), (31.0, 4.4, 34), (-2.0, 2.6, 28)]):
        crack(a, (cx + 17) * PPM if cx < 0 else cx * PPM + 8, cz * PPM, ln, 100 + i)
    # Alcantarillas.
    for mx, mz in ((6.5, 3.4), (-9.0, 5.7)):
        cx, cy = (mx + 17) * PPM, mz * PPM
        yy, xx = np.mgrid[0:h, 0:w]
        d = np.sqrt((xx - cx) ** 2 + ((yy - cy) * 1.0) ** 2)
        over(a, np.where(d < 11, 0.95, 0.0), (0.12, 0.12, 0.14))
        over(a, np.where((d < 9) & (((xx - cx).astype(int) % 3 == 0) | ((yy - cy).astype(int) % 3 == 0)), 0.8, 0.0), (0.22, 0.22, 0.25))
        over(a, np.where((d > 9.5) & (d < 11), 0.9, 0.0), (0.3, 0.3, 0.33))
    # Chicles, hojas y gravilla suelta.
    speckle(a, 520, [(0.7, 0.7, 0.75), (0.2, 0.2, 0.24), (0.55, 0.5, 0.4)], 0.8, (0, 0, w, h), 200)
    speckle(a, 90, [(0.5, 0.36, 0.2), (0.62, 0.5, 0.22)], 0.85, (0, 0, w, int(1.6 * PPM)), 201, 2)
    # Pintura gastada: frena un poco el contraste general con mugre transparente.
    over(a, noise(w, h, 10, 3) * 0.12, (0.1, 0.09, 0.09))
    quantize(a).save(OUT + "grime_road.png")


def sidewalk():
    w, h = 34 * PPM, int(3.4 * PPM)
    a = np.zeros((h, w, 4)); a[..., :3] = 0.1
    yy = np.arange(h)[:, None] / PPM
    # Mugre pegada a la fachada (z = -3.0 es y=0) y al bordillo (y=h).
    wall = np.exp(-(yy ** 2) / (2 * 0.28 ** 2)) * (0.5 + 0.5 * noise(w, h, 5, 11))
    over(a, np.broadcast_to(wall, (h, w)) * 0.75, (0.16, 0.13, 0.11))
    curb = np.exp(-(((h / PPM) - yy) ** 2) / (2 * 0.2 ** 2)) * (0.4 + 0.6 * noise(w, h, 4, 12))
    over(a, np.broadcast_to(curb, (h, w)) * 0.7, (0.2, 0.17, 0.13))
    # Manchas grandes de humedad y suciedad.
    for i in range(16):
        cx, cy = rng.uniform(0, w), rng.uniform(5, h - 5)
        blob(a, cx, cy, rng.uniform(10, 34), rng.uniform(4, 9), (0.28, 0.27, 0.3), rng.uniform(0.25, 0.5), 0.4, 300 + i)
    # Zona pisada delante de cada portal: pulida/oscura.
    for dx in (-13.0, -1.0, 7.0, 18.0, 26.0):
        blob(a, (dx + 17) * PPM, 8, 20, 9, (0.2, 0.19, 0.2), 0.3, 0.4, int(abs(dx)) + 400)
    # Grietas y juntas rotas.
    for i in range(14):
        crack(a, rng.uniform(0, w), rng.uniform(2, h - 2), int(rng.integers(14, 34)), 500 + i, (0.2, 0.19, 0.2), 0.8)
    # Chicles, colillas, papeles y hierbajos en las juntas.
    speckle(a, 150, [(0.72, 0.5, 0.58), (0.45, 0.45, 0.48)], 0.9, (0, 4, w, h - 3), 600, 2)
    speckle(a, 70, [(0.85, 0.83, 0.75), (0.8, 0.77, 0.6)], 0.9, (0, 4, w, h - 3), 601)
    speckle(a, 120, [(0.3, 0.45, 0.2), (0.38, 0.52, 0.24)], 0.9, (0, 0, w, 14), 602)
    speckle(a, 80, [(0.55, 0.38, 0.2), (0.45, 0.3, 0.16), (0.62, 0.5, 0.25)], 0.9, (0, 0, w, h), 603, 2)
    quantize(a).save(OUT + "grime_sidewalk.png")


road()
sidewalk()
print("ok")
