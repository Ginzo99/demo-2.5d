@tool
class_name CameraZone
extends Area3D
## Zona de encuadre: mientras el Player está dentro, la cámara 2.5D (Camera25D) cambia suavemente
## (Tween) su distancia, su punto de enfoque y/o su inclinación; al salir vuelve al plano normal.
## Reutilizable: añade el nodo, dale tamaño con `size` y ajusta los valores en el Inspector.
## No bloquea nada (no tiene cuerpo físico): solo detecta al Player (capa 1).
## Si varias zonas se solapan, manda la última en la que se ha entrado.

const PLAYER_GROUP: StringName = &"player"

## Tamaño de la caja de detección (m).
@export var size: Vector3 = Vector3(3.0, 2.0, 2.0):
	set(value):
		size = value
		_update_shape()
@export_group("Encuadre")
## Distancia de la cámara respecto a la normal (0.85 = 15 % más cerca).
@export_range(0.4, 1.6) var zoom: float = 0.85
## Desplaza el punto enfocado (m): p. ej. hacia la pizarra o el mostrador.
@export var focus_offset: Vector3 = Vector3.ZERO
## Inclinación extra (grados, + = más picado).
@export_range(-15.0, 15.0) var pitch_degrees: float = 0.0
@export_group("Transición")
@export_range(0.1, 3.0) var enter_time: float = 0.9
@export_range(0.1, 3.0) var exit_time: float = 1.1
@export var transition: Tween.TransitionType = Tween.TRANS_SINE

var _shape: CollisionShape3D
var _camera: Camera25D
var _tween: Tween
var _inside: bool = false


func _ready() -> void:
	_update_shape()
	if Engine.is_editor_hint():
		return
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _update_shape() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = get_node_or_null("Shape") as CollisionShape3D
	if _shape == null:
		_shape = CollisionShape3D.new()
		_shape.name = "Shape"
		add_child(_shape)
	var box: BoxShape3D = _shape.shape as BoxShape3D
	if box == null:
		box = BoxShape3D.new()
		_shape.shape = box
	box.size = size
	_shape.position = Vector3(0.0, size.y * 0.5, 0.0)


func _on_body_entered(body: Node3D) -> void:
	if _inside or not body.is_in_group(PLAYER_GROUP):
		return
	_camera = get_viewport().get_camera_3d() as Camera25D
	if _camera == null:
		return
	_inside = true
	_camera.push_zone(self)
	_blend_to(zoom, focus_offset, pitch_degrees, enter_time)


func _on_body_exited(body: Node3D) -> void:
	if not _inside or not body.is_in_group(PLAYER_GROUP):
		return
	_inside = false
	if not is_instance_valid(_camera):
		return
	var was_top: bool = _camera.top_zone() == self
	_camera.pop_zone(self)
	if not was_top:
		return
	var next: CameraZone = _camera.top_zone() as CameraZone
	if next != null:
		next._blend_to(next.zoom, next.focus_offset, next.pitch_degrees, exit_time)
	else:
		_blend_to(1.0, Vector3.ZERO, 0.0, exit_time)


func _blend_to(to_zoom: float, to_offset: Vector3, to_pitch: float, time: float) -> void:
	if not is_instance_valid(_camera):
		_camera = get_viewport().get_camera_3d() as Camera25D
		if _camera == null:
			return
	# Una sola animación activa por cámara: la nueva zona cancela la anterior.
	if _camera.has_meta(&"zone_tween"):
		var running: Tween = _camera.get_meta(&"zone_tween") as Tween
		if running != null and running.is_valid():
			running.kill()
	_tween = _camera.create_tween().set_parallel(true).set_trans(transition).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_camera, "zone_zoom", to_zoom, time)
	_tween.tween_property(_camera, "zone_focus_offset", to_offset, time)
	_tween.tween_property(_camera, "zone_pitch", to_pitch, time)
	_camera.set_meta(&"zone_tween", _tween)
