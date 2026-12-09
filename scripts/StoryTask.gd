class_name StoryTask
extends Interactable
## Tarea de misión reutilizable (como la pizza o los dientes, pero sin cinemática):
## solo está disponible cuando `required_flag` es true y `done_flag` aún no lo es.
## Al usarla muestra sus líneas y, al cerrar el diálogo, pone `done_flag` (y `extra_flags`),
## oculta `hide_on_done` y vuelve a activar los interactuables de `blocked`.
## Combínala con GuideArrow (show_when_flag = required_flag, hide_when_flag = done_flag).

signal task_completed(done_flag: String)

@export_group("Flags")
## Flag que habilita la tarea (vacío = siempre disponible).
@export var required_flag: String = ""
## Flag que se pone al terminarla.
@export var done_flag: String = ""
## Flags adicionales que se ponen a true al terminarla.
@export var extra_flags: PackedStringArray = PackedStringArray()

@export_group("Nodos")
## Lo que encuadra la cámara durante el diálogo (vacío = el padre o la propia tarea).
@export var focus_target: Node3D
## Interactuables del mismo sitio que se apagan mientras la tarea está disponible.
@export var blocked: Array[Interactable] = []
## Nodos que desaparecen al completar la tarea (p. ej. la mochila al cogerla).
@export var hide_on_done: Array[Node3D] = []

## Interactuables que se apagan para siempre al completarla (p. ej. mirar la mochila ya recogida).
@export var disable_on_done: Array[Interactable] = []
## Objetos del inventario (ids de ItemDatabase) que se entregan al completarla.
@export var give_items: PackedStringArray = PackedStringArray()

@export_group("Textos")
@export var speaker_name: String = "Evan"
## Formato "Texto" o "Hablante::Texto".
@export var lines: PackedStringArray = PackedStringArray()
## Primer plano que se muestra mientras dura el texto (opcional).
@export var inspect_image: Texture2D

@export_group("Cambio en escena")
## A partir de la línea `swap_at_line` se muestra `swap_show` y se oculta `swap_hide`
## (p. ej. el desayuno lleno por el ya acabado).
@export var swap_at_line: int = -1
@export var swap_show: Node3D
@export var swap_hide: Node3D

@export_group("Audio")
@export var done_sfx: AudioStream

@export var autosave_on_done: bool = true

var _running: bool = false


func _init() -> void:
	prompt_text = "Usar"


func _ready() -> void:
	super._ready()
	interacted.connect(_on_interacted)
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)
	_refresh()


func is_task_available() -> bool:
	return _flag(required_flag, true) and not _flag(done_flag, false)


func is_done() -> bool:
	return _flag(done_flag, false)


func _on_interacted(_player: PlayerController) -> void:
	if _running or not is_task_available():
		return
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if lines.is_empty() or box == null:
		_complete()
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, speaker_name), _get_focus()):
		_running = true
		box.dialogue_finished.connect(_complete, CONNECT_ONE_SHOT)
		if inspect_image != null:
			box.show_image(inspect_image)
		if swap_at_line > 0:
			box.line_started.connect(_on_line_started)


func _on_line_started(index: int, _speaker: String) -> void:
	if not _running or index != swap_at_line:
		return
	if swap_show != null:
		swap_show.visible = true
	if swap_hide != null:
		swap_hide.visible = false


func _complete() -> void:
	_running = false
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null and box.line_started.is_connected(_on_line_started):
		box.line_started.disconnect(_on_line_started)
	if done_sfx != null:
		AudioManager.play_sfx(done_sfx)
	for item_id: String in give_items:
		if not item_id.is_empty() and not Inventory.has_item(item_id):
			Inventory.add_item(item_id)
	for key: String in extra_flags:
		if not key.is_empty():
			SaveManager.set_flag(key, true)
	if not done_flag.is_empty():
		SaveManager.set_flag(done_flag, true) # Al final: dispara las flechas de la siguiente tarea.
	_refresh()
	task_completed.emit(done_flag)
	if autosave_on_done:
		SaveManager.autosave()


func _refresh() -> void:
	var available: bool = is_task_available()
	enabled = available
	for it: Interactable in blocked:
		if it != null and is_instance_valid(it):
			it.enabled = not available
	var done: bool = is_done()
	if done:
		for it: Interactable in disable_on_done:
			if it != null and is_instance_valid(it):
				it.enabled = false
	for n: Node3D in hide_on_done:
		if n != null and is_instance_valid(n):
			n.visible = not done


func _get_focus() -> Node3D:
	if focus_target != null:
		return focus_target
	var parent_3d: Node3D = get_parent() as Node3D
	return parent_3d if parent_3d != null else self


func _flag(key: String, empty_value: bool) -> bool:
	if key.is_empty():
		return empty_value
	return SaveManager.get_flag(key, false) == true


func _on_flag_changed(key: String, _value: Variant) -> void:
	if key == required_flag or key == done_flag:
		_refresh()


func _on_game_loaded(_slot: String) -> void:
	_refresh()
