class_name Footsteps
extends AudioStreamPlayer
## Pasos del personaje: suena una pisada cada `stride` metros recorridos (también en paseos de cinemática).
## La superficie sale de `LevelRoot.footstep_surface` de la escena actual (o de `surface_override`).
## Hijo directo del CharacterBody3D del Player; no toca su movimiento ni sus señales.

signal stepped(surface: StringName)

const SURFACE_WOOD: StringName = &"wood"
const SURFACE_TILE: StringName = &"tile"
const SURFACE_ASPHALT: StringName = &"asphalt"

@export var wood_steps: Array[AudioStream] = []
@export var tile_steps: Array[AudioStream] = []
@export var asphalt_steps: Array[AudioStream] = []
## Vacío = la de la escena (LevelRoot.footstep_surface); si tampoco hay, `fallback_surface`.
@export var surface_override: StringName = &""
@export var fallback_surface: StringName = SURFACE_WOOD
## Metros entre pisadas: 0,85 m a 3,6 m/s = una pisada cada ~0,235 s, igual que el ciclo de
## andar del sprite (4 fotogramas a 8,5 fps, dos pisadas por ciclo).
@export var stride: float = 0.85
## Saltos mayores que esto en un fotograma son teletransportes (puertas, cargar partida): no cuentan.
@export var teleport_distance: float = 0.6
@export var pitch_range: Vector2 = Vector2(0.92, 1.08)
@export var volume_range_db: Vector2 = Vector2(-13.0, -10.0)

var _body: Node3D
var _last_position: Vector3 = Vector3.ZERO
var _travelled: float = 0.0
var _last_index: int = -1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if bus == &"Master" and AudioServer.get_bus_index(&"SFX") >= 0:
		bus = &"SFX"
	_body = get_parent() as Node3D
	if _body != null:
		_last_position = _body.global_position
	# Primera pisada a mitad de zancada: al arrancar a andar suena enseguida.
	_travelled = stride * 0.5


func _physics_process(_delta: float) -> void:
	if _body == null or not is_instance_valid(_body):
		return
	var now: Vector3 = _body.global_position
	var step: Vector3 = now - _last_position
	_last_position = now
	step.y = 0.0
	var moved: float = step.length()
	if moved > teleport_distance or not _body.is_visible_in_tree():
		_travelled = stride * 0.5
		return
	if moved < 0.0005:
		# Parado: la siguiente pisada llega rápido al volver a andar.
		_travelled = maxf(_travelled, stride * 0.5)
		return
	_travelled += moved
	if _travelled >= stride:
		_travelled = fmod(_travelled, stride)
		_play_step()


func current_surface() -> StringName:
	if not surface_override.is_empty():
		return surface_override
	var level: LevelRoot = get_tree().current_scene as LevelRoot
	if level != null and not level.footstep_surface.is_empty():
		return level.footstep_surface
	return fallback_surface


func _play_step() -> void:
	var surface: StringName = current_surface()
	var pool: Array[AudioStream] = _pool_for(surface)
	if pool.is_empty():
		return
	var index: int = _rng.randi() % pool.size()
	if pool.size() > 1 and index == _last_index:
		index = (index + 1) % pool.size() # Nunca la misma pisada dos veces seguidas.
	_last_index = index
	stream = pool[index]
	pitch_scale = _rng.randf_range(pitch_range.x, pitch_range.y)
	volume_db = _rng.randf_range(volume_range_db.x, volume_range_db.y)
	play()
	stepped.emit(surface)


func _pool_for(surface: StringName) -> Array[AudioStream]:
	match surface:
		SURFACE_TILE:
			return tile_steps
		SURFACE_ASPHALT:
			return asphalt_steps
		_:
			return wood_steps
