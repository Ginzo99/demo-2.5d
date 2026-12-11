class_name AfternoonBenchScene
extends Node
## Salida del instituto tras recoger la clase (luz de tarde): Daniel sale detrás de Evan, propone sentarse
## un rato, los dos van al banco (Evan se sienta primero y Daniel un poco después) y charlan: coñas y, al
## final, lo del padre de Evan. Luego se levantan y Daniel vuelve a seguir a Evan.
## Mientras `required_flag` está activa la calle tiene luz de tarde (más naranja y baja), se vea o no la escena.

signal scene_finished

@export_group("Nodos")
@export var daniel: NPCWalker
@export var daniel_talk: Interactable
## Escena del banco de la mañana: se le pide que Daniel siga a Evan al terminar.
@export var morning_scene: SchoolBenchScene
## Lo que no pinta nada por la tarde (alumnos de la puerta, flecha del banco): se quita.
@export var remove_in_afternoon: Array[Node] = []
## Candado de la verja: vuelve a verse cuando el conserje cierra tras la charla.
@export var padlock: Node3D
## Por donde sale Daniel del instituto.
@export var gate_exit: Marker3D
## Sitio de cada uno en el banco y dónde se quedan de pie antes de sentarse / al levantarse.
@export var evan_seat: Marker3D
@export var daniel_seat: Marker3D
@export var evan_front: Marker3D
@export var daniel_front: Marker3D

@export_group("Luz de tarde")
@export var world_environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var sky_fill: DirectionalLight3D
## Farolas y quiosco: de día apagadas.
@export var night_lights: Array[Light3D] = []
@export var sun_color: Color = Color(1.0, 0.56, 0.28)
@export var sun_energy: float = 1.45
## Sol más bajo (sombras largas): giro en grados (X = altura, Y = dirección).
@export var sun_rotation_degrees: Vector3 = Vector3(-17.0, 62.0, 0.0)
@export var sky_color: Color = Color(0.78, 0.55, 0.62)
@export var sky_energy: float = 0.22
@export var background_color: Color = Color(0.62, 0.38, 0.3)
@export var ambient_color: Color = Color(1.0, 0.72, 0.56)
@export var ambient_energy: float = 0.5
@export var fog_color: Color = Color(0.85, 0.55, 0.38)
@export var fog_albedo: Color = Color(1.0, 0.74, 0.52)

@export_group("Tiempos")
@export var exit_delay: float = 0.7
@export var walk_speed: float = 1.6
## Daniel se sienta un poco después que Evan.
@export var daniel_sit_delay: float = 0.75
@export var sit_duration: float = 0.45
@export var pause_before_talk: float = 1.1
## Su pose sentada está dibujada más baja que la de Evan: se sube (px del sprite) para que apoye en el asiento.
@export var daniel_sit_lift: float = 26.0

@export_group("Textos")
@export var intro_lines: PackedStringArray = PackedStringArray()
@export var bench_lines: PackedStringArray = PackedStringArray()
@export var outro_lines: PackedStringArray = PackedStringArray()
## Ya de pie: Daniel se ofrece a acompañarle (Evan recuerda el pan) y deciden coger el bus.
@export var home_lines: PackedStringArray = PackedStringArray()
## Lo que dice Daniel si se le habla después: que vayan a la parada.
@export var bus_talk_lines: PackedStringArray = PackedStringArray()

@export_group("Audio")
@export var sit_sfx: AudioStream = preload("res://assets/audio/sfx/bench_sit.ogg")
@export var stand_sfx: AudioStream = preload("res://assets/audio/sfx/bench_stand.ogg")
@export var bench_db: float = -7.0
## Daniel suena algo más grave y más flojo que Evan (pasos y banco de NPC por debajo del Player).
@export var daniel_pitch: float = 0.9
@export var daniel_db_offset: float = -2.0
@export_group("Flags")
@export var required_flag: String = "classroom_tidied"
@export var done_flag: String = "afternoon_bench_done"

var _busy: bool = false
var _player: PlayerController = null


func _ready() -> void:
	if SaveManager.get_flag(required_flag, false) != true:
		return
	_apply_afternoon_light()
	for node: Node in remove_in_afternoon:
		if node != null:
			node.queue_free()
	if SaveManager.get_flag(done_flag, false) == true:
		_show_padlock.call_deferred()
		_set_bus_talk()
	if should_run():
		_busy = true
		_run.call_deferred()


## La escena del banco de la mañana no saca a Daniel por la puerta si esta va a hacerlo.
func should_run() -> bool:
	return daniel != null and SaveManager.get_flag(required_flag, false) == true \
			and SaveManager.get_flag(done_flag, false) != true


## Mientras dura la escena Evan no se mueve (la llegada por la puerta le devuelve el control).
func _physics_process(_delta: float) -> void:
	if _busy and _player != null and is_instance_valid(_player):
		_player.set_can_move(false)


func _run() -> void:
	_player = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
	if _player == null:
		_busy = false
		return
	_player.set_can_move(false)
	if daniel_talk != null:
		daniel_talk.enabled = false
	# Daniel sale por la puerta detrás de Evan.
	daniel.visible = false
	daniel.process_mode = Node.PROCESS_MODE_INHERIT
	if gate_exit != null:
		daniel.global_position = gate_exit.global_position
	await _wait(exit_delay)
	var spr: AnimatedSprite3D = daniel.sprite
	if spr != null:
		spr.modulate.a = 0.0
		create_tween().tween_property(spr, "modulate:a", 1.0, 0.3)
	daniel.visible = true
	daniel.walk_to(_player.global_position + Vector3(-0.9, 0.0, 0.15), 0.1)
	await daniel.arrived
	daniel.face_towards(_player.global_position)
	_player.face(PlayerController.FACING_SIDE, true)
	await _wait(0.25)
	await _say(intro_lines, daniel)

	# Al banco: Evan delante, Daniel detrás.
	_player.set_physics_process(false)
	var evan_walk: Signal = _walk_player(evan_front.global_position)
	await _wait(0.35)
	daniel.walk_to(daniel_front.global_position, 0.05)
	await evan_walk
	await _sit_player()
	if not _is_near(daniel, daniel_front.global_position, 0.2):
		await daniel.arrived
	await _wait(daniel_sit_delay)
	await _sit_daniel()
	await _wait(pause_before_talk)
	await _say(bench_lines, null)

	# Daniel propone irse y se levantan.
	await _wait(0.6)
	await _say(outro_lines, daniel)
	await _stand_up()
	daniel.face_towards(_player.global_position)
	_player.face(PlayerController.FACING_SIDE)
	await _wait(0.3)
	await _say(home_lines, daniel)
	SaveManager.set_flag(done_flag, true)
	_set_bus_talk()
	_show_padlock()
	_busy = false
	_player.set_physics_process(true)
	_player.set_can_move(true)
	if daniel_talk != null:
		daniel_talk.enabled = true
	if morning_scene != null:
		morning_scene.start_following()
	SaveManager.autosave()
	scene_finished.emit()


## Evan anda hasta `target` con su animación de andar. Devuelve la señal de fin.
func _walk_player(target: Vector3) -> Signal:
	var destination: Vector3 = Vector3(target.x, _player.global_position.y, target.z)
	var offset: Vector3 = destination - _player.global_position
	var tween: Tween = create_tween()
	tween.tween_property(_player, "global_position", destination, maxf(offset.length() / walk_speed, 0.05))
	_player.animate_walk(offset.normalized() * walk_speed)
	tween.finished.connect(func() -> void: _player.animate_walk(Vector3.ZERO), CONNECT_ONE_SHOT)
	return tween.finished


## Como en el banco de la mañana: se coloca, cambia a la pose sentada y un pequeño aplastado.
func _sit_player() -> void:
	_player.face(PlayerController.FACING_DOWN)
	var target: Vector3 = Vector3(evan_seat.global_position.x, _player.global_position.y, evan_seat.global_position.z)
	var tw: Tween = create_tween()
	tw.tween_property(_player, "global_position", target, sit_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_play_sit(_player.sprite, false)
	await _squash(_player.visual)


func _sit_daniel() -> void:
	daniel.cancel_walk()
	daniel.set_physics_process(false)
	daniel.velocity = Vector3.ZERO
	daniel.face(NPCWalker.FACING_DOWN)
	var target: Vector3 = Vector3(daniel_seat.global_position.x, daniel.global_position.y, daniel_seat.global_position.z)
	var tw: Tween = create_tween()
	tw.tween_property(daniel, "global_position", target, sit_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_play_sit(daniel.sprite, true)
	if daniel.sprite != null:
		daniel.sprite.offset.y = daniel_sit_lift
	await _squash(daniel.get_node_or_null("Visual") as Node3D)


func _play_sit(sprite: AnimatedSprite3D, is_daniel: bool) -> void:
	_bench_sfx(sit_sfx, is_daniel)
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"sit_down"):
		sprite.flip_h = false
		sprite.play(&"sit_down")


func _squash(visual: Node3D) -> void:
	if visual == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(visual, "scale", Vector3(1.05, 0.93, 1.0), 0.08)
	tw.tween_property(visual, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished


## Se levantan por turnos: Evan primero y Daniel, más perezoso, un poco después y estirándose.
func _stand_up() -> void:
	var evan_target: Vector3 = Vector3(evan_front.global_position.x, _player.global_position.y, evan_front.global_position.z)
	var daniel_target: Vector3 = Vector3(daniel_front.global_position.x, daniel.global_position.y, daniel_front.global_position.z)
	_rise(_player, _player.visual, evan_target, func() -> void:
		_bench_sfx(stand_sfx, false)
		_player.face(PlayerController.FACING_DOWN))
	await _wait(0.55)
	await _rise(daniel, daniel.get_node_or_null("Visual") as Node3D, daniel_target, _daniel_stands)
	daniel.set_physics_process(true)
	await _wait(0.25)
	daniel.face_towards(_player.global_position)


## Levantarse: se encoge un poco (impulso), cambia a la pose de pie, da un pequeño salto hacia delante
## estirándose y se asienta.
func _rise(body: Node3D, visual: Node3D, target: Vector3, to_standing: Callable) -> void:
	if visual == null:
		visual = body
	var start: Vector3 = body.global_position
	var tw: Tween = create_tween()
	tw.tween_property(visual, "scale", Vector3(1.06, 0.9, 1.0), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(to_standing)
	tw.tween_property(visual, "scale", Vector3(0.95, 1.07, 1.0), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(_hop.bind(body, start, target), 0.0, 1.0, 0.32) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(visual, "scale", Vector3(1.03, 0.97, 1.0), 0.08)
	tw.tween_property(visual, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	body.global_position = target


func _hop(t: float, body: Node3D, start: Vector3, target: Vector3) -> void:
	var pos: Vector3 = start.lerp(target, t)
	pos.y = start.y + sin(t * PI) * 0.06
	body.global_position = pos


func _daniel_stands() -> void:
	_bench_sfx(stand_sfx, true)
	if daniel.sprite != null:
		daniel.sprite.offset.y = 0.0
	daniel.face(NPCWalker.FACING_DOWN)


func _bench_sfx(stream: AudioStream, is_daniel: bool) -> void:
	if stream == null:
		return
	if is_daniel:
		AudioManager.play_sfx(stream, bench_db + daniel_db_offset, daniel_pitch, 0.03)
	else:
		AudioManager.play_sfx(stream, bench_db, 1.0, 0.03)


## Después del banco, hablar con Daniel le hace meter prisa para ir a la parada.
func _set_bus_talk() -> void:
	var talk: InspectableItem = daniel_talk as InspectableItem
	if talk == null or bus_talk_lines.is_empty():
		return
	talk.stage_flags = PackedStringArray([done_flag])
	var stages: Array[PackedStringArray] = [bus_talk_lines]
	talk.stage_lines = stages


## El conserje ya ha cerrado la verja.
func _show_padlock() -> void:
	if padlock != null:
		padlock.visible = true


func _apply_afternoon_light() -> void:
	if world_environment != null and world_environment.environment != null:
		# Copia: el Environment es un recurso compartido de la escena.
		var env: Environment = world_environment.environment.duplicate() as Environment
		env.background_color = background_color
		env.ambient_light_color = ambient_color
		env.ambient_light_energy = ambient_energy
		env.fog_light_color = fog_color
		env.volumetric_fog_albedo = fog_albedo
		world_environment.environment = env
	if sun != null:
		sun.light_color = sun_color
		sun.light_energy = sun_energy
		sun.rotation_degrees = sun_rotation_degrees
	if sky_fill != null:
		sky_fill.light_color = sky_color
		sky_fill.light_energy = sky_energy
	for light: Light3D in night_lights:
		if light != null:
			light.visible = false


func _say(lines: PackedStringArray, focus: Node3D) -> void:
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, "Daniel"), focus):
		await box.dialogue_finished
	# Al cerrar, DialogueBox devuelve el control: durante la escena no.
	if _busy and _player != null:
		_player.set_can_move(false)


func _is_near(body: Node3D, point: Vector3, distance: float) -> bool:
	return Vector2(body.global_position.x - point.x, body.global_position.z - point.z).length() <= distance


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
