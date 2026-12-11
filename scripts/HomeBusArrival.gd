class_name HomeBusArrival
extends Node
## Llegada a la parada de casa por la tarde: Evan y Daniel bajan por la puerta central (como Evan por la mañana
## en el instituto) mientras el bus se va (BusDeparture). Daniel pregunta por la tienda, se despide y se va
## andando calle a la derecha; entonces Evan ya puede moverse (la panadería tiene su flecha).

@export var daniel: NPCWalker
## Salida del bus: Daniel no habla hasta que se ha ido (si no, el bus en corte tapa la escena).
@export var departure: BusDeparture
@export var evan_spot: Vector3 = Vector3(9.66, 0.0, -0.2)
@export var daniel_spot: Vector3 = Vector3(10.45, 0.0, -0.35)
## Por dónde se va Daniel (fuera de plano, a la derecha).
@export var daniel_exit_x: float = 19.0
@export var daniel_walk_speed: float = 1.7
## Pausa tras irse el bus antes de que Daniel hable.
@export var talk_delay: float = 0.6
@export var required_flag: String = "arrived_home_bus"
@export var done_flag: String = "home_street_arrived"
@export var farewell_lines: PackedStringArray = PackedStringArray()

var _player: PlayerController = null


func _ready() -> void:
	if daniel == null:
		return
	if SaveManager.get_flag(required_flag, false) != true or SaveManager.get_flag(done_flag, false) == true:
		_hide_daniel()
		return
	daniel.global_position = daniel_spot
	daniel.face(NPCWalker.FACING_DOWN)
	var talk: Interactable = daniel.get_node_or_null("Talk") as Interactable
	if talk != null:
		talk.enabled = false
	_run.call_deferred()


func _run() -> void:
	_player = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
	if _player == null:
		return
	_player.global_position = evan_spot
	_player.face(PlayerController.FACING_DOWN)
	_player.set_can_move(false)
	_player.add_collision_exception_with(daniel)
	daniel.add_collision_exception_with(_player)
	var cam: Camera25D = get_viewport().get_camera_3d() as Camera25D
	if cam != null:
		cam.snap_to_target()
	if departure != null and SaveManager.get_flag(departure.done_flag, false) != true:
		await departure.departed
	await _wait(talk_delay)
	daniel.face_towards(_player.global_position)
	_player.face(PlayerController.FACING_SIDE)
	await _wait(0.3)
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null and not farewell_lines.is_empty() \
			and box.start_dialogue(DialogueBox.build_lines(farewell_lines, "Daniel"), daniel):
		await box.dialogue_finished
	_player.set_can_move(false)
	# Daniel se va calle a la derecha; cuando ya se aleja, Evan puede moverse.
	_daniel_leaves()
	await _wait(1.2)
	SaveManager.set_flag(done_flag, true)
	_player.set_can_move(true)
	SaveManager.autosave()


func _daniel_leaves() -> void:
	daniel.cancel_walk()
	daniel.set_physics_process(false)
	var target: Vector3 = Vector3(daniel_exit_x, daniel.global_position.y, daniel.global_position.z)
	var distance: float = absf(target.x - daniel.global_position.x)
	daniel.drive(Vector3.RIGHT * daniel_walk_speed, daniel_walk_speed)
	var tw: Tween = create_tween()
	tw.tween_property(daniel, "global_position", target, distance / daniel_walk_speed)
	await tw.finished
	_hide_daniel()


func _hide_daniel() -> void:
	daniel.visible = false
	daniel.process_mode = Node.PROCESS_MODE_DISABLED
	daniel.collision_layer = 0


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
