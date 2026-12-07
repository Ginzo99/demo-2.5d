class_name CameraLimitZone
extends Area3D
## Mientras el Player está dentro, cambia los límites X/Z de la cámara 2.5D (p. ej. una sala lateral
## que la cámara normal, fija al centro del pasillo, no podría encuadrar). Al salir restaura los anteriores.

const PLAYER_GROUP: StringName = &"player"

@export var limit_x: Vector2 = Vector2(0.0, 4.0)
## Si es true también aplica `limit_z` (si no, solo X).
@export var override_z: bool = false
@export var limit_z: Vector2 = Vector2(-31.5, 0.4)

var _camera: Camera25D = null
var _saved_x: Vector2 = Vector2.ZERO
var _saved_z: Vector2 = Vector2.ZERO
var _active: bool = false


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if _active or not body.is_in_group(PLAYER_GROUP):
		return
	_camera = get_viewport().get_camera_3d() as Camera25D
	if _camera == null:
		return
	_saved_x = _camera.limit_x
	_saved_z = _camera.limit_z
	_camera.limit_x = limit_x
	if override_z:
		_camera.limit_z = limit_z
	_active = true


func _on_body_exited(body: Node3D) -> void:
	if not _active or not body.is_in_group(PLAYER_GROUP):
		return
	if is_instance_valid(_camera):
		_camera.limit_x = _saved_x
		_camera.limit_z = _saved_z
	_active = false
