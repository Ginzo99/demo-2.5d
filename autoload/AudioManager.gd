extends Node
## Música con crossfade (2 AudioStreamPlayer) + pool de SFX.
## Música por escena: si el nodo raíz de la escena tiene
## `@export var scene_music: AudioStream`, suena automáticamente al cambiar de escena.

signal music_changed(stream: AudioStream)

const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"SFX"
const SILENT_LINEAR: float = 0.0
const SILENT_DB: float = -80.0
const SCENE_MUSIC_PROPERTY: StringName = &"scene_music"

@export var default_crossfade: float = 1.5
@export var sfx_pool_size: int = 8

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_music: AudioStreamPlayer
var _current_music: AudioStream = null
var _fade_tween: Tween
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # La música sigue sonando en pausa.
	_music_a = _create_player("MusicA", MUSIC_BUS)
	_music_b = _create_player("MusicB", MUSIC_BUS)
	_active_music = _music_a
	for i: int in sfx_pool_size:
		_sfx_pool.append(_create_player("SFX_%d" % i, SFX_BUS))

	get_tree().scene_changed.connect(_on_scene_changed)
	_on_scene_changed.call_deferred() # Escena principal al arrancar.


# ------------------------------------------------------------------ Música

func play_music(stream: AudioStream, fade_time: float = -1.0, volume_db: float = 0.0) -> void:
	var fade: float = default_crossfade if fade_time < 0.0 else fade_time
	if stream == null:
		stop_music(fade)
		return
	if _current_music == stream and _active_music.playing:
		return

	_kill_fade()
	var outgoing: AudioStreamPlayer = _active_music
	var incoming: AudioStreamPlayer = _music_b if outgoing == _music_a else _music_a

	incoming.stream = stream
	incoming.volume_db = SILENT_DB if fade > 0.0 else volume_db
	incoming.play()
	_active_music = incoming
	_current_music = stream
	music_changed.emit(stream)

	if fade <= 0.0:
		outgoing.stop()
		return

	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_method(_set_player_linear.bind(incoming), SILENT_LINEAR, db_to_linear(volume_db), fade)
	if outgoing.playing:
		_fade_tween.tween_method(_set_player_linear.bind(outgoing), db_to_linear(outgoing.volume_db), SILENT_LINEAR, fade)
	_fade_tween.chain().tween_callback(outgoing.stop)


func stop_music(fade_time: float = -1.0) -> void:
	var fade: float = default_crossfade if fade_time < 0.0 else fade_time
	_kill_fade()
	var a: AudioStreamPlayer = _music_a
	var b: AudioStreamPlayer = _music_b
	if fade <= 0.0:
		a.stop()
		b.stop()
	else:
		_fade_tween = create_tween().set_parallel(true)
		for p: AudioStreamPlayer in [a, b]:
			if p.playing:
				_fade_tween.tween_method(_set_player_linear.bind(p), db_to_linear(p.volume_db), SILENT_LINEAR, fade)
		_fade_tween.chain().tween_callback(func() -> void:
			a.stop()
			b.stop())
	_current_music = null
	music_changed.emit(null)


func is_music_playing() -> bool:
	return _current_music != null and _active_music.playing


func get_current_music() -> AudioStream:
	return _current_music


# -------------------------------------------------------------------- SFX

func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, pitch_variation: float = 0.0) -> AudioStreamPlayer:
	if stream == null:
		return null
	var player: AudioStreamPlayer = _get_free_sfx_player()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = maxf(0.01, pitch + randf_range(-pitch_variation, pitch_variation))
	player.play()
	return player


## SFX posicional en el mundo 3D (pasos, objetos). Se libera al terminar.
func play_sfx_at(stream: AudioStream, world_position: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	var scene: Node = get_tree().current_scene
	if stream == null or scene == null:
		return null
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = SFX_BUS
	player.volume_db = volume_db
	scene.add_child(player)
	player.global_position = world_position
	player.finished.connect(player.queue_free)
	player.play()
	return player


func stop_all_sfx() -> void:
	for p: AudioStreamPlayer in _sfx_pool:
		p.stop()


# --------------------------------------------------------------- Internos

func _on_scene_changed() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var music: Variant = scene.get(SCENE_MUSIC_PROPERTY)
	if music is AudioStream:
		play_music(music as AudioStream)


func _create_player(player_name: String, bus: StringName) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.name = player_name
	p.bus = bus
	add_child(p)
	return p


func _get_free_sfx_player() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _sfx_pool:
		if not p.playing:
			return p
	# Todos ocupados: reutiliza en round-robin.
	var p: AudioStreamPlayer = _sfx_pool[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_pool.size()
	return p


func _set_player_linear(value: float, player: AudioStreamPlayer) -> void:
	player.volume_db = linear_to_db(maxf(value, 0.0001))


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
