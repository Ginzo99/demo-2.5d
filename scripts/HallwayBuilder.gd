@tool
class_name HallwayBuilder
extends Node3D
## Genera la geometría de un pasillo (suelo, paredes, zócalos, alfombra, puertas decorativas
## y colisiones) en el editor y en juego. Lo generado no se guarda en la escena.
## Pasillo a lo largo de X, centrado en el nodo; suelo en y = 0; pared del fondo en -Z.
## La cara de la cámara (+Z) queda abierta, como en el dormitorio (solo colisión).

const GENERATED_NAME: String = "_Generated"

@export_group("Medidas")
@export var length: float = 12.0:
	set(value):
		length = maxf(value, 2.0)
		_rebuild_if_ready()
@export var depth: float = 2.6:
	set(value):
		depth = maxf(value, 1.0)
		_rebuild_if_ready()
@export var wall_height: float = 3.2:
	set(value):
		wall_height = maxf(value, 1.0)
		_rebuild_if_ready()
@export var wall_thickness: float = 0.3:
	set(value):
		wall_thickness = maxf(value, 0.05)
		_rebuild_if_ready()

@export_group("Puertas decorativas")
## Posición X (local) de cada puerta en la pared del fondo. Las SceneDoor se colocan encima.
@export var door_slots: PackedFloat32Array = PackedFloat32Array([-4.0, 0.0, 4.0]):
	set(value):
		door_slots = value
		_rebuild_if_ready()
@export var door_size: Vector2 = Vector2(1.0, 2.1):
	set(value):
		door_size = value
		_rebuild_if_ready()
## Material de la hoja por puerta (mismo índice que door_slots). Vacío/null = door_material.
@export var door_material_overrides: Array[Material] = []:
	set(value):
		door_material_overrides = value
		_rebuild_if_ready()

@export_group("Vanos laterales")
## Hueco sin puerta en la pared izquierda (-X): x = centro en Z, y = ancho. Ancho <= 0 = sin hueco.
@export var left_opening: Vector2 = Vector2.ZERO:
	set(value):
		left_opening = value
		_rebuild_if_ready()
## Hueco sin puerta en la pared derecha (+X): x = centro en Z, y = ancho. Ancho <= 0 = sin hueco.
@export var right_opening: Vector2 = Vector2.ZERO:
	set(value):
		right_opening = value
		_rebuild_if_ready()
@export var opening_height: float = 2.3:
	set(value):
		opening_height = maxf(value, 0.5)
		_rebuild_if_ready()
## Profundidad del espacio oscuro que se ve al otro lado del hueco.
@export var opening_reveal: float = 0.8:
	set(value):
		opening_reveal = maxf(value, 0.1)
		_rebuild_if_ready()
@export var opening_void_color: Color = Color(0.015, 0.018, 0.035, 1.0):
	set(value):
		opening_void_color = value
		_rebuild_if_ready()

@export_group("Alfombra")
@export var rug_enabled: bool = true:
	set(value):
		rug_enabled = value
		_rebuild_if_ready()
## Margen libre a cada extremo del pasillo.
@export var rug_margin: float = 1.2:
	set(value):
		rug_margin = maxf(value, 0.0)
		_rebuild_if_ready()
@export var rug_width: float = 1.0:
	set(value):
		rug_width = maxf(value, 0.1)
		_rebuild_if_ready()

@export_group("Materiales")
@export var floor_material: Material:
	set(value):
		floor_material = value
		_rebuild_if_ready()
@export var wall_material: Material:
	set(value):
		wall_material = value
		_rebuild_if_ready()
@export var trim_material: Material:
	set(value):
		trim_material = value
		_rebuild_if_ready()
@export var rug_material: Material:
	set(value):
		rug_material = value
		_rebuild_if_ready()
@export var door_material: Material:
	set(value):
		door_material = value
		_rebuild_if_ready()
@export var frame_material: Material:
	set(value):
		frame_material = value
		_rebuild_if_ready()
@export var knob_material: Material:
	set(value):
		knob_material = value
		_rebuild_if_ready()

@export_group("Colisión")
@export var build_collision: bool = true:
	set(value):
		build_collision = value
		_rebuild_if_ready()

var _root: Node3D


func _ready() -> void:
	rebuild()


## Borra y vuelve a generar todo.
func rebuild() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	_root = Node3D.new()
	_root.name = GENERATED_NAME
	add_child(_root) # Sin owner: no se guarda en el .tscn.

	var half_l: float = length * 0.5
	var half_d: float = depth * 0.5
	var t: float = wall_thickness
	var h: float = wall_height

	# Suelo y paredes (visibles).
	_box("Floor", Vector3(length + t * 2.0, 0.5, depth + t), Vector3(0.0, -0.25, t * 0.5), floor_material)
	_box("WallBack", Vector3(length + t * 2.0, h, t), Vector3(0.0, h * 0.5, -half_d - t * 0.5), wall_material)
	_side_wall("WallLeft", -half_l - t * 0.5, left_opening, -1.0)
	_side_wall("WallRight", half_l + t * 0.5, right_opening, 1.0)

	# Zócalos.
	_box("BaseboardBack", Vector3(length, 0.12, 0.03), Vector3(0.0, 0.06, -half_d + 0.015), trim_material)
	for seg: Vector2 in _wall_segments(left_opening):
		_box("BaseboardLeft", Vector3(0.03, 0.12, seg.y - seg.x), Vector3(-half_l + 0.015, 0.06, (seg.x + seg.y) * 0.5), trim_material)
	for seg: Vector2 in _wall_segments(right_opening):
		_box("BaseboardRight", Vector3(0.03, 0.12, seg.y - seg.x), Vector3(half_l - 0.015, 0.06, (seg.x + seg.y) * 0.5), trim_material)

	if rug_enabled and length - rug_margin * 2.0 > 0.2:
		_box("Rug", Vector3(length - rug_margin * 2.0, 0.02, minf(rug_width, depth - 0.2)), Vector3(0.0, 0.01, 0.0), rug_material)

	for i: int in door_slots.size():
		_build_door(i, door_slots[i], -half_d)

	if build_collision:
		_build_collision(half_l, half_d)


func _build_door(index: int, x: float, wall_z: float) -> void:
	var w: float = door_size.x
	var dh: float = door_size.y
	var door: Node3D = Node3D.new()
	door.name = "Door_%d" % index
	door.position = Vector3(x, 0.0, wall_z)
	_root.add_child(door)
	var panel_mat: Material = door_material
	if index < door_material_overrides.size() and door_material_overrides[index] != null:
		panel_mat = door_material_overrides[index]
	_box("Panel", Vector3(w, dh, 0.05), Vector3(0.0, dh * 0.5, 0.03), panel_mat, door)
	_box("FrameLeft", Vector3(0.08, dh + 0.1, 0.06), Vector3(-w * 0.5 - 0.04, (dh + 0.1) * 0.5, 0.03), frame_material, door)
	_box("FrameRight", Vector3(0.08, dh + 0.1, 0.06), Vector3(w * 0.5 + 0.04, (dh + 0.1) * 0.5, 0.03), frame_material, door)
	_box("FrameTop", Vector3(w + 0.16, 0.08, 0.06), Vector3(0.0, dh + 0.06, 0.03), frame_material, door)
	_box("Knob", Vector3(0.06, 0.06, 0.06), Vector3(w * 0.5 - 0.12, dh * 0.47, 0.08), knob_material, door)


func _build_collision(half_l: float, half_d: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Bounds"
	_root.add_child(body)
	var t: float = wall_thickness
	var h: float = wall_height
	_shape(body, Vector3(length + t * 2.0, 0.5, depth + t * 2.0), Vector3(0.0, -0.25, 0.0))
	_shape(body, Vector3(length + t * 2.0, h, t), Vector3(0.0, h * 0.5, -half_d - t * 0.5))
	_shape(body, Vector3(length + t * 2.0, h, t), Vector3(0.0, h * 0.5, half_d + t * 0.5)) # Frente invisible.
	_side_collision(body, -half_l - t * 0.5, left_opening, -1.0)
	_side_collision(body, half_l + t * 0.5, right_opening, 1.0)


## Tramos [z_inicio, z_fin] de una pared lateral, descontando el hueco.
func _wall_segments(opening: Vector2) -> Array[Vector2]:
	var half_d: float = depth * 0.5
	var result: Array[Vector2] = []
	if not _has_opening(opening):
		result.append(Vector2(-half_d, half_d))
		return result
	var z0: float = clampf(opening.x - opening.y * 0.5, -half_d, half_d)
	var z1: float = clampf(opening.x + opening.y * 0.5, -half_d, half_d)
	if z0 - (-half_d) > 0.01:
		result.append(Vector2(-half_d, z0))
	if half_d - z1 > 0.01:
		result.append(Vector2(z1, half_d))
	return result


func _has_opening(opening: Vector2) -> bool:
	return opening.y > 0.05


## Pared lateral con hueco opcional (tramos + dintel) y fondo oscuro al otro lado.
## `side` = -1 izquierda, 1 derecha.
func _side_wall(node_name: String, x: float, opening: Vector2, side: float) -> void:
	var t: float = wall_thickness
	var h: float = wall_height
	for seg: Vector2 in _wall_segments(opening):
		_box(node_name, Vector3(t, h, seg.y - seg.x), Vector3(x, h * 0.5, (seg.x + seg.y) * 0.5), wall_material)
	if not _has_opening(opening):
		return
	var oh: float = minf(opening_height, h)
	if h - oh > 0.01:
		_box(node_name + "Lintel", Vector3(t, h - oh, opening.y), Vector3(x, oh + (h - oh) * 0.5, opening.x), wall_material)
	# Espacio oscuro tras el hueco (la otra habitación, sin iluminar).
	var void_mat: StandardMaterial3D = StandardMaterial3D.new()
	void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	void_mat.albedo_color = opening_void_color
	var vx: float = x + side * (t * 0.5 + opening_reveal * 0.5)
	_box(node_name + "Void", Vector3(opening_reveal, oh + 0.1, opening.y + 0.1), Vector3(vx, (oh + 0.1) * 0.5 - 0.05, opening.x), void_mat)


func _side_collision(body: StaticBody3D, x: float, opening: Vector2, side: float) -> void:
	var t: float = wall_thickness
	var h: float = wall_height
	for seg: Vector2 in _wall_segments(opening):
		_shape(body, Vector3(t, h, seg.y - seg.x), Vector3(x, h * 0.5, (seg.x + seg.y) * 0.5))
	if _has_opening(opening):
		# Tope al fondo del hueco: se entra en el vano (y en la SceneDoor) pero no más allá.
		_shape(body, Vector3(t, h, opening.y), Vector3(x + side * t, h * 0.5, opening.x))


func _box(node_name: String, size: Vector3, pos: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.position = pos
	(parent if parent != null else _root).add_child(mi)
	return mi


func _shape(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.shape = box
	cs.position = pos
	body.add_child(cs)


func _rebuild_if_ready() -> void:
	if is_node_ready():
		rebuild()
