class_name ComputerWindow
extends PanelContainer
## Ventana del escritorio del ordenador: barra de título arrastrable, icono, botón de cerrar
## y animaciones de apertura/cierre. El contenido se añade con set_content().

signal close_requested(window: ComputerWindow)
signal focused(window: ComputerWindow)

const TITLE_BG: Color = Color("2b2d42")
const BODY_BG: Color = Color("f3efe6")
const TITLE_TEXT: Color = Color("f3efe6")
const ACCENT: Color = Color("ffb86b")

var app_id: StringName = &""
var _title_bar: PanelContainer
var _title_label: Label
var _body: MarginContainer
var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _closing: bool = false


func setup(id: StringName, title: String, icon: Texture2D, content_size: Vector2) -> void:
	app_id = id
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = BODY_BG
	frame.set_corner_radius_all(8)
	frame.border_color = TITLE_BG
	frame.set_border_width_all(3)
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	frame.shadow_size = 14
	frame.shadow_offset = Vector2(0.0, 6.0)
	add_theme_stylebox_override(&"panel", frame)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 0)
	add_child(vb)

	_title_bar = PanelContainer.new()
	var tb: StyleBoxFlat = StyleBoxFlat.new()
	tb.bg_color = TITLE_BG
	tb.corner_radius_top_left = 6
	tb.corner_radius_top_right = 6
	tb.content_margin_left = 10.0
	tb.content_margin_right = 6.0
	tb.content_margin_top = 4.0
	tb.content_margin_bottom = 4.0
	_title_bar.add_theme_stylebox_override(&"panel", tb)
	_title_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_bar.gui_input.connect(_on_title_input)
	vb.add_child(_title_bar)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_bar.add_child(hb)
	if icon != null:
		var ic: TextureRect = TextureRect.new()
		ic.texture = icon
		ic.custom_minimum_size = Vector2(24.0, 24.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)
	_title_label = Label.new()
	_title_label.text = title
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override(&"font_size", 26)
	_title_label.add_theme_color_override(&"font_color", TITLE_TEXT)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_title_label)
	var close_btn: Button = make_button("x", Color("e85d5d"), Color.WHITE, 22)
	close_btn.custom_minimum_size = Vector2(30.0, 26.0)
	close_btn.pressed.connect(request_close)
	hb.add_child(close_btn)

	_body = MarginContainer.new()
	_body.custom_minimum_size = content_size
	vb.add_child(_body)


func set_content(content: Control) -> void:
	_body.add_child(content)


func play_open() -> void:
	reset_size()
	pivot_offset = size * 0.5
	scale = Vector2(0.9, 0.9)
	modulate.a = 0.0
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.22)
	tw.tween_property(self, "modulate:a", 1.0, 0.15)


func request_close() -> void:
	close_requested.emit(self)


func play_close_and_free() -> void:
	if _closing:
		return
	_closing = true
	pivot_offset = size * 0.5
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector2(0.92, 0.92), 0.14)
	tw.tween_property(self, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(queue_free)


func is_closing() -> bool:
	return _closing


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		focused.emit(self)


func _on_title_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_drag_offset = get_global_mouse_position() - global_position
			if mb.pressed:
				focused.emit(self)
	elif event is InputEventMouseMotion and _dragging:
		var parent_rect: Rect2 = (get_parent() as Control).get_global_rect()
		var target: Vector2 = get_global_mouse_position() - _drag_offset
		target.x = clampf(target.x, parent_rect.position.x - size.x * 0.6, parent_rect.end.x - size.x * 0.4)
		target.y = clampf(target.y, parent_rect.position.y, parent_rect.end.y - 40.0)
		global_position = target


## Botón plano con colores propios (usado por las apps).
static func make_button(text: String, bg: Color, fg: Color, font_size: int = 26) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override(&"font_size", font_size)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		b.add_theme_color_override(state, fg)
	var styles: Dictionary[StringName, Color] = {
		&"normal": bg, &"hover": bg.lightened(0.12), &"pressed": bg.darkened(0.15), &"focus": bg,
	}
	for key: StringName in styles:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = styles[key]
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 12.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		if key == &"pressed":
			sb.content_margin_top = 4.0
			sb.content_margin_bottom = 0.0
		b.add_theme_stylebox_override(key, sb)
	return b
