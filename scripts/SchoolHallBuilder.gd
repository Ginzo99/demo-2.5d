@tool
class_name SchoolHallBuilder
extends Node3D
## Estructura del pasillo del instituto (recto, a lo largo de -Z): suelo brillante, paredes con zócalo,
## techo con fluorescentes emisivos, manchas de sol bajo las ventanas y colisiones.
## El extremo sur (+Z, cámara) queda abierto. Lo generado no se guarda en la escena.

const GENERATED_NAME: String = "_Generated"
const TEX: String = "res://assets/textures/school/"

@export var half_width: float = 2.5:
	set(value):
		half_width = maxf(value, 1.0)
		_rebuild_if_ready()
## Extremos del pasillo en Z (norte = fondo, el más negativo).
@export var z_north: float = -33.0:
	set(value):
		z_north = value
		_rebuild_if_ready()
@export var z_south: float = 1.6:
	set(value):
		z_south = value
		_rebuild_if_ready()
## Suelo y paredes siguen estos metros por detrás de la entrada (solo se ven, no se pisan):
## así la cámara nunca enseña el canto del suelo.
@export var south_extension: float = 4.0
@export var wall_height: float = 3.4:
	set(value):
		wall_height = maxf(value, 2.0)
		_rebuild_if_ready()
@export var wainscot_height: float = 1.05
## Cada cuántos metros hay un fluorescente.
@export var fixture_spacing: float = 4.0
## Z de las ventanas (se pinta una mancha de sol delante de cada una, en el lado izquierdo/derecho).
## Z de las vigas del techo (con pilastras en las paredes).
@export var rib_z: PackedFloat32Array = PackedFloat32Array()
## Hueco en la pared derecha (sin puerta) que da a una sala: Z sur/norte, fondo en X y altura de la abertura. 0 = sin sala.
@export var alcove_depth: float = 0.0
@export var alcove_z_south: float = -25.2
@export var alcove_z_north: float = -30.8
@export var alcove_height: float = 2.9
## Altura del techo dentro de la sala (hueco de escalera más alto que el pasillo). 0 = igual que el pasillo.
@export var alcove_ceiling: float = 0.0
@export var sun_left: PackedFloat32Array = PackedFloat32Array()
@export var sun_right: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	var root: Node3D = Node3D.new()
	root.name = GENERATED_NAME
	add_child(root)
	var length: float = z_south - z_north
	var zc: float = (z_south + z_north) * 0.5
	# Suelo (prolongado tras la entrada).
	var visual_south: float = z_south + south_extension
	_box(root, Vector3(half_width * 2.0 + 1.0, 0.2, visual_south - z_north), Vector3(0.0, -0.1, (visual_south + z_north) * 0.5), _floor_mat(), true)
	# Paredes: zócalo pintado + parte alta + moldura + rodapié, y masas oscuras detrás.
	_wall_segments(root, -1.0, visual_south, z_north)
	if alcove_depth > 0.0:
		_wall_segments(root, 1.0, visual_south, alcove_z_south, alcove_depth + 1.5)
		_wall_segments(root, 1.0, alcove_z_north, z_north, 3.0, 0.4)
		_alcove(root)
	else:
		_wall_segments(root, 1.0, visual_south, z_north)
	# Fondo del pasillo.
	_box(root, Vector3(half_width * 2.0 + 1.0, wall_height, 0.3), Vector3(0.0, wall_height * 0.5, z_north - 0.15), _tex_mat("wall_upper", 0.5, 0.85), true)
	_box(root, Vector3(half_width * 2.0, wainscot_height, 0.05), Vector3(0.0, wainscot_height * 0.5, z_north + 0.02), _tex_mat("wainscot", 0.5, 0.32), false)
	# Techo + fluorescentes.
	var ceil_mi: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(half_width * 2.0, length)
	plane.material = _tex_mat("ceiling", 0.8, 0.95)
	ceil_mi.mesh = plane
	ceil_mi.position = Vector3(0.0, wall_height, zc)
	ceil_mi.rotation.x = PI
	root.add_child(ceil_mi)
	var z: float = z_south - fixture_spacing * 0.5
	while z > z_north + 1.0:
		_fixture(root, z)
		z -= fixture_spacing
	# Vigas del techo y pilastras bajo ellas: dan profundidad y ritmo al pasillo.
	for rz: float in rib_z:
		_box(root, Vector3(half_width * 2.0, 0.22, 0.3), Vector3(0.0, wall_height - 0.11, rz), _color_mat(Color("c9c4b4")), false)
		_box(root, Vector3(half_width * 2.0, 0.04, 0.34), Vector3(0.0, wall_height - 0.24, rz), _color_mat(Color("8d897d")), false)
		for side: float in [-1.0, 1.0]:
			_box(root, Vector3(0.14, wall_height - 0.2, 0.3), Vector3(side * (half_width - 0.07), (wall_height - 0.2) * 0.5, rz), _tex_mat("wall_upper", 0.5, 0.8, Color(0.97, 0.93, 0.86)), false)
	for sz: float in [-6.0, -16.0, -27.0]:
		_vent(root, sz)
	for wz: float in sun_left:
		_sun_patch(root, -1.0, wz)
		_shaft(root, -1.0, wz)
	for wz: float in sun_right:
		_sun_patch(root, 1.0, wz)
		_shaft(root, 1.0, wz)
	# Muro invisible en el sur (la cámara ve el borde abierto).
	var south: StaticBody3D = StaticBody3D.new()
	south.position = Vector3(0.0, 1.0, z_south)
	var cs: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(half_width * 2.0, 4.0, 0.2)
	cs.shape = bs
	south.add_child(cs)
	root.add_child(south)


## Pared lateral (zócalo + parte alta + molduras + masa oscura) entre dos Z.
func _wall_segments(root: Node3D, side: float, za: float, zb: float, mass_width: float = 3.0, mass_inset: float = 0.0) -> void:
	var length: float = absf(za - zb)
	var zc: float = (za + zb) * 0.5
	var x: float = side * (half_width + 0.15)
	_box(root, Vector3(0.3, wainscot_height, length), Vector3(x, wainscot_height * 0.5, zc), _tex_mat("wainscot", 0.5, 0.32), true)
	_box(root, Vector3(0.3, wall_height - wainscot_height, length), Vector3(x, wainscot_height + (wall_height - wainscot_height) * 0.5, zc), _tex_mat("wall_upper", 0.5, 0.85, Color(0.92, 0.88, 0.82)), true)
	var xi: float = side * (half_width - 0.01)
	_box(root, Vector3(0.05, 0.07, length), Vector3(xi, wainscot_height, zc), _color_mat(Color("1f4f4c")), false)
	_box(root, Vector3(0.06, 0.14, length), Vector3(xi, 0.07, zc), _color_mat(Color("2a2f3a")), false)
	_box(root, Vector3(mass_width, wall_height + 1.0, length - mass_inset), Vector3(side * (half_width + 0.3 + mass_width * 0.5), wall_height * 0.5, zc - mass_inset * 0.5), _color_mat(Color("11141c")), false)


## Sala de la escalera: abertura sin puerta en la pared derecha, con jambas, dintel, suelo, techo y paredes.
func _alcove(root: Node3D) -> void:
	var d: float = alcove_depth
	var zs: float = alcove_z_south
	var zn: float = alcove_z_north
	var zc: float = (zs + zn) * 0.5
	var length: float = zs - zn
	var x1: float = half_width + d
	var ch: float = alcove_ceiling if alcove_ceiling > 0.0 else wall_height
	# Dintel sobre la abertura, jambas con moldura y umbral.
	var top: float = wall_height - alcove_height
	_box(root, Vector3(0.3, top, length), Vector3(half_width + 0.15, alcove_height + top * 0.5, zc), _tex_mat("wall_upper", 0.5, 0.85, Color(0.92, 0.88, 0.82)), true)
	_box(root, Vector3(0.36, 0.1, length + 0.4), Vector3(half_width - 0.03, alcove_height - 0.05, zc), _color_mat(Color("c9c4b4")), false)
	for zj: float in [zs, zn]:
		_box(root, Vector3(0.3, alcove_height, 0.3), Vector3(half_width - 0.02, alcove_height * 0.5, zj), _tex_mat("wall_upper", 0.5, 0.8, Color(0.97, 0.93, 0.86)), false)
	# Suelo (mismo terrazo) y techo.
	_box(root, Vector3(d + 0.3, 0.2, length), Vector3(half_width + d * 0.5 + 0.15, -0.1, zc), _floor_mat(), true)
	var ceil_mi: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(d + 0.3, length)
	plane.material = _tex_mat("ceiling", 0.8, 0.95)
	ceil_mi.mesh = plane
	ceil_mi.position = Vector3(half_width + d * 0.5 + 0.15, ch, zc)
	ceil_mi.rotation.x = PI
	root.add_child(ceil_mi)
	# Pared del fondo y paredes laterales (norte y sur), con zócalo.
	_wall_box(root, Vector3(0.3, ch, length + 0.6), Vector3(x1 + 0.15, ch * 0.5, zc), 0.3)
	_wall_box(root, Vector3(d + 0.3, ch, 0.3), Vector3(half_width + d * 0.5 + 0.15, ch * 0.5, zn - 0.15), 0.3)
	# Pared sur invisible (solo colisión): la cámara mira desde el sur y vería su cara trasera.
	var south_wall: StaticBody3D = StaticBody3D.new()
	south_wall.position = Vector3(half_width + d * 0.5 + 0.15, ch * 0.5, zs + 0.15)
	var south_cs: CollisionShape3D = CollisionShape3D.new()
	var south_shape: BoxShape3D = BoxShape3D.new()
	south_shape.size = Vector3(d + 0.3, ch, 0.3)
	south_cs.shape = south_shape
	south_wall.add_child(south_cs)
	root.add_child(south_wall)
	# Rodapié oscuro y fluorescente.
	_box(root, Vector3(0.06, 0.14, length), Vector3(x1 - 0.03, 0.07, zc), _color_mat(Color("2a2f3a")), false)
	_box(root, Vector3(0.34, 0.05, 1.5), Vector3(half_width + d * 0.5, ch - 0.04, zc), _fixture_mat(), false)
	_box(root, Vector3(0.44, 0.05, 1.6), Vector3(half_width + d * 0.5, ch - 0.02, zc), _color_mat(Color("5a6070")), false)


func _wall_box(root: Node3D, size: Vector3, pos: Vector3, _thick: float) -> void:
	var low: float = wainscot_height
	_box(root, Vector3(size.x, low, size.z), Vector3(pos.x, low * 0.5, pos.z), _tex_mat("wainscot", 0.5, 0.32), true)
	_box(root, Vector3(size.x, size.y - low, size.z), Vector3(pos.x, low + (size.y - low) * 0.5, pos.z), _tex_mat("wall_upper", 0.5, 0.85, Color(0.92, 0.88, 0.82)), true)


func _fixture_mat() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.85, 0.92, 1.0)
	mat.emission_energy_multiplier = 2.2
	return mat


func _fixture(root: Node3D, z: float) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.85, 0.92, 1.0)
	mat.emission_energy_multiplier = 2.2
	_box(root, Vector3(0.34, 0.05, 1.5), Vector3(0.0, wall_height - 0.04, z), mat, false)
	_box(root, Vector3(0.44, 0.05, 1.6), Vector3(0.0, wall_height - 0.02, z), _color_mat(Color("5a6070")), false)
	_box(root, Vector3(0.52, 0.025, 1.68), Vector3(0.0, wall_height - 0.0125, z), _color_mat(Color("3a3f4a")), false)
	for ez: float in [-0.76, 0.76]:
		_box(root, Vector3(0.4, 0.07, 0.04), Vector3(0.0, wall_height - 0.045, z + ez), _color_mat(Color("2a303c")), false)


func _vent(root: Node3D, z: float) -> void:
	_box(root, Vector3(0.7, 0.04, 0.32), Vector3(1.55, wall_height - 0.02, z), _color_mat(Color("5a6070")), false)
	for k: int in 6:
		_box(root, Vector3(0.62, 0.01, 0.018), Vector3(1.55, wall_height - 0.045, z - 0.12 + float(k) * 0.048), _color_mat(Color("1d2128")), false)


## Haz de luz inclinado desde la ventana hasta la mancha del suelo (plano aditivo de doble cara).
func _shaft(root: Node3D, side: float, z: float) -> void:
	var top: Vector3 = Vector3(side * (half_width - 0.1), 2.8, z)
	var bottom: Vector3 = Vector3(side * (half_width - 1.5), 0.05, z + 0.7)
	var dir: Vector3 = (top - bottom)
	var length: float = dir.length()
	var up: Vector3 = dir / length
	var across: Vector3 = Vector3(0.0, 0.0, 1.0)
	var normal: Vector3 = across.cross(up).normalized()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = load(TEX + "light_shaft.png")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.5)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.7, length)
	quad.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = quad
	mi.basis = Basis(across, up, normal)
	mi.position = (top + bottom) * 0.5 + Vector3(0.0, 0.0, 0.35)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _sun_patch(root: Node3D, side: float, z: float) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = load(TEX + "sun_patch.png")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.42)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.no_depth_test = false
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(1.5, 1.9)
	quad.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = quad
	mi.position = Vector3(side * (half_width - 1.3), 0.012, z + 0.7)
	mi.rotation.y = side * 0.75
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _box(root: Node3D, size: Vector3, pos: Vector3, mat: Material, solid: bool) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	if solid:
		var body: StaticBody3D = StaticBody3D.new()
		body.position = pos
		var cs: CollisionShape3D = CollisionShape3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mi)
		root.add_child(body)
	else:
		mi.position = pos
		root.add_child(mi)


func _floor_mat() -> StandardMaterial3D:
	var m: StandardMaterial3D = _tex_mat("floor", 0.25, 0.3, Color(0.88, 0.9, 0.92))
	m.metallic = 0.05
	m.metallic_specular = 0.55
	return m


func _tex_mat(name: String, scale: float, rough: float, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(TEX + name + ".png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.roughness = rough
	if ResourceLoader.exists(TEX + name + "_n.png"):
		m.normal_enabled = true
		m.normal_texture = load(TEX + name + "_n.png")
		m.normal_scale = 0.9
	return m


func _color_mat(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


func _rebuild_if_ready() -> void:
	if is_node_ready():
		rebuild()
