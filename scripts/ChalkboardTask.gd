class_name ChalkboardTask
extends Node
## Tarea de la clase tras la pelea: borrar la pizarra (minijuego ChalkboardMinigame) y colocar `chair_indices.size()`
## sillas descolocadas (mantener E `chair_hold_time` s junto a cada una). Daniel se hace el enfermo y no ayuda.
## Al acabar ambas cosas se pone `done_flag` (abre las salidas bloqueadas) y Daniel propone salir fuera.

signal board_cleaned

const PRAISE_KEYS: Array[String] = ["CHALK_CHAIR_PRAISE_01", "CHALK_CHAIR_PRAISE_02", "CHALK_CHAIR_PRAISE_03", "CHALK_CHAIR_PRAISE_04"]

@export var blackboard: InspectableItem
@export var room: ClassroomBuilder
@export var dialogue_box: DialogueBox
@export_group("Aula vacía")
## Mientras dura la tarea no hay profesor ni alumnos (solo Daniel y Evan).
@export var teacher: Node3D
@export var teacher_talk: InspectableItem
@export_group("Historia")
## Solo hay tarea si esta flag está a true y `done_flag` no.
@export var required_flag: String = "bully_defeated"
@export var done_flag: String = "classroom_tidied"
@export var briefed_flag: String = "classroom_tidy_briefed"
@export var pending_flag: String = "classroom_tidy_pending"
@export var board_flag: String = "classroom_board_done"
## Asientos (índices del aula) cuyas sillas están descolocadas; las ya colocadas se guardan en `chairs_flag`.
@export var chairs_flag: String = "classroom_chairs_done"
@export_group("Textos")
@export var intro_lines: PackedStringArray = PackedStringArray(["CHALK_INTRO_01", "CHALK_INTRO_02", "CHALK_INTRO_03"])
## Al terminar la pizarra si aún faltan sillas.
@export var board_done_lines: PackedStringArray = PackedStringArray(["CHALK_BOARD_DONE_01"])
## Al terminar todo: Daniel propone marcharse.
@export var done_lines: PackedStringArray = PackedStringArray(["CHALK_DONE_01", "CHALK_DONE_02", "CHALK_DONE_03"])
@export var clean_board_lines: PackedStringArray = PackedStringArray(["T_CLASSROOM_BLACKBOARD_CLEAN_01"])
@export var intro_delay: float = 1.2
@export_group("Sillas")
@export var chair_indices: PackedInt32Array = PackedInt32Array([1, 2, 5, 6, 9])
@export var chair_hold_time: float = 3.0
@export var chair_place_sfx: AudioStream = preload("res://assets/audio/sfx/chair_place.ogg")
## Arrastre en bucle mientras se llena la barra.
@export var chair_drag_sfx: AudioStream = preload("res://assets/audio/sfx/chair_drag_loop.ogg")
## «¡Completado!» junto al texto que sube al colocar cada silla (y uno mayor con la última).
@export var chair_done_sfx: AudioStream = preload("res://assets/audio/sfx/chair_done_chime.ogg")
@export var chairs_all_done_sfx: AudioStream = preload("res://assets/audio/sfx/chair_all_done.ogg")
## Cómo está desplazada y girada cada silla (en el orden de `chair_indices`).
const CHAIR_OFFSETS: Array[Vector3] = [Vector3(-0.45, 0.0, 0.35), Vector3(0.42, 0.0, 0.5), Vector3(-0.3, 0.0, 0.52), Vector3(0.5, 0.0, 0.22), Vector3(0.36, 0.0, 0.55)]
const CHAIR_YAWS: Array[float] = [0.9, -1.1, 2.2, -0.6, 1.4]

var _wipe: Interactable
var _running: bool = false
var _spots: Dictionary = {} # índice de asiento -> HoldInteractable


func _ready() -> void:
	if blackboard == null:
		push_error("ChalkboardTask: falta la pizarra (InspectableItem).")
		return
	if _is_done():
		_show_clean_state()
		_empty_classroom.call_deferred()
		return
	if SaveManager.get_flag(required_flag, false) != true:
		return
	if SaveManager.get_flag(board_flag, false) == true:
		if room != null:
			room.show_clean_board()
		_show_clean_state()
	else:
		_create_wipe_interactable()
	_create_chair_spots()
	_empty_classroom.call_deferred()
	_intro.call_deferred()


## Sin profesor ni alumnos (se aplica tras el ajuste de ClassroomExamScene, que recoloca al profesor).
func _empty_classroom() -> void:
	await get_tree().process_frame
	if teacher != null:
		teacher.hide()
	if teacher_talk != null:
		teacher_talk.enabled = false
	if room != null:
		room.hide_students()


func _is_done() -> bool:
	return SaveManager.get_flag(done_flag, false) == true


## El examinar normal de la pizarra se cambia por el de «Borrar» mientras la tarea está pendiente.
func _create_wipe_interactable() -> void:
	blackboard.enabled = false
	_wipe = Interactable.new()
	_wipe.name = "BlackboardWipe"
	_wipe.prompt_text = tr("CHALK_PROMPT")
	_wipe.prompt_offset = blackboard.prompt_offset
	blackboard.get_parent().add_child(_wipe)
	_wipe.position = blackboard.position
	var shape: Node = blackboard.get_node_or_null("CollisionShape3D")
	if shape != null:
		_wipe.add_child(shape.duplicate())
	_wipe.interacted.connect(_on_wipe_interacted)


func _intro() -> void:
	if SaveManager.get_flag(briefed_flag, false) == true:
		return
	# Daniel habla cuando ya ha entrado por la puerta.
	var daniel: Node3D = get_parent().get_node_or_null("Daniel") as Node3D
	while daniel != null and not daniel.visible and is_inside_tree():
		await get_tree().process_frame
	await get_tree().create_timer(intro_delay).timeout
	if _running or not is_inside_tree():
		return
	var box: DialogueBox = _box()
	if box != null and box.start_dialogue(DialogueBox.build_lines(intro_lines, "Daniel"), null):
		SaveManager.set_flag(briefed_flag, true)


func _on_wipe_interacted(player: PlayerController) -> void:
	if _running:
		return
	_running = true
	player.set_can_move(false)
	var game: ChalkboardMinigame = ChalkboardMinigame.present(self)
	await game.finished
	SaveManager.set_flag(board_flag, true)
	if room != null:
		room.show_clean_board()
	_wipe.enabled = false
	_show_clean_state()
	board_cleaned.emit()
	await _after_step(player, board_done_lines)
	_running = false


## Tras cada parte: si queda algo se comenta; si no, se cierra la tarea y Daniel propone salir.
func _after_step(player: PlayerController, lines_if_pending: PackedStringArray) -> void:
	var box: DialogueBox = _box()
	if _all_done():
		_finish_all()
		if box != null and box.start_dialogue(DialogueBox.build_lines(done_lines, "Daniel"), null):
			await box.dialogue_finished
	elif box != null and not lines_if_pending.is_empty() and box.start_dialogue(DialogueBox.build_lines(lines_if_pending, "Evan"), null):
		await box.dialogue_finished
	player.set_can_move(true)


func _all_done() -> bool:
	return SaveManager.get_flag(board_flag, false) == true and _placed().size() >= chair_indices.size()


func _finish_all() -> void:
	SaveManager.set_flag(done_flag, true)
	SaveManager.set_flag(pending_flag, false)
	SaveManager.autosave()


# ------------------------------------------------------------- Sillas

func _placed() -> Array:
	var value: Variant = SaveManager.get_flag(chairs_flag, [])
	return value as Array if value is Array else []


func _is_placed(seat: int) -> bool:
	for v: Variant in _placed():
		if int(v) == seat:
			return true
	return false


## Descoloca las sillas que faltan y crea junto a cada una un «Colocar» que hay que mantener.
func _create_chair_spots() -> void:
	if room == null:
		return
	for i: int in chair_indices.size():
		var seat: int = chair_indices[i]
		if _is_placed(seat):
			continue
		room.scatter_chair(seat, CHAIR_OFFSETS[i % CHAIR_OFFSETS.size()], CHAIR_YAWS[i % CHAIR_YAWS.size()])
		var chair: Node3D = room.chairs.get(seat) as Node3D
		if chair == null:
			continue
		var spot: HoldInteractable = HoldInteractable.new()
		spot.name = "ChairSpot%d" % seat
		spot.hold_time = chair_hold_time
		spot.prompt_offset = Vector3(0.0, 1.25, 0.0)
		spot.hold_loop_sfx = chair_drag_sfx
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box_shape: BoxShape3D = BoxShape3D.new()
		box_shape.size = Vector3(1.3, 1.6, 1.3)
		shape.shape = box_shape
		shape.position = Vector3(0.0, 0.8, 0.0)
		spot.add_child(shape)
		room.add_child(spot)
		spot.global_position = Vector3(chair.global_position.x, 0.0, chair.global_position.z)
		spot.progress_changed.connect(_on_chair_progress.bind(seat, chair.position, chair.rotation.y))
		spot.completed.connect(_on_chair_placed.bind(seat))
		_spots[seat] = spot
	_refresh_chair_prompts()


## La silla se desliza hacia su sitio mientras se mantiene E (y vuelve atrás si se suelta).
func _on_chair_progress(ratio: float, seat: int, from_pos: Vector3, from_yaw: float) -> void:
	var chair: Node3D = room.chairs.get(seat) as Node3D
	var home: Transform3D = room.chair_homes[seat]
	var eased: float = ease(ratio, -2.0) if ratio < 1.0 else 1.0
	chair.position = from_pos.lerp(home.origin, eased)
	chair.rotation.y = lerp_angle(from_yaw, 0.0, eased)


func _on_chair_placed(player: PlayerController, seat: int) -> void:
	var chair: Node3D = room.chairs.get(seat) as Node3D
	var home: Transform3D = room.chair_homes[seat]
	chair.position = home.origin
	chair.rotation.y = 0.0
	# Pequeño «clac»: la silla da un saltito al quedar en su sitio.
	var hop: Tween = chair.create_tween()
	hop.tween_property(chair, "position:y", home.origin.y + 0.06, 0.07)
	hop.tween_property(chair, "position:y", home.origin.y, 0.1)
	if chair_place_sfx != null:
		AudioManager.play_sfx(chair_place_sfx, -3.0, 1.0, 0.05)
	var placed: Array = _placed().duplicate()
	var last: bool = placed.size() + 1 >= chair_indices.size()
	var done_sfx: AudioStream = chairs_all_done_sfx if last else chair_done_sfx
	if done_sfx != null:
		AudioManager.play_sfx(done_sfx, -6.0)
	_praise(chair, last)
	placed.append(seat)
	SaveManager.set_flag(chairs_flag, placed)
	_spots.erase(seat)
	_refresh_chair_prompts()
	if _all_done():
		_running = true
		player.set_can_move(false)
		await _after_step(player, PackedStringArray())
		_running = false


## Texto que sube y se desvanece sobre la silla recién colocada («¡Bien!», «¡Genial!»...), con el estilo de los avisos.
func _praise(chair: Node3D, last: bool) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var key: String = "CHALK_CHAIR_PRAISE_LAST" if last else PRAISE_KEYS[randi() % PRAISE_KEYS.size()]
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var label: Label = Label.new()
	label.text = tr(key)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ui_scale: float = get_viewport().get_visible_rect().size.y / 720.0
	label.add_theme_font_size_override(&"font_size", roundi(30.0 * ui_scale))
	label.add_theme_constant_override(&"outline_size", roundi(9.0 * ui_scale))
	label.add_theme_color_override(&"font_color", Color.WHITE)
	label.add_theme_color_override(&"font_outline_color", Color(0.06, 0.04, 0.1))
	layer.add_child(label)
	label.reset_size()
	label.pivot_offset = label.size * 0.5
	var start: Vector2 = (camera.unproject_position(chair.global_position + Vector3(0.0, 1.1, 0.0)) - label.size * 0.5).round()
	label.position = start
	label.scale = Vector2(0.4, 0.4)
	var rise: float = 34.0 * ui_scale
	var tw: Tween = label.create_tween()
	tw.tween_property(label, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "scale", Vector2.ONE, 0.08)
	tw.parallel().tween_property(label, "position:y", start.y - rise, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.3)
	tw.tween_callback(layer.queue_free)


func _refresh_chair_prompts() -> void:
	var text: String = tr("CHALK_CHAIR_PROMPT").replace("{n}", str(_placed().size())).replace("{total}", str(chair_indices.size()))
	for spot: Variant in _spots.values():
		(spot as HoldInteractable).set_prompt_text(text)


## Con la pizarra ya limpia, examinarla da otro texto.
func _show_clean_state() -> void:
	blackboard.enabled = true
	blackboard.flag_condition = board_flag
	blackboard.flag_lines = clean_board_lines


func _box() -> DialogueBox:
	if dialogue_box != null and is_instance_valid(dialogue_box):
		return dialogue_box
	return get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
