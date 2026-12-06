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

@export_group("Audio")
@export var door_sfx: AudioStream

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


func _ready() -> void:
	for leaf: Node3D in door_leaves:
		_closed_positions.append(leaf.position)
	_last_x = global_position.x
	_build_shadow()
	set_wheels_visible(not start_wheels_hidden)
	set_cutaway(start_cutaway, 0.0)
	set_collision_enabled(start_collision)
	if start_doors_open:
		open_doors(0.0)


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
	for l: Light3D in lights:
		l.visible = on


## Muestra/oculta ruedas y sombra de contacto (se ocultan al viajar dentro del bus).
func set_wheels_visible(shown: bool) -> void:
	_wheels_shown = shown
	for w: Node3D in wheels:
		w.visible = shown
	if _shadow != null:
		_shadow.visible = shown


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
