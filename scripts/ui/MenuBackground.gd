class_name MenuBackground
extends TextureRect
## Fondo animado del menú principal (pupitre de noche).
## Shader menu_background: flexo cálido que parpadea, ambiente nocturno, faros que barren la mesa.
## Este script: encendido del flexo al entrar, respiración lenta de cámara (zoom), paralaje
## con el ratón y motas de polvo flotando en la luz.

signal lamp_turned_on

const SHADER_PATH: String = "res://assets/shaders/menu_background.gdshader"

@export_group("Cámara")
@export var base_zoom: float = 1.06
## Amplitud de la «respiración» del zoom.
@export var zoom_breath: float = 0.012
@export var breath_period: float = 14.0
## Desplazamiento máximo (UV) siguiendo al ratón.
@export var parallax: float = 0.012
@export var parallax_smooth: float = 3.0
## Zoom inicial del intro (se acerca hasta base_zoom).
@export var intro_zoom: float = 1.16
@export var intro_duration: float = 2.4

@export_group("Flexo")
## Posición de la luz en UV del fondo (sobre el cuaderno).
@export var light_pos: Vector2 = Vector2(0.66, 0.42)
@export var light_color: Color = Color(1.0, 0.8, 0.52)
## Retraso antes de encender el flexo.
@export var lamp_delay: float = 0.35
@export var lamp_click_sfx: AudioStream = preload("res://assets/audio/sfx/lamp_click.ogg")
@export_group("Polvo")
@export var dust_amount: int = 46
@export var dust_color: Color = Color(1.0, 0.9, 0.7, 0.55)

var _mat: ShaderMaterial
var _pan: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _zoom: float = 1.0
var _dust: CPUParticles2D


func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER_PATH) as Shader
	_mat.set_shader_parameter(&"light_pos", light_pos)
	_mat.set_shader_parameter(&"light_color", light_color)
	_mat.set_shader_parameter(&"lamp_on", 0.0)
	material = _mat
	_zoom = intro_zoom
	_build_dust()
	resized.connect(_on_resized)
	_on_resized()
	_play_intro()


func _process(delta: float) -> void:
	_t += delta
	var vp: Viewport = get_viewport()
	var target: Vector2 = Vector2.ZERO
	if vp != null:
		var rect: Rect2 = vp.get_visible_rect()
		var m: Vector2 = (vp.get_mouse_position() - rect.size * 0.5) / (rect.size * 0.5)
		target = m.clamp(-Vector2.ONE, Vector2.ONE) * parallax
	_pan = _pan.lerp(target, 1.0 - exp(-parallax_smooth * delta))
	var breath: float = sin(_t * TAU / breath_period) * zoom_breath
	_mat.set_shader_parameter(&"zoom", _zoom + breath)
	_mat.set_shader_parameter(&"pan", _pan)
	if _dust != null:
		# El polvo se mueve un poco más que el fondo (está «más cerca» de la cámara).
		_dust.position = _light_screen_pos() - _pan * size * 1.6


## Fuerza el flexo encendido (por si se quiere saltar el intro).
func skip_intro() -> void:
	_zoom = base_zoom
	_mat.set_shader_parameter(&"lamp_on", 1.0)


func _play_intro() -> void:
	var cam: Tween = create_tween()
	cam.tween_property(self, "_zoom", base_zoom, intro_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Encendido de flexo: un par de parpadeos y se queda fijo.
	var lamp: Tween = create_tween()
	lamp.tween_interval(lamp_delay)
	lamp.tween_callback(_play_click)
	lamp.tween_method(_set_lamp, 0.0, 0.7, 0.06)
	lamp.tween_method(_set_lamp, 0.7, 0.1, 0.08)
	lamp.tween_interval(0.12)
	lamp.tween_method(_set_lamp, 0.1, 0.9, 0.05)
	lamp.tween_method(_set_lamp, 0.9, 0.4, 0.1)
	lamp.tween_method(_set_lamp, 0.4, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lamp.tween_callback(lamp_turned_on.emit)


func _set_lamp(value: float) -> void:
	_mat.set_shader_parameter(&"lamp_on", value)
	if _dust != null:
		_dust.modulate.a = value


func _play_click() -> void:
	if lamp_click_sfx != null:
		AudioManager.play_sfx(lamp_click_sfx, -6.0)


func _on_resized() -> void:
	if size.y > 0.0:
		_mat.set_shader_parameter(&"aspect", size.x / size.y)
	if _dust != null:
		_dust.emission_rect_extents = Vector2(size.x * 0.3, size.y * 0.32)


func _light_screen_pos() -> Vector2:
	return size * (light_pos - Vector2(0.5, 0.5)) / _zoom + size * 0.5


## Motas de polvo: cuadraditos (pixel art) que flotan y titilan dentro del cono del flexo.
func _build_dust() -> void:
	_dust = CPUParticles2D.new()
	_dust.name = "Dust"
	_dust.amount = dust_amount
	_dust.lifetime = 9.0
	_dust.preprocess = 9.0
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(500.0, 320.0)
	_dust.direction = Vector2(0.3, -1.0)
	_dust.spread = 70.0
	_dust.gravity = Vector2(0.0, -3.0)
	_dust.initial_velocity_min = 4.0
	_dust.initial_velocity_max = 14.0
	_dust.scale_amount_min = 2.0
	_dust.scale_amount_max = 4.0
	_dust.angular_velocity_min = 0.0
	_dust.angular_velocity_max = 0.0
	_dust.color = dust_color
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.25, Color(1, 1, 1, 1))
	ramp.add_point(0.75, Color(1, 1, 1, 0.8))
	_dust.color_ramp = ramp
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dust.material = add
	_dust.modulate.a = 0.0
	add_child(_dust)
