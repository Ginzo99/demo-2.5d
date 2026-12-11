class_name InspectableItem
extends Interactable
## Objeto examinable: muestra textos de inspección en el DialogueBox.
## Líneas: "Texto" (sin hablante = narración) o "Hablante::Texto".

signal inspected(item_id: String)

@export_group("Inspección")
@export var item_id: String = "item_01"
## Vacío = narración sin nombre.
@export var speaker_name: String = ""
@export var lines: PackedStringArray = PackedStringArray()
## Se usan tras la primera inspección (si no está vacío).
@export var repeat_lines: PackedStringArray = PackedStringArray()
## Primer plano pixel art que se muestra mientras dura el texto (opcional).
@export var inspect_image: Texture2D
## Si se deja vacío se busca el DialogueBox de la escena (grupo "dialogue_box").
@export var dialogue_box: DialogueBox
## Distancia máxima al padre para que la cámara lo encuadre a él.
@export var focus_parent_range: float = 2.0

@export_group("Historia")
## Si esta flag es true se usan flag_lines (tienen prioridad sobre lines/repeat_lines).
@export var flag_condition: String = ""
@export var flag_lines: PackedStringArray = PackedStringArray()
## Etapas extra (prioridad sobre flag_condition): se usa la ÚLTIMA cuya flag sea true.
## stage_lines[i] va con stage_flags[i].
@export var stage_flags: PackedStringArray = PackedStringArray()
@export var stage_lines: Array[PackedStringArray] = []
## Flag que se pone a true al terminar de examinar (vacío = ninguna).
@export var set_flag_on_finish: String = ""

@export_group("Bucle temporal")
## Textos de Evan a partir de la 2ª vuelta del día (SaveManager.loop_count >= 2). Vacío = los normales.
@export var loop_lines: PackedStringArray = PackedStringArray()
@export var loop_repeat_lines: PackedStringArray = PackedStringArray()


func _init() -> void:
	prompt_text = "PROMPT_EXAMINE"


func _ready() -> void:
	super._ready()
	if lines.is_empty():
		lines = PackedStringArray(["T_INSPECT_DEFAULT"])
	interacted.connect(_on_interacted)
	refresh_prompt()


## Con personas se «habla»; con todo lo demás se «examina». Llamar de nuevo si cambian las líneas en juego.
func refresh_prompt() -> void:
	if prompt_text == "PROMPT_EXAMINE" and _is_person():
		set_prompt_text("PROMPT_TALK")


## True si el hablante del objeto (o de alguna de sus líneas) no es Evan: es un PNJ.
func _is_person() -> bool:
	if not speaker_name.is_empty() and speaker_name != "Evan":
		return true
	var all_keys: PackedStringArray = lines + repeat_lines + loop_lines + loop_repeat_lines + flag_lines
	for stage: PackedStringArray in stage_lines:
		all_keys += stage
	for key: String in all_keys:
		var raw: String = TranslationServer.translate(key)
		var sep: int = raw.find(DialogueBox.SPEAKER_SEPARATOR)
		if sep != -1 and raw.substr(0, sep).strip_edges() != "Evan":
			return true
	return false


func _on_interacted(_player: PlayerController) -> void:
	if dialogue_box == null or not is_instance_valid(dialogue_box):
		dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if dialogue_box == null:
		push_error("InspectableItem '%s': no se encontró ningún DialogueBox en la escena." % item_id)
		return
	if dialogue_box.start_dialogue(DialogueBox.build_lines(get_current_lines(), speaker_name), _get_focus_node()):
		dialogue_box.dialogue_finished.connect(_on_dialogue_finished, CONNECT_ONE_SHOT)
		if inspect_image != null:
			dialogue_box.show_image(inspect_image)


## Líneas que se mostrarían ahora según el estado de la historia.
func get_current_lines() -> PackedStringArray:
	for i: int in range(mini(stage_flags.size(), stage_lines.size()) - 1, -1, -1):
		if SaveManager.get_flag(stage_flags[i], false) == true and not stage_lines[i].is_empty():
			return stage_lines[i]
	var flag_active: bool = not flag_condition.is_empty() and SaveManager.get_flag(flag_condition, false) == true
	if flag_active and not flag_lines.is_empty():
		return flag_lines
	var seen: bool = SaveManager.get_dialogue_state(item_id).get("seen", false) == true
	if SaveManager.get_loop_count() >= 2 and not loop_lines.is_empty():
		if seen and not loop_repeat_lines.is_empty():
			return loop_repeat_lines
		if not seen:
			return loop_lines
	return repeat_lines if seen and not repeat_lines.is_empty() else lines


## El objeto examinado: su padre (mueble, NPC). Si el padre es solo una carpeta lejana
## (p. ej. «Inspectables» en el origen) se encuadra el propio área, o la cámara se iría hasta allí.
func _get_focus_node() -> Node3D:
	var parent_3d: Node3D = get_parent() as Node3D
	if parent_3d == null:
		return self
	var apart: Vector3 = parent_3d.global_position - global_position
	return parent_3d if Vector2(apart.x, apart.z).length() <= focus_parent_range else self


func _on_dialogue_finished() -> void:
	SaveManager.set_dialogue_state(item_id, {"seen": true})
	if not set_flag_on_finish.is_empty():
		SaveManager.set_flag(set_flag_on_finish, true)
	inspected.emit(item_id)
