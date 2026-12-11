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
## Ajuste global (NPC: negativo para que se oigan por debajo de los pasos de Evan).
@export var volume_offset_db: float = 0.0
## Ajuste por superficie: la calle sonaba demasiado fuerte comparada con el interior.
@export var asphalt_offset_db: float = -4.0
@export var tile_offset_db: float = -1.0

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
	volume_db = _rng.randf_range(volume_range_db.x, volume_range_db.y) + volume_offset_db + _surface_offset(surface)
	play()
	stepped.emit(surface)


func _surface_offset(surface: StringName) -> float:
	match surface:
		SURFACE_ASPHALT:
			return asphalt_offset_db
		SURFACE_TILE:
			return tile_offset_db
	return 0.0


## Si no se asignaron pisadas en el inspector (NPC creados por código) usa las del juego.
func _pool_for(surface: StringName) -> Array[AudioStream]:
	var pool: Array[AudioStream]
	match surface:
		SURFACE_TILE:
			pool = tile_steps
		SURFACE_ASPHALT:
			pool = asphalt_steps
		_:
			pool = wood_steps
	if pool.is_empty():
		pool = _default_pool(surface)
	return pool


static func _default_pool(surface: StringName) -> Array[AudioStream]:
	var prefix: String = "res://assets/audio/sfx/footstep_%s_" % (surface if surface in [SURFACE_TILE, SURFACE_ASPHALT] else SURFACE_WOOD)
	var out: Array[AudioStream] = []
	for i: int in range(1, 4):
		var path: String = prefix + str(i) + ".ogg"
		if ResourceLoader.exists(path):
			out.append(load(path) as AudioStream)
	return out


## Crea unos pasos para un NPC (más bajos que los del jugador). Idempotente.
static func attach_to(body: Node3D, offset_db: float = -7.0) -> Footsteps:
	for c: Node in body.get_children():
		if c is Footsteps:
			return c as Footsteps
	var f: Footsteps = Footsteps.new()
	f.name = "Footsteps"
	f.volume_offset_db = offset_db
	f.bus = &"SFX"
	body.add_child(f)
	return f
