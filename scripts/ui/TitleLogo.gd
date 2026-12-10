class_name TitleLogo
extends Control
## Título «SAMEDAY» en pixel art (logo nuevo, ver tools/build_title_v2.py).
## Piezas: reloj (con manecillas dibujadas por código), flecha izquierda, flecha derecha, palabra y arco.
## `play_intro()` lo monta: la palabra cae con rebote, el reloj aterriza, las flechas vuelan hacia su sitio y
## el arco se dibuja de arriba abajo. Después queda en reposo con vida: el bucle se «rebobina» cada pocos
## segundos (las manecillas giran hacia atrás, un destello recorre flecha → reloj → flecha → arco → palabra),
## todo a saltos de píxel.

const TEX_CLOCK: Texture2D = preload("res://assets/ui/title/clock.png")
const TEX_ARROW_L: Texture2D = preload("res://assets/ui/title/arrow_l.png")
const TEX_ARROW_R: Texture2D = preload("res://assets/ui/title/arrow_r.png")
const TEX_WORD: Texture2D = preload("res://assets/ui/title/word.png")
const TEX_ARC: Texture2D = preload("res://assets/ui/title/arc.png")
## Posición de cada pieza dentro del logo completo (en píxeles del arte).
const POS_CLOCK: Vector2i = Vector2i(51, 0)
const POS_ARROW_L: Vector2i = Vector2i(33, 11)
const POS_ARROW_R: Vector2i = Vector2i(76, 10)
const POS_WORD: Vector2i = Vector2i(0, 28)
const POS_ARC: Vector2i = Vector2i(34, 50)
const SHEET_SIZE: Vector2i = Vector2i(126, 70)
## Segundos del ciclo de reposo y momento (dentro del ciclo) en que cada pieza recibe el destello.
const CYCLE: float = 6.0
const REWIND_START: float = 0.2
const REWIND_STEP: float = 0.075
const FLASH_AT: Dictionary = {&"arrow_l": 0.15, &"clock": 0.45, &"arrow_r": 0.75, &"arc": 1.05}
const SWEEP_START: float = 1.35
const SWEEP_TIME: float = 0.9

@export_range(1, 8) var pixel_scale: int = 5
## Relleno extra bajo el logo (px) para subir o bajar el conjunto respecto al centro de los botones.
@export var bottom_pad: float = 0.0
@export var glow_color: Color = Color("ffb84a")
## Sombra de mesa y resplandor tras el título (se apaga sobre fondos claros, como la hoja de créditos).
@export var backdrop: bool = true

var _clock: TextureRect
var _arrow_l: TextureRect
var _arrow_r: TextureRect
var _word: TextureRect
var _arc: TextureRect
var _home: Dictionary = {}
var _materials: Dictionary = {}
var _sparkles: Array[Control] = []
var _time: float = 0.0
var _shown: bool = false
var _idle: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(SHEET_SIZE) * float(pixel_scale) + Vector2(0.0, bottom_pad)
	size = custom_minimum_size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shader: Shader = _make_shader()
	_arc = _part(&"arc", TEX_ARC, POS_ARC, shader)
	_arrow_l = _part(&"arrow_l", TEX_ARROW_L, POS_ARROW_L, shader)
	_arrow_r = _part(&"arrow_r", TEX_ARROW_R, POS_ARROW_R, shader)
	_word = _part(&"word", TEX_WORD, POS_WORD, shader)
	_clock = _part(&"clock", TEX_CLOCK, POS_CLOCK, shader)
	for i: int in 7:
		var star: Control = _make_sparkle()
		star.modulate.a = 0.0
		add_child(star)
		_sparkles.append(star)
	for node: Control in _parts():
		node.modulate.a = 0.0


func _parts() -> Array[Control]:
	return [_arc, _arrow_l, _arrow_r, _word, _clock]


## Cada pieza es su propio TextureRect (los píxeles no se mezclan al animarla) con su material.
func _part(id: StringName, texture: Texture2D, pos: Vector2i, shader: Shader) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = Vector2(texture.get_size()) * float(pixel_scale)
	rect.position = Vector2(pos) * float(pixel_scale)
	rect.pivot_offset = rect.size * 0.5
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	_materials[id] = material
	_home[id] = rect.position
	add_child(rect)
	return rect


func _make_shader() -> Shader:
	var shader: Shader = Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float sweep = -2.0;
uniform float band = 0.07;
uniform float flash = 0.0;
uniform float reveal = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float d = abs((UV.x + UV.y * 0.4) - sweep);
	float hit = step(d, band) * step(0.55, lum);
	float core = step(d, band * 0.4) * step(0.55, lum);
	c.rgb = mix(c.rgb, vec3(1.0, 0.98, 0.9), hit * 0.55 + core * 0.35);
	c.rgb = mix(c.rgb, vec3(1.0, 0.96, 0.78), flash * step(0.3, lum) * 0.65);
	c.a *= step(UV.y, reveal);
	COLOR = c;
}
"""
	return shader


func _set_param(id: StringName, param: StringName, value: float) -> void:
	(_materials[id] as ShaderMaterial).set_shader_parameter(param, value)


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


## Vuelve al estado previo a la intro (para repetirla).
func reset() -> void:
	_shown = false
	_idle = false
	for node: Control in _parts():
		node.modulate.a = 0.0
		node.scale = Vector2.ONE
	for id: StringName in _home:
		_by_id(id).position = _home[id]
		_set_param(id, &"flash", 0.0)
	_set_param(&"arc", &"reveal", 1.0)
	_set_param(&"word", &"sweep", -2.0)
	for star: Control in _sparkles:
		star.modulate.a = 0.0


## Monta el título (≈2 s): palabra con rebote, reloj, flechas que vuelan y arco que se dibuja.
func play_intro() -> void:
	if _shown:
		return
	_shown = true
	_set_param(&"arc", &"reveal", 0.0)
	var cell: float = float(pixel_scale)
	var word_home: Vector2 = _home[&"word"]
	var clock_home: Vector2 = _home[&"clock"]
	var left_home: Vector2 = _home[&"arrow_l"]
	var right_home: Vector2 = _home[&"arrow_r"]
	_word.position = word_home + Vector2(0.0, -cell * 18.0)
	_clock.position = clock_home + Vector2(0.0, -cell * 22.0)
	_clock.scale = Vector2(0.4, 0.4)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_word, "modulate:a", 1.0, 0.12)
	tween.tween_method(_snap_pos.bind(_word, word_home + Vector2(0.0, -cell * 18.0), word_home), 0.0, 1.0, 0.5) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_clock, "modulate:a", 1.0, 0.1).set_delay(0.35)
	tween.tween_method(_snap_pos.bind(_clock, clock_home + Vector2(0.0, -cell * 22.0), clock_home), 0.0, 1.0, 0.45) \
			.set_delay(0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_clock, "scale", Vector2.ONE, 0.3).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Las flechas vuelan siguiendo el bucle: la izquierda sube desde abajo, la derecha cae desde arriba.
	var left_from: Vector2 = left_home + Vector2(-cell * 3.0, cell * 9.0)
	var right_from: Vector2 = right_home + Vector2(cell * 3.0, -cell * 9.0)
	_arrow_l.position = left_from
	_arrow_r.position = right_from
	tween.tween_property(_arrow_l, "modulate:a", 1.0, 0.05).set_delay(0.8)
	tween.tween_method(_snap_pos.bind(_arrow_l, left_from, left_home), 0.0, 1.0, 0.4) \
			.set_delay(0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_arrow_r, "modulate:a", 1.0, 0.05).set_delay(0.95)
	tween.tween_method(_snap_pos.bind(_arrow_r, right_from, right_home), 0.0, 1.0, 0.4) \
			.set_delay(0.95).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# El arco se dibuja de arriba abajo por los dos lados hasta cerrarse en el centro.
	tween.tween_property(_arc, "modulate:a", 1.0, 0.05).set_delay(1.15)
	tween.tween_method(_reveal_arc, 0.0, 1.0, 0.6).set_delay(1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_callback(_start_idle)


func _snap_pos(t: float, node: Control, from: Vector2, to: Vector2) -> void:
	var cell: float = float(pixel_scale)
	node.position = from.lerp(to, t)


func _reveal_arc(t: float) -> void:
	var rows: float = float(TEX_ARC.get_height())
	_set_param(&"arc", &"reveal", t * 1.02)


func _start_idle() -> void:
	_idle = true
	_time = CYCLE - 1.2 # El primer rebobinado llega enseguida.


func _process(delta: float) -> void:
	_time += delta
	if not _shown:
		return
	if _idle:
		_animate_idle()
	queue_redraw()


func _animate_idle() -> void:
	var cell: float = float(pixel_scale)
	var phase: float = fposmod(_time, CYCLE)
	# Palabra y adornos «flotan» con un vaivén suave, a contrapié.
	_set_home_offset(_word, &"word", Vector2(0.0, sin(_time * 1.5) * cell * 0.8))
	for id: StringName in [&"clock", &"arrow_l", &"arrow_r", &"arc"]:
		_set_home_offset(_by_id(id), id, Vector2(0.0, sin(_time * 1.5 + 1.6) * cell * 0.8))
	# Destello suave que viaja por el bucle: flecha → reloj → flecha → arco → palabra.
	for id: StringName in FLASH_AT:
		var distance: float = absf(phase - float(FLASH_AT[id])) / 0.5
		_set_param(id, &"flash", smoothstep(0.0, 1.0, clampf(1.0 - distance, 0.0, 1.0)))
	var sweep_phase: float = (phase - SWEEP_START) / SWEEP_TIME
	_set_param(&"word", &"sweep", -0.3 + sweep_phase * 1.6 if sweep_phase >= 0.0 and sweep_phase < 1.0 else -2.0)
	# El reloj late: tras el rebobinado (REWIND_START) da un pequeño pulso de escala y un balanceo suave.
	var beat: float = clampf((phase - REWIND_START) / 1.3, 0.0, 1.0)
	_clock.scale = Vector2.ONE * (1.0 + 0.08 * sin(beat * PI))
	_clock.rotation = sin(beat * TAU) * 0.12 * sin(beat * PI)
	for i: int in _sparkles.size():
		_twinkle(_sparkles[i], i)


func _by_id(id: StringName) -> Control:
	match id:
		&"clock": return _clock
		&"arrow_l": return _arrow_l
		&"arrow_r": return _arrow_r
		&"arc": return _arc
	return _word


func _set_home_offset(node: Control, id: StringName, offset: Vector2) -> void:
	node.position = (_home[id] as Vector2) + offset


## Cada brillo aparece en un punto de la palabra, parpadea y se mueve.
func _twinkle(star: Control, index: int) -> void:
	var cycle: float = 1.6 + float(index) * 0.23
	var local: float = fposmod(_time + float(index) * 0.7, cycle)
	var step: int = int((_time + float(index) * 0.7) / cycle)
	if local < 0.05 or star.get_meta(&"step", -1) != step:
		star.set_meta(&"step", step)
		var seed_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		seed_rng.seed = hash(Vector2i(index, step))
		var cell: float = float(pixel_scale)
		star.position = Vector2(roundf(seed_rng.randf_range(6.0, 120.0)), roundf(seed_rng.randf_range(29.0, 47.0))) * cell
	var life: float = clampf(local / 0.6, 0.0, 1.0)
	star.modulate.a = sin(life * PI)
	star.scale = Vector2.ONE * (0.4 + 0.8 * sin(life * PI))


## Sombra de mesa bajo el título y resplandor cálido por bandas (óvalos de píxeles) detrás.
func _draw() -> void:
	if not _shown or not backdrop:
		return
	var cell: float = float(pixel_scale)
	var center: Vector2 = Vector2(POS_WORD) * cell + Vector2(63.0, 10.0) * cell
	var pulse: float = 0.5 + 0.5 * sin(_time * 1.3)
	for band: int in 3:
		var shadow_x: float = (66.0 - band * 6.0) * cell
		var shadow_rows: int = int((20.0 - band * 3.0))
		for row: int in range(-shadow_rows, shadow_rows + 1):
			var half_width: float = shadow_x * sqrt(maxf(1.0 - pow(float(row) / float(shadow_rows + 1), 2.0), 0.0))
			draw_rect(Rect2(roundf((center.x - half_width) / cell) * cell, center.y + (row + 4) * cell, roundf(half_width * 2.0 / cell) * cell, cell), Color(0.09, 0.03, 0.0, 0.11))
	for band: int in 5:
		var radius_x: float = (78.0 - band * 11.0 + pulse * 4.0) * cell
		var radius_y: float = (30.0 - band * 5.0 + pulse * 1.5) * cell
		var rows: int = int(radius_y / cell)
		var color: Color = Color(glow_color, 0.035 + 0.01 * pulse)
		for row: int in range(-rows, rows + 1):
			var half: float = radius_x * sqrt(maxf(1.0 - pow(float(row) / float(rows + 1), 2.0), 0.0))
			draw_rect(Rect2(roundf((center.x - half) / cell) * cell, center.y + row * cell, roundf(half * 2.0 / cell) * cell, cell), color)
