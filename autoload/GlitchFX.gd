extends CanvasLayer
## Glitch de pantalla del bucle temporal (autoload «GlitchFX»).
## - burst(): fallo corto con sonido.
## - ramp(): sube/baja la intensidad poco a poco (al dormirse al final del día).
## - Ambiente: a partir de la 2ª vuelta, pequeños fallos de vez en cuando mientras se juega.
## Por debajo de FadeOverlay (200): el fundido a negro tapa el glitch.

signal burst_played

const LAYER: int = 196
const SHADER_PATH: String = "res://assets/shaders/glitch.gdshader"
const MIX_RATE: int = 22050
const MENU_SCENE_HINT: String = "MainMenu"
const PLAYER_GROUP: StringName = &"player"
## Minijuegos, combate, ordenador, visor...: mientras alguno esté visible no hay glitches ambientales.
const QUIET_GROUP: StringName = &"glitch_quiet"

## Primera vuelta con glitches ambientales.
@export var ambient_from_loop: int = 2
@export var ambient_min_gap: float = 16.0
@export var ambient_max_gap: float = 38.0
@export var ambient_strength: Vector2 = Vector2(0.22, 0.5)
@export var ambient_duration: Vector2 = Vector2(0.12, 0.38)
## Probabilidad de un fallo nada más entrar en una escena (vuelta ≥ ambient_from_loop).
@export_range(0.0, 1.0) var enter_chance: float = 0.45
@export var burst_volume_db: float = -11.0
@export_group("Sonidos")
## Fallos cortos grabados (CC0); si la lista está vacía se sintetizan.
@export var burst_sfx: Array[AudioStream] = [
	preload("res://assets/audio/sfx/glitch_burst_1.ogg"),
	preload("res://assets/audio/sfx/glitch_burst_2.ogg"),
	preload("res://assets/audio/sfx/glitch_burst_3.ogg"),
]
## Fallo largo y creciente (fin del día); si es null se sintetiza.
@export var long_sfx: AudioStream = preload("res://assets/audio/sfx/glitch_long.ogg")
@export_group("")

var _rect: ColorRect
var _material: ShaderMaterial
var _base: float = 0.0
var _burst: float = 0.0
var _ramp_tween: Tween
var _burst_tween: Tween
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ambient_timer: float = 0.0
var _suppress: Dictionary = {}
var _short_sounds: Array[AudioStream] = []
var _long_sound: AudioStream
var _player: AudioStreamPlayer


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH) as Shader
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)
	_player = AudioStreamPlayer.new()
	_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(_player)
	for stream: AudioStream in burst_sfx:
		if stream != null:
			_short_sounds.append(stream)
	if _short_sounds.is_empty():
		for i: int in 3:
			_short_sounds.append(_make_burst_sound(0.22 + 0.08 * float(i), 100 + i))
	_long_sound = long_sfx if long_sfx != null else _make_long_sound(3.2)
	get_tree().scene_changed.connect(_on_scene_changed)
	_reset_ambient_timer()
	_apply()


func _process(delta: float) -> void:
	if _rect.visible:
		var size: Vector2 = get_viewport().get_visible_rect().size
		_material.set_shader_parameter(&"pixel_grid", (size / 3.0).floor())
	if not _ambient_allowed():
		return
	_ambient_timer -= delta
	if _ambient_timer <= 0.0:
		_reset_ambient_timer()
		burst(_rng.randf_range(ambient_strength.x, ambient_strength.y), _rng.randf_range(ambient_duration.x, ambient_duration.y))


## Fallo corto: sube de golpe y se apaga en `duration` segundos.
func burst(strength: float = 0.6, duration: float = 0.35, with_sound: bool = true) -> void:
	if _burst_tween != null and _burst_tween.is_valid():
		_burst_tween.kill()
	_burst = clampf(strength, 0.0, 1.0)
	_material.set_shader_parameter(&"seed", _rng.randf_range(0.0, 100.0))
	_apply()
	if with_sound and not _short_sounds.is_empty():
		_play(_short_sounds[_rng.randi() % _short_sounds.size()], burst_volume_db + linear_to_db(maxf(strength, 0.2)), _rng.randf_range(0.85, 1.2))
	_burst_tween = create_tween()
	_burst_tween.tween_interval(duration * 0.55)
	_burst_tween.tween_method(_set_burst, _burst, 0.0, duration * 0.45)
	burst_played.emit()


## Intensidad de fondo (se suma a las ráfagas). Devuelve la señal de fin del tween.
func ramp(to: float, duration: float) -> Signal:
	if _ramp_tween != null and _ramp_tween.is_valid():
		_ramp_tween.kill()
	_ramp_tween = create_tween()
	_ramp_tween.tween_method(_set_base, _base, clampf(to, 0.0, 1.0), maxf(duration, 0.01)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return _ramp_tween.finished


func set_level(value: float) -> void:
	if _ramp_tween != null and _ramp_tween.is_valid():
		_ramp_tween.kill()
	_set_base(value)


func set_blackout(value: float) -> void:
	_material.set_shader_parameter(&"blackout", clampf(value, 0.0, 1.0))


## Sonido largo y creciente (fin del día).
func play_long_sound(volume_db: float = -6.0) -> void:
	_play(_long_sound, volume_db, 1.0)


func stop_sound() -> void:
	_player.stop()


## Todo a cero (intensidad, ráfagas y negro).
func clear() -> void:
	for tween: Tween in [_ramp_tween, _burst_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_base = 0.0
	_burst = 0.0
	set_blackout(0.0)
	_apply()


## Apaga los glitches ambientales mientras `holder` exista (cinemáticas, menús).
func suppress_ambient(holder: Object, on: bool) -> void:
	var id: int = holder.get_instance_id()
	if on:
		_suppress[id] = weakref(holder)
	else:
		_suppress.erase(id)


func level() -> float:
	return clampf(_base + _burst, 0.0, 1.0)


# ------------------------------------------------------------- Internos

func _set_base(value: float) -> void:
	_base = value
	_apply()


func _set_burst(value: float) -> void:
	_burst = value
	_apply()


func _apply() -> void:
	var value: float = level()
	_material.set_shader_parameter(&"intensity", value)
	var black: float = float(_material.get_shader_parameter(&"blackout")) if _material.get_shader_parameter(&"blackout") != null else 0.0
	_rect.visible = value > 0.001 or black > 0.001


func _ambient_allowed() -> bool:
	var tree: SceneTree = get_tree()
	if tree.paused or tree.current_scene == null:
		return false
	if LoopText.loop_count() < ambient_from_loop:
		return false
	if String(tree.current_scene.name).contains(MENU_SCENE_HINT) or tree.get_first_node_in_group(PLAYER_GROUP) == null:
		return false
	for id: int in _suppress.keys():
		var ref: WeakRef = _suppress[id] as WeakRef
		if ref.get_ref() == null:
			_suppress.erase(id)
		else:
			return false
	if FadeOverlay.is_covering():
		return false
	for node: Node in tree.get_nodes_in_group(QUIET_GROUP):
		if node is CanvasLayer and (node as CanvasLayer).visible:
			return false
		if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
			return false
	return _ramp_tween == null or not _ramp_tween.is_valid()


func _reset_ambient_timer() -> void:
	_ambient_timer = _rng.randf_range(ambient_min_gap, ambient_max_gap)


## Al entrar en una escena nueva (vuelta ≥ 2): a veces un fallo nada más llegar.
func _on_scene_changed() -> void:
	if _rng.randf() < enter_chance:
		_ambient_timer = _rng.randf_range(1.2, 2.6)


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	if stream == null:
		return
	_player.stream = stream
	_player.volume_db = volume_db
	_player.pitch_scale = pitch
	_player.play()


# ------------------------------------------------------------- Sonido sintetizado

## Chisporroteo digital: ruido con bitcrush, pitidos cuadrados y cortes.
func _make_burst_sound(seconds: float, seed_value: int) -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var count: int = int(seconds * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(count)
	var hold: float = 0.0
	var hold_left: int = 0
	var segment: int = 0
	var freq: float = 440.0
	var gate: bool = true
	for i: int in count:
		if segment <= 0:
			segment = rng.randi_range(300, 1800)
			freq = rng.randf_range(180.0, 2400.0)
			gate = rng.randf() < 0.78
		segment -= 1
		if hold_left <= 0:
			hold = rng.randf_range(-1.0, 1.0)
			hold_left = rng.randi_range(2, 18)
		hold_left -= 1
		var t: float = float(i) / MIX_RATE
		var square: float = 1.0 if fmod(t * freq, 1.0) < 0.5 else -1.0
		var env: float = (1.0 - float(i) / count) * minf(float(i) / 120.0, 1.0)
		var v: float = (hold * 0.55 + square * 0.3) * env * (1.0 if gate else 0.0)
		mix[i] = floorf(v * 6.0) / 6.0
	return _to_wav(mix)


## Fallo que crece: zumbido grave que sube, ruido cada vez más denso y corte seco al final.
func _make_long_sound(seconds: float) -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	var count: int = int(seconds * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(count)
	var phase: float = 0.0
	var hold: float = 0.0
	var hold_left: int = 0
	var gate_left: int = 0
	var gate: bool = true
	for i: int in count:
		var p: float = float(i) / count
		var freq: float = lerpf(55.0, 420.0, p * p)
		phase += freq / MIX_RATE
		var hum: float = (1.0 if fmod(phase, 1.0) < 0.5 else -1.0) * 0.22
		if hold_left <= 0:
			hold = rng.randf_range(-1.0, 1.0)
			hold_left = int(lerpf(40.0, 2.0, p))
		hold_left -= 1
		if gate_left <= 0:
			gate = rng.randf() < lerpf(0.95, 0.6, p)
			gate_left = rng.randi_range(200, 1400)
		gate_left -= 1
		var noise: float = hold * lerpf(0.05, 0.5, p)
		var env: float = minf(p * 6.0, 1.0) * (1.0 if p < 0.985 else 0.0)
		var v: float = (hum + noise) * env * (1.0 if gate else 0.35)
		mix[i] = floorf(v * 8.0) / 8.0
	return _to_wav(mix)


func _to_wav(mix: PackedFloat32Array) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(mix.size() * 2)
	for i: int in mix.size():
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
