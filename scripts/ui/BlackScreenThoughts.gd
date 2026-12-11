class_name BlackScreenThoughts
extends CanvasLayer
## Pensamientos sobre la pantalla en negro (por encima de FadeOverlay).
## Cada línea aparece en un cuadro centrado con efecto máquina de escribir;
## Espacio / Enter / clic avanza (o se avanza solo tras `auto_advance` segundos).

signal finished

@export var frame_texture: Texture2D
@export var font_size: int = 38
@export var text_color: Color = Color(0.93, 0.9, 0.84)
@export var chars_per_second: float = 26.0
@export var fade_time: float = 0.45
## Pausa en negro entre cuadros.
@export var gap_time: float = 0.35
## 0 = esperar siempre a que el jugador pulse.
@export var auto_advance: float = 0.0
@export var box_width: float = 620.0
@export_group("Audio")
## Tecleo suave de los pensamientos (más grave y bajo que el de los diálogos: es la voz interior).
@export var typing_sfx: AudioStream = preload("res://assets/audio/sfx/dialogue_blip.ogg")
@export var typing_sfx_every: int = 2
@export var typing_db: float = -11.0
@export var typing_pitch: float = 0.72
## Al pasar de cuadro.
@export var advance_sfx: AudioStream = preload("res://assets/audio/sfx/thought_advance.ogg")
@export var advance_db: float = -9.0

var _root: Control
var _panel: PanelContainer
var _label: Label
var _hint: Label
var _lines: PackedStringArray = PackedStringArray()
var _index: int = -1
var _typing: bool = false
var _waiting: bool = false
var _visible_f: float = 0.0
var _wait_time: float = 0.0
var _tween: Tween
var _last_blip: int = 0


func _ready() -> void:
	layer = 210 # Por encima de FadeOverlay (200).
	process_mode = Node.PROCESS_MODE_ALWAYS
	Interactable.ensure_interact_action()
	_build()
	_root.hide()
	set_process(false)


func is_playing() -> bool:
	return _index >= 0


func play(lines: PackedStringArray) -> void:
	_lines = PackedStringArray()
	for key: String in lines:
		_lines.append(tr(key))
	if _lines.is_empty():
		finished.emit.call_deferred()
		return
	_root.show()
	set_process(true)
	_show_line(0)


func _process(delta: float) -> void:
	if _typing:
		var fast: bool = Input.is_action_pressed(Interactable.ADVANCE_ACTION)
		_visible_f += chars_per_second * (3.0 if fast else 1.0) * delta
		_label.visible_characters = mini(int(_visible_f), _label.text.length())
		_blip(_label.visible_characters)
		if _label.visible_characters >= _label.text.length():
			_finish_typing()
	elif _waiting and auto_advance > 0.0:
		_wait_time += delta
		if _wait_time >= auto_advance:
			_advance()


func _input(event: InputEvent) -> void:
	if _index < 0:
		return
	var pressed: bool = (event.is_action_pressed(Interactable.ADVANCE_ACTION) and not event.is_echo()) \
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_typing()
	elif _waiting:
		_advance()


func _show_line(i: int) -> void:
	_index = i
	_label.text = _lines[i]
	_label.visible_characters = 0
	_visible_f = 0.0
	_last_blip = 0
	_hint.modulate.a = 0.0
	_waiting = false
	_kill()
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.96, 0.96)
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_panel, "modulate:a", 1.0, fade_time)
	_tween.tween_property(_panel, "scale", Vector2.ONE, fade_time)
	_tween.chain().tween_callback(func() -> void: _typing = true)


## Un «tic» cada `typing_sfx_every` letras nuevas (sin contar espacios).
func _blip(shown: int) -> void:
	if typing_sfx == null or typing_sfx_every <= 0 or shown <= _last_blip:
		return
	var ch: String = _label.text.substr(shown - 1, 1)
	_last_blip = shown
	if ch.strip_edges().is_empty() or shown % typing_sfx_every != 0:
		return
	AudioManager.play_sfx(typing_sfx, typing_db, typing_pitch, 0.05)


func _finish_typing() -> void:
	_typing = false
	_label.visible_characters = -1
	_waiting = true
	_wait_time = 0.0
	var tw: Tween = create_tween().set_loops()
	tw.bind_node(_hint)
	tw.tween_property(_hint, "modulate:a", 0.9, 0.5)
	tw.tween_property(_hint, "modulate:a", 0.25, 0.5)
	_hint.set_meta(&"tween", tw)


func _advance() -> void:
	if advance_sfx != null:
		AudioManager.play_sfx(advance_sfx, advance_db, 1.0, 0.04)
	_waiting = false
	var tw_hint: Variant = _hint.get_meta(&"tween", null)
	if tw_hint is Tween and (tw_hint as Tween).is_valid():
		(tw_hint as Tween).kill()
	_kill()
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate:a", 0.0, fade_time * 0.8).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(gap_time)
	if _index + 1 < _lines.size():
		_tween.tween_callback(_show_line.bind(_index + 1))
	else:
		_tween.tween_callback(_end)


func _end() -> void:
	_index = -1
	_root.hide()
	set_process(false)
	finished.emit()


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(box_width, 0.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.resized.connect(func() -> void: _panel.pivot_offset = _panel.size * 0.5)
	if frame_texture != null:
		var sb: StyleBoxTexture = StyleBoxTexture.new()
		sb.texture = frame_texture
		sb.set_texture_margin_all(12.0)
		sb.content_margin_left = 36.0
		sb.content_margin_right = 36.0
		sb.content_margin_top = 24.0
		sb.content_margin_bottom = 20.0
		_panel.add_theme_stylebox_override(&"panel", sb)
	else:
		var flat: StyleBoxFlat = StyleBoxFlat.new()
		flat.bg_color = Color(0.06, 0.06, 0.09, 0.92)
		flat.border_color = Color(0.93, 0.9, 0.84, 0.6)
		flat.set_border_width_all(3)
		flat.set_content_margin_all(28.0)
		_panel.add_theme_stylebox_override(&"panel", flat)
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 6)
	_panel.add_child(vbox)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override(&"font_size", font_size)
	_label.add_theme_color_override(&"font_color", text_color)
	vbox.add_child(_label)

	_hint = Label.new()
	_hint.text = tr("UI_HINT_SPACE")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override(&"font_size", 24)
	_hint.add_theme_color_override(&"font_color", Color(1.0, 0.82, 0.5))
	vbox.add_child(_hint)
