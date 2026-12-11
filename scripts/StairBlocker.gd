class_name StairBlocker
extends Area3D
## Zona delante de las escaleras: si el Player se acerca, un NPC le para con un diálogo y el Player se aparta andando.
## Deja de bloquear cuando `unlock_flag` es true (p. ej. tras el examen).

signal blocked

const PLAYER_GROUP: StringName = &"player"

@export var enabled: bool = true
## Flag que desactiva el bloqueo (vacío = siempre bloquea).
@export var unlock_flag: String = ""
## "Hablante::Texto" (el hablante por defecto es `speaker_name`).
@export var lines: PackedStringArray = PackedStringArray()
@export var speaker_name: String = "Daniel"
@export_group("Segundo bloqueo")
## Con `unlock_flag` ya a true: si esta flag también está a true y `final_flag` no, vuelve a bloquear con `relock_lines`
## (p. ej. tras la pelea del pasillo: hay que recoger la clase). Vacío = no hay segundo bloqueo.
@export var relock_flag: String = ""
@export var final_flag: String = ""
@export var relock_lines: PackedStringArray = PackedStringArray()
## Con `final_flag` ya a true (p. ej. clase recogida): textos del último bloqueo. Vacío = paso libre.
@export var final_lines: PackedStringArray = PackedStringArray()
@export_group("")
## Hasta dónde se aparta andando el Player (X en mundo; conserva su Z).
@export var push_back_x: float = 0.0
## Velocidad (m/s) a la que camina al apartarse.
@export var walk_speed: float = 2.2
@export var cooldown: float = 0.8

var _busy: bool = false


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _busy or not enabled or not body.is_in_group(PLAYER_GROUP):
		return
	var active: PackedStringArray = _active_lines()
	if active.is_empty():
		return
	_run(body as PlayerController, active)


## Textos del bloqueo vigente (vacío = el paso está libre).
func _active_lines() -> PackedStringArray:
	if not unlock_flag.is_empty() and SaveManager.get_flag(unlock_flag, false) == true:
		if not relock_flag.is_empty() and SaveManager.get_flag(relock_flag, false) == true 				and (final_flag.is_empty() or SaveManager.get_flag(final_flag, false) != true):
			return relock_lines
		if not final_flag.is_empty() and SaveManager.get_flag(final_flag, false) == true:
			return final_lines
		return PackedStringArray()
	return lines


func _run(player: PlayerController, active_lines: PackedStringArray) -> void:
	_busy = true
	blocked.emit()
	if player != null:
		player.set_can_move(false)
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null and not active_lines.is_empty():
		if box.start_dialogue(DialogueBox.build_lines(active_lines, speaker_name), null):
			await box.dialogue_finished
	if player != null:
		await _walk_away(player)
		player.set_can_move(true)
	await get_tree().create_timer(cooldown).timeout
	_busy = false


## Camina solo (con su animación) hasta `push_back_x`. Sin física: si no, la animación volvería a reposo.
func _walk_away(player: PlayerController) -> void:
	var target: Vector3 = Vector3(push_back_x, player.global_position.y, player.global_position.z)
	var step: Vector3 = target - player.global_position
	if step.length() < 0.05:
		return
	var motion: Vector3 = step.normalized() * walk_speed
	player.set_physics_process(false)
	player.velocity = motion
	player.animate_walk(motion)
	var tw: Tween = create_tween()
	tw.tween_property(player, "global_position", target, step.length() / maxf(walk_speed, 0.1))
	await tw.finished
	player.velocity = Vector3.ZERO
	player.animate_walk(Vector3.ZERO)
	player.set_physics_process(true)
