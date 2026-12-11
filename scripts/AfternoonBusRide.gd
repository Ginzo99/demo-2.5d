class_name AfternoonBusRide
extends Node
## Vuelta a casa en bus con Daniel (después del banco): el bus va vacío salvo el conductor. Evan puede quedarse
## de pie o sentarse; si se sienta, Daniel se sienta a su lado. En cualquier caso, al rato Daniel le pregunta
## por el móvil roto. Al terminar la charla el bus llega a la parada de casa (BusRide hace el frenazo y el cambio
## de escena; aquí solo se le cambian los textos, el destino y cuándo acaba).

@export_group("Nodos")
@export var ride: BusRide
@export var bus: BusVehicle
@export var seat: BusSeat
@export var seat_arrow: Node3D
@export var daniel: NPCWalker
## Inspectables de los pasajeros (se desactivan todos menos el del conductor).
@export var passenger_talk: Node
@export var driver_talk_name: String = "Driver"
## Donde está Daniel de pie al subir, y su asiento (al lado del de Evan).
@export var daniel_stand: Marker3D
@export var daniel_seat: Marker3D

@export_group("Flags")
@export var required_flag: String = "on_bus_home"
@export var done_flag: String = "arrived_home_bus"

@export_group("Tiempos")
## Tras la intro, si Evan sigue de pie, Daniel le habla pasado este tiempo.
@export var talk_delay: float = 3.0
@export var after_talk_time: float = 2.5
@export var daniel_walk_speed: float = 1.4
@export var daniel_sit_lift: float = 26.0

@export_group("Audio")
## Daniel al sentarse (más flojo y grave que Evan).
@export var daniel_sit_sfx: AudioStream = preload("res://assets/audio/sfx/sit_cloth.ogg")
@export var daniel_sit_db: float = -7.0
@export var daniel_sit_pitch: float = 0.9

@export_group("Textos")
@export var intro_lines: PackedStringArray = PackedStringArray()
@export var talk_lines: PackedStringArray = PackedStringArray()
@export var arrive_lines: PackedStringArray = PackedStringArray()
@export var daniel_idle_lines: PackedStringArray = PackedStringArray()
@export_file("*.tscn") var target_scene: String = "res://scenes/levels/street.tscn"

var _active: bool = false
var _talk_started: bool = false
var _talk_done: bool = false
var _daniel_seated: bool = false
var _player: PlayerController = null


func _ready() -> void:
	_active = SaveManager.get_flag(required_flag, false) == true and SaveManager.get_flag(done_flag, false) != true
	if not _active:
		if daniel != null:
			daniel.visible = false
			daniel.process_mode = Node.PROCESS_MODE_DISABLED
			daniel.collision_layer = 0
		return
	if bus != null:
		bus.set_empty(true)
	if passenger_talk != null:
		for child: Node in passenger_talk.get_children():
			if child is Interactable and child.name != driver_talk_name:
				(child as Interactable).enabled = false
	if seat_arrow != null:
		seat_arrow.queue_free()
	if seat != null:
		seat.sit_lines = PackedStringArray()
		seat.set_flag_on_sit = ""
		seat.sat_down.connect(_on_player_sat)
	if ride != null:
		ride.intro_lines = intro_lines
		ride.arrive_lines = arrive_lines
		ride.target_scene = target_scene
		ride.arrived_flag = done_flag
		# El viaje dura lo que dure la charla.
		ride.ride_time = 99999.0
		ride.after_sit_time = 99999.0
		ride.set("_time_left", 99999.0)
	if daniel != null and daniel_stand != null:
		daniel.global_position = daniel_stand.global_position
		daniel.face(NPCWalker.FACING_SIDE, true)
		var talk: InspectableItem = daniel.get_node_or_null("Talk") as InspectableItem
		if talk != null and not daniel_idle_lines.is_empty():
			talk.stage_flags = PackedStringArray([required_flag])
			var stages: Array[PackedStringArray] = [daniel_idle_lines]
			talk.stage_lines = stages
		# Hasta que no salte la charla no se le puede hablar.
		if talk != null:
			talk.enabled = false
	_run.call_deferred()


func _run() -> void:
	_player = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
	if _player != null and daniel != null:
		_player.add_collision_exception_with(daniel)
		daniel.add_collision_exception_with(_player)
	# Espera a que el bus arranque (puertas cerradas) y a que acabe la intro.
	await _wait(1.3)
	while _box_busy() or (bus != null and bus.doors_are_open()):
		await get_tree().process_frame
	var waited: float = 0.0
	while waited < talk_delay and not _talk_started:
		await get_tree().process_frame
		if not _box_busy() and not _player_sitting():
			waited += get_process_delta_time()
	if _talk_started or _player_sitting():
		return # La charla la arranca Daniel al sentarse.
	_start_talk()


func _player_sitting() -> bool:
	return seat != null and seat.is_seated()


func _on_player_sat() -> void:
	if not _active or _daniel_seated or daniel == null or daniel_seat == null:
		return
	_daniel_seated = true
	await _wait(0.5)
	await _daniel_walk_to(Vector3(daniel_seat.global_position.x, daniel.global_position.y, daniel_stand.global_position.z))
	await _daniel_sit()
	if not _talk_started:
		await _wait(0.9)
		while _box_busy():
			await get_tree().process_frame
		if not _talk_started:
			_start_talk()


## Daniel anda (sin físicas: los asientos y Evan le cortarían el paso) con su animación de andar.
func _daniel_walk_to(target: Vector3) -> void:
	daniel.cancel_walk()
	daniel.set_physics_process(false)
	var offset: Vector3 = target - daniel.global_position
	offset.y = 0.0
	if offset.length() < 0.05:
		return
	daniel.drive(offset.normalized() * daniel_walk_speed, daniel_walk_speed)
	var tw: Tween = create_tween()
	tw.tween_property(daniel, "global_position", target, offset.length() / daniel_walk_speed)
	await tw.finished
	daniel.drive(Vector3.ZERO, daniel_walk_speed)


func _daniel_sit() -> void:
	daniel.face(NPCWalker.FACING_DOWN)
	var target: Vector3 = Vector3(daniel_seat.global_position.x, daniel.global_position.y, daniel_seat.global_position.z)
	var tw: Tween = create_tween()
	tw.tween_property(daniel, "global_position", target, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if daniel_sit_sfx != null:
		AudioManager.play_sfx(daniel_sit_sfx, daniel_sit_db, daniel_sit_pitch, 0.03)
	var spr: AnimatedSprite3D = daniel.sprite
	if spr != null and spr.sprite_frames != null and spr.sprite_frames.has_animation(&"sit_down"):
		spr.flip_h = false
		spr.play(&"sit_down")
		spr.offset.y = daniel_sit_lift
	var visual: Node3D = daniel.get_node_or_null("Visual") as Node3D
	if visual != null:
		var squash: Tween = create_tween()
		squash.tween_property(visual, "scale", Vector3(1.05, 0.93, 1.0), 0.08)
		squash.tween_property(visual, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await squash.finished


func _start_talk() -> void:
	if _talk_started:
		return
	_talk_started = true
	if daniel != null and _player != null and not _daniel_seated:
		# De pie: Daniel se gira hacia Evan antes de hablarle.
		daniel.face_towards(_player.global_position)
		await _wait(0.35)
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null and not talk_lines.is_empty() and box.start_dialogue(DialogueBox.build_lines(talk_lines, "Daniel"), daniel):
		await box.dialogue_finished
	_talk_done = true
	var daniel_talk: Interactable = daniel.get_node_or_null("Talk") as Interactable if daniel != null else null
	if daniel_talk != null:
		daniel_talk.enabled = true
	await _wait(after_talk_time)
	if ride != null:
		ride.set("_time_left", 0.5)


func _box_busy() -> bool:
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	return box != null and (box.is_active() or DialogueBox.is_in_cooldown())


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
