class_name ComputerTerminal
extends Interactable
## Zona delante del escritorio: al interactuar abre la pantalla del ordenador (ComputerOS).

@export var computer: ComputerOS
## Pensamiento al levantarse del ordenador por primera vez (vacío = ninguno).
@export var first_close_lines: PackedStringArray = PackedStringArray([
	"(Mamá preocupada, Daniel con el examen, la profe con el examen...)",
	"(Vale, lo pillo. Mañana a clase.)",
])
@export var speaker_name: String = "Evan"
@export var seen_flag: String = "used_computer"


func _init() -> void:
	prompt_text = "Usar ordenador"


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
	if not seen_flag.is_empty() and SaveManager.get_flag(seen_flag, false) == true:
		return
	if not seen_flag.is_empty():
		SaveManager.set_flag(seen_flag, true)
	if first_close_lines.is_empty():
		return
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null:
		box.start_dialogue(DialogueBox.build_lines(first_close_lines, speaker_name), get_parent() as Node3D)
