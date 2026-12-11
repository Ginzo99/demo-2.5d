class_name BusArrival
extends Node
## Llegada del autobús a la parada. Cuando `required_flag` es true (y aún no se ha subido):
## plano general → el bus entra con los faros encendidos, frena y se arrodilla → abre puertas →
## se ve en corte (desaparece el lateral cercano) → el Player sube andando por la puerta central.
## Al entrar en la zona de subida del bus se pone `boarded_flag` y se cambia a `target_scene`.

signal bus_arrived
signal boarded

@export var bus: BusVehicle
@export_group("Flags")
@export var required_flag: String = "at_bus_stop"
@export var boarded_flag: String = "on_bus"
@export_group("Movimiento")
@export var start_x: float = 30.0
@export var stop_x: float = 9.6
@export var drive_time: float = 5.5
@export var start_delay: float = 1.0
@export_group("Subida")
## Forma que cierra el bordillo frente a la puerta; se desactiva mientras el bus espera.
@export var curb_gate: CollisionShape3D
## Flecha (modo manual) sobre la puerta.
@export var door_arrow: GuideArrow
@export_group("Textos")
@export var speaker_name: String = "Evan"
## Al frenar, antes de abrir. Formato "Texto" o "Hablante::Texto".
@export var arrive_lines: PackedStringArray = PackedStringArray()
## Con las puertas abiertas.
@export var doors_lines: PackedStringArray = PackedStringArray()
## Se repiten (de una en una) si el Player tarda en subir.
@export var nag_lines: PackedStringArray = PackedStringArray()
@export var nag_interval: float = 12.0
## El conductor saluda (gira la cabeza) al abrir las puertas.
@export var driver_greets: bool = false
@export_group("Cámara")
@export var camera: Camera25D
@export var shot_offset: Vector3 = Vector3(0.0, 5.0, 13.0)
@export var shot_blend_time: float = 1.2
## Plano mientras esperas para subir: más alto y lejos para ver el bus en corte y al Player entrando.
@export var board_offset: Vector3 = Vector3(0.0, 4.6, 8.0)
@export_group("Destino")
@export_file("*.tscn") var target_scene: String = ""
@export_group("Audio")
@export var engine_sfx: AudioStream
@export var brake_sfx: AudioStream = preload("res://assets/audio/sfx/bus_arrive_brake.ogg")
const PLAYER_GROUP: StringName = &"player"

var _running: bool = false
var _waiting: bool = false
var _normal_offset: Vector3 = Vector3.ZERO
var _nag_timer: float = 0.0
var _nag_index: int = 0


func _ready() -> void:
	if bus != null:
		bus.visible = false
		bus.set_collision_enabled(false)
		if bus.board_zone != null:
			bus.board_zone.body_entered.connect(_on_board_zone_entered)
	if door_arrow != null:
		door_arrow.set_shown(false)
	SaveManager.flag_changed.connect(_on_flag_changed)
	_try_start.call_deferred()


func _process(delta: float) -> void:
	if not _waiting or nag_lines.is_empty():
		return
	var box: DialogueBox = _box()
	if box != null and (box.is_active() or DialogueBox.is_in_cooldown()):
		return
	_nag_timer += delta
	if _nag_timer >= nag_interval and box != null:
		_nag_timer = 0.0
		var line: String = nag_lines[_nag_index % nag_lines.size()]
		_nag_index += 1
		box.start_dialogue(DialogueBox.build_lines(PackedStringArray([line]), speaker_name), bus)


func _should_run() -> bool:
	return SaveManager.get_flag(required_flag, false) == true and SaveManager.get_flag(boarded_flag, false) != true


func _on_flag_changed(key: String, _value: Variant) -> void:
	if key == required_flag:
		_try_start()


func _try_start() -> void:
	if _running or bus == null or not _should_run():
		return
	_running = true
	await get_tree().create_timer(start_delay).timeout
	await _wait_dialogue()
	_lock_player(true)
	_camera_shot(true)
	bus.visible = true
	bus.global_position.x = start_x
	if engine_sfx != null:
		AudioManager.play_sfx(engine_sfx)
	await bus.drive_to(stop_x, drive_time).finished
	if brake_sfx != null:
		AudioManager.play_sfx(brake_sfx)
	# Se «arrodilla» hacia la acera, como los buses de verdad.
	var kneel: Tween = create_tween()
	kneel.tween_property(bus.body, "rotation:x", deg_to_rad(-1.4), 0.5).set_trans(Tween.TRANS_SINE)
	bus_arrived.emit()
	await _say(arrive_lines, bus)
	bus.open_doors(0.8)
	await bus.doors_opened
	bus.set_cutaway(true, 0.9)
	bus.set_collision_enabled(true)
	if curb_gate != null:
		curb_gate.set_deferred("disabled", true)
	_camera_to(board_offset)
	await get_tree().create_timer(0.6).timeout
	if driver_greets and bus.body != null:
		var driver: BusDriver = bus.body.get_node_or_null("Driver") as BusDriver
		if driver != null:
			driver.greet()
	await _say(doors_lines, bus)
	_lock_player(false)
	if door_arrow != null:
		door_arrow.set_shown(true)
	_waiting = true
	_nag_timer = 0.0


func _on_board_zone_entered(body: Node3D) -> void:
	if not _waiting or not body.is_in_group(PLAYER_GROUP):
		return
	_waiting = false
	if door_arrow != null:
		door_arrow.set_shown(false)
	var box: DialogueBox = _box()
	if box != null and box.is_active():
		box.end_dialogue()
	_lock_player(true)
	SaveManager.set_flag(boarded_flag, true)
	boarded.emit()
	if target_scene.is_empty() or not ResourceLoader.exists(target_scene):
		push_error("BusArrival: target_scene no válida ('%s')." % target_scene)
		_camera_to(_normal_offset)
		_lock_player(false)
		return
	FadeOverlay.change_scene(target_scene)


func _say(lines: PackedStringArray, focus: Node3D) -> void:
	var box: DialogueBox = _box()
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, speaker_name), focus):
		await box.dialogue_finished
	_lock_player(true)


func _wait_dialogue() -> void:
	var box: DialogueBox = _box()
	while box != null and (box.is_active() or DialogueBox.is_in_cooldown()):
		await get_tree().process_frame


func _camera_shot(active: bool) -> void:
	if camera == null:
		return
	if active:
		_normal_offset = camera.offset
	create_tween().tween_property(camera, "offset", shot_offset if active else _normal_offset, shot_blend_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _lock_player(locked: bool) -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player == null:
		return
	player.set_can_move(not locked)
	if locked:
		player.face(PlayerController.FACING_DOWN)


func _box() -> DialogueBox:
	return get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox


func _camera_to(target: Vector3) -> void:
	if camera == null:
		return
	create_tween().tween_property(camera, "offset", target, shot_blend_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
