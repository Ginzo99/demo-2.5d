class_name ComputerTerminal
extends Interactable
## Zona delante del escritorio: al interactuar abre la pantalla del ordenador (ComputerOS).

@export var computer: ComputerOS
## Pensamiento al levantarse del ordenador por primera vez (vacío = ninguno).
@export var first_close_lines: PackedStringArray = PackedStringArray()
## Pensamiento al levantarse del ordenador la mañana del examen (desde `day_flag`). Vacío = first_close_lines.
@export var day_close_lines: PackedStringArray = PackedStringArray()
@export var day_flag: String = "chapter1_started"
@export var speaker_name: String = "Evan"
## Se guarda por separado de noche, de día y en cada vuelta del bucle (cada vez lo comenta una vez).
@export var seen_flag: String = "used_computer"


func _init() -> void:
	prompt_text = "PROMPT_USE_COMPUTER"


func _ready() -> void:
	super._ready()
	interacted.connect(_on_interacted)
	if computer == null:
		computer = get_tree().get_first_node_in_group(&"computer_os") as ComputerOS


func _on_interacted(player: PlayerController) -> void:
	if computer == null or computer.is_open():
		return
	computer.closed.connect(_on_computer_closed, CONNECT_ONE_SHOT)
	computer.open(player)


func _on_computer_closed() -> void:
	var flag: String = _seen_key()
	if not flag.is_empty() and SaveManager.get_flag(flag, false) == true:
		return
	if not flag.is_empty():
		SaveManager.set_flag(flag, true)
	var lines: PackedStringArray = day_close_lines if _is_day() and not day_close_lines.is_empty() else first_close_lines
	if lines.is_empty():
		return
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null:
		box.start_dialogue(DialogueBox.build_lines(lines, speaker_name), get_parent() as Node3D)


func _is_day() -> bool:
	return not day_flag.is_empty() and SaveManager.get_flag(day_flag, false) == true


func _seen_key() -> String:
	if seen_flag.is_empty() or not _is_day():
		return seen_flag
	var loop: int = SaveManager.get_loop_count()
	return "%s_day" % seen_flag if loop < 2 else "%s_day_l%d" % [seen_flag, loop]
