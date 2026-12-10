extends SceneTree
## Pone en las escenas los sprites nuevos del usuario (lámparas, cesto, patito, mando, taza, palomitas)
## y la pantalla de juego de la tele del cuarto. Se puede repetir: reemplaza los nodos que ya creó.
## Uso: godot --headless --path . -s res://tools/apply_new_art.gd

const DECOR: String = "res://assets/sprites/decor/"
const SCREEN_SRC: String = "res://assets/materials/props/screen_news.tres"
const SCREEN_OUT: String = "res://assets/materials/props/screen_gta.tres"
const GTA_TEX: String = "res://assets/textures/bedroom/tv_gta.png"


func _initialize() -> void:
	_bedroom()
	_hallway()
	_livingroom()
	_bathroom()
	_street("res://scenes/levels/street.tscn", true)
	_street("res://scenes/levels/school_street.tscn", false)
	quit()


func _open(path: String) -> Node:
	return (load(path) as PackedScene).instantiate()


func _save(root: Node, path: String) -> void:
	var packed: PackedScene = PackedScene.new()
	print(path, " pack=", error_string(packed.pack(root)), " save=", error_string(ResourceSaver.save(packed, path)))
	root.free()


func _drop(parent: Node, node_name: String) -> void:
	var old: Node = parent.get_node_or_null(node_name)
	if old != null:
		parent.remove_child(old)
		old.free()


## Sprite de pie con el origen en la base. `flat`: tumbado sobre la superficie.
func _sprite(root: Node, parent: Node, node_name: String, file: String, pixel_size: float, pos: Vector3,
		shaded: bool = true, flat: bool = false, shadow: bool = true) -> Sprite3D:
	_drop(parent, node_name)
	var s: Sprite3D = Sprite3D.new()
	s.name = node_name
	var tex: Texture2D = load(DECOR + file) as Texture2D
	s.texture = tex
	s.pixel_size = pixel_size
	s.shaded = shaded
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if flat:
		s.rotation_degrees.x = -90.0
	else:
		s.offset = Vector2(0.0, tex.get_height() * 0.5)
	parent.add_child(s)
	s.owner = root
	s.position = pos
	return s


## Sombra de contacto blanda para que los objetos pequeños se asienten en la superficie.
func _blob(root: Node, parent: Node, node_name: String, pos: Vector3, pixel_size: float) -> void:
	_drop(parent, node_name)
	var s: Sprite3D = Sprite3D.new()
	s.name = node_name
	s.texture = load(DECOR + "blob_shadow.png") as Texture2D
	s.pixel_size = pixel_size
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.rotation_degrees.x = -90.0
	parent.add_child(s)
	s.owner = root
	s.position = pos


func _bedroom() -> void:
	var path: String = "res://scenes/levels/bedroom.tscn"
	var root: Node = _open(path)
	# Lámpara de pie: sprite con su luz cálida (la OmniLight ya existente) a la altura de la pantalla.
	var lamp: Node3D = root.get_node("Props/FloorLamp")
	_drop(lamp, "Model")
	_sprite(root, lamp, "Art", "floor_lamp.png", 0.016, Vector3.ZERO, false, false, false)
	(lamp.get_node("LampLight") as Node3D).position = Vector3(0.0, 1.32, 0.12)
	# Pantalla de la tele: parodia de GTA.
	var tv: Node3D = root.get_node("Props/Console")
	_drop(tv, "GameScreen")
	var mat: ShaderMaterial = (load(SCREEN_SRC) as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter("image", load(GTA_TEX))
	mat.set_shader_parameter("emission_energy", 1.1)
	print("screen_gta -> ", error_string(ResourceSaver.save(mat, SCREEN_OUT)))
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.8125, 0.46875)
	var screen: MeshInstance3D = MeshInstance3D.new()
	screen.name = "GameScreen"
	screen.mesh = quad
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.material_override = load(SCREEN_OUT) as Material
	tv.add_child(screen)
	screen.owner = root
	screen.position = Vector3(0.0, 0.797, 0.036)
	_save(root, path)


func _hallway() -> void:
	var path: String = "res://scenes/levels/hallway.tscn"
	var root: Node = _open(path)
	var side: Node3D = root.get_node("Furniture/Sideboard")
	_sprite(root, side, "TableLamp", "table_lamp.png", 0.01, Vector3(-0.375, 0.845, -0.03), false, false, false)
	var glow: OmniLight3D = side.get_node("LampGlow") as OmniLight3D
	glow.position = Vector3(-0.375, 1.12, 0.12)
	glow.light_energy = 1.0
	glow.omni_range = 2.2
	var basket: Node3D = root.get_node("Furniture/Basket")
	_drop(basket, "Model")
	var rack: Node3D = root.get_node("Furniture/ShoeRack")
	# Zapatos de pie en las baldas, sin sombreado para que se lean dentro del hueco (el mismo dibujo teñido de cada color).
	_sprite(root, rack, "ShoesBlack", "shoes_black.png", 0.0026, Vector3(-0.19, 0.036, 0.05), false, false, false)
	_sprite(root, rack, "ShoesWhite", "shoes_white.png", 0.0026, Vector3(0.19, 0.036, 0.05), false, false, false)
	_sprite(root, rack, "ShoesRed", "shoes_red.png", 0.0026, Vector3(-0.19, 0.254, 0.05), false, false, false)
	_sprite(root, rack, "ShoesSlipper", "shoes_slipper.png", 0.0026, Vector3(0.19, 0.254, 0.05), false, false, false)
	var art: Sprite3D = _sprite(root, basket, "Art", "laundry_basket.png", 0.0075, Vector3.ZERO)
	art.rotation_degrees.y = -14.0
	(root.get_node("Pictures/Cat") as Node3D).set("texel_size", 0.0045)
	(root.get_node("Pictures/BathroomSign") as Node3D).set("texel_size", 0.0038)
	_save(root, path)


func _livingroom() -> void:
	var path: String = "res://scenes/levels/livingroom.tscn"
	var root: Node = _open(path)
	var lamp: Node3D = root.get_node("Living/FloorLamp")
	_drop(lamp, "Model")
	_sprite(root, lamp, "Art", "floor_lamp.png", 0.016, Vector3.ZERO, false, false, false)
	(lamp.get_node("LampLight") as Node3D).position = Vector3(0.0, 1.32, 0.12)
	var table: Node3D = root.get_node("Living/CoffeeTable")
	var top: float = 0.406
	_sprite(root, table, "Popcorn", "popcorn_bowl.png", 0.0055, Vector3(-0.1, top - 0.026, 0.08))
	_blob(root, table, "PopcornShadow", Vector3(-0.1, top + 0.001, 0.08), 0.007)
	_blob(root, table, "MugShadow", Vector3(0.38, top + 0.001, -0.14), 0.0045)
	_sprite(root, table, "Mug", "coffee_mug.png", 0.0036, Vector3(0.38, top, -0.14))
	_sprite(root, table, "Remote", "tv_remote.png", 0.0045, Vector3(-0.38, top + 0.004, 0.12), true, true)
	# Mantel de cuadros sobre la mesa del comedor.
	var dining: Node3D = root.get_node("Kitchen/DiningTable")
	_sprite(root, dining, "Tablecloth", "tablecloth.png", 0.02, Vector3(0.0, 0.752, 0.0), true, true, false)
	# Botes de la encimera.
	var counter: Node3D = root.get_node("Kitchen/Counter")
	var jar_top: float = 29.0 / 32.0
	_sprite(root, counter, "JarBlue", "jar_blue.png", 0.0055, Vector3(35.0 / 32.0, jar_top, 4.0 / 32.0))
	_sprite(root, counter, "JarOrange", "jar_orange.png", 0.0055, Vector3(40.0 / 32.0, jar_top, 4.0 / 32.0))
	_sprite(root, counter, "JarRed", "jar_red.png", 0.0055, Vector3(45.0 / 32.0, jar_top, 4.0 / 32.0))
	# Calendario de pared: se puede examinar con su dibujo a pantalla completa.
	var cal: Node3D = root.get_node("Kitchen/Calendar")
	cal.set("texel_size", 0.0052)
	var cal_area: Node = root.get_node("Inspectables/Calendar")
	cal_area.set("inspect_image", load("res://assets/textures/livingroom/calendar_view.png"))
	# Lámpara de techo sobre la mesa: sprite con cable (la luz cálida PendantLight ya existe).
	var kitchen: Node3D = root.get_node("Kitchen")
	_drop(kitchen, "PendantLamp")
	_sprite(root, kitchen, "PendantArt", "pendant_lamp.png", 0.01, Vector3(-4.5, 2.0, 0.4), false, false, false)
	var pl: OmniLight3D = root.get_node("Lights/PendantLight") as OmniLight3D
	pl.light_energy = 1.3
	pl.position = Vector3(-4.5, 1.9, 0.4)
	# Carta de Churrosaur, más pequeña.
	root.get_node("CardCollectible").set("world_width", 0.2)
	_save(root, path)


func _bathroom() -> void:
	var path: String = "res://scenes/levels/bathroom.tscn"
	var root: Node = _open(path)
	var duck: Sprite3D = _sprite(root, root.get_node("Furniture"), "RubberDuck", "rubber_duck.png", 0.009, Vector3(1.78, 0.5625, -0.22), false)
	duck.modulate = Color(0.74, 0.74, 0.7)
	_save(root, path)


const LAMP_SCENE: String = "res://scenes/props/StreetLamp.tscn"
const LAMP_HEIGHT: float = 3.8
const LAMP_PIXEL: float = LAMP_HEIGHT / 222.0
## Posición de la cabeza de la farola respecto al poste (m): el brazo va hacia +x.
const LAMP_HEAD: Vector3 = Vector3(0.67, 3.62, 0.45)


## Farola reutilizable: poste con brazo y colisión. La luz cálida la pone cada calle (OmniLight en `Lights`).
func _lamp_scene() -> void:
	DirAccess.make_dir_recursive_absolute("res://scenes/props")
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "StreetLamp"
	var art: Sprite3D = Sprite3D.new()
	art.name = "Art"
	var tex: Texture2D = load(DECOR + "street_lamp.png") as Texture2D
	art.texture = tex
	art.pixel_size = LAMP_PIXEL
	# El poste está a ~8 px del borde izquierdo: el origen queda en el eje del poste.
	art.offset = Vector2(float(tex.get_width()) * 0.5 - 10.9, float(tex.get_height()) * 0.5)
	art.shaded = false
	art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(art)
	art.owner = body
	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.3, 2.0, 0.3)
	col.shape = shape
	col.position = Vector3(0.0, 1.0, 0.0)
	body.add_child(col)
	col.owner = body
	var packed: PackedScene = PackedScene.new()
	print(LAMP_SCENE, " pack=", error_string(packed.pack(body)), " save=", error_string(ResourceSaver.save(packed, LAMP_SCENE)))
	body.free()


func _street(path: String, with_stop: bool) -> void:
	_lamp_scene()
	var root: Node = _open(path)
	var props: Node3D = root.get_node("Props")
	for lamp_name: String in ["LampA", "LampB"]:
		var old: Node3D = props.get_node(lamp_name) as Node3D
		var at: Transform3D = old.transform
		var idx: int = old.get_index()
		props.remove_child(old)
		old.free()
		var lamp: Node3D = (load(LAMP_SCENE) as PackedScene).instantiate() as Node3D
		lamp.name = lamp_name
		props.add_child(lamp)
		props.move_child(lamp, idx)
		lamp.owner = root
		lamp.transform = at
		var light: Node3D = root.get_node("Lights/LampLight" + lamp_name.right(1)) as Node3D
		light.position = at.origin + LAMP_HEAD
	if with_stop:
		var stop: Node3D = props.get_node("BusStop")
		# Mapa de líneas junto al panel de horarios, sobre el cristal trasero.
		_sprite(root, stop, "BusMap", "bus_map.png", 0.0125, Vector3(-0.78, 0.94, -0.345))
		# Poste con la señal de parada (azul de la marquesina).
		_sprite(root, stop, "BusSign", "bus_sign.png", 0.0125, Vector3(1.55, 0.0, 0.3), false)
	_save(root, path)
