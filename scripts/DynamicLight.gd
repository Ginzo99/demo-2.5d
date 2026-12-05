class_name DynamicLight
extends Node
## Anima una Light3D: parpadeo suave, pulso, nubes (luna) o TV (cambios de plano y color).
## Hijo de la luz o asignada en `light`. Emite `color_changed` en modo TV (sincronizar pantalla).

signal color_changed(color: Color)

enum Mode {
	FLICKER, ## Ruido suave (bombilla, monitor).
	PULSE, ## Respiración lenta senoidal.
	CLOUDS, ## Variaciones lentas y amplias (luna tras las nubes).
	TV, ## Cortes de plano: color y brillo cambian a intervalos aleatorios.
}

@export var light: Light3D
@export var mode: Mode = Mode.FLICKER
@export var enabled: bool = true
## Variación relativa de energía (0.1 = ±10 %).
@export_range(0.0, 1.0) var amount: float = 0.08
@export var speed: float = 1.0

@export_group("TV")
@export var tv_colors: PackedColorArray = PackedColorArray([
	Color(0.45, 0.7, 1.0), Color(0.55, 0.95, 0.6), Color(1.0, 0.75, 0.5), Color(0.8, 0.6, 1.0), Color(0.6, 0.85, 1.0),
])
@export var tv_cut_min: float = 0.6
@export var tv_cut_max: float = 2.8
@export var tv_blend_speed: float = 9.0
## Material de la pantalla (voxel_screen.gdshader): su `tint` sigue el color de la luz.
@export var screen_material: ShaderMaterial
@export_range(0.0, 1.0) var screen_tint_strength: float = 0.45

var base_energy: float = 1.0
var base_color: Color = Color.WHITE

var _t: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()
var _tv_target_color: Color = Color.WHITE
var _tv_target_energy: float = 1.0
var _tv_next_cut: float = 0.0


func _ready() -> void:
	if light == null:
		light = get_parent() as Light3D
	if light == null:
		push_warning("DynamicLight: sin Light3D asignada.")
		set_process(false)
		return
	base_energy = light.light_energy
	base_color = light.light_color
	_noise.seed = randi()
	_noise.frequency = 0.9
	_t = randf() * 100.0
	_tv_target_color = base_color
	_tv_target_energy = base_energy


func _process(delta: float) -> void:
	if not enabled:
		return
	_t += delta * speed
	match mode:
		Mode.FLICKER:
			light.light_energy = base_energy * (1.0 + amount * _noise.get_noise_1d(_t * 12.0))
		Mode.PULSE:
			light.light_energy = base_energy * (1.0 + amount * sin(_t * TAU * 0.25))
		Mode.CLOUDS:
			var n: float = _noise.get_noise_1d(_t * 0.6) * 0.7 + _noise.get_noise_1d(_t * 2.1 + 40.0) * 0.3
			light.light_energy = base_energy * (1.0 + amount * n)
		Mode.TV:
			_process_tv(delta)


func set_base_energy(value: float) -> void:
	base_energy = value
	if light != null and mode != Mode.TV:
		light.light_energy = value


func _process_tv(delta: float) -> void:
	_tv_next_cut -= delta
	if _tv_next_cut <= 0.0:
		_tv_next_cut = randf_range(tv_cut_min, tv_cut_max) / maxf(speed, 0.01)
		if not tv_colors.is_empty():
			_tv_target_color = tv_colors[randi() % tv_colors.size()]
		_tv_target_energy = base_energy * randf_range(1.0 - amount, 1.0 + amount)
		color_changed.emit(_tv_target_color)
	var k: float = 1.0 - exp(-tv_blend_speed * delta)
	light.light_color = light.light_color.lerp(_tv_target_color, k)
	var shimmer: float = 1.0 + 0.04 * _noise.get_noise_1d(_t * 20.0)
	light.light_energy = lerpf(light.light_energy, _tv_target_energy * shimmer, k)
	if screen_material != null:
		screen_material.set_shader_parameter(&"tint", Color.WHITE.lerp(light.light_color, screen_tint_strength))
