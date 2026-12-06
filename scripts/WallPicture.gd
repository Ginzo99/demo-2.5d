@tool
class_name WallPicture
extends Node3D
## Cuadro / cartel de pared: imagen pixel art con marco opcional. El tamaño sale de la textura
## (texel_size m por píxel), así todos los cuadros comparten densidad de píxel.
## Se genera en el editor y en juego (no se guarda en la escena). Mira hacia +Z local.

const GENERATED_NAME: String = "_Generated"

@export var texture: Texture2D:
	set(value):
		texture = value
		_rebuild_if_ready()
## Metros por píxel de la textura.
@export var texel_size: float = 0.014:
	set(value):
		texel_size = maxf(value, 0.001)
		_rebuild_if_ready()
@export var shaded: bool = true:
	set(value):
		shaded = value
		_rebuild_if_ready()
## Máscara emisiva opcional (p. ej. ventanas encendidas al amanecer). Negro = sin brillo.
@export var emission_texture: Texture2D:
	set(value):
		emission_texture = value
		_rebuild_if_ready()
@export var emission_energy: float = 1.6:
	set(value):
		emission_energy = maxf(value, 0.0)
		_rebuild_if_ready()

@export_group("Marco")
## 0 = sin marco (carteles, pegatinas).
@export var frame_width: float = 0.035:
	set(value):
		frame_width = maxf(value, 0.0)
		_rebuild_if_ready()
@export var frame_depth: float = 0.03:
	set(value):
		frame_depth = maxf(value, 0.005)
		_rebuild_if_ready()
@export var frame_material: Material:
	set(value):
		frame_material = value
		_rebuild_if_ready()


func _ready() -> void:
	rebuild()


func get_picture_size() -> Vector2:
	if texture == null:
		return Vector2.ZERO
	return Vector2(texture.get_width(), texture.get_height()) * texel_size


func rebuild() -> void:
	var old: Node = get_node_or_null(GENERATED_NAME)
	if old != null:
		remove_child(old)
		old.queue_free()
	if texture == null:
		return
	var root: Node3D = Node3D.new()
	root.name = GENERATED_NAME
	add_child(root) # Sin owner: no se guarda en el .tscn.

	var size: Vector2 = get_picture_size()
	var depth: float = frame_depth if frame_width > 0.0 else 0.004

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.roughness = 0.9
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if shaded else BaseMaterial3D.SHADING_MODE_UNSHADED
	if emission_texture != null:
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_texture = emission_texture
		mat.emission_energy_multiplier = emission_energy
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = mat
	var pic: MeshInstance3D = MeshInstance3D.new()
	pic.name = "Image"
	pic.mesh = quad
	pic.position = Vector3(0.0, 0.0, depth * 0.6)
	pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pic)

	if frame_width <= 0.0:
		return
	var fw: float = frame_width
	var hw: float = size.x * 0.5 + fw * 0.5
	var hh: float = size.y * 0.5 + fw * 0.5
	_frame_bar(root, Vector3(size.x + fw * 2.0, fw, depth), Vector3(0.0, hh, depth * 0.5))
	_frame_bar(root, Vector3(size.x + fw * 2.0, fw, depth), Vector3(0.0, -hh, depth * 0.5))
	_frame_bar(root, Vector3(fw, size.y, depth), Vector3(-hw, 0.0, depth * 0.5))
	_frame_bar(root, Vector3(fw, size.y, depth), Vector3(hw, 0.0, depth * 0.5))
	# Fondo del marco (evita ver la pared por las rendijas).
	_frame_bar(root, Vector3(size.x, size.y, depth * 0.3), Vector3(0.0, 0.0, depth * 0.15))


func _frame_bar(root: Node3D, size: Vector3, pos: Vector3) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = frame_material
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	root.add_child(mi)


func _rebuild_if_ready() -> void:
	if is_node_ready():
		rebuild()
