extends SceneTree
## Coloca en BusModel.tscn los sprites del interior: suciedad del suelo, charco, botella, papeles,
## pegatinas y pintada de «badger». Repetible (borra antes el nodo Body/Decor).
## Uso: godot --headless --path . -s res://tools/apply_bus_art.gd

const SCENE: String = "res://scenes/props/BusModel.tscn"
const DIR: String = "res://assets/sprites/bus/"
const PAPER_MAT: String = "res://assets/materials/props/paper_%s.tres"
const ARCH_Z: float = -0.805 ## Cara visible de los pasos de rueda (z = (ZF + 14) / 32).


func _initialize() -> void:
	var root: Node = (load(SCENE) as PackedScene).instantiate()
	var body: Node = root.get_node("Body")
	var old: Node = body.get_node_or_null("Decor")
	if old != null:
		old.free()
	var rear: Node = root.get_node_or_null("Collision/RearBench")
	if rear != null:
		rear.free()
	var decor: Node3D = Node3D.new()
	decor.name = "Decor"
	body.add_child(decor)
	decor.owner = root

	# Suciedad del suelo: cuatro losetas de la textura, giradas/espejadas para que no se repitan.
	var flips: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for i: int in 4:
		var tile: Sprite3D = _sprite(decor, "Dirt%d" % i, "floor_dirt.png", 0.012, Vector3(-3.6 + 2.4 * float(i), 0.012, 0.0), true)
		tile.flip_h = flips[i].x == 1
		tile.flip_v = flips[i].y == 1
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Charco junto a la puerta central y botella tirada en el pasillo.
	_sprite(decor, "Puddle", "puddle.png", 0.0125, Vector3(1.55, 0.016, -0.32), true)
	_blob(decor, "BottleShadow", Vector3(-2.0, 0.014, -0.12), 0.5)
	_sprite(decor, "Bottle", "bottle.png", 0.0068, Vector3(-2.0, 0.0, -0.15), false)
	# Papeles tirados (los mismos de la habitación de Evan).
	var sheets: Array = [
		["math", Vector3(-3.1, 0.2, 0.2), 25.0], ["notes", Vector3(-1.7, -0.3, 0.3), -40.0],
		["exam", Vector3(-0.2, 0.5, -0.5), 70.0], ["notes", Vector3(1.9, 0.15, 0.2), 110.0],
		["math", Vector3(3.0, -0.35, -0.7), -15.0], ["notes", Vector3(3.9, 0.4, 0.5), 55.0],
		["exam", Vector3(0.9, 0.6, 0.4), -75.0],
	]
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = Vector2(0.21, 0.297)
	for i: int in sheets.size():
		var s: Array = sheets[i]
		var m: MeshInstance3D = MeshInstance3D.new()
		m.name = "Paper%d" % i
		m.mesh = mesh
		m.material_override = load(PAPER_MAT % str(s[0])) as Material
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var p: Vector3 = s[1]
		m.position = Vector3(p.x, 0.018 + 0.001 * float(i), p.y)
		m.rotation_degrees.y = float(s[2])
		decor.add_child(m)
		m.owner = root
	# Pegatinas y pintada en los pasos de rueda (caras que miran a la cámara).
	_sprite(decor, "StickerHeart", "sticker_heart.png", 0.0085, Vector3(-3.42, 0.55, ARCH_Z), false, true)
	_sprite(decor, "StickerSmile", "sticker_smile.png", 0.0085, Vector3(-2.95, 0.4, ARCH_Z), false, true)
	_sprite(decor, "GraffitiBadger", "graffiti_badger.png", 0.012, Vector3(3.13, 0.42, ARCH_Z), false, true)

	# Pasajeros nuevos: chico de gafas (antes la rubia), chico moreno (el del fondo) y la pelirroja de pie.
	var pas: Node = body.get_node("Passengers")
	var old_red: Node = pas.get_node_or_null("Redhead")
	if old_red != null:
		old_red.free()
	_swap(pas.get_node("Hugo") as Sprite3D, "bus_sit_glasses.png", 1.2, 0.70)
	pas.get_node("Hugo").position.z = -0.68
	pas.get_node("Hugo").position.x = 2.2
	_swap(pas.get_node("Leo") as Sprite3D, "bus_sit_purple.png", 1.3, 0.65)
	pas.get_node("Leo").set("drowsy", false) # Jade ya no duerme: saluda.
	_swap(pas.get_node("Ivan") as Sprite3D, "bus_sit_brown.png", 1.28, 0.66)
	var red: Sprite3D = Sprite3D.new()
	red.name = "Redhead"
	pas.add_child(red)
	red.owner = root
	_swap(red, "bus_stand_redhead.png", 1.58, 0.79)
	red.position.x = -3.0
	red.position.z = 0.6
	red.set_script(load("res://scripts/SpriteIdle.gd"))

	# Todos los pasajeros (menos la pelirroja) un 10 % más grandes, con los pies en el mismo sitio.
	_grow(pas.get_node("Leo") as Sprite3D, -1.0, 0.0)
	_grow(pas.get_node("Hugo") as Sprite3D, -1.0, 0.0)
	_grow(pas.get_node("Ivan") as Sprite3D, -1.0, 0.0)
	_grow(pas.get_node("Marcos") as Sprite3D, 0.00747, 0.661)
	_grow(pas.get_node("Ruben") as Sprite3D, 0.0068, 0.8908)

	var packed: PackedScene = PackedScene.new()
	print("pack -> ", error_string(packed.pack(root)))
	print("save -> ", error_string(ResourceSaver.save(packed, SCENE)))
	quit()


## Sprite3D pixel-art. flat = tumbado en el suelo; wall = pegado en vertical (centrado); si no, de pie con la base en y.
func _sprite(parent: Node3D, node_name: String, file: String, pixel: float, pos: Vector3, flat: bool, wall: bool = false) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.name = node_name
	s.texture = load(DIR + file) as Texture2D
	s.pixel_size = pixel
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.position = pos
	if flat:
		s.rotation_degrees.x = -90.0
	elif not wall:
		s.offset = Vector2(0.0, float(s.texture.get_height()) * 0.5)
	parent.add_child(s)
	s.owner = parent.owner if parent.owner != null else parent
	return s


func _blob(parent: Node3D, node_name: String, pos: Vector3, width: float) -> void:
	var s: Sprite3D = _sprite(parent, node_name, "../decor/blob_shadow.png", 1.0, pos, true)
	s.pixel_size = width / float(s.texture.get_width())
	s.shaded = false
	s.transparent = true
	s.modulate = Color(1, 1, 1, 0.7)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Cambia la textura de un pasajero conservando su x/z: `height` (m) de alto y centro a `centre_y`.
func _swap(s: Sprite3D, file: String, height: float, centre_y: float) -> void:
	s.texture = load("res://assets/sprites/kids/" + file) as Texture2D
	s.pixel_size = height / float(s.texture.get_height())
	s.position.y = centre_y
	s.shaded = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST


const GROWTH: float = 1.1


## Agranda el sprite conservando la posición de los pies. Con base_pixel < 0 usa el tamaño y la altura actuales.
func _grow(s: Sprite3D, base_pixel: float, base_y: float) -> void:
	var px: float = s.pixel_size if base_pixel < 0.0 else base_pixel
	var y: float = s.position.y if base_pixel < 0.0 else base_y
	var h: float = float(s.texture.get_height()) * px
	s.pixel_size = px * GROWTH
	s.position.y = y + (GROWTH - 1.0) * h * 0.5
