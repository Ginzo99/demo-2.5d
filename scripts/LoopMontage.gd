class_name LoopMontage
extends Node
## Bucle 3: al terminar el desayuno (mamá le recuerda el examen de mates), Evan se asusta y el día
## entero se repite en un montaje cada vez más rápido: clips reales del día (vídeo .ogv grabado del juego,
## un escenario por clip, sin UI) con movimientos de cámara (acercamientos a Evan, barridos, zooms bruscos), etalonaje de recuerdo que se vuelve rojo,
## rebobinados entre vueltas, tic-tac y latidos que se aceleran → negro → despertador → bucle 4.

signal montage_started
signal montage_finished

const SHOT_DIR: String = "res://assets/cinematics/loop_montage/"
const GRADE_SHADER: String = "res://assets/shaders/memory_grade.gdshader"
const FILM_SHADER: String = "res://assets/shaders/film_overlay.gdshader"
const LAYER: int = 150
const MIX_RATE: int = 22050
const CREAM: Color = Color("f3e6c4")
## [clip .ogv, foco de Evan en pantalla (0-1), ¿primer plano extra en la 1ª vuelta?]
const SHOTS: Array = [
	["01_wake", Vector2(0.28, 0.45), true],
	["02_bathroom", Vector2(0.31, 0.46), false],
	["03_breakfast", Vector2(0.15, 0.51), false],
	["04_street", Vector2(0.44, 0.41), false],
	["05_bus", Vector2(0.49, 0.48), false],
	["06_school_street", Vector2(0.5, 0.53), false],
	["07_hall", Vector2(0.76, 0.5), false],
	["08_classroom", Vector2(0.62, 0.45), false],
	["09_bench", Vector2(0.5, 0.52), true],
	["10_bus_home", Vector2(0.49, 0.48), false],
	["11_street_evening", Vector2(0.6, 0.63), false],
	["12_bakery", Vector2(0.51, 0.49), false],
	["13_mom_evening", Vector2(0.15, 0.53), true],
	["14_bed", Vector2(0.28, 0.46), true],
]

@export var trigger_flag: String = "breakfast_done"
@export var montage_loop: int = 3
## Se pone al empezar: bloquea los gritos de «¡al autobús!» mientras dura.
@export var block_flags: PackedStringArray = PackedStringArray(["went_outside"])
@export var player: PlayerController
## Lo que piensa Evan al oír «examen de matemáticas», antes del montaje.
@export var worry_lines: PackedStringArray = PackedStringArray()
## Un pensamiento (clave) tras cada vuelta del montaje, sobre negro (vacío = ninguno).
@export var pass_lines: PackedStringArray = PackedStringArray()
## Duración de cada plano en cada vuelta (cada vez más rápido).
@export var pass_durations: PackedFloat32Array = PackedFloat32Array([1.75, 0.62, 0.3, 0.14, 0.07, 0.04])
## Velocidad de reproducción de los clips en cada vuelta (el día va «en avance rápido»).
@export var pass_speeds: PackedFloat32Array = PackedFloat32Array([1.0, 1.35, 1.7, 2.0, 2.0, 2.0])
@export var closeup_duration: float = 1.3
@export var surprise_sfx: AudioStream = preload("res://assets/audio/sfx/surprise.ogg")
@export var surprise_color: Color = Color("ffe08a")
## Escena de la vuelta siguiente (Evan despierta atrapado).
@export_file("*.tscn") var next_scene: String = "res://scenes/levels/bedroom.tscn"

var _running: bool = false
var _layer: CanvasLayer
var _img: TextureRect
var _grade: ShaderMaterial
var _film: ShaderMaterial
var _bars: Array[ColorRect] = []
var _subtitle: Label
var _clips: Array[VideoStreamPlayer] = []
var _active: int = -1
var _move: Tween
var _sfx: AudioStreamPlayer
var _beat: AudioStreamPlayer
var _drone: AudioStreamPlayer
var _tick: AudioStreamWAV
var _heart: AudioStreamWAV
var _whoosh: AudioStreamWAV
var _alarm: AudioStreamWAV
var _heart_gap: float = 1.1
var _heart_clock: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	if SaveManager.get_loop_count() != montage_loop:
		return
	SaveManager.flag_changed.connect(_on_flag_changed)
	if SaveManager.get_flag(trigger_flag, false) == true:
		_start.call_deferred()


func _process(delta: float) -> void:
	if not _running or _beat == null:
		return
	_heart_clock -= delta
	if _heart_clock <= 0.0:
		_heart_clock = _heart_gap
		_beat.play()


func is_running() -> bool:
	return _running


func _on_flag_changed(key: String, value: Variant) -> void:
	if key == trigger_flag and value == true:
		_start()


func _start() -> void:
	if _running:
		return
	_running = true
	add_to_group(PauseMenu.LOCK_GROUP)
	montage_started.emit()
	GlitchFX.suppress_ambient(self, true)
	for flag: String in block_flags:
		SaveManager.set_flag(flag, true)
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as PlayerController
	if player != null:
		player.set_can_move(false)
		player.velocity = Vector3.ZERO
	await _wait(0.35)
	# «¿Examen de mates?» Saltito de susto.
	if player != null and player.visual != null:
		player.face(&"down")
		await SurpriseEffect.play(player.visual, player.global_position + Vector3(0.0, 1.95, 0.05), surprise_color, 0.22, surprise_sfx)
	await _say(worry_lines)
	if player != null:
		player.set_can_move(false)
	AudioManager.stop_music(1.0)
	GlitchFX.burst(0.7, 0.45)
	await _wait(0.5)
	GlitchFX.play_long_sound(-10.0)
	# Los clips arrancan mientras la imagen se rompe: así ya tienen su primer fotograma al cortar.
	_prepare_clips()
	await GlitchFX.ramp(1.0, 1.1)
	_freeze_all()
	_build()
	GlitchFX.stop_sound()
	GlitchFX.ramp(0.0, 0.5)
	await _run_passes()
	await _finale()


# ------------------------------------------------------------- Montaje

func _run_passes() -> void:
	var count: int = pass_durations.size()
	for p: int in count:
		var stress: float = float(p) / float(maxi(count - 1, 1))
		_grade.set_shader_parameter(&"stress", stress)
		_film.set_shader_parameter(&"stress", stress)
		_heart_gap = lerpf(1.05, 0.34, stress)
		_drone.pitch_scale = lerpf(1.0, 1.6, stress)
		var duration: float = pass_durations[p]
		var speed: float = pass_speeds[mini(p, pass_speeds.size() - 1)] if not pass_speeds.is_empty() else 1.0
		for clip: VideoStreamPlayer in _clips:
			clip.speed_scale = speed
		for i: int in SHOTS.size():
			await _show_shot(i, p, duration)
			if p == 0 and bool(SHOTS[i][2]):
				await _closeup(i, closeup_duration)
		if p < count - 1:
			await _rewind(p)


## Un plano: clip en marcha y movimiento de cámara según la vuelta.
func _show_shot(index: int, pass_index: int, duration: float) -> void:
	var shot: Array = SHOTS[index]
	_activate(index)
	_tick_sfx(pass_index)
	if pass_index >= 3 and _rng.randf() < 0.35:
		GlitchFX.burst(0.35 + 0.15 * float(pass_index - 3), duration * 0.8, false)
	var focus: Vector2 = shot[1]
	var kind: int = (index + pass_index * 2) % 4
	if pass_index >= 2 and index % 3 == 0:
		kind = 3
	_animate(focus, kind, duration, pass_index)
	await _wait(duration)


## Primer plano sobre Evan (solo en la primera vuelta, en los momentos clave).
func _closeup(index: int, duration: float) -> void:
	var focus: Vector2 = SHOTS[index][1]
	_kill_move()
	_set_frame(focus, 2.1, Vector2.ZERO, 0.0)
	_move = create_tween()
	_move.tween_method(_zoom_step.bind(focus, 2.1, 2.45), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE)
	await _wait(duration)


func _animate(focus: Vector2, kind: int, duration: float, pass_index: int) -> void:
	_kill_move()
	var tilt: float = 0.0
	if pass_index >= 1:
		tilt = (0.012 + 0.01 * float(pass_index)) * (1.0 if _rng.randf() < 0.5 else -1.0)
	_move = create_tween()
	match kind:
		0: # Se acerca despacio a Evan.
			_set_frame(focus, 1.0, Vector2.ZERO, 0.0)
			_move.tween_method(_zoom_step.bind(focus, 1.0, 1.24), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE)
		1: # Se aleja.
			_set_frame(focus, 1.32, Vector2.ZERO, tilt)
			_move.tween_method(_zoom_step.bind(focus, 1.32, 1.06), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		2: # Barrido lateral.
			var side: float = 1.0 if focus.x < 0.5 else -1.0
			_set_frame(focus, 1.18, Vector2(-side * 60.0, 0.0), tilt * 0.5)
			_move.tween_property(_img, "position", Vector2(side * 60.0, 0.0), duration).set_trans(Tween.TRANS_SINE)
		_: # Zoom brusco a Evan a mitad del plano.
			_set_frame(focus, 1.05, Vector2.ZERO, 0.0)
			_move.tween_interval(duration * 0.45)
			_move.tween_callback(_snap_zoom.bind(focus, 1.85 + 0.1 * float(mini(pass_index, 3)), tilt))
			_move.tween_method(_zoom_step.bind(focus, 1.85, 2.0), 0.0, 1.0, duration * 0.55)


func _snap_zoom(focus: Vector2, scale_to: float, tilt: float) -> void:
	_set_frame(focus, scale_to, Vector2.ZERO, tilt)
	_grade.set_shader_parameter(&"flash", 0.35)
	create_tween().tween_method(func(v: float) -> void: _grade.set_shader_parameter(&"flash", v), 0.35, 0.0, 0.12)


func _zoom_step(t: float, focus: Vector2, from: float, to: float) -> void:
	_img.scale = Vector2.ONE * lerpf(from, to, t)


## Escala alrededor del foco (pivote) con desplazamiento y giro.
func _set_frame(focus: Vector2, scale_value: float, offset: Vector2, tilt: float) -> void:
	var size: Vector2 = _img.size
	_img.pivot_offset = size * focus
	_img.scale = Vector2.ONE * scale_value
	_img.position = offset
	_img.rotation = tilt


## El día se rebobina: los planos al revés a toda velocidad, con glitch y sonido de cinta.
func _rewind(pass_index: int) -> void:
	_kill_move()
	_play(_sfx, _whoosh, -6.0, 1.0 + 0.15 * float(pass_index))
	GlitchFX.set_level(0.45)
	_activate(-1)
	for i: int in range(SHOTS.size() - 1, -1, -1):
		_img.texture = _clips[i].get_video_texture()
		_set_frame(SHOTS[i][1], 1.12, Vector2(_rng.randf_range(-30.0, 30.0), 0.0), _rng.randf_range(-0.03, 0.03))
		await _wait(0.035)
	GlitchFX.set_level(0.0)
	if pass_index < pass_lines.size() and not pass_lines[pass_index].is_empty():
		await _black_thought(pass_lines[pass_index])


## Pantalla en negro con un pensamiento de Evan.
func _black_thought(key: String) -> void:
	_img.visible = false
	_subtitle.text = tr(key)
	_subtitle.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(_subtitle, "modulate:a", 1.0, 0.25)
	tween.tween_interval(1.15)
	tween.tween_property(_subtitle, "modulate:a", 0.0, 0.2)
	await tween.finished
	_img.visible = true


## Destellos cada vez más cortos, todo se rompe, corte a negro y suena el despertador.
func _finale() -> void:
	_heart_gap = 0.26
	GlitchFX.ramp(1.0, 1.0)
	for k: int in 14:
		_activate(_rng.randi() % _clips.size())
		_set_frame(Vector2(0.5, 0.5), _rng.randf_range(1.0, 1.6), Vector2.ZERO, _rng.randf_range(-0.06, 0.06))
		_grade.set_shader_parameter(&"flash", 0.6 if k % 2 == 0 else 0.0)
		_tick_sfx(5)
		await _wait(maxf(0.07 - 0.004 * float(k), 0.025))
	# Corte seco.
	FadeOverlay.hold_black(self)
	GlitchFX.clear()
	_running = false
	_drone.stop()
	_beat.stop()
	_layer.visible = false
	for clip: VideoStreamPlayer in _clips:
		clip.stop()
	await _wait(0.5)
	_play(_sfx, _alarm, -4.0, 1.0)
	await _wait(1.9)
	_sfx.stop()
	await _wait(1.0)
	montage_finished.emit()
	TimeLoop.begin_next_loop()
	SaveManager.autosave()
	FadeOverlay.change_scene(next_scene)


# ------------------------------------------------------------- Construcción

func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	add_child(_layer)
	var back: ColorRect = ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(back)

	var stage: Control = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(stage)
	_img = TextureRect.new()
	_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_SCALE
	_img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_grade = ShaderMaterial.new()
	_grade.shader = load(GRADE_SHADER) as Shader
	_img.material = _grade
	stage.add_child(_img)

	var film: ColorRect = ColorRect.new()
	film.set_anchors_preset(Control.PRESET_FULL_RECT)
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film = ShaderMaterial.new()
	_film.shader = load(FILM_SHADER) as Shader
	film.material = _film
	_layer.add_child(film)

	# Franjas de cine.
	for top: bool in [true, false]:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size = Vector2(0.0, 0.0)
		_layer.add_child(bar)
		_bars.append(bar)
	var bar_h: float = get_viewport().get_visible_rect().size.y * 0.11
	var bars: Tween = create_tween()
	bars.tween_method(_set_bars, 0.0, bar_h, 0.6).set_trans(Tween.TRANS_SINE)

	_subtitle = Label.new()
	_subtitle.add_theme_font_size_override(&"font_size", 48)
	_subtitle.add_theme_color_override(&"font_color", CREAM)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_subtitle.modulate.a = 0.0
	_layer.add_child(_subtitle)

	_tick = _make_tick()
	_heart = _make_heartbeat()
	_whoosh = _make_whoosh()
	_alarm = _make_alarm()
	_sfx = _make_player()
	_beat = _make_player()
	_beat.stream = _heart
	_beat.volume_db = -3.0
	_drone = _make_player()
	_drone.stream = _make_drone()
	_drone.volume_db = -12.0
	_drone.play()
	_heart_clock = 0.3


## Pone en marcha el clip `index` (los demás quedan en pausa en su fotograma) y lo pinta en _img.
## -1 = congela todos.
func _activate(index: int) -> void:
	if _active >= 0 and _active < _clips.size() and _active != index:
		_clips[_active].paused = true
	_active = index
	if index < 0:
		return
	var clip: VideoStreamPlayer = _clips[index]
	clip.paused = false
	_img.texture = clip.get_video_texture()


## Reproductores de los clips en una capa propia, transparentes (siguen decodificando); su textura
## se pinta en _img para poder moverla, acercarla y etalonarla.
func _prepare_clips() -> void:
	var deck_layer: CanvasLayer = CanvasLayer.new()
	deck_layer.layer = -20
	add_child(deck_layer)
	var deck: Control = Control.new()
	deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck.modulate.a = 0.0
	deck_layer.add_child(deck)
	for shot: Array in SHOTS:
		var clip: VideoStreamPlayer = VideoStreamPlayer.new()
		clip.stream = load(SHOT_DIR + str(shot[0]) + ".ogv") as VideoStream
		clip.loop = true
		clip.volume_db = -80.0
		clip.size = Vector2(4.0, 4.0)
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deck.add_child(clip)
		clip.play()
		_clips.append(clip)


## Tras arrancar todos los clips (para que tengan ya su primer fotograma), los deja en pausa.
func _freeze_all() -> void:
	for clip: VideoStreamPlayer in _clips:
		clip.paused = true


func _set_bars(height: float) -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	_bars[0].position = Vector2.ZERO
	_bars[0].size = Vector2(size.x, height)
	_bars[1].position = Vector2(0.0, size.y - height)
	_bars[1].size = Vector2(size.x, height)


func _make_player() -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(p)
	return p


func _tick_sfx(pass_index: int) -> void:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = _sfx.bus
	p.stream = _tick
	p.volume_db = -8.0 + float(mini(pass_index, 4))
	p.pitch_scale = 1.0 + 0.08 * float(pass_index) + _rng.randf_range(-0.03, 0.03)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _play(p: AudioStreamPlayer, stream: AudioStream, volume_db: float, pitch: float) -> void:
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _kill_move() -> void:
	if _move != null and _move.is_valid():
		_move.kill()


func _say(lines: PackedStringArray) -> void:
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, "Evan"), player):
		await box.dialogue_finished


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# ------------------------------------------------------------- Sonido sintetizado

## Tic de reloj: clic seco.
func _make_tick() -> AudioStreamWAV:
	var n: int = int(0.05 * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		mix[i] = (sin(TAU * 2300.0 * t) * 0.5 + _rng.randf_range(-0.4, 0.4) * exp(-t * 400.0)) * exp(-t * 90.0)
	return _to_wav(mix)


## Latido: «pum-pum» grave.
func _make_heartbeat() -> AudioStreamWAV:
	var n: int = int(0.5 * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		var a: float = sin(TAU * 52.0 * t) * exp(-t * 22.0)
		var t2: float = t - 0.2
		var b: float = sin(TAU * 46.0 * t2) * exp(-t2 * 26.0) * 0.75 if t2 > 0.0 else 0.0
		mix[i] = (a + b) * 0.9
	return _to_wav(mix)


## Cinta rebobinando: ruido filtrado que sube de tono.
func _make_whoosh() -> AudioStreamWAV:
	var n: int = int(0.65 * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(n)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in n:
		var p: float = float(i) / n
		var k: float = lerpf(0.04, 0.5, p)
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * k
		phase += lerpf(90.0, 900.0, p * p) / MIX_RATE
		var squeal: float = sin(TAU * phase) * 0.15
		mix[i] = (lp * 0.8 + squeal) * sin(p * PI)
	return _to_wav(mix)


## Despertador digital: pitidos dobles.
func _make_alarm() -> AudioStreamWAV:
	var n: int = int(1.9 * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		var cycle: float = fmod(t, 0.5)
		var on: bool = cycle < 0.08 or (cycle > 0.13 and cycle < 0.21)
		var sq: float = 1.0 if fmod(t * 1760.0, 1.0) < 0.5 else -1.0
		mix[i] = sq * 0.28 if on else 0.0
	return _to_wav(mix)


## Zumbido grave de fondo, en bucle.
func _make_drone() -> AudioStreamWAV:
	var seconds: float = 4.0
	var n: int = int(seconds * MIX_RATE)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(n)
	for i: int in n:
		var t: float = float(i) / MIX_RATE
		mix[i] = (sin(TAU * 55.0 * t) * 0.35 + sin(TAU * 55.5 * t) * 0.3 + sin(TAU * 110.0 * t) * 0.1) * 0.8
	var wav: AudioStreamWAV = _to_wav(mix)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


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
