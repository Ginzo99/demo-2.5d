class_name BusVehicle
extends Node3D
## Autobús reutilizable (BusModel.tscn): conducir con suspensión y ruedas que giran,
## abrir/cerrar puertas, vista en corte (desvanece el lateral cercano y el techo para ver dentro),
## humo del escape y luces. Lo usan la calle (llega y te subes), el interior y la calle del insti.

signal doors_opened
signal doors_closed
signal arrived

@export_group("Piezas")
## Carrocería que se balancea (todo menos ruedas y colisiones).
@export var body: Node3D
## Se desvanecen con la vista en corte (lateral cercano, techo, cristales cercanos).
@export var cutaway_parts: Array[GeometryInstance3D] = []
@export var wheels: Array[Node3D] = []
## Hojas de puerta y su desplazamiento local al abrirse (mismo orden).
@export var door_leaves: Array[Node3D] = []
@export var door_open_offsets: PackedVector3Array = PackedVector3Array()
@export var exhaust: GPUParticles3D
@export var collision: StaticBody3D
## Formas que tapan el hueco de las puertas mientras están cerradas.
@export var door_blockers: Array[CollisionShape3D] = []
## Zona interior junto a la puerta central (para detectar que el Player sube).
@export var board_zone: Area3D
@export var lights: Array[Light3D] = []

@export_group("Estado inicial")
@export var start_cutaway: bool = false
@export var start_doors_open: bool = false
@export var start_collision: bool = true
## Ocultar las ruedas (y la sombra) cuando se viaja dentro: vistas desde dentro quedan cutres.
@export var start_wheels_hidden: bool = false
## Sin pasajeros (solo el conductor): oculta Body/Passengers y el choque de Rubén.
@export var start_empty: bool = false

@export_group("Conducción")
@export var wheel_radius: float = 0.44
## Inclinación (grados) de la carrocería por aceleración: morro abajo al frenar.
@export var pitch_per_accel: float = 0.9
@export var max_pitch: float = 3.0
@export var idle_shake: float = 0.004
## Sombra de contacto bajo el chasis para que no parezca flotar sobre el asfalto.
@export var contact_shadow: bool = true
@export var shadow_size: Vector2 = Vector2(10.6, 3.1)
@export_range(0.0, 1.0) var shadow_strength: float = 0.55
@export var shadow_height: float = -0.125

@export_group("Tubos del techo")
## Posición x (m) de cada tubo fluorescente del lateral de la acera (coincide con build_bus_vehicle.gd).
const TUBE_X: Array[float] = [-3.125, -2.125, -1.125, 1.1875, 2.1875, 3.1875, 4.1875]
## Comportamiento de cada tubo: 0 fijo, 1 parpadeo nervioso a ráfagas, 2 fundido, 3 intermitente lento,
## 4 fundido con chispazos ocasionales.
const TUBE_MODE: Array[int] = [0, 1, 2, 3, 0, 4, 1]
const TUBE_Y: float = 2.69
const TUBE_Z: float = -1.047
const TUBE_LIGHTS_MAT: String = "res://assets/materials/bus/lights.tres"
## Brillo emisivo y energía de la luz local de un tubo encendido.
@export var tube_emission: float = 2.4
## Factor de las luces generales del habitáculo (más bajo = interior más oscuro).
@export_range(0.1, 1.5) var cabin_light_scale: float = 0.6
@export var tube_light_energy: float = 0.7

@export_group("Audio")
@export var door_sfx: AudioStream = preload("res://assets/audio/sfx/bus_door.ogg")
## Bucle del motor (diésel al ralentí). Suena en 3D desde la parte trasera mientras el bus es visible;
## el tono y el volumen suben con la velocidad (real o simulada).
@export var engine_loop: AudioStream = preload("res://assets/audio/ambience/bus_engine_loop.ogg")
@export var engine_position: Vector3 = Vector3(4.6, 0.6, 0.0)
@export var engine_idle_db: float = -10.0
@export var engine_drive_db: float = -2.0
@export var engine_pitch_range: Vector2 = Vector2(0.82, 1.22)
## Velocidad (m/s) a la que el motor suena «a tope».
@export var engine_full_speed: float = 10.0
@export var engine_unit_size: float = 9.0
## Ajuste cuando se viaja dentro (ruedas ocultas): el motor queda más apagado bajo el suelo.
@export var interior_engine_offset_db: float = -7.0
@export_group("Sacudida de cámara")
## Golpe de las puertas al cerrarse: intensidad (m) y duración (s). Intensidad 0 = sin sacudida.
@export var door_close_shake: Vector2 = Vector2(0.07, 0.18)

var _closed_positions: Array[Vector3] = []
var _doors_open: bool = false
var _cutaway: bool = false
var _last_x: float = 0.0
var _speed: float = 0.0
var _pitch: float = 0.0
var _clock: float = 0.0
var _door_tween: Tween
var _cut_tween: Tween
var _collision_on: bool = true
## Velocidad en x (m/s) «simulada» cuando el bus no se desplaza de verdad (interior en marcha):
## hace girar las ruedas, cabecear la carrocería al frenar y echar más humo.
var virtual_speed: float = 0.0
var _shadow: MeshInstance3D
var _wheels_shown: bool = true
var _tubes: Array[MeshInstance3D] = []
var _tube_lamps: Array[OmniLight3D] = []
var _tube_levels: Array[float] = []
var _cabin_base: Array[float] = []
var _lights_on: bool = true
var _engine: AudioStreamPlayer3D
var _engine_load: float = 0.0


func _ready() -> void:
	for leaf: Node3D in door_leaves:
		_closed_positions.append(leaf.position)
	_last_x = global_position.x
	_build_shadow()
	_build_tubes()
	_build_engine()
	for l: Light3D in lights:
		_cabin_base.append(l.light_energy * cabin_light_scale)
	set_wheels_visible(not start_wheels_hidden)
	set_cutaway(start_cutaway, 0.0)
	set_collision_enabled(start_collision)
	if start_doors_open:
		open_doors(0.0)
	if start_empty:
		set_empty(true)


## Bus vacío (vuelta a casa por la tarde): sin pasajeros ni sus choques.
func set_empty(value: bool) -> void:
	var passengers: Node3D = body.get_node_or_null("Passengers") as Node3D if body != null else null
	if passengers != null:
		passengers.visible = not value
	if collision != null:
		var ruben: CollisionShape3D = collision.get_node_or_null("Ruben") as CollisionShape3D
		if ruben != null:
			ruben.set_deferred("disabled", value)


func _process(delta: float) -> void:
	_update_tubes()
	_update_engine(delta)


func _physics_process(delta: float) -> void:
	_clock += delta
	var x: float = global_position.x
	var new_speed: float = (x - _last_x) / maxf(delta, 0.0001) + virtual_speed
	var accel: float = (new_speed - _speed) / maxf(delta, 0.0001)
	_speed = lerpf(_speed, new_speed, 0.5)
	_last_x = x
	if _wheels_shown:
		for w: Node3D in wheels:
			w.rotation.z -= new_speed * delta / wheel_radius
	if body != null:
		# Va hacia -x: al frenar (aceleración positiva en x) el morro (−x) baja → rotación z negativa.
		var target_pitch: float = clampf(-accel * pitch_per_accel * 0.1, -max_pitch, max_pitch)
		_pitch = lerpf(_pitch, target_pitch, 1.0 - exp(-6.0 * delta))
		body.rotation.z = deg_to_rad(_pitch)
		body.position.y = sin(_clock * 23.0) * idle_shake + sin(_clock * 3.1) * idle_shake * 0.5
	if exhaust != null:
		exhaust.amount_ratio = clampf(0.35 + absf(_speed) * 0.12, 0.35, 1.0)


## Velocidad actual en x (m/s), real + simulada.
func get_speed() -> float:
	return _speed


func is_moving() -> bool:
	return absf(_speed) > 0.05


## Conduce hasta `x` (coordenada global) en `time` segundos. Devuelve el Tween.
func drive_to(x: float, time: float, trans: Tween.TransitionType = Tween.TRANS_QUART, ease_type: Tween.EaseType = Tween.EASE_OUT) -> Tween:
	var tw: Tween = create_tween()
	tw.tween_property(self, "global_position:x", x, time).set_trans(trans).set_ease(ease_type)
	tw.tween_callback(arrived.emit)
	return tw


func open_doors(time: float = 0.7) -> void:
	_move_doors(true, time)


func close_doors(time: float = 0.7) -> void:
	_move_doors(false, time)


func doors_are_open() -> bool:
	return _doors_open


func _move_doors(open: bool, time: float) -> void:
	_doors_open = open
	_apply_collision()
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	if door_sfx != null and time > 0.0:
		AudioManager.play_sfx(door_sfx)
	if time <= 0.0:
		for i: int in door_leaves.size():
			door_leaves[i].position = _closed_positions[i] + (door_open_offsets[i] if open and i < door_open_offsets.size() else Vector3.ZERO)
		(doors_opened if open else doors_closed).emit()
		return
	for i: int in door_leaves.size():
		var offset: Vector3 = door_open_offsets[i] if i < door_open_offsets.size() else Vector3.ZERO
		var leaf: Node3D = door_leaves[i]
		var closed: Vector3 = _closed_positions[i]
		# Puerta de tipo «plug»: primero sale hacia fuera y luego se desliza (y al revés al cerrar).
		var outward: Vector3 = closed + Vector3(0.0, 0.0, offset.z)
		var tw: Tween = create_tween()
		if open:
			tw.tween_property(leaf, "position", outward, time * 0.3).set_trans(Tween.TRANS_SINE)
			tw.tween_property(leaf, "position", closed + offset, time * 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(leaf, "position", outward, time * 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(leaf, "position", closed, time * 0.3).set_trans(Tween.TRANS_SINE)
	_door_tween = create_tween()
	_door_tween.tween_interval(time)
	if not open and door_close_shake.x > 0.0:
		_door_tween.tween_callback(Camera25D.shake_current.bind(get_tree(), door_close_shake.x, door_close_shake.y))
	_door_tween.tween_callback((doors_opened if open else doors_closed).emit)


## Vista en corte: desvanece el lateral cercano y el techo para ver el interior.
func set_cutaway(active: bool, time: float = 0.8) -> void:
	_cutaway = active
	if _cut_tween != null and _cut_tween.is_valid():
		_cut_tween.kill()
	var target: float = 1.0 if active else 0.0
	if time <= 0.0:
		for part: GeometryInstance3D in cutaway_parts:
			part.transparency = target
			part.visible = not active
		return
	_cut_tween = create_tween().set_parallel(true)
	for part: GeometryInstance3D in cutaway_parts:
		part.visible = true
		_cut_tween.tween_property(part, "transparency", target, time).set_trans(Tween.TRANS_SINE)
	_cut_tween.chain().tween_callback(func() -> void:
		for part: GeometryInstance3D in cutaway_parts:
			part.visible = not _cutaway)


func is_cutaway() -> bool:
	return _cutaway


func set_collision_enabled(enabled: bool) -> void:
	_collision_on = enabled
	_apply_collision()


func _apply_collision() -> void:
	if collision == null:
		return
	for child: Node in collision.get_children():
		var shape: CollisionShape3D = child as CollisionShape3D
		if shape == null:
			continue
		var off: bool = not _collision_on or (_doors_open and door_blockers.has(shape))
		shape.set_deferred("disabled", off)


func set_lights_on(on: bool) -> void:
	_lights_on = on
	for l: Light3D in lights:
		l.visible = on
	_update_tubes()


## Tubos fluorescentes del techo: emisivos + una luz local pequeña. Algunos están fundidos y otros parpadean.
func _build_tubes() -> void:
	var host: Node3D = body if body != null else self
	var base: ShaderMaterial = load(TUBE_LIGHTS_MAT) as ShaderMaterial
	for i: int in TUBE_X.size():
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.84, 0.09, 0.025)
		var tube: MeshInstance3D = MeshInstance3D.new()
		tube.name = "Tube%d" % i
		tube.mesh = box
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat: ShaderMaterial = base.duplicate() as ShaderMaterial
		mat.set_shader_parameter("tint", Color("fff1d6"))
		tube.material_override = mat
		tube.position = Vector3(TUBE_X[i], TUBE_Y, TUBE_Z)
		host.add_child(tube)
		_tubes.append(tube)
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.name = "TubeLight%d" % i
		lamp.light_color = Color(1.0, 0.92, 0.82)
		lamp.omni_range = 3.4
		lamp.light_energy = tube_light_energy
		lamp.light_volumetric_fog_energy = 0.0
		lamp.shadow_enabled = false
		lamp.position = Vector3(TUBE_X[i], TUBE_Y - 0.25, TUBE_Z + 0.5)
		host.add_child(lamp)
		_tube_lamps.append(lamp)
		_tube_levels.append(1.0)


func _hash_slot(slot: float, seed_value: float) -> float:
	return fposmod(sin(slot * 12.9898 + seed_value * 78.233) * 43758.5453, 1.0)


## Brillo (0..1) del tubo `i` en el instante `t` según su modo.
func _tube_level(i: int, t: float) -> float:
	var seed_value: float = float(i) * 3.7 + 1.0
	match TUBE_MODE[i]:
		1:
			# Ráfagas de parpadeo rápido cada pocos segundos; entre ráfagas, luz algo débil.
			var burst: bool = fposmod(t * 0.23 + seed_value, 1.0) < 0.42
			if not burst:
				return 0.85
			return 1.0 if _hash_slot(floorf(t * 16.0), seed_value) > 0.45 else 0.06
		2:
			return 0.0
		3:
			var cycle: float = fposmod(t + seed_value, 3.6)
			if cycle < 0.12 or (cycle > 0.3 and cycle < 0.4):
				return 0.05
			return 1.0
		4:
			# Casi siempre muerto, con algún chispazo.
			var spark: bool = fposmod(t * 0.17 + seed_value, 1.0) > 0.9
			if spark and _hash_slot(floorf(t * 22.0), seed_value) > 0.5:
				return 1.0
			return 0.0
	return 1.0


func _update_tubes() -> void:
	if _tubes.is_empty():
		return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var front_sum: float = 0.0
	var back_sum: float = 0.0
	var front_n: int = 0
	var back_n: int = 0
	for i: int in _tubes.size():
		var level: float = _tube_level(i, t) if _lights_on else 0.0
		_tube_levels[i] = level
		var mat: ShaderMaterial = _tubes[i].material_override as ShaderMaterial
		mat.set_shader_parameter("emission_energy", tube_emission * level)
		mat.set_shader_parameter("tint", Color("fff1d6").lerp(Color("5a5666"), 1.0 - level))
		_tube_lamps[i].light_energy = tube_light_energy * level
		_tube_lamps[i].visible = level > 0.01
		if TUBE_X[i] < 0.0:
			front_sum += level
			front_n += 1
		else:
			back_sum += level
			back_n += 1
	# Las luces generales del habitáculo bajan cuando los tubos cercanos se apagan.
	for k: int in mini(lights.size(), _cabin_base.size()):
		var l: Light3D = lights[k]
		if l.name != &"Front" and l.name != &"Back":
			continue
		var avg: float = (front_sum / maxf(float(front_n), 1.0)) if l.name == &"Front" else (back_sum / maxf(float(back_n), 1.0))
		l.light_energy = _cabin_base[k] * (0.5 + 0.5 * avg)


## Muestra/oculta ruedas y sombra de contacto (se ocultan al viajar dentro del bus).
func set_wheels_visible(shown: bool) -> void:
	_wheels_shown = shown
	for w: Node3D in wheels:
		w.visible = shown
	if _shadow != null:
		_shadow.visible = shown


func _build_engine() -> void:
	if engine_loop == null:
		return
	_engine = AudioStreamPlayer3D.new()
	_engine.name = "EngineAudio"
	_engine.stream = engine_loop
	_engine.bus = &"SFX"
	_engine.unit_size = engine_unit_size
	_engine.max_db = 3.0
	_engine.volume_db = -80.0
	_engine.position = engine_position
	_engine.attenuation_filter_cutoff_hz = 9000.0
	add_child(_engine)


## Motor: arranca al hacerse visible, ruge al acelerar (carga = cambio de velocidad) y se apaga al ocultarse.
func _update_engine(delta: float) -> void:
	if _engine == null:
		return
	var shown: bool = is_visible_in_tree()
	if shown and not _engine.playing:
		_engine.play(randf() * maxf(engine_loop.get_length() - 1.0, 0.0))
	elif not shown:
		if _engine.playing:
			_engine.stop()
		_engine.volume_db = -80.0
		return
	var ratio: float = clampf(absf(_speed) / maxf(engine_full_speed, 0.01), 0.0, 1.0)
	_engine_load = lerpf(_engine_load, absf(_pitch) / maxf(max_pitch, 0.01), 1.0 - exp(-4.0 * delta))
	var target_db: float = lerpf(engine_idle_db, engine_drive_db, maxf(ratio, _engine_load * 0.6))
	if not _wheels_shown:
		target_db += interior_engine_offset_db
	var target_pitch: float = lerpf(engine_pitch_range.x, engine_pitch_range.y, ratio) + _engine_load * 0.06
	var k: float = 1.0 - exp(-5.0 * delta)
	_engine.volume_db = target_db if _engine.volume_db < -60.0 else lerpf(_engine.volume_db, target_db, k)
	_engine.pitch_scale = lerpf(_engine.pitch_scale, target_pitch, k)


func _build_shadow() -> void:
	if not contact_shadow:
		return
	var size_px: Vector2i = Vector2i(64, 24)
	var img: Image = Image.create(size_px.x, size_px.y, false, Image.FORMAT_RGBA8)
	for y: int in size_px.y:
		for x: int in size_px.x:
			# Rectángulo redondeado con borde suave (distancia normalizada al centro).
			var nx: float = absf((float(x) + 0.5) / float(size_px.x) * 2.0 - 1.0)
			var ny: float = absf((float(y) + 0.5) / float(size_px.y) * 2.0 - 1.0)
			var d: float = maxf(pow(nx, 6.0), pow(ny, 2.2))
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, clampf(1.0 - d, 0.0, 1.0) * shadow_strength))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = shadow_size
	_shadow = MeshInstance3D.new()
	_shadow.name = "ContactShadow"
	_shadow.mesh = quad
	_shadow.material_override = mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position = Vector3(0.0, shadow_height, 0.0)
	add_child(_shadow)
