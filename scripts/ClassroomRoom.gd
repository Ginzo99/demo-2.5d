@tool
class_name ClassroomRoom
extends ClassroomBuilder
## Aula con la estructura modelada en Blender (classroom_*.res): suelo, techo, paredes con friso,
## ventanales, marco de puerta y marco de pizarra (paso A), y mobiliario (paso B). Solo sustituye
## mallas visuales; las colisiones, la pizarra interactiva, los pupitres, las sillas y los alumnos
## siguen saliendo de ClassroomBuilder con los mismos valores.

const STRUCTURE: String = "res://assets/models/"
## Mobiliario modelado en Blender (paso B) que sustituye a los modelos vóxel de ClassroomBuilder.
const PROPS: Dictionary[String, String] = {
	"desk_0": "classroom_pupitre_a",
	"desk_1": "classroom_pupitre_b",
	"desk_2": "classroom_pupitre_c",
	"chair": "classroom_silla",
	"chair_teacher": "classroom_silla_profesor",
	"backpack_0": "classroom_mochila_a",
	"backpack_1": "classroom_mochila_b",
	"backpack_2": "classroom_mochila_c",
	"backpack_3": "classroom_mochila_d",
	"backpack_4": "classroom_mochila_e",
	"backpack_5": "classroom_mochila_f",
	"teacher_desk": "classroom_mesa_profesor",
	"curtain": "classroom_cortina",
	"radiator": "classroom_radiador",
	"projector_roll": "classroom_proyector",
	"ceiling_lamp": "classroom_lampara_techo",
	"fan_motor": "classroom_ventilador_motor",
	"fan_blades": "classroom_ventilador_aspas",
	"paper_ball": "classroom_bola_papel",
}
const BOOKSHELF: String = STRUCTURE + "classroom_estanteria.res"
const BIN: String = STRUCTURE + "classroom_papelera.res"


func _model(model_name: String, pos: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	if PROPS.has(model_name):
		return _model_path(STRUCTURE + PROPS[model_name] + ".res", pos, yaw)
	return super(model_name, pos, yaw)


## Igual que ClassroomBuilder._bin() (mismas físicas y forma) con la papelera nueva.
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
	mesh.mesh = load(BIN)
	body.add_child(mesh)
	_root.add_child(body)


func _shell() -> void:
	for piece: String in ["classroom_suelo", "classroom_techo", "classroom_paredes"]:
		_model_path(STRUCTURE + piece + ".res", Vector3.ZERO)
	var length: float = z_back - z_front
	var zc: float = (z_back + z_front) * 0.5
	var width: float = half_width * 2.0
	# Mismas colisiones que ClassroomBuilder._shell().
	_collider(Vector3(width, 0.2, length), Vector3(0.0, -0.1, zc))
	_collider(Vector3(width + 0.6, height, 0.3), Vector3(0.0, height * 0.5, z_front - 0.15))
	_collider(Vector3(0.3, height, length), Vector3(half_width + 0.15, height * 0.5, zc))
	var x: float = -half_width - 0.15
	_collider(Vector3(0.3, WINDOW_BOTTOM, length), Vector3(x, WINDOW_BOTTOM * 0.5, zc))
	var cursor: float = z_front
	var edges: PackedFloat32Array = PackedFloat32Array()
	for wz: float in window_z:
		edges.append(wz - WINDOW_WIDTH * 0.5)
		edges.append(wz + WINDOW_WIDTH * 0.5)
	edges.append(z_back)
	for i: int in range(0, edges.size(), 2):
		var end: float = edges[i]
		if end > cursor:
			_collider(Vector3(0.3, WINDOW_TOP - WINDOW_BOTTOM, end - cursor), Vector3(x, (WINDOW_TOP + WINDOW_BOTTOM) * 0.5, (end + cursor) * 0.5))
		if i + 1 < edges.size():
			cursor = edges[i + 1]
	_collider(Vector3(width, 3.0, 0.2), Vector3(0.0, 1.5, walk_back + 0.1))


func _windows() -> void:
	_model_path(STRUCTURE + "classroom_ventanas.res", Vector3.ZERO)
	var x: float = -half_width
	var turn: float = PI * 0.5
	for i: int in window_z.size():
		var z: float = window_z[i]
		for side: float in [-1.0, 1.0]:
			_model("curtain", Vector3(x + 0.08, 0.97, z + side * (WINDOW_WIDTH * 0.5 + 0.2)), turn)
		_box(Vector3(0.05, 0.05, WINDOW_WIDTH + 0.65), Vector3(x + 0.11, WINDOW_TOP + 0.17, z), _color(Color("8a6a3a"), 0.4), false)
		_model("radiator", Vector3(x + 0.07, 0.0, z), turn)
		var sill: Vector3 = Vector3(x + 0.05, WINDOW_BOTTOM + 0.03, z + (0.45 if i % 2 == 0 else -0.45))
		_plant("plant_c", sill, 0.0042)
	var outside: StandardMaterial3D = StandardMaterial3D.new()
	outside.albedo_texture = load(TEX + "outside.png")
	outside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outside.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	outside.disable_fog = true
	outside.albedo_color = Color(0.9, 0.9, 0.92)
	outside.uv1_scale = Vector3(2.0, 1.0, 1.0)
	_quad(Vector2(22.4, 4.96), Transform3D(Basis(Vector3.UP, turn), Vector3(x - 2.4, 1.14, -4.0)), outside, false)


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
	_model_path(STRUCTURE + "classroom_pizarra.res", Vector3.ZERO)
	_model("projector_roll", Vector3(0.0, 3.16, z_front + 0.03))
	_picture(SCHOOL_TEX + "clock.png", Vector3(3.1, 2.9, z), 0.0, 0.0085)
	_picture(TEX + "silence.png", Vector3(-3.12, 2.3, z_front + 0.025), 0.0, 0.0066)
	_poster("poster_circle", Vector3(-4.05, 1.95, z_front + 0.025), 0.0)
	_poster("poster_pi", Vector3(3.1, 1.85, z_front + 0.025), 0.0)
	_poster("poster_calm", Vector3(3.95, 1.9, z_front + 0.025), 0.0)


func _right_wall() -> void:
	var x: float = half_width
	var turn: float = -PI * 0.5
	var frame: StandardMaterial3D = _color(Color("5c3d26"), 0.5)
	var door_z: float = -3.5
	var door: StandardMaterial3D = _flat(TEX + "door.png", 0.6)
	door.emission_enabled = true
	door.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	door.emission = Color.BLACK
	door.emission_texture = load(TEX + "door_lit.png")
	door.emission_energy_multiplier = 1.4
	_quad(Vector2(1.0, 2.2), Transform3D(Basis(Vector3.UP, turn), Vector3(x - 0.05, 1.1, door_z)), door, false)
	_model_path(STRUCTURE + "classroom_puerta.res", Vector3.ZERO)
	for z: float in [-1.72, -0.68]:
		_model_path(BOOKSHELF, Vector3(x - 0.24, 0.0, z), turn)
		_collider(Vector3(0.45, 2.0, 1.0), Vector3(x - 0.24, 1.0, z))
	_ornament("globe", Vector3(x - 0.27, 1.9, -1.78), 0.0078)
	_ornament("trophy", Vector3(x - 0.27, 1.9, -0.62), 0.0072)
	_picture(TEX + "map.png", Vector3(x - 0.04, 1.98, 0.9), turn, 0.0066)
	_box(Vector3(0.06, 0.07, 1.78), Vector3(x - 0.04, 2.57, 0.9), frame, false)
	_box(Vector3(0.06, 0.07, 1.78), Vector3(x - 0.04, 1.39, 0.9), frame, false)
	_picture(TEX + "calendar.png", Vector3(x - 0.04, 2.08, 2.58), turn, 0.0057)
