class_name PaperButton
extends Button
## Botón de menú hecho con una hoja de papel arrugada.
## Reposo: inclinado y flotando. Hover/foco: se endereza, crece, se levanta y se subraya a «boli».
## Click: se arruga en una bola (cambia a `crumpled_texture`) y después emite `activated`.
## restore() la desarruga (al volver de un submenú); toss() la lanza fuera de la pantalla.
## El texto del Button se dibuja sobre el papel (puedes cambiar `text` en cualquier momento).

signal activated
signal crumple_started

@export var paper_texture: Texture2D
@export var crumpled_texture: Texture2D
## Inclinación en reposo (grados).
@export_range(-15.0, 15.0) var tilt_degrees: float = 0.0
## Desplazamiento horizontal del papel (columna «desordenada»).
@export var paper_offset: Vector2 = Vector2.ZERO
## Tamaño de la hoja respecto a su textura (para columnas con más aire).
@export_range(0.5, 1.5) var paper_scale: float = 1.0:
	set(value):
		paper_scale = value
		_layout()

@export_group("Texto")
@export var ink_color: Color = Color("2b2d42")
@export var hover_ink_color: Color = Color("b8432f")
@export var font_size: int = 44
## Margen horizontal mínimo entre el texto y el borde del papel.
@export var text_margin: float = 34.0

@export_group("Animación")
@export var hover_scale: float = 1.08
@export var bob_amount: float = 2.5
@export var bob_speed: float = 1.6
@export var hover_lift: float = 6.0

@export_group("Audio")
@export var hover_sfx: AudioStream = preload("res://assets/audio/sfx/paper_move.tres")
@export var crumple_sfx: AudioStream = preload("res://assets/audio/sfx/paper_crumple.ogg")
var _visual: Control
var _shadow: TextureRect
var _paper: TextureRect
var _label: Label
var _underline: ColorRect
var _hovered: bool = false
var _busy: bool = false
var _is_crumpled: bool = false
var _hover_w: float = 0.0
var _t: float = 0.0
var _phase: float = 0.0
var _tween: Tween
var _wiggle: Tween


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	# Suena a papel por sí mismo (hover_sfx / crumple_sfx): UISfx no le pone sus clics.
	set_meta(&"ui_sfx", &"none")
	_phase = randf() * TAU
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for s: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		add_theme_stylebox_override(s, empty)
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_disabled_color", &"font_hover_pressed_color", &"font_outline_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	_build()
	resized.connect(_layout)
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_on_unhover_source)
	focus_entered.connect(_set_hovered.bind(true))
	focus_exited.connect(_on_unhover_source)
	button_down.connect(_on_button_down)
	pressed.connect(_crumple)
	_layout()
	_visual.rotation_degrees = tilt_degrees


func _process(delta: float) -> void:
	_t += delta
	var target_w: float = 1.0 if _hovered and not _is_crumpled else 0.0
	_hover_w = lerpf(_hover_w, target_w, 1.0 - exp(-12.0 * delta))
	if not _busy:
		var bob: float = sin(_t * bob_speed + _phase) * bob_amount * (1.0 - _hover_w)
		_visual.position.y = _base_pos().y + bob - hover_lift * _hover_w
		_shadow.position = _paper.position + Vector2(5.0, 7.0) + Vector2(3.0, 6.0) * _hover_w
		_shadow.modulate.a = 0.22 + 0.1 * _hover_w
	if _label.text != text:
		_label.text = text
		_fit_label()
	_label.add_theme_color_override(&"font_color", ink_color.lerp(hover_ink_color, _hover_w))
	_underline.color = hover_ink_color
	var full: float = _label_text_width()
	_underline.size.x = full * _hover_w
	_underline.visible = _hover_w > 0.04
	_underline.position.x = _paper.position.x + (_paper.size.x - full) * 0.5


## Vuelve a estirar la bola de papel (al volver de un submenú).
func restore() -> void:
	if not _is_crumpled:
		_busy = false
		return
	_kill(_tween)
	_tween = create_tween()
	_tween.tween_property(_visual, "scale", Vector2(0.5, 0.5), 0.08).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(func() -> void:
		_set_texture(paper_texture)
		_is_crumpled = false
		_visual.scale = Vector2(0.7, 1.15))
	_tween.set_parallel(true)
	_tween.tween_property(_visual, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_visual, "rotation_degrees", tilt_degrees, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_label, "modulate:a", 1.0, 0.25).set_delay(0.12)
	_tween.tween_property(_visual, "position", _base_pos(), 0.25)
	_tween.tween_property(_visual, "modulate:a", 1.0, 0.15)
	_tween.chain().tween_callback(func() -> void: _busy = false)


## Lanza la bola de papel en arco fuera de pantalla (tras arrugarse). Devuelve el tween.
func toss(direction: float = 1.0) -> Tween:
	_busy = true
	_kill(_tween)
	var start: Vector2 = _visual.position
	var dist: float = 900.0 * direction
	_tween = create_tween().set_parallel(true)
	_tween.tween_method(func(k: float) -> void:
		var arc: float = -260.0 * 4.0 * k * (1.0 - k) + 420.0 * k * k
		_visual.position = start + Vector2(dist * k, arc), 0.0, 1.0, 0.75)
	_tween.tween_property(_visual, "rotation_degrees", _visual.rotation_degrees + 540.0 * direction, 0.75)
	_tween.tween_property(_visual, "modulate:a", 0.0, 0.25).set_delay(0.5)
	return _tween


## Entrada: la hoja cae sobre la mesa desde arriba (grande y girada) y se asienta.
func drop_in(delay: float = 0.0, duration: float = 0.55) -> Tween:
	_busy = true
	_kill(_tween)
	var base: Vector2 = _base_pos()
	_visual.position = base + Vector2(-60.0, -90.0)
	_visual.scale = Vector2.ONE * 1.6
	_visual.rotation_degrees = tilt_degrees - 28.0
	_visual.modulate.a = 0.0
	_shadow.position = _paper.position + Vector2(30.0, 40.0)
	_tween = create_tween()
	_tween.tween_interval(delay)
	_tween.set_parallel(true)
	_tween.tween_property(_visual, "modulate:a", 1.0, duration * 0.4)
	_tween.tween_property(_visual, "position", base, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(_visual, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(_visual, "rotation_degrees", tilt_degrees, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_shadow, "position", _paper.position + Vector2(5.0, 7.0), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	# Aterriza: pequeño aplastamiento y rebote.
	_tween.chain().tween_property(_visual, "scale", Vector2(1.06, 0.94), 0.07)
	_tween.chain().tween_property(_visual, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_callback(_end_drop)
	return _tween


func _end_drop() -> void:
	_busy = false
	if _hovered:
		_hovered = false
		_set_hovered(true) # Aplica el hover que llegó durante la caída (foco inicial).


func is_crumpled() -> bool:
	return _is_crumpled


# ------------------------------------------------------------------ Interno

func _on_unhover_source() -> void:
	# Sigue «hover» si aún tiene el foco o el ratón encima.
	_set_hovered(has_focus() or is_hovered())


func _set_hovered(value: bool) -> void:
	if value == _hovered:
		return
	_hovered = value
	if _busy or _is_crumpled:
		return
	_kill(_tween)
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_visual, "scale", Vector2.ONE * (hover_scale if value else 1.0), 0.22)
	if value:
		if hover_sfx != null:
			AudioManager.play_sfx(hover_sfx, -10.0, 1.0, 0.08)
		# Pequeño «meneo» de papel al rozarlo.
		_kill(_wiggle)
		_wiggle = create_tween()
		_wiggle.tween_property(_visual, "rotation_degrees", -2.5, 0.07)
		_wiggle.tween_property(_visual, "rotation_degrees", 1.5, 0.08)
		_wiggle.tween_property(_visual, "rotation_degrees", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
	else:
		_kill(_wiggle)
		_tween.tween_property(_visual, "rotation_degrees", tilt_degrees, 0.3)


func _on_button_down() -> void:
	if _busy or _is_crumpled:
		return
	_kill(_tween)
	_tween = create_tween()
	_tween.tween_property(_visual, "scale", Vector2(hover_scale * 0.95, hover_scale * 0.92), 0.06)


func _crumple() -> void:
	if _busy or _is_crumpled:
		return
	_busy = true
	crumple_started.emit()
	if crumple_sfx != null:
		AudioManager.play_sfx(crumple_sfx, -4.0, 1.0, 0.1)
	_kill(_tween)
	_kill(_wiggle)
	var base: Vector2 = _base_pos() - Vector2(0.0, hover_lift * _hover_w)
	_tween = create_tween()
	# 1. Se aprieta entre las manos.
	_tween.set_parallel(true)
	_tween.tween_property(_visual, "scale", Vector2(1.15, 0.82), 0.06).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.1)
	_tween.chain().tween_property(_visual, "scale", Vector2(0.62, 0.7), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_visual, "rotation_degrees", tilt_degrees + 14.0, 0.08)
	# 2. Ya es una bola: rebota y gira un poco.
	_tween.chain().tween_callback(func() -> void:
		_set_texture(crumpled_texture)
		_is_crumpled = true
		_visual.scale = Vector2(0.48, 0.52))
	_tween.chain().tween_property(_visual, "scale", Vector2(0.62, 0.62), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_visual, "rotation_degrees", tilt_degrees - 25.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_visual, "position:y", base.y - 16.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_property(_visual, "position:y", base.y, 0.13).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(0.06)
	_tween.chain().tween_callback(activated.emit)


func _set_texture(tex: Texture2D) -> void:
	if tex == null:
		return
	_paper.texture = tex
	_shadow.texture = tex
	_paper.size = tex.get_size() * paper_scale
	_shadow.size = tex.get_size() * paper_scale
	_paper.position = (_visual.size - _paper.size) * 0.5
	_shadow.position = _paper.position + Vector2(5.0, 7.0)


func _base_pos() -> Vector2:
	return (size - _visual.size) * 0.5 + paper_offset


func _layout() -> void:
	if _visual == null:
		return
	var paper_size: Vector2 = (paper_texture.get_size() if paper_texture != null else Vector2(240.0, 136.0)) * paper_scale
	_visual.size = paper_size
	_visual.pivot_offset = paper_size * 0.5
	if not _busy:
		_visual.position = _base_pos()
	_set_texture(crumpled_texture if _is_crumpled else paper_texture)
	_label.position = Vector2.ZERO
	_label.size = paper_size
	_underline.position.y = paper_size.y * 0.5 + font_size * 0.36
	_fit_label()


func _fit_label() -> void:
	if _label == null or paper_texture == null:
		return
	var max_w: float = (paper_texture.get_size().x - text_margin * 2.0) * paper_scale
	var fs: int = font_size
	var font: Font = _label.get_theme_font(&"font")
	while fs > 18 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
		fs -= 2
	_label.add_theme_font_size_override(&"font_size", fs)


func _label_text_width() -> float:
	var font: Font = _label.get_theme_font(&"font")
	var fs: int = _label.get_theme_font_size(&"font_size")
	return font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0


func _build() -> void:
	_visual = Control.new()
	_visual.name = "Paper"
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)
	_shadow = TextureRect.new()
	_shadow.modulate = Color(0.0, 0.0, 0.0, 0.22)
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_visual.add_child(_shadow)
	_paper = TextureRect.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_visual.add_child(_paper)
	_underline = ColorRect.new()
	_underline.size = Vector2(0.0, 3.0)
	_underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(_underline)
	_label = Label.new()
	_label.text = text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override(&"font_color", ink_color)
	_label.add_theme_font_size_override(&"font_size", font_size)
	_visual.add_child(_label)


func _kill(t: Tween) -> void:
	if t != null and t.is_valid():
		t.kill()
