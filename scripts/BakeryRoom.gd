@tool
class_name BakeryRoom
extends BakeryBuilder
## Panadería modelada en Blender (bakery_*.res): estructura (paso A: suelo, techo con vigas, paredes
## con friso, escaparate, puerta) y mobiliario (paso B). Solo sustituye mallas visuales;
## las colisiones, la calle, el cristal de la puerta, plantas, comida, lámparas y el resto del
## mobiliario siguen saliendo de BakeryBuilder con los mismos valores.

const MODELS: String = "res://assets/models/"


func _structure(piece: String) -> void:
	_prop(piece, Vector3.ZERO)


## Pieza de bakery_*.res con el pivote en su base (o en su anclaje de pared/mostrador).
func _prop(piece: String, pos: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = load(MODELS + piece + ".res")
	mi.position = pos
	mi.rotation.y = yaw
	_root.add_child(mi)
	return mi


# ------------------------------------------------------------- Paso B: mobiliario
# Copias de los métodos de BakeryBuilder con las mismas colisiones, sprites y llamadas a _rng
# (para que el pan y la bollería salgan igual); solo cambian las cajas por los modelos.

func _back_wall() -> void:
	var z: float = z_front + 0.02
	var x0: float = -3.55
	var x1: float = 0.85
	var shelf_d: float = 0.42
	var sz: float = z + shelf_d * 0.5
	_prop("bakery_estanteria", Vector3((x0 + x1) * 0.5, 0.0, z))
	for y: float in [0.55, 1.05, 1.5, 1.95]:
		if y < 0.6:
			continue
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
	_picture(TEX + "menu_board.png", Vector3(1.75, 1.95, z + 0.01), 0.0, 0.0125)
	_prop("bakery_balda", Vector3(1.75, 1.325, z))
	for i: int in 3:
		_sprite(DECOR + ["jar_red", "jar_orange", "jar_blue"][i] + ".png", Vector3(1.4 + i * 0.35, 1.325, z + 0.12), 0.0, 0.0055, 0.0)
	_bakehouse_door(Vector3(2.95, 0.0, z))
	_picture(TEX + "photo.png", Vector3(-1.3, 2.83, z + 0.01), 0.0, 0.0105)
	_picture(SCHOOL_TEX + "clock.png", Vector3(1.75, 2.85, z + 0.01), 0.0, 0.0065)
	for i: int in 3:
		var cx: float = -2.6 + i * 2.6
		_picture(TEX + "bunting.png", Vector3(cx, 2.98 - (i % 2) * 0.05, z + 0.03 + i * 0.002), 0.0, 0.0165)


func _bakehouse_door(base: Vector3) -> void:
	_prop("bakery_puerta_obrador", base)
	for p: Vector3 in [Vector3(-0.85, 0.2, 0.3), Vector3(-0.85, 0.55, 0.28), Vector3(0.75, 0.2, 0.32)]:
		_prop("bakery_saco", base + p - Vector3(0.0, 0.18, 0.0), _rng.randf_range(-0.15, 0.15))


func _counter() -> void:
	var z: float = counter_z
	var d: float = counter_depth
	var cx0: float = counter_x_from
	var cx1: float = case_x_to
	var cw: float = cx1 - cx0
	var cc: float = (cx0 + cx1) * 0.5
	_prop("bakery_vitrina", Vector3(cc, 0.0, z))
	var lower: Array[String] = ["croissant", "palmera", "croissant", "cookie", "palmera", "croissant", "cookie", "palmera", "croissant"]
	var upper: Array[String] = ["cupcake_pink", "donut_pink", "muffin", "cupcake_mint", "donut_choc", "macarons", "cupcake_lilac", "donut_lilac", "muffin"]
	for i: int in lower.size():
		var t: float = (float(i) + 0.5) / float(lower.size())
		_food(lower[i], Vector3(lerpf(cx0 + 0.1, cx1 - 0.1, t) + _rng.randf_range(-0.03, 0.03), 0.47, z + (0.05 if i % 2 == 0 else -0.08)), 0.0, 1.0)
	for i: int in upper.size():
		var t: float = (float(i) + 0.5) / float(upper.size())
		_food(upper[i], Vector3(lerpf(cx0 + 0.1, cx1 - 0.1, t) + _rng.randf_range(-0.03, 0.03), 0.81, z + (0.02 if i % 2 == 0 else -0.1)), 0.0, 1.0)
	_collider(Vector3(cw, 1.2, d), Vector3(cc, 0.6, z))
	var wx0: float = cx1
	var wx1: float = counter_x_to
	var ww: float = wx1 - wx0
	var wc: float = (wx0 + wx1) * 0.5
	_prop("bakery_mostrador", Vector3(wc, 0.0, z))
	_collider(Vector3(ww, 1.1, d), Vector3(wc, 0.55, z))
	var gate_x0: float = wx1
	var gate_x1: float = half_width
	_prop("bakery_portezuela", Vector3((gate_x0 + gate_x1) * 0.5, 0.0, z + 0.2))
	_collider(Vector3(gate_x1 - gate_x0, 1.2, 0.2), Vector3((gate_x0 + gate_x1) * 0.5, 0.6, z + 0.2))
	var top: float = 1.03
	_food("cake", Vector3(wx0 + 0.45, top, z + 0.05), 0.0, 1.0)
	var dome: MeshInstance3D = _prop("bakery_campana", Vector3(wx0 + 0.45, top, z + 0.05))
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Teclado y cajón hacia la panadera (detrás del mostrador); el visor pequeño mira al cliente.
	_prop("bakery_caja_registradora", Vector3(wx0 + 1.85, top, z - 0.05), PI)
	_prop("bakery_timbre", Vector3(wx0 + 1.4, top, z + 0.2))
	for i: int in 3:
		_rng.randf_range(-0.2, 0.2) # Giro de cada bolsa: ya va en el modelo.
	_prop("bakery_bolsas", Vector3(wx1 - 0.27, top, z - 0.1))
	_plant("plant_c", Vector3(wx1 - 0.08, top, z + 0.12), 0.0038)
	_prop("bakery_bote_propinas", Vector3(wx0 + 1.1, top, z + 0.18))


func _customer_area() -> void:
	var basket: Vector3 = Vector3(-3.35, 0.0, -0.55)
	_prop("bakery_cesto", basket)
	var tilts: Array[float] = [-18.0, 10.0, -4.0, 22.0, -26.0]
	for i: int in tilts.size():
		var off: Vector3 = Vector3(-0.12 + i * 0.06, 0.0, -0.1 + (i % 2) * 0.06)
		_sprite(DECOR + "bread_1.png", basket + off + Vector3(0.0, 0.5, 0.0), 0.0, FOOD_PIXEL * 1.3, 45.0 + tilts[i])
	_collider(Vector3(0.6, 1.0, 0.6), basket + Vector3(0.0, 0.5, 0.0))
	var stand: Vector3 = Vector3(-3.3, 0.0, 0.45)
	_prop("bakery_expositor", stand)
	_sprite(SPR + "basket.png", stand + Vector3(0.0, 0.75, 0.12), 0.0, FOOD_PIXEL * 1.1, 0.0)
	for i: int in 4:
		_sprite(DECOR + ["bread_6", "bread_0", "bread_6", "bread_5"][i] + ".png", stand + Vector3(-0.18 + i * 0.12, 0.76, 0.05 - (i % 2) * 0.08), 0.0, FOOD_PIXEL * 0.8, 0.0)
	for i: int in 3:
		_sprite(DECOR + "bread_%d.png" % [2, 4, 3][i], stand + Vector3(-0.15 + i * 0.15, 0.28, 0.0), 0.0, FOOD_PIXEL * 0.85, 0.0)
	_collider(Vector3(0.65, 1.0, 0.75), stand + Vector3(0.0, 0.5, 0.0))
	var table: Vector3 = Vector3(-2.75, 0.0, 1.65)
	_prop("bakery_mesa", table)
	_food("cupcake_mint", table + Vector3(-0.1, 0.76, 0.05), 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		_chair(table + Vector3(side * 0.62, 0.0, 0.0), side)
	_collider(Vector3(1.9, 1.0, 0.8), table + Vector3(0.0, 0.5, 0.0))
	_plant("plant_a", Vector3(-3.55, 0.0, 2.15), 0.0105)


## Silla bistró con el respaldo hacia fuera de la mesa (el modelo lo tiene hacia +x).
func _chair(base: Vector3, side: float) -> void:
	_prop("bakery_silla", base, 0.0 if side > 0.0 else PI)


func _shell() -> void:
	for piece: String in ["bakery_suelo", "bakery_techo", "bakery_paredes"]:
		_structure(piece)
	var length: float = z_back - z_front
	var zc: float = (z_back + z_front) * 0.5
	var width: float = half_width * 2.0
	# Mismas colisiones que BakeryBuilder._shell().
	_collider(Vector3(width, 0.2, length), Vector3(0.0, -0.1, zc))
	_collider(Vector3(width + 0.6, height, 0.3), Vector3(0.0, height * 0.5, z_front - 0.15))
	var x: float = half_width + 0.15
	var d0: float = door_z - door_width * 0.5
	var d1: float = door_z + door_width * 0.5
	_collider(Vector3(0.3, height, d0 - z_front), Vector3(x, height * 0.5, (z_front + d0) * 0.5))
	_collider(Vector3(0.3, height, z_back - d1), Vector3(x, height * 0.5, (d1 + z_back) * 0.5))
	x = -half_width - 0.15
	_collider(Vector3(0.3, WINDOW_BOTTOM, length), Vector3(x, WINDOW_BOTTOM * 0.5, zc))
	var mid: float = (WINDOW_TOP + WINDOW_BOTTOM) * 0.5
	var band: float = WINDOW_TOP - WINDOW_BOTTOM
	_collider(Vector3(0.3, band, window_z_from - z_front), Vector3(x, mid, (z_front + window_z_from) * 0.5))
	_collider(Vector3(0.3, band, z_back - window_z_to), Vector3(x, mid, (window_z_to + z_back) * 0.5))
	_collider(Vector3(width, 3.0, 0.2), Vector3(0.0, 1.5, walk_back + 0.1))


func _shop_window() -> void:
	_structure("bakery_escaparate")
	var x: float = -half_width
	var turn: float = PI * 0.5
	var length: float = window_z_to - window_z_from
	var zc: float = (window_z_from + window_z_to) * 0.5
	_plant("plant_c", Vector3(x + 0.14, WINDOW_BOTTOM + 0.045, window_z_from + 0.35), 0.0042)
	_plant("plant_c", Vector3(x + 0.14, WINDOW_BOTTOM + 0.045, window_z_to - 0.4), 0.0042)
	_food("cake", Vector3(x + 0.16, WINDOW_BOTTOM + 0.045, zc - 0.25), turn, 1.0)
	_food("macarons", Vector3(x + 0.16, WINDOW_BOTTOM + 0.045, zc + 0.45), turn, 1.0)
	var outside: StandardMaterial3D = StandardMaterial3D.new()
	outside.albedo_texture = load(TEX + "outside.png")
	outside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outside.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	outside.disable_fog = true
	outside.albedo_color = Color(0.96, 0.95, 0.92) # Luz de mediodía, neutra y suave.
	outside.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Centrado para que por el escaparate se vea la fachada de enfrente (balcones y copas), no el hueco entre bloques.
	_quad(Vector2(14.0, 7.5), Transform3D(Basis(Vector3.UP, turn), Vector3(x - 1.2, 1.75, zc + 1.0)), outside, false)
	_strip(TEX + "valance.png", Vector3(x - 0.35, WINDOW_TOP - 0.08, zc), turn, length + 0.6, 0.28)


func _street_door() -> void:
	_structure("bakery_puerta")
	var x: float = half_width
	var turn: float = -PI * 0.5
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = load(TEX + "door_glass.png")
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_quad(Vector2(door_width - 0.12, 1.32), Transform3D(Basis(Vector3.UP, turn), Vector3(x + 0.04, 1.54, door_z)), glass, false)
	_prop("bakery_campanilla", Vector3(x - 0.1, 2.32, door_z - door_width * 0.5 + 0.12))
	_prop("bakery_felpudo", Vector3(x - 0.6, 0.0, door_z))
	_plant("plant_b", Vector3(x - 0.35, 0.0, door_z + door_width * 0.5 + 0.45), 0.0105)
	_collider(Vector3(0.6, 1.4, 0.5), Vector3(x - 0.35, 0.7, door_z + door_width * 0.5 + 0.45))
	# La puerta está cerrada: tapa el hueco del muro (se sale con la acción de la puerta, no andando).
	_collider(Vector3(0.3, height, door_width + 0.1), Vector3(x + 0.15, height * 0.5, door_z))


## Haces del escaparate más tenues y neutros (luz de mediodía); misma geometría que BakeryBuilder.
func _light_shafts() -> void:
	var dir: Vector3 = sun_direction.normalized()
	var mat: StandardMaterial3D = _unshaded_alpha(SCHOOL_TEX + "light_shaft.png", Color(1.0, 0.96, 0.88, 0.05), true)
	var length_z: float = window_z_to - window_z_from
	var zc: float = (window_z_from + window_z_to) * 0.5
	for y: float in [WINDOW_TOP - 0.15, (WINDOW_TOP + WINDOW_BOTTOM) * 0.5, WINDOW_BOTTOM + 0.2]:
		var from: Vector3 = Vector3(-half_width + 0.05, y, zc)
		var length: float = minf(from.y / maxf(-dir.y, 0.05), 5.0)
		var down: Vector3 = dir * length
		var across: Vector3 = Vector3(0.0, 0.0, length_z * 1.02)
		var basis_quad: Basis = Basis(across.normalized(), -dir, across.normalized().cross(-dir).normalized())
		_quad(Vector2(across.length(), length), Transform3D(basis_quad, from + down * 0.5), mat, false)


func _ceiling() -> void:
	for x: float in [-1.9, -0.4, 1.3, 2.6]:
		var lamp: Sprite3D = _sprite(DECOR + "pendant_lamp.png", Vector3(x, 0.0, counter_z + 0.05), 0.0, 0.0085, 0.0)
		lamp.offset = Vector2(0.0, -float(lamp.texture.get_height()) * 0.5)
		lamp.position.y = height
		lamp.shaded = false
		lamp.modulate = Color(1.0, 0.92, 0.86)
