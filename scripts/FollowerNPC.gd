class_name FollowerNPC
extends Node
## Hace que un NPCWalker acompañe al Player. Camina exactamente por donde ha pasado el Player
## (así rodea los muebles igual que él), acelera si se queda atrás, deja hueco al detenerse y se
## aparta si le vienen encima. No choca con el Player, así que nunca puede encerrarlo.
## Si `flag` está activa aparece junto al Player al cargar la escena; si no, se oculta y se desactiva.

@export var walker: NPCWalker
@export var flag: String = "school_friend_met"
@export var talk: Interactable
## false: empieza a seguir desde donde está (p. ej. al levantarse del examen).
@export var place_on_ready: bool = true
@export var spawn_offset: Vector3 = Vector3(0.9, 0.0, 0.5)

@export_group("Distancias")
## Hueco (medido sobre el recorrido) que deja detrás del Player.
@export var follow_distance: float = 1.5
## No echa a andar hasta que el hueco crece esto de más.
@export var start_margin: float = 0.25
## Si el Player se le acerca más que esto, se hace a un lado.
@export var personal_space: float = 0.75

@export_group("Velocidad")
## Algo más que el Player (3.6) para poder alcanzarle.
@export var max_speed: float = 4.6
## Cuánta velocidad gana por cada metro de retraso.
@export var catch_up_gain: float = 4.0
@export var acceleration: float = 14.0
@export var yield_speed: float = 1.8
## Velocidad a la que la animación de andar va a ritmo normal.
@export var walk_anim_speed: float = 2.4

## Un salto mayor que este en un solo paso no es andar: puerta, carga de partida o cinemática.
const TELEPORT_JUMP: float = 2.5
const SPACING: float = 0.3

var _trail: Array[Vector3] = []
var _speed: float = 0.0
var _moving: bool = false
var _player: PlayerController = null
var _last_player_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	set_physics_process(false)
	if walker == null:
		return
	var active: bool = bool(SaveManager.get_flag(flag, false))
	walker.visible = active
	walker.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if talk != null:
		talk.enabled = active
	if active:
		_begin.call_deferred()


## Recorrido inicial (puntos del mundo) para salir de un sitio estrecho sin atravesar muebles.
func seed_trail(points: Array[Vector3]) -> void:
	_trail = points.duplicate()


func _begin() -> void:
	_player = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
	if _player == null or walker == null:
		return
	walker.set_physics_process(false) # El movimiento lo lleva este nodo.
	walker.cancel_walk()
	_player.add_collision_exception_with(walker)
	walker.add_collision_exception_with(_player)
	walker.collision_layer = 0
	if place_on_ready:
		_place()
	_last_player_pos = _player.global_position
	set_physics_process(true)


## Junto al Player, sin meterse en una pared.
func _place() -> void:
	walker.global_position = _player.global_position
	walker.move_and_collide(spawn_offset)
	_trail.clear()


func _physics_process(delta: float) -> void:
	if walker == null or _player == null or not is_instance_valid(_player):
		return
	var here: Vector3 = _player.global_position
	if _flat_distance(here, _last_player_pos) > TELEPORT_JUMP:
		_place()
	_last_player_pos = here
	_record(here)

	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null and box.is_active():
		_stop()
		return

	var gap: float = _flat_distance(walker.global_position, here)
	var excess: float = _path_length(here) - follow_distance
	if gap <= follow_distance * 0.8:
		excess = 0.0
	if not _moving and excess > start_margin:
		_moving = true
	elif _moving and excess <= 0.02:
		_moving = false

	var wanted: float = clampf(excess * catch_up_gain, 0.0, max_speed) if _moving else 0.0
	_speed = move_toward(_speed, wanted, acceleration * delta)
	if _speed > 0.05:
		_advance(_speed * delta, here, delta)
	elif gap < personal_space:
		_give_way(here, delta)
	else:
		_stop()


## Anota el recorrido y recorta los bucles (si el Player vuelve sobre sus pasos).
func _record(here: Vector3) -> void:
	if not _trail.is_empty() and _flat_distance(_trail.back(), here) < SPACING:
		return
	for i: int in range(_trail.size() - 1):
		if _flat_distance(_trail[i], here) < SPACING:
			_trail.resize(i + 1)
			break
	_trail.append(here)
	# Si un punto posterior ya está a su lado, se salta los anteriores.
	for i: int in range(_trail.size() - 1, 0, -1):
		if _flat_distance(_trail[i], walker.global_position) < SPACING:
			_trail = _trail.slice(i)
			break


func _path_length(here: Vector3) -> float:
	var total: float = 0.0
	var from: Vector3 = walker.global_position
	for point: Vector3 in _trail:
		total += _flat_distance(from, point)
		from = point
	return total + _flat_distance(from, here)


func _advance(step: float, here: Vector3, delta: float) -> void:
	var start: Vector3 = walker.global_position
	var pos: Vector3 = start
	while step > 0.0001:
		var target: Vector3 = _trail[0] if not _trail.is_empty() else here
		var offset: Vector3 = target - pos
		offset.y = 0.0
		var dist: float = offset.length()
		if dist <= step:
			pos = Vector3(target.x, pos.y, target.z)
			step -= dist
			if _trail.is_empty():
				break
			pos.y = _trail[0].y
			_trail.remove_at(0)
		else:
			pos += offset / dist * step
			step = 0.0
	walker.global_position = pos
	var motion: Vector3 = (pos - start) / delta
	motion.y = 0.0
	walker.drive(motion, walk_anim_speed)


## Paso lateral para no quedarse encima del Player (respeta paredes y muebles).
func _give_way(here: Vector3, delta: float) -> void:
	var away: Vector3 = walker.global_position - here
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
	var heading: Vector3 = Vector3(_player.velocity.x, 0.0, _player.velocity.z)
	if heading.length() > 0.1:
		var side: Vector3 = heading.normalized().cross(Vector3.UP)
		away = (away + side * (1.0 if side.dot(away) >= 0.0 else -1.0)).normalized()
	var before: Vector3 = walker.global_position
	walker.move_and_collide(away * yield_speed * delta)
	var motion: Vector3 = (walker.global_position - before) / delta
	motion.y = 0.0
	walker.drive(motion, walk_anim_speed)


func _stop() -> void:
	_speed = 0.0
	_moving = false
	walker.drive(Vector3.ZERO, walk_anim_speed)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
