@tool
class_name SchoolProp3D
extends Node3D
## Mobiliario 3D del instituto generado por código (se regenera en editor y en juego, no se guarda).
## Origen = suelo, pegado a la pared; el objeto sale hacia +Z local (se orienta girando el nodo en Y).

enum Kind {
	LOCKERS, ## Fila de taquillas con relieve, rejillas, tiradores y alguna entreabierta.
	DOOR, ## Marco, jambas, panel en relieve, marco de cristal, picaporte y rodapié metálico.
	DOOR_BIG, ## Puerta doble del aula del fondo.
	FOUNTAIN, ## Fuente de agua de acero con pulsador y chicles.
	WINDOW, ## Marco, cruceta y alféizar.
	PLANTER, ## Jardinera de ladrillo con planta (asiento).
	MATS, ## Pila de colchonetas de gimnasio (asiento).
	TROPHY, ## Vitrina de trofeos: caja de madera con cornisa y zócalo; el frente es `front_texture`.
	EXTINGUISHER, ## Extintor con soporte y placa.
	STAIRS, ## Escalera pegada a la pared que sube hacia -X local; `count` peldaños, `opening` = (fondo, alzada).
}

@export var kind: Kind = Kind.LOCKERS:
	set(value):
		kind = value
		_rebuild_if_ready()
## Taquillas: cuántas, colores en bucle, índice entreabierta / con calcetín / con ojos.
@export var count: int = 6:
	set(value):
		count = maxi(value, 1)
		_rebuild_if_ready()
@export var colors: PackedColorArray = PackedColorArray([Color("3a79b8"), Color("c0504a"), Color("4a9a6a")]):
	set(value):
		colors = value
		_rebuild_if_ready()
## Taquillas: estilo de cada puerta (blue, red, green, yellow) en bucle; variantes de pegatinas y rayones al azar.
@export var styles: PackedStringArray = PackedStringArray(["blue", "red", "green"])
@export var open_index: int = -1
@export var sock_index: int = -1
@export var eyes: bool = false
@export var seed_value: int = 1
## Puertas / ventanas: color de la hoja y tamaño de la apertura.
@export var accent: Color = Color("5c9a7a"):
	set(value):
		accent = value
		_rebuild_if_ready()
@export var opening: Vector2 = Vector2(0.9, 2.0)
@export var center_y: float = 1.0
## Vitrina: arte del frente (tamaño en `opening`).
@export var front_texture: Texture2D
## Escalera: largo de cada peldaño en metros.
@export var stair_tread: float = 0.4
## Extintor: giro de la textura alrededor del cilindro (para que la etiqueta mire a +Z).
@export var tank_uv_offset: float = 0.0

const GENERATED_NAME: String = "_Generated"
const TEX: String = "res://assets/textures/school/"
const INK: Color = Color("1f2233")
const STYLE_COLORS: Dictionary = {
	"blue": Color("3a79b8"), "red": Color("c0504a"), "green": Color("4a9a6a"), "yellow": Color("d8a53a"),
}
const LOCKER_W: float = 0.36
const LOCKER_D: float = 0.42
const LOCKER_H: float = 1.95

var _mats: Dictionary = {}


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	_mats.clear()
	var root: Node3D = Node3D.new()
	root.name = GENERATED_NAME
	add_child(root)
	match kind:
		Kind.LOCKERS:
			_lockers(root)
		Kind.DOOR:
			_door(root)
		Kind.DOOR_BIG:
			_door_big(root)
		Kind.FOUNTAIN:
			_fountain(root)
		Kind.WINDOW:
			_window(root)
		Kind.PLANTER:
			_planter(root)
		Kind.MATS:
			_mats_pile(root)
		Kind.TROPHY:
			_trophy(root)
		Kind.EXTINGUISHER:
			_extinguisher(root)
		Kind.STAIRS:
			_stairs(root)


# ------------------------------------------------------------------ taquillas
func _lockers(root: Node3D) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var total: float = LOCKER_W * float(count)
	_solid(root, Vector3(total, LOCKER_H, LOCKER_D), Vector3(0.0, LOCKER_H * 0.5, LOCKER_D * 0.5))
	# Contorno de tinta (casco invertido): da el mismo aire de pixel art que los sprites.
	_outline_box(root, Vector3(total + 0.08, LOCKER_H + 0.1, LOCKER_D + 0.04), Vector3(0.0, LOCKER_H * 0.5 + 0.03, LOCKER_D * 0.5), 0.02)
	_box(root, Vector3(total + 0.03, 0.06, LOCKER_D + 0.04), Vector3(0.0, LOCKER_H + 0.03, LOCKER_D * 0.5 + 0.01), _flat(Color("2a303c")))
	_box(root, Vector3(total + 0.02, 0.12, LOCKER_D - 0.05), Vector3(0.0, 0.06, LOCKER_D * 0.5 - 0.02), _flat(Color("1d2128")))
	for i: int in count:
		var style: String = styles[i % styles.size()]
		var base: Color = STYLE_COLORS.get(style, Color("3a79b8"))
		var cx: float = (float(i) - float(count - 1) * 0.5) * LOCKER_W
		if i == open_index:
			_open_locker(root, cx, style, base, rng)
		else:
			_box(root, Vector3(LOCKER_W - 0.004, LOCKER_H - 0.12, LOCKER_D), Vector3(cx, 0.12 + (LOCKER_H - 0.12) * 0.5, LOCKER_D * 0.5), _flat(base.darkened(0.2)))
			_locker_door(root, Vector3(cx - LOCKER_W * 0.5 + 0.012, 0.0, LOCKER_D), 0.0, style, base, rng, i == sock_index)


func _locker_door(root: Node3D, hinge: Vector3, open_deg: float, style: String, base: Color, rng: RandomNumberGenerator, sock: bool) -> void:
	var pivot: Node3D = Node3D.new()
	pivot.position = hinge
	pivot.rotation.y = deg_to_rad(-open_deg)
	root.add_child(pivot)
	var w: float = LOCKER_W - 0.03
	var variant: int = 0 if sock else rng.randi() % 4
	_box(pivot, Vector3(w, 1.8, 0.022), Vector3(w * 0.5, 1.05, 0.011), _flat(base.darkened(0.3)))
	var mat: StandardMaterial3D = _pixel_mat(TEX + "locker_%s_%d.png" % [style, variant])
	_quad(pivot, Vector2(w, 1.8), Vector3(w * 0.5, 1.05, 0.0225), mat, 0.0)
	# Relieve real: tirador de acero y chapa de número.
	if sock:
		var cloth: StandardMaterial3D = _flat(Color("f2f0e6"))
		_box(pivot, Vector3(0.07, 0.24, 0.02), Vector3(w - 0.12, 0.56, 0.0), cloth)
		_box(pivot, Vector3(0.1, 0.07, 0.02), Vector3(w - 0.1, 0.43, 0.0), cloth)
		_outline_box(pivot, Vector3(0.1, 0.3, 0.024), Vector3(w - 0.11, 0.52, 0.0), 0.008)


func _open_locker(root: Node3D, cx: float, style: String, base: Color, rng: RandomNumberGenerator) -> void:
	var inner: StandardMaterial3D = _flat(Color("0f1118"))
	var side: StandardMaterial3D = _flat(base.darkened(0.45))
	var t: float = 0.02
	var h: float = LOCKER_H - 0.12
	var y0: float = 0.12 + h * 0.5
	_box(root, Vector3(LOCKER_W - 0.004, h, 0.02), Vector3(cx, y0, 0.01), inner)
	_box(root, Vector3(t, h, LOCKER_D), Vector3(cx - LOCKER_W * 0.5 + t * 0.5, y0, LOCKER_D * 0.5), side)
	_box(root, Vector3(t, h, LOCKER_D), Vector3(cx + LOCKER_W * 0.5 - t * 0.5, y0, LOCKER_D * 0.5), side)
	_box(root, Vector3(LOCKER_W, t, LOCKER_D), Vector3(cx, LOCKER_H - 0.01, LOCKER_D * 0.5), side)
	_box(root, Vector3(LOCKER_W, t, LOCKER_D), Vector3(cx, 0.13, LOCKER_D * 0.5), side)
	_box(root, Vector3(LOCKER_W - 0.04, 0.02, LOCKER_D - 0.1), Vector3(cx, 1.45, LOCKER_D * 0.5 - 0.03), _flat(Color("848d9b")))
	# Dentro: un abrigo colgado y... un par de ojos que brillan en la oscuridad.
	_box(root, Vector3(0.2, 0.55, 0.05), Vector3(cx - 0.02, 1.13, 0.16), _flat(Color("3a2a33")))
	_box(root, Vector3(0.18, 0.06, 0.045), Vector3(cx + 0.02, 0.34, 0.2), _flat(Color("d8a53a")))
	_box(root, Vector3(0.16, 0.05, 0.12), Vector3(cx - 0.02, 1.49, 0.25), _flat(Color("e8e2d0")))
	if eyes:
		var glow: StandardMaterial3D = _m(Color("fff6c8"), 0.0, 1.0, 2.0)
		for ex: float in [-0.055, 0.055]:
			_box(root, Vector3(0.04, 0.05, 0.01), Vector3(cx + ex, 0.82, 0.045), glow)
			_box(root, Vector3(0.016, 0.03, 0.012), Vector3(cx + ex, 0.82, 0.05), _flat(Color("0b0b10")))
	_locker_door(root, Vector3(cx - LOCKER_W * 0.5 + 0.012, 0.0, LOCKER_D), 68.0, style, base, rng, false)


# ------------------------------------------------------------------ puertas
func _door(root: Node3D) -> void:
	var w: float = opening.x
	var h: float = opening.y
	var frame: StandardMaterial3D = _m(accent.darkened(0.5), 0.15, 0.7)
	var frame_lite: StandardMaterial3D = _m(accent.darkened(0.32), 0.15, 0.6)
	var metal: StandardMaterial3D = _m(Color("c9d1dc"), 0.85, 0.3)
	var brass: StandardMaterial3D = _m(Color("e0c15a"), 0.8, 0.32)
	# Marco: jambas y dintel gruesos + moldura exterior.
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(0.07, h + 0.09, 0.1), Vector3(s * (w * 0.5 + 0.035), (h + 0.09) * 0.5, 0.05), frame)
		_box(root, Vector3(0.035, h + 0.14, 0.125), Vector3(s * (w * 0.5 + 0.088), (h + 0.14) * 0.5, 0.0625), frame_lite)
	_box(root, Vector3(w + 0.14, 0.09, 0.1), Vector3(0.0, h + 0.045, 0.05), frame)
	_box(root, Vector3(w + 0.22, 0.05, 0.125), Vector3(0.0, h + 0.115, 0.0625), frame_lite)
	_box(root, Vector3(w + 0.04, 0.025, 0.22), Vector3(0.0, 0.0125, 0.11), _m(Color("3a3f4a"), 0.6, 0.5))
	# Hoja: panel inferior en relieve y rodapié de acero.
	var lite: StandardMaterial3D = _m(accent.lightened(0.05), 0.2, 0.55)
	var mid: StandardMaterial3D = _m(accent, 0.2, 0.55)
	_box(root, Vector3(w - 0.24, 0.66, 0.02), Vector3(0.0, 0.62, 0.062), lite)
	_box(root, Vector3(w - 0.3, 0.6, 0.018), Vector3(0.0, 0.62, 0.068), mid)
	_box(root, Vector3(w - 0.1, 0.2, 0.014), Vector3(0.0, 0.14, 0.058), metal)
	for sx: float in [-1.0, 1.0]:
		_box(root, Vector3(0.012, 0.012, 0.004), Vector3(sx * (w * 0.5 - 0.08), 0.14, 0.066), _m(Color("5a6270"), 0.8, 0.4))
	# Marco del cristal (en el hueco de la textura).
	var gc: float = center_y + 0.4
	var gw: float = w * 0.55
	var gh: float = 0.6
	_glass_frame(root, gw, gh, gc, frame_lite)
	# Picaporte con roseta, bisagras y cierrapuertas.
	var hx: float = w * 0.5 - 0.1
	_cyl(root, 0.034, 0.016, Vector3(hx, 1.0, 0.062), metal, true)
	_box(root, Vector3(0.11, 0.022, 0.022), Vector3(hx - 0.045, 1.0, 0.085), brass)
	_cyl(root, 0.017, 0.03, Vector3(hx, 0.94, 0.066), brass, true)
	for hy: float in [0.3, 1.0, 1.7]:
		_cyl(root, 0.014, 0.1, Vector3(-w * 0.5 - 0.0, hy, 0.103), metal, false)
	_box(root, Vector3(0.24, 0.045, 0.035), Vector3(0.0, h - 0.04, 0.085), _m(Color("2a303c"), 0.5, 0.5))
	_box(root, Vector3(0.12, 0.012, 0.012), Vector3(w * 0.5 - 0.15, h - 0.075, 0.095), metal)


func _glass_frame(root: Node3D, gw: float, gh: float, gy: float, mat: StandardMaterial3D) -> void:
	var t: float = 0.04
	_box(root, Vector3(gw + t * 2.0, t, 0.045), Vector3(0.0, gy + gh * 0.5 + t * 0.5, 0.048), mat)
	_box(root, Vector3(gw + t * 2.0, t, 0.045), Vector3(0.0, gy - gh * 0.5 - t * 0.5, 0.048), mat)
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(t, gh, 0.045), Vector3(s * (gw * 0.5 + t * 0.5), gy, 0.048), mat)
	_box(root, Vector3(0.025, gh, 0.03), Vector3(0.0, gy, 0.045), mat)


func _door_big(root: Node3D) -> void:
	var w: float = opening.x
	var h: float = opening.y
	var frame: StandardMaterial3D = _m(accent.darkened(0.5), 0.15, 0.7)
	var frame_lite: StandardMaterial3D = _m(accent.darkened(0.3), 0.15, 0.6)
	var metal: StandardMaterial3D = _m(Color("c9d1dc"), 0.85, 0.3)
	var steel_dark: StandardMaterial3D = _m(Color("5a6270"), 0.8, 0.4)
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(0.12, h + 0.12, 0.13), Vector3(s * (w * 0.5 + 0.06), (h + 0.12) * 0.5, 0.065), frame)
		_box(root, Vector3(0.05, h + 0.2, 0.16), Vector3(s * (w * 0.5 + 0.145), (h + 0.2) * 0.5, 0.08), frame_lite)
	_box(root, Vector3(w + 0.24, 0.12, 0.13), Vector3(0.0, h + 0.06, 0.065), frame)
	_box(root, Vector3(w + 0.4, 0.07, 0.16), Vector3(0.0, h + 0.155, 0.08), frame_lite)
	_box(root, Vector3(w + 0.1, 0.03, 0.3), Vector3(0.0, 0.015, 0.15), _m(Color("3a3f4a"), 0.6, 0.5))
	# Montante central y paneles en relieve por hoja.
	_box(root, Vector3(0.06, h, 0.07), Vector3(0.0, h * 0.5, 0.045), frame_lite)
	var lite: StandardMaterial3D = _m(accent.lightened(0.05), 0.2, 0.5)
	var mid: StandardMaterial3D = _m(accent, 0.2, 0.5)
	for s: float in [-1.0, 1.0]:
		var lx: float = s * w * 0.25
		_box(root, Vector3(w * 0.5 - 0.3, 0.8, 0.024), Vector3(lx, 0.62, 0.062), lite)
		_box(root, Vector3(w * 0.5 - 0.38, 0.72, 0.02), Vector3(lx, 0.62, 0.07), mid)
		_box(root, Vector3(w * 0.5 - 0.1, 0.26, 0.016), Vector3(lx, 0.16, 0.058), metal)
		_glass_frame(root, w * 0.5 - 0.4, 0.72, 1.55, frame_lite)
		# Barra antipánico y placa.
		_box(root, Vector3(0.12, 0.28, 0.02), Vector3(s * 0.2, 1.0, 0.066), steel_dark)
		_cyl(root, 0.02, 0.42, Vector3(s * 0.25, 1.02, 0.095), metal, false, true)
	for hy: float in [0.35, 1.2, 2.0]:
		for s: float in [-1.0, 1.0]:
			_cyl(root, 0.018, 0.12, Vector3(s * (w * 0.5 + 0.0), hy, 0.14), metal, false)
	_box(root, Vector3(0.5, 0.07, 0.06), Vector3(0.0, h - 0.05, 0.11), _m(Color("2a303c"), 0.5, 0.5))


# ------------------------------------------------------------------ ventana
func _window(root: Node3D) -> void:
	var w: float = opening.x
	var h: float = opening.y
	var white: StandardMaterial3D = _m(Color("e8e2d0"), 0.0, 0.55)
	var shade: StandardMaterial3D = _m(Color("cfc8b0"), 0.0, 0.6)
	var t: float = 0.07
	_box(root, Vector3(w + t * 2.0, t, 0.12), Vector3(0.0, center_y + h * 0.5 + t * 0.5, 0.06), white)
	_box(root, Vector3(w + t * 2.0, t, 0.12), Vector3(0.0, center_y - h * 0.5 - t * 0.5, 0.06), white)
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(t, h, 0.12), Vector3(s * (w * 0.5 + t * 0.5), center_y, 0.06), white)
	_box(root, Vector3(0.06, h, 0.07), Vector3(0.0, center_y, 0.04), shade)
	_box(root, Vector3(w, 0.06, 0.07), Vector3(0.0, center_y, 0.04), shade)
	# Alféizar saliente, con su sombra bajo él.
	_box(root, Vector3(w + 0.3, 0.05, 0.26), Vector3(0.0, center_y - h * 0.5 - t - 0.025, 0.13), white)
	_box(root, Vector3(w + 0.22, 0.03, 0.22), Vector3(0.0, center_y - h * 0.5 - t - 0.065, 0.11), shade)
	# Tirador y cierre.
	_box(root, Vector3(0.05, 0.04, 0.05), Vector3(0.0, center_y - 0.03, 0.1), _m(Color("b8bec8"), 0.8, 0.35))


# ------------------------------------------------------------------ fuente de agua
func _fountain(root: Node3D) -> void:
	var steel: StandardMaterial3D = _flat(Color("aeb8c6"))
	var steel_dark: StandardMaterial3D = _flat(Color("7d8794"))
	# Azulejos de la pared (arte pixel) y moldura de acero.
	_box(root, Vector3(0.9, 1.0, 0.02), Vector3(0.0, 1.3, 0.01), _flat(Color("3f9a94")))
	_quad(root, Vector2(0.9, 1.0), Vector3(0.0, 1.3, 0.0215), _pixel_mat(TEX + "fountain_tiles.png"), 0.0)
	_box(root, Vector3(0.96, 0.05, 0.05), Vector3(0.0, 1.825, 0.03), steel_dark)
	# Armario de acero con su frente pixelado y cubeta superior con su vista cenital.
	_solid(root, Vector3(0.6, 1.0, 0.5), Vector3(0.0, 0.5, 0.25))
	_outline_box(root, Vector3(0.6, 0.94, 0.46), Vector3(0.0, 0.47, 0.23), 0.02)
	_box(root, Vector3(0.5, 0.74, 0.3), Vector3(0.0, 0.37, 0.15), steel)
	_quad(root, Vector2(0.5, 0.7375), Vector3(0.0, 0.37, 0.3015), _pixel_mat(TEX + "fountain_front.png"), 0.0)
	_box(root, Vector3(0.58, 0.09, 0.46), Vector3(0.0, 0.79, 0.23), steel)
	_quad(root, Vector2(0.58, 0.46), Vector3(0.0, 0.8365, 0.23), _pixel_mat(TEX + "fountain_top.png"), -90.0)
	# Grifo y chicles pegados.
	_cyl(root, 0.022, 0.18, Vector3(0.0, 0.94, 0.07), steel, false)
	_cyl(root, 0.022, 0.12, Vector3(0.0, 1.03, 0.12), steel, true)
	_cyl(root, 0.026, 0.02, Vector3(0.0, 1.03, 0.19), steel_dark, true)
	var gum: StandardMaterial3D = _flat(Color("ff8fb8"))
	_sphere(root, 0.02, Vector3(0.0, 0.985, 0.2), gum)


# ------------------------------------------------------------------ asientos con gracia
func _planter(root: Node3D) -> void:
	var brick: StandardMaterial3D = _m(Color("a4553a"), 0.0, 0.85)
	var mortar: StandardMaterial3D = _m(Color("c9b79a"), 0.0, 0.9)
	var cap: StandardMaterial3D = _m(Color("b9b2a2"), 0.0, 0.75)
	_solid(root, Vector3(1.5, 0.45, 0.5), Vector3(0.0, 0.225, 0.25))
	_box(root, Vector3(1.46, 0.4, 0.46), Vector3(0.0, 0.2, 0.25), mortar)
	for r: int in 5:
		var off: float = 0.0 if r % 2 == 0 else 0.1
		for k: int in 7:
			var bx: float = -0.68 + off + float(k) * 0.2
			if bx > 0.7:
				continue
			_box(root, Vector3(0.19, 0.072, 0.012), Vector3(bx, 0.045 + float(r) * 0.08, 0.485), brick)
	_box(root, Vector3(1.58, 0.05, 0.58), Vector3(0.0, 0.425, 0.25), cap)
	# Tierra, hojas y flores.
	_box(root, Vector3(1.3, 0.04, 0.34), Vector3(0.0, 0.46, 0.2), _m(Color("3a2a22"), 0.0, 1.0))
	var leaf: StandardMaterial3D = _m(Color("3f8a4a"), 0.0, 0.7)
	var leaf2: StandardMaterial3D = _m(Color("57a85a"), 0.0, 0.7)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for k: int in 12:
		var px: float = rng.randf_range(-0.6, 0.6)
		var ph: float = rng.randf_range(0.2, 0.5)
		_box(root, Vector3(0.025, ph, 0.025), Vector3(px, 0.46 + ph * 0.5, rng.randf_range(0.12, 0.28)), leaf)
		_sphere(root, rng.randf_range(0.07, 0.12), Vector3(px, 0.48 + ph, rng.randf_range(0.12, 0.28)), leaf if k % 2 == 0 else leaf2)
	for k: int in 4:
		_sphere(root, 0.03, Vector3(rng.randf_range(-0.55, 0.55), 0.78, rng.randf_range(0.14, 0.26)), _m([Color("ffd84d"), Color("ff7ab0"), Color("ffffff"), Color("ff8a4a")][k], 0.0, 0.6))


func _mats_pile(root: Node3D) -> void:
	var cols: Array[Color] = [Color("2f6fd0"), Color("c0504a"), Color("2f6fd0")]
	_solid(root, Vector3(1.3, 0.45, 0.6), Vector3(0.0, 0.225, 0.3))
	var y: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for k: int in 3:
		var c: Color = cols[k]
		var dx: float = rng.randf_range(-0.04, 0.04)
		_box(root, Vector3(1.25, 0.12, 0.58), Vector3(dx, y + 0.07, 0.3), _m(c.darkened(0.2), 0.0, 0.6))
		_box(root, Vector3(1.23, 0.025, 0.56), Vector3(dx, y + 0.1, 0.3), _m(c, 0.0, 0.5))
		_box(root, Vector3(1.26, 0.06, 0.59), Vector3(dx, y + 0.045, 0.3), _m(c.darkened(0.45), 0.0, 0.7))
		y += 0.14
	_box(root, Vector3(1.0, 0.004, 0.01), Vector3(0.0, 0.2, 0.595), _m(Color("f4efe0"), 0.0, 0.8))
	# Cartel «PROPERTY OF P.E.» y asa de la colchoneta.
	_box(root, Vector3(0.22, 0.1, 0.01), Vector3(-0.3, 0.2, 0.604), _m(Color("f4efe0"), 0.0, 0.8))
	_box(root, Vector3(0.18, 0.03, 0.012), Vector3(0.3, 0.38, 0.612), _m(Color("2a303c"), 0.0, 0.8))


# ------------------------------------------------------------------ vitrina y extintor
func _trophy(root: Node3D) -> void:
	var w: float = opening.x
	var h: float = opening.y
	var wood: StandardMaterial3D = _m(Color("5c3a22"), 0.0, 0.6)
	var wood_lite: StandardMaterial3D = _m(Color("7a4e2c"), 0.0, 0.5)
	_solid(root, Vector3(w, h, 0.42), Vector3(0.0, h * 0.5, 0.21))
	_box(root, Vector3(w - 0.04, h - 0.1, 0.38), Vector3(0.0, h * 0.5, 0.19), wood)
	_box(root, Vector3(w + 0.05, 0.05, 0.44), Vector3(0.0, h + 0.005, 0.21), wood_lite)
	_box(root, Vector3(w + 0.1, 0.025, 0.47), Vector3(0.0, h + 0.04, 0.22), wood)
	_box(root, Vector3(w + 0.04, 0.12, 0.4), Vector3(0.0, 0.06, 0.2), wood_lite)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = front_texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.roughness = 0.6
	mat.emission_enabled = true # Luz interior de la vitrina.
	mat.emission = Color.WHITE
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = front_texture
	mat.emission_energy_multiplier = 0.35
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(w, h)
	quad.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = quad
	mi.position = Vector3(0.0, h * 0.5, 0.384)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _extinguisher(root: Node3D) -> void:
	var dark: StandardMaterial3D = _flat(Color("23262e"))
	var steel: StandardMaterial3D = _flat(Color("c9d1dc"))
	# Placa de pared pixelada y soportes.
	_box(root, Vector3(0.36, 0.78, 0.02), Vector3(0.0, 1.12, 0.01), _flat(Color("f4efe0")))
	_quad(root, Vector2(0.36, 0.775), Vector3(0.0, 1.12, 0.0215), _pixel_mat(TEX + "ext_plate.png"), 0.0)
	for sy: float in [0.94, 1.22]:
		_box(root, Vector3(0.2, 0.035, 0.06), Vector3(0.0, sy, 0.05), dark)
	# Cilindro con su textura, contorno, cúpula inferior, cuello y cabezal.
	var tank: StandardMaterial3D = _pixel_mat(TEX + "ext_tank.png")
	tank.uv1_offset = Vector3(tank_uv_offset, 0.0, 0.0)
	_cyl(root, 0.08, 0.46, Vector3(0.0, 1.08, 0.12), tank, false)
	_cyl(root, 0.094, 0.48, Vector3(0.0, 1.08, 0.12), _ink_hull(), false)
	_sphere(root, 0.08, Vector3(0.0, 0.85, 0.12), _flat(Color("a82823")))
	_cyl(root, 0.036, 0.07, Vector3(0.0, 1.345, 0.12), steel, false)
	_box(root, Vector3(0.1, 0.05, 0.07), Vector3(0.0, 1.4, 0.12), dark)
	_box(root, Vector3(0.15, 0.016, 0.03), Vector3(0.0, 1.44, 0.12), dark)


# ------------------------------------------------------------------ escalera
## Escalera de perfil: sube hacia +X con la pared de fondo en Z=0 y el costado visible hacia +Z (cámara).
func _stairs(root: Node3D) -> void:
	var tread: float = stair_tread
	var depth: float = opening.x
	var rise: float = opening.y
	var length: float = tread * float(count)
	var top: float = rise * float(count)
	var landing: float = 1.1
	var ang: float = atan2(rise, tread)
	var wood: StandardMaterial3D = _flat(Color("7a4e2c"))
	var wood_dark: StandardMaterial3D = _flat(Color("4e301b"))
	var wood_lite: StandardMaterial3D = _flat(Color("a8733f"))
	var base_mat: StandardMaterial3D = _flat(Color("3a8782"))
	var tread_mat: StandardMaterial3D = _pixel_mat(TEX + "stair_tread.png")
	var riser_mat: StandardMaterial3D = _pixel_mat(TEX + "stair_riser.png")
	var side_src: StandardMaterial3D = _pixel_mat(TEX + "stair_side.png")
	# Masa maciza con contorno (colisión de toda la escalera + descansillo).
	var total: float = length + landing
	_solid(root, Vector3(total, top, depth), Vector3(total * 0.5, top * 0.5, depth * 0.5))
	for i: int in count:
		var h: float = rise * float(i + 1)
		var cx: float = tread * (float(i) + 0.5)
		_box(root, Vector3(tread, h, depth), Vector3(cx, h * 0.5, depth * 0.5), base_mat)
		var top_q: MeshInstance3D = _quad_mi(root, Vector2(depth, tread), Vector3(cx, h + 0.002, depth * 0.5), tread_mat)
		top_q.basis = Basis(Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0))
		var riser_q: MeshInstance3D = _quad_mi(root, Vector2(depth, rise), Vector3(cx - tread * 0.5 - 0.002, h - rise * 0.5, depth * 0.5), riser_mat)
		riser_q.rotation.y = -PI * 0.5
		# Costado visible: azulejo, una columna por escalón.
		var side_mat: StandardMaterial3D = (side_src.duplicate() as StandardMaterial3D)
		side_mat.uv1_scale = Vector3(1.0, h / rise, 1.0)
		_quad_mi(root, Vector2(tread, h), Vector3(cx, h * 0.5, depth + 0.002), side_mat)
		# Marca de desgaste: borde oscuro bajo la nariz del escalón.
		_box(root, Vector3(tread, 0.025, 0.02), Vector3(cx, h - 0.0125, depth + 0.004), wood_dark)
	# Descansillo del piso de arriba.
	_box(root, Vector3(landing, top, depth), Vector3(length + landing * 0.5, top * 0.5, depth * 0.5), base_mat)
	_box(root, Vector3(landing, 0.03, depth), Vector3(length + landing * 0.5, top + 0.015, depth * 0.5), _flat(Color("8e98a6")))
	_box(root, Vector3(landing, 0.12, 0.04), Vector3(length + landing * 0.5, top - 0.06, depth + 0.01), wood_dark)
	# Larguero de madera siguiendo la pendiente (cierra el costado).
	var str_len: float = (length - tread) / cos(ang) + 0.3
	var str_mid: Vector3 = Vector3((length - tread) * 0.5, (top + rise) * 0.5 - 0.02, depth + 0.02)
	var stringer: MeshInstance3D = _box(root, Vector3(str_len, 0.13, 0.05), str_mid, wood)
	stringer.rotation.z = ang
	var stringer_hi: MeshInstance3D = _box(root, Vector3(str_len, 0.03, 0.055), str_mid + Vector3(0.0, 0.07, 0.0), wood_lite)
	stringer_hi.rotation.z = ang
	# Barandilla: postes cada 4 escalones, balaustres y pasamanos inclinado.
	var rz: float = depth - 0.06
	var last: int = count - 1
	for i: int in count:
		var px: float = tread * (float(i) + 0.25)
		var hh: float = rise * float(i + 1)
		if i % 4 == 0 or i == last:
			_box(root, Vector3(0.08, 1.0, 0.08), Vector3(px, hh + 0.5, rz), wood)
			_box(root, Vector3(0.11, 0.05, 0.11), Vector3(px, hh + 1.02, rz), wood_lite)
		else:
			_box(root, Vector3(0.028, 0.86, 0.028), Vector3(px, hh + 0.43, rz), wood)
	var rail_dx: float = tread * float(last)
	var rail_dy: float = rise * float(last)
	var rail_len: float = sqrt(rail_dx * rail_dx + rail_dy * rail_dy)
	var rail_mid: Vector3 = Vector3(tread * 0.25 + rail_dx * 0.5, rise + rail_dy * 0.5 + 0.97, rz)
	var rail: MeshInstance3D = _box(root, Vector3(rail_len, 0.05, 0.07), rail_mid, wood_lite)
	rail.rotation.z = ang
	# Barandilla horizontal del descansillo.
	_box(root, Vector3(landing, 0.05, 0.07), Vector3(length + landing * 0.5 + tread * 0.25, top + 0.97, rz), wood_lite)
	_box(root, Vector3(0.08, 1.0, 0.08), Vector3(length + landing - 0.05, top + 0.5, rz), wood)
	# Puerta oscura del piso de arriba, en la pared de fondo sobre el descansillo.
	var dark: StandardMaterial3D = _flat(Color("07080c"))
	_box(root, Vector3(1.0, 1.6, 0.04), Vector3(length + landing * 0.5, top + 0.8, 0.02), dark)
	_box(root, Vector3(1.14, 0.08, 0.06), Vector3(length + landing * 0.5, top + 1.64, 0.03), wood_lite)
	for sx: float in [-0.54, 0.54]:
		_box(root, Vector3(0.08, 1.64, 0.06), Vector3(length + landing * 0.5 + sx, top + 0.82, 0.03), wood_lite)


# ------------------------------------------------------------------ utilidades
func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, radius: float, length: float, pos: Vector3, mat: Material, along_z: bool, along_x: bool = false) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	if along_z:
		mi.rotation.x = PI * 0.5
	if along_x:
		mi.rotation.z = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	mesh.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	var cs: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


## Material plano sin brillo: se ilumina como los sprites (pixel art, sin reflejos).
func _flat(color: Color) -> StandardMaterial3D:
	return _m(color, 0.0, 1.0)


func _pixel_mat(path: String) -> StandardMaterial3D:
	var key: String = "tex|" + path
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = load(path) as Texture2D
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 1.0
	m.metallic_specular = 0.2
	_mats[key] = m
	return m


func _ink_hull() -> StandardMaterial3D:
	if _mats.has("ink_hull"):
		return _mats["ink_hull"] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = INK
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	_mats["ink_hull"] = m
	return m


func _outline_box(parent: Node3D, size: Vector3, pos: Vector3, grow: float) -> void:
	var mi: MeshInstance3D = _box(parent, size + Vector3.ONE * grow * 2.0, pos, _ink_hull())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _quad_mi(parent: Node3D, size: Vector2, pos: Vector3, mat: Material) -> MeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = quad
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _quad(parent: Node3D, size: Vector2, pos: Vector3, mat: Material, rot_x_deg: float) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = quad
	mi.position = pos
	mi.rotation.x = deg_to_rad(rot_x_deg)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _m(color: Color, metallic: float = 0.0, rough: float = 0.7, emit: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s|%.2f|%.2f|%.2f" % [color.to_html(), metallic, rough, emit]
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.0 # Todo mate: pixel art coherente con los sprites (el brillo va en las texturas).
	m.metallic_specular = 0.2
	m.roughness = 1.0
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m


func _rebuild_if_ready() -> void:
	if is_node_ready():
		rebuild()
