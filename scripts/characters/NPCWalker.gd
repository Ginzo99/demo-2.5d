class_name NPCWalker
extends CharacterBody3D
## NPC que camina entre puntos de ruta (Marker3D) con un AnimatedSprite3D 2.5D.
## Animaciones: idle_/walk_ + down/up/side (side mira a la derecha; flip_h = izquierda).
## Se para mientras hay un diálogo abierto y, si le hablas, se gira hacia el Player.

signal waypoint_reached(index: int)
signal walking_changed(is_walking: bool)
## Ha llegado al destino de walk_to()/approach() (o se ha quedado atascado cerca).
signal arrived

const FACING_DOWN: StringName = &"down"
const FACING_UP: StringName = &"up"
const FACING_SIDE: StringName = &"side"

@export_group("Ruta")
## Puntos de la ruta, en orden. Vacío = se queda quieto.
@export var waypoints: Array[Node3D] = []
## true: ida y vuelta (A→B→C→B→A). false: en bucle (A→B→C→A).
@export var ping_pong: bool = true
## Pausa en cada punto (segundos, rango aleatorio).
@export var wait_time: Vector2 = Vector2(1.5, 3.5)
@export var active: bool = true

@export_group("Movimiento")
@export var move_speed: float = 1.3
@export var acceleration: float = 6.0
@export var arrive_distance: float = 0.12
## Si no avanza en este tiempo (algo le bloquea), pasa al siguiente punto.
@export var stuck_time: float = 1.2

@export_group("Visual")
@export var sprite: AnimatedSprite3D
@export_range(0.3, 2.0) var side_bias: float = 1.0
@export var walk_anim_threshold: float = 0.15

@export_group("Reposo")
## Respiración y balanceo leves cuando está quieto (mismos valores que el Player). 0 = desactivado.
@export var idle_breath: float = 0.012
@export var idle_breath_speed: float = 1.7
@export var idle_sway_degrees: float = 0.9
@export var idle_sway_speed: float = 0.7

@export_group("Pasos")
## Pisadas propias (más bajas que las de Evan para que el jugador siga siendo el protagonista).
@export var footsteps_enabled: bool = true
@export var footstep_offset_db: float = -7.0
@export var footstep_stride: float = 0.55

@export_group("Persistencia")
## Si no está vacío, la posición y el punto de ruta se guardan (SaveManager) y se recuperan
## al volver a la escena o al cargar partida, en vez de empezar siempre donde está en el editor.
@export var persist_id: String = ""
## Cada cuánto se anota el estado (además de al salir de la escena), para los guardados manuales.
@export var persist_interval: float = 1.0

@export_group("Diálogo")
## Área de conversación (p. ej. un InspectableItem hijo). Si el diálogo abierto es suyo, mira al Player.
@export var talk_area: Node3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var facing: StringName = FACING_DOWN
var is_walking: bool = false

var _target_index: int = 0
var _step: int = 1
var _wait_left: float = 0.0
var _stuck_left: float = 0.0
var _last_distance: float = INF
var _dialogue_box: DialogueBox = null
var _persist_left: float = 0.0
var _idle_clock: float = 0.0
var _idle_weight: float = 0.0
var _sprite_base_y: float = 0.0
# Destino puntual (cinemáticas): tiene prioridad sobre la ruta.
var _goal_active: bool = false
var _goal_node: Node3D = null
var _goal_pos: Vector3 = Vector3.ZERO
var _goal_stop: float = 0.1


func _ready() -> void:
	_wait_left = randf_range(wait_time.x, wait_time.y) * 0.5
	_stuck_left = stuck_time
	_restore_state()
	_play_animation(false)
	# Por señal: se gira aunque su física esté parada (cinemáticas).
	var talk: Interactable = talk_area as Interactable
	if talk != null:
		talk.interacted.connect(_on_talked_to)
	if sprite != null:
		_sprite_base_y = sprite.position.y
		_idle_clock = randf() * TAU
	if footsteps_enabled:
		Footsteps.attach_to(self, footstep_offset_db).stride = footstep_stride


func _exit_tree() -> void:
	_store_state()


func _process(delta: float) -> void:
	_update_idle(delta)
	if persist_id.is_empty():
		return
	_persist_left -= delta
	if _persist_left <= 0.0:
		_persist_left = persist_interval
		_store_state()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var desired: Vector3 = Vector3.ZERO
	if _is_dialogue_open():
		_face_player_if_talking()
	elif _goal_active:
		desired = _goal_step(delta)
	elif active and not waypoints.is_empty():
		desired = _route_step(delta)

	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(desired * move_speed, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	_update_animation(Vector3(velocity.x, 0.0, velocity.z))


func _update_idle(delta: float) -> void:
	if sprite == null or idle_breath <= 0.0:
		return
	var at_rest: bool = Vector2(velocity.x, velocity.z).length() < 0.05 and sprite.visible
	_idle_weight = move_toward(_idle_weight, 1.0 if at_rest else 0.0, delta * 4.0)
	_idle_clock += delta
	var breath: float = sin(_idle_clock * idle_breath_speed) * idle_breath * _idle_weight
	sprite.scale = Vector3(1.0 - breath * 0.35, 1.0 + breath, 1.0)
	sprite.position.y = _sprite_base_y * (1.0 + breath)
	sprite.rotation.z = deg_to_rad(sin(_idle_clock * idle_sway_speed) * idle_sway_degrees * _idle_weight)


## Movimiento llevado desde fuera (FollowerNPC): solo velocidad, orientación y animación.
func drive(horizontal: Vector3, anim_reference_speed: float) -> void:
	velocity = horizontal
	_update_animation(horizontal)
	if sprite != null:
		var speed: float = horizontal.length()
		sprite.speed_scale = clampf(speed / maxf(anim_reference_speed, 0.1), 0.7, 1.5) if speed > walk_anim_threshold else 1.0


## Detiene la ruta (cinemáticas) o la reanuda.
func set_active(value: bool) -> void:
	active = value


## Orientación fija en reposo. flip solo afecta a &"side".
func face(direction: StringName, flip_left: bool = false) -> void:
	facing = direction
	if sprite != null:
		sprite.flip_h = flip_left and direction == FACING_SIDE
	_play_animation(false)


## Camina hasta un punto (pausa la ruta). Emite `arrived` al llegar.
func walk_to(target: Vector3, stop_distance: float = 0.1) -> void:
	_goal_node = null
	_goal_pos = target
	_start_goal(stop_distance)


## Se acerca a un nodo (p. ej. el Player) hasta `stop_distance` y lo mira. Emite `arrived`.
func approach(target: Node3D, stop_distance: float = 0.9) -> void:
	_goal_node = target
	_goal_pos = target.global_position
	_start_goal(stop_distance)


func cancel_walk() -> void:
	_goal_active = false
	_goal_node = null


func is_walking_to_goal() -> bool:
	return _goal_active


## Mira hacia un punto del mundo (en reposo).
func face_towards(point: Vector3) -> void:
	_set_facing_from(_to_camera_space(point - global_position))
	_play_animation(false)


func _start_goal(stop_distance: float) -> void:
	_goal_stop = maxf(stop_distance, arrive_distance)
	_goal_active = true
	_last_distance = INF
	_stuck_left = stuck_time


func _goal_step(delta: float) -> Vector3:
	if _goal_node != null and is_instance_valid(_goal_node):
		_goal_pos = _goal_node.global_position
	var to_target: Vector3 = _goal_pos - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var stuck: bool = false
	if dist < _last_distance - 0.02:
		_last_distance = dist
		_stuck_left = stuck_time
	else:
		_stuck_left -= delta
		stuck = _stuck_left <= 0.0
	if dist <= _goal_stop or stuck:
		_goal_active = false
		_last_distance = INF
		_stuck_left = stuck_time
		velocity.x = 0.0
		velocity.z = 0.0
		face_towards(_goal_pos)
		arrived.emit.call_deferred()
		return Vector3.ZERO
	# Frena al acercarse (no llega de golpe).
	return to_target / dist * clampf(dist / 0.5, 0.35, 1.0)


func _route_step(delta: float) -> Vector3:
	if _wait_left > 0.0:
		_wait_left -= delta
		return Vector3.ZERO
	var target: Node3D = waypoints[_target_index]
	if target == null:
		_advance()
		return Vector3.ZERO
	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	if dist <= arrive_distance:
		waypoint_reached.emit(_target_index)
		_advance()
		_wait_left = randf_range(wait_time.x, wait_time.y)
		return Vector3.ZERO
	# Atasco: si no se acerca durante stuck_time, prueba el siguiente punto.
	if dist < _last_distance - 0.02:
		_last_distance = dist
		_stuck_left = stuck_time
	else:
		_stuck_left -= delta
		if _stuck_left <= 0.0:
			_advance()
			_wait_left = 0.6
			return Vector3.ZERO
	return to_target / dist


func _advance() -> void:
	_last_distance = INF
	_stuck_left = stuck_time
	var count: int = waypoints.size()
	if count <= 1:
		return
	if ping_pong:
		if _target_index + _step < 0 or _target_index + _step >= count:
			_step = -_step
		_target_index += _step
	else:
		_target_index = (_target_index + 1) % count


func _is_dialogue_open() -> bool:
	if _dialogue_box == null or not is_instance_valid(_dialogue_box):
		_dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	return _dialogue_box != null and _dialogue_box.is_active()


func _on_talked_to(player: PlayerController) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	face_towards(player.global_position)


func _face_player_if_talking() -> void:
	# El foco del diálogo es el NPC (InspectableItem usa su padre) o su área de conversación.
	var focus: Node3D = _dialogue_box.get_focus_target()
	if focus != self and (talk_area == null or focus != talk_area):
		return
	var player: Node3D = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as Node3D
	if player == null:
		return
	var dir: Vector3 = _to_camera_space(player.global_position - global_position)
	_set_facing_from(dir)
	_play_animation(false)


func _update_animation(horizontal: Vector3) -> void:
	var walking: bool = horizontal.length() > walk_anim_threshold
	if walking:
		_set_facing_from(_to_camera_space(horizontal))
	if walking != is_walking:
		is_walking = walking
		walking_changed.emit(walking)
	_play_animation(walking)


func _set_facing_from(local: Vector3) -> void:
	if absf(local.x) >= absf(local.z) * side_bias:
		facing = FACING_SIDE
		if sprite != null:
			sprite.flip_h = local.x < 0.0
	else:
		facing = FACING_DOWN if local.z > 0.0 else FACING_UP
		if sprite != null:
			sprite.flip_h = false


func _play_animation(walking: bool) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim: StringName = StringName(("walk_" if walking else "idle_") + facing)
	if not sprite.sprite_frames.has_animation(anim):
		return
	if sprite.animation != anim:
		sprite.play(anim)


func _state_key() -> String:
	return "npc_state:" + persist_id


func _store_state() -> void:
	# Durante una carga SaveManager ya tiene el estado del guardado: no pisarlo con el de la escena saliente.
	if persist_id.is_empty() or not is_inside_tree() or SaveManager.is_busy():
		return
	var p: Vector3 = global_position
	SaveManager.set_dialogue_state(_state_key(), {
		"x": p.x, "y": p.y, "z": p.z,
		"target": _target_index, "step": _step,
		"wait": maxf(_wait_left, 0.0),
		"facing": String(facing), "flip": sprite != null and sprite.flip_h,
	})


func _restore_state() -> void:
	if persist_id.is_empty():
		return
	var s: Dictionary = SaveManager.get_dialogue_state(_state_key())
	if s.is_empty():
		return
	global_position = Vector3(float(s.get("x", 0.0)), float(s.get("y", 0.0)), float(s.get("z", 0.0)))
	_target_index = clampi(int(s.get("target", 0)), 0, maxi(waypoints.size() - 1, 0))
	_step = -1 if int(s.get("step", 1)) < 0 else 1
	_wait_left = float(s.get("wait", 0.0))
	facing = StringName(str(s.get("facing", "down")))
	if sprite != null:
		sprite.flip_h = bool(s.get("flip", false))


## Vector en el espacio de la cámara activa (x = derecha de pantalla, z = hacia la cámara).
func _to_camera_space(v: Vector3) -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return v
	return v.rotated(Vector3.UP, -cam.global_rotation.y)
