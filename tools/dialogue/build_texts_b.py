# -*- coding: utf-8 -*-
"""Parte B: textos de secuencias y correos. Escribe filas S_* / MAIL_* / CHAPTER_* en docs/textos.csv y tools/dialogue/apply_b.json.
Uso: python tools/dialogue/build_texts_b.py   (desde la raíz del proyecto)"""
import csv, json, re, sys, os

sys.path.insert(0, os.path.dirname(__file__))
from rewrite_c import RC, MAILS  # noqa: E402

orig = json.load(open("tools/dialogue/texts_original_b.json", encoding="utf-8"))
rows, apply = [], []
for idx, okey in enumerate(orig):
    if idx not in RC:
        continue
    scene, path, prop = okey.split("|")
    node = path.split("/")[-1]
    base = re.sub(r"[^A-Z0-9]+", "_", f"S_{scene.split('/')[-1]}_{node}_{prop}".upper()).strip("_")
    es, en = RC[idx]
    keys = []
    for n, (a, b) in enumerate(zip(es, en), 1):
        keys.append(f"{base}_{n:02d}")
        rows.append((keys[-1], a, b))
    apply.append({"scene": scene, "path": path, "prop": prop, "keys": keys})
for key, (es, en) in MAILS.items():
    rows.append((key, es, en))
rows.append(("CHAPTER_1_TITLE", "CAPÍTULO 1", "CHAPTER 1"))
rows.append(("CHAPTER_1_TIME", "Viernes otra vez", "Friday again"))

p = "docs/textos.csv"
with open(p, encoding="utf-8", newline="") as f:
    old = list(csv.reader(f))
body = [r for r in old[1:] if r and not (r[0].startswith("S_") or r[0].startswith("MAIL_") or r[0].startswith("CHAPTER_"))]
with open(p, "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(old[0]); w.writerows(body); w.writerows(rows)
json.dump(apply, open("tools/dialogue/apply_b.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("filas:", len(rows), "entradas:", len(apply))
