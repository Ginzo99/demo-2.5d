class_name SoccerBall
extends RigidBody3D
## Balón con físicas: el Player lo empuja al chocar (ver PlayerController.push_rigid_bodies).
## El InspectableItem hijo no rueda con el balón: se mantiene en su base y en vertical.

signal kicked(strength: float)
signal bounced(impact_speed: float)

## Impulso máximo por empujón (N·s) y fracción de la velocidad del Player que se transmite.
@export var max_push_impulse: float = 1.4
@export_range(0.0, 2.0) var push_transfer: float = 0.32
## Pequeño impulso vertical al empujar (rebote "de chut").
@export var lift_ratio: float = 0.32
## Velocidad mínima de impacto para emitir `bounced` (asignar sonido desde fuera).
@export var bounce_signal_speed: float = 1.2
## Límite de velocidad (evita salir disparado por solapamientos).
@export var max_speed: float = 5.0
## Si cae por debajo de esta altura vuelve a su posición inicial.
@export var respawn_below_y: float = -2.0
@export var inspectable: Node3D

var _last_velocity: Vector3 = Vector3.ZERO
var _push_cooldown: float = 0.0
var _spawn: Transform3D


func _ready() -> void:
	if inspectable == null:
		inspectable = get_node_or_null("InspectableItem") as Node3D
	if inspectable != null:
		inspectable.top_level = true
	_spawn = global_transform
	contact_monitor = true
	max_contacts_reported = maxi(max_contacts_reported, 2)
	body_entered.connect(_on_body_entered)
	_sync_inspectable()


func _physics_process(delta: float) -> void:
	_push_cooldown = maxf(_push_cooldown - delta, 0.0)
	_last_velocity = linear_velocity
	if global_position.y < respawn_below_y:
		reset_to(_spawn.origin)
	_sync_inspectable()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if state.linear_velocity.length() > max_speed:
		state.linear_velocity = state.linear_velocity.limit_length(max_speed)


## Coloca el balón en reposo en `position` (respawn, cinemáticas, tests).
func reset_to(position: Vector3) -> void:
	var xf: Transform3D = Transform3D(Basis.IDENTITY, position)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
	global_transform = xf
	_sync_inspectable()


## Empuje desde un CharacterBody3D. `direction` en XZ; `speed` = velocidad del empujador.
func push(direction: Vector3, speed: float) -> void:
	if _push_cooldown > 0.0:
		return
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var strength: float = minf(speed * push_transfer * mass, max_push_impulse)
	if strength <= 0.01:
		return
	flat = flat.normalized()
	apply_central_impulse(flat * strength + Vector3.UP * strength * lift_ratio)
	_push_cooldown = 0.12
	kicked.emit(strength)


func _sync_inspectable() -> void:
	if inspectable != null:
		var base: Vector3 = global_position
		base.y = 0.0
		inspectable.global_transform = Transform3D(Basis.IDENTITY, base)


func _on_body_entered(_body: Node) -> void:
	var impact: float = _last_velocity.length()
	if impact >= bounce_signal_speed:
		bounced.emit(impact)
