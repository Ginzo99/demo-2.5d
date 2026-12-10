# -*- coding: utf-8 -*-
"""Genera las claves de localización de los textos reescritos.
 - Añade/actualiza filas T_* en docs/textos.csv (keys,es,en).
 - Escribe tools/dialogue/apply.json: qué claves van en cada propiedad de cada nodo (lo aplica apply_texts.gd).
Idempotente. Uso: python tools/dialogue/build_texts.py   (desde la raíz del proyecto)"""
import csv, json, re, sys, os

sys.path.insert(0, os.path.dirname(__file__))
import rewrite_b as RB  # noqa: E402  (importa también rewrite_a)

R, LOOP, STAGES = RB.R, RB.LOOP, RB.STAGES
orig = json.load(open("tools/dialogue/texts_original.json", encoding="utf-8"))
items = list(orig.items())

ABBR = {"lines": "L", "repeat_lines": "R", "flag_lines": "F", "locked_lines": "LK", "locked_flag_lines": "LF",
        "enter_lines": "EN", "enter_repeat_lines": "ER", "stage_lines": "S"}
GENERIC = {"Talk", "InspectableItem"}
used_bases = set()
rows = []        # (key, es, en)
apply = []       # entradas para Godot


def base_name(scene: str, path: str) -> str:
    parts = path.split("/")
    name = parts[-2] + "_" + parts[-1] if parts[-1] in GENERIC and len(parts) > 1 else parts[-1]
    if parts[-1] == "InspectableItem" and len(parts) > 1:
        name = parts[-2]
    scene_short = scene.split("/")[-1].upper()
    base = re.sub(r"[^A-Z0-9]+", "_", f"T_{scene_short}_{name}".upper()).strip("_")
    return base


def add_rows(base: str, es: list, en: list) -> list:
    keys = []
    for n, (a, b) in enumerate(zip(es, en), 1):
        key = f"{base}_{n:02d}"
        rows.append((key, a, b))
        keys.append(key)
    return keys


for idx, (okey, _v) in enumerate(items):
    scene, path, prop = okey.split("|")
    base_core = base_name(scene, path)
    base = f"{base_core}_{ABBR[prop]}"
    n = 2
    while base in used_bases:
        base = f"{base_core}{n}_{ABBR[prop]}"
        n += 1
    used_bases.add(base)

    entry = {"scene": scene, "path": path, "prop": prop}
    if prop == "stage_lines":
        if idx not in STAGES:
            continue
        es_st, en_st = STAGES[idx]
        stages = []
        for s, (es, en) in enumerate(zip(es_st, en_st), 1):
            stages.append(add_rows(f"{base}{s}", es, en))
        entry["stages"] = stages
        apply.append(entry)
        continue
    if idx not in R:
        continue
    es, en = R[idx]
    if es is None:
        continue
    entry["keys"] = add_rows(base, es, en)
    if idx in LOOP:
        les, len_, res, ren = LOOP[idx]
        entry["loop_lines"] = add_rows(base + "_LOOP", les, len_)
        if res:
            entry["loop_repeat_lines"] = add_rows(base + "_LOOPR", res, ren)
    apply.append(entry)

# ---- CSV: conserva todo lo que no sea T_* y añade lo nuevo ----
path_csv = "docs/textos.csv"
with open(path_csv, encoding="utf-8", newline="") as f:
    old = list(csv.reader(f))
header, body = old[0], [r for r in old[1:] if r and not r[0].startswith("T_")]
for key, es, en in rows:
    body.append([key, es, en])
with open(path_csv, "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(header)
    w.writerows(body)
json.dump(apply, open("tools/dialogue/apply.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("claves nuevas:", len(rows), "entradas:", len(apply))
