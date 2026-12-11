class_name BusRide
extends Node
## Trayecto en autobús: el paisaje pasa por las ventanas (ShaderMaterial; `scroll_speed` en UV/s
## acumulado en su parámetro `offset`), la cámara se mece un poco y, pasado `ride_time`
## (o `after_sit_time` tras sentarse), el bus frena, habla el conductor y se baja solo a `target_scene`.

signal ride_finished

@export_group("Tiempo")
@export var ride_time: float = 45.0
## Segundos que quedan de viaje al sentarse (si eran más).
@export var after_sit_time: float = 7.0
@export var intro_delay: float = 1.0
@export_group("Nodos")
@export var window_material: ShaderMaterial
@export var camera: Camera3D
@export var seat: BusSeat
## Maqueta del bus (puertas que se cierran al arrancar y se abren al llegar).
@export var bus: BusVehicle
@export_group("Movimiento")
@export var scroll_speed: float = 0.06
@export var sway_amount: float = 0.012
## Mover la cámara con el bus (vaivén + traqueteo). Desactívalo si marea.
@export var camera_motion: bool = true
## Traqueteo fino de la carretera (m): pequeños botes irregulares, solo en vertical y en marcha.
@export_range(0.0, 0.02, 0.0005) var rattle_amount: float = 0.0035
## Golpes ocasionales (baches): probabilidad por segundo y fuerza relativa al traqueteo.
@export_range(0.0, 2.0) var bump_rate: float = 0.25
@export_range(0.0, 6.0) var bump_strength: float = 3.0
@export var brake_time: float = 1.6
## Velocidad real equivalente (m/s) a `scroll_speed`, para las ruedas del bus y las luces que pasan.
@export var cruise_speed: float = 9.0
## Sentido del paisaje en las ventanas: -1 si el morro del bus mira a -x (BusModel).
@export var scroll_direction: float = -1.0
## Otros materiales con `offset` (p. ej. el asfalto) y cuánto más rápido se mueven (parallax).
@export var parallax_materials: Array[ShaderMaterial] = []
@export var parallax_factors: PackedFloat32Array = PackedFloat32Array()
## Luces de farola que barren el interior al pasar (se mueven hacia +x y se reciclan).
@export var passing_lights: Array[Light3D] = []
@export var passing_range: Vector2 = Vector2(-9.0, 9.0)
@export_group("Textos")
@export var speaker_name: String = "Evan"
@export var intro_lines: PackedStringArray = PackedStringArray()
@export var arrive_lines: PackedStringArray = PackedStringArray()
@export_group("Destino")
@export_file("*.tscn") var target_scene: String = ""
@export var arrived_flag: String = "arrived_school"
@export_group("Audio")
## Bucle del interior en marcha (rodadura, traqueteo): baja de volumen y tono al frenar.
@export var ambience: AudioStream = preload("res://assets/audio/ambience/bus_interior_loop.ogg")
@export var ambience_db: float = -9.0
@export var brake_sfx: AudioStream = preload("res://assets/audio/sfx/bus_brake.ogg")
@export var brake_db: float = -4.0
## Sacudida al detenerse del todo (intensidad m, duración s). 0 = sin sacudida.
@export var stop_shake: Vector2 = Vector2(0.11, 0.32)

const PLAYER_GROUP: StringName = &"player"

var _time_left: float = 0.0
var _clock: float = 0.0
var _speed: float = 0.0
var _offset: float = 0.0
var _ending: bool = false
var _lurch: float = 0.0
var _bump: float = 0.0
var _rattle_noise: FastNoiseLite
var _ambience_player: AudioStreamPlayer


func _ready() -> void:
	_time_left = ride_time
	_set_speed(scroll_speed)
	if seat != null:
		seat.sat_down.connect(_on_sat_down)
	if ambience != null:
		_ambience_player = AudioStreamPlayer.new()
		_ambience_player.name = "RideAmbience"
		_ambience_player.stream = ambience
		_ambience_player.bus = &"SFX"
		_ambience_player.volume_db = -40.0
		add_child(_ambience_player)
		_ambience_player.play(randf() * maxf(ambience.get_length() - 1.0, 0.0))
		create_tween().tween_property(_ambience_player, "volume_db", ambience_db, 1.5)
	_intro.call_deferred()


func _intro() -> void:
	await get_tree().create_timer(intro_delay).timeout
	if bus != null and bus.doors_are_open():
		bus.close_doors(0.8)
		await bus.doors_closed
	var box: DialogueBox = _box()
	if box != null and not intro_lines.is_empty():
		box.start_dialogue(DialogueBox.build_lines(intro_lines, speaker_name), null)


func _process(delta: float) -> void:
	_clock += delta
	_offset += _speed * delta
	var k: float = _speed / maxf(scroll_speed, 0.0001)
	if window_material != null:
		window_material.set_shader_parameter("offset", _offset * scroll_direction)
	for i: int in parallax_materials.size():
		var f: float = parallax_factors[i] if i < parallax_factors.size() else 1.0
		parallax_materials[i].set_shader_parameter("offset", _offset * f * scroll_direction)
	if bus != null:
		bus.virtual_speed = -cruise_speed * k
	for l: Light3D in passing_lights:
		l.position.x += cruise_speed * k * delta
		if l.position.x > passing_range.y:
			l.position.x = passing_range.x - randf_range(0.0, 6.0)
	if _ambience_player != null and (_ending or _clock > 1.6):
		_ambience_player.volume_db = lerpf(-30.0, ambience_db, sqrt(clampf(k, 0.0, 1.0)))
		_ambience_player.pitch_scale = lerpf(0.8, 1.0, clampf(k, 0.0, 1.0))
	if camera != null and camera_motion:
		camera.v_offset = (sin(_clock * 2.3) * 0.6 + sin(_clock * 5.7) * 0.25) * sway_amount * k + _rattle(delta, k)
		camera.h_offset = sin(_clock * 1.1) * sway_amount * 0.5 * k + _lurch
	elif camera != null:
		camera.v_offset = 0.0
		camera.h_offset = _lurch
	if _ending:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_try_end()


## Traqueteo: ruido de baja amplitud a ~12 Hz + algún bache que decae rápido. Escala con la velocidad.
func _rattle(delta: float, k: float) -> float:
	if rattle_amount <= 0.0 or k <= 0.01:
		return 0.0
	if _rattle_noise == null:
		_rattle_noise = FastNoiseLite.new()
		_rattle_noise.frequency = 12.0
		_rattle_noise.seed = randi()
	if randf() < bump_rate * delta * k:
		_bump = rattle_amount * bump_strength
	_bump = move_toward(_bump, 0.0, delta * rattle_amount * bump_strength * 5.0)
	var fine: float = _rattle_noise.get_noise_1d(_clock) * rattle_amount
	return (fine + _bump * sin(_clock * 38.0)) * k


func _on_sat_down() -> void:
	_time_left = minf(_time_left, after_sit_time)


func time_left() -> float:
	return _time_left


func _try_end() -> void:
	var box: DialogueBox = _box()
	if box != null and (box.is_active() or DialogueBox.is_in_cooldown()):
		return # Espera a que termine la conversación en curso.
	_ending = true
	_end()


func _end() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player != null:
		player.set_can_move(false)
	if brake_sfx != null:
		AudioManager.play_sfx(brake_sfx, brake_db)
	# Frenazo: el paisaje se detiene y la cámara da un tirón hacia delante.
	var tw: Tween = create_tween()
	tw.tween_method(_set_speed, _speed, 0.0, brake_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if camera != null:
		tw.parallel().tween_property(self, "_lurch", 0.08, brake_time * 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(self, "_lurch", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if stop_shake.x > 0.0:
		get_tree().create_timer(brake_time * 0.85).timeout.connect(Camera25D.shake_current.bind(get_tree(), stop_shake.x, stop_shake.y))
	await tw.finished
	if bus != null:
		bus.open_doors(0.8)
		await bus.doors_opened
	var box: DialogueBox = _box()
	if box != null and not arrive_lines.is_empty() \
			and box.start_dialogue(DialogueBox.build_lines(arrive_lines, speaker_name), null):
		await box.dialogue_finished
	if player != null:
		player.set_can_move(false)
	if not arrived_flag.is_empty():
		SaveManager.set_flag(arrived_flag, true)
	ride_finished.emit()
	if target_scene.is_empty() or not ResourceLoader.exists(target_scene):
		push_error("BusRide: target_scene no válida ('%s')." % target_scene)
		return
	FadeOverlay.change_scene(target_scene)


func _set_speed(value: float) -> void:
	_speed = value


func _box() -> DialogueBox:
	return get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
