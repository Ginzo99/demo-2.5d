class_name TitleLogo
extends Control
## Título «SAMEDAY» en pixel art: reloj con manecillas que giran a tirones, palabra con destello que
## la recorre, adornos que se abren, brillos que parpadean y un resplandor cálido por bandas.
## `play_intro()` lo monta con animación; después queda en reposo con vida.

const SHEET: Texture2D = preload("res://assets/ui/sameday_title.png")
const CLOCK: Rect2i = Rect2i(51, 0, 28, 28)
const TOP_LEFT: Rect2i = Rect2i(14, 16, 32, 7)
const TOP_RIGHT: Rect2i = Rect2i(86, 16, 32, 7)
const WORD: Rect2i = Rect2i(2, 29, 126, 23)
const BOTTOM: Rect2i = Rect2i(6, 55, 118, 13)
const SHEET_SIZE: Vector2i = Vector2i(130, 68)
## Centro de las manecillas dentro del recorte del reloj (en píxeles del arte).
const HANDS_CENTER: Vector2 = Vector2(13.0, 13.0)
const OUTLINE: Color = Color("3a2210")

@export_range(1, 8) var pixel_scale: int = 4
## Relleno extra bajo el logo (px): sube el conjunto para que la palabra quede a la altura del centro de los botones.
@export var bottom_pad: float = 60.0
@export var tick_time: float = 0.16
@export var shine_period: float = 4.5
@export var glow_color: Color = Color("ffb84a")

var _clock: TextureRect
var _hands: _Hands
var _top_left: TextureRect
var _top_right: TextureRect
var _word: TextureRect
var _bottom: TextureRect
var _sparkles: Array[Control] = []
var _shine: ShaderMaterial
var _time: float = 0.0
var _shown: bool = false
var _idle: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	custom_minimum_size = Vector2(SHEET_SIZE) * float(pixel_scale) + Vector2(0.0, bottom_pad)
	size = custom_minimum_size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_top_left = _part(TOP_LEFT)
	_top_right = _part(TOP_RIGHT)
	_bottom = _part(BOTTOM)
	_word = _part(WORD)
	_clock = _part(CLOCK)
	_hands = _Hands.new(pixel_scale, HANDS_CENTER, OUTLINE)
	_hands.size = _clock.size
	_clock.add_child(_hands)
	_shine = ShaderMaterial.new()
	_shine.shader = _make_shine_shader()
	_word.material = _shine
	for i: int in 7:
		var star: Control = _make_sparkle()
		star.modulate.a = 0.0
		add_child(star)
		_sparkles.append(star)
	for node: Control in _parts():
		node.modulate.a = 0.0


func _parts() -> Array[Control]:
	return [_top_left, _top_right, _bottom, _word, _clock]


## Recorta una zona de la hoja a su propia textura (los píxeles no se mezclan al animarla).
func _part(region: Rect2i) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = ImageTexture.create_from_image(SHEET.get_image().get_region(region))
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = Vector2(region.size) * float(pixel_scale)
	rect.position = Vector2(region.position) * float(pixel_scale)
	rect.pivot_offset = rect.size * 0.5
	add_child(rect)
	return rect


func _make_shine_shader() -> Shader:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float sweep = -1.0;
uniform float band = 0.07;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float d = abs((UV.x + UV.y * 0.4) - sweep);
	float hit = step(d, band) * step(0.55, lum);
	float core = step(d, band * 0.4) * step(0.55, lum);
	c.rgb = mix(c.rgb, vec3(1.0, 0.98, 0.9), hit * 0.55 + core * 0.35);
	COLOR = c;
}
"""
	return shader


func _make_sparkle() -> Control:
	var holder: Control = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cell: float = float(pixel_scale)
	for offset: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var block: ColorRect = ColorRect.new()
		block.color = Color("fff3c4") if offset == Vector2.ZERO else Color("ffd36a")
		block.size = Vector2(cell, cell)
		block.position = offset * cell
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(block)
	return holder


## Monta el título: el reloj cae, la palabra aterriza con rebote y los adornos se abren.
func play_intro() -> void:
	if _shown:
		return
	_shown = true
	var cell: float = float(pixel_scale)
	var word_home: Vector2 = _word.position
	var clock_home: Vector2 = _clock.position
	_word.position = word_home + Vector2(0.0, -cell * 18.0)
	_clock.position = clock_home + Vector2(0.0, -cell * 22.0)
	_clock.scale = Vector2(0.4, 0.4)
	_top_left.scale = Vector2(0.0, 1.0)
	_top_right.scale = Vector2(0.0, 1.0)
	_bottom.scale = Vector2(0.0, 1.0)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_word, "modulate:a", 1.0, 0.12)
	tween.tween_method(_snap_y.bind(_word, word_home.y - cell * 18.0, word_home.y), 0.0, 1.0, 0.5) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_clock, "modulate:a", 1.0, 0.1).set_delay(0.35)
	tween.tween_method(_snap_y.bind(_clock, clock_home.y - cell * 22.0, clock_home.y), 0.0, 1.0, 0.45) \
			.set_delay(0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_clock, "scale", Vector2.ONE, 0.3).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for node: TextureRect in [_top_left, _top_right]:
		tween.tween_property(node, "modulate:a", 1.0, 0.05).set_delay(0.8)
		tween.tween_property(node, "scale", Vector2.ONE, 0.3).set_delay(0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_bottom, "modulate:a", 1.0, 0.05).set_delay(0.95)
	tween.tween_property(_bottom, "scale", Vector2.ONE, 0.4).set_delay(0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Destello al aterrizar la palabra.
	tween.chain().tween_callback(_flash_word)


func _snap_y(t: float, node: Control, from_y: float, to_y: float) -> void:
	node.position.y = roundf(lerpf(from_y, to_y, t) / float(pixel_scale)) * float(pixel_scale)


func _flash_word() -> void:
	_idle = true
	_time = shine_period - 0.6 # El destello recorre la palabra nada más montarse.


func _process(delta: float) -> void:
	_time += delta
	if not _shown:
		return
	var cell: float = float(pixel_scale)
	# La palabra «respira»: sube y baja un píxel, a saltos.
	if _idle:
		_word.position.y = (float(WORD.position.y) * cell) + (-cell if fposmod(_time, 2.4) > 1.2 else 0.0)
	# Destello que cruza la palabra y se repite.
	var phase: float = fposmod(_time, shine_period) / 0.9
	_shine.set_shader_parameter(&"sweep", -0.3 + phase * 1.6 if phase < 1.0 else -2.0)
	_hands.advance(_time, tick_time)
	for i: int in _sparkles.size():
		_twinkle(_sparkles[i], i)
	queue_redraw()


## Cada brillo aparece en un punto del borde de la palabra, parpadea y se mueve.
func _twinkle(star: Control, index: int) -> void:
	var cycle: float = 1.6 + float(index) * 0.23
	var local: float = fposmod(_time + float(index) * 0.7, cycle)
	var step: int = int((_time + float(index) * 0.7) / cycle)
	if local < 0.05 or star.get_meta(&"step", -1) != step:
		star.set_meta(&"step", step)
		var seed_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		seed_rng.seed = hash(Vector2i(index, step))
		var cell: float = float(pixel_scale)
		star.position = Vector2(roundf(seed_rng.randf_range(8.0, 122.0)), roundf(seed_rng.randf_range(31.0, 50.0))) * cell
	var shown: bool = local < 0.45
	star.modulate.a = 1.0 if shown and local > 0.1 else 0.0
	star.scale = Vector2.ONE if local < 0.27 else Vector2(0.5, 0.5)


## Resplandor cálido por bandas detrás de la palabra (cada banda es un óvalo de píxeles).
func _draw() -> void:
	if not _shown:
		return
	var cell: float = float(pixel_scale)
	var center: Vector2 = Vector2(WORD.position + WORD.size / 2) * cell
	var pulse: float = 0.5 + 0.5 * sin(_time * 1.3)
	# Sombra de mesa: óvalo oscuro por bandas bajo el título para asentarlo sobre el escritorio.
	for band: int in 3:
		var shadow_x: float = (66.0 - band * 6.0) * cell
		var shadow_rows: int = int((20.0 - band * 3.0))
		for row: int in range(-shadow_rows, shadow_rows + 1):
			var half_width: float = shadow_x * sqrt(maxf(1.0 - pow(float(row) / float(shadow_rows + 1), 2.0), 0.0))
			draw_rect(Rect2(roundf((center.x - half_width) / cell) * cell, center.y + (row + 4) * cell, roundf(half_width * 2.0 / cell) * cell, cell), Color(0.09, 0.03, 0.0, 0.11))
	for band: int in 5:
		var radius_x: float = (78.0 - band * 11.0 + pulse * 4.0) * cell
		var radius_y: float = (26.0 - band * 4.0 + pulse * 1.5) * cell
		var rows: int = int(radius_y / cell)
		var color: Color = Color(glow_color, 0.035 + 0.01 * pulse)
		for row: int in range(-rows, rows + 1):
			var half: float = radius_x * sqrt(maxf(1.0 - pow(float(row) / float(rows + 1), 2.0), 0.0))
			draw_rect(Rect2(roundf((center.x - half) / cell) * cell, center.y + row * cell, roundf(half * 2.0 / cell) * cell, cell), color)


## Manecillas del reloj: se dibujan con bloques del tamaño del píxel y giran a tirones.
class _Hands extends Control:
	var cell: float
	var center: Vector2
	var color: Color
	var minute_angle: float = 0.0
	var hour_angle: float = 0.0
	var _last_tick: int = -1

	func _init(pixel: int, hands_center: Vector2, hand_color: Color) -> void:
		cell = float(pixel)
		center = hands_center
		color = hand_color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## El minutero salta 30° cada `tick_time`; la manecilla de las horas 2,5° por salto.
	func advance(time: float, tick_time: float) -> void:
		var tick: int = int(time / tick_time)
		if tick == _last_tick:
			return
		_last_tick = tick
		minute_angle = deg_to_rad(float(tick % 12) * 30.0)
		hour_angle = deg_to_rad(float(tick % 144) * 2.5 + 300.0)
		queue_redraw()

	func _draw() -> void:
		_hand(hour_angle, 6.0)
		_hand(minute_angle, 9.0)
		draw_rect(Rect2((center - Vector2(0.5, 0.5)).round() * cell, Vector2(cell * 2.0, cell * 2.0)), color)

	func _hand(angle: float, length: float) -> void:
		var steps: int = int(length)
		for i: int in range(1, steps + 1):
			var point: Vector2 = center + Vector2(sin(angle), -cos(angle)) * float(i)
			draw_rect(Rect2(point.round() * cell, Vector2(cell, cell)), color)
