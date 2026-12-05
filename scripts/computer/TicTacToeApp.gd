class_name TicTacToeApp
extends HBoxContainer
## Tres en raya contra «Byte» (un nivel): gana si puede, casi siempre bloquea,
## y si no, prefiere centro y esquinas. Se puede ganar. Marcas y línea ganadora animadas.

signal game_over(result: int)

enum Cell { EMPTY, PLAYER, BOT }
enum Result { NONE, PLAYER_WIN, BOT_WIN, DRAW }

const LINES: Array[Array] = [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],
	[0, 3, 6], [1, 4, 7], [2, 5, 8],
	[0, 4, 8], [2, 4, 6],
]
const INK: Color = Color("2b2d42")
const INK_SOFT: Color = Color("6b6d85")
const X_COLOR: Color = Color("e8645a")
const O_COLOR: Color = Color("3f8fd8")
const BOARD_BG: Color = Color("fffaf0")
const GRID: Color = Color("2b2d42")

## Probabilidad de que el bot bloquee una jugada ganadora del jugador.
@export_range(0.0, 1.0) var block_chance: float = 0.7
## Probabilidad de jugar al azar cuando no hay amenaza.
@export_range(0.0, 1.0) var random_chance: float = 0.25
@export var bot_delay: float = 0.65

var _cells: Array[int] = []
var _anim: Array[float] = []
var _result: Result = Result.NONE
var _win_line: Array = []
var _win_anim: float = 0.0
var _bot_turn: bool = false
var _player_starts: bool = true
var _hover: int = -1
var _score_player: int = 0
var _score_bot: int = 0
var _score_draw: int = 0
var _think_t: float = 0.0

var _board: Control
var _status: Label
var _score_label: Label
var _new_button: Button


func setup() -> void:
	add_theme_constant_override(&"separation", 26)
	_build()
	_new_game()


func _process(delta: float) -> void:
	var dirty: bool = false
	for i: int in 9:
		if _cells[i] != Cell.EMPTY and _anim[i] < 1.0:
			_anim[i] = minf(_anim[i] + delta * 5.0, 1.0)
			dirty = true
	if not _win_line.is_empty() and _win_anim < 1.0:
		_win_anim = minf(_win_anim + delta * 3.0, 1.0)
		dirty = true
	if _bot_turn:
		_think_t += delta
		_status.text = "Byte está pensando" + ".".repeat(1 + int(_think_t * 4.0) % 3)
	if dirty:
		_board.queue_redraw()


func _build() -> void:
	var board_holder: MarginContainer = MarginContainer.new()
	board_holder.add_theme_constant_override(&"margin_left", 18)
	board_holder.add_theme_constant_override(&"margin_top", 18)
	board_holder.add_theme_constant_override(&"margin_bottom", 18)
	add_child(board_holder)
	_board = Control.new()
	_board.custom_minimum_size = Vector2(336.0, 336.0)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_on_board_input)
	_board.mouse_exited.connect(func() -> void:
		_hover = -1
		_board.queue_redraw())
	board_holder.add_child(_board)

	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override(&"separation", 10)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(side)
	var title: Label = Label.new()
	title.text = "TRES EN RAYA"
	title.add_theme_font_size_override(&"font_size", 46)
	title.add_theme_color_override(&"font_color", INK)
	side.add_child(title)
	var lvl: Label = Label.new()
	lvl.text = "Nivel 1  ·  contra BYTE el bot"
	lvl.add_theme_font_size_override(&"font_size", 24)
	lvl.add_theme_color_override(&"font_color", INK_SOFT)
	side.add_child(lvl)
	var legend: HBoxContainer = HBoxContainer.new()
	legend.add_theme_constant_override(&"separation", 18)
	side.add_child(legend)
	legend.add_child(_legend_label("Tú: X", X_COLOR))
	legend.add_child(_legend_label("Byte: O", O_COLOR))
	var card: PanelContainer = PanelContainer.new()
	var csb: StyleBoxFlat = StyleBoxFlat.new()
	csb.bg_color = Color("e6dfd0")
	csb.set_corner_radius_all(8)
	csb.set_content_margin_all(12.0)
	card.add_theme_stylebox_override(&"panel", csb)
	side.add_child(card)
	_score_label = Label.new()
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.add_theme_font_size_override(&"font_size", 30)
	_score_label.add_theme_color_override(&"font_color", INK)
	card.add_child(_score_label)
	_status = Label.new()
	_status.custom_minimum_size = Vector2(0.0, 40.0)
	_status.add_theme_font_size_override(&"font_size", 32)
	_status.add_theme_color_override(&"font_color", INK)
	side.add_child(_status)
	_new_button = ComputerWindow.make_button("Nueva partida", Color("2b2d42"), Color("ffb86b"), 28)
	_new_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_new_button.pressed.connect(_new_game)
	side.add_child(_new_button)
	_update_score()


func _legend_label(text: String, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", 28)
	l.add_theme_color_override(&"font_color", color)
	return l


func _new_game() -> void:
	_cells.clear()
	_anim.clear()
	for i: int in 9:
		_cells.append(Cell.EMPTY)
		_anim.append(0.0)
	_result = Result.NONE
	_win_line = []
	_win_anim = 0.0
	_bot_turn = false
	if _player_starts:
		_status.text = "Tu turno. Empiezas tú."
	else:
		_start_bot_turn()
	_player_starts = not _player_starts
	_board.queue_redraw()


func _on_board_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h: int = _cell_at((event as InputEventMouseMotion).position)
		if h != _hover:
			_hover = h
			_board.queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_try_player_move(_cell_at(mb.position))


func _try_player_move(i: int) -> void:
	if i < 0 or _bot_turn or _result != Result.NONE or _cells[i] != Cell.EMPTY:
		return
	_place(i, Cell.PLAYER)
	if _check_end():
		return
	_start_bot_turn()


func _start_bot_turn() -> void:
	_bot_turn = true
	_think_t = 0.0
	var tw: Tween = create_tween()
	tw.tween_interval(bot_delay + randf() * 0.35)
	tw.tween_callback(_bot_move)


func _bot_move() -> void:
	_bot_turn = false
	if _result != Result.NONE:
		return
	_place(_choose_bot_cell(), Cell.BOT)
	if not _check_end():
		_status.text = "Tu turno."


func _choose_bot_cell() -> int:
	var win: int = _find_winning_move(Cell.BOT)
	if win >= 0:
		return win
	var block: int = _find_winning_move(Cell.PLAYER)
	if block >= 0 and randf() < block_chance:
		return block
	var free: Array[int] = []
	for i: int in 9:
		if _cells[i] == Cell.EMPTY:
			free.append(i)
	if randf() < random_chance:
		return free.pick_random()
	if _cells[4] == Cell.EMPTY:
		return 4
	var corners: Array[int] = []
	for c: int in [0, 2, 6, 8]:
		if _cells[c] == Cell.EMPTY:
			corners.append(c)
	if not corners.is_empty():
		return corners.pick_random()
	return free.pick_random()


func _find_winning_move(who: int) -> int:
	for line: Array in LINES:
		var mine: int = 0
		var empty: int = -1
		for idx: int in line:
			if _cells[idx] == who:
				mine += 1
			elif _cells[idx] == Cell.EMPTY:
				empty = idx
		if mine == 2 and empty >= 0:
			return empty
	return -1


func _place(i: int, who: int) -> void:
	_cells[i] = who
	_anim[i] = 0.0
	_board.queue_redraw()


func _check_end() -> bool:
	for line: Array in LINES:
		var a: int = _cells[line[0]]
		if a != Cell.EMPTY and a == _cells[line[1]] and a == _cells[line[2]]:
			_win_line = line
			_win_anim = 0.0
			_result = Result.PLAYER_WIN if a == Cell.PLAYER else Result.BOT_WIN
			break
	if _result == Result.NONE and not _cells.has(Cell.EMPTY):
		_result = Result.DRAW
	match _result:
		Result.PLAYER_WIN:
			_score_player += 1
			_status.text = "¡Has ganado! Toma ya."
		Result.BOT_WIN:
			_score_bot += 1
			_status.text = "Gana Byte. Bip bup."
		Result.DRAW:
			_score_draw += 1
			_status.text = "Empate. Nadie cede."
		_:
			return false
	_update_score()
	game_over.emit(_result)
	return true


func _update_score() -> void:
	_score_label.text = "Tú  %d   ·   Empates  %d   ·   Byte  %d" % [_score_player, _score_draw, _score_bot]


func _cell_at(p: Vector2) -> int:
	var s: float = _board.size.x / 3.0
	var cx: int = int(p.x / s)
	var cy: int = int(p.y / s)
	if p.x < 0.0 or p.y < 0.0 or cx > 2 or cy > 2:
		return -1
	return cy * 3 + cx


func _draw_board() -> void:
	var sz: float = _board.size.x
	var s: float = sz / 3.0
	_board.draw_rect(Rect2(Vector2(4.0, 6.0), Vector2(sz, sz)), Color(0, 0, 0, 0.15))
	_board.draw_rect(Rect2(Vector2.ZERO, Vector2(sz, sz)), BOARD_BG)
	if _hover >= 0 and _cells[_hover] == Cell.EMPTY and not _bot_turn and _result == Result.NONE:
		var hp: Vector2 = Vector2(float(_hover % 3), floorf(_hover / 3.0)) * s
		_board.draw_rect(Rect2(hp + Vector2(6, 6), Vector2(s - 12, s - 12)), Color(X_COLOR, 0.12))
		_draw_x(hp + Vector2(s, s) * 0.5, s * 0.28, 1.0, Color(X_COLOR, 0.25))
	for k: int in [1, 2]:
		_board.draw_line(Vector2(s * k, 10), Vector2(s * k, sz - 10), GRID, 6.0)
		_board.draw_line(Vector2(10, s * k), Vector2(sz - 10, s * k), GRID, 6.0)
	for i: int in 9:
		var center: Vector2 = Vector2(float(i % 3) + 0.5, floorf(i / 3.0) + 0.5) * s
		var t: float = ease(_anim[i], -2.0)
		if _cells[i] == Cell.PLAYER:
			_draw_x(center, s * 0.28, t, X_COLOR)
		elif _cells[i] == Cell.BOT:
			_board.draw_arc(center, s * 0.28, -PI * 0.5, -PI * 0.5 + TAU * t, 40, O_COLOR, 10.0)
	if not _win_line.is_empty():
		var a: Vector2 = Vector2(float(int(_win_line[0]) % 3) + 0.5, floorf(int(_win_line[0]) / 3.0) + 0.5) * s
		var b: Vector2 = Vector2(float(int(_win_line[2]) % 3) + 0.5, floorf(int(_win_line[2]) / 3.0) + 0.5) * s
		var dir: Vector2 = (b - a).normalized()
		a -= dir * s * 0.35
		b += dir * s * 0.35
		var col: Color = X_COLOR if _result == Result.PLAYER_WIN else O_COLOR
		_board.draw_line(a, a.lerp(b, ease(_win_anim, -2.0)), Color(INK, 0.85), 12.0)
		_board.draw_line(a, a.lerp(b, ease(_win_anim, -2.0)), col.lightened(0.25), 6.0)


func _draw_x(center: Vector2, r: float, t: float, col: Color) -> void:
	var t1: float = clampf(t * 2.0, 0.0, 1.0)
	var t2: float = clampf(t * 2.0 - 1.0, 0.0, 1.0)
	var a1: Vector2 = center + Vector2(-r, -r)
	var b1: Vector2 = center + Vector2(r, r)
	_board.draw_line(a1, a1.lerp(b1, t1), col, 10.0)
	if t2 > 0.0:
		var a2: Vector2 = center + Vector2(r, -r)
		var b2: Vector2 = center + Vector2(-r, r)
		_board.draw_line(a2, a2.lerp(b2, t2), col, 10.0)
