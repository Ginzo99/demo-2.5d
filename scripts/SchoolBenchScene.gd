class_name SchoolBenchScene
extends Node
## Llegada al instituto: Evan se sienta en el banco, pasan «5 minutos» (rótulo sobre negro), llega
## Daniel andando, le gasta una broma y avisa de que han abierto la puerta. Evan se levanta y Daniel
## le sigue. La puerta todavía no se puede cruzar (su texto lo pone SchoolGate).

signal scene_finished

@export_group("Nodos")
@export var seat: BusSeat
@export var daniel: NPCWalker
## Conversación con Daniel: solo disponible tras la escena del banco.
@export var daniel_talk: Interactable
## Dónde aparece Daniel (fuera de plano) y dónde se pone Evan al levantarse.
@export var daniel_start: Marker3D
@export var stand_point: Marker3D
## Puerta de la verja: si se vuelve del instituto, Daniel sale por aquí detrás de Evan.
@export var exit_point: Marker3D
## Escena del banco por la tarde: si toca, ella saca a Daniel por la puerta.
@export var afternoon_scene: AfternoonBenchScene
@export_group("Tiempos")
@export var wait_before_card: float = 3.0
@export var card_text: String = "5 MINUTOS DESPUÉS"
@export var fade_time: float = 0.8
## Espera antes de que Daniel salga por la puerta al volver del instituto.
@export var exit_delay: float = 0.9
@export var exit_fade: float = 0.3
@export var stand_duration: float = 0.35
@export_group("Audio")
@export var stand_sfx: AudioStream = preload("res://assets/audio/sfx/bench_stand.ogg")
@export var stand_db: float = -7.0
@export_group("Textos")
@export var joke_lines: PackedStringArray = PackedStringArray()
@export_group("Flags")
@export var done_flag: String = "school_friend_met"
@export var open_flag: String = "school_open"

func _ready() -> void:
	if seat != null:
		seat.sat_down.connect(_on_sat_down)
	if daniel == null:
		return
	if daniel_talk != null:
		daniel_talk.enabled = false
	if SaveManager.get_flag(done_flag, false):
		# Ya se hizo la escena (o se vuelve del instituto): Daniel sale por la puerta tras Evan.
		if daniel_talk != null:
			daniel_talk.enabled = true
		if seat != null:
			seat.enabled = false
		if afternoon_scene != null and afternoon_scene.should_run():
			return
		_exit_through_gate.call_deferred()
	else:
		_hide_daniel()


func _exit_through_gate() -> void:
	if exit_point == null:
		var player: PlayerController = _player()
		if player != null:
			daniel.global_position = player.global_position + Vector3(-1.0, 0.0, 0.3)
		_start_following()
		return
	daniel.global_position = exit_point.global_position
	daniel.visible = false
	await get_tree().create_timer(exit_delay).timeout
	var spr: AnimatedSprite3D = daniel.sprite
	if spr != null:
		spr.modulate.a = 0.0
	daniel.visible = true
	if spr != null:
		create_tween().tween_property(spr, "modulate:a", 1.0, exit_fade)
	_start_following()


func _on_sat_down() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(wait_before_card).timeout
	await FadeOverlay.fade_out(fade_time)
	var card: ChapterCard = ChapterCard.new()
	card.title_fade = 0.7
	card.title_hold = 0.8
	card.subtitle_hold = 0.1
	card.fade_out_time = 0.5
	get_tree().root.add_child(card)
	card.play(card_text, "")
	await card.finished
	card.queue_free()
	_show_daniel()
	await FadeOverlay.fade_in(fade_time)
	var player: PlayerController = _player()
	daniel.approach(player, 1.3)
	await daniel.arrived
	await _say(joke_lines, "Daniel")
	await _stand_up(player)
	SaveManager.set_flag(open_flag, true)
	SaveManager.set_flag(done_flag, true)
	_start_following()
	if daniel_talk != null:
		daniel_talk.enabled = true
	scene_finished.emit()


func start_following() -> void:
	_start_following()


func _start_following() -> void:
	var follower: FollowerNPC = FollowerNPC.new()
	follower.name = "DanielFollow"
	follower.walker = daniel
	follower.flag = done_flag
	follower.talk = daniel_talk
	follower.place_on_ready = false
	add_child(follower)


func _stand_up(player: PlayerController) -> void:
	if stand_sfx != null:
		AudioManager.play_sfx(stand_sfx, stand_db, 1.0, 0.03)
	if player.visual != null:
		var squash: Tween = create_tween()
		squash.tween_property(player.visual, "scale", Vector3(0.95, 1.06, 1.0), 0.1).set_trans(Tween.TRANS_SINE)
		squash.tween_property(player.visual, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if stand_point != null:
		var tw: Tween = create_tween()
		var target: Vector3 = Vector3(stand_point.global_position.x, player.global_position.y, stand_point.global_position.z)
		tw.tween_property(player, "global_position", target, stand_duration).set_trans(Tween.TRANS_SINE)
		await tw.finished
	player.set_physics_process(true)
	player.set_can_move(true)
	player.face(PlayerController.FACING_DOWN)


func _say(lines: PackedStringArray, speaker: String) -> void:
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, speaker), null):
		await box.dialogue_finished


func _hide_daniel() -> void:
	daniel.visible = false
	daniel.process_mode = Node.PROCESS_MODE_DISABLED
	if daniel_start != null:
		daniel.global_position = daniel_start.global_position


func _show_daniel() -> void:
	if daniel_start != null:
		daniel.global_position = daniel_start.global_position
	daniel.process_mode = Node.PROCESS_MODE_INHERIT
	daniel.visible = true


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
