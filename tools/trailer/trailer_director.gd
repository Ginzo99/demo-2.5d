extends SceneTree
## Dirige el tráiler de SAMEDAY (1 min). Se ejecuta con Movie Maker:
##   godot --path . --resolution 1280x720 --write-movie out.avi --fixed-fps 30 -s tools/trailer/trailer_director.gd
## Escribe `timeline.json` (marcas de tiempo para sincronizar el audio) junto al vídeo.

const FONT: Font = preload("res://assets/fonts/VT323-Regular.ttf")
const CREAM: Color = Color("fff1c8")
const RED: Color = Color("d8412f")

var _clock: float = 0.0
var _marks: Array[Dictionary] = []
var _black: ColorRect
var _flash: ColorRect
var _caption: Label
var _held: Array[StringName] = []


func _initialize() -> void:
	_build_overlay()
	_run.call_deferred()


func _process(delta: float) -> bool:
	_clock += delta
	return false


func _mark(kind: String, text: String = "") -> void:
	_marks.append({"t": snappedf(_clock, 0.001), "kind": kind, "text": text})


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _build_overlay() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 300
	root.add_child(layer)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_black)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.95, 0.8, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash)
	_caption = Label.new()
	_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", FONT)
	_caption.add_theme_font_size_override("font_size", 72)
	_caption.add_theme_color_override("font_color", CREAM)
	_caption.add_theme_color_override("font_outline_color", Color("2a160a"))
	_caption.add_theme_constant_override("outline_size", 14)
	_caption.modulate.a = 0.0
	layer.add_child(_caption)


## Texto con aparición/desaparición; `top` lo coloca arriba para no tapar los cuadros de diálogo.
func _say(text: String, seconds: float, top: bool = false, color: Color = CREAM, size: int = 72) -> void:
	_caption.text = text
	_caption.add_theme_color_override("font_color", color)
	_caption.add_theme_font_size_override("font_size", size)
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP if top else VERTICAL_ALIGNMENT_CENTER
	_caption.offset_top = 64.0 if top else 0.0
	_mark("caption", text)
	var tween: Tween = create_tween()
	tween.tween_property(_caption, "modulate:a", 1.0, 0.18)
	tween.tween_interval(maxf(seconds - 0.4, 0.05))
	tween.tween_property(_caption, "modulate:a", 0.0, 0.22)


func _fade(to_black: bool, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_black, "color:a", 1.0 if to_black else 0.0, seconds)
	await tween.finished


func _flash_cut(strength: float = 0.9) -> void:
	_mark("flash")
	_flash.color.a = strength
	var tween: Tween = create_tween()
	tween.tween_property(_flash, "color:a", 0.0, 0.14)


func _hold(action: StringName) -> void:
	Input.action_press(action)
	_held.append(action)


func _release_all() -> void:
	for action: StringName in _held:
		Input.action_release(action)
	_held.clear()


func _clear_dialogue() -> void:
	var box: Node = get_first_node_in_group(&"dialogue_box")
	var guard: int = 0
	while box != null and box.is_active() and guard < 12:
		box._finish_typing()
		box._next_line()
		guard += 1
		await process_frame


## Carga un nivel y lo deja listo (sin cuadros de diálogo salvo que `keep_dialogue`).
func _load(scene: String, flags: Array, loop: int = 1, hard: bool = false) -> void:
	var save: Node = root.get_node("SaveManager")
	save.reset_state()
	for flag: String in flags:
		save.set_flag(flag, true)
	save.set_loop_count(loop)
	change_scene_to_file("res://scenes/levels/%s.tscn" % scene)
	for i: int in 3:
		await process_frame
	await _wait(0.5 if not hard else 0.06)


## Un plano de juego: carga, (opcional) teletransporta y camina, y graba `seconds`.
func _shot(scene: String, flags: Array, seconds: float, opts: Dictionary = {}) -> void:
	await _black_hold()
	await _load(scene, flags, int(opts.get("loop", 1)), bool(opts.get("hard", false)))
	var player: Node3D = get_first_node_in_group(&"player") as Node3D
	if opts.has("pos") and player != null:
		player.global_position = Vector3(opts["pos"].x, player.global_position.y, opts["pos"].z)
	if not opts.get("keep_dialogue", false):
		await _clear_dialogue()
	var walk: Vector2 = opts.get("walk", Vector2.ZERO)
	if walk.x > 0.1: _hold(&"move_right")
	if walk.x < -0.1: _hold(&"move_left")
	if walk.y > 0.1: _hold(&"move_down")
	if walk.y < -0.1: _hold(&"move_up")
	_mark("cut", scene)
	if opts.get("hard", false):
		_black.color.a = 0.0
		_flash_cut(0.85)
	else:
		await _fade(false, float(opts.get("fade", 0.3)))
	await _wait(seconds)
	_release_all()


func _black_hold() -> void:
	if _black.color.a < 0.99:
		_black.color.a = 1.0


func _battle(seconds: float) -> void:
	await _black_hold()
	var screen: Node = load("res://scripts/battle/BattleScreen.gd").new()
	screen.setup(load("res://assets/data/battle/calculadora_cientifica.tres"), load("res://assets/data/battle/bocadillo_robado.tres"), {
		"player_texture": load("res://assets/sprites/player/idle_up.png"),
		"player_front_texture": load("res://assets/sprites/player/idle_down.png"),
		"enemy_texture": load("res://assets/sprites/battle/rival_full.png"),
		"support_portrait": load("res://assets/sprites/classroom/portrait_daniel.png"),
		"player_name": "Evan", "enemy_name": "Brock", "support_name": "Daniel"})
	root.add_child(screen)
	_mark("cut", "battle")
	await _fade(false, 0.2)
	var start: float = _clock
	var menu_time: float = 0.0
	var picks: int = 0
	while _clock - start < seconds:
		await _wait(0.1)
		menu_time += 0.1
		var holder: Control = screen._menu_holder
		if screen._wants_input:
			screen._skip = true
		if holder.visible and menu_time > 1.0 and holder.get_child_count() > 0:
			var buttons: Array = holder.get_child(0).get_children().filter(func(b: Node) -> bool: return b is Button and not b.is_queued_for_deletion())
			if buttons.size() > 0:
				menu_time = 0.0
				picks += 1
				buttons[0 if picks != 2 else mini(1, buttons.size() - 1)].pressed.emit()
	await _black_hold()
	screen.queue_free()


func _exam(max_wait: float) -> void:
	await _black_hold()
	await _load("classroom", ["woke_up", "school_friend_met"])
	var game: Node = current_scene.get_node("RhythmExam")
	_mark("cut", "classroom")
	await _fade(false, 0.25)
	await _wait(1.6)
	await _fade(true, 0.15)
	var start: float = _clock
	while not game.visible and _clock - start < max_wait:
		await _wait(0.25)
		await _clear_dialogue()
	_mark("cut", "exam_game")
	await _fade(false, 0.15)
	await _wait(3.2)


func _menu(seconds: float) -> void:
	await _black_hold()
	load("res://scripts/ui/MainMenu.gd")._splash_shown = true
	change_scene_to_file("res://scenes/ui/MainMenu.tscn")
	for i: int in 4:
		await process_frame
	_mark("title")
	await _fade(false, 0.35)
	await _wait(seconds)


func _run() -> void:
	# --- Acto 1: un viernes cualquiera ---
	_black.color.a = 1.0
	_mark("start")
	_say("Un viernes cualquiera.", 2.0)
	await _wait(2.1)
	await _shot("bedroom", ["woke_up"], 2.6, {"walk": Vector2(1, 0)})
	await _fade(true, 0.2)
	await _shot("livingroom", ["woke_up", "backpack_ready"], 2.4, {"walk": Vector2(1, 0)})
	await _shot("street", ["woke_up", "backpack_ready", "went_outside"], 2.4, {"pos": Vector3(-9.0, 0, -1.2), "walk": Vector2(1, 0)})
	await _shot("bus", ["woke_up", "went_outside"], 1.8, {"hard": true})
	await _shot("school", ["woke_up", "school_open"], 2.4, {"walk": Vector2(0, -1), "hard": true})
	await _fade(true, 0.25)
	# --- Acto 2: se tuerce ---
	_say("Un examen.", 1.1)
	await _wait(1.2)
	await _exam(14.0)
	await _fade(true, 0.2)
	_say("Un matón.\nUn bocadillo robado.", 2.0)
	await _wait(2.1)
	await _battle(8.5)
	# --- Acto 3: otra vez ---
	await _fade(true, 0.3)
	_say("Mañana será sábado.", 2.0)
	await _wait(2.1)
	await _shot("bedroom", ["woke_up"], 1.3, {"loop": 2, "hard": true})
	_say("Otra vez.", 1.4, true, RED, 96)
	await _wait(1.4)
	# --- Montaje del bucle: cada vez más rápido ---
	var cycle: Array[Array] = [
		["bedroom", ["woke_up"], {}],
		["livingroom", ["woke_up", "backpack_ready"], {"walk": Vector2(1, 0)}],
		["street", ["woke_up", "backpack_ready", "went_outside"], {"pos": Vector3(-6.0, 0, -1.2), "walk": Vector2(1, 0)}],
		["bus", ["woke_up", "went_outside"], {}],
		["school", ["woke_up", "school_open"], {"walk": Vector2(0, -1)}],
		["classroom", ["woke_up", "school_friend_met"], {"keep_dialogue": true}],
	]
	var lengths: Array[float] = [1.2, 1.0, 0.8, 0.7, 0.55, 0.45, 0.35, 0.3, 0.25, 0.22, 0.2, 0.18]
	var labels: Dictionary = {2: "BUCLE 3", 5: "BUCLE 4", 8: "BUCLE 5"}
	for i: int in lengths.size():
		var entry: Array = cycle[i % cycle.size()]
		var options: Dictionary = (entry[2] as Dictionary).duplicate()
		options["hard"] = true
		options["loop"] = 2 + i / 4
		if labels.has(i):
			_say(labels[i], 0.9, true, RED, 96)
		await _shot(entry[0], entry[1], lengths[i], options)
	# --- Cierre ---
	await _fade(true, 0.15)
	_mark("glitch_end")
	await _wait(0.6)
	_say("(Esto no es un sueño...)", 1.9)
	await _wait(2.0)
	_say("(...estoy atrapado en el mismo día.)", 2.4)
	await _wait(2.5)
	await _menu(4.4)
	_say("DEMO PRÓXIMAMENTE", 3.0, false, CREAM, 44)
	_caption.offset_top = 250.0
	await _wait(2.6)
	await _fade(true, 0.8)
	_mark("end")
	var file: FileAccess = FileAccess.open("C:/Users/Teo/AppData/Local/Temp/claude/s/615533842633/scratchpad/trailer/timeline.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(_marks, "  "))
	file.close()
	quit()
