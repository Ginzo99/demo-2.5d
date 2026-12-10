class_name PlayerController
extends CharacterBody3D
## Movimiento 2.5D en el plano XZ (WASD / flechas / stick) con gravedad.
## Anima un AnimatedSprite3D: idle_/walk_ + down/up/side (side mira a la derecha; flip_h = izquierda).

signal moving_changed(is_moving: bool)
signal facing_changed(facing_right: bool)

const PLAYER_GROUP: StringName = &"player"
const ACTION_LEFT: StringName = &"move_left"
const ACTION_RIGHT: StringName = &"move_right"
const ACTION_UP: StringName = &"move_up"
const ACTION_DOWN: StringName = &"move_down"
const FACING_DOWN: StringName = &"down"
const FACING_UP: StringName = &"up"
const FACING_SIDE: StringName = &"side"

@export_group("Movimiento")
@export var move_speed: float = 3.6
@export var acceleration: float = 14.0
@export var deceleration: float = 18.0
## Multiplicador de aceleración al invertir la dirección (giros más ágiles).
@export var turn_accel_boost: float = 1.6
@export_range(0.0, 0.9) var input_deadzone: float = 0.2
## Movimiento relativo a la orientación (yaw) de la cámara activa.
@export var camera_relative: bool = true
## Desactívalo durante diálogos/cinemáticas.
@export var can_move: bool = true

@export_group("Visual")
## Contenedor del sprite (las cinemáticas lo rotan, p. ej. tumbado en la cama).
@export var visual: Node3D
@export var sprite: AnimatedSprite3D
## Velocidad horizontal (m/s) a partir de la cual se reproduce walk_*.
@export var walk_anim_threshold: float = 0.2
## Diagonales: lateral si |x| >= |z| * side_bias (menor = más lateral).
@export_range(0.3, 2.0) var side_bias: float = 1.0
## Margen para no alternar entre direcciones en diagonales casi exactas.
@export_range(0.0, 0.5) var facing_hysteresis: float = 0.15
## La animación de caminar se ralentiza con la velocidad real hasta este mínimo.
@export_range(0.1, 1.0) var min_walk_anim_scale: float = 0.6

@export_group("Reposo")
## Respiración y balanceo suaves cuando está quieto (como los PNJ). 0 = desactivado.
@export var idle_breath: float = 0.012
@export var idle_breath_speed: float = 1.7
@export var idle_sway_degrees: float = 0.9
@export var idle_sway_speed: float = 0.7

@export_group("Física")
## Empuja RigidBody3D al chocar (p. ej. el balón). Los SoccerBall usan su propio push().
@export var push_rigid_bodies: bool = true
@export var push_impulse: float = 0.35

@export_group("Seguridad")
@export var max_fall_speed: float = 30.0
## Si cae por debajo de esta altura vuelve a la última posición segura.
@export var kill_height: float = -10.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var is_moving: bool = false
var facing_right: bool = true
## Dirección de la animación: &"down", &"up" o &"side".
var facing: StringName = FACING_DOWN

var _last_safe_position: Vector3
var _idle_weight: float = 0.0
var _idle_clock: float = 0.0
var _sprite_base_y: float = 0.0


## Cinemáticas que mueven al Player con un tween: velocidad ficticia para animar el caminar.
var scripted_velocity: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(PLAYER_GROUP)
	_ensure_input_actions()
	_last_safe_position = global_position
	if sprite != null:
		_sprite_base_y = sprite.position.y
	_play_animation(false)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)

	var direction: Vector3 = _get_input_direction() if can_move else Vector3.ZERO
	var target: Vector3 = direction * move_speed
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var rate: float = deceleration
	if direction != Vector3.ZERO:
		rate = acceleration
		if horizontal.dot(target) < 0.0:
			rate *= turn_accel_boost
	horizontal = horizontal.move_toward(target, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	var pre_slide_velocity: Vector3 = velocity
	move_and_slide()
	if push_rigid_bodies:
		_push_bodies(pre_slide_velocity)

	if global_position.y < kill_height:
		_respawn()
	elif is_on_floor():
		_last_safe_position = global_position
	var anim_velocity: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if scripted_velocity != Vector3.ZERO:
		anim_velocity = scripted_velocity
	_update_animation(anim_velocity)
	_update_state(direction)


func _process(delta: float) -> void:
	if sprite == null or idle_breath <= 0.0:
		return
	var at_rest: bool = Vector2(velocity.x, velocity.z).length() < 0.05 and sprite.visible
	_idle_weight = move_toward(_idle_weight, 1.0 if at_rest else 0.0, delta * 4.0)
	_idle_clock += delta
	var breath: float = sin(_idle_clock * idle_breath_speed) * idle_breath * _idle_weight
	sprite.scale = Vector3(1.0 - breath * 0.35, 1.0 + breath, 1.0)
	sprite.position.y = _sprite_base_y * (1.0 + breath)
	sprite.rotation.z = deg_to_rad(sin(_idle_clock * idle_sway_speed) * idle_sway_degrees * _idle_weight)


func set_can_move(value: bool) -> void:
	can_move = value
	if not value:
		velocity.x = 0.0
		velocity.z = 0.0


## Fija la orientación en reposo (cinemáticas). flip solo afecta a &"side".
func face(direction: StringName, flip_left: bool = false) -> void:
	facing = direction
	if sprite != null:
		sprite.flip_h = flip_left and direction == FACING_SIDE
		sprite.speed_scale = 1.0
	_play_animation(false)


func _push_bodies(pre_velocity: Vector3) -> void:
	var flat_speed: float = Vector2(pre_velocity.x, pre_velocity.z).length()
	if flat_speed < 0.05:
		return
	for i: int in get_slide_collision_count():
		var col: KinematicCollision3D = get_slide_collision(i)
		var body: RigidBody3D = col.get_collider() as RigidBody3D
		if body == null:
			continue
		var dir: Vector3 = -col.get_normal()
		dir.y = 0.0
		if body.has_method("push"):
			body.call("push", dir, flat_speed)
		elif dir.length_squared() > 0.0001:
			body.apply_central_impulse(dir.normalized() * push_impulse * flat_speed)


func _respawn() -> void:
	global_position = _last_safe_position + Vector3.UP * 0.1
	velocity = Vector3.ZERO


func _get_input_direction() -> Vector3:
	var input: Vector2 = Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN, input_deadzone)
	var dir: Vector3 = Vector3(input.x, 0.0, input.y)
	if camera_relative:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			dir = dir.rotated(Vector3.UP, cam.global_rotation.y)
	return dir.normalized() if dir.length() > 1.0 else dir


## Anima el caminar en una dirección sin moverse por física (cinemáticas que mueven al Player con tween).
func animate_walk(horizontal: Vector3) -> void:
	_update_animation(horizontal)


func _update_animation(horizontal: Vector3) -> void:
	if sprite == null:
		return
	var speed: float = horizontal.length()
	var walking: bool = speed > walk_anim_threshold
	if walking:
		var local: Vector3 = _to_camera_space(horizontal)
		# ratio >= 1 → lateral. Histéresis: hay que superar el umbral con margen para cambiar de eje.
		var ratio: float = absf(local.x) / maxf(absf(local.z) * side_bias, 0.0001)
		var threshold: float = 1.0 / (1.0 + facing_hysteresis) if facing == FACING_SIDE else 1.0 + facing_hysteresis
		if ratio >= threshold:
			facing = FACING_SIDE
			sprite.flip_h = local.x < 0.0
		else:
			facing = FACING_DOWN if local.z > 0.0 else FACING_UP
			sprite.flip_h = false
		sprite.speed_scale = clampf(speed / maxf(move_speed, 0.01), min_walk_anim_scale, 1.0)
	else:
		sprite.speed_scale = 1.0
	_play_animation(walking)


func _play_animation(walking: bool) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim: StringName = StringName(("walk_" if walking else "idle_") + String(facing))
	if not sprite.sprite_frames.has_animation(anim):
		return
	if sprite.animation != anim:
		sprite.play(anim)
	elif not sprite.is_playing():
		sprite.play()


## Dirección en el espacio de la cámara (x = derecha de pantalla, z = hacia la cámara).
func _to_camera_space(v: Vector3) -> Vector3:
	if not camera_relative:
		return v
	var cam: Camera3D = get_viewport().get_camera_3d()
	return v.rotated(Vector3.UP, -cam.global_rotation.y) if cam != null else v


func _update_state(direction: Vector3) -> void:
	var now_moving: bool = Vector2(velocity.x, velocity.z).length() > 0.05
	if now_moving != is_moving:
		is_moving = now_moving
		moving_changed.emit(is_moving)
	if absf(direction.x) > 0.01:
		var right: bool = direction.x > 0.0
		if right != facing_right:
			facing_right = right
			facing_changed.emit(facing_right)


## Crea las acciones (WASD + flechas + stick izquierdo + cruceta) si no existen.
func _ensure_input_actions() -> void:
	var keys: Dictionary[StringName, Array] = {
		ACTION_LEFT: [KEY_A, KEY_LEFT],
		ACTION_RIGHT: [KEY_D, KEY_RIGHT],
		ACTION_UP: [KEY_W, KEY_UP],
		ACTION_DOWN: [KEY_S, KEY_DOWN],
	}
	var dpad: Dictionary[StringName, JoyButton] = {
		ACTION_LEFT: JOY_BUTTON_DPAD_LEFT,
		ACTION_RIGHT: JOY_BUTTON_DPAD_RIGHT,
		ACTION_UP: JOY_BUTTON_DPAD_UP,
		ACTION_DOWN: JOY_BUTTON_DPAD_DOWN,
	}
	var axes: Dictionary[StringName, Vector2] = {
		ACTION_LEFT: Vector2(JOY_AXIS_LEFT_X, -1.0),
		ACTION_RIGHT: Vector2(JOY_AXIS_LEFT_X, 1.0),
		ACTION_UP: Vector2(JOY_AXIS_LEFT_Y, -1.0),
		ACTION_DOWN: Vector2(JOY_AXIS_LEFT_Y, 1.0),
	}
	for action: StringName in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, input_deadzone)
		for key: Key in keys[action]:
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		var btn: InputEventJoypadButton = InputEventJoypadButton.new()
		btn.button_index = dpad[action]
		InputMap.action_add_event(action, btn)
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = int(axes[action].x) as JoyAxis
		motion.axis_value = axes[action].y
		InputMap.action_add_event(action, motion)
