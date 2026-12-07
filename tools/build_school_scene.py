"""Genera scenes/levels/school.tscn (pasillo vertical del instituto). Uso: python tools/build_school_scene.py
La escena resultante se edita a mano en Godot; este script solo la crea la primera vez."""
import math

HW = 2.5          # Mitad del ancho del pasillo.
ZN = -33.0        # Fondo.
res = {}          # id -> línea ext_resource
sub = []
nodes = []


def ext(kind, path, rid):
    if rid not in res:
        res[rid] = f'[ext_resource type="{kind}" path="{path}" id="{rid}"]'
    return f'ExtResource("{rid}")'


def tex(name):
    return ext("Texture2D", f"res://assets/textures/school/{name}.png", "t_" + name)


def spr(path, rid):
    return ext("Texture2D", path, rid)


def script(name):
    return ext("Script", f"res://scripts/{name}.gd", "s_" + name.lower())


def scene(path, rid):
    return ext("PackedScene", path, rid)


def tf(x, y, z, ry=0.0, rx=0.0):
    """Transform3D con giro en Y (grados) y, opcional, en X."""
    a = math.radians(ry)
    c, s = math.cos(a), math.sin(a)
    if rx:
        b = math.radians(rx)
        cb, sb = math.cos(b), math.sin(b)
        # x=(1,0,0), y=(0,cb,sb), z=(0,-sb,cb)
        return f"Transform3D(1, 0, 0, 0, {cb:.5f}, {-sb:.5f}, 0, {sb:.5f}, {cb:.5f}, {x}, {y}, {z})"
    return f"Transform3D({c:.5f}, 0, {s:.5f}, 0, 1, 0, {-s:.5f}, 0, {c:.5f}, {x}, {y}, {z})"


def node(name, parent, typ=None, inst=None, props=None, extra=""):
    head = f'[node name="{name}"'
    if typ:
        head += f' type="{typ}"'
    if parent:
        head += f' parent="{parent}"'
    if inst:
        head += f" instance={inst}"
    head += extra + "]"
    body = "\n".join(f"{k} = {v}" for k, v in (props or {}).items())
    nodes.append(head + ("\n" + body if body else "") + "\n")


def q(s):
    return '"' + s.replace('"', '\\"') + '"'


def lines(*ls):
    return "PackedStringArray(" + ", ".join(q(l) for l in ls) + ")"


# ---------------------------------------------------------------- piezas
P = {"n": 0}


def pic(parent, name, texname, x, y, z, side, texel=0.03, lit=None, energy=1.5, frame=0.0, rot=None, inset=0.02, fmat=None, fdepth=None):
    """Cuadro/cartel en una pared. side: -1 izquierda (mira a +X), 1 derecha (mira a -X), 0 frente (+Z)."""
    ry = {-1: 90.0, 1: -90.0, 0: 0.0}[side]
    px = x + (inset if side == -1 else -inset if side == 1 else 0.0)
    pz = z + (inset if side == 0 else 0.0)
    props = {"transform": tf(px, y, pz, ry) if rot is None else rot,
             "script": script("WallPicture"), "texture": tex(texname), "texel_size": texel, "frame_width": frame}
    if fmat and frame > 0:
        props["frame_material"] = f'SubResource("{fmat}")'
    if fdepth:
        props["frame_depth"] = fdepth
    if lit:
        props["emission_texture"] = tex(lit)
        props["emission_energy"] = energy
    node(name, parent, "Node3D", props=props)


def floorpic(parent, name, texname, x, z, texel=0.03, ry=0.0):
    props = {"transform": f"Transform3D(1, 0, 0, 0, 0, 1, 0, -1, 0, {x}, 0.015, {z})",
             "script": script("WallPicture"), "texture": tex(texname), "texel_size": texel, "frame_width": 0.0}
    node(name, parent, "Node3D", props=props)


def sprite(parent, name, path, rid, x, y, z, pix=0.0068, idle=True, flip=False, extra_props=None):
    props = {"transform": tf(x, y, z), "pixel_size": pix, "shaded": "true", "alpha_cut": 1, "texture_filter": 2,
             "texture": spr(path, rid)}
    if flip:
        props["flip_h"] = "true"
    if idle:
        props["script"] = script("SpriteIdle")
    props.update(extra_props or {})
    node(name, parent, "Sprite3D", props=props)


def inspect(name, x, z, item_id, speaker, ls, repeat=None, prompt=None, shape="Shape_talk", y=0.0):
    props = {"transform": tf(x, y, z), "item_id": q(item_id), "speaker_name": q(speaker), "lines": lines(*ls)}
    if repeat:
        props["repeat_lines"] = lines(*repeat)
    if prompt:
        props["prompt_text"] = q(prompt)
    node(name, "Inspectables", inst=scene("res://scenes/props/InspectableItem.tscn", "p_insp"), props=props)
    node("CollisionShape3D", f"Inspectables/{name}", inst=None, props={"shape": f'SubResource("{shape}")'}, extra=' index="0"')


# ---------------------------------------------------------------- construcción
def build():
    # ----- Raíz, entorno, luces
    sub.append('''[sub_resource type="Environment" id="Environment_school"]
background_mode = 1
background_color = Color(0.03, 0.04, 0.07, 1)
ambient_light_source = 2
ambient_light_color = Color(0.56, 0.62, 0.8, 1)
ambient_light_energy = 0.34
tonemap_mode = 3
tonemap_white = 4.5
glow_enabled = true
glow_intensity = 0.5
glow_strength = 0.95
glow_bloom = 0.05
glow_hdr_threshold = 0.9
fog_enabled = true
fog_light_color = Color(0.62, 0.66, 0.78, 1)
fog_light_energy = 0.5
fog_density = 0.006
fog_sky_affect = 0.0
adjustment_enabled = true
adjustment_contrast = 1.06
adjustment_saturation = 1.1
''')
    for mid, col, rough, metal in [("Mat_wood", "Color(0.36, 0.23, 0.13, 1)", 0.55, 0.0), ("Mat_dark", "Color(0.16, 0.18, 0.23, 1)", 0.45, 0.4),
                                   ("Mat_white", "Color(0.9, 0.88, 0.8, 1)", 0.6, 0.0)]:
        sub.append(f'[sub_resource type="StandardMaterial3D" id="{mid}"]\nalbedo_color = {col}\nroughness = {rough}\nmetallic = {metal}\n')
    for sid, size in [("Shape_talk", "1.6, 1.8, 1.6"), ("Shape_wide", "1.6, 1.8, 2.6"), ("Shape_door", "1.4, 2, 1.6"),
                      ("Shape_exit", "4.6, 2, 1.0"), ("Shape_math", "3.4, 2, 1.6"), ("Shape_kid", "0.6, 1.8, 0.5")]:
        sub.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3({size})\n')

    node("School", None, "Node3D", props={"script": script("LevelRoot"), "level_id": q("school")})
    node("WorldEnvironment", ".", "WorldEnvironment", props={"environment": 'SubResource("Environment_school")'})
    node("Hall", ".", "Node3D", props={"script": script("SchoolHallBuilder"), "half_width": HW, "z_north": ZN,
         "alcove_depth": 7.6, "alcove_ceiling": 4.9, "alcove_z_south": -25.2, "alcove_z_north": -30.8, "rib_z": "PackedFloat32Array(-1.4, -10.0, -22.6)", "sun_left": "PackedFloat32Array(-6.4, -19.0, -31.0)", "sun_right": "PackedFloat32Array(-16.6)"})

    # Luces
    node("Lights", ".", "Node3D")
    zs = [-1.6 - 4.0 * i for i in range(8)]
    for i, z in enumerate(zs):
        props = {"transform": tf(0, 3.0, z), "light_color": "Color(0.92, 0.96, 1, 1)", "light_energy": 0.95,
                 "omni_range": 6.4, "omni_attenuation": 1.1}
        node(f"Tube{i}", "Lights", "OmniLight3D", props=props)
        if i in (3, 6):   # Tubos que parpadean (el de la mitad y otro cerca del fondo).
            node("DynamicLight", f"Lights/Tube{i}", "Node", props={"script": script("DynamicLight"), "amount": 0.55 if i == 6 else 0.2, "speed": 7.0 if i == 6 else 3.0})
    for i, (x, z) in enumerate([(-2.2, -6.4), (-2.2, -19.0), (-2.2, -31.0), (2.2, -16.6)]):
        props = {"transform": tf(x, 1.9, z), "light_color": "Color(1, 0.72, 0.46, 1)", "light_energy": 2.4,
                 "omni_range": 5.5, "omni_attenuation": 1.2, "shadow_enabled": "true" if i < 2 else "false"}
        node(f"Sun{i}", "Lights", "OmniLight3D", props=props)
    node("AlcoveLamp", "Lights", "OmniLight3D", props={"transform": tf(6.2, 3.8, -28.0), "light_color": "Color(0.95, 0.97, 1, 1)", "light_energy": 1.3, "omni_range": 8.0})
    node("AlcoveSun", "Lights", "OmniLight3D", props={"transform": tf(5.0, 2.2, -29.4), "light_color": "Color(1, 0.72, 0.46, 1)", "light_energy": 2.4, "omni_range": 5.5})
    node("EndGlow", "Lights", "OmniLight3D", props={"transform": tf(0, 2.2, -31.4), "light_color": "Color(1, 0.84, 0.6, 1)",
         "light_energy": 1.4, "omni_range": 5.0})
    node("DynamicLight", "Lights/EndGlow", "Node", props={"script": script("DynamicLight"), "amount": 0.06, "speed": 0.7})
    node("Fill", "Lights", "DirectionalLight3D", props={"transform": "Transform3D(1, 0, 0, 0, 0.819152, 0.573576, 0, -0.573576, 0.819152, 0, 5, 6)",
         "light_color": "Color(0.55, 0.62, 0.95, 1)", "light_energy": 0.16, "light_specular": 0.0})

    # ----- Decoración de paredes
    node("Decor", ".", "Node3D")
    L, R = -HW, HW
    # Props 3D (taquillas, puertas, ventanas, fuente, asientos).
    node("Props3D", ".", "Node3D")
    P3 = script("SchoolProp3D")

    def prop3d(name, kind, x, z, side, **kw):
        props = {"transform": tf(x, 0, z, {-1: 90.0, 1: -90.0, 0: 0.0}[side]), "script": P3, "kind": kind}
        props.update(kw)
        node(name, "Props3D", "Node3D", props=props)

    def hexcol(h):
        h = h.strip('"')
        return "Color(%.3f, %.3f, %.3f, 1)" % tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

    def cols(*hexs):
        return "PackedColorArray(" + ", ".join(hexs) + ")"

    def window3d(name, side, z, x=None):
        x = (L if side == -1 else R) if x is None else x
        prop3d(name, 4, x, z, side, opening="Vector2(1.8, 1.92)", center_y=1.95)
        pic("Decor", name + "Glass", "window", x, 1.95, z, side, 0.03, "window_lit", 1.7, inset=0.05)

    def door3d(name, key, side, z, color_hex, lit=True, note_tex=None, note_h=0.28):
        x = L if side == -1 else R
        prop3d(name, 1, x, z, side, accent=hexcol(color_hex), opening="Vector2(0.9, 2.0)", center_y=1.0)
        pic("Decor", name + "Slab", "door_" + key, x, 1.0, z, side, 0.025, ("door_" + key + "_lit") if lit else None, 1.2, inset=0.05)
        pic("Decor", name + "Plate", "plate_" + key, x, 2.3, z, side, 0.025, inset=0.14)
        if note_tex:
            pic("Decor", name + "Note", note_tex, x, 0.62, z, side, 0.02, inset=0.09)

    # Izquierda (mira a +X)
    prop3d("LockersA", 0, L, -3.4, -1, count=6, styles='PackedStringArray("blue", "red", "blue", "green")', sock_index=2, seed_value=11)
    window3d("WindowL1", -1, -6.4)
    pic("Decor", "BoardA", "board_a", L, 1.75, -8.8, -1, 0.03, frame=0.05, fmat="Mat_wood", fdepth=0.05)
    door3d("Door1A", "1a", -1, -11.4, '"5c9a7a"', True, "note_1a")
    prop3d("LockersB", 0, L, -15.6, -1, count=6, styles='PackedStringArray("red", "yellow", "blue")', open_index=4, eyes="true", seed_value=12)
    window3d("WindowL2", -1, -19.0)
    door3d("DoorStaff", "staff", -1, -21.6, '"7a5c9a"', False, "note_staff")
    pic("Decor", "PosterPen", "poster_pen", L, 1.7, -23.9, -1, 0.0111, frame=0.012, fmat="Mat_dark")
    prop3d("LockersC", 0, L, -27.3, -1, count=6, styles='PackedStringArray("green", "blue", "red")', seed_value=13)
    window3d("WindowL3", -1, -31.0)
    prop3d("Fountain", 3, L, -13.5 + 0.0, -1)   # Fuente de acero con azulejos (entre 1ºA y las taquillas).
    # Derecha (mira a -X)
    prop3d("Trophy3D", 7, R, -3.1, 1, opening="Vector2(1.5, 1.633)", front_texture=tex("trophy"))
    pic("Decor", "PosterRun", "poster_run", R, 1.75, -5.7, 1, 0.0111)
    door3d("Door2B", "2b", 1, -7.8, '"5c7a9a"', True, "note_2b")
    door3d("DoorLibrary", "library", 1, -14.0, '"8a5a3a"', True, "note_library")
    window3d("WindowR1", 1, -16.6)
    prop3d("Extinguisher3D", 8, R, -18.9, 1, tank_uv_offset=0.1)
    door3d("Door3A", "3a", 1, -21.3, '"9a7a5c"', True)
    pic("Decor", "Clock", "clock", R, 2.85, -22.4, 1, 0.0111)
    pic("Decor", "BoardB", "board_b", R, 1.55, -23.8, 1, 0.03, frame=0.05, fmat="Mat_wood", fdepth=0.05)
    # Escalera al piso de arriba (pegada a la pared derecha, sube hacia el fondo).
    prop3d("Stairs", 9, 3.6, -30.8, 0, count=13, opening="Vector2(2.6, 0.15)", stair_tread=0.4)
    window3d("AlcoveWindow", 0, -30.8, 5.0)
    pic("Decor", "PlateStairs", "plate_stairs", R, 3.15, -28.0, 1, 0.025, inset=0.2)
    # Carteles perpendiculares (de bandera) sobre las puertas: se leen de frente.
    for name, tx, x, z in [("BladeA", "blade_1a", -2.05, -11.4), ("BladeB", "blade_2b", 2.05, -7.8), ("BladeS", "blade_staff", -2.05, -21.6),
                           ("BladeL", "blade_lib", 2.05, -14.0), ("BladeC", "blade_3a", 2.05, -21.3)]:
        pic("Decor", name, tx, x, 2.8, z, 0, 0.03)
    # Fondo: puerta doble de Mates, rótulo y cartel
    prop3d("MathFrame", 2, 0.0, ZN + 0.045, 0, accent="Color(0.64, 0.36, 0.23, 1)", opening="Vector2(2.2, 2.2)", center_y=1.1)
    pic("Decor", "DoorMath", "door_math", 0.0, 1.1, ZN + 0.045, 0, 0.025, "door_math_lit", 1.3, inset=0.05)
    pic("Decor", "PlateMath", "plate_math", 0.0, 2.58, ZN + 0.045, 0, 0.025, inset=0.17)
    pic("Decor", "Banner", "banner", 0.0, 3.03, ZN + 0.07, 0, 0.03)
    pic("Decor", "SignQuiet", "sign_quiet", -1.9, 2.8, -29.0, 0, 0.025)
    pic("Decor", "SignHint", "sign_math_hint", -1.9, 2.8, -25.6, 0, 0.025)

    floorpic("Decor", "Doormat", "doormat", 0.0, -0.1, 0.0111)
    # Luces de las aulas: el cristal de cada puerta ilumina un poco el pasillo.
    for nm, x, z in [("Door1A", -2.0, -11.4), ("Door2B", 2.0, -7.8), ("DoorLib", 2.0, -14.0), ("Door3A", 2.0, -21.3)]:
        node("Spill" + nm, "Lights", "OmniLight3D", props={"transform": tf(x, 1.5, z), "light_color": "Color(1, 0.86, 0.55, 1)",
             "light_energy": 0.55, "omni_range": 2.6})

    # ----- Objetos de pie (de frente a la cámara)
    node("Props", ".", "Node3D")
    from PIL import Image as _Im
    def tall(name):
        w, h = _Im.open(f"assets/textures/school/{name}.png").size
        return w, h
    lw, lh = tall("lostfound")
    ww, wh = tall("wet_floor")
    sprite("Props", "LostFound", "res://assets/textures/school/lostfound.png", "t_lostfound", -1.55, lh * 0.0111 / 2, -24.6, 0.0111, idle=False)
    sprite("Props", "WetFloor", "res://assets/textures/school/wet_floor.png", "t_wet_floor", 0.2, wh * 0.0111 / 2, -4.6, 0.0111, idle=False)
    node("LostFoundBody", "Props", "StaticBody3D", props={"transform": tf(-1.55, 0.4, -24.6)})
    sub.append('[sub_resource type="BoxShape3D" id="Col_LostFound"]\nsize = Vector3(1.4, 0.8, 0.5)\n')
    node("CollisionShape3D", "Props/LostFoundBody", "CollisionShape3D", props={"shape": 'SubResource("Col_LostFound")'})

    # ----- Alumnos
    node("Students", ".", "Node3D")
    ST = "res://assets/sprites/kids/"
    # De pie.
    sprite("Students", "Marcus", ST + "stand_marcus.png", "k_marcus", -1.35, 0.8364, -12.3)
    sprite("Students", "Lily", ST + "stand_lily.png", "k_lily", -1.3, 0.918, -29.9)
    for nm, x, z in [("Marcus", -1.35, -12.3), ("Lily", -1.3, -29.9)]:
        node(nm + "Body", "Students", "StaticBody3D", props={"transform": tf(x, 0.9, z)})
        node("CollisionShape3D", f"Students/{nm}Body", "CollisionShape3D", props={"shape": 'SubResource("Shape_kid")'})
    # Caminantes (de arriba a abajo, hacia la cámara). Cada pasada elige un aspecto al azar.
    node("Walkers", ".", "Node3D")
    looks = [spr(f"res://assets/sprites/walkers/{n}_{v}_down.png", f"w_{n}_{v}") for v in range(4) for n in ("chica", "chico1", "chico2", "chico3")]
    # Cada ruta empieza y acaba delante de una puerta (nunca en pared o taquillas).
    # Puertas: 1ºA (izq, -11.4), Profesores (izq, -21.6), 2ºB (der, -7.8), Biblioteca (der, -14), 3ºA (der, -21.3), Mates (fondo).
    walks = [
        # 3ºA -> 2ºB
        ("Brandon", [(2.2, -21.3), (1.3, -21.0), (0.9, -17.0), (1.0, -9.6), (1.4, -7.8), (2.2, -7.8)], 1.0),
        # Profesores -> 1ºA
        ("Sarah", [(-2.2, -21.6), (-1.3, -21.4), (-0.7, -19.0), (-0.4, -12.4), (-1.3, -11.4), (-2.2, -11.4)], 6.0),
        # Mates -> Biblioteca
        ("Chris2", [(0.0, -32.6), (0.2, -30.0), (-0.4, -22.0), (0.8, -16.0), (1.4, -14.0), (2.2, -14.0)], 11.0),
    ]
    # Suben desde la entrada hacia el fondo, vistos de espaldas (chico1 no tiene vídeo de espaldas).
    back = [(n, v) for v in range(4) for n in ("chica", "chico2", "chico3")]
    front_of_back = [spr(f"res://assets/sprites/walkers/{n}_{v}_down.png", f"w_{n}_{v}") for n, v in back]
    looks_up = [spr(f"res://assets/sprites/walkers/{n}_{v}_up.png", f"wu_{n}_{v}") for n, v in back]
    ups = [
        # Entrada -> 3ºA
        ("Kevin", [(0.8, 0.7), (0.9, -4.0), (0.9, -14.0), (0.7, -19.5), (1.4, -21.3), (2.2, -21.3)], 3.5),
        # Entrada -> Profesores
        ("Megan", [(-0.8, 0.7), (-0.9, -5.0), (-0.4, -12.4), (-0.7, -19.5), (-1.3, -21.6), (-2.2, -21.6)], 12.0),
    ]
    for nm, pts, delay in walks + ups:
        going_up = any(nm == u[0] for u in ups)
        textures = front_of_back if going_up else looks
        node(nm + "Route", "Walkers", "Node3D")
        for i, (x, z) in enumerate(pts):
            node(f"P{i}", f"Walkers/{nm}Route", "Marker3D", props={"transform": tf(x, 0, z)})
        props = {"transform": tf(pts[0][0], 0.8908, pts[0][1]), "pixel_size": 0.0068, "shaded": "true", "alpha_cut": 1,
                 "texture_filter": 2, "texture": textures[0], "hframes": 8, "script": script("SpriteWalker"),
                 "start_delay": delay, "looks_down": "Array[Texture2D]([" + ", ".join(textures) + "])", "visible": "false"}
        if going_up:
            props["looks_up"] = "Array[Texture2D]([" + ", ".join(looks_up) + "])"
        node(nm, "Walkers", "Sprite3D", props=props)
        # route se asigna con node_paths: se añade abajo en el post-proceso.

    # ----- Interactuables
    node("Inspectables", ".", "Node3D")
    inspect("Marcus", -1.35, -12.3, "school_hall_marcus", "Marcus", [
        "Marcus::Chsss. Espera. Estoy en el jefe final.", "Evan::¿En serio? ¿Antes del examen?",
        "Marcus::Hay prioridades, tío. El examen no tiene barra de vida.", "Evan::(Un móvil con la pantalla entera. Qué envidia.)",
        "Marcus::...Me han matado. Gracias, ¿eh?"],
        ["Marcus::Voy por el nivel 47. En mates sigo en el tutorial."], "Hablar")
    inspect("Lily", -1.3, -29.9, "school_hall_lily", "Lily", [
        "Lily::Estirar antes de un examen oxigena el cerebro. Lo he leído.", "Evan::¿Dónde?",
        "Lily::En un sitio muy serio. Un vídeo de quince segundos.",
        "Lily::Deberías probarlo. Tienes cara de no haber oxigenado nada en semanas."],
        ["Lily::Uno... dos... Si suspendo, por lo menos estaré flexible."], "Hablar")
    # Objetos
    inspect("Fountain", -1.5, -13.5, "school_fountain", "Evan", ["(La fuente. Tiene un chicle pegado en el grifo.)", "(Y otro en el botón. Y otro encima del otro. Es una obra de arte asquerosa.)", "(...Y encima hay un charquito. Genial.)"], ["(No. Ni loco.)"], None, "Shape_talk")
    inspect("LostFound", -1.5, -24.6, "school_lostfound", "Evan", ["(Objetos perdidos. «Para siempre», dice el cartel. Qué optimista.)", "(Un bolígrafo, un gorro rosa y... un calcetín tieso.)", "(...Me suena. Mejor no pensar en de quién era.)"], ["(El calcetín sigue mirándome.)"], None, "Shape_wide")
    inspect("WetFloor", 0.2, -4.6, "school_wetfloor", "Evan", ["(Cartel de «suelo mojado». El suelo está perfectamente seco.)", "(Creo que lo pusieron una vez y se olvidaron de que el suelo se seca.)"], ["(Lo he pisado a propósito. Seco. Qué decepción.)"], None, "Shape_talk")
    inspect("Trophy", 1.5, -3.0, "school_trophy", "Evan", ["(La vitrina de trofeos. Hay una copa de 1998, un trofeo de ajedrez de cartón...)", "(«Mejor asistencia: el conserje». Ni siquiera es una broma. Es un hecho.)"], None, None, "Shape_wide")
    inspect("PosterRun", 1.5, -5.4, "school_poster_run", "Evan", ["(«PROHIBIDO CORRER». Y debajo: «salvo exámenes».)", "(Alguien con sentido común escribió eso.)"], None, None, "Shape_talk")
    inspect("BoardA", -1.5, -8.8, "school_board_a", "Evan", ["(El tablón: «Vendo libro de mates (sin usar)». Qué mala señal.)", "(Otro: «Perdido: mi dignidad, 3ºA». Alguien la perdió. Qué misterio.)", "(Y «Delegado dimite otra vez». Seguimos.)"], None, None, "Shape_wide")
    inspect("BoardB", 1.5, -23.8, "school_board_b", "Evan", ["(Avisos: «Gato visto en el patio». «Clases particulares de siesta».)", "(Y «Taquilla 12 huele RARO». Todos sabemos qué taquilla es.)"], None, None, "Shape_wide")
    inspect("PosterPen", -1.5, -23.9, "school_poster_pen", "Evan", ["(Cartel de «SE BUSCA»: un bolígrafo azul. Recompensa: 2 € y gratitud eterna.)", "(Es el boli que me falta. Tiene que serlo. Siempre es el mío.)"], None, None, "Shape_talk")
    inspect("Clock", 1.5, -23.6, "school_clock", "Evan", ["(El reloj del pasillo marca las 8:15. Lleva marcando las 8:15 desde que entré en primero.)", "(Al menos acierta dos veces al día. Hoy no es una de ellas.)"], None, None, "Shape_talk")
    inspect("Extinguisher", 1.5, -18.9, "school_extinguisher", "Evan", ["(Un extintor. «En caso de examen: romper el cristal y huir», dicen que dicen.)", "(Alguien ha dibujado una flecha hacia la puerta de salida. Muy considerado.)"], None, None, "Shape_talk")
    inspect("LockersA", -1.5, -3.4, "school_lockers_a", "Evan", ["(Taquillas. Una tiene pegada una nota: «Quien se haya llevado mi bocadillo, lo sé».)", "(Nadie confiesa. Qué tensión para ser solo un bocadillo.)"], None, None, "Shape_wide")
    inspect("LockersB", -1.5, -15.6, "school_lockers_b", "Evan", ["(Una de las taquillas está entreabierta. Dentro hay... oscuridad.)", "(Prefiero no mirar. Hay taquillas que no quieren ser abiertas.)"], None, None, "Shape_wide")
    inspect("Door1A", -1.5, -11.4, "school_door_1a", "Evan", ["(1ºA. Oigo a un profesor decir: «¡Sacad un folio!» y a treinta personas suspirar a la vez.)"], ["(Mejor no entrar. Es la clase del suspiro.)"], None, "Shape_door")
    inspect("DoorStaff", -1.5, -21.6, "school_door_staff", "Evan", ["(Sala de profesores. «NO MOLESTAR. Hay café. Y rencor.»)", "(Se oye una cafetera y alguien susurrando «treinta y ocho exámenes... treinta y ocho exámenes...».)"], ["(Ni de coña.)"], None, "Shape_door")
    inspect("Door2B", 1.5, -7.8, "school_door_2b", "Evan", ["(2ºB. «Silencio: aquí se duerme». Se oye un ronquido colectivo.)"], ["(Le doy cinco minutos y se desmaya hasta el profe.)"], None, "Shape_door")
    inspect("DoorLibrary", 1.5, -14.0, "school_door_library", "Evan", ["(Biblioteca. «Prohibido respirar fuerte».)", "(Contengo la respiración por si acaso. ...Vale, ya no puedo.)"], None, None, "Shape_door")
    inspect("Door3A", 1.5, -21.3, "school_door_3a", "Evan", ["(3ºA. Se oye música de fondo... y un profe diciendo «¡apagad eso!». La música sigue.)"], None, None, "Shape_door")
    inspect("Windows", -1.5, -19.0, "school_window", "Evan", ["(Por la ventana se ve el patio y un árbol enorme. Amanece.)", "(Qué bonito sería estar fuera... durmiendo bajo ese árbol.)"], None, None, "Shape_wide")

    # Cámara: dentro de la sala de la escalera puede seguir al Player hacia la derecha.
    sub.append('[sub_resource type="BoxShape3D" id="Shape_alcovecam"]\nsize = Vector3(7.6, 3.0, 5.8)\n')
    node("AlcoveCamera", ".", "Area3D", props={"transform": tf(6.3, 1.5, -28.0), "script": script("CameraLimitZone"), "limit_x": "Vector2(0, 6.6)"})
    node("CollisionShape3D", "AlcoveCamera", "CollisionShape3D", props={"shape": 'SubResource("Shape_alcovecam")'})
    # ----- Puertas
    sub.append('[sub_resource type="BoxShape3D" id="Shape_stairs"]\nsize = Vector3(1.0, 2.4, 2.2)\n')
    node("StairBlocker", ".", "Area3D", props={"transform": tf(3.4, 1.2, -29.7), "script": script("StairBlocker"), "unlock_flag": q("math_exam_done"),
         "speaker_name": q("Daniel"), "push_back_x": 1.2,
         "lines": lines("¡Eh, eh, eh! ¿Adónde vas?", "Arriba están las clases de los mayores, Evan. No se sube.", "Primero el examen de mates. Luego ya veremos lo que se puede.", "Evan::...Tenía que intentarlo.", "Daniel::Anda, vamos. Que tu examen no se hace solo.")})
    node("CollisionShape3D", "StairBlocker", "CollisionShape3D", props={"shape": 'SubResource("Shape_stairs")'})
    # Coleccionable: el móvil roto de Evan, escondido en la taquilla del fondo (por su madre). No se ve: salta al examinarla.
    node("PhoneCollectible", ".", "Area3D", props={"transform": tf(-1.5, 0, -27.3), "script": script("PickupItem"),
         "item": ext("Resource", "res://assets/items/broken_phone.tres", "r_broken_phone"), "hidden_in_world": "true", "prompt_text": q("Examinar"),
         "pre_lines": lines("(Alguien ha pintado con rotulador: «Mr. Harris es un robot». Debajo: «Confirmado. Lo vi enchufarse».)", "(Esta es mi taquilla. Dentro, escondido al fondo...)")})
    node("CollisionShape3D", "PhoneCollectible", "CollisionShape3D", props={"shape": 'SubResource("Shape_wide")'})
    node("Doors", ".", "Node3D")
    node("ExitDoor", "Doors", "Area3D", props={"transform": tf(0, 0, 1.0), "script": script("SceneDoor"), "prompt_text": q("Salir a la calle"),
         "door_id": q("school_entrance"), "target_scene": q("res://scenes/levels/school_street.tscn"), "target_door_id": q("school_gate"),
         "spawn_point": 'NodePath("SpawnPoint")', "arrive_facing": '&"up"'}, extra=' node_paths=PackedStringArray("spawn_point")')
    node("CollisionShape3D", "Doors/ExitDoor", "CollisionShape3D", props={"transform": tf(0, 1, 0), "shape": 'SubResource("Shape_exit")'})
    node("SpawnPoint", "Doors/ExitDoor", "Marker3D", props={"transform": tf(0, 0, -1.6)})
    node("MathDoor", "Doors", "Area3D", props={"transform": tf(0, 0, ZN + 1.1), "script": script("SceneDoor"), "prompt_text": q("Llamar a la puerta"),
         "door_id": q("math_class"), "required_flag": q("math_class_open"), "locked_speaker": q("Evan"),
         "locked_lines": lines("(3ºB. Matemáticas. Ahí dentro hay un examen con mi nombre.)", "(...Todavía no. Respiro un poco más. Mucho más.)")})
    node("CollisionShape3D", "Doors/MathDoor", "CollisionShape3D", props={"transform": tf(0, 1, 0), "shape": 'SubResource("Shape_math")'})

    # ----- Jugador, Daniel y cámara
    node("Player", ".", inst=scene("res://scenes/characters/Player.tscn", "p_player"), props={"transform": tf(0, 0, -0.6)})
    node("Daniel", ".", inst=scene("res://scenes/characters/Daniel.tscn", "p_daniel"), props={"transform": tf(0.9, 0, -0.1)})
    node("DanielFollow", ".", "Node", props={"script": script("FollowerNPC"), "walker": 'NodePath("../Daniel")',
         "talk": 'NodePath("../Daniel/Talk")'}, extra=' node_paths=PackedStringArray("walker", "talk")')
    node("Camera3D", ".", "Camera3D", props={
        "transform": "Transform3D(1, 0, 0, 0, 0.932427, 0.361359, 0, -0.361359, 0.932427, 0, 2.9, 4.5)",
        "current": "true", "fov": 42.0, "script": script("Camera25D"), "target": 'NodePath("../Player")',
        "offset": "Vector3(0, 2.9, 4.9)", "look_at_on_ready": "false", "align_to_offset_on_ready": "true", "follow_speed": 3.5,
        "look_ahead": 0.25, "look_ahead_speed": 2.0, "dialogue_box": 'NodePath("../DialogueBox")', "dialogue_zoom": 0.8,
        "dialogue_focus_blend": 0.4, "dialogue_transition_speed": 2.5, "limit_x": "Vector2(0, 0)", "limit_z": "Vector2(-31.5, 0.4)"},
         extra=' node_paths=PackedStringArray("target", "dialogue_box")')
    node("DialogueBox", ".", inst=scene("res://scenes/ui/DialogueBox.tscn", "p_dlg"))
    node("PauseMenu", ".", inst=scene("res://scenes/ui/PauseMenu.tscn", "p_pause"))
    node("PixelArtRenderer", ".", "CanvasLayer", props={"layer": -1, "script": script("PixelArtRenderer"), "target_lines": 240,
         "color_levels": 18, "dither_strength": 0.5})


def finish(text):
    # Asigna las rutas de los caminantes y la ruta de nodos de Daniel.
    for nm in ["Brandon", "Sarah", "Chris2"]:
        text = text.replace(f'[node name="{nm}" type="Sprite3D" parent="Walkers"]',
                            f'[node name="{nm}" type="Sprite3D" parent="Walkers"]', 1)
    return text


def main():
    build()
    out = ["[gd_scene format=3]\n"]
    out += [v for v in res.values()]
    out.append("")
    out += sub
    txt = "\n".join(out) + "\n" + "\n".join(nodes)
    # route de cada caminante: se asigna como array de Marker3D (NodePath en tscn).
    for nm, count in [("Brandon", 6), ("Sarah", 6), ("Chris2", 6), ("Kevin", 6), ("Megan", 6)]:
        marker = f'route = [' + ", ".join(f'NodePath("../{nm}Route/P{i}")' for i in range(count)) + "]"
        key = f'[node name="{nm}" type="Sprite3D" parent="Walkers"]'
        txt = txt.replace(key, f'[node name="{nm}" type="Sprite3D" parent="Walkers" node_paths=PackedStringArray("route")]', 1)
        # insertar la propiedad route justo tras la cabecera
        i = txt.index(f'[node name="{nm}" type="Sprite3D" parent="Walkers" node_paths=PackedStringArray("route")]')
        j = txt.index("\n", i)
        txt = txt[:j + 1] + marker + "\n" + txt[j + 1:]
    open("scenes/levels/school.tscn", "w", encoding="utf8").write(txt)
    print("school.tscn:", len(txt.splitlines()), "líneas")


main()
