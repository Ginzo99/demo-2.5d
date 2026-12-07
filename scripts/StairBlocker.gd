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
	if not unlock_flag.is_empty() and SaveManager.get_flag(unlock_flag, false) == true:
		return
	_run(body as PlayerController)


func _run(player: PlayerController) -> void:
	_busy = true
	blocked.emit()
	if player != null:
		player.set_can_move(false)
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null and not lines.is_empty():
		if box.start_dialogue(DialogueBox.build_lines(lines, speaker_name), null):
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
