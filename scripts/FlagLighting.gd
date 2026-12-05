class_name FlagLighting
extends Node
## Cambia color/intensidad de unas luces cuando una flag de historia está activa
## (p. ej. luz de mañana tras dormir). Se aplica al cargar la escena y al cambiar la flag.

@export var flag: String = "chapter1_started"
@export var lights: Array[Light3D] = []
## Color de cada luz con la flag activa (mismo índice que `lights`; si falta, no cambia).
@export var colors: Array[Color] = []
## Multiplicador de energía de cada luz con la flag activa (si falta, 1.0).
@export var energy_scales: PackedFloat32Array = PackedFloat32Array()
## Nodos que solo se ven con la flag activa / inactiva.
@export var show_when_active: Array[Node3D] = []
@export var hide_when_active: Array[Node3D] = []
@export var blend_time: float = 0.0

var _base_colors: Array[Color] = []
var _base_energy: PackedFloat32Array = PackedFloat32Array()
var _active: bool = false


func _ready() -> void:
	for l: Light3D in lights:
		_base_colors.append(l.light_color if l != null else Color.WHITE)
		_base_energy.append(l.light_energy if l != null else 1.0)
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)
	_apply(_is_on(), false)


func _is_on() -> bool:
	return SaveManager.get_flag(flag, false) == true


func _apply(on: bool, animate: bool) -> void:
	_active = on
	for i: int in lights.size():
		var l: Light3D = lights[i]
		if l == null:
			continue
		var color: Color = colors[i] if on and i < colors.size() else _base_colors[i]
		var energy: float = _base_energy[i] * (energy_scales[i] if on and i < energy_scales.size() else 1.0)
		if animate and blend_time > 0.0:
			var t: Tween = create_tween().set_parallel()
			t.tween_property(l, "light_color", color, blend_time)
			t.tween_property(l, "light_energy", energy, blend_time)
		else:
			l.light_color = color
			l.light_energy = energy
	for n: Node3D in show_when_active:
		if n != null:
			n.visible = on
	for n: Node3D in hide_when_active:
		if n != null:
			n.visible = not on


func _on_flag_changed(key: String, _value: Variant) -> void:
	if key == flag and _is_on() != _active:
		_apply(_is_on(), true)


func _on_game_loaded(_slot: String) -> void:
	_apply(_is_on(), false)
