"""Genera scenes/levels/classroom.tscn. Uso: python tools/build_classroom_scene.py
La escena resultante se edita a mano en Godot; este script solo la crea la primera vez."""
import math
import os
import sys

OUT = "scenes/levels/classroom.tscn"
res = {}
sub = []
nodes = []


def ext(kind, path, rid):
    res.setdefault(rid, f'[ext_resource type="{kind}" path="{path}" id="{rid}"]')
    return f'ExtResource("{rid}")'


def script(name, folder=""):
    return ext("Script", f"res://scripts/{folder}{name}.gd", "s_" + name.lower())


def tex(path):
    rid = "t_" + os.path.splitext(os.path.basename(path))[0]
    return ext("Texture2D", path, rid)


def scene(path, rid):
    return ext("PackedScene", path, rid)


def tf(x, y, z):
    return f"Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x}, {y}, {z})"


def look(direction, x=0.0, y=5.0, z=0.0):
    """Transform cuyo -Z apunta en `direction`."""
    fx, fy, fz = direction
    n = math.sqrt(fx * fx + fy * fy + fz * fz)
    bz = (-fx / n, -fy / n, -fz / n)
    rx, rz = bz[2], -bz[0]
    m = math.hypot(rx, rz)
    bx = (rx / m, 0.0, rz / m)
    by = (bz[1] * bx[2] - bz[2] * bx[1], bz[2] * bx[0] - bz[0] * bx[2], bz[0] * bx[1] - bz[1] * bx[0])
    v = [bx[0], by[0], bz[0], bx[1], by[1], bz[1], bx[2], by[2], bz[2], x, y, z]
    return "Transform3D(" + ", ".join(f"{k:.5f}" for k in v) + ")"


def node(name, parent, typ=None, inst=None, props=None, paths=(), extra=""):
    head = f'[node name="{name}"'
    if typ:
        head += f' type="{typ}"'
    if parent:
        head += f' parent="{parent}"'
    if paths:
        head += " node_paths=PackedStringArray(" + ", ".join(f'"{p}"' for p in paths) + ")"
    if inst:
        head += f" instance={inst}"
    head += extra + "]"
    body = "\n".join(f"{k} = {v}" for k, v in (props or {}).items())
    nodes.append(head + ("\n" + body if body else "") + "\n")


def q(s):
    return '"' + s.replace('"', '\\"') + '"'


def lines(*ls):
    return "PackedStringArray(" + ", ".join(q(s) for s in ls) + ")"


def path(p):
    return f'NodePath("{p}")'


def marker(parent, name, x, z, y=0.0):
    node(name, parent, "Marker3D", props={"transform": tf(x, y, z)})


def inspect(name, x, z, item_id, ls, repeat=None, shape="Shape_talk", prompt=None, parent="Inspectables", speaker="Evan"):
    props = {"transform": tf(x, 0, z), "item_id": q(item_id), "speaker_name": q(speaker), "lines": lines(*ls)}
    if repeat:
        props["repeat_lines"] = lines(*repeat)
    if prompt:
        props["prompt_text"] = q(prompt)
    node(name, parent, inst=scene("res://scenes/props/InspectableItem.tscn", "p_insp"), props=props)
    node("CollisionShape3D", name if parent == "." else f"{parent}/{name}", props={"shape": f'SubResource("{shape}")'}, extra=' index="0"')


def omni(name, x, y, z, color, energy, rng, shadow=False):
    props = {"transform": tf(x, y, z), "light_color": f"Color({color}, 1)", "light_energy": energy, "omni_range": rng,
             "omni_attenuation": 1.3}
    if shadow:
        props["shadow_enabled"] = "true"
    node(name, "Lights", "OmniLight3D", props=props)


def build():
    sub.append('''[sub_resource type="Environment" id="Env_class"]
background_mode = 1
background_color = Color(0.05, 0.05, 0.09, 1)
ambient_light_source = 2
ambient_light_color = Color(0.55, 0.6, 0.86, 1)
ambient_light_energy = 0.7
tonemap_mode = 3
tonemap_white = 5.0
glow_enabled = true
glow_intensity = 0.55
glow_strength = 1.0
glow_bloom = 0.06
glow_hdr_threshold = 0.95
adjustment_enabled = true
adjustment_contrast = 1.07
adjustment_saturation = 1.12
''')
    for sid, size in [("Shape_talk", "1.3, 1.8, 1.3"), ("Shape_door", "1.4, 2, 1.4"), ("Shape_board", "3.6, 2, 1.1"),
                      ("Shape_wide", "1.3, 1.8, 2.4")]:
        sub.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3({size})\n')

    node("Classroom", None, "Node3D", props={"script": script("LevelRoot"), "level_id": q("classroom")})
    node("WorldEnvironment", ".", "WorldEnvironment", props={"environment": 'SubResource("Env_class")'})
    node("Room", ".", "Node3D", props={"script": script("ClassroomBuilder")})

    node("Lights", ".", "Node3D")
    node("Sun", "Lights", "DirectionalLight3D", props={
        "transform": look((0.8, -0.55, 0.12)), "light_color": "Color(1, 0.76, 0.46, 1)", "light_energy": 2.3,
        "shadow_enabled": "true", "shadow_bias": 0.04, "shadow_normal_bias": 1.0,
        "directional_shadow_mode": 0, "directional_shadow_max_distance": 22.0})
    omni("CeilingFront", 0.0, 3.0, -3.0, "0.9, 0.93, 1", 0.9, 7.0)
    omni("CeilingBack", 0.5, 3.0, 1.4, "0.9, 0.93, 1", 0.75, 6.5)
    omni("BoardGlow", 0.0, 2.9, -4.3, "1, 0.9, 0.7", 0.7, 3.4)
    omni("WindowBounce", -3.7, 1.5, -0.6, "1, 0.66, 0.4", 0.85, 5.0)
    omni("DeskLamp", -2.2, 1.15, -3.85, "1, 0.75, 0.4", 0.9, 1.8)
    omni("DoorSpill", 3.9, 1.8, -3.5, "1, 0.85, 0.55", 0.5, 2.6)
    omni("CoolFill", 3.8, 2.4, 1.8, "0.5, 0.58, 1", 0.55, 5.5)
    node("DynamicLight", "Lights/WindowBounce", "Node", props={"script": script("DynamicLight"), "mode": 2, "amount": 0.18, "speed": 0.5})

    # ----- Personajes
    node("Player", ".", inst=scene("res://scenes/characters/Player.tscn", "p_player"), props={"transform": tf(3.8, 0, -3.5)})
    node("Daniel", ".", inst=scene("res://scenes/characters/Daniel.tscn", "p_daniel"), props={"transform": tf(4.0, 0, -2.9)})
    for name, file, x in [("EvanSeated", "sit_evan", 1.0), ("DanielSeated", "sit_daniel", -1.0)]:
        node(name, ".", "Node3D", props={"transform": tf(x, 0, -1.1), "visible": "false"})
        node("Sprite", name, "Node3D")
        node("Image", f"{name}/Sprite", "Sprite3D", props={
            "transform": tf(0, 0.8908, 0), "pixel_size": 0.0068, "shaded": "true", "alpha_cut": 1, "texture_filter": 2,
            "texture": tex(f"res://assets/sprites/classroom/{file}.png"), "script": script("SpriteIdle")})

    T = "res://assets/sprites/classroom/teacher_"
    arr = lambda kind, n: "Array[Texture2D]([" + ", ".join(tex(f"{T}walk_{kind}_{i}.png") for i in range(n)) + "])"
    node("Teacher", ".", "AnimatedSprite3D", props={
        "transform": tf(4.0, 0.956, -3.5), "pixel_size": 0.0073, "shaded": "true", "alpha_cut": 1, "texture_filter": 2,
        "script": script("ClassroomTeacher"), "idle_down": tex(T + "idle_down.png"), "idle_side": tex(T + "idle_side.png"),
        "walk_down": arr("down", 4), "walk_side": arr("side", 8)})
    inspect("TeacherTalk", -1.9, -2.9, "npc_harris", ["Mr. Harris::Ahora no."], prompt="Hablar", speaker="Mr. Harris", parent=".")

    # ----- Recorridos y planos de cámara
    node("Markers", ".", "Node3D")
    for group, pts in [("EvanPath", [(3.8, -3.4), (3.0, -2.7), (1.95, -2.5), (1.95, -1.05), (1.0, -1.1)]),
                       ("DanielPath", [(4.05, -2.9), (3.0, -2.55), (0.0, -2.6), (0.0, -1.05), (-1.0, -1.1)])]:
        node(group, "Markers", "Node3D")
        for i, (x, z) in enumerate(pts):
            marker(f"Markers/{group}", f"P{i}", x, z)
    marker("Markers", "EvanStand", 1.95, -0.9)
    marker("Markers", "DanielStand", 0.0, -0.9)
    marker("Markers", "TeacherDoor", 4.0, -3.5)
    marker("Markers", "TeacherSpot", 0.0, -3.5)
    marker("Markers", "TeacherDesk", -1.7, -3.5)
    marker("Markers", "ShotEntrance", 0.8, -0.8)
    marker("Markers", "ShotSeats", 0.0, -0.4)
    marker("Markers", "ShotTeacher", 0.0, -0.9)
    marker(".", "CameraFocus", 0.8, -0.8)

    node("RhythmExam", ".", "CanvasLayer", props={"layer": 95, "script": script("RhythmExamMinigame", "ui/")})

    evan = ", ".join(path(f"../Markers/EvanPath/P{i}") for i in range(5))
    dani = ", ".join(path(f"../Markers/DanielPath/P{i}") for i in range(5))
    refs = {
        "daniel": "../Daniel", "daniel_talk": "../Daniel/Talk", "teacher": "../Teacher", "teacher_talk": "../TeacherTalk",
        "evan_seated": "../EvanSeated", "daniel_seated": "../DanielSeated", "evan_stand": "../Markers/EvanStand",
        "daniel_stand": "../Markers/DanielStand", "teacher_door": "../Markers/TeacherDoor",
        "teacher_spot": "../Markers/TeacherSpot", "teacher_desk": "../Markers/TeacherDesk", "camera": "../Camera3D",
        "camera_focus": "../CameraFocus", "shot_entrance": "../Markers/ShotEntrance", "shot_seats": "../Markers/ShotSeats",
        "shot_teacher": "../Markers/ShotTeacher", "minigame": "../RhythmExam"}
    props = {"script": script("ClassroomExamScene")}
    props.update({k: path(v) for k, v in refs.items()})
    props["evan_path"] = f"[{evan}]"
    props["daniel_path"] = f"[{dani}]"
    node("Exam", ".", "Node", props=props, paths=list(refs) + ["evan_path", "daniel_path"])

    # ----- Interactuables y puerta (tras el examen)
    node("Inspectables", ".", "Node3D")
    inspect("Blackboard", 0.0, -4.7, "class_board",
            ["(La pizarra. «FINAL EXAM». Por si alguien tenía dudas.)", "(Abajo hay una cara dibujada con una flecha: «robot». Se le parece bastante.)"],
            ["(Sigo sin saber cuánto vale la x. Y ya no pienso averiguarlo.)"], "Shape_board")
    inspect("Bookshelf", 3.7, -1.2, "class_books",
            ["(Libros de mates de todos los años. El más usado sirve para calzar la puerta.)"], None, "Shape_wide")
    inspect("Windows", -3.8, -0.6, "class_window",
            ["(Fuera hace un día perfecto. Qué falta de respeto, en día de examen.)"], None, "Shape_wide")
    node("Doors", ".", "Node3D")
    node("ExitDoor", "Doors", "Area3D", props={
        "transform": tf(3.95, 0, -3.5), "script": script("SceneDoor"), "prompt_text": q("Salir al pasillo"),
        "door_id": q("classroom_door"), "target_scene": q("res://scenes/levels/school.tscn"),
        "target_door_id": q("math_class"), "spawn_point": path("SpawnPoint"), "arrive_facing": '&"side"',
        "arrive_flip_left": "true", "required_flag": q("math_exam_done"),
        "locked_lines": lines("(No puedo irme en mitad del examen. Por desgracia.)")}, paths=["spawn_point"])
    node("CollisionShape3D", "Doors/ExitDoor", "CollisionShape3D", props={"transform": tf(0, 1, 0), "shape": 'SubResource("Shape_door")'})
    node("SpawnPoint", "Doors/ExitDoor", "Marker3D", props={"transform": tf(-0.25, 0, 0)})

    node("Camera3D", ".", "Camera3D", props={
        "transform": "Transform3D(1, 0, 0, 0, 0.947, 0.321, 0, -0.321, 0.947, 0.8, 3.3, 6)", "current": "true", "fov": 46.0,
        "script": script("Camera25D"), "target": path("../CameraFocus"), "offset": "Vector3(0, 3.3, 6.9)",
        "look_at_on_ready": "false", "align_to_offset_on_ready": "true", "follow_speed": 3.0, "look_ahead": 0.2,
        "dialogue_box": path("../DialogueBox"), "dialogue_zoom": 0.88, "dialogue_focus_blend": 0.25,
        "dialogue_transition_speed": 2.5, "limit_x": "Vector2(-1.2, 1.2)", "limit_z": "Vector2(-1.8, 1.2)"},
        paths=["target", "dialogue_box"])
    node("DialogueBox", ".", inst=scene("res://scenes/ui/DialogueBox.tscn", "p_dlg"))
    node("PauseMenu", ".", inst=scene("res://scenes/ui/PauseMenu.tscn", "p_pause"))
    node("PixelArtRenderer", ".", "CanvasLayer", props={"layer": -1, "script": script("PixelArtRenderer"),
         "target_lines": 270, "color_levels": 24, "dither_strength": 0.4})


def main():
    if os.path.exists(OUT) and "--force" not in sys.argv:
        sys.exit(OUT + " ya existe (usa --force para regenerarla).")
    build()
    out = ["[gd_scene format=3]\n"] + list(res.values()) + [""] + sub
    txt = "\n".join(out) + "\n" + "\n".join(nodes)
    open(OUT, "w", encoding="utf8", newline="\n").write(txt)
    print(OUT, len(txt.splitlines()), "líneas")


if __name__ == "__main__":
    main()
