@tool
class_name StreetBuilder
extends Node3D
## Calle de casa en 3D: fachadas con puertas y ventanas hundidas en el muro, molduras, balcones,
## escaparate con fondo, toldo, bajantes, faroles y detalles de acera. Solo visual (las colisiones
## están en la escena). Lo generado no se guarda en el .tscn.
## Coordenadas: la fachada mira a +Z y su cara exterior está en `wall_z`.

const GENERATED_NAME: String = "_Generated"
const TEX: String = "res://assets/textures/street/v2/"

const INK: Color = Color("2b2d42")
const IRON: Color = Color("33374a")
const WHITE: Color = Color("f4efe2")
const BRASS: Color = Color("e0b04a")

@export var wall_z: float = -3.0:
	set(value):
		wall_z = value
		_rebuild_if_ready()
## Cuánto se hunden puertas y ventanas en el muro.
@export var recess: float = 0.24:
	set(value):
		recess = clampf(value, 0.05, 0.5)
		_rebuild_if_ready()
@export var wall_height: float = 6.4:
	set(value):
		wall_height = maxf(value, 4.0)
		_rebuild_if_ready()
@export var lantern_energy: float = 1.1:
	set(value):
		lantern_energy = maxf(value, 0.0)
		_rebuild_if_ready()

var _root: Node3D
var _materials: Dictionary[String, StandardMaterial3D] = {}


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	_materials.clear()
	_root = Node3D.new()
	_root.name = GENERATED_NAME
	add_child(_root)
	_build_layout()


## Qué casas hay y dónde. Otras calles heredan de esta clase y la sustituyen.
func _build_layout() -> void:
	_brick_house(-16.25, -9.75)
	_bakery(-9.75, -3.25)
	_home(-3.25, 3.25)
	_blue_flats(3.25, 9.75)
	_ochre_flats(9.75, 16.25)
	_end_house(-22.75, -16.25, "plaster_ochre")
	_end_house(16.25, 22.75, "plaster_rose")
	for x: float in [-16.25, -9.75, -3.25, 3.25, 9.75, 16.25]:
		_drainpipe(x)
	_street_details()


# ------------------------------------------------------------------- Casas

func _brick_house(x0: float, x1: float) -> void:
	var cx: float = (x0 + x1) * 0.5
	var ground: Array[Rect2] = [_opening(cx - 1.9, 0.85, 1.15, 1.35), _opening(cx, 0.1, 1.15, 2.35), _opening(cx + 1.9, 0.85, 1.15, 1.35)]
	var upper: Array[Rect2] = [_opening(cx - 1.9, 3.55, 1.0, 1.4), _opening(cx, 3.55, 1.0, 1.4), _opening(cx + 1.9, 3.55, 1.0, 1.4)]
	_shell(x0, x1, _mat("brick"), ground, upper)
	_window(ground[0], _mat("glass_sky", Color.WHITE, 0.15), Color("3f6b57"))
	_door(ground[1], Color("3f5f8a"))
	_window(ground[2], _lit("room_pink"), Color("3f6b57"))
	for r: Rect2 in upper:
		_window(r, _mat("glass_sky", Color.WHITE, 0.15), Color.TRANSPARENT)
		_box(Vector3(r.size.x, 0.45, 0.05), Vector3(r.get_center().x, r.end.y - 0.22, wall_z - recess + 0.1), _flat(Color("cfc6b4")))
	_lantern(cx + 0.9, 2.2)
	_quad("poster_gig", Vector2(0.5, 0.64), Vector3(cx - 0.95, 1.45, wall_z + 0.012), -3.0)
	_ivy(Vector3(x0 + 0.45, 0.9, wall_z), 7)


func _bakery(x0: float, x1: float) -> void:
	var shop: Rect2 = Rect2(-9.2, 0.5, 3.7, 1.75)
	var door: Rect2 = _opening(-4.5, 0.1, 1.15, 2.35)
	var upper: Array[Rect2] = [_opening(-8.4, 3.65, 1.0, 1.3), _opening(-6.5, 3.65, 1.0, 1.3), _opening(-4.6, 3.65, 1.0, 1.3)]
	_shell(x0, x1, _mat("plaster_rose"), [shop, door], upper, 3.38)
	for r: Rect2 in upper:
		_window(r, _lit("room_warm"), Color("8a5a3c"))
	_shop_window(shop)
	_door(door, Color("2f6f73"), true)
	# Frente de madera del comercio.
	_box(Vector3(x1 - x0 - 0.2, 0.5, 0.09), Vector3((x0 + x1) * 0.5 - 0.8, 0.25, wall_z + 0.02), _mat("wood", Color("8a5236")), x1 - x0 - 1.9)
	for x: float in [-9.4, -5.32, -3.7]:
		_box(Vector3(0.16, 2.35, 0.12), Vector3(x, 1.175, wall_z + 0.04), _mat("wood", Color("6e3f2a")))
		_box(Vector3(0.22, 0.12, 0.15), Vector3(x, 2.4, wall_z + 0.05), _mat("wood", Color("a8683f")))
	_awning(-9.55, -3.5, 2.68)
	_box(Vector3(2.75, 0.52, 0.1), Vector3(-6.5, 3.06, wall_z + 0.05), _mat("wood", Color("5a3426")))
	_quad("sign_bakery", Vector2(2.6, 0.49), Vector3(-6.5, 3.06, wall_z + 0.11))
	_lantern(-3.62, 2.1)


func _home(x0: float, x1: float) -> void:
	var ground: Array[Rect2] = [_opening(-2.12, 0.8, 1.1, 1.4), _opening(0.0, 0.1, 1.25, 2.4), _opening(2.12, 0.8, 1.1, 1.4)]
	var upper: Array[Rect2] = [_opening(-1.9, 3.55, 0.95, 1.4), _opening(0.0, 3.55, 0.95, 1.4), _opening(1.9, 3.55, 0.95, 1.4)]
	_shell(x0, x1, _mat("plaster_cream"), ground, upper)
	_window(ground[0], _lit("room_warm"), Color("4f8a5a"))
	_window(ground[2], _lit("room_pink"), Color("4f8a5a"))
	for r: Rect2 in [ground[0], ground[2]]:
		_flower_box(r)
	_door(ground[1], Color("e8a72c"))
	for r: Rect2 in upper:
		_window(r, _mat("glass_sky", Color.WHITE, 0.15), Color("4f8a5a"))
	# Marquesina de tejas sobre la puerta.
	var roof: MeshInstance3D = _box(Vector3(1.9, 0.08, 0.5), Vector3(0.0, 2.78, wall_z + 0.2), _mat("roof"))
	roof.rotation.x = 0.35
	for x: float in [-0.82, 0.82]:
		var brace: MeshInstance3D = _box(Vector3(0.07, 0.07, 0.44), Vector3(x, 2.6, wall_z + 0.14), _flat(IRON))
		brace.rotation.x = -0.6
	_lantern(-0.98, 1.9)
	# Buzón.
	_box(Vector3(0.36, 0.26, 0.12), Vector3(1.0, 1.3, wall_z + 0.06), _flat(Color("c4473f")))
	_box(Vector3(0.4, 0.05, 0.15), Vector3(1.0, 1.45, wall_z + 0.07), _flat(Color("8f2f2c")))
	_box(Vector3(0.22, 0.025, 0.01), Vector3(1.0, 1.34, wall_z + 0.125), _flat(INK))
	_doorbell(-0.86, 1.2, 0.22)
	_laundry(-0.75, 0.75, 3.3)


func _blue_flats(x0: float, x1: float) -> void:
	var ground: Array[Rect2] = [_opening(4.35, 0.85, 1.15, 1.35), _opening(6.5, 0.1, 1.3, 2.45), _opening(8.65, 0.85, 1.15, 1.35)]
	var upper: Array[Rect2] = [_opening(4.4, 3.2, 1.0, 1.75), _opening(6.5, 3.2, 1.0, 1.75), _opening(8.6, 3.2, 1.0, 1.75)]
	_shell(x0, x1, _mat("plaster_blue"), ground, upper)
	_window(ground[0], _mat("glass_sky", Color.WHITE, 0.15), Color.TRANSPARENT)
	_door(ground[1], Color("7a4430"))
	_window(ground[2], _lit("room_warm"), Color.TRANSPARENT)
	for i: int in upper.size():
		_window(upper[i], _lit("room_pink") if i == 1 else _mat("glass_sky", Color.WHITE, 0.15), Color.TRANSPARENT)
		_balcony(upper[i].get_center().x, 3.2, i % 2 == 0)
	_intercom(7.45, 1.35)
	_lantern(5.62, 2.15)
	# Aire acondicionado.
	_box(Vector3(0.62, 0.4, 0.2), Vector3(9.35, 2.7, wall_z + 0.1), _flat(Color("d8d8d2")))
	for k: int in 5:
		_box(Vector3(0.4, 0.025, 0.01), Vector3(9.28, 2.58 + float(k) * 0.06, wall_z + 0.205), _flat(Color("6f7480")))


func _ochre_flats(x0: float, x1: float) -> void:
	var ground: Array[Rect2] = [_opening(10.9, 0.85, 1.15, 1.35), _opening(13.0, 0.1, 1.3, 2.45), _opening(15.1, 0.85, 1.15, 1.35)]
	var upper: Array[Rect2] = [_opening(10.9, 3.55, 1.0, 1.4), _opening(13.0, 3.55, 1.0, 1.4), _opening(15.1, 3.55, 1.0, 1.4)]
	_shell(x0, x1, _mat("plaster_ochre"), ground, upper)
	_window(ground[0], _lit("room_warm"), Color("9a4f3a"))
	_door(ground[1], Color("5a6a3a"))
	_window(ground[2], _mat("glass_sky", Color.WHITE, 0.15), Color("9a4f3a"))
	for r: Rect2 in upper:
		_window(r, _mat("glass_sky", Color.WHITE, 0.15), Color("9a4f3a"))
	_lantern(13.95, 2.15)
	_quad("poster_cat", Vector2(0.46, 0.58), Vector3(12.0, 1.4, wall_z + 0.012), 4.0)
	_ivy(Vector3(15.9, 1.1, wall_z), 8)


## Casas de los extremos: solo se ven en los planos abiertos (llegada del autobús).
func _end_house(x0: float, x1: float, plaster: String) -> void:
	var cx: float = (x0 + x1) * 0.5
	var ground: Array[Rect2] = [_opening(cx - 1.7, 0.85, 1.1, 1.35), _opening(cx + 1.7, 0.85, 1.1, 1.35)]
	var upper: Array[Rect2] = [_opening(cx - 1.7, 3.55, 1.0, 1.4), _opening(cx + 1.7, 3.55, 1.0, 1.4)]
	_shell(x0, x1, _mat(plaster), ground, upper)
	for r: Rect2 in ground + upper:
		_window(r, _mat("glass_sky", Color.WHITE, 0.15), Color("5a6a8a"))


# --------------------------------------------------------------- Estructura

func _opening(center_x: float, bottom: float, width: float, height: float) -> Rect2:
	return Rect2(center_x - width * 0.5, bottom, width, height)


## Muro con huecos (planta baja y primera), zócalo, imposta, cornisa y pilastras.
func _shell(x0: float, x1: float, material: Material, ground: Array[Rect2], upper: Array[Rect2], cornice_y: float = 2.98) -> void:
	_wall_band(x0, x1, 0.0, 2.9, ground, material)
	_wall_band(x0, x1, 2.9, wall_height, upper, material)
	# Fondo de los huecos (nunca se ve el cielo a través del muro).
	_box(Vector3(x1 - x0, wall_height, 0.1), Vector3((x0 + x1) * 0.5, wall_height * 0.5, wall_z - recess - 0.14), _flat(Color("1d1a26")))
	# Zócalo de piedra, saltándose puertas y escaparates.
	var from: float = x0
	for r: Rect2 in ground:
		if r.position.y < 0.5:
			_plinth(from, r.position.x - 0.12)
			from = r.end.x + 0.12
	_plinth(from, x1)
	var cx: float = (x0 + x1) * 0.5
	_box(Vector3(x1 - x0, 0.1, 0.12), Vector3(cx, cornice_y, wall_z + 0.03), _mat("trim"))
	_box(Vector3(x1 - x0, 0.2, 0.22), Vector3(cx, 5.55, wall_z + 0.08), _mat("trim"))
	var roof: MeshInstance3D = _box(Vector3(x1 - x0, 0.1, 0.7), Vector3(cx, 5.9, wall_z + 0.12), _mat("roof"))
	roof.rotation.x = 0.45
	for x: float in [x0 + 0.09, x1 - 0.09]:
		_box(Vector3(0.18, wall_height - 0.9, 0.08), Vector3(x, (wall_height - 0.9) * 0.5, wall_z + 0.02), _mat("trim", Color("d9cfc0")))


func _plinth(x0: float, x1: float) -> void:
	if x1 - x0 < 0.05:
		return
	_box(Vector3(x1 - x0, 0.42, 0.09), Vector3((x0 + x1) * 0.5, 0.21, wall_z + 0.025), _mat("stone"))
	_box(Vector3(x1 - x0, 0.05, 0.12), Vector3((x0 + x1) * 0.5, 0.445, wall_z + 0.035), _mat("trim", Color("c9c0b0")))


func _wall_band(x0: float, x1: float, y0: float, y1: float, holes: Array[Rect2], material: Material) -> void:
	var thickness: float = recess + 0.1
	var z: float = wall_z - thickness * 0.5
	var from: float = x0
	for r: Rect2 in holes:
		_wall_piece(from, r.position.x, y0, y1, z, thickness, material)
		_wall_piece(r.position.x, r.end.x, y0, maxf(r.position.y, y0), z, thickness, material)
		_wall_piece(r.position.x, r.end.x, minf(r.end.y, y1), y1, z, thickness, material)
		from = r.end.x
	_wall_piece(from, x1, y0, y1, z, thickness, material)


func _wall_piece(x0: float, x1: float, y0: float, y1: float, z: float, thickness: float, material: Material) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	_box(Vector3(x1 - x0, y1 - y0, thickness), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), material)


# ------------------------------------------------------------------ Puertas

## Puerta de madera hundida: jambas y dintel de piedra que sobresalen, hoja con cuarterones en
## relieve, montante de cristal, pomo, buzón de latón y escalón.
func _door(r: Rect2, color: Color, glazed: bool = false) -> void:
	var cx: float = r.get_center().x
	var back: float = wall_z - recess
	var wood: StandardMaterial3D = _mat("wood", color)
	var raised: StandardMaterial3D = _mat("wood", color.lightened(0.16))
	var groove: StandardMaterial3D = _mat("wood", color.darkened(0.35))
	# Marco de piedra.
	for x: float in [r.position.x - 0.07, r.end.x + 0.07]:
		_box(Vector3(0.14, r.size.y, 0.14), Vector3(x, r.position.y + r.size.y * 0.5, wall_z + 0.03), _mat("trim"))
		_box(Vector3(0.19, 0.2, 0.18), Vector3(x, r.position.y + 0.1, wall_z + 0.04), _mat("stone"))
	_box(Vector3(r.size.x + 0.4, 0.17, 0.18), Vector3(cx, r.end.y + 0.085, wall_z + 0.05), _mat("trim"))
	_box(Vector3(0.2, 0.24, 0.22), Vector3(cx, r.end.y + 0.09, wall_z + 0.06), _mat("trim", Color("f6efdd")))
	# Cerco de madera y hoja.
	var transom: float = 0.4
	var leaf_h: float = r.size.y - transom
	var leaf_y: float = r.position.y + leaf_h * 0.5
	_box(Vector3(r.size.x, r.size.y, 0.06), Vector3(cx, r.position.y + r.size.y * 0.5, back - 0.03), groove)
	_box(Vector3(r.size.x - 0.14, leaf_h - 0.05, 0.08), Vector3(cx, leaf_y, back + 0.03), wood)
	for x: float in [r.position.x + 0.035, r.end.x - 0.035]:
		_box(Vector3(0.07, r.size.y, 0.12), Vector3(x, r.position.y + r.size.y * 0.5, back + 0.05), groove)
	_box(Vector3(r.size.x, 0.09, 0.14), Vector3(cx, r.position.y + leaf_h, back + 0.06), groove)
	# Montante de cristal con luz.
	var top_y: float = r.end.y - transom * 0.5
	_box(Vector3(r.size.x - 0.16, transom - 0.14, 0.02), Vector3(cx, top_y, back + 0.02), _lit("room_warm"))
	_box(Vector3(0.05, transom - 0.1, 0.05), Vector3(cx, top_y, back + 0.04), groove)
	# Cuarterones en relieve: dos columnas, dos alturas.
	var panel_w: float = (r.size.x - 0.14) * 0.5 - 0.12
	for side: float in [-1.0, 1.0]:
		var px: float = cx + side * (panel_w * 0.5 + 0.045)
		for row: int in 2:
			var ph: float = leaf_h * (0.3 if row == 0 else 0.4)
			var py: float = r.position.y + 0.17 + ph * 0.5 + (leaf_h * 0.38 if row == 1 else 0.0)
			_box(Vector3(panel_w + 0.05, ph + 0.05, 0.03), Vector3(px, py, back + 0.08), groove)
			if glazed and row == 1:
				_box(Vector3(panel_w - 0.02, ph - 0.02, 0.02), Vector3(px, py, back + 0.095), _lit("room_warm"))
			else:
				_box(Vector3(panel_w - 0.03, ph - 0.03, 0.05), Vector3(px, py, back + 0.095), raised)
				_box(Vector3(panel_w - 0.15, ph - 0.15, 0.03), Vector3(px, py, back + 0.13), wood)
	# Pomo y ranura del correo.
	_box(Vector3(0.07, 0.07, 0.08), Vector3(r.end.x - 0.17, r.position.y + 1.0, back + 0.11), _metal(BRASS))
	_box(Vector3(0.05, 0.14, 0.03), Vector3(r.end.x - 0.17, r.position.y + 0.88, back + 0.08), _metal(BRASS))
	if not glazed:
		_box(Vector3(0.3, 0.07, 0.03), Vector3(cx, r.position.y + leaf_h * 0.45, back + 0.085), _metal(BRASS))
	# Escalón.
	_box(Vector3(r.size.x + 0.5, 0.1, recess + 0.2), Vector3(cx, 0.05, wall_z - recess * 0.5 + 0.1), _mat("stone", Color("e8e0d4")))


# ----------------------------------------------------------------- Ventanas

## Ventana hundida: interior o cristal al fondo, carpintería, alféizar y dintel salientes.
func _window(r: Rect2, glass: Material, shutters: Color) -> void:
	var c: Vector2 = r.get_center()
	var back: float = wall_z - recess
	_quad_mat(glass, r.size, Vector3(c.x, c.y, back + 0.005))
	var frame: StandardMaterial3D = _flat(WHITE)
	for x: float in [r.position.x + 0.035, c.x, r.end.x - 0.035]:
		_box(Vector3(0.06, r.size.y, 0.06), Vector3(x, c.y, back + 0.04), frame)
	for y: float in [r.position.y + 0.035, r.position.y + r.size.y * 0.62, r.end.y - 0.035]:
		_box(Vector3(r.size.x, 0.06, 0.06), Vector3(c.x, y, back + 0.045), frame)
	_box(Vector3(r.size.x + 0.22, 0.09, recess + 0.14), Vector3(c.x, r.position.y - 0.045, wall_z - recess * 0.5 + 0.07), _mat("trim"))
	_box(Vector3(r.size.x + 0.2, 0.13, 0.12), Vector3(c.x, r.end.y + 0.065, wall_z + 0.02), _mat("trim"))
	if shutters.a <= 0.0:
		return
	var w: float = minf(r.size.x * 0.28, 0.31)
	for side: float in [-1.0, 1.0]:
		var sx: float = c.x + side * (r.size.x * 0.5 + w * 0.5 + 0.03)
		_box(Vector3(w, r.size.y, 0.05), Vector3(sx, c.y, wall_z + 0.025), _flat(shutters.darkened(0.3)))
		var y: float = r.position.y + 0.1
		while y < r.end.y - 0.08:
			var slat: MeshInstance3D = _box(Vector3(w - 0.08, 0.07, 0.025), Vector3(sx, y, wall_z + 0.065), _flat(shutters))
			slat.rotation.x = 0.4
			y += 0.11
		for fx: float in [-w * 0.5 + 0.02, w * 0.5 - 0.02]:
			_box(Vector3(0.04, r.size.y, 0.09), Vector3(sx + fx, c.y, wall_z + 0.045), _flat(shutters.lightened(0.1)))


func _flower_box(r: Rect2) -> void:
	var cx: float = r.get_center().x
	_box(Vector3(r.size.x, 0.18, 0.18), Vector3(cx, r.position.y - 0.18, wall_z + 0.1), _mat("wood", Color("b0643f")))
	for i: int in 3:
		_quad("flowers", Vector2(0.5, 0.36), Vector3(r.position.x + 0.2 + float(i) * (r.size.x - 0.4) * 0.5, r.position.y + 0.04, wall_z + 0.16 + float(i % 2) * 0.01))


## Escaparate con fondo: interior iluminado, baldas, panes y cristal.
func _shop_window(r: Rect2) -> void:
	var cx: float = r.get_center().x
	var back: float = wall_z - recess
	_box(Vector3(r.size.x, r.size.y, 0.02), Vector3(cx, r.get_center().y, back), _glow(Color("e8a85a"), 0.55))
	for shelf: int in 3:
		var y: float = r.position.y + 0.12 + float(shelf) * 0.52
		_box(Vector3(r.size.x - 0.1, 0.05, 0.17), Vector3(cx, y, back + 0.09), _mat("wood", Color("a8683f")))
		var x: float = r.position.x + 0.28
		var i: int = shelf * 3
		while x < r.end.x - 0.2:
			_bread(Vector3(x, y + 0.025, back + 0.1), i % 7)
			x += 0.42
			i += 1
	for x: float in [r.position.x + 0.04, r.position.x + r.size.x / 3.0, r.position.x + r.size.x * 2.0 / 3.0, r.end.x - 0.04]:
		_box(Vector3(0.07, r.size.y, 0.1), Vector3(x, r.get_center().y, wall_z - 0.05), _mat("wood", Color("6e3f2a")))
	for y: float in [r.position.y + 0.03, r.end.y - 0.03]:
		_box(Vector3(r.size.x + 0.1, 0.09, 0.16), Vector3(cx, y, wall_z - 0.02), _mat("wood", Color("6e3f2a")))
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.82, 1.0, 0.09)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	_quad_mat(glass, r.size, Vector3(cx, r.get_center().y, wall_z - 0.04))
	for i: int in 3: # Reflejos del cristal.
		var shine: MeshInstance3D = _box(Vector3(0.035 + 0.02 * float(i % 2), 0.9, 0.002),
				Vector3(r.position.x + 0.7 + float(i) * 1.15, r.get_center().y + 0.25, wall_z - 0.035), _additive(Color(1.0, 0.95, 0.85, 0.12)))
		shine.rotation.z = -0.6
	_quad("sign_offer", Vector2(1.65, 0.32), Vector3(cx + 0.62, r.end.y - 0.34, wall_z + 0.012))


## Pan del escaparate (siete variedades en assets/sprites/decor).
func _bread(pos: Vector3, kind: int) -> void:
	_sprite("res://assets/sprites/decor/bread_%d.png" % kind, pos, 0.0078)


## Toldo inclinado a rayas con faldón ondulado.
func _awning(x0: float, x1: float, y: float, main_color: Color = Color("d8453c")) -> void:
	var stripe: float = (x1 - x0) / 15.0
	for i: int in 15:
		var color: Color = main_color if i % 2 == 0 else Color("f6efe0")
		var x: float = x0 + stripe * (float(i) + 0.5)
		var cloth: MeshInstance3D = _box(Vector3(stripe, 0.045, 0.62), Vector3(x, y, wall_z + 0.28), _flat(color))
		cloth.rotation.x = 0.42
		_box(Vector3(stripe, 0.15, 0.025), Vector3(x, y - 0.2, wall_z + 0.56), _flat(color.darkened(0.08)))
		_box(Vector3(stripe * 0.6, 0.06, 0.025), Vector3(x, y - 0.3, wall_z + 0.56), _flat(color.darkened(0.08)))
	for x: float in [x0, x1]:
		var arm: MeshInstance3D = _box(Vector3(0.04, 0.04, 0.64), Vector3(x, y - 0.03, wall_z + 0.28), _flat(IRON))
		arm.rotation.x = 0.42


# ----------------------------------------------------------------- Detalles

func _balcony(cx: float, y: float, plant: bool) -> void:
	_box(Vector3(1.5, 0.12, 0.46), Vector3(cx, y - 0.06, wall_z + 0.2), _mat("trim"))
	for x: float in [cx - 0.55, cx + 0.55]:
		_box(Vector3(0.12, 0.16, 0.24), Vector3(x, y - 0.2, wall_z + 0.1), _mat("stone"))
	for i: int in 11:
		_box(Vector3(0.03, 0.8, 0.03), Vector3(cx - 0.7 + float(i) * 0.14, y + 0.4, wall_z + 0.4), _flat(IRON))
	_box(Vector3(1.48, 0.06, 0.07), Vector3(cx, y + 0.82, wall_z + 0.4), _flat(IRON))
	if plant:
		_plant("plant_c", Vector3(cx - 0.45, y, wall_z + 0.24), 0.007)
		_plant("plant_b", Vector3(cx + 0.42, y, wall_z + 0.22), 0.0062)


## Planta en maceta (assets/sprites/decor): todas las del juego usan estos tres sprites.
func _plant(sprite_name: String, base: Vector3, pixel: float) -> void:
	_sprite("res://assets/sprites/decor/%s.png" % sprite_name, base, pixel)


## Sprite pixel art iluminado, apoyado en `base`.
func _sprite(path: String, base: Vector3, pixel: float) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = load(path)
	sprite.pixel_size = pixel
	sprite.offset = Vector2(0.0, float(sprite.texture.get_height()) * 0.5)
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.position = base
	_root.add_child(sprite)
	return sprite


func _drainpipe(x: float) -> void:
	var pipe: StandardMaterial3D = _metal(Color("6f7686"))
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.055
	mesh.bottom_radius = 0.055
	mesh.height = 5.4
	mesh.radial_segments = 8
	mesh.material = pipe
	_instance(mesh, Vector3(x, 2.9, wall_z + 0.11))
	for y: float in [0.5, 1.6, 2.7, 3.8, 4.9]:
		_box(Vector3(0.15, 0.05, 0.13), Vector3(x, y, wall_z + 0.09), _flat(IRON))
	_box(Vector3(0.13, 0.12, 0.24), Vector3(x, 0.18, wall_z + 0.16), pipe)


## Farol de pared con luz cálida.
func _lantern(x: float, y: float) -> void:
	_box(Vector3(0.1, 0.18, 0.04), Vector3(x, y, wall_z + 0.02), _flat(IRON))
	_box(Vector3(0.04, 0.04, 0.14), Vector3(x, y + 0.07, wall_z + 0.08), _flat(IRON))
	_box(Vector3(0.14, 0.18, 0.12), Vector3(x, y - 0.06, wall_z + 0.15), _glow(Color("ffd58a"), 2.2))
	_box(Vector3(0.2, 0.05, 0.18), Vector3(x, y + 0.055, wall_z + 0.15), _flat(IRON))
	_box(Vector3(0.1, 0.03, 0.09), Vector3(x, y - 0.165, wall_z + 0.15), _flat(IRON))
	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(x, y - 0.05, wall_z + 0.38)
	light.light_color = Color(1.0, 0.74, 0.44)
	light.light_energy = lantern_energy
	light.omni_range = 2.3
	light.omni_attenuation = 1.3
	_root.add_child(light)


## Timbre electrónico con cámara y anillo azul (sprite). `height` en metros.
func _doorbell(x: float, y: float, height: float = 0.3) -> void:
	var sprite: Sprite3D = _sprite("res://assets/sprites/decor/doorbell.png", Vector3(x, y - height * 0.5, wall_z + 0.03), height / 66.0)
	sprite.shaded = false


func _intercom(x: float, y: float) -> void:
	_doorbell(x, y, 0.42)


## Tendedero con camisetas colgadas de la cuerda (sprites teñidos de rojo, azul y amarillo).
func _laundry(x0: float, x1: float, y: float) -> void:
	_box(Vector3(x1 - x0, 0.012, 0.012), Vector3((x0 + x1) * 0.5, y, wall_z + 0.34), _flat(INK))
	for x: float in [x0, x1]:
		_box(Vector3(0.04, 0.04, 0.36), Vector3(x, y, wall_z + 0.17), _flat(IRON))
	var shirts: Array[String] = ["shirt_red", "shirt_blue", "shirt_yellow"]
	for i: int in 3:
		var x: float = x0 + 0.28 + float(i) * 0.46
		var shirt: Sprite3D = _sprite("res://assets/sprites/decor/%s.png" % shirts[i], Vector3(x, y - 0.015, wall_z + 0.34), 0.0072)
		shirt.offset = Vector2(0.0, -float(shirt.texture.get_height()) * 0.5)
		shirt.rotation_degrees.z = [3.0, -2.0, 2.5][i]


func _ivy(base: Vector3, clumps: int) -> void:
	for i: int in clumps:
		var offset: Vector3 = Vector3(sin(float(i) * 2.3) * 0.28, float(i) * 0.24, 0.07 + float(i % 3) * 0.008)
		_quad("ivy", Vector2(0.7, 0.52) * (1.0 - float(i) * 0.05), base + offset)


## Tapas de alcantarilla, rejillas, hojas secas y paso de cebra junto a la parada.
func _street_details() -> void:
	for p: Vector2 in [Vector2(-6.0, -0.4), Vector2(3.9, -1.2), Vector2(11.2, -0.3)]:
		_floor_decal("manhole", Vector2(0.62, 0.62), Vector3(p.x, 0.014, p.y), 0.0)
	var leaves: Array[Vector2] = [Vector2(-11.0, -0.2), Vector2(-3.8, -0.1), Vector2(-3.2, -0.7), Vector2(3.3, -0.15),
			Vector2(2.6, -0.8), Vector2(-9.3, -2.7), Vector2(2.9, -2.72), Vector2(10.4, -2.68), Vector2(-0.9, -0.1)]
	for i: int in leaves.size():
		_floor_decal("dry_leaves", Vector2(0.8, 0.8), Vector3(leaves[i].x, 0.016 + float(i) * 0.0004, leaves[i].y), float(i) * 1.7)
	for x: float in [-7.4, 1.0, 7.8]:
		_box(Vector3(0.5, 0.02, 0.22), Vector3(x, -0.115, 0.76), _flat(INK))
		for k: int in 5:
			_box(Vector3(0.04, 0.024, 0.2), Vector3(x - 0.18 + float(k) * 0.09, -0.113, 0.76), _metal(Color("6f7686")))
	for i: int in 7:
		_box(Vector3(0.42, 0.012, 3.4), Vector3(11.4 + float(i) * 0.72, -0.122, 2.9), _flat(Color("e8e4d6")))


# ------------------------------------------------------------------- Ayudas

func _box(size: Vector3, pos: Vector3, material: Material, width_override: float = 0.0) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(width_override if width_override > 0.0 else size.x, size.y, size.z)
	mesh.material = material
	return _instance(mesh, pos)


func _instance(mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	_root.add_child(node)
	return node


func _quad(texture: String, size: Vector2, pos: Vector3, roll_degrees: float = 0.0) -> void:
	var key: String = "cut:" + texture
	if not _materials.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load(TEX + texture + ".png")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.roughness = 0.9
		_materials[key] = m
	_quad_mat(_materials[key], size, pos).rotation_degrees.z = roll_degrees


func _quad_mat(material: Material, size: Vector2, pos: Vector3) -> MeshInstance3D:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = size
	mesh.material = material
	var node: MeshInstance3D = _instance(mesh, pos)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _floor_decal(texture: String, size: Vector2, pos: Vector3, yaw: float) -> void:
	_quad(texture, size, pos)
	var node: MeshInstance3D = _root.get_child(_root.get_child_count() - 1) as MeshInstance3D
	node.rotation = Vector3(-PI * 0.5, yaw, 0.0)


## Material con textura en coordenadas de mundo (32 px/m) y relieve si hay mapa de normales.
func _mat(texture: String, tint: Color = Color.WHITE, glow: float = 0.0) -> StandardMaterial3D:
	var key: String = "tex:%s:%s:%s" % [texture, tint.to_html(), glow]
	if _materials.has(key):
		return _materials[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = load(TEX + texture + ".png")
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.85
	if texture.begins_with("glass"):
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = glow
	else:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.25, 0.25, 0.25)
		if ResourceLoader.exists(TEX + texture + "_n.png"):
			m.normal_enabled = true
			m.normal_texture = load(TEX + texture + "_n.png")
			m.normal_scale = 1.2
	_materials[key] = m
	return m


## Interior iluminado visto a través de una ventana.
func _lit(texture: String) -> StandardMaterial3D:
	var key: String = "lit:" + texture
	if not _materials.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load(TEX + texture + ".png")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = m
	return _materials[key]


func _flat(color: Color) -> StandardMaterial3D:
	var key: String = "flat:" + color.to_html()
	if not _materials.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.8
		_materials[key] = m
	return _materials[key]


func _metal(color: Color) -> StandardMaterial3D:
	var key: String = "metal:" + color.to_html()
	if not _materials.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = 0.55
		m.roughness = 0.35
		_materials[key] = m
	return _materials[key]


func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _additive(color: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _rebuild_if_ready() -> void:
	if is_node_ready():
		rebuild()
