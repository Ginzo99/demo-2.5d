class_name FlagLighting
extends Node
## Cambia color/intensidad de unas luces cuando una flag de historia está activa
## (p. ej. luz de mañana tras dormir). Se aplica al cargar la escena y al cambiar la flag.

@export var flag: String = "chapter1_started"
## Si esta flag está a true se vuelve al estado inactivo (p. ej. de noche al volver a casa por la tarde).
@export var off_flag: String = ""
@export var lights: Array[Light3D] = []
## Color de cada luz con la flag activa (mismo índice que `lights`; si falta, no cambia).
@export var colors: Array[Color] = []
## Multiplicador de energía de cada luz con la flag activa (si falta, 1.0).
@export var energy_scales: PackedFloat32Array = PackedFloat32Array()
## Nodos que solo se ven con la flag activa / inactiva.
@export var show_when_active: Array[Node3D] = []
@export var hide_when_active: Array[Node3D] = []
@export var blend_time: float = 0.0
## Opcional: oscurece ambiente y exposición mientras la flag está inactiva (1.0 = sin cambio).
@export var world_environment: WorldEnvironment
@export var inactive_ambient_scale: float = 1.0
@export var inactive_exposure_scale: float = 1.0
## Opcional: aclara ambiente y exposición con la flag activa (escenas cuya base es de noche).
@export var active_ambient_scale: float = 1.0
@export var active_exposure_scale: float = 1.0

var _base_colors: Array[Color] = []
## Clave de este nodo en LightMix (la energía se combina con la de las cortinas, etc.).
var _mix_key: StringName = &""
var _energy_scale: float = 0.0
var _active: bool = false
var _base_ambient: float = 1.0
var _base_exposure: float = 1.0
var _env_ready: bool = false


func _ready() -> void:
	_mix_key = StringName("flag_lighting_%d" % get_instance_id())
	for l: Light3D in lights:
		_base_colors.append(l.light_color if l != null else Color.WHITE)
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)
	_apply_lights(_is_on(), false)
	# El Environment se toca cuando ya lo ha copiado y graduado ArtStyle (PixelArtRenderer): los valores
	# base salen siempre de esa copia, nunca del recurso compartido de la escena.
	_setup_environment.call_deferred()


func _setup_environment() -> void:
	if world_environment != null and world_environment.environment != null:
		var env: Environment = world_environment.environment
		if not env.resource_path.is_empty():
			env = env.duplicate() as Environment
			world_environment.environment = env
		_base_ambient = env.ambient_light_energy
		_base_exposure = env.tonemap_exposure
		_env_ready = true
	_apply_environment(_active)


func _is_on() -> bool:
	if not off_flag.is_empty() and SaveManager.get_flag(off_flag, false) == true:
		return false
	return SaveManager.get_flag(flag, false) == true


func _apply(on: bool, animate: bool) -> void:
	_apply_lights(on, animate)
	_apply_environment(on)


func _apply_lights(on: bool, animate: bool) -> void:
	_active = on
	var target: float = 1.0 if on else 0.0
	if animate and blend_time > 0.0:
		var t: Tween = create_tween().set_parallel()
		for i: int in lights.size():
			if lights[i] != null:
				t.tween_property(lights[i], "light_color", _color_for(i, on), blend_time)
		t.tween_method(_set_energy_blend, _energy_scale, target, blend_time)
	else:
		for i: int in lights.size():
			if lights[i] != null:
				lights[i].light_color = _color_for(i, on)
		_set_energy_blend(target)
	for n: Node3D in show_when_active:
		if n != null:
			n.visible = on
	for n: Node3D in hide_when_active:
		if n != null:
			n.visible = not on


func _color_for(index: int, on: bool) -> Color:
	return colors[index] if on and index < colors.size() else _base_colors[index]


## 0 = inactiva, 1 = activa: interpola el factor de cada luz entre 1 y su `energy_scales`.
func _set_energy_blend(blend: float) -> void:
	_energy_scale = blend
	for i: int in lights.size():
		var scale: float = energy_scales[i] if i < energy_scales.size() else 1.0
		LightMix.set_factor(lights[i], _mix_key, lerpf(1.0, scale, blend))


func _apply_environment(on: bool) -> void:
	if not _env_ready or world_environment == null or world_environment.environment == null:
		return
	world_environment.environment.ambient_light_energy = _base_ambient * (active_ambient_scale if on else inactive_ambient_scale)
	world_environment.environment.tonemap_exposure = _base_exposure * (active_exposure_scale if on else inactive_exposure_scale)


func _on_flag_changed(key: String, _value: Variant) -> void:
	if (key == flag or key == off_flag) and _is_on() != _active:
		_apply(_is_on(), true)


func _on_game_loaded(_slot: String) -> void:
	_apply(_is_on(), false)
