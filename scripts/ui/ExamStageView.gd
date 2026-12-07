class_name ExamStageView
extends Control
## Todo lo visual del examen de ritmo: fondo de pizarra, pista en perspectiva, marcador, reacciones
## de Mr. Harris y Daniel, partículas, carteles y boletín final. Diseño en 1280x720, escalado.

const TITLE_FONT: Font = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const BODY_FONT: Font = preload("res://assets/fonts/VT323-Regular.ttf")

const DESIGN: Vector2 = Vector2(1280.0, 720.0)
const LANE_COLORS: PackedColorArray = [Color("ff5d73"), Color("48b7ff"), Color("5fe08a"), Color("ffc23d")]
const KEY_HINTS: PackedStringArray = ["A", "S", "W", "D"]
const INK: Color = Color("14152a")
const PAPER: Color = Color("fbf3dc")
const CHALK: Color = Color("e9f4ec")
const RED: Color = Color("d6404f")
const GOLD: Color = Color("ffd45e")

# Pista: perspectiva con la línea de golpe cerca del borde inferior.
const CENTER_X: float = 640.0
const HIT_Y: float = 600.0
const HORIZON_Y: float = -170.0
const LANE_WIDTH: float = 122.0
const DEPTH: float = 1.6

const FORMULAS: PackedStringArray = [
	"a² + b² = c²", "∫ x dx", "e^iπ + 1 = 0", "∑ 1/n²", "x = -b±√Δ / 2a", "sin² + cos² = 1",
	"π ≈ 3.14159", "f'(x) = lim", "√-1 = i", "log(ab)", "A = πr²", "n!", "Δ = b² - 4ac", "∞",
]
const TEACHER_IDLE: PackedStringArray = ["Silencio.", "La vista en SU hoja.", "Mmm.", "El reloj corre."]
const TEACHER_GOOD: PackedStringArray = ["¿Está copiando?", "Interesante...", "No me lo creo.", "Siga. Siga."]
const TEACHER_BAD: PackedStringArray = ["Eso no es una x.", "Qué lástima.", "Lo estoy viendo.", "Respire, Evan."]
const DANIEL_IDLE: PackedStringArray = ["(tose, tose)", "Yo puse C.", "¿Qué era π?"]
const DANIEL_GOOD: PackedStringArray = ["¡DALE!", "¡Máquina!", "Pásame esa.", "¡Estás on fire!"]
const DANIEL_BAD: PackedStringArray = ["Uy...", "Tranqui.", "No mires atrás.", "Yo voy peor."]

@export var teacher_portrait: Texture2D = preload("res://assets/sprites/classroom/portrait_harris.png")
@export var daniel_portrait: Texture2D = preload("res://assets/sprites/classroom/portrait_daniel.png")

var _game: RhythmExamMinigame
var _base: Transform2D = Transform2D.IDENTITY
var _clock: float = 0.0
var _open: float = 0.0
var _shake: float = 0.0
var _flash: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _burst: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _bad_flash: float = 0.0
var _shown_score: float = 0.0
var _combo_pop: float = 0.0
var _judge_text: String = ""
var _judge_color: Color = GOLD
var _judge_age: float = 9.0
var _banner_text: String = ""
var _banner_age: float = 9.0
var _teacher_line: String = "Pueden empezar."
var _daniel_line: String = "Suerte, tío."
var _teacher_hop: float = 0.0
var _daniel_hop: float = 0.0
var _chatter_left: float = 4.0
# Cada partícula: { "pos", "vel", "color", "life", "max", "size", "gravity" }.
var _particles: Array[Dictionary] = []
var _stamped: bool = false
var _verdict_played: bool = false


func setup(game: RhythmExamMinigame) -> void:
	_game = game
	game.lane_pressed.connect(_on_lane_pressed)
	game.note_hit.connect(_on_note_hit)
	game.note_missed.connect(_on_note_missed)
	game.stray_pressed.connect(_on_stray)
	game.hold_ended.connect(_on_hold_ended)
	game.question_changed.connect(_on_question_changed)
	game.graded.connect(_on_graded)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Reinicia los efectos al abrir el examen.
func open() -> void:
	_open = 0.0
	_shake = 0.0
	_bad_flash = 0.0
	_shown_score = 0.0
	_judge_age = 9.0
	_banner_age = 9.0
	_particles.clear()
	_teacher_line = "Pueden empezar."
	_daniel_line = "Suerte, tío."
	_chatter_left = 4.0
	_stamped = false
	_verdict_played = false


# ------------------------------------------------------------- Reacciones

func _on_lane_pressed(lane: int) -> void:
	_flash[lane] = 1.0


func _on_note_hit(lane: int, perfect: bool) -> void:
	_burst[lane] = 1.0
	_judge("¡PERFECTO!" if perfect else "BIEN", GOLD if perfect else Color("9fe8ff"))
	_sparks(Vector2(_lane_x(float(lane), 1.0), HIT_Y), LANE_COLORS[lane], 22 if perfect else 12)
	_combo_pop = 1.0
	var combo: int = _game.get_combo()
	if combo > 0 and combo % 10 == 0:
		_banner("¡RACHA DE %d!  x%d" % [combo, _game.get_multiplier()])
		_react(TEACHER_GOOD, DANIEL_GOOD)


func _on_note_missed(_lane: int) -> void:
	_judge("BORRÓN", RED)
	_shake = 1.0
	_bad_flash = 1.0
	if _game.get_misses() % 3 == 1:
		_react(TEACHER_BAD, DANIEL_BAD)


func _on_stray(_lane: int) -> void:
	_shake = maxf(_shake, 0.5)
	_judge("TACHÓN", Color("ff8d6a"))


func _on_hold_ended(lane: int, complete: bool) -> void:
	if complete:
		_judge("¡SUBRAYADO!", Color("c9a2ff"))
		_burst[lane] = 1.0
		_sparks(Vector2(_lane_x(float(lane), 1.0), HIT_Y), Color("e5d4ff"), 18)
	else:
		_judge("A MEDIAS", Color("ff8d6a"))


func _on_question_changed(index: int) -> void:
	_banner(RhythmExamMinigame.QUESTIONS[index])


func _on_graded(grade: int) -> void:
	_particles.clear()
	_teacher_line = "Entreguen." if grade >= 5 else "Hablaremos."
	_daniel_line = "¿Qué has sacado?"


func _judge(text: String, color: Color) -> void:
	_judge_text = text
	_judge_color = color
	_judge_age = 0.0


func _banner(text: String) -> void:
	_banner_text = text
	_banner_age = 0.0


func _react(teacher: PackedStringArray, daniel: PackedStringArray) -> void:
	_teacher_line = teacher[randi() % teacher.size()]
	_daniel_line = daniel[randi() % daniel.size()]
	_teacher_hop = 1.0
	_daniel_hop = 1.0
	_chatter_left = 5.0


func _sparks(at: Vector2, color: Color, amount: int) -> void:
	for i: int in amount:
		var angle: float = randf_range(-PI, 0.0)
		var speed: float = randf_range(90.0, 420.0)
		var life: float = randf_range(0.3, 0.7)
		_particles.append({"pos": at + Vector2(randf_range(-30.0, 30.0), 0.0), "vel": Vector2.from_angle(angle) * speed,
				"color": color.lightened(randf_range(0.0, 0.5)), "life": life, "max": life,
				"size": randf_range(4.0, 10.0), "gravity": 700.0})


func _confetti(amount: int, colors: PackedColorArray, fall: float) -> void:
	for i: int in amount:
		var life: float = randf_range(2.0, 4.5)
		_particles.append({"pos": Vector2(randf_range(0.0, DESIGN.x), randf_range(-260.0, -10.0)),
				"vel": Vector2(randf_range(-40.0, 40.0), randf_range(60.0, 180.0) * fall), "color": colors[randi() % colors.size()],
				"life": life, "max": life, "size": randf_range(6.0, 12.0), "gravity": 60.0 * fall})


# ------------------------------------------------------------- Bucle

func _process(delta: float) -> void:
	if _game == null or _game.get_state() == RhythmExamMinigame.State.IDLE:
		return
	_clock += delta
	_open = minf(_open + delta * 2.2, 1.0)
	_shake = maxf(_shake - delta * 4.0, 0.0)
	_bad_flash = maxf(_bad_flash - delta * 3.0, 0.0)
	_combo_pop = maxf(_combo_pop - delta * 6.0, 0.0)
	_teacher_hop = maxf(_teacher_hop - delta * 3.0, 0.0)
	_daniel_hop = maxf(_daniel_hop - delta * 3.0, 0.0)
	_judge_age += delta
	_banner_age += delta
	for i: int in 4:
		_flash[i] = maxf(_flash[i] - delta * 5.0, 0.0)
		_burst[i] = maxf(_burst[i] - delta * 3.5, 0.0)
	_shown_score = lerpf(_shown_score, float(_game.get_score()), minf(delta * 10.0, 1.0))
	_chatter_left -= delta
	if _chatter_left <= 0.0 and _game.is_playing():
		_chatter_left = randf_range(4.0, 6.0)
		_teacher_line = TEACHER_IDLE[randi() % TEACHER_IDLE.size()]
		_daniel_line = DANIEL_IDLE[randi() % DANIEL_IDLE.size()]
	for i: int in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
			continue
		p["vel"] = (p["vel"] as Vector2) + Vector2(0.0, float(p["gravity"]) * delta)
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
	if _game.get_state() == RhythmExamMinigame.State.RESULT:
		_update_result()
	queue_redraw()


func _update_result() -> void:
	var t: float = _game.get_result_time()
	var grade: int = _game.get_grade()
	if t >= 2.0 and not _stamped:
		_stamped = true
		_shake = 1.6
		AudioManager.play_sfx(_game.stamp_sfx)
		_sparks(Vector2(808.0, 390.0), RED, 60)
	if t >= 2.35 and not _verdict_played:
		_verdict_played = true
		AudioManager.play_sfx(_game.pass_sfx if grade >= 5 else _game.fail_sfx, -4.0)
		if grade >= 9:
			_confetti(220, LANE_COLORS, 1.0)
		elif grade >= 5:
			_confetti(70, LANE_COLORS, 1.0)
		else:
			_confetti(90, PackedColorArray([Color("5a6488"), Color("39405e")]), 3.0)


# ------------------------------------------------------------- Dibujo

func _draw() -> void:
	if _game == null:
		return
	var k: float = minf(size.x / DESIGN.x, size.y / DESIGN.y)
	var jitter: Vector2 = Vector2(sin(_clock * 91.0), cos(_clock * 77.0)) * _shake * 7.0
	_base = Transform2D(0.0, Vector2(k, k), 0.0, (size - DESIGN * k) * 0.5 + jitter * k)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.1, _open))
	draw_set_transform_matrix(_base)
	_draw_background()
	if _game.get_state() == RhythmExamMinigame.State.RESULT:
		_draw_report()
	else:
		_draw_header()
		_draw_track()
		_draw_notes()
		_draw_receptors()
		_draw_scoreboard()
		_draw_portraits()
		_draw_judgement()
		_draw_countdown()
		_draw_banner()
	_draw_particles()
	if _bad_flash > 0.0:
		for i: int in 5:
			draw_rect(Rect2(Vector2.ZERO, DESIGN).grow(-8.0 * float(i) - 4.0), Color(RED, _bad_flash * (0.3 - 0.05 * float(i))), false, 8.0)
	if _open < 1.0:
		draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(1.0, 1.0, 1.0, (1.0 - _open) * 0.35))


func _beat_pulse() -> float:
	var phase: float = fposmod((_game.get_time() - _game.first_beat_offset) / _game.get_beat(), 1.0)
	return pow(1.0 - phase, 3.0) if _game.is_playing() else 0.0


## Pizarra nocturna con fórmulas de tiza flotando; se calienta cuando hay racha.
func _draw_background() -> void:
	var fever: float = clampf(float(_game.get_combo() - 10) / 20.0, 0.0, 1.0)
	var pulse: float = _beat_pulse()
	var top: Color = Color("0d1b2e").lerp(Color("2a1038"), fever)
	var bottom: Color = Color("14382f").lerp(Color("6a2a2c"), fever)
	for i: int in 24:
		draw_rect(Rect2(0.0, 30.0 * float(i), DESIGN.x, 30.0), top.lerp(bottom, float(i) / 23.0).lightened(pulse * 0.025))
	# Rayos desde el punto de fuga.
	for i: int in 14:
		var angle: float = PI * (float(i) / 13.0) + sin(_clock * 0.15) * 0.06
		var from: Vector2 = Vector2(CENTER_X, 40.0)
		var dir: Vector2 = Vector2.from_angle(angle)
		var side: Vector2 = dir.orthogonal() * 34.0
		draw_colored_polygon(PackedVector2Array([from, from + dir * 900.0 + side, from + dir * 900.0 - side]),
				Color(1.0, 0.95, 0.8, 0.018 + 0.03 * pulse * fever + 0.008 * pulse))
	for i: int in FORMULAS.size():
		var column: float = fposmod(float(i) * 397.0, 1200.0) + 20.0
		var y: float = fposmod(float(i) * 131.0 - _clock * (14.0 + float(i % 4) * 7.0), 780.0) - 30.0
		_text(FORMULAS[i], Vector2(column, y), 26 + (i % 3) * 8, Color(CHALK, 0.07 + 0.05 * pulse), -1.0)
	if fever > 0.0:
		for i: int in 26:
			var x: float = fposmod(float(i) * 227.0, DESIGN.x)
			var y: float = DESIGN.y - fposmod(float(i) * 83.0 + _clock * (220.0 + float(i % 5) * 50.0), DESIGN.y + 60.0)
			draw_rect(Rect2(x, y, 3.0, 26.0), Color(GOLD, 0.35 * fever))


func _draw_header() -> void:
	_panel(Rect2(380.0, 12.0, 520.0, 74.0), Color("1b1e38"), Color("5a628f"))
	_text("EXAMEN FINAL · MATEMÁTICAS 3ºB", Vector2(380.0, 40.0), 28, CHALK, 520.0)
	var start: float = 404.0
	var progress: float = _game.get_progress()
	for i: int in 3:
		var cell: Rect2 = Rect2(start + 158.0 * float(i), 52.0, 150.0, 20.0)
		var filled: float = clampf(progress * 3.0 - float(i), 0.0, 1.0)
		draw_rect(cell, INK)
		draw_rect(Rect2(cell.position, Vector2(cell.size.x * filled, cell.size.y)), LANE_COLORS[[1, 2, 3][i]])
		draw_rect(Rect2(cell.position, Vector2(cell.size.x * filled, 5.0)), Color(1.0, 1.0, 1.0, 0.35))
		draw_rect(cell, Color("5a628f"), false, 2.0)
		_text("P%d" % (i + 1), Vector2(cell.position.x, 69.0), 20, Color(CHALK, 0.9), cell.size.x)


# ------------------------------------------------------------- Pista

## Escala de perspectiva: 1 en la línea de golpe, menor cuanto más lejos (depth 0..1).
func _scale_at(depth: float) -> float:
	return 1.0 / (1.0 + depth * DEPTH)


func _y_at(s: float) -> float:
	return HORIZON_Y + (HIT_Y - HORIZON_Y) * s


## Centro del carril `lane` (admite decimales para los bordes) a escala `s`.
func _lane_x(lane: float, s: float) -> float:
	return CENTER_X + (lane - 1.5) * LANE_WIDTH * s


func _strip(left: float, right: float, near: float, far: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(_lane_x(left, near), _y_at(near)), Vector2(_lane_x(right, near), _y_at(near)),
		Vector2(_lane_x(right, far), _y_at(far)), Vector2(_lane_x(left, far), _y_at(far))])


func _draw_track() -> void:
	var near: float = 1.16
	var far: float = _scale_at(1.0)
	draw_colored_polygon(_strip(-0.62, 3.62, near, far), Color(0.03, 0.04, 0.09, 0.82))
	for lane: int in 4:
		var color: Color = LANE_COLORS[lane]
		draw_colored_polygon(_strip(float(lane) - 0.47, float(lane) + 0.47, near, far), Color(color, 0.07))
		if _flash[lane] > 0.0:
			var beam: float = _scale_at(0.55)
			draw_polygon(_strip(float(lane) - 0.47, float(lane) + 0.47, 1.0, beam), PackedColorArray([
					Color(color, 0.5 * _flash[lane]), Color(color, 0.5 * _flash[lane]), Color(color, 0.0), Color(color, 0.0)]))
	# Líneas de compás que avanzan con la música.
	var beat: float = _game.get_beat()
	var first: int = ceili((_game.get_time() - _game.first_beat_offset) / beat)
	for i: int in range(first, first + 6):
		var depth: float = (_game.first_beat_offset + float(i) * beat - _game.get_time()) / _game.travel_time
		if depth > 1.0:
			break
		var s: float = _scale_at(depth)
		draw_line(Vector2(_lane_x(-0.5, s), _y_at(s)), Vector2(_lane_x(3.5, s), _y_at(s)),
				Color(1.0, 1.0, 1.0, 0.28 if i % 4 == 0 else 0.1), 4.0 * s if i % 4 == 0 else 2.0)
	for edge: int in 5:
		var x: float = float(edge) - 0.5
		draw_line(Vector2(_lane_x(x, near), _y_at(near)), Vector2(_lane_x(x, far), _y_at(far)), Color(1.0, 1.0, 1.0, 0.16), 2.0)
	var glow: Color = Color("8fd7ff").lerp(GOLD, clampf(float(_game.get_combo()) / 20.0, 0.0, 1.0))
	for side: float in [-0.62, 3.62]:
		var a: Vector2 = Vector2(_lane_x(side, near), _y_at(near))
		var b: Vector2 = Vector2(_lane_x(side, far), _y_at(far))
		draw_line(a, b, Color(glow, 0.25 + 0.25 * _beat_pulse()), 14.0)
		draw_line(a, b, glow, 4.0)


func _draw_notes() -> void:
	var notes: Array[Dictionary] = _game.get_notes()
	var now: float = _game.get_time()
	# De lejos a cerca para que se solapen bien.
	for i: int in range(notes.size() - 1, -1, -1):
		var note: Dictionary = notes[i]
		var length: float = float(note["length"])
		var left: float = float(note["time"]) - now
		var holding: bool = note["holding"]
		var missed: bool = note["missed"]
		if left > _game.travel_time or left + length < -0.25 or (note["done"] and not holding and not missed):
			continue
		var lane: int = int(note["lane"])
		var color: Color = Color("6b708a") if missed else LANE_COLORS[lane]
		var head: float = maxf(left, 0.0) if holding else left
		if length > 0.0:
			var near: float = _scale_at(maxf(head, -0.1) / _game.travel_time)
			var far: float = _scale_at(clampf((left + length) / _game.travel_time, 0.0, 1.0))
			if near > far:
				draw_colored_polygon(_strip(float(lane) - 0.2, float(lane) + 0.2, near, far), Color(color, 0.85 if holding else 0.55))
				draw_colored_polygon(_strip(float(lane) - 0.06, float(lane) + 0.06, near, far), Color(1.0, 1.0, 1.0, 0.9 if holding else 0.45))
		if left < -0.25 and not holding:
			continue
		var s: float = _scale_at(maxf(head, -0.12) / _game.travel_time)
		var at: Vector2 = Vector2(_lane_x(float(lane), s), _y_at(s))
		var alpha: float = clampf((_game.travel_time - left) * 5.0, 0.0, 1.0)
		_note_chip(at, s, lane, color, alpha, str(note["symbol"]))


## Ficha de respuesta: un taco con canto, brillo, flecha y el símbolo encima.
func _note_chip(at: Vector2, s: float, lane: int, color: Color, alpha: float, symbol: String) -> void:
	var half: Vector2 = Vector2(56.0, 31.0) * s
	draw_colored_polygon(_chip_shape(at + Vector2(0.0, 12.0 * s), half), Color(0.0, 0.0, 0.0, 0.4 * alpha))
	draw_colored_polygon(_chip_shape(at + Vector2(0.0, 7.0 * s), half), Color(color.darkened(0.5), alpha))
	draw_colored_polygon(_chip_shape(at, half), Color(color, alpha))
	draw_rect(Rect2(at.x - half.x * 0.7, at.y - half.y * 0.82, half.x * 1.4, half.y * 0.34), Color(1.0, 1.0, 1.0, 0.45 * alpha))
	var outline: PackedVector2Array = _chip_shape(at, half)
	outline.append(outline[0])
	draw_polyline(outline, Color(INK, alpha), maxf(3.0 * s, 1.5))
	_arrow(at + Vector2(0.0, 3.0 * s), lane, 22.0 * s, Color(1.0, 1.0, 1.0, alpha))
	_text(symbol, at + Vector2(-60.0, -half.y - 6.0 * s), maxi(int(40.0 * s), 18), Color(CHALK, alpha * 0.9), 120.0)


func _chip_shape(at: Vector2, half: Vector2) -> PackedVector2Array:
	var cut: float = half.y * 0.45
	return PackedVector2Array([
		at + Vector2(-half.x + cut, -half.y), at + Vector2(half.x - cut, -half.y), at + Vector2(half.x, -half.y + cut),
		at + Vector2(half.x, half.y - cut), at + Vector2(half.x - cut, half.y), at + Vector2(-half.x + cut, half.y),
		at + Vector2(-half.x, half.y - cut), at + Vector2(-half.x, -half.y + cut)])


func _draw_receptors() -> void:
	var pulse: float = _beat_pulse()
	draw_line(Vector2(_lane_x(-0.55, 1.0), HIT_Y), Vector2(_lane_x(3.55, 1.0), HIT_Y), Color(1.0, 1.0, 1.0, 0.45 + 0.4 * pulse), 3.0 + 3.0 * pulse)
	for lane: int in 4:
		var color: Color = LANE_COLORS[lane]
		var at: Vector2 = Vector2(_lane_x(float(lane), 1.0), HIT_Y)
		var held: bool = Input.is_action_pressed(RhythmExamMinigame.ACTIONS[lane])
		var grow: float = 1.0 + 0.1 * _flash[lane] + 0.04 * pulse
		var shape: PackedVector2Array = _chip_shape(at, Vector2(54.0, 30.0) * grow)
		draw_colored_polygon(shape, Color(color, 0.55 if held else 0.16))
		shape.append(shape[0])
		draw_polyline(shape, color.lightened(0.4 * _flash[lane]), 5.0)
		_arrow(at, lane, 20.0 * grow, Color(color.lightened(0.5), 0.9))
		if _burst[lane] > 0.0:
			var radius: float = 40.0 + (1.0 - _burst[lane]) * 70.0
			draw_arc(at, radius, 0.0, TAU, 32, Color(color.lightened(0.5), _burst[lane]), 3.0 + 7.0 * _burst[lane])
		# Tecla física debajo.
		var key: Rect2 = Rect2(at.x - 22.0, HIT_Y + 46.0 + (4.0 if held else 0.0), 44.0, 40.0)
		draw_rect(Rect2(key.position.x, HIT_Y + 54.0, 44.0, 40.0), Color("5a5f7a"))
		draw_rect(key, PAPER if not held else color.lightened(0.4))
		draw_rect(key, INK, false, 3.0)
		_text(KEY_HINTS[lane], key.position + Vector2(0.0, 30.0), 34, INK, 44.0)


# ------------------------------------------------------------- Marcador y reacciones

func _draw_scoreboard() -> void:
	var x: float = 34.0 - (1.0 - ease(_open, 0.35)) * 340.0
	_panel(Rect2(x, 110.0, 270.0, 100.0), Color("1b1e38"), Color("5a628f"))
	_text("PUNTOS", Vector2(x, 140.0), 22, Color("9aa3d0"), 270.0, TITLE_FONT)
	_text("%07d" % roundi(_shown_score), Vector2(x, 194.0), 58, CHALK, 270.0)

	# Racha en un pósit que da saltos.
	var combo: int = _game.get_combo()
	var note: Rect2 = Rect2(x + 28.0, 244.0, 214.0, 190.0)
	var tilt: float = -0.04 + 0.02 * sin(_clock * 2.0)
	_push(note.get_center(), tilt, 1.0 + 0.06 * _combo_pop)
	var local: Rect2 = Rect2(-note.size * 0.5, note.size)
	draw_rect(Rect2(local.position + Vector2(8.0, 10.0), local.size), Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(local, GOLD if combo < 20 else Color("ff9e54"))
	draw_rect(Rect2(-34.0, local.position.y - 12.0, 68.0, 24.0), Color(1.0, 1.0, 1.0, 0.6))
	_text("RACHA", Vector2(local.position.x, -50.0), 26, INK, note.size.x, TITLE_FONT)
	_text(str(combo), Vector2(local.position.x, 40.0), 110, INK if combo < 10 else RED, note.size.x)
	_text("multiplicador x%d" % _game.get_multiplier(), Vector2(local.position.x, 76.0), 26, INK, note.size.x)
	_pop()

	# Termómetro de la nota que llevas.
	var live: int = _game.get_live_grade()
	_panel(Rect2(x, 470.0, 270.0, 128.0), Color("1b1e38"), Color("5a628f"))
	_text("NOTA PREVISTA", Vector2(x, 500.0), 18, Color("9aa3d0"), 270.0, TITLE_FONT)
	for i: int in 10:
		var cell: Rect2 = Rect2(x + 16.0 + 24.0 * float(i), 512.0 + 18.0 - 2.0 * float(i), 20.0, 24.0 + 2.0 * float(i))
		var tone: Color = _grade_color(i + 1)
		draw_rect(cell, tone if i < live else Color("2b2f52"))
		if i < live:
			draw_rect(Rect2(cell.position, Vector2(20.0, 5.0)), Color(1.0, 1.0, 1.0, 0.35))
	_text("%d / 10" % live, Vector2(x, 590.0), 32, _grade_color(live), 270.0)


func _grade_color(grade: int) -> Color:
	if grade >= 9:
		return Color("5fe08a")
	if grade >= 7:
		return Color("b7e35a")
	if grade >= 5:
		return Color("ffc23d")
	return Color("ff5d73")


func _draw_portraits() -> void:
	var x: float = 976.0 + (1.0 - ease(_open, 0.35)) * 340.0
	_portrait(Rect2(x, 96.0, 270.0, 280.0), "MR. HARRIS", teacher_portrait, _teacher_line, _teacher_hop, Color("86715e"))
	_portrait(Rect2(x, 392.0, 270.0, 280.0), "DANIEL", daniel_portrait, _daniel_line, _daniel_hop, Color("547a9e"))


## Retrato (al doble de su tamaño de píxel) con su bocadillo. `tone` es el fondo de la imagen.
func _portrait(rect: Rect2, title: String, texture: Texture2D, line: String, hop: float, tone: Color) -> void:
	_panel(rect, Color("1b1e38"), Color("5a628f"))
	var frame: Rect2 = Rect2(rect.position + Vector2(47.0, 36.0), Vector2(176.0, 176.0))
	draw_rect(frame, tone)
	if texture != null:
		var drop: float = clampf(8.0 - sin(hop * PI) * 8.0 + sin(_clock * 2.2) * 1.5, 0.0, 10.0)
		var size_px: Vector2 = texture.get_size()
		var shown: float = (frame.size.y - drop) / frame.size.y
		draw_texture_rect_region(texture, Rect2(frame.position + Vector2(0.0, drop), Vector2(frame.size.x, frame.size.y - drop)),
				Rect2(Vector2.ZERO, Vector2(size_px.x, size_px.y * shown)))
	draw_rect(frame, PAPER, false, 4.0)
	_text(title, rect.position + Vector2(0.0, 26.0), 18, Color("9aa3d0"), rect.size.x, TITLE_FONT)
	var bubble: Rect2 = Rect2(rect.position + Vector2(14.0, 224.0), Vector2(rect.size.x - 28.0, 44.0))
	draw_colored_polygon(PackedVector2Array([bubble.position + Vector2(112.0, 1.0), bubble.position + Vector2(130.0, -14.0),
			bubble.position + Vector2(142.0, 1.0)]), PAPER)
	draw_rect(bubble, PAPER)
	_text(line, bubble.position + Vector2(0.0, 30.0), 28, INK, bubble.size.x)


# ------------------------------------------------------------- Carteles

func _draw_judgement() -> void:
	if _judge_age > 0.6:
		return
	var punch: float = 1.0 + 0.55 * maxf(1.0 - _judge_age * 9.0, 0.0)
	var alpha: float = clampf((0.6 - _judge_age) * 5.0, 0.0, 1.0)
	_push(Vector2(CENTER_X, 430.0 - _judge_age * 36.0), sin(_judge_age * 30.0) * 0.03, punch)
	_outlined(_judge_text, Vector2(-300.0, 0.0), 46, Color(_judge_color, alpha), 600.0)
	_pop()


func _draw_banner() -> void:
	if _banner_age > 1.6:
		return
	var enter: float = ease(clampf(_banner_age / 0.25, 0.0, 1.0), 0.3)
	var leave: float = clampf((_banner_age - 1.3) / 0.3, 0.0, 1.0)
	var x: float = lerpf(-DESIGN.x, 0.0, enter) + leave * leave * DESIGN.x
	draw_colored_polygon(PackedVector2Array([Vector2(x - 40.0, 214.0), Vector2(x + DESIGN.x + 40.0, 196.0),
			Vector2(x + DESIGN.x + 40.0, 276.0), Vector2(x - 40.0, 294.0)]), Color(INK, 0.9))
	draw_line(Vector2(x - 40.0, 214.0), Vector2(x + DESIGN.x + 40.0, 196.0), GOLD, 6.0)
	draw_line(Vector2(x - 40.0, 294.0), Vector2(x + DESIGN.x + 40.0, 276.0), GOLD, 6.0)
	_outlined(_banner_text, Vector2(x, 262.0), 42, CHALK, DESIGN.x)


func _draw_countdown() -> void:
	var left: float = _game.get_song_start() - _game.get_time()
	var beat: float = _game.get_beat()
	if left <= -beat:
		return
	var beats_left: int = ceili(left / beat)
	if beats_left > 4:
		_panel(Rect2(390.0, 180.0, 500.0, 220.0), Color("1b1e38", 0.95), GOLD)
		_outlined("¡A EXAMEN!", Vector2(390.0, 244.0), 46, GOLD, 500.0)
		_text("Pulsa la flecha cuando la ficha", Vector2(390.0, 292.0), 30, CHALK, 500.0)
		_text("llegue a la línea.", Vector2(390.0, 320.0), 30, CHALK, 500.0)
		_text("Si tiene cola, ¡mantén pulsado!", Vector2(390.0, 366.0), 30, Color("c9a2ff"), 500.0)
		return
	var message: String = "¡YA!" if beats_left <= 0 else str(beats_left)
	var phase: float = fposmod(left / beat, 1.0)
	_push(Vector2(CENTER_X, 300.0), 0.0, 1.0 + phase * phase * 0.7)
	_outlined(message, Vector2(-300.0, 50.0), 150, GOLD if beats_left <= 0 else CHALK, 600.0)
	_pop()


func _draw_particles() -> void:
	for p: Dictionary in _particles:
		var alpha: float = clampf(float(p["life"]) / float(p["max"]) * 2.0, 0.0, 1.0)
		var side: float = float(p["size"])
		var spin: float = absf(sin(float(p["life"]) * 9.0))
		draw_rect(Rect2(p["pos"] as Vector2, Vector2(side, maxf(side * spin, 2.0))), Color(p["color"] as Color, alpha))


# ------------------------------------------------------------- Boletín

func _draw_report() -> void:
	var t: float = _game.get_result_time()
	var rise: float = (1.0 - ease(clampf(t / 0.45, 0.0, 1.0), 0.3)) * 700.0
	var sheet: Rect2 = Rect2(230.0, 44.0 + rise, 820.0, 636.0)
	draw_rect(Rect2(sheet.position + Vector2(14.0, 16.0), sheet.size), Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(sheet, PAPER)
	var line: float = sheet.position.y + 110.0
	while line < sheet.end.y - 16.0:
		draw_rect(Rect2(sheet.position.x, line, sheet.size.x, 2.0), Color("c9dcef"))
		line += 34.0
	draw_rect(Rect2(sheet.position.x + 56.0, sheet.position.y, 3.0, sheet.size.y), Color("eaa0a8"))
	draw_rect(sheet, INK, false, 4.0)
	var y: float = sheet.position.y
	_text("BOLETÍN DE EXAMEN", Vector2(sheet.position.x, y + 58.0), 40, INK, sheet.size.x, TITLE_FONT)
	_text("Alumno: Evan     Asignatura: Matemáticas     Curso: 3ºB", Vector2(sheet.position.x, y + 94.0), 28, Color("3a4a8a"), sheet.size.x)

	var total: int = _game.get_notes().size()
	var rows: Array[Array] = [["Perfectas", _game.get_perfects(), Color("2f9a54")], ["Bien", _game.get_goods(), Color("2f7ac0")],
			["Borrones", _game.get_misses(), RED]]
	for i: int in rows.size():
		var shown: float = ease(clampf((t - 0.5 - 0.3 * float(i)) / 0.5, 0.0, 1.0), 0.5)
		var at: Vector2 = Vector2(sheet.position.x + 90.0, y + 176.0 + 68.0 * float(i))
		_text(str(rows[i][0]), at, 34, INK, -1.0)
		draw_rect(Rect2(at.x, at.y + 12.0, 300.0, 18.0), Color("dfd6bc"))
		draw_rect(Rect2(at.x, at.y + 12.0, 300.0 * float(int(rows[i][1])) / maxf(float(total), 1.0) * shown, 18.0), rows[i][2] as Color)
		draw_rect(Rect2(at.x, at.y + 12.0, 300.0, 18.0), INK, false, 2.0)
		_text(str(roundi(float(int(rows[i][1])) * shown)), Vector2(at.x + 190.0, at.y), 36, rows[i][2] as Color, 110.0)
	var extra: float = ease(clampf((t - 1.4) / 0.5, 0.0, 1.0), 0.5)
	_text("Mejor racha: %d" % roundi(float(_game.get_best_combo()) * extra), Vector2(sheet.position.x + 90.0, y + 400.0), 34, INK, -1.0)
	_text("Puntos: %d" % roundi(float(_game.get_score()) * extra), Vector2(sheet.position.x + 90.0, y + 440.0), 34, INK, -1.0)

	var center: Vector2 = Vector2(sheet.position.x + 578.0, y + 300.0)
	_text("NOTA", Vector2(center.x - 100.0, center.y - 130.0), 36, INK, 200.0, TITLE_FONT)
	draw_arc(center, 106.0, 0.0, TAU, 64, Color(INK, 0.18), 3.0)
	if t < 2.0:
		var rolling: int = 1 + int(_clock * 18.0) % 10
		_text(str(rolling), Vector2(center.x - 150.0, center.y + 60.0), 180, Color(INK, 0.25), 300.0)
	else:
		var grade: int = _game.get_grade()
		var slam: float = clampf((t - 2.0) / 0.18, 0.0, 1.0)
		var tone: Color = Color("23924a") if grade >= 5 else RED
		_push(center, lerpf(-0.5, -0.09, slam), lerpf(2.6, 1.0, ease(slam, 2.0)))
		draw_arc(Vector2.ZERO, 106.0, 0.0, TAU, 64, Color(tone, slam), 12.0)
		draw_arc(Vector2.ZERO, 90.0, 0.0, TAU, 64, Color(tone, slam * 0.7), 4.0)
		_text(str(grade), Vector2(-150.0, 58.0), 190, Color(tone, slam), 300.0)
		_pop()
		if t >= 2.35:
			var pop: float = 1.0 + 0.4 * maxf(1.0 - (t - 2.35) * 6.0, 0.0)
			_push(Vector2(center.x, center.y + 168.0), -0.05, pop)
			_outlined(_verdict(grade), Vector2(-200.0, 0.0), 40, tone.lightened(0.15), 400.0)
			_pop()
			_text("Mr. Harris: «%s»" % _comment(grade), Vector2(sheet.position.x, y + 556.0), 32, Color("8a3a3a"), sheet.size.x)
	if t > 3.2 and fmod(t, 0.9) < 0.62:
		_text("[Espacio]  Entregar el examen", Vector2(sheet.position.x, y + 610.0), 32, INK, sheet.size.x)


func _verdict(grade: int) -> String:
	if grade >= 9:
		return "SOBRESALIENTE"
	if grade >= 7:
		return "NOTABLE"
	if grade >= 5:
		return "APROBADO"
	return "SUSPENSO"


func _comment(grade: int) -> String:
	if grade >= 9:
		return "Revisaré las cámaras."
	if grade >= 7:
		return "Bien. No se emocione."
	if grade >= 5:
		return "Por los pelos."
	return "Venga a verme."


# ------------------------------------------------------------- Primitivas

## Dibuja en un sistema local (centrado en `at`, girado y escalado) hasta `_pop()`.
func _push(at: Vector2, angle: float, factor: float) -> void:
	draw_set_transform_matrix(_base * Transform2D(angle, Vector2(factor, factor), 0.0, at))


func _pop() -> void:
	draw_set_transform_matrix(_base)


func _panel(rect: Rect2, fill: Color, border: Color) -> void:
	draw_rect(Rect2(rect.position + Vector2(8.0, 9.0), rect.size), Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(rect, fill)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6.0)), border.lightened(0.15))
	draw_rect(rect, border, false, 4.0)


func _arrow(center: Vector2, lane: int, radius: float, color: Color) -> void:
	var angle: float = [PI, PI * 0.5, -PI * 0.5, 0.0][lane]
	var points: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in [Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, -0.4), Vector2(-0.9, -0.4), Vector2(-0.9, 0.4), Vector2(0.0, 0.4), Vector2(0.0, 1.0)]:
		points.append(center + p.rotated(angle) * radius)
	draw_colored_polygon(points, color)


## Texto centrado en `width` a partir de `pos` (línea base); con width -1, alineado a la izquierda.
func _text(message: String, pos: Vector2, font_size: int, color: Color, width: float, font: Font = BODY_FONT) -> void:
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font, pos, message, align, width, font_size, color)


func _outlined(message: String, pos: Vector2, font_size: int, color: Color, width: float) -> void:
	draw_string_outline(TITLE_FONT, pos, message, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 14, Color(INK, color.a))
	draw_string(TITLE_FONT, pos, message, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
