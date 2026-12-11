class_name PushBarMinigame
extends CanvasLayer
## Minijuego de la barra (solo la barra, junto al personaje, sin textos): un indicador sube y baja y hay
## que pulsar (E / Enter / Espacio / A del mando) cuando está dentro de la zona roja.
## Tres intentos: clavar los tres = perfect; un fallo termina la partida.
## Solo se muestra texto en el cartel final. Se construye en código; llama a start().

signal started
signal attempt_judged(hit: bool, attempt: int)
signal finished(perfect: bool)

const INK: Color = Color("2b2d42")
const CREAM: Color = Color(0.95, 0.92, 0.84)
const GOLD: Color = Color(1.0, 0.82, 0.35)
const RED: Color = Color("e8453c")
const RED_DARK: Color = Color("9e2a26")
const MISS_COLOR: Color = Color("e8645a")
const TRACK: Color = Color(0.12, 0.12, 0.18)

const BAR_SIZE: Vector2 = Vector2(14.0, 170.0)
const BOARD_SIZE: Vector2 = Vector2(48.0, 186.0)

@export_group("Dificultad")
## Aciertos seguidos necesarios para el perfect.
@export_range(1, 10) var attempts: int = 3
## Altura de la zona roja (fracción de la barra) en cada intento; el último valor se repite.
@export var zone_sizes: PackedFloat32Array = PackedFloat32Array([0.3, 0.26, 0.22])
## Recorridos completos de la barra por segundo en cada intento.
@export var speeds: PackedFloat32Array = PackedFloat32Array([0.5, 0.62, 0.75])
## Margen extra (fracción de la barra) que cuenta como dentro.
@export var tolerance: float = 0.03
## Pausa tras cada pulsación (se ve dónde se ha quedado el indicador).
@export var freeze_time: float = 0.55
## Pausa antes de que empiece a moverse (el indicador parpadea).
@export var ready_time: float = 0.9

@export_group("Posición")
## Nodo 3D junto al que aparece la barra (a su izquierda en pantalla). Vacío = borde izquierdo.
@export var follow_target: Node3D
## Punto del objetivo al que se alinea la barra (en metros, relativo a él).
@export var follow_offset: Vector3 = Vector3(0.0, 0.8, 0.0)
## Separación horizontal entre la barra y el objetivo (px).
@export var follow_gap: float = 70.0
## Distancia al borde izquierdo si no hay objetivo (px).
@export var margin_left: float = 48.0

@export_group("Resultado")
@export var perfect_text: String = "PUSHBAR_PERFECT"
@export var fail_text: String = "PUSHBAR_FAIL"
@export var result_hold: float = 2.6

@export_group("Audio")
@export var hit_sfx: AudioStream = preload("res://assets/audio/sfx/pushbar_hit.ogg")
@export var miss_sfx: AudioStream = preload("res://assets/audio/sfx/pushbar_miss.ogg")
@export var perfect_sfx: AudioStream = preload("res://assets/audio/sfx/pushbar_perfect.ogg")
@export var fail_sfx: AudioStream = preload("res://assets/audio/sfx/pushbar_fail.ogg")
enum Phase { IDLE, READY, MOVING, FROZEN, RESULT }

var _phase: Phase = Phase.IDLE
var _attempt: int = 0
var _results: Array[bool] = []
## Posición del indicador: 0 = abajo, 1 = arriba.
var _pos: float = 0.0
var _dir: float = 1.0
var _zone_center: float = 0.5
var _zone_size: float = 0.3
var _timer: float = 0.0
var _flash: float = 0.0
var _shake: float = 0.0

var _root: Control
var _card: PanelContainer
var _board: Control
var _result_label: Label


func _ready() -> void:
	add_to_group(&"glitch_quiet") # Sin glitches ambientales mientras se ve.
	layer = 95
	_build()
	_root.hide()
	set_process(false)


func is_active() -> bool:
	return _phase != Phase.IDLE


func start() -> void:
	_attempt = 0
	_results.clear()
	_pos = 0.0
	_dir = 1.0
	_setup_attempt()
	_phase = Phase.READY
	_timer = ready_time
	_result_label.hide()
	_root.show()
	_root.modulate.a = 0.0
	_card.scale = Vector2(0.85, 0.85)
	_card.modulate.a = 1.0
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_root, "modulate:a", 1.0, 0.25)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.35)
	set_process(true)
	_place_card.call_deferred()
	started.emit()


# --------------------------------------------------------------- Bucle

func _process(delta: float) -> void:
	_flash = maxf(_flash - delta * 3.0, 0.0)
	_shake = maxf(_shake - delta * 4.0, 0.0)
	match _phase:
		Phase.READY:
			_timer -= delta
			if _timer <= 0.0:
				_phase = Phase.MOVING
		Phase.MOVING:
			_move(delta)
		Phase.FROZEN:
			_timer -= delta
			if _timer <= 0.0:
				_next_attempt()
	_place_card()
	_board.position.x = sin(Time.get_ticks_msec() * 0.08) * 5.0 * _shake
	_board.queue_redraw()


func _move(delta: float) -> void:
	var speed: float = _pick(speeds, _attempt) * 2.0 # Ida y vuelta = 2 recorridos.
	_pos += _dir * speed * delta
	if _pos >= 1.0:
		_pos = 2.0 - _pos
		_dir = -1.0
	elif _pos <= 0.0:
		_pos = -_pos
		_dir = 1.0


func _input(event: InputEvent) -> void:
	if _phase != Phase.MOVING or event.is_echo():
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_press()


func _press() -> void:
	var hit: bool = absf(_pos - _zone_center) <= _zone_size * 0.5 + tolerance
	_results.append(hit)
	_flash = 1.0
	if hit:
		AudioManager.play_sfx(hit_sfx, -4.0, 1.0 + 0.08 * float(_attempt))
	else:
		_shake = 1.0
		AudioManager.play_sfx(miss_sfx, -4.0)
	attempt_judged.emit(hit, _attempt)
	_phase = Phase.FROZEN
	_timer = freeze_time


func _next_attempt() -> void:
	if not _results.back() or _results.size() >= attempts:
		_finish(_results.size() >= attempts and not _results.has(false))
		return
	_attempt += 1
	_setup_attempt()
	_phase = Phase.MOVING


func _setup_attempt() -> void:
	_zone_size = _pick(zone_sizes, _attempt)
	var half: float = _zone_size * 0.5
	# Zona en una altura nueva, lejos de donde está ahora el indicador.
	var c: float = randf_range(0.15 + half, 0.9 - half)
	for i: int in 6:
		if absf(c - _pos) > 0.25:
			break
		c = randf_range(0.15 + half, 0.9 - half)
	_zone_center = c


func _pick(values: PackedFloat32Array, index: int) -> float:
	if values.is_empty():
		return 1.0
	return values[mini(index, values.size() - 1)]


func _finish(perfect: bool) -> void:
	_phase = Phase.RESULT
	_result_label.text = tr(perfect_text if perfect else fail_text)
	_result_label.add_theme_color_override(&"font_color", GOLD if perfect else Color(0.72, 0.78, 0.9))
	_result_label.show()
	_result_label.pivot_offset = _result_label.size * 0.5
	_result_label.modulate.a = 0.0
	AudioManager.play_sfx(perfect_sfx if perfect else fail_sfx)
	create_tween().tween_property(_card, "modulate:a", 0.0, 0.25)
	var tw: Tween = create_tween()
	if perfect:
		_result_label.scale = Vector2(0.3, 0.3)
		_result_label.rotation = -0.2
		tw.set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_result_label, "modulate:a", 1.0, 0.2)
		tw.tween_property(_result_label, "scale", Vector2.ONE, 0.45)
		tw.tween_property(_result_label, "rotation", 0.0, 0.45)
		_spawn_confetti()
		var wiggle: Tween = create_tween().set_loops(4)
		wiggle.tween_property(_result_label, "rotation", 0.05, 0.12)
		wiggle.tween_property(_result_label, "rotation", -0.05, 0.12)
		wiggle.finished.connect(func() -> void: _result_label.rotation = 0.0)
	else:
		_result_label.scale = Vector2.ONE
		_result_label.position.y -= 30.0
		tw.set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(_result_label, "modulate:a", 1.0, 0.5)
		tw.tween_property(_result_label, "position:y", _result_label.position.y + 30.0, 1.2)
	var out: Tween = create_tween()
	out.tween_interval(result_hold)
	out.tween_property(_root, "modulate:a", 0.0, 0.35)
	out.tween_callback(_close.bind(perfect))


func _close(perfect: bool) -> void:
	_phase = Phase.IDLE
	set_process(false)
	_root.hide()
	_place_result_label()
	finished.emit(perfect)


# --------------------------------------------------------------- Dibujo

func _draw_board() -> void:
	var bar: Rect2 = Rect2(Vector2(17.0, 8.0), BAR_SIZE)
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var last_hit: bool = not _results.is_empty() and _results.back()
	var frame_col: Color = CREAM
	if _phase == Phase.FROZEN:
		frame_col = CREAM.lerp(GOLD if last_hit else MISS_COLOR, _flash)
	_board.draw_rect(bar.grow(4.0), INK)
	_board.draw_rect(bar.grow(2.0), Color(frame_col, 0.9))
	_board.draw_rect(bar, TRACK)
	# Zona roja.
	var zy0: float = _to_y(bar, _zone_center + _zone_size * 0.5)
	var zy1: float = _to_y(bar, _zone_center - _zone_size * 0.5)
	var zone: Rect2 = Rect2(bar.position.x, zy0, bar.size.x, zy1 - zy0)
	_board.draw_rect(zone, RED.lerp(RED_DARK, 0.3 * pulse))
	_board.draw_rect(Rect2(zone.position, Vector2(zone.size.x, 2.0)), RED.lightened(0.3))
	# Indicador (parpadea mientras se prepara).
	var visible_marker: bool = _phase != Phase.READY or fmod(_timer, 0.3) > 0.12
	if visible_marker:
		var col: Color = CREAM
		if _phase == Phase.FROZEN:
			col = GOLD if last_hit else MISS_COLOR
		var my: float = _to_y(bar, _pos)
		var marker: Rect2 = Rect2(bar.position.x - 5.0, my - 2.0, bar.size.x + 10.0, 4.0)
		if _flash > 0.0:
			_board.draw_rect(marker.grow(2.0 + 5.0 * _flash), Color(col, 0.35 * _flash))
		_board.draw_rect(marker.grow(2.0), INK)
		_board.draw_rect(marker, col)


func _to_y(bar: Rect2, t: float) -> float:
	return bar.end.y - clampf(t, 0.0, 1.0) * bar.size.y


func _spawn_confetti() -> void:
	var colors: Array[Color] = [RED, GOLD, Color("3f8fd8"), Color("6db872"), CREAM]
	var origin: Vector2 = _root.size * Vector2(0.5, 0.2)
	for i: int in 40:
		var bit: ColorRect = ColorRect.new()
		bit.color = colors[i % colors.size()]
		bit.size = Vector2(8.0, 8.0)
		bit.position = origin
		bit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(bit)
		var angle: float = randf() * TAU
		var dist: float = randf_range(160.0, 420.0)
		var target: Vector2 = origin + Vector2(cos(angle), sin(angle) * 0.7) * dist + Vector2(0.0, 160.0)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(bit, "position", target, randf_range(0.8, 1.4)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "rotation", randf_range(-6.0, 6.0), 1.4)
		tw.tween_property(bit, "modulate:a", 0.0, 0.5).set_delay(1.2)
		tw.chain().tween_callback(bit.queue_free)


# --------------------------------------------------------------- Construcción

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_card = PanelContainer.new()
	_card.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new()) # Sin fondo: solo la barra.
	_card.resized.connect(func() -> void: _card.pivot_offset = _card.size * 0.5)
	_root.add_child(_card)

	var board_holder: Control = Control.new()
	board_holder.custom_minimum_size = BOARD_SIZE
	board_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(board_holder)
	_board = Control.new()
	_board.size = BOARD_SIZE
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	board_holder.add_child(_board)

	_result_label = Label.new()
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_label.add_theme_font_size_override(&"font_size", 72)
	_result_label.add_theme_color_override(&"font_color", GOLD)
	_result_label.add_theme_color_override(&"font_outline_color", INK)
	_result_label.add_theme_constant_override(&"outline_size", 12)
	_root.add_child(_result_label)
	_place_result_label()
	_result_label.hide()


## Cartel de resultado: a todo el ancho, en el tercio superior (no tapa al personaje).
func _place_result_label() -> void:
	_result_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_label.anchor_bottom = 0.34
	_result_label.offset_bottom = 0.0


## Coloca la barra a la izquierda del objetivo en pantalla (o pegada al borde si no hay).
func _place_card() -> void:
	var view: Vector2 = _root.size
	var card: Vector2 = _card.get_combined_minimum_size()
	var pos: Vector2 = Vector2(margin_left, (view.y - card.y) * 0.5)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if follow_target != null and is_instance_valid(follow_target) and cam != null:
		var world: Vector3 = follow_target.global_position + follow_offset
		if not cam.is_position_behind(world):
			var screen: Vector2 = cam.unproject_position(world)
			screen *= view / get_viewport().get_visible_rect().size
			pos = Vector2(screen.x - follow_gap - card.x, screen.y - card.y * 0.5)
	pos.x = clampf(pos.x, 8.0, view.x - card.x - 8.0)
	pos.y = clampf(pos.y, 8.0, view.y - card.y - 8.0)
	_card.position = pos.round()
