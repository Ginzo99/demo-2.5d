"""Da a las texturas de interiores y objetos el acabado del pasillo del instituto: juntas biseladas,
desgaste y mapa de relieve (_n.png), y activa el relieve en sus materiales.
Parte siempre de los originales (tools/relief_src/), así que se puede repetir.
Uso: python tools/build_relief_maps.py"""
import glob
import os
import random
import re
import shutil
import zlib

import numpy as np
from PIL import Image

SRC = "tools/relief_src/"
# ruta: (bisel en las juntas, desgaste, fuerza del relieve)
TEXTURES = {
    "environment/floor_planks": (0.14, 7, 2.2),
    "environment/wallpaper": (0.0, 6, 0.9),
    "environment/trim_wood": (0.08, 5, 1.6),
    "environment/rug_woven": (0.0, 5, 1.8),
    "environment/rug_woven_green": (0.0, 5, 1.8),
    "bathroom/floor_tiles": (0.09, 6, 1.5),
    "bathroom/wall_tiles": (0.05, 4, 0.9),
    "livingroom/kitchen_tiles": (0.13, 7, 2.2),
    "props/wood_light": (0.08, 5, 1.6),
    "props/wood_dark": (0.08, 5, 1.6),
    "props/backpack_canvas": (0.0, 4, 1.4),
    "props/blanket_knit": (0.0, 3, 1.8),
    "props/chair_fabric": (0.0, 4, 1.4),
    "props/clothes_knit": (0.0, 3, 1.5),
    "props/curtain_folds": (0.0, 0, 2.0),
    "props/pillow_cloth": (0.0, 3, 1.2),
    "props/sheet_cloth": (0.0, 3, 1.2),
    "props/book_spines": (0.08, 3, 1.4),
}


def luminance(a):
    return a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11


def finish(rgba, bevel, wear, rng):
    a = rgba.astype(np.float32)
    lum = luminance(a)
    if bevel > 0.0:
        joint = lum < np.percentile(lum, 50) - lum.std() * 0.9
        light = ~joint & (np.roll(joint, 1, 0) | np.roll(joint, 1, 1))
        shadow = ~joint & (np.roll(joint, -1, 0) | np.roll(joint, -1, 1))
        a[light, :3] *= 1.0 + bevel
        a[shadow, :3] *= 1.0 - bevel
    if wear > 0:
        h, w = lum.shape
        g = np.array([[rng.uniform(-wear, wear) for _ in range(4)] for _ in range(4)])
        g = np.tile(g, (3, 3))
        big = Image.fromarray((g + 128).clip(0, 255).astype(np.uint8)).resize((w * 3, h * 3), Image.BICUBIC)
        a[..., :3] += (np.asarray(big, dtype=np.float32)[h:2 * h, w:2 * w] - 128)[..., None]
        for y in range(h):
            for x in range(w):
                if rng.random() < 0.12:
                    a[y, x, :3] += rng.randint(-wear * 2, wear * 2)
    return a.clip(0, 255).astype(np.uint8)


def normal_map(rgba, strength):
    h = luminance(rgba.astype(np.float32)) / 255.0
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-gx, gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8), "RGB")


def enable_relief(material, texture_name):
    text = open(material, encoding="utf-8", newline="").read()
    if "normal_enabled" in text:
        return False
    nl = "\r\n" if "\r\n" in text else "\n"
    ext = f'[ext_resource type="Texture2D" path="res://assets/textures/{texture_name}_n.png" id="9_normal"]'
    lines = text.split(nl)
    last = max(i for i, line in enumerate(lines) if line.startswith("[ext_resource"))
    lines.insert(last + 1, ext)
    at = lines.index("[resource]")
    lines[at + 1:at + 1] = ["normal_enabled = true", "normal_scale = 1.0", 'normal_texture = ExtResource("9_normal")']
    text = nl.join(lines)
    text = re.sub(r"load_steps=(\d+)", lambda m: f"load_steps={int(m.group(1)) + 1}", text, count=1)
    open(material, "w", encoding="utf-8", newline="").write(text)
    return True


def main():
    materials = glob.glob("assets/materials/**/*.tres", recursive=True)
    for name, (bevel, wear, strength) in TEXTURES.items():
        path = f"assets/textures/{name}.png"
        original = SRC + name.replace("/", "__") + ".png"
        if not os.path.exists(original):
            os.makedirs(SRC, exist_ok=True)
            shutil.copyfile(path, original)
        rgba = np.asarray(Image.open(original).convert("RGBA"))
        done = finish(rgba, bevel, wear, random.Random(zlib.crc32(name.encode())))
        Image.fromarray(done, "RGBA").save(path)
        normal_map(done, strength).save(f"assets/textures/{name}_n.png")
        for material in materials:
            if f"res://assets/textures/{name}.png" in open(material, encoding="utf-8").read():
                enable_relief(material, name)
                print("relieve:", material)
    open(SRC + ".gdignore", "w").close()


if __name__ == "__main__":
    main()
