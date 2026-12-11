class_name ExamStageView
extends Control
## Todo lo visual del examen de ritmo, ambientado en clase: pizarra con marco de madera, la hoja del
## examen como pista, respuestas en pósits, fichas de cartulina, fotos con celo y boletín final. Diseño en 1280x720, escalado.

const TITLE_FONT: Font = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const BODY_FONT: Font = preload("res://assets/fonts/VT323-Regular.ttf")

const DESIGN: Vector2 = Vector2(1280.0, 720.0)
const LANE_COLORS: PackedColorArray = [Color("e8596a"), Color("3f9ee0"), Color("48b86a"), Color("efa21f")]
const KEY_HINTS: PackedStringArray = ["A", "S", "W", "D"]
const INK: Color = Color("14152a")
const PAPER: Color = Color("fbf3dc")
const CHALK: Color = Color("e9f4ec")
const RED: Color = Color("d6404f")
const GOLD: Color = Color("ffd45e")
const PEN: Color = Color("2f4a8c")
const BOARD: Color = Color("2f5946")
const WOOD: Color = Color("9a6638")
const WOOD_DARK: Color = Color("5c3a22")
const RULE: Color = Color("a9c6e8")
const TAPE: Color = Color(0.95, 0.9, 0.7, 0.72)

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
## Dónde está escrita cada fórmula en la pizarra (huecos que dejan la hoja y las fichas).
const FORMULA_SPOTS: PackedVector2Array = [
	Vector2(330, 140), Vector2(790, 136), Vector2(322, 232), Vector2(852, 226), Vector2(318, 318), Vector2(826, 330),
	Vector2(310, 406), Vector2(880, 420), Vector2(40, 78), Vector2(1000, 74), Vector2(306, 500), Vector2(878, 512),
	Vector2(40, 668), Vector2(912, 628),
]
const TEACHER_IDLE: PackedStringArray = ["EXAM_T_IDLE_1", "EXAM_T_IDLE_2", "EXAM_T_IDLE_3", "EXAM_T_IDLE_4"]
const TEACHER_GOOD: PackedStringArray = ["EXAM_T_GOOD_1", "EXAM_T_GOOD_2", "EXAM_T_GOOD_3", "EXAM_T_GOOD_4"]
const TEACHER_BAD: PackedStringArray = ["EXAM_T_BAD_1", "EXAM_T_BAD_2", "EXAM_T_BAD_3", "EXAM_T_BAD_4"]
const DANIEL_IDLE: PackedStringArray = ["EXAM_D_IDLE_1", "EXAM_D_IDLE_2", "EXAM_D_IDLE_3"]
const DANIEL_GOOD: PackedStringArray = ["EXAM_D_GOOD_1", "EXAM_D_GOOD_2", "EXAM_D_GOOD_3", "EXAM_D_GOOD_4"]
const DANIEL_BAD: PackedStringArray = ["EXAM_D_BAD_1", "EXAM_D_BAD_2", "EXAM_D_BAD_3", "EXAM_D_BAD_4"]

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
var _teacher_line: String = "EXAM_T_START"
var _daniel_line: String = "EXAM_D_START"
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
	_teacher_line = "EXAM_T_START"
	_daniel_line = "EXAM_D_START"
	_chatter_left = 4.0
	_stamped = false
	_verdict_played = false


# ------------------------------------------------------------- Reacciones

func _on_lane_pressed(lane: int) -> void:
	_flash[lane] = 1.0


func _on_note_hit(lane: int, perfect: bool) -> void:
	_burst[lane] = 1.0
	_judge("EXAM_JUDGE_PERFECT" if perfect else "EXAM_JUDGE_GOOD", GOLD if perfect else Color("9fe8ff"))
	_sparks(Vector2(_lane_x(float(lane), 1.0), HIT_Y), LANE_COLORS[lane], 22 if perfect else 12)
	_combo_pop = 1.0
	var combo: int = _game.get_combo()
	if combo > 0 and combo % 10 == 0:
		_banner(tr("EXAM_STREAK_BANNER") % [combo, _game.get_multiplier()])
		_react(TEACHER_GOOD, DANIEL_GOOD)


func _on_note_missed(_lane: int) -> void:
	_judge("EXAM_JUDGE_MISS", RED)
	_shake = 1.0
	_bad_flash = 1.0
	if _game.get_misses() % 3 == 1:
		_react(TEACHER_BAD, DANIEL_BAD)


func _on_stray(_lane: int) -> void:
	_shake = maxf(_shake, 0.5)
	_judge("EXAM_JUDGE_CROSS", Color("ff8d6a"))


func _on_hold_ended(lane: int, complete: bool) -> void:
	if complete:
		_judge("EXAM_JUDGE_HOLD", Color("c9a2ff"))
		_burst[lane] = 1.0
		_sparks(Vector2(_lane_x(float(lane), 1.0), HIT_Y), Color("e5d4ff"), 18)
	else:
		_judge("EXAM_JUDGE_HALF", Color("ff8d6a"))


func _on_question_changed(index: int) -> void:
	_banner(RhythmExamMinigame.QUESTIONS[index])


func _on_graded(grade: int) -> void:
	_particles.clear()
	_teacher_line = "EXAM_T_END_PASS" if grade >= 5 else "EXAM_T_END_FAIL"
	_daniel_line = "EXAM_D_END"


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


## La pizarra de clase: marco de madera, fórmulas y dibujos de tiza, y la repisa con tizas.
## Con racha, la tiza se vuelve de colores.
func _draw_background() -> void:
	var fever: float = clampf(float(_game.get_combo() - 10) / 20.0, 0.0, 1.0)
	var pulse: float = _beat_pulse()
	var full: Rect2 = Rect2(Vector2.ZERO, DESIGN)
	draw_rect(full, BOARD.lightened(pulse * 0.02))
	# Restos de tiza mal borrada.
	for i: int in 16:
		var at: Vector2 = Vector2(fposmod(float(i) * 353.0, 1100.0) + 40.0, fposmod(float(i) * 149.0, 600.0) + 40.0)
		for k: int in 4:
			draw_rect(Rect2(at + Vector2(float(k) * 13.0, float(k % 2) * 17.0), Vector2(150.0 - float(k) * 24.0, 14.0)), Color(CHALK, 0.016))
	var tints: PackedColorArray = [CHALK, Color("ffe08a"), Color("ffb3c6"), Color("a8e0ff")]
	for i: int in FORMULAS.size():
		var tint: Color = CHALK.lerp(tints[i % tints.size()], fever)
		_text(FORMULAS[i], FORMULA_SPOTS[i], 30 + (i % 3) * 4, Color(tint, 0.26 + 0.2 * pulse * fever), -1.0)
	_chalk_doodles(Color(CHALK, 0.24))
	if fever > 0.0:
		for i: int in 18:
			var star: Vector2 = Vector2(fposmod(float(i) * 227.0, 1200.0) + 40.0, fposmod(float(i) * 83.0, 560.0) + 60.0)
			var r: float = (5.0 + float(i % 3) * 3.0) * (0.6 + 0.4 * sin(_clock * 6.0 + float(i)))
			var tint: Color = Color(tints[1 + i % 3], 0.65 * fever)
			draw_line(star - Vector2(r, 0.0), star + Vector2(r, 0.0), tint, 3.0)
			draw_line(star - Vector2(0.0, r), star + Vector2(0.0, r), tint, 3.0)
	_wood_frame(full.grow(-22.0), 22.0)
	# Repisa: tizas y borrador.
	draw_rect(Rect2(0.0, 690.0, DESIGN.x, 30.0), WOOD)
	draw_rect(Rect2(0.0, 690.0, DESIGN.x, 5.0), WOOD.lightened(0.3))
	draw_rect(Rect2(0.0, 712.0, DESIGN.x, 8.0), WOOD_DARK)
	for i: int in 3:
		draw_rect(Rect2(86.0 + 58.0 * float(i), 682.0, 42.0, 10.0), [CHALK, Color("ffe08a"), Color("ffb3c6")][i])
	draw_rect(Rect2(1130.0, 668.0, 90.0, 16.0), Color("c98f5a"))
	draw_rect(Rect2(1130.0, 684.0, 90.0, 9.0), Color("3a3f4e"))


## Dibujos de tiza: ejes con parábola, triángulo rectángulo y círculo con radio.
func _chalk_doodles(tint: Color) -> void:
	draw_line(Vector2(352.0, 660.0), Vector2(352.0, 540.0), tint, 3.0)
	draw_line(Vector2(312.0, 626.0), Vector2(468.0, 626.0), tint, 3.0)
	var curve: PackedVector2Array = PackedVector2Array()
	for i: int in 17:
		var x: float = float(i - 8) / 8.0
		curve.append(Vector2(396.0 + x * 52.0, 646.0 - x * x * 92.0))
	draw_polyline(curve, tint, 3.0)
	draw_polyline(PackedVector2Array([Vector2(828, 640), Vector2(938, 640), Vector2(938, 566), Vector2(828, 640)]), tint, 3.0)
	draw_rect(Rect2(922.0, 624.0, 16.0, 16.0), tint, false, 2.0)
	draw_arc(Vector2(918.0, 174.0), 34.0, 0.0, TAU, 32, tint, 3.0)
	draw_line(Vector2(918.0, 174.0), Vector2(949.0, 160.0), tint, 3.0)


func _draw_header() -> void:
	_card(Rect2(380.0, 14.0, 520.0, 74.0))
	_text("EXAM_HEADER", Vector2(380.0, 44.0), 28, INK, 520.0)
	var start: float = 404.0
	var progress: float = _game.get_progress()
	for i: int in 3:
		var cell: Rect2 = Rect2(start + 158.0 * float(i), 55.0, 150.0, 22.0)
		var filled: float = clampf(progress * 3.0 - float(i), 0.0, 1.0)
		draw_rect(cell, Color("fffaf0"))
		# Subrayado con fluorescente.
		draw_rect(Rect2(cell.position, Vector2(cell.size.x * filled, cell.size.y)), Color(LANE_COLORS[[1, 2, 3][i]], 0.7))
		draw_rect(cell, PEN, false, 2.0)
		_text(tr("EXAM_QUESTION_N") % (i + 1), Vector2(cell.position.x, 72.0), 20, INK, cell.size.x)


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


## La pista es la hoja del examen: pautas azules que bajan con la música, márgenes rojos y anillas.
func _draw_track() -> void:
	var near: float = 1.16
	var far: float = _scale_at(1.0)
	draw_colored_polygon(_strip(-0.78, 3.86, near, far), Color(0.0, 0.0, 0.0, 0.3))
	draw_colored_polygon(_strip(-0.78, 3.72, near, far), PAPER)
	for lane: int in 4:
		var color: Color = LANE_COLORS[lane]
		draw_colored_polygon(_strip(float(lane) - 0.47, float(lane) + 0.47, near, far), Color(color, 0.06))
		if _flash[lane] > 0.0:
			var beam: float = _scale_at(0.55)
			draw_polygon(_strip(float(lane) - 0.47, float(lane) + 0.47, 1.0, beam), PackedColorArray([
					Color(color, 0.55 * _flash[lane]), Color(color, 0.55 * _flash[lane]), Color(color, 0.0), Color(color, 0.0)]))
	# Renglones: dos por tiempo.
	var beat: float = _game.get_beat() * 0.5
	var first: int = ceili((_game.get_time() - _game.first_beat_offset) / beat)
	for i: int in range(first, first + 12):
		var depth: float = (_game.first_beat_offset + float(i) * beat - _game.get_time()) / _game.travel_time
		if depth > 1.0:
			break
		var s: float = _scale_at(depth)
		draw_line(Vector2(_lane_x(-0.76, s), _y_at(s)), Vector2(_lane_x(3.7, s), _y_at(s)), RULE, 3.0 if i % 8 == 0 else 2.0)
	for edge: int in range(1, 4):
		var x: float = float(edge) - 0.5
		draw_line(Vector2(_lane_x(x, near), _y_at(near)), Vector2(_lane_x(x, far), _y_at(far)), Color(PEN, 0.22), 2.0)
	for side: float in [-0.53, 3.53]:
		draw_line(Vector2(_lane_x(side, near), _y_at(near)), Vector2(_lane_x(side, far), _y_at(far)), Color(RED, 0.65), 3.0)
	# Agujeros y anillas del cuaderno en el borde izquierdo.
	for i: int in 9:
		var s: float = _scale_at(float(i) / 9.0)
		var hole: Vector2 = Vector2(_lane_x(-0.66, s), _y_at(s))
		draw_circle(hole, 7.0 * s, BOARD.darkened(0.35))
		draw_line(hole, hole + Vector2(-26.0, -5.0) * s, Color("c8ccd8"), maxf(5.0 * s, 2.0))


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
		var color: Color = Color("9a9488") if missed else LANE_COLORS[lane]
		var head: float = maxf(left, 0.0) if holding else left
		if length > 0.0:
			var near: float = _scale_at(maxf(head, -0.1) / _game.travel_time)
			var far: float = _scale_at(clampf((left + length) / _game.travel_time, 0.0, 1.0))
			if near > far:
				draw_colored_polygon(_strip(float(lane) - 0.2, float(lane) + 0.2, near, far), Color(color, 0.85 if holding else 0.55))
				draw_colored_polygon(_strip(float(lane) - 0.06, float(lane) + 0.06, near, far), Color(color.lightened(0.6), 1.0 if holding else 0.8))
		if left < -0.25 and not holding:
			continue
		var s: float = _scale_at(maxf(head, -0.12) / _game.travel_time)
		var at: Vector2 = Vector2(_lane_x(float(lane), s), _y_at(s))
		var alpha: float = clampf((_game.travel_time - left) * 5.0, 0.0, 1.0)
		_note_chip(at, s, lane, color, alpha, str(note["symbol"]))


## Respuesta en un pósit: sombra, esquina doblada, flecha y el símbolo escrito a boli.
func _note_chip(at: Vector2, s: float, lane: int, color: Color, alpha: float, symbol: String) -> void:
	var half: Vector2 = Vector2(54.0, 30.0) * s
	var fold: float = half.y * 0.55
	var note: PackedVector2Array = PackedVector2Array([
		at + Vector2(-half.x, -half.y), at + Vector2(half.x, -half.y), at + Vector2(half.x, half.y - fold),
		at + Vector2(half.x - fold, half.y), at + Vector2(-half.x, half.y)])
	draw_rect(Rect2(at - half + Vector2(6.0, 9.0) * s, half * 2.0), Color(0.0, 0.0, 0.0, 0.28 * alpha))
	draw_colored_polygon(note, Color(color.lightened(0.12), alpha))
	draw_colored_polygon(PackedVector2Array([at + Vector2(half.x, half.y - fold), at + Vector2(half.x - fold, half.y),
			at + Vector2(half.x - fold, half.y - fold)]), Color(color.darkened(0.3), alpha))
	note.append(note[0])
	draw_polyline(note, Color(INK, alpha), maxf(3.0 * s, 1.5))
	draw_rect(Rect2(at.x - half.x * 0.34, at.y - half.y - 6.0 * s, half.x * 0.68, 12.0 * s), Color(TAPE, TAPE.a * alpha))
	_arrow(at + Vector2(0.0, 2.0 * s), lane, 24.0 * s, Color(INK, alpha))
	_arrow(at + Vector2(0.0, 2.0 * s), lane, 17.0 * s, Color(1.0, 1.0, 1.0, alpha))
	_text(symbol, at + Vector2(-60.0, -half.y - 8.0 * s), maxi(int(40.0 * s), 18), Color(PEN, alpha), 120.0)


func _chip_shape(at: Vector2, half: Vector2) -> PackedVector2Array:
	var cut: float = half.y * 0.45
	return PackedVector2Array([
		at + Vector2(-half.x + cut, -half.y), at + Vector2(half.x - cut, -half.y), at + Vector2(half.x, -half.y + cut),
		at + Vector2(half.x, half.y - cut), at + Vector2(half.x - cut, half.y), at + Vector2(-half.x + cut, half.y),
		at + Vector2(-half.x, half.y - cut), at + Vector2(-half.x, -half.y + cut)])


func _draw_receptors() -> void:
	var pulse: float = _beat_pulse()
	draw_line(Vector2(_lane_x(-0.55, 1.0), HIT_Y), Vector2(_lane_x(3.55, 1.0), HIT_Y), RED, 5.0 + 3.0 * pulse)
	for lane: int in 4:
		var color: Color = LANE_COLORS[lane]
		var at: Vector2 = Vector2(_lane_x(float(lane), 1.0), HIT_Y)
		var held: bool = Input.is_action_pressed(RhythmExamMinigame.ACTIONS[lane])
		var grow: float = 1.0 + 0.1 * _flash[lane] + 0.04 * pulse
		var shape: PackedVector2Array = _chip_shape(at, Vector2(54.0, 30.0) * grow)
		draw_colored_polygon(shape, Color(color, 0.6) if held else Color(PAPER, 0.82))
		shape.append(shape[0])
		draw_polyline(shape, color.darkened(0.15).lightened(0.4 * _flash[lane]), 5.0)
		_arrow(at, lane, 20.0 * grow, Color(INK if held else color.darkened(0.2), 0.9))
		if _burst[lane] > 0.0:
			var radius: float = 40.0 + (1.0 - _burst[lane]) * 70.0
			draw_arc(at, radius, 0.0, TAU, 32, Color(color, _burst[lane]), 3.0 + 7.0 * _burst[lane])
		# Tecla física debajo.
		var key: Rect2 = Rect2(at.x - 22.0, HIT_Y + 46.0 + (4.0 if held else 0.0), 44.0, 40.0)
		draw_rect(Rect2(key.position.x, HIT_Y + 54.0, 44.0, 40.0), Color("5a5f7a"))
		draw_rect(key, PAPER if not held else color.lightened(0.4))
		draw_rect(key, INK, false, 3.0)
		_text(KEY_HINTS[lane], key.position + Vector2(0.0, 30.0), 34, INK, 44.0)


# ------------------------------------------------------------- Marcador y reacciones

func _draw_scoreboard() -> void:
	var x: float = 34.0 - (1.0 - ease(_open, 0.35)) * 340.0
	_card(Rect2(x, 110.0, 270.0, 100.0))
	_text("EXAM_POINTS_LABEL", Vector2(x, 140.0), 22, PEN, 270.0, TITLE_FONT)
	_text("%07d" % roundi(_shown_score), Vector2(x, 194.0), 58, INK, 270.0)

	# Racha en un pósit que da saltos.
	var combo: int = _game.get_combo()
	var note: Rect2 = Rect2(x + 28.0, 244.0, 214.0, 190.0)
	var tilt: float = -0.04 + 0.02 * sin(_clock * 2.0)
	_push(note.get_center(), tilt, 1.0 + 0.06 * _combo_pop)
	var local: Rect2 = Rect2(-note.size * 0.5, note.size)
	draw_rect(Rect2(local.position + Vector2(8.0, 10.0), local.size), Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(local, GOLD if combo < 20 else Color("ff9e54"))
	draw_rect(Rect2(-34.0, local.position.y - 12.0, 68.0, 24.0), Color(1.0, 1.0, 1.0, 0.6))
	_text("EXAM_COMBO", Vector2(local.position.x, -50.0), 26, INK, note.size.x, TITLE_FONT)
	_text(str(combo), Vector2(local.position.x, 40.0), 110, INK if combo < 10 else RED, note.size.x)
	_text(tr("EXAM_MULTIPLIER") % _game.get_multiplier(), Vector2(local.position.x, 76.0), 26, INK, note.size.x)
	_pop()

	# Termómetro de la nota que llevas.
	var live: int = _game.get_live_grade()
	_card(Rect2(x, 470.0, 270.0, 132.0))
	_text("EXAM_LIVE_GRADE", Vector2(x, 500.0), 18, PEN, 270.0, TITLE_FONT)
	for i: int in 10:
		var cell: Rect2 = Rect2(x + 16.0 + 24.0 * float(i), 512.0 + 18.0 - 2.0 * float(i), 20.0, 24.0 + 2.0 * float(i))
		var tone: Color = _grade_color(i + 1)
		draw_rect(cell, tone if i < live else Color("e4dac0"))
		draw_rect(cell, Color(INK, 0.55), false, 2.0)
		if i < live:
			draw_rect(Rect2(cell.position, Vector2(20.0, 5.0)), Color(1.0, 1.0, 1.0, 0.35))
	_text("%d / 10" % live, Vector2(x, 592.0), 34, _grade_color(live).darkened(0.35), 270.0)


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
	_card(rect)
	var frame: Rect2 = Rect2(rect.position + Vector2(47.0, 36.0), Vector2(176.0, 176.0))
	draw_rect(frame, tone)
	if texture != null:
		var drop: float = clampf(8.0 - sin(hop * PI) * 8.0 + sin(_clock * 2.2) * 1.5, 0.0, 10.0)
		var size_px: Vector2 = texture.get_size()
		var shown: float = (frame.size.y - drop) / frame.size.y
		draw_texture_rect_region(texture, Rect2(frame.position + Vector2(0.0, drop), Vector2(frame.size.x, frame.size.y - drop)),
				Rect2(Vector2.ZERO, Vector2(size_px.x, size_px.y * shown)))
	draw_rect(frame, Color.WHITE, false, 6.0)
	draw_rect(frame.grow(3.0), Color(INK, 0.5), false, 2.0)
	_text(title, rect.position + Vector2(0.0, 28.0), 18, PEN, rect.size.x, TITLE_FONT)
	var bubble: Rect2 = Rect2(rect.position + Vector2(14.0, 224.0), Vector2(rect.size.x - 28.0, 44.0))
	draw_colored_polygon(PackedVector2Array([bubble.position + Vector2(112.0, 1.0), bubble.position + Vector2(130.0, -14.0),
			bubble.position + Vector2(142.0, 1.0)]), Color.WHITE)
	draw_rect(bubble, Color.WHITE)
	draw_rect(bubble, Color(PEN, 0.6), false, 2.0)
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
			Vector2(x + DESIGN.x + 40.0, 276.0), Vector2(x - 40.0, 294.0)]), Color(BOARD.darkened(0.3), 0.97))
	draw_line(Vector2(x - 40.0, 214.0), Vector2(x + DESIGN.x + 40.0, 196.0), WOOD, 14.0)
	draw_line(Vector2(x - 40.0, 294.0), Vector2(x + DESIGN.x + 40.0, 276.0), WOOD, 14.0)
	_outlined(_banner_text, Vector2(x, 262.0), 42, CHALK, DESIGN.x)


func _draw_countdown() -> void:
	var left: float = _game.get_song_start() - _game.get_time()
	var beat: float = _game.get_beat()
	if left <= -beat:
		return
	var beats_left: int = ceili(left / beat)
	if beats_left > 4:
		var slate: Rect2 = Rect2(390.0, 180.0, 500.0, 220.0)
		draw_rect(slate, BOARD.darkened(0.25))
		_wood_frame(slate, 14.0)
		_outlined("EXAM_INTRO_TITLE", Vector2(390.0, 244.0), 46, GOLD, 500.0)
		_text("EXAM_INTRO_1", Vector2(390.0, 292.0), 30, CHALK, 500.0)
		_text("EXAM_INTRO_2", Vector2(390.0, 320.0), 30, CHALK, 500.0)
		_text("EXAM_INTRO_3", Vector2(390.0, 366.0), 30, Color("ffe08a"), 500.0)
		return
	var message: String = "EXAM_GO" if beats_left <= 0 else str(beats_left)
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
	for corner: float in [sheet.position.x - 30.0, sheet.end.x - 70.0]:
		draw_rect(Rect2(corner, sheet.position.y - 12.0, 100.0, 30.0), TAPE)
	var y: float = sheet.position.y
	_text("EXAM_REPORT_TITLE", Vector2(sheet.position.x, y + 58.0), 40, INK, sheet.size.x, TITLE_FONT)
	_text("EXAM_REPORT_HEADER", Vector2(sheet.position.x, y + 94.0), 28, Color("3a4a8a"), sheet.size.x)

	var total: int = _game.get_notes().size()
	var rows: Array[Array] = [["EXAM_ROW_PERFECT", _game.get_perfects(), Color("2f9a54")], ["EXAM_ROW_GOOD", _game.get_goods(), Color("2f7ac0")],
			["EXAM_ROW_MISS", _game.get_misses(), RED]]
	for i: int in rows.size():
		var shown: float = ease(clampf((t - 0.5 - 0.3 * float(i)) / 0.5, 0.0, 1.0), 0.5)
		var at: Vector2 = Vector2(sheet.position.x + 90.0, y + 176.0 + 68.0 * float(i))
		_text(str(rows[i][0]), at, 34, INK, -1.0)
		draw_rect(Rect2(at.x, at.y + 12.0, 300.0, 18.0), Color("dfd6bc"))
		draw_rect(Rect2(at.x, at.y + 12.0, 300.0 * float(int(rows[i][1])) / maxf(float(total), 1.0) * shown, 18.0), rows[i][2] as Color)
		draw_rect(Rect2(at.x, at.y + 12.0, 300.0, 18.0), INK, false, 2.0)
		_text(str(roundi(float(int(rows[i][1])) * shown)), Vector2(at.x + 190.0, at.y), 36, rows[i][2] as Color, 110.0)
	var extra: float = ease(clampf((t - 1.4) / 0.5, 0.0, 1.0), 0.5)
	_text(tr("EXAM_BEST_STREAK") % roundi(float(_game.get_best_combo()) * extra), Vector2(sheet.position.x + 90.0, y + 400.0), 34, INK, -1.0)
	_text(tr("EXAM_POINTS") % roundi(float(_game.get_score()) * extra), Vector2(sheet.position.x + 90.0, y + 440.0), 34, INK, -1.0)

	var center: Vector2 = Vector2(sheet.position.x + 578.0, y + 300.0)
	_text("EXAM_GRADE", Vector2(center.x - 100.0, center.y - 130.0), 36, INK, 200.0, TITLE_FONT)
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
			_text(tr("EXAM_HARRIS_SAYS") % tr(_comment(grade)), Vector2(sheet.position.x, y + 556.0), 32, Color("8a3a3a"), sheet.size.x)
	if t > 3.2 and fmod(t, 0.9) < 0.62:
		_text("EXAM_HAND_IN", Vector2(sheet.position.x, y + 610.0), 32, INK, sheet.size.x)


func _verdict(grade: int) -> String:
	if grade >= 9:
		return "EXAM_VERDICT_A"
	if grade >= 7:
		return "EXAM_VERDICT_B"
	if grade >= 5:
		return "EXAM_VERDICT_C"
	return "EXAM_VERDICT_F"


func _comment(grade: int) -> String:
	if grade >= 9:
		return "EXAM_COMMENT_A"
	if grade >= 7:
		return "EXAM_COMMENT_B"
	if grade >= 5:
		return "EXAM_COMMENT_C"
	return "EXAM_COMMENT_F"


# ------------------------------------------------------------- Primitivas

## Dibuja en un sistema local (centrado en `at`, girado y escalado) hasta `_pop()`.
func _push(at: Vector2, angle: float, factor: float) -> void:
	draw_set_transform_matrix(_base * Transform2D(angle, Vector2(factor, factor), 0.0, at))


func _pop() -> void:
	draw_set_transform_matrix(_base)


## Ficha de cartulina pegada con celo.
func _card(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position + Vector2(8.0, 9.0), rect.size), Color(0.0, 0.0, 0.0, 0.32))
	draw_rect(rect, PAPER)
	var line: float = rect.position.y + 40.0
	while line < rect.end.y - 8.0:
		draw_rect(Rect2(rect.position.x, line, rect.size.x, 2.0), Color(RULE, 0.55))
		line += 24.0
	draw_rect(rect, Color(INK, 0.75), false, 3.0)
	draw_rect(Rect2(rect.get_center().x - 36.0, rect.position.y - 10.0, 72.0, 20.0), TAPE)


## Marco de madera alrededor de `inner`.
func _wood_frame(inner: Rect2, thickness: float) -> void:
	var outer: Rect2 = inner.grow(thickness)
	draw_rect(Rect2(outer.position, Vector2(outer.size.x, thickness)), WOOD)
	draw_rect(Rect2(outer.position.x, inner.end.y, outer.size.x, thickness), WOOD)
	draw_rect(Rect2(outer.position.x, inner.position.y, thickness, inner.size.y), WOOD)
	draw_rect(Rect2(inner.end.x, inner.position.y, thickness, inner.size.y), WOOD)
	draw_rect(Rect2(outer.position, Vector2(outer.size.x, 4.0)), WOOD.lightened(0.28))
	draw_rect(inner.grow(2.0), WOOD_DARK, false, 4.0)
	draw_rect(outer, WOOD_DARK, false, 3.0)


func _arrow(center: Vector2, lane: int, radius: float, color: Color) -> void:
	var angle: float = [PI, PI * 0.5, -PI * 0.5, 0.0][lane]
	var points: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in [Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, -0.4), Vector2(-0.9, -0.4), Vector2(-0.9, 0.4), Vector2(0.0, 0.4), Vector2(0.0, 1.0)]:
		points.append(center + p.rotated(angle) * radius)
	draw_colored_polygon(points, color)


## Texto centrado en `width` a partir de `pos` (línea base); con width -1, alineado a la izquierda.
func _text(message: String, pos: Vector2, font_size: int, color: Color, width: float, font: Font = BODY_FONT) -> void:
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font, pos, tr(message), align, width, font_size, color)


func _outlined(message: String, pos: Vector2, font_size: int, color: Color, width: float) -> void:
	draw_string_outline(TITLE_FONT, pos, tr(message), HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 14, Color(INK, color.a))
	draw_string(TITLE_FONT, pos, tr(message), HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
