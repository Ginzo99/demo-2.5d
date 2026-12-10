@tool
class_name ClassroomBuilder
extends Node3D
## Aula de matemáticas generada por código: estructura, ventanales (el sol entra por los huecos),
## mobiliario, decoración, haces de luz, polvo en suspensión, ventilador y reloj.
## La pizarra está al fondo (-Z); la cámara mira desde la parte trasera. Lo generado no se guarda.

const GENERATED_NAME: String = "_Generated"
const TEX: String = "res://assets/textures/classroom/"
const SCHOOL_TEX: String = "res://assets/textures/school/"
const SPRITES: String = "res://assets/sprites/classroom/"
const MODELS: String = "res://assets/models/props/classroom/"
## La misma librería que en casa de Evan.
const HOUSE_BOOKSHELF: String = "res://assets/models/props/bookshelf.res"
const SPRITE_PIXEL: float = 0.0068
const SPRITE_Y: float = 0.8908
## Separación en Z entre el centro del pupitre y la silla.
const CHAIR_OFFSET: float = 0.5
const WINDOW_BOTTOM: float = 1.0
const WINDOW_TOP: float = 2.9
const WINDOW_WIDTH: float = 1.8

@export var half_width: float = 4.6
@export var z_front: float = -5.5
## Los muros siguen hasta aquí (detrás de la cámara no se ve el borde).
@export var z_back: float = 7.5
## Límite caminable por detrás.
@export var walk_back: float = 3.7
@export var height: float = 3.6
@export_group("Pupitres")
@export var column_x: PackedFloat32Array = PackedFloat32Array([-2.9, -1.0, 1.0, 2.9])
@export var row_z: PackedFloat32Array = PackedFloat32Array([-1.6, 0.2, 2.0])
## Sillas sin alumno ni mochila (índice = fila * columnas + columna): protagonistas y huecos.
@export var empty_seats: PackedInt32Array = PackedInt32Array([1, 2, 5, 6, 9, 10])
@export_group("Luz")
@export var window_z: PackedFloat32Array = PackedFloat32Array([-3.2, -0.6, 2.0])
## Dirección del sol (para los haces; debe coincidir con la luz direccional).
@export var sun_direction: Vector3 = Vector3(0.8, -0.55, 0.12)
@export var fan_speed: float = 1.8
@export_group("Física")
@export var bin_mass: float = 0.8

var board_material: StandardMaterial3D
var students: Array[Node3D] = []
## Sillas por índice de asiento (fila * columnas + columna) y su sitio original.
var chairs: Dictionary = {}
var chair_homes: Dictionary = {}
var _mats: Dictionary[String, StandardMaterial3D] = {}
var _root: Node3D
var _fan: GeometryInstance3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	rebuild()


func _process(delta: float) -> void:
	if _fan != null:
		_fan.rotate_y(delta * fan_speed)


## Posición (a nivel de suelo) de la silla de un pupitre.
func seat_position(column: int, row: int) -> Vector3:
	return Vector3(column_x[column], 0.0, row_z[row] + CHAIR_OFFSET)


func rebuild() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	_mats.clear()
	students.clear()
	chairs.clear()
	chair_homes.clear()
	_rng.seed = 20
	_root = Node3D.new()
	_root.name = GENERATED_NAME
	add_child(_root)
	_shell()
	_windows()
	_front_wall()
	_right_wall()
	_teacher_desk()
	_students()
	_ceiling_details()
	_floor_details()
	_light_shafts()
	_dust()


# ------------------------------------------------------------- Estructura

func _shell() -> void:
	var length: float = z_back - z_front
	var zc: float = (z_back + z_front) * 0.5
	var width: float = half_width * 2.0
	var floor_mat: StandardMaterial3D = _tex(TEX + "floor", 0.5, 0.28, Color(0.93, 0.9, 0.88))
	_box(Vector3(width, 0.2, length), Vector3(0.0, -0.1, zc), floor_mat, true)
	_box(Vector3(width + 0.6, 0.2, length), Vector3(0.0, height + 0.1, zc), _tex(SCHOOL_TEX + "ceiling", 0.8, 0.95), false)
	# Pared frontal y derecha.
	_box(Vector3(width + 0.6, height, 0.3), Vector3(0.0, height * 0.5, z_front - 0.15), _plaster(), true)
	_box(Vector3(0.3, height, length), Vector3(half_width + 0.15, height * 0.5, zc), _plaster(), true)
	# Pared izquierda: antepecho, dintel y machones entre ventanas.
	var x: float = -half_width - 0.15
	_box(Vector3(0.3, WINDOW_BOTTOM, length), Vector3(x, WINDOW_BOTTOM * 0.5, zc), _plaster(), true)
	_box(Vector3(0.3, height - WINDOW_TOP, length), Vector3(x, (height + WINDOW_TOP) * 0.5, zc), _plaster(), false)
	var cursor: float = z_front
	var edges: PackedFloat32Array = PackedFloat32Array()
	for wz: float in window_z:
		edges.append(wz - WINDOW_WIDTH * 0.5)
		edges.append(wz + WINDOW_WIDTH * 0.5)
	edges.append(z_back)
	for i: int in range(0, edges.size(), 2):
		var end: float = edges[i]
		if end > cursor:
			_box(Vector3(0.3, WINDOW_TOP - WINDOW_BOTTOM, end - cursor), Vector3(x, (WINDOW_TOP + WINDOW_BOTTOM) * 0.5, (end + cursor) * 0.5), _plaster(), true)
		if i + 1 < edges.size():
			cursor = edges[i + 1]
	# Zócalo de madera, moldura y rodapié.
	var panel: StandardMaterial3D = _tex(TEX + "wood_panel", 0.7, 0.45)
	var dado: float = 0.92
	_box(Vector3(width, dado, 0.04), Vector3(0.0, dado * 0.5, z_front + 0.02), panel, false)
	_box(Vector3(width, 0.06, 0.07), Vector3(0.0, dado + 0.02, z_front + 0.035), _color(Color("4a2f1e")), false)
	_box(Vector3(width, 0.1, 0.07), Vector3(0.0, 0.05, z_front + 0.035), _color(Color("35231a")), false)
	for side: float in [-1.0, 1.0]:
		var sx: float = side * (half_width - 0.02)
		_box(Vector3(0.04, dado, length), Vector3(sx, dado * 0.5, zc), panel, false)
		_box(Vector3(0.07, 0.06, length), Vector3(side * (half_width - 0.035), dado + 0.02, zc), _color(Color("4a2f1e")), false)
		_box(Vector3(0.07, 0.1, length), Vector3(side * (half_width - 0.035), 0.05, zc), _color(Color("35231a")), false)
		_box(Vector3(0.12, 0.12, length), Vector3(side * (half_width - 0.06), height - 0.06, zc), _color(Color("cfc6a8")), false)
	_box(Vector3(width, 0.12, 0.12), Vector3(0.0, height - 0.06, z_front + 0.06), _color(Color("cfc6a8")), false)
	# Muro invisible trasero.
	_collider(Vector3(width, 3.0, 0.2), Vector3(0.0, 1.5, walk_back + 0.1))


func _windows() -> void:
	var x: float = -half_width
	var turn: float = PI * 0.5
	for i: int in window_z.size():
		var z: float = window_z[i]
		_model("window_frame", Vector3(x - 0.1, WINDOW_BOTTOM, z), turn)
		for side: float in [-1.0, 1.0]:
			_model("curtain", Vector3(x + 0.08, 0.97, z + side * (WINDOW_WIDTH * 0.5 + 0.2)), turn)
		_box(Vector3(0.05, 0.05, WINDOW_WIDTH + 0.65), Vector3(x + 0.11, WINDOW_TOP + 0.17, z), _color(Color("8a6a3a"), 0.4), false)
		_model("radiator", Vector3(x + 0.07, 0.0, z), turn)
		var sill: Vector3 = Vector3(x + 0.05, WINDOW_BOTTOM + 0.03, z + (0.45 if i % 2 == 0 else -0.45))
		_plant("plant_c", sill, 0.0042)
	# Paisaje exterior (no proyecta sombra: el sol lo atraviesa).
	var outside: StandardMaterial3D = StandardMaterial3D.new()
	outside.albedo_texture = load(TEX + "outside.png")
	outside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outside.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	outside.disable_fog = true
	outside.albedo_color = Color(0.9, 0.9, 0.92) # Sin quemarse con el tonemapping.
	outside.uv1_scale = Vector3(2.0, 1.0, 1.0)
	_quad(Vector2(22.4, 4.96), Transform3D(Basis(Vector3.UP, turn), Vector3(x - 2.4, 1.14, -4.0)), outside, false)


# ------------------------------------------------------------- Pared frontal

## Pizarra según la historia: la del examen y, cuando ya está limpia, la lisa.
func board_texture_path() -> String:
	var save: Node = null if Engine.is_editor_hint() else get_node_or_null("/root/SaveManager")
	if save != null:
		if save.get_flag("classroom_tidied", false) == true:
			return TEX + "blackboard_clean.png"
	return TEX + "blackboard.png"


## Descoloca una silla: desplazamiento (m) y giro (rad) respecto a su sitio.
func scatter_chair(index: int, offset: Vector3, yaw: float) -> void:
	var chair: MeshInstance3D = chairs.get(index) as MeshInstance3D
	if chair == null:
		return
	var home: Transform3D = chair_homes[index]
	chair.position = home.origin + offset
	chair.rotation.y = yaw


## Deja el aula sin alumnos (los pupitres y mochilas se quedan).
func hide_students() -> void:
	for student: Node3D in students:
		student.hide()


## Cambia la textura de la pizarra a la limpia (al terminar el minijuego).
func show_clean_board() -> void:
	if board_material == null:
		return
	var clean: Texture2D = load(TEX + "blackboard_clean.png")
	board_material.albedo_texture = clean
	board_material.emission_texture = clean


func _front_wall() -> void:
	var z: float = z_front + 0.05
	var board: StandardMaterial3D = _flat(board_texture_path(), 0.8)
	board_material = board
	board.emission_enabled = true
	board.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	board.emission = Color.WHITE
	board.emission_texture = board.albedo_texture
	board.emission_energy_multiplier = 0.22
	_quad(Vector2(4.9, 1.9), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.98, z_front + 0.03)), board, false)
	_model("board_frame", Vector3(0.0, 1.98, z_front + 0.02))
	_model("projector_roll", Vector3(0.0, 3.16, z_front + 0.03))
	# El mismo reloj que el del pasillo.
	_picture(SCHOOL_TEX + "clock.png", Vector3(3.1, 2.9, z), 0.0, 0.0085)
	_picture(TEX + "silence.png", Vector3(-3.12, 2.3, z_front + 0.025), 0.0, 0.0066)
	_poster("poster_circle", Vector3(-4.05, 1.95, z_front + 0.025), 0.0)
	_poster("poster_pi", Vector3(3.1, 1.85, z_front + 0.025), 0.0)
	_poster("poster_calm", Vector3(3.95, 1.9, z_front + 0.025), 0.0)


# ------------------------------------------------------------- Pared derecha

func _right_wall() -> void:
	var x: float = half_width
	var turn: float = -PI * 0.5
	var frame: StandardMaterial3D = _color(Color("5c3d26"), 0.5)
	# Puerta del aula.
	var door_z: float = -3.5
	var door: StandardMaterial3D = _flat(TEX + "door.png", 0.6)
	door.emission_enabled = true
	door.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	door.emission = Color.BLACK
	door.emission_texture = load(TEX + "door_lit.png")
	door.emission_energy_multiplier = 1.4
	_quad(Vector2(1.0, 2.2), Transform3D(Basis(Vector3.UP, turn), Vector3(x - 0.05, 1.1, door_z)), door, false)
	_model("door_frame", Vector3(x - 0.1, 0.0, door_z), turn)
	# Dos librerías como la de casa, con globo y trofeo encima.
	for z: float in [-1.72, -0.68]:
		_model_path(HOUSE_BOOKSHELF, Vector3(x - 0.24, 0.0, z), turn)
		_collider(Vector3(0.45, 2.0, 1.0), Vector3(x - 0.24, 1.0, z))
	_ornament("globe", Vector3(x - 0.27, 1.9, -1.78), 0.0078)
	_ornament("trophy", Vector3(x - 0.27, 1.9, -0.62), 0.0072)
	_picture(TEX + "map.png", Vector3(x - 0.04, 1.98, 0.9), turn, 0.0066)
	_box(Vector3(0.06, 0.07, 1.78), Vector3(x - 0.04, 2.57, 0.9), frame, false)
	_box(Vector3(0.06, 0.07, 1.78), Vector3(x - 0.04, 1.39, 0.9), frame, false)
	_picture(TEX + "calendar.png", Vector3(x - 0.04, 2.08, 2.58), turn, 0.0057)


# ------------------------------------------------------------- Mesa del profesor

func _teacher_desk() -> void:
	var p: Vector3 = Vector3(-2.8, 0.0, -3.9)
	_model("teacher_desk", p)
	_collider(Vector3(1.8, 1.0, 0.9), p + Vector3(0.0, 0.5, 0.0))
	_model("chair_teacher", Vector3(p.x + 0.1, 0.0, p.z - 0.72), PI)


# ------------------------------------------------------------- Pupitres y alumnos

func _students() -> void:
	var looks: PackedInt32Array = PackedInt32Array([0, 9, 6, 3, 11, 4, 8, 1, 5, 10, 2, 7])
	var columns: int = column_x.size()
	var used: int = 0
	for row: int in row_z.size():
		for column: int in columns:
			var index: int = row * columns + column
			var desk: Vector3 = Vector3(column_x[column], 0.0, row_z[row])
			_model("desk_%d" % (index % 3), desk)
			var chair: MeshInstance3D = _model("chair", seat_position(column, row))
			chairs[index] = chair
			chair_homes[index] = Transform3D(chair.basis, chair.position)
			_collider(Vector3(0.95, 1.0, 0.92), desk + Vector3(0.0, 0.5, 0.22))
			_desk_items(desk)
			# Sin nadie sentado (incluidos Evan y Daniel) no hay mochila.
			if empty_seats.has(index):
				continue
			var side: float = -1.0 if column % 2 == 0 else 1.0
			_model("backpack_%d" % (used % 6), desk + Vector3(side * 0.6, 0.0, 0.4), side * 0.35)
			_student(SPRITES + "sit_%d.png" % looks[used % looks.size()], seat_position(column, row))
			used += 1


func _student(path: String, pos: Vector3) -> void:
	var sprite: SpriteIdle = SpriteIdle.new()
	sprite.texture = load(path)
	sprite.pixel_size = SPRITE_PIXEL
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	sprite.position = Vector3(pos.x, SPRITE_Y, pos.z)
	sprite.sway_degrees = 0.7
	_root.add_child(sprite)
	students.append(sprite)


## Sobre la mesa: examen, cuaderno, lápiz, goma y a veces una botella.
func _desk_items(pos: Vector3) -> void:
	var top_y: float = 0.753
	var voxel: float = 1.0 / 32.0
	_flat_paper("exam", pos + Vector3(_rng.randf_range(-0.08, 0.08), top_y, 0.04), _rng.randf_range(-0.2, 0.2), 1.0)
	if _rng.randf() < 0.6:
		_flat_paper("notebook", pos + Vector3(-0.29, top_y + 0.002, -0.03), _rng.randf_range(-0.5, 0.5), 0.9)
	_box(Vector3(voxel, voxel * 0.8, voxel * 6.0), pos + Vector3(0.2, top_y + voxel * 0.4, 0.05), _color(Color("f4c23a")), false)
	_box(Vector3(voxel, voxel * 0.85, voxel), pos + Vector3(0.2, top_y + voxel * 0.42, -0.06), _color(Color("e8808a")), false)
	_box(Vector3(voxel * 2.0, voxel, voxel), pos + Vector3(0.31, top_y + voxel * 0.5, 0.13), _color(Color("e8e4dc")), false)
	if _rng.randf() < 0.3:
		var bottle: Color = Color(0.45, 0.75, 0.95) if _rng.randf() < 0.5 else Color(0.9, 0.5, 0.4)
		_box(Vector3(voxel * 2.0, voxel * 5.0, voxel * 2.0), pos + Vector3(0.34, top_y + voxel * 2.5, -0.16), _color(bottle, 0.3), false)
		_box(Vector3(voxel, voxel, voxel), pos + Vector3(0.34, top_y + voxel * 5.5, -0.16), _color(Color("2a303c")), false)


func _flat_paper(texture_name: String, pos: Vector3, yaw: float, size_scale: float) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(0.2, 0.27) * size_scale
	plane.material = _flat(TEX + texture_name + ".png", 0.9)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = plane
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)


# ------------------------------------------------------------- Techo y suelo

func _ceiling_details() -> void:
	for x: float in [-2.4, 2.4]:
		for z: float in [-3.2, 0.9]:
			_model("ceiling_lamp", Vector3(x, height, z))
	# Ventilador de techo.
	var hub: Vector3 = Vector3(0.0, height - 0.28, -1.2)
	_model("fan_motor", hub)
	_fan = _model("fan_blades", hub)
	_fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _floor_details() -> void:
	# Papelera junto a la puerta, bolas de papel y un avión de papel.
	_bin(Vector3(4.15, 0.0, -4.6))
	for p: Vector3 in [Vector3(3.8, 0.0, -4.45), Vector3(-2.0, 0.0, 1.2), Vector3(2.05, 0.0, -0.9), Vector3(-3.8, 0.0, 2.9)]:
		_model("paper_ball", p, _rng.randf_range(0.0, TAU))
	var white: StandardMaterial3D = _color(Color("f4f0e2"), 0.9)
	for side: float in [-1.0, 1.0]:
		var wing: Transform3D = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, side * 0.3), Vector3(1.9, 0.03, 1.5))
		var mesh: PrismMesh = PrismMesh.new()
		mesh.size = Vector3(0.1, 0.26, 0.004)
		mesh.material = white
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = mesh
		mi.transform = wing * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(side * 0.045, 0.0, 0.0))
		_root.add_child(mi)
	# Plantas grandes junto a la mesa del profesor y al fondo del aula.
	_plant("plant_a", Vector3(-4.12, 0.0, -4.95), 0.011)
	_plant("plant_b", Vector3(4.1, 0.0, 2.1), 0.011)
	for p: Vector3 in [Vector3(-4.12, 0.0, -4.95), Vector3(4.1, 0.0, 2.1)]:
		_collider(Vector3(0.7, 1.4, 0.55), p + Vector3(0.0, 0.7, 0.0))


## Papelera con físicas: el Player la empuja al chocar y puede volcarla.
func _bin(pos: Vector3) -> void:
	var body: RigidBody3D = RigidBody3D.new()
	body.name = "Bin"
	body.position = pos
	body.mass = bin_mass
	body.angular_damp = 1.2
	var surface: PhysicsMaterial = PhysicsMaterial.new()
	surface.friction = 0.55
	surface.bounce = 0.15
	body.physics_material_override = surface
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.18
	shape.height = 0.43
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = shape.height * 0.5
	body.add_child(cs)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = load(MODELS + "bin.res")
	body.add_child(mesh)
	_root.add_child(body)


## Adorno dibujado (globo, trofeo): sprite que mira a cámara, apoyado por su base en `base`.
func _ornament(texture_name: String, base: Vector3, texel: float) -> void:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = load(TEX + texture_name + ".png")
	sprite.pixel_size = texel
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	sprite.position = base + Vector3(0.0, sprite.texture.get_height() * texel * 0.5, 0.0)
	_root.add_child(sprite)


## Follaje: planos con hojas recortadas, cruzados en varios ángulos para dar volumen.
## `base` es el punto de la tierra del que nacen los tallos.
## Planta en maceta (assets/sprites/decor): todas las del juego usan estos tres sprites.
func _plant(sprite_name: String, base: Vector3, pixel: float) -> void:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = load("res://assets/sprites/decor/%s.png" % sprite_name)
	sprite.pixel_size = pixel
	sprite.offset = Vector2(0.0, float(sprite.texture.get_height()) * 0.5)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.position = base
	_root.add_child(sprite)


# ------------------------------------------------------------- Luz y atmósfera

func _light_shafts() -> void:
	var dir: Vector3 = sun_direction.normalized()
	var mat: StandardMaterial3D = _unshaded_alpha(SCHOOL_TEX + "light_shaft.png", Color(1.0, 0.86, 0.62, 0.075), true)
	for wz: float in window_z:
		for y: float in [WINDOW_TOP - 0.15, (WINDOW_TOP + WINDOW_BOTTOM) * 0.5, WINDOW_BOTTOM + 0.2]:
			var from: Vector3 = Vector3(-half_width + 0.05, y, wz)
			var length: float = minf(from.y / maxf(-dir.y, 0.05), 5.5)
			var down: Vector3 = dir * length
			var across: Vector3 = Vector3(0.0, 0.0, WINDOW_WIDTH * 1.05)
			var basis_quad: Basis = Basis(across.normalized(), -dir, across.normalized().cross(-dir).normalized())
			_quad(Vector2(across.length(), length), Transform3D(basis_quad, from + down * 0.5), mat, false)


func _dust() -> void:
	var mat: StandardMaterial3D = _unshaded_alpha(TEX + "mote.png", Color(1.0, 0.92, 0.7, 0.75), true)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.032, 0.032)
	quad.material = mat
	var dust: CPUParticles3D = CPUParticles3D.new()
	dust.mesh = quad
	dust.amount = 130
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.8, 1.0, 3.6)
	dust.direction = Vector3(1.0, -0.2, 0.1)
	dust.spread = 60.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.08
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 1.2
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(0.7, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	dust.scale_amount_curve = curve
	dust.position = Vector3(-2.4, 1.5, -0.5)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(dust)


# ------------------------------------------------------------- Primitivas

func _model(model_name: String, pos: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	return _model_path(MODELS + model_name + ".res", pos, yaw)


func _model_path(path: String, pos: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = load(path)
	mi.position = pos
	mi.rotation.y = yaw
	_root.add_child(mi)
	return mi


func _poster(poster_name: String, pos: Vector3, yaw: float) -> void:
	_picture(TEX + poster_name + ".png", pos, yaw, 0.0135)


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


func _box(size: Vector3, pos: Vector3, mat: Material, solid: bool) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	_root.add_child(mi)
	if solid:
		_collider(size, pos)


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

func _plaster() -> StandardMaterial3D:
	return _tex(TEX + "plaster", 0.6, 0.9)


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
