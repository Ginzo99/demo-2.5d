@tool
class_name BakeryBuilder
extends Node3D
## Panadería del barrio generada por código, en pastel: suelo ajedrezado, friso rosa, paredes menta,
## escaparate a la calle por el que entra el sol de la tarde (haces y polvo), mostrador con vitrina de
## bollería, estanterías de pan, pizarra de precios, guirnalda, lámparas colgantes, puerta del obrador,
## mesita junto al escaparate y el cesto de barras para servirse. La cámara mira hacia el fondo (-Z).
## Lo generado no se guarda en la escena.

const GENERATED_NAME: String = "_Generated"
const TEX: String = "res://assets/textures/bakery/"
const SPR: String = "res://assets/sprites/bakery/"
const DECOR: String = "res://assets/sprites/decor/"
const CLASS_TEX: String = "res://assets/textures/classroom/"
const SCHOOL_TEX: String = "res://assets/textures/school/"
## Densidad de los sprites de comida: la misma que la de los personajes (m por píxel).
const FOOD_PIXEL: float = 0.0068
const WINDOW_BOTTOM: float = 0.75
const WINDOW_TOP: float = 2.55

@export var half_width: float = 4.0
@export var z_front: float = -3.4
## Los muros laterales siguen hasta aquí (detrás de la cámara no se ve el borde).
@export var z_back: float = 6.5
## Límite caminable por delante (hacia la cámara).
@export var walk_back: float = 2.35
@export var height: float = 3.3
@export_group("Escaparate (pared izquierda)")
@export var window_z_from: float = -2.25
@export var window_z_to: float = 0.85
@export_group("Puerta de la calle (pared derecha)")
@export var door_z: float = 0.95
@export var door_width: float = 1.1
@export_group("Mostrador")
@export var counter_z: float = -1.55
@export var counter_depth: float = 0.72
@export var counter_x_from: float = -2.75
## Fin de la vitrina; desde aquí hasta `counter_x_to` es mostrador de madera con la caja.
@export var case_x_to: float = 0.4
@export var counter_x_to: float = 3.25
@export_group("Luz")
## Dirección del sol (para los haces; debe coincidir con la luz direccional).
@export var sun_direction: Vector3 = Vector3(0.8, -0.55, 0.12)

var _mats: Dictionary[String, StandardMaterial3D] = {}
var _root: Node3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	_mats.clear()
	_rng.seed = 31
	_root = Node3D.new()
	_root.name = GENERATED_NAME
	add_child(_root)
	_shell()
	_shop_window()
	_street_door()
	_back_wall()
	_counter()
	_customer_area()
	_ceiling()
	_light_shafts()
	_dust()


# ------------------------------------------------------------- Estructura

func _shell() -> void:
	var length: float = z_back - z_front
	var zc: float = (z_back + z_front) * 0.5
	var width: float = half_width * 2.0
	_box(Vector3(width, 0.2, length), Vector3(0.0, -0.1, zc), _tex(TEX + "floor", 1.0, 0.35), true)
	_box(Vector3(width + 0.6, 0.2, length), Vector3(0.0, height + 0.1, zc), _tex(SCHOOL_TEX + "ceiling", 0.8, 0.95, Color("fff4ea")), false)
	_box(Vector3(width + 0.6, height, 0.3), Vector3(0.0, height * 0.5, z_front - 0.15), _plaster(), true)
	# Pared derecha con el hueco de la puerta.
	var x: float = half_width + 0.15
	var d0: float = door_z - door_width * 0.5
	var d1: float = door_z + door_width * 0.5
	_box(Vector3(0.3, height, d0 - z_front), Vector3(x, height * 0.5, (z_front + d0) * 0.5), _plaster(), true)
	_box(Vector3(0.3, height, z_back - d1), Vector3(x, height * 0.5, (d1 + z_back) * 0.5), _plaster(), true)
	_box(Vector3(0.3, height - 2.3, door_width), Vector3(x, (height + 2.3) * 0.5, door_z), _plaster(), false)
	# Pared izquierda: antepecho, dintel y machones a los lados del escaparate.
	x = -half_width - 0.15
	_box(Vector3(0.3, WINDOW_BOTTOM, length), Vector3(x, WINDOW_BOTTOM * 0.5, zc), _plaster(), true)
	_box(Vector3(0.3, height - WINDOW_TOP, length), Vector3(x, (height + WINDOW_TOP) * 0.5, zc), _plaster(), false)
	var mid: float = (WINDOW_TOP + WINDOW_BOTTOM) * 0.5
	var band: float = WINDOW_TOP - WINDOW_BOTTOM
	_box(Vector3(0.3, band, window_z_from - z_front), Vector3(x, mid, (z_front + window_z_from) * 0.5), _plaster(), true)
	_box(Vector3(0.3, band, z_back - window_z_to), Vector3(x, mid, (window_z_to + z_back) * 0.5), _plaster(), true)
	# Friso rosa con moldura blanca y rodapié, en las tres paredes.
	var dado: float = 1.0
	var wains: StandardMaterial3D = _tex(TEX + "wainscot", 1.0, 0.7)
	var rail: StandardMaterial3D = _color(Color("fbf6ee"), 0.5)
	var skirting: StandardMaterial3D = _color(Color("d98ea0"), 0.6)
	_box(Vector3(width, dado, 0.04), Vector3(0.0, dado * 0.5, z_front + 0.02), wains, false)
	_box(Vector3(width, 0.07, 0.08), Vector3(0.0, dado + 0.03, z_front + 0.04), rail, false)
	_box(Vector3(width, 0.12, 0.06), Vector3(0.0, 0.06, z_front + 0.03), skirting, false)
	for side: float in [-1.0, 1.0]:
		var sx: float = side * (half_width - 0.02)
		_box(Vector3(0.04, dado, length), Vector3(sx, dado * 0.5, zc), wains, false)
		_box(Vector3(0.08, 0.07, length), Vector3(side * (half_width - 0.04), dado + 0.03, zc), rail, false)
		_box(Vector3(0.06, 0.12, length), Vector3(side * (half_width - 0.03), 0.06, zc), skirting, false)
		# Cornisa crema bajo el techo.
		_box(Vector3(0.12, 0.14, length), Vector3(side * (half_width - 0.06), height - 0.07, zc), _color(Color("fbf1e4")), false)
	_box(Vector3(width, 0.14, 0.12), Vector3(0.0, height - 0.07, z_front + 0.06), _color(Color("fbf1e4")), false)
	# Muro invisible delantero.
	_collider(Vector3(width, 3.0, 0.2), Vector3(0.0, 1.5, walk_back + 0.1))


## Escaparate: marco blanco con parteluces, la calle detrás, repisa con plantas y un toldo visto por dentro.
func _shop_window() -> void:
	var x: float = -half_width
	var turn: float = PI * 0.5
	var length: float = window_z_to - window_z_from
	var zc: float = (window_z_from + window_z_to) * 0.5
	var frame: StandardMaterial3D = _color(Color("fbf6ee"), 0.45)
	for z: float in [window_z_from, zc - length / 6.0, zc + length / 6.0, window_z_to]:
		_box(Vector3(0.14, WINDOW_TOP - WINDOW_BOTTOM, 0.08), Vector3(x - 0.02, (WINDOW_TOP + WINDOW_BOTTOM) * 0.5, z), frame, false)
	for y: float in [WINDOW_BOTTOM + 0.02, WINDOW_TOP - 0.02, 2.05]:
		_box(Vector3(0.14, 0.07, length + 0.08), Vector3(x - 0.02, y, zc), frame, false)
	# Repisa del escaparate con plantas pequeñas y un tarro de galletas.
	_box(Vector3(0.36, 0.05, length + 0.2), Vector3(x + 0.12, WINDOW_BOTTOM + 0.02, zc), _color(Color("fbf6ee"), 0.5), false)
	_plant("plant_c", Vector3(x + 0.14, WINDOW_BOTTOM + 0.045, window_z_from + 0.35), 0.0042)
	_plant("plant_c", Vector3(x + 0.14, WINDOW_BOTTOM + 0.045, window_z_to - 0.4), 0.0042)
	_food("cake", Vector3(x + 0.16, WINDOW_BOTTOM + 0.045, zc - 0.25), turn, 1.0)
	_food("macarons", Vector3(x + 0.16, WINDOW_BOTTOM + 0.045, zc + 0.45), turn, 1.0)
	# La calle de enfrente (no proyecta sombra: el sol la atraviesa).
	var outside: StandardMaterial3D = StandardMaterial3D.new()
	outside.albedo_texture = load(TEX + "outside.png")
	outside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outside.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	outside.disable_fog = true
	outside.albedo_color = Color(1.0, 0.86, 0.72) # Luz de tarde.
	outside.cull_mode = BaseMaterial3D.CULL_DISABLED
	# La cámara mira el escaparate muy de lado: el plano es ancho para cubrir todo lo que se ve por él.
	_quad(Vector2(14.0, 7.5), Transform3D(Basis(Vector3.UP, turn), Vector3(x - 1.2, 1.75, zc - 1.5)), outside, false)
	# Faldón del toldo, por fuera, asomando por arriba.
	_strip(TEX + "valance.png", Vector3(x - 0.35, WINDOW_TOP - 0.08, zc), turn, length + 0.6, 0.28)


func _street_door() -> void:
	var x: float = half_width
	var frame: StandardMaterial3D = _color(Color("8fc7b3"), 0.5)
	var turn: float = -PI * 0.5
	for dz: float in [-door_width * 0.5, door_width * 0.5]:
		_box(Vector3(0.18, 2.3, 0.1), Vector3(x, 1.15, door_z + dz), frame, false)
	_box(Vector3(0.18, 0.1, door_width + 0.1), Vector3(x, 2.3, door_z), frame, false)
	# Hoja: zócalo de madera menta y cristal con la calle detrás.
	_box(Vector3(0.06, 0.8, door_width - 0.1), Vector3(x + 0.05, 0.4, door_z), _color(Color("9ed2bf"), 0.5), false)
	_box(Vector3(0.06, 0.08, door_width - 0.1), Vector3(x + 0.04, 0.84, door_z), frame, false)
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = load(TEX + "door_glass.png")
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_quad(Vector2(door_width - 0.12, 1.32), Transform3D(Basis(Vector3.UP, turn), Vector3(x + 0.04, 1.54, door_z)), glass, false)
	# Campanilla dorada sobre la puerta.
	_box(Vector3(0.03, 0.14, 0.03), Vector3(x - 0.1, 2.25, door_z - door_width * 0.5 + 0.12), _color(Color("b08a3a"), 0.3), false)
	_box(Vector3(0.1, 0.09, 0.1), Vector3(x - 0.1, 2.13, door_z - door_width * 0.5 + 0.12), _color(Color("e8c25a"), 0.25), false)
	# Felpudo.
	_box(Vector3(0.9, 0.02, 1.1), Vector3(x - 0.6, 0.01, door_z), _color(Color("b3866a"), 0.95), false)
	_box(Vector3(0.7, 0.022, 0.9), Vector3(x - 0.6, 0.012, door_z), _color(Color("c99a7c"), 0.95), false)
	_plant("plant_b", Vector3(x - 0.35, 0.0, door_z + door_width * 0.5 + 0.45), 0.0105)
	_collider(Vector3(0.6, 1.4, 0.5), Vector3(x - 0.35, 0.7, door_z + door_width * 0.5 + 0.45))


# ------------------------------------------------------------- Fondo

func _back_wall() -> void:
	var z: float = z_front + 0.02
	# Estantería de pan (madera clara) con faldón de toldo arriba.
	var x0: float = -3.55
	var x1: float = 0.85
	var wood: StandardMaterial3D = _wood()
	var shelf_d: float = 0.42
	var sz: float = z + shelf_d * 0.5
	_box(Vector3(x1 - x0, 2.2, 0.04), Vector3((x0 + x1) * 0.5, 1.1, z + 0.02), _color(Color("f7ead8"), 0.7), false)
	for x: float in [x0, (x0 + x1) * 0.5, x1]:
		_box(Vector3(0.07, 2.25, shelf_d), Vector3(x, 1.125, sz), wood, false)
	for y: float in [0.55, 1.05, 1.5, 1.95]:
		_box(Vector3(x1 - x0 + 0.06, 0.05, shelf_d), Vector3((x0 + x1) * 0.5, y, sz), wood, false)
		if y < 0.6:
			continue
		# Cestas de mimbre con pan en cada balda.
		var count: int = 7
		for i: int in count:
			var bx: float = lerpf(x0 + 0.32, x1 - 0.32, float(i) / float(count - 1))
			var loaf: String = "bread_%d" % _rng.randi_range(0, 6)
			_sprite(DECOR + loaf + ".png", Vector3(bx + _rng.randf_range(-0.05, 0.05), y + 0.025, sz + 0.02), 0.0, FOOD_PIXEL, _rng.randf_range(-6.0, 6.0))
			if i % 2 == 0:
				_sprite(DECOR + "bread_%d.png" % _rng.randi_range(0, 6), Vector3(bx + 0.12, y + 0.025, sz - 0.08), 0.0, FOOD_PIXEL, 0.0)
		_sprite(SPR + "basket.png", Vector3((x0 + x1) * 0.5 - 1.0, y + 0.025, sz + 0.13), 0.0, FOOD_PIXEL * 1.1, 0.0)
	_collider(Vector3(x1 - x0, 2.2, shelf_d), Vector3((x0 + x1) * 0.5, 1.1, sz))
	_strip(TEX + "valance.png", Vector3((x0 + x1) * 0.5, 2.32, z + shelf_d + 0.02), 0.0, x1 - x0 + 0.2, 0.3)
	_box(Vector3(x1 - x0 + 0.2, 0.06, shelf_d + 0.1), Vector3((x0 + x1) * 0.5, 2.45, sz + 0.05), _color(Color("d8708e"), 0.5), false)
	# Pizarra de precios y balda con tarros.
	_picture(TEX + "menu_board.png", Vector3(1.75, 1.95, z + 0.01), 0.0, 0.0125)
	_box(Vector3(1.1, 0.05, 0.22), Vector3(1.75, 1.3, z + 0.11), wood, false)
	for i: int in 3:
		_sprite(DECOR + ["jar_red", "jar_orange", "jar_blue"][i] + ".png", Vector3(1.4 + i * 0.35, 1.325, z + 0.12), 0.0, 0.0055, 0.0)
	# Puerta del obrador: luz cálida del horno por el ojo de buey y sacos de harina.
	_bakehouse_door(Vector3(2.95, 0.0, z))
	_picture(TEX + "photo.png", Vector3(-1.3, 2.83, z + 0.01), 0.0, 0.0105)
	_picture(SCHOOL_TEX + "clock.png", Vector3(1.75, 2.85, z + 0.01), 0.0, 0.0065)
	# Guirnalda de banderines de lado a lado.
	for i: int in 3:
		var cx: float = -2.6 + i * 2.6
		_picture(TEX + "bunting.png", Vector3(cx, 2.98 - (i % 2) * 0.05, z + 0.03 + i * 0.002), 0.0, 0.0165)


func _bakehouse_door(base: Vector3) -> void:
	var frame: StandardMaterial3D = _color(Color("fbf6ee"), 0.45)
	_box(Vector3(1.0, 2.15, 0.05), base + Vector3(0.0, 1.075, 0.03), _color(Color("f2b8c4"), 0.55), false)
	for dx: float in [-0.53, 0.53]:
		_box(Vector3(0.08, 2.2, 0.08), base + Vector3(dx, 1.1, 0.05), frame, false)
	_box(Vector3(1.14, 0.08, 0.08), base + Vector3(0.0, 2.2, 0.05), frame, false)
	# Ojo de buey con el resplandor del horno.
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.72, 0.4)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.3)
	glow.emission_energy_multiplier = 1.6
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.17
	disc.bottom_radius = 0.17
	disc.height = 0.02
	disc.radial_segments = 12
	disc.material = glow
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = disc
	mi.position = base + Vector3(0.0, 1.62, 0.07)
	mi.rotation.x = PI * 0.5
	_root.add_child(mi)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.17
	ring.outer_radius = 0.22
	ring.rings = 12
	ring.ring_segments = 6
	ring.material = _color(Color("c9a24a"), 0.3)
	var ri: MeshInstance3D = MeshInstance3D.new()
	ri.mesh = ring
	ri.position = base + Vector3(0.0, 1.62, 0.08)
	ri.rotation.x = PI * 0.5
	_root.add_child(ri)
	_box(Vector3(0.05, 0.22, 0.05), base + Vector3(0.36, 1.0, 0.09), _color(Color("c9a24a"), 0.3), false)
	# Sacos de harina apilados al lado.
	var sack: StandardMaterial3D = _color(Color("efe6d2"), 0.95)
	for p: Vector3 in [Vector3(-0.85, 0.2, 0.3), Vector3(-0.85, 0.55, 0.28), Vector3(0.75, 0.2, 0.32)]:
		var b: MeshInstance3D = _box(Vector3(0.42, 0.36, 0.3), base + p, sack, false)
		b.rotation.y = _rng.randf_range(-0.15, 0.15)
		_box(Vector3(0.2, 0.1, 0.005), base + p + Vector3(0.0, 0.02, 0.152), _color(Color("d8708e")), false)


# ------------------------------------------------------------- Mostrador

func _counter() -> void:
	var z: float = counter_z
	var d: float = counter_depth
	var front: float = z + d * 0.5
	var panel: StandardMaterial3D = _tex(TEX + "counter", 0.5, 0.6)
	var marble: StandardMaterial3D = _color(Color("fbf8f3"), 0.25)
	var trim: StandardMaterial3D = _color(Color("fbf6ee"), 0.45)
	# Vitrina: base pintada, cristal delante y encima, dos baldas de bollería y luz interior.
	var cx0: float = counter_x_from
	var cx1: float = case_x_to
	var cw: float = cx1 - cx0
	var cc: float = (cx0 + cx1) * 0.5
	_box(Vector3(cw, 0.42, d), Vector3(cc, 0.21, z), panel, false)
	_box(Vector3(cw + 0.04, 0.05, d + 0.04), Vector3(cc, 0.445, z), trim, false)
	_box(Vector3(cw, 0.02, d - 0.1), Vector3(cc, 0.46, z - 0.03), _color(Color("f6efe6"), 0.6), false)
	_box(Vector3(cw - 0.06, 0.66, 0.04), Vector3(cc, 0.8, z - d * 0.5 + 0.04), _color(Color("f9e6ea"), 0.7), false)
	for x: float in [cx0 + 0.02, cx1 - 0.02]:
		_box(Vector3(0.05, 0.72, d), Vector3(x, 0.8, z), trim, false)
	_box(Vector3(cw, 0.05, d), Vector3(cc, 1.16, z), trim, false)
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.albedo_color = Color(0.82, 0.94, 1.0, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_quad(Vector2(cw - 0.08, 0.68), Transform3D(Basis.IDENTITY, Vector3(cc, 0.8, front - 0.01)), glass, false)
	# Destellos en el cristal.
	var glint: StandardMaterial3D = _color(Color(1.0, 1.0, 1.0, 0.35), 0.1)
	glint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for gx: float in [cx0 + 0.5, cx0 + 0.62, cx1 - 0.9]:
		var g: MeshInstance3D = _box(Vector3(0.03, 0.55, 0.005), Vector3(gx, 0.8, front + 0.005), glint, false)
		g.rotation.z = 0.5
	var shelf: StandardMaterial3D = StandardMaterial3D.new()
	shelf.albedo_color = Color(0.85, 0.96, 1.0, 0.3)
	shelf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shelf.roughness = 0.1
	_box(Vector3(cw - 0.1, 0.015, d - 0.2), Vector3(cc, 0.8, z - 0.05), shelf, false)
	var strip_light: StandardMaterial3D = StandardMaterial3D.new()
	strip_light.albedo_color = Color(1.0, 0.95, 0.85)
	strip_light.emission_enabled = true
	strip_light.emission = Color(1.0, 0.9, 0.75)
	strip_light.emission_energy_multiplier = 1.4
	_box(Vector3(cw - 0.1, 0.02, 0.04), Vector3(cc, 1.125, z + 0.1), strip_light, false)
	var lower: Array[String] = ["croissant", "palmera", "croissant", "cookie", "palmera", "croissant", "cookie", "palmera", "croissant"]
	var upper: Array[String] = ["cupcake_pink", "donut_pink", "muffin", "cupcake_mint", "donut_choc", "macarons", "cupcake_lilac", "donut_lilac", "muffin"]
	for i: int in lower.size():
		var t: float = (float(i) + 0.5) / float(lower.size())
		_food(lower[i], Vector3(lerpf(cx0 + 0.1, cx1 - 0.1, t) + _rng.randf_range(-0.03, 0.03), 0.47, z + (0.05 if i % 2 == 0 else -0.08)), 0.0, 1.0)
	for i: int in upper.size():
		var t: float = (float(i) + 0.5) / float(upper.size())
		_food(upper[i], Vector3(lerpf(cx0 + 0.1, cx1 - 0.1, t) + _rng.randf_range(-0.03, 0.03), 0.81, z + (0.02 if i % 2 == 0 else -0.1)), 0.0, 1.0)
	_collider(Vector3(cw, 1.2, d), Vector3(cc, 0.6, z))
	# Mostrador de madera con la caja: frente pintado, encimera de mármol y trampilla al final.
	var wx0: float = cx1
	var wx1: float = counter_x_to
	var ww: float = wx1 - wx0
	var wc: float = (wx0 + wx1) * 0.5
	_box(Vector3(ww, 0.98, d), Vector3(wc, 0.49, z), panel, false)
	_box(Vector3(ww + 0.08, 0.05, d + 0.08), Vector3(wc, 1.005, z), marble, false)
	_box(Vector3(ww, 0.08, 0.04), Vector3(wc, 0.06, front + 0.01), _color(Color("8fb0ca"), 0.6), false)
	_collider(Vector3(ww, 1.1, d), Vector3(wc, 0.55, z))
	# Hueco del personal hasta la pared, cerrado con una portezuela baja.
	var gate_x0: float = wx1
	var gate_x1: float = half_width
	_box(Vector3(gate_x1 - gate_x0, 0.9, 0.06), Vector3((gate_x0 + gate_x1) * 0.5, 0.45, z + 0.2), _color(Color("b7d4ea"), 0.6), false)
	_box(Vector3(gate_x1 - gate_x0, 0.05, 0.1), Vector3((gate_x0 + gate_x1) * 0.5, 0.92, z + 0.2), trim, false)
	_collider(Vector3(gate_x1 - gate_x0, 1.2, 0.2), Vector3((gate_x0 + gate_x1) * 0.5, 0.6, z + 0.2))
	# Sobre el mostrador: tarta bajo campana, caja registradora, timbre, bolsas de papel y una planta.
	var top: float = 1.03
	_food("cake", Vector3(wx0 + 0.45, top, z + 0.05), 0.0, 1.0)
	var dome: StandardMaterial3D = StandardMaterial3D.new()
	dome.albedo_color = Color(0.9, 0.97, 1.0, 0.16)
	dome.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dome.roughness = 0.05
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	sphere.is_hemisphere = true
	sphere.radial_segments = 16
	sphere.rings = 6
	sphere.material = dome
	var dm: MeshInstance3D = MeshInstance3D.new()
	dm.mesh = sphere
	dm.position = Vector3(wx0 + 0.45, top, z + 0.05)
	dm.scale = Vector3(1.0, 1.05, 0.8)
	dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(dm)
	_register(Vector3(wx0 + 1.85, top, z - 0.05))
	_box(Vector3(0.09, 0.04, 0.09), Vector3(wx0 + 1.4, top + 0.02, z + 0.2), _color(Color("e8c25a"), 0.25), false)
	_box(Vector3(0.02, 0.03, 0.02), Vector3(wx0 + 1.4, top + 0.055, z + 0.2), _color(Color("b08a3a"), 0.3), false)
	var kraft: StandardMaterial3D = _color(Color("c99a6a"), 0.9)
	for i: int in 3:
		var bag: MeshInstance3D = _box(Vector3(0.22, 0.32 - i * 0.03, 0.12), Vector3(wx1 - 0.35 + i * 0.08, top + 0.16 - i * 0.015, z - 0.15 + i * 0.05), kraft, false)
		bag.rotation.y = _rng.randf_range(-0.2, 0.2)
	_plant("plant_c", Vector3(wx1 - 0.08, top, z + 0.12), 0.0038)
	# Bote de propinas con un corazón.
	var jar: StandardMaterial3D = StandardMaterial3D.new()
	jar.albedo_color = Color(0.85, 0.95, 1.0, 0.35)
	jar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jar.roughness = 0.05
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.06
	cyl.height = 0.14
	cyl.radial_segments = 10
	cyl.material = jar
	var jm: MeshInstance3D = MeshInstance3D.new()
	jm.mesh = cyl
	jm.position = Vector3(wx0 + 1.1, top + 0.07, z + 0.18)
	_root.add_child(jm)
	_box(Vector3(0.05, 0.03, 0.01), Vector3(wx0 + 1.1, top + 0.03, z + 0.18), _color(Color("e8c25a"), 0.3), false)


func _register(base: Vector3) -> void:
	var body: StandardMaterial3D = _color(Color("9ed2bf"), 0.45)
	var dark: StandardMaterial3D = _color(Color("6fa792"), 0.5)
	_box(Vector3(0.42, 0.16, 0.34), base + Vector3(0.0, 0.08, 0.0), body, false)
	var slope: MeshInstance3D = _box(Vector3(0.4, 0.05, 0.2), base + Vector3(0.0, 0.18, 0.06), dark, false)
	slope.rotation.x = 0.45
	for i: int in 9:
		var row: float = floorf(float(i) / 3.0)
		_box(Vector3(0.05, 0.02, 0.04), base + Vector3(-0.12 + float(i % 3) * 0.12, 0.215 - row * 0.022, 0.02 + row * 0.05), _color(Color("fbf6ee"), 0.4), false)
	_box(Vector3(0.3, 0.14, 0.04), base + Vector3(0.0, 0.27, -0.12), body, false)
	_box(Vector3(0.22, 0.07, 0.01), base + Vector3(0.0, 0.28, -0.098), _color(Color("2f4a3a"), 0.3), false)
	_box(Vector3(0.1, 0.02, 0.005), base + Vector3(0.03, 0.28, -0.092), _color(Color("bff0a8"), 0.3), false)


# ------------------------------------------------------------- Zona de clientes

func _customer_area() -> void:
	# Cesto de barras junto al escaparate: de aquí se sirve el cliente (la barra que se coge es
	# un PickupItem aparte en la escena).
	var basket: Vector3 = Vector3(-3.35, 0.0, -0.55)
	_wicker_basket(basket, 0.26, 0.55)
	var tilts: Array[float] = [-18.0, 10.0, -4.0, 22.0, -26.0]
	for i: int in tilts.size():
		var off: Vector3 = Vector3(-0.12 + i * 0.06, 0.0, -0.1 + (i % 2) * 0.06)
		_sprite(DECOR + "bread_1.png", basket + off + Vector3(0.0, 0.5, 0.0), 0.0, FOOD_PIXEL * 1.3, 45.0 + tilts[i])
	_collider(Vector3(0.6, 1.0, 0.6), basket + Vector3(0.0, 0.5, 0.0))
	# Expositor de mesa con cestas de panecillos.
	var stand: Vector3 = Vector3(-3.3, 0.0, 0.45)
	var wood: StandardMaterial3D = _wood()
	_box(Vector3(0.6, 0.06, 0.7), stand + Vector3(0.0, 0.72, 0.0), wood, false)
	for dx: float in [-0.26, 0.26]:
		for dz: float in [-0.3, 0.3]:
			_box(Vector3(0.05, 0.72, 0.05), stand + Vector3(dx, 0.36, dz), wood, false)
	_box(Vector3(0.62, 0.05, 0.72), stand + Vector3(0.0, 0.25, 0.0), wood, false)
	_sprite(SPR + "basket.png", stand + Vector3(0.0, 0.75, 0.12), 0.0, FOOD_PIXEL * 1.1, 0.0)
	for i: int in 4:
		_sprite(DECOR + ["bread_6", "bread_0", "bread_6", "bread_5"][i] + ".png", stand + Vector3(-0.18 + i * 0.12, 0.76, 0.05 - (i % 2) * 0.08), 0.0, FOOD_PIXEL * 0.8, 0.0)
	for i: int in 3:
		_sprite(DECOR + "bread_%d.png" % [2, 4, 3][i], stand + Vector3(-0.15 + i * 0.15, 0.28, 0.0), 0.0, FOOD_PIXEL * 0.85, 0.0)
	_collider(Vector3(0.65, 1.0, 0.75), stand + Vector3(0.0, 0.5, 0.0))
	# Mesita con dos sillas junto al escaparate y una planta grande en la esquina.
	var table: Vector3 = Vector3(-2.75, 0.0, 1.65)
	var top_mat: StandardMaterial3D = _color(Color("fbf8f3"), 0.25)
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.36
	cyl.bottom_radius = 0.36
	cyl.height = 0.04
	cyl.radial_segments = 16
	cyl.material = top_mat
	var tm: MeshInstance3D = MeshInstance3D.new()
	tm.mesh = cyl
	tm.position = table + Vector3(0.0, 0.74, 0.0)
	_root.add_child(tm)
	_box(Vector3(0.05, 0.72, 0.05), table + Vector3(0.0, 0.36, 0.0), _color(Color("d8708e"), 0.4), false)
	_box(Vector3(0.4, 0.03, 0.4), table + Vector3(0.0, 0.015, 0.0), _color(Color("d8708e"), 0.4), false)
	_food("cupcake_mint", table + Vector3(-0.1, 0.76, 0.05), 0.0, 1.0)
	_box(Vector3(0.12, 0.08, 0.12), table + Vector3(0.14, 0.8, -0.05), _color(Color("f4c6cf"), 0.5), false)
	for side: float in [-1.0, 1.0]:
		_chair(table + Vector3(side * 0.62, 0.0, 0.0), side)
	_collider(Vector3(1.9, 1.0, 0.8), table + Vector3(0.0, 0.5, 0.0))
	_plant("plant_a", Vector3(-3.55, 0.0, 2.15), 0.0105)


## Silla bistró pastel (respaldo hacia fuera de la mesa).
func _chair(base: Vector3, side: float) -> void:
	var paint_mat: StandardMaterial3D = _color(Color("9ed2bf"), 0.45)
	var seat: StandardMaterial3D = _color(Color("f2b8c4"), 0.6)
	_box(Vector3(0.38, 0.05, 0.38), base + Vector3(0.0, 0.46, 0.0), seat, false)
	for dx: float in [-0.16, 0.16]:
		for dz: float in [-0.16, 0.16]:
			_box(Vector3(0.03, 0.46, 0.03), base + Vector3(dx, 0.23, dz), paint_mat, false)
	var back_x: float = side * 0.18
	for dz: float in [-0.16, 0.16]:
		_box(Vector3(0.03, 0.45, 0.03), base + Vector3(back_x, 0.7, dz), paint_mat, false)
	for y: float in [0.72, 0.88]:
		_box(Vector3(0.03, 0.04, 0.34), base + Vector3(back_x, y, 0.0), paint_mat, false)


func _wicker_basket(base: Vector3, radius: float, tall: float) -> void:
	var tex: Texture2D = load(SPR + "basket.png")
	var wicker: StandardMaterial3D = StandardMaterial3D.new()
	wicker.albedo_texture = tex
	wicker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	wicker.uv1_scale = Vector3(3.0, 1.0, 1.0)
	wicker.roughness = 0.9
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 0.8
	cyl.height = tall
	cyl.radial_segments = 14
	cyl.material = wicker
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = cyl
	mi.position = base + Vector3(0.0, tall * 0.5, 0.0)
	_root.add_child(mi)
	var rim: TorusMesh = TorusMesh.new()
	rim.inner_radius = radius - 0.02
	rim.outer_radius = radius + 0.03
	rim.rings = 14
	rim.ring_segments = 6
	rim.material = _color(Color("a87442"), 0.9)
	var ri: MeshInstance3D = MeshInstance3D.new()
	ri.mesh = rim
	ri.position = base + Vector3(0.0, tall, 0.0)
	_root.add_child(ri)


# ------------------------------------------------------------- Techo

func _ceiling() -> void:
	var beam: StandardMaterial3D = _color(Color("f3e2cc"), 0.8)
	for z: float in [-2.6, -0.6, 1.4]:
		_box(Vector3(half_width * 2.0, 0.16, 0.18), Vector3(0.0, height - 0.08, z), beam, false)
	# Lámparas colgantes sobre el mostrador (el sprite cuelga desde el techo).
	for x: float in [-1.9, -0.4, 1.3, 2.6]:
		var lamp: Sprite3D = _sprite(DECOR + "pendant_lamp.png", Vector3(x, 0.0, counter_z + 0.05), 0.0, 0.0085, 0.0)
		lamp.offset = Vector2(0.0, -float(lamp.texture.get_height()) * 0.5)
		lamp.position.y = height
		lamp.shaded = false
		lamp.modulate = Color(1.0, 0.92, 0.86)


# ------------------------------------------------------------- Luz y atmósfera

func _light_shafts() -> void:
	var dir: Vector3 = sun_direction.normalized()
	var mat: StandardMaterial3D = _unshaded_alpha(SCHOOL_TEX + "light_shaft.png", Color(1.0, 0.84, 0.6, 0.08), true)
	var length_z: float = window_z_to - window_z_from
	var zc: float = (window_z_from + window_z_to) * 0.5
	for y: float in [WINDOW_TOP - 0.15, (WINDOW_TOP + WINDOW_BOTTOM) * 0.5, WINDOW_BOTTOM + 0.2]:
		var from: Vector3 = Vector3(-half_width + 0.05, y, zc)
		var length: float = minf(from.y / maxf(-dir.y, 0.05), 5.0)
		var down: Vector3 = dir * length
		var across: Vector3 = Vector3(0.0, 0.0, length_z * 1.02)
		var basis_quad: Basis = Basis(across.normalized(), -dir, across.normalized().cross(-dir).normalized())
		_quad(Vector2(across.length(), length), Transform3D(basis_quad, from + down * 0.5), mat, false)


func _dust() -> void:
	var mat: StandardMaterial3D = _unshaded_alpha(CLASS_TEX + "mote.png", Color(1.0, 0.94, 0.78, 0.8), true)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.03, 0.03)
	quad.material = mat
	var dust: CPUParticles3D = CPUParticles3D.new()
	dust.mesh = quad
	dust.amount = 110
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.6, 1.0, 1.8)
	dust.direction = Vector3(1.0, -0.2, 0.1)
	dust.spread = 60.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.07
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 1.2
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(0.7, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	dust.scale_amount_curve = curve
	dust.position = Vector3(-2.2, 1.4, -0.6)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(dust)


# ------------------------------------------------------------- Primitivas

## Comida de la panadería (sprite de assets/sprites/bakery) apoyada por su base en `base`.
func _food(sprite_name: String, base: Vector3, yaw: float, size_scale: float) -> Sprite3D:
	return _sprite(SPR + sprite_name + ".png", base, yaw, FOOD_PIXEL * size_scale, 0.0)


## Sprite pixel art fijo (sin billboard) apoyado por su base; `roll` en grados lo inclina.
func _sprite(path: String, base: Vector3, yaw: float, pixel: float, roll: float) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = load(path)
	sprite.pixel_size = pixel
	sprite.offset = Vector2(0.0, float(sprite.texture.get_height()) * 0.5)
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.position = base
	sprite.rotation = Vector3(0.0, yaw, deg_to_rad(roll))
	_root.add_child(sprite)
	return sprite


## Planta en maceta (assets/sprites/decor): todas las del juego usan estos tres sprites.
func _plant(sprite_name: String, base: Vector3, pixel: float) -> void:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = load(DECOR + sprite_name + ".png")
	sprite.pixel_size = pixel
	sprite.offset = Vector2(0.0, float(sprite.texture.get_height()) * 0.5)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.position = base
	_root.add_child(sprite)


## Tira con textura que se repite en horizontal (faldón del toldo).
func _strip(path: String, center: Vector3, yaw: float, width: float, tall: float) -> void:
	var texture: Texture2D = load(path)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.8
	var repeats: float = maxf(1.0, roundf(width / (tall * float(texture.get_width()) / float(texture.get_height()))))
	mat.uv1_scale = Vector3(repeats, 1.0, 1.0)
	_quad(Vector2(width, tall), Transform3D(Basis(Vector3.UP, yaw), center), mat, false)


func _picture(path: String, pos: Vector3, yaw: float, texel: float) -> void:
	var texture: Texture2D = load(path)
	var mat: StandardMaterial3D = _flat(path, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_quad(texture.get_size() * texel, Transform3D(Basis(Vector3.UP, yaw), pos), mat, false)


func _quad(size: Vector2, xform: Transform3D, mat: Material, shadows: bool) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = quad
	mi.transform = xform
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)


func _box(size: Vector3, pos: Vector3, mat: Material, solid: bool) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	_root.add_child(mi)
	if solid:
		_collider(size, pos)
	return mi


func _collider(size: Vector3, pos: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	var cs: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	_root.add_child(body)


# ------------------------------------------------------------- Materiales

## Madera clara encalada (baldas, expositor).
func _wood() -> StandardMaterial3D:
	return _tex(TEX + "wood_light", 1.0, 0.6)


## Paredes en menta pastel (el mismo yeso del aula, teñido).
func _plaster() -> StandardMaterial3D:
	return _tex(CLASS_TEX + "plaster", 0.6, 0.9, Color("cdebdc"))


## Textura teselada en coordenadas de mundo (con normal `_n` si existe).
func _tex(path: String, uv_scale: float, rough: float, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: String = "t|%s|%s|%s|%s" % [path, uv_scale, rough, tint]
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(path + ".png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.roughness = rough
	if ResourceLoader.exists(path + "_n.png"):
		m.normal_enabled = true
		m.normal_texture = load(path + "_n.png")
		m.normal_scale = 0.9
	_mats[key] = m
	return m


## Imagen completa sobre una superficie (UV normales).
func _flat(path: String, rough: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = rough
	return m


func _unshaded_alpha(path: String, color: Color, additive: bool) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _color(c: Color, rough: float = 0.75) -> StandardMaterial3D:
	var key: String = "c|%s|%s" % [c.to_html(), rough]
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	_mats[key] = m
	return m
