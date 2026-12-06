class_name SpriteIdle
extends Sprite3D
## Movimiento leve de un PNJ de sprite fijo: respiración (estirado desde los pies), balanceo
## lateral suave y, si `drowsy`, cabeceos lentos de sueño. Cada instancia usa una fase aleatoria.

@export_group("Respiración")
@export var breath_amount: float = 0.012
@export var breath_speed: float = 1.7
@export_group("Balanceo")
@export var sway_degrees: float = 0.9
@export var sway_speed: float = 0.7
@export_group("Sueño")
@export var drowsy: bool = false
@export var nod_degrees: float = 3.0

var _base_y: float = 0.0
var _half_height: float = 0.0
var _phase: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	_base_y = position.y
	_phase = randf() * TAU
	if texture != null:
		_half_height = float(texture.get_height()) * pixel_size * 0.5


func _process(delta: float) -> void:
	_clock += delta
	var t: float = _clock + _phase
	var breath: float = sin(t * breath_speed) * breath_amount
	if drowsy:
		breath *= 2.2
	scale = Vector3(1.0 - breath * 0.35, 1.0 + breath, 1.0)
	position.y = _base_y + breath * _half_height
	var tilt: float = sin(t * sway_speed) * sway_degrees
	if drowsy:
		tilt += (sin(t * 0.45) * 0.5 + 0.5) * nod_degrees
	rotation.z = deg_to_rad(tilt)
