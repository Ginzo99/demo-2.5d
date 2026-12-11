class_name RhythmExamMinigame
extends CanvasLayer
## Examen de matemáticas como minijuego de ritmo: 4 carriles (flechas / WASD / cruceta / stick),
## notas normales, dobles y largas (mantener). Aquí están las reglas, el reloj y la nota (1-10);
## lo visual lo dibuja ExamStageView escuchando estas señales.

signal exam_started
## Puntos ganados (0 = fallo). Para quien quiera reaccionar sin conocer los detalles.
signal note_judged(points: float)
signal lane_pressed(lane: int)
signal note_hit(lane: int, perfect: bool)
signal note_missed(lane: int)
## Pulsación sin ninguna nota cerca.
signal stray_pressed(lane: int)
## Fin de una nota larga: `complete` si se mantuvo hasta el final.
signal hold_ended(lane: int, complete: bool)
signal question_changed(index: int)
signal graded(grade: int)
signal finished(grade: int)

enum State { IDLE, PLAYING, RESULT }

const ACTIONS: Array[StringName] = [&"move_left", &"move_down", &"move_up", &"move_right"]
const QUESTIONS: PackedStringArray = ["EXAM_Q1", "EXAM_Q2", "EXAM_Q3"]
const SYMBOLS: PackedStringArray = ["x²", "π", "√2", "∑", "7", "-b", "∫", "½", "x=3", "90°", "2a", "∞"]
const HOLD_WEIGHT: float = 0.5

@export_group("Música")
## Música propia del examen. Vacío = base sintetizada.
@export var music: AudioStream
@export var bpm: float = 108.0
## Segundo de la música en el que cae el primer pulso.
@export var first_beat_offset: float = 0.0
@export var count_in_bars: int = 2
## Compases de cada una de las tres preguntas.
@export var bars_per_question: int = 6

@export_group("Sonidos")
## Cualquiera vacío = sonido sintetizado.
@export var hit_sfx: AudioStream
@export var miss_sfx: AudioStream
@export var milestone_sfx: AudioStream
@export var stamp_sfx: AudioStream
@export var pass_sfx: AudioStream
@export var fail_sfx: AudioStream

@export_group("Dificultad")
## Segundos que tarda una respuesta en llegar a la línea.
@export var travel_time: float = 1.7
@export var perfect_window: float = 0.07
@export var good_window: float = 0.15
@export var good_points: float = 0.7
## Penalización (en notas) por pulsar sin que haya ninguna: evita aporrear.
@export var stray_penalty: float = 0.25

@export_group("Primera vez")
## 1ª vuelta del bucle: Evan no se sabe nada. Notas más rápidas, ventanas más estrechas y partitura más densa.
@export var first_time_travel_time: float = 1.3
@export var first_time_window_scale: float = 0.7
@export var first_time_good_points: float = 0.55
@export var first_time_stray_penalty: float = 0.4

@export_group("Bucle temporal")
## Evan ya ha hecho este examen: ventanas más anchas, notas más lentas y partitura más sencilla.
@export var foreknowledge: bool = false
@export var foreknowledge_window_scale: float = 1.7
@export var foreknowledge_travel_time: float = 2.15
@export var foreknowledge_good_points: float = 0.9

var _first_time: bool = false
var _base_tuning: Array[float] = []
var _state: State = State.IDLE
var _view: ExamStageView
var _player: AudioStreamPlayer
var _stream: AudioStream
# Cada nota: { "time", "lane", "length" (0 = normal), "symbol", "done", "missed", "holding" }.
var _notes: Array[Dictionary] = []
var _time: float = 0.0
var _end_time: float = 0.0
var _points: float = 0.0
var _passed_weight: float = 0.0
var _total_weight: float = 0.0
var _penalty: float = 0.0
var _score: int = 0
var _combo: int = 0
var _best_combo: int = 0
var _perfects: int = 0
var _goods: int = 0
var _misses: int = 0
var _grade: int = 1
var _result_time: float = 0.0
var _question: int = -1


func _ready() -> void:
	add_to_group(&"glitch_quiet") # Sin glitches ambientales mientras se ve.
	layer = 95 # Debajo del diálogo (100) y de la pausa (110).
	_view = ExamStageView.new()
	_view.name = "Stage"
	_view.setup(self)
	add_child(_view)
	_player = AudioStreamPlayer.new()
	_player.bus = &"Music"
	add_child(_player)
	hide()


## Genera la música y los sonidos antes de empezar, para no dar un tirón al abrir la hoja.
func prepare() -> void:
	if _stream != null:
		return
	_stream = music if music != null else ExamBeatSynth.build(bpm, count_in_bars + bars_per_question * QUESTIONS.size(), count_in_bars)
	if hit_sfx == null:
		hit_sfx = ExamBeatSynth.blip(84)
	if miss_sfx == null:
		miss_sfx = ExamBeatSynth.buzz()
	if milestone_sfx == null:
		milestone_sfx = ExamBeatSynth.arpeggio([72, 76, 79, 84], 0.07)
	if stamp_sfx == null:
		stamp_sfx = ExamBeatSynth.thud()
	if pass_sfx == null:
		pass_sfx = ExamBeatSynth.arpeggio([69, 73, 76, 81, 76, 81, 85], 0.11)
	if fail_sfx == null:
		fail_sfx = ExamBeatSynth.arpeggio([64, 63, 62, 56], 0.24)


## Modo «ya me lo sé» (2ª vuelta del bucle en adelante). Llamar antes de start().
func set_foreknowledge(on: bool) -> void:
	if on == foreknowledge:
		return
	foreknowledge = on
	var k: float = foreknowledge_window_scale if on else 1.0 / foreknowledge_window_scale
	perfect_window *= k
	good_window *= k
	if on:
		travel_time = foreknowledge_travel_time
		good_points = foreknowledge_good_points
		stray_penalty *= 0.4


## Modo difícil de la primera vez. Llamar antes de start(); no se combina con `foreknowledge`.
func set_first_time(on: bool) -> void:
	if on == _first_time or (on and foreknowledge):
		return
	_first_time = on
	if on:
		_base_tuning = [travel_time, perfect_window, good_window, good_points, stray_penalty]
		travel_time = first_time_travel_time
		perfect_window *= first_time_window_scale
		good_window *= first_time_window_scale
		good_points = first_time_good_points
		stray_penalty = first_time_stray_penalty
	elif _base_tuning.size() == 5:
		travel_time = _base_tuning[0]
		perfect_window = _base_tuning[1]
		good_window = _base_tuning[2]
		good_points = _base_tuning[3]
		stray_penalty = _base_tuning[4]


func start() -> void:
	if _state != State.IDLE:
		return
	prepare()
	_build_chart()
	_points = 0.0
	_passed_weight = 0.0
	_penalty = 0.0
	_score = 0
	_combo = 0
	_best_combo = 0
	_perfects = 0
	_goods = 0
	_misses = 0
	_question = -1
	_time = -0.8
	_state = State.PLAYING
	_player.stream = _stream
	AudioManager.stop_music(0.6)
	show()
	_view.open()
	exam_started.emit()


func is_playing() -> bool:
	return _state == State.PLAYING


## Nota del 1 al 10 según la precisión (0..1).
static func grade_for(accuracy: float) -> int:
	return clampi(roundi(1.0 + clampf(accuracy, 0.0, 1.0) * 9.0), 1, 10)


# ------------------------------------------------------------- Consulta (para la vista)

func get_state() -> State:
	return _state


func get_time() -> float:
	return _time


func get_notes() -> Array[Dictionary]:
	return _notes


func get_combo() -> int:
	return _combo


func get_best_combo() -> int:
	return _best_combo


func get_score() -> int:
	return _score


func get_multiplier() -> int:
	return 1 + mini(_combo / 10, 3)


func get_perfects() -> int:
	return _perfects


func get_goods() -> int:
	return _goods


func get_misses() -> int:
	return _misses


func get_grade() -> int:
	return _grade


func get_result_time() -> float:
	return _result_time


## Nota que saldría si el examen acabase ahora.
func get_live_grade() -> int:
	if _passed_weight <= 0.0:
		return 10
	return grade_for((_points - _penalty) / (_passed_weight * 0.95))


func get_beat() -> float:
	return 60.0 / bpm


## Segundo en el que empieza la primera pregunta.
func get_song_start() -> float:
	return first_beat_offset + float(count_in_bars) * 4.0 * get_beat()


func get_progress() -> float:
	return clampf((_time - get_song_start()) / maxf(_end_time - get_song_start(), 0.1), 0.0, 1.0)


# ------------------------------------------------------------- Bucle

func _process(delta: float) -> void:
	if _state == State.IDLE:
		return
	if _state == State.PLAYING:
		_advance_clock(delta)
		_update_question()
		_read_input()
		_update_holds()
		_expire_notes()
		if _time >= _end_time:
			_show_result()
	else:
		_result_time += delta
		if _result_time > 3.2 and Input.is_action_just_pressed(Interactable.ADVANCE_ACTION):
			_close()


## Reloj de la canción: avanza con delta y se corrige hacia la posición real del audio.
func _advance_clock(delta: float) -> void:
	_time += delta
	if not _player.playing:
		if _time >= 0.0 and _time < 1.0:
			_player.play(_time)
		return
	var audio: float = _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	if absf(audio - _time) < 0.3:
		_time = lerpf(_time, audio, 0.1)


func _update_question() -> void:
	if _time < get_song_start():
		return
	var length: float = float(bars_per_question) * 4.0 * get_beat()
	var index: int = clampi(int((_time - get_song_start()) / length), 0, QUESTIONS.size() - 1)
	if index != _question:
		_question = index
		question_changed.emit(index)


# ------------------------------------------------------------- Partitura

func _build_chart() -> void:
	_notes.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1998
	var beat: float = get_beat()
	var last_lane: int = -1
	# Hasta cuándo está ocupado cada carril por una nota larga.
	var busy: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var total_bars: int = bars_per_question * QUESTIONS.size()
	for bar: int in total_bars:
		var question: int = bar / bars_per_question
		if foreknowledge:
			question = mini(question, 1) # Sin la parte densa del final.
		elif _first_time:
			question += 1 # Un nivel más denso en cada pregunta; la última, a semicorcheas.
		var odd: bool = bar % 2 == 1
		var beats: Array[float] = []
		var hold_beat: float = -1.0
		var chord_beat: float = -1.0
		# 1: negras y alguna larga. 2: corcheas. 3: denso y con dobles.
		match question:
			0:
				beats.assign([0.0, 1.0, 2.0] if odd else [0.0, 2.0])
				hold_beat = 2.0 if odd else -1.0
			1:
				beats.assign([0.0, 1.5, 2.0, 3.0] if odd else [0.0, 1.0, 2.0, 2.5])
				hold_beat = 0.0 if bar % 3 == 0 else -1.0
				chord_beat = 3.0 if bar % 4 == 3 else -1.0
			2:
				beats.assign([0.0, 1.0, 1.5, 2.0, 2.5, 3.0] if odd else [0.0, 0.5, 1.0, 2.0, 3.0])
				chord_beat = 0.0 if not odd else -1.0
				hold_beat = 3.0 if bar % 3 == 1 else -1.0
			_:
				beats.assign([0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5] if odd else [0.0, 0.5, 1.0, 1.75, 2.0, 2.5, 3.0, 3.25, 3.5])
				chord_beat = 2.0 if odd else 0.0
				hold_beat = 1.0 if bar % 2 == 0 else -1.0
		for b: float in beats:
			var time: float = first_beat_offset + (float(count_in_bars + bar) * 4.0 + b) * beat
			var free: Array[int] = []
			for i: int in 4:
				if busy[i] < time - 0.01:
					free.append(i)
			if free.is_empty():
				continue
			if free.size() > 1 and rng.randf() < 0.7:
				free.erase(last_lane)
			var lane: int = free[rng.randi() % free.size()]
			last_lane = lane
			var length: float = beat * 1.0 if is_equal_approx(b, hold_beat) else 0.0
			if length > 0.0:
				busy[lane] = time + length + beat * 0.25
			_add_note(time, lane, length, rng)
			if is_equal_approx(b, chord_beat) and not foreknowledge:
				free.erase(lane)
				if not free.is_empty():
					_add_note(time, free[rng.randi() % free.size()], 0.0, rng)
	_total_weight = 0.0
	for note: Dictionary in _notes:
		_total_weight += 1.0 + (HOLD_WEIGHT if float(note["length"]) > 0.0 else 0.0)
	_end_time = first_beat_offset + float(count_in_bars + total_bars) * 4.0 * beat + beat * 2.0


func _add_note(time: float, lane: int, length: float, rng: RandomNumberGenerator) -> void:
	_notes.append({
		"time": time, "lane": lane, "length": length, "symbol": SYMBOLS[rng.randi() % SYMBOLS.size()],
		"done": false, "missed": false, "holding": false,
	})


# ------------------------------------------------------------- Juicio

func _read_input() -> void:
	for lane: int in 4:
		if Input.is_action_just_pressed(ACTIONS[lane]):
			_press(lane)


func _press(lane: int) -> void:
	lane_pressed.emit(lane)
	var best: int = -1
	var best_error: float = good_window
	for i: int in _notes.size():
		var note: Dictionary = _notes[i]
		if note["done"] or int(note["lane"]) != lane:
			continue
		var error: float = absf(float(note["time"]) - _time)
		if error <= best_error:
			best = i
			best_error = error
	if best == -1:
		if not _notes.is_empty() and _time > float(_notes[0]["time"]) - 1.0:
			_penalty += stray_penalty
			_combo = 0
			stray_pressed.emit(lane)
		return
	var hit: Dictionary = _notes[best]
	hit["done"] = true
	hit["holding"] = float(hit["length"]) > 0.0
	var perfect: bool = best_error <= perfect_window
	_perfects += 1 if perfect else 0
	_goods += 0 if perfect else 1
	_passed_weight += 1.0
	_reward(1.0 if perfect else good_points, 300 if perfect else 200)
	AudioManager.play_sfx(hit_sfx, -6.0, [1.0, 1.122, 1.26, 1.498][lane])
	note_hit.emit(lane, perfect)


func _reward(value: float, score: int) -> void:
	_points += value
	_combo += 1
	_best_combo = maxi(_best_combo, _combo)
	_score += score * get_multiplier()
	if _combo % 10 == 0:
		AudioManager.play_sfx(milestone_sfx, -4.0)
	note_judged.emit(value)


## Notas largas: hay que seguir pulsando hasta que termine la cola.
func _update_holds() -> void:
	for note: Dictionary in _notes:
		if not note["holding"]:
			continue
		var lane: int = int(note["lane"])
		var end: float = float(note["time"]) + float(note["length"])
		var complete: bool = _time >= end - good_window
		if not complete and Input.is_action_pressed(ACTIONS[lane]):
			continue
		note["holding"] = false
		_passed_weight += HOLD_WEIGHT
		if complete:
			_reward(HOLD_WEIGHT, 150)
		else:
			_combo = 0
		hold_ended.emit(lane, complete)


func _expire_notes() -> void:
	for note: Dictionary in _notes:
		if not note["done"] and _time - float(note["time"]) > good_window:
			note["done"] = true
			note["missed"] = true
			_combo = 0
			_misses += 1
			_passed_weight += 1.0 + (HOLD_WEIGHT if float(note["length"]) > 0.0 else 0.0)
			AudioManager.play_sfx(miss_sfx, -8.0)
			note_missed.emit(int(note["lane"]))
			note_judged.emit(0.0)


func _accuracy() -> float:
	return clampf((_points - _penalty) / maxf(_total_weight * 0.95, 1.0), 0.0, 1.0)


# ------------------------------------------------------------- Final

func _show_result() -> void:
	_state = State.RESULT
	_result_time = 0.0
	_grade = grade_for(_accuracy())
	graded.emit(_grade)


func _close() -> void:
	_state = State.IDLE
	_player.stop()
	hide()
	var scene: Node = get_tree().current_scene
	if scene != null:
		var ambient: Variant = scene.get(AudioManager.SCENE_MUSIC_PROPERTY)
		if ambient is AudioStream:
			AudioManager.play_music(ambient as AudioStream)
	finished.emit(_grade)
