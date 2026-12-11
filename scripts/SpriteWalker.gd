class_name SpriteWalker
extends Sprite3D
## Alumno que cruza el pasillo: sale por una puerta (aparece con un fundido), recorre los puntos de
## ruta y se va por otra puerta. Después espera y repite con otro aspecto elegido al azar.
## Cada aspecto es una tira horizontal de `walk_frames` fotogramas (de frente: `looks_down`;
## de espaldas: `looks_up`). El paso avanza con la distancia recorrida, así los pies no patinan.

const WALKERS_GROUP: StringName = &"sprite_walkers"

@export var route: Array[Marker3D] = []
@export var speed: float = 1.15
@export var start_delay: float = 2.0
@export var pause: Vector2 = Vector2(4.0, 9.0)
@export var fade_time: float = 0.35
@export_group("Aspecto")
## Tiras vistas de frente (camina hacia la cámara).
@export var looks_down: Array[Texture2D] = []
## Tiras vistas de espaldas (camina hacia el fondo), en el mismo orden que `looks_down`.
@export var looks_up: Array[Texture2D] = []
@export var walk_frames: int = 8
## Estatura de cada tipo de aspecto respecto al sprite base (Evan): las chicas, algo más bajas.
@export var look_heights: Dictionary[String, float] = {"chica": 0.93, "chico1": 0.96, "chico2": 1.02, "chico3": 1.04}
## Metros que avanza en un ciclo completo (dos pasos).
@export var stride: float = 1.25
## Variación aleatoria de velocidad en cada pasada (0.1 = ±10 %).
@export_range(0.0, 0.4) var speed_variation: float = 0.12
## Pisadas suaves (muy por debajo de las de Evan: son alumnos de fondo).
@export var footsteps_enabled: bool = true
@export var footstep_offset_db: float = -14.0

## Índice del aspecto en uso, para que dos caminantes visibles no vayan iguales.
var look_index: int = -1

var _base_y: float = 0.0
var _index: int = 0
var _state: StringName = &"wait"
var _timer: float = 0.0
var _distance: float = 0.0
var _speed_now: float = 1.15
var _base_pixel: float = 0.0068
var _height: float = 1.0


func _ready() -> void:
	add_to_group(WALKERS_GROUP)
	_base_y = position.y
	_base_pixel = pixel_size
	_hide()
	_timer = start_delay
	if footsteps_enabled:
		Footsteps.attach_to(self, footstep_offset_db).stride = stride * 0.5


func _process(delta: float) -> void:
	if route.size() < 2:
		return
	match _state:
		&"wait":
			_timer -= delta
			if _timer <= 0.0:
				_start()
		&"walk":
			_walk(delta)


## Detiene al caminante y lo oculta (p. ej. durante una escena); `resume_walking` lo reinicia desde cero.
func stop_walking() -> void:
	set_process(false)
	_hide()
	_state = &"wait"


func resume_walking() -> void:
	_hide()
	_state = &"wait"
	_timer = start_delay
	set_process(true)


func _start() -> void:
	_index = 0
	_distance = 0.0
	_speed_now = speed * randf_range(1.0 - speed_variation, 1.0 + speed_variation)
	look_index = _pick_look()
	_apply_height()
	var from: Vector3 = route[0].global_position
	global_position = Vector3(from.x, _base_y * _height, from.z)
	_apply_frame()
	modulate.a = 0.0
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, fade_time)
	_state = &"walk"


func _walk(delta: float) -> void:
	var target: Vector3 = route[_index + 1].global_position
	var flat: Vector3 = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var dist: float = flat.length()
	var step: float = _speed_now * delta
	if dist <= step:
		global_position = Vector3(target.x, _base_y * _height, target.z)
		_index += 1
		if _index >= route.size() - 1:
			_finish()
			return
	else:
		global_position += flat / dist * step
	_distance += step
	_apply_frame()


## Estatura según el aspecto; el lienzo tiene los pies en la base, así que la altura escala con él.
func _apply_height() -> void:
	_height = 1.0
	if look_index >= 0:
		_height = look_heights.get(_look_name(looks_down[look_index]).get_slice("_", 0), 1.0)
	pixel_size = _base_pixel * _height


## Elige la tira (frente/espaldas según hacia dónde va la ruta) y el fotograma del paso.
func _apply_frame() -> void:
	if look_index < 0:
		return
	# Por la ruta entera, no por el tramo: al girar hacia una puerta sigue de espaldas.
	var away: bool = route[route.size() - 1].global_position.z < route[0].global_position.z 			and look_index < looks_up.size()
	var strip: Texture2D = looks_up[look_index] if away else looks_down[look_index]
	if texture != strip:
		frame = 0
		texture = strip
		hframes = walk_frames
	frame = int(_distance / maxf(stride, 0.1) * float(walk_frames)) % walk_frames


## Aspecto al azar, evitando los que ya están en pantalla y repetir el anterior.
func _pick_look() -> int:
	if looks_down.is_empty():
		return -1
	var used: PackedStringArray = PackedStringArray()
	for node: Node in get_tree().get_nodes_in_group(WALKERS_GROUP):
		var other: SpriteWalker = node as SpriteWalker
		if other != null and other != self and other.visible and other.texture != null:
			used.append(_look_name(other.texture))
	var free: Array[int] = []
	for i: int in looks_down.size():
		if not used.has(_look_name(looks_down[i])) and i != look_index:
			free.append(i)
	return free.pick_random() if not free.is_empty() else randi() % looks_down.size()


## «chica_2» a partir de «chica_2_down.png»: el mismo aspecto de frente y de espaldas.
func _look_name(strip: Texture2D) -> String:
	return strip.resource_path.get_file().get_basename().trim_suffix("_down").trim_suffix("_up")


func _finish() -> void:
	_state = &"fade"
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, fade_time)
	tw.tween_callback(_hide)


func _hide() -> void:
	visible = false
	_state = &"wait"
	_timer = randf_range(pause.x, pause.y)
