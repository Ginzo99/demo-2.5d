class_name BusDeparture
extends Node
## El autobús que acaba de dejar al Player cierra (vuelve a verse entero), cierra puertas y se
## marcha calle abajo acelerando, con plano general de cámara. Solo una vez por partida.

signal departed

@export var bus: BusVehicle
@export var end_x: float = -32.0
@export var delay: float = 1.6
@export var drive_time: float = 5.0
## Flag que se pone al irse (si ya es true, el bus no aparece).
@export var done_flag: String = "school_bus_left"
## Solo aparece si esta flag es true (vacío = siempre).
@export var required_flag: String = ""
## Si alguna está a true el bus ya no aparece (p. ej. por la tarde, aunque la salida de la mañana se cortara).
@export var skip_flags: PackedStringArray = PackedStringArray()
@export var engine_sfx: AudioStream
@export_group("Cámara")
## Plano general (la cámara se aleja) mientras el bus se va. Desactivado: la cámara no se mueve.
@export var use_camera_shot: bool = false
@export var camera: Camera25D
@export var shot_offset: Vector3 = Vector3(0.0, 5.0, 13.0)
@export var shot_blend_time: float = 1.5

var _normal_offset: Vector3 = Vector3.ZERO


func _ready() -> void:
	if bus == null:
		return
	var skip: bool = false
	for key: String in skip_flags:
		skip = skip or SaveManager.get_flag(key, false) == true
	if skip or SaveManager.get_flag(done_flag, false) == true \
			or (not required_flag.is_empty() and SaveManager.get_flag(required_flag, false) != true):
		bus.visible = false
		bus.set_collision_enabled(false)
		return
	bus.visible = true
	_leave.call_deferred()


func _leave() -> void:
	await get_tree().create_timer(delay).timeout
	if camera != null and use_camera_shot:
		_normal_offset = camera.offset
		create_tween().tween_property(camera, "offset", shot_offset, shot_blend_time) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bus.set_cutaway(false, 0.8)
	await get_tree().create_timer(0.6).timeout
	bus.close_doors(0.8)
	await bus.doors_closed
	create_tween().tween_property(bus.body, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.5).timeout
	if engine_sfx != null:
		AudioManager.play_sfx(engine_sfx)
	await bus.drive_to(end_x, drive_time, Tween.TRANS_QUAD, Tween.EASE_IN).finished
	bus.visible = false
	bus.set_collision_enabled(false)
	if camera != null and use_camera_shot:
		create_tween().tween_property(camera, "offset", _normal_offset, shot_blend_time) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	SaveManager.set_flag(done_flag, true)
	departed.emit()
