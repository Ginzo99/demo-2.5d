class_name DanielTidyReminder
extends Node
## Mientras queda por limpiar la clase (tras la pelea del pasillo), Daniel responde a lo del aula al hablarle:
## en el pasillo recuerda que hay que ir a recoger y en la clase mete prisa. Se apoya en la flag `pending_flag`
## (la pone la pelea y la quita ChalkboardTask) y en las etapas de InspectableItem (tienen prioridad sobre el resto).

@export var talk: InspectableItem
@export var lines: PackedStringArray = PackedStringArray()
@export var done_lines: PackedStringArray = PackedStringArray()
@export var pending_flag: String = "classroom_tidy_pending"
@export var defeated_flag: String = "bully_defeated"
@export var done_flag: String = "classroom_tidied"


func _ready() -> void:
	if talk == null:
		push_error("DanielTidyReminder: falta el Inspectable de Daniel.")
		return
	# Partidas guardadas antes de este aviso: se deduce de las flags de historia.
	var pending: bool = SaveManager.get_flag(defeated_flag, false) == true and SaveManager.get_flag(done_flag, false) != true
	if pending:
		SaveManager.set_flag(pending_flag, true)
	talk.stage_flags = PackedStringArray([pending_flag, done_flag])
	var stages: Array[PackedStringArray] = [lines, done_lines]
	talk.stage_lines = stages
