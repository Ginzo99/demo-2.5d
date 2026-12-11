class_name ComputerOS
extends CanvasLayer
## Pantalla del ordenador a pantalla completa: arranque, escritorio con iconos, barra de tareas,
## ventanas arrastrables y apps (Correo, Tres en raya, documento y papelera).
## Se abre con open() (ComputerTerminal) y se cierra con Esc o el botón «Apagar».

signal opened
signal closed

const BEZEL: Color = Color("16161c")
const INK: Color = Color("2b2d42")
const CREAM: Color = Color("f3efe6")
const ACCENT: Color = Color("ffb86b")

@export var os_name: String = "PC_OS_NAME"
## Hora y fecha de la barra de tareas: de noche (prólogo) y de mañana (desde `morning_flag`).
@export var clock_text: String = "23:47"
@export var date_text: String = "PC_DATE_NIGHT"
@export var morning_clock_text: String = "07:36"
@export var morning_date_text: String = "PC_DATE_MORNING"
@export var morning_flag: String = "chapter1_started"
## De noche tras volver a casa (desde `evening_flag`): misma fecha que por la mañana.
@export var evening_clock_text: String = "22:14"
@export var evening_flag: String = "evening_mom_done"
## El reloj avanza un minuto por cada minuto real desde que se carga la escena.
@export var clock_runs: bool = true
@export var monitor_size: Vector2 = Vector2(1120.0, 640.0)
@export var boot_time: float = 1.1

@export_group("Recursos")
@export var wallpaper: Texture2D
@export var icon_mail: Texture2D
@export var icon_tictactoe: Texture2D
@export var icon_document: Texture2D
@export var icon_trash: Texture2D
@export var icon_os: Texture2D
@export var open_sfx: AudioStream = preload("res://assets/audio/sfx/pc_boot.ogg")
@export var click_sfx: AudioStream = preload("res://assets/audio/sfx/pc_click.ogg")
@export_group("Contenido")
## Vacío = correos por defecto de MailApp.
@export var mails: Array[Dictionary] = []
@export var document_title: String = "Trabajo_final_FINAL_v3.doc"
## Vacío: el trabajo está sin empezar (página en blanco con el cursor parpadeando).
@export_multiline var document_text: String = ""
@export_multiline var trash_text: String = "PC_TRASH_TEXT"

var _player: PlayerController = null
## Minuto (tiempo real) en que se cargó la escena: el reloj cuenta desde ahí.
var _start_minute: float = 0.0
var _is_open: bool = false
var _root: Control
var _monitor: PanelContainer
var _screen: Control
var _desktop: Control
var _windows_layer: Control
var _boot: Control
var _mail_badge: Label
var _taskbar_apps: HBoxContainer
var _clock: Label
var _windows: Dictionary[StringName, ComputerWindow] = {}
var _cursor_on: bool = true


func _ready() -> void:
	add_to_group(&"glitch_quiet") # Sin glitches ambientales mientras se ve.
	_start_minute = Time.get_ticks_msec() / 60000.0
	layer = 105 # Encima del diálogo (100) y debajo de la pausa (110).
	add_to_group(&"computer_os")
	_build()
	_root.hide()
	_boot.hide()


func is_open() -> bool:
	return _is_open


func open(player: PlayerController = null) -> void:
	if _is_open:
		return
	_is_open = true
	_player = player
	if _player != null:
		_player.set_can_move(false)
	_play(open_sfx)
	_root.show()
	_root.modulate.a = 0.0
	_monitor.pivot_offset = _monitor.size * 0.5
	_monitor.scale = Vector2(0.94, 0.94)
	_desktop.hide()
	_windows_layer.hide()
	_boot.show()
	_boot.modulate.a = 1.0
	_refresh_mail_badge()
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_root, "modulate:a", 1.0, 0.25)
	tw.tween_property(_monitor, "scale", Vector2.ONE, 0.35)
	tw.chain().tween_interval(boot_time)
	tw.chain().tween_callback(_show_desktop)
	opened.emit()


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_root, "modulate:a", 0.0, 0.22)
	tw.tween_property(_monitor, "scale", Vector2(0.96, 0.96), 0.22)
	tw.chain().tween_callback(_after_close)


func _after_close() -> void:
	_root.hide()
	_boot.hide()
	for id: StringName in _windows.keys():
		if is_instance_valid(_windows[id]):
			_windows[id].queue_free()
	_windows.clear()
	_rebuild_taskbar()
	if _player != null and is_instance_valid(_player):
		_player.set_can_move(true)
	closed.emit()


func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	var cancel: bool = (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")) and not event.is_echo()
	if cancel:
		get_viewport().set_input_as_handled()
		var top: ComputerWindow = _top_window()
		if top != null:
			_close_window(top)
		else:
			close()
	elif event is InputEventKey or event is InputEventJoypadButton:
		# Ninguna tecla llega al juego mientras se usa el ordenador.
		if not event.is_action(&"ui_cancel"):
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _is_open:
		return
	var blink: bool = int(Time.get_ticks_msec() / 500.0) % 2 == 0
	if blink != _cursor_on:
		_cursor_on = blink
		_clock.text = _clock_now().replace(":", ":" if blink else " ") + "   " + tr(_date_now())


func _show_desktop() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(_boot, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_boot.hide)
	_desktop.show()
	_windows_layer.show()
	_desktop.modulate.a = 0.0
	create_tween().tween_property(_desktop, "modulate:a", 1.0, 0.35)


# ------------------------------------------------------------------ Apps

func _open_app(id: StringName) -> void:
	_play(click_sfx)
	if _windows.has(id) and is_instance_valid(_windows[id]) and not _windows[id].is_closing():
		_focus_window(_windows[id])
		return
	var win: ComputerWindow = ComputerWindow.new()
	match id:
		&"mail":
			win.setup(id, tr("PC_WIN_MAIL"), icon_mail, Vector2(860.0, 430.0))
			var mail: MailApp = MailApp.new()
			mail.setup(mails)
			mail.unread_changed.connect(_on_unread_changed)
			win.set_content(mail)
		&"tictactoe":
			win.setup(id, tr("PC_WIN_TTT"), icon_tictactoe, Vector2(740.0, 372.0))
			var ttt: TicTacToeApp = TicTacToeApp.new()
			win.set_content(ttt)
			ttt.setup()
		&"document":
			win.setup(id, document_title, icon_document, Vector2(620.0, 400.0))
			win.set_content(_make_document())
		&"trash":
			win.setup(id, tr("PC_WIN_TRASH"), icon_trash, Vector2(420.0, 170.0))
			win.set_content(_make_text_panel(tr(trash_text)))
		_:
			win.queue_free()
			return
	win.close_requested.connect(_close_window)
	win.focused.connect(_focus_window)
	_windows_layer.add_child(win)
	_windows[id] = win
	win.reset_size()
	var area: Vector2 = _windows_layer.size
	var offset: Vector2 = Vector2(28.0, 22.0) * float(_windows.size() - 1)
	win.position = ((area - win.size) * 0.5 + offset).floor()
	win.play_open()
	_rebuild_taskbar()


func _close_window(win: ComputerWindow) -> void:
	_windows.erase(win.app_id)
	win.play_close_and_free()
	_rebuild_taskbar()


func _focus_window(win: ComputerWindow) -> void:
	if win.get_parent() == _windows_layer:
		_windows_layer.move_child(win, -1)


func _top_window() -> ComputerWindow:
	for i: int in range(_windows_layer.get_child_count() - 1, -1, -1):
		var w: ComputerWindow = _windows_layer.get_child(i) as ComputerWindow
		if w != null and not w.is_closing():
			return w
	return null


func _on_unread_changed(_count: int) -> void:
	_refresh_mail_badge()


func _refresh_mail_badge() -> void:
	var n: int = MailApp.count_unread(mails)
	_mail_badge.text = str(n)
	_mail_badge.get_parent().visible = n > 0


func _make_document() -> Control:
	var bg: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("d9d4c8")
	sb.set_content_margin_all(16.0)
	bg.add_theme_stylebox_override(&"panel", sb)
	var page: PanelContainer = PanelContainer.new()
	var psb: StyleBoxFlat = StyleBoxFlat.new()
	psb.bg_color = Color.WHITE
	psb.shadow_color = Color(0, 0, 0, 0.2)
	psb.shadow_size = 6
	psb.content_margin_left = 40.0
	psb.content_margin_right = 40.0
	psb.content_margin_top = 28.0
	page.add_theme_stylebox_override(&"panel", psb)
	bg.add_child(page)
	var vb: VBoxContainer = VBoxContainer.new()
	page.add_child(vb)
	var text: Label = Label.new()
	text.text = document_text
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override(&"font_size", 28)
	text.add_theme_color_override(&"font_color", INK)
	vb.add_child(text)
	var cursor: ColorRect = ColorRect.new()
	cursor.color = INK
	cursor.custom_minimum_size = Vector2(3.0, 26.0)
	cursor.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(cursor)
	var tw: Tween = cursor.create_tween().set_loops()
	tw.tween_property(cursor, "modulate:a", 0.0, 0.01).set_delay(0.5)
	tw.tween_property(cursor, "modulate:a", 1.0, 0.01).set_delay(0.5)
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)
	var footer: Label = Label.new()
	var words: int = _count_body_words()
	footer.text = tr("PC_DOC_FOOTER") % [words, tr("PC_DOC_NEVER") if words == 0 else tr("PC_DOC_HOURS_AGO")]
	footer.add_theme_font_size_override(&"font_size", 20)
	footer.add_theme_color_override(&"font_color", Color(INK, 0.55))
	vb.add_child(footer)
	return bg


## Palabras escritas tras el encabezado (título y tema no cuentan).
func _count_body_words() -> int:
	if document_text.strip_edges().is_empty():
		return 0
	var parts: PackedStringArray = document_text.split("\n\n", false, 1)
	if parts.size() < 2:
		return 0
	return parts[1].split(" ", false).size()


func _make_text_panel(text: String) -> Control:
	var m: MarginContainer = MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		m.add_theme_constant_override(side, 22)
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", 28)
	l.add_theme_color_override(&"font_color", INK)
	m.add_child(l)
	return m


func _play(stream: AudioStream) -> void:
	if stream != null:
		AudioManager.play_sfx(stream, -6.0)


# ------------------------------------------------------------------ Construcción

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.03, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_monitor = PanelContainer.new()
	var bezel: StyleBoxFlat = StyleBoxFlat.new()
	bezel.bg_color = BEZEL
	bezel.set_corner_radius_all(16)
	bezel.set_content_margin_all(14.0)
	bezel.border_color = Color("2c2c36")
	bezel.set_border_width_all(2)
	bezel.shadow_color = Color(0.3, 0.45, 1.0, 0.18)
	bezel.shadow_size = 40
	_monitor.add_theme_stylebox_override(&"panel", bezel)
	center.add_child(_monitor)

	_screen = Control.new()
	_screen.custom_minimum_size = monitor_size
	_screen.clip_contents = true
	_monitor.add_child(_screen)

	var wall: TextureRect = TextureRect.new()
	wall.texture = wallpaper
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(wall)

	_desktop = Control.new()
	_desktop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desktop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_desktop)
	_build_icons()
	_build_taskbar()

	_windows_layer = Control.new()
	_windows_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_windows_layer.offset_bottom = -44.0
	_windows_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_windows_layer)

	_build_boot()

	var hint: Label = Label.new()
	hint.text = tr("PC_HINT_CLOSE")
	hint.add_theme_font_size_override(&"font_size", 24)
	hint.add_theme_color_override(&"font_color", Color(CREAM, 0.55))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(640.0 - 170.0, 720.0 - 34.0)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(hint)


func _build_icons() -> void:
	var col: VBoxContainer = VBoxContainer.new()
	col.position = Vector2(26.0, 22.0)
	col.add_theme_constant_override(&"separation", 14)
	_desktop.add_child(col)
	col.add_child(_make_icon(tr("PC_ICON_MAIL"), icon_mail, &"mail", true))
	col.add_child(_make_icon(tr("PC_WIN_TTT"), icon_tictactoe, &"tictactoe"))
	col.add_child(_make_icon("Trabajo_final\nFINAL_v3.doc", icon_document, &"document"))
	col.add_child(_make_icon(tr("PC_WIN_TRASH"), icon_trash, &"")) # Decorativa: no se abre.


func _make_icon(label: String, tex: Texture2D, app: StringName, with_badge: bool = false) -> Control:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(124.0, 104.0)
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	var hover: StyleBoxFlat = StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.14)
	hover.border_color = Color(1, 1, 1, 0.3)
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(6)
	b.add_theme_stylebox_override(&"hover", hover)
	var pressed: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(ACCENT, 0.3)
	b.add_theme_stylebox_override(&"pressed", pressed)
	if app == &"":
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.disabled = true
		b.add_theme_stylebox_override(&"disabled", StyleBoxEmpty.new())
	else:
		b.pressed.connect(_open_app.bind(app))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override(&"separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)
	var ic: TextureRect = TextureRect.new()
	ic.texture = tex
	ic.custom_minimum_size = Vector2(56.0, 56.0)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic)
	var l: Label = Label.new()
	l.text = label
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", 20)
	l.add_theme_color_override(&"font_color", CREAM)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.add_theme_constant_override(&"line_spacing", -4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(l)
	if with_badge:
		var badge: PanelContainer = PanelContainer.new()
		var bsb: StyleBoxFlat = StyleBoxFlat.new()
		bsb.bg_color = Color("e85d5d")
		bsb.set_corner_radius_all(11)
		bsb.content_margin_left = 7.0
		bsb.content_margin_right = 7.0
		badge.add_theme_stylebox_override(&"panel", bsb)
		badge.position = Vector2(80.0, 6.0)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mail_badge = Label.new()
		_mail_badge.add_theme_font_size_override(&"font_size", 20)
		_mail_badge.add_theme_color_override(&"font_color", Color.WHITE)
		badge.add_child(_mail_badge)
		b.add_child(badge)
		var pulse: Tween = badge.create_tween().set_loops()
		pulse.tween_property(badge, "modulate", Color(1.25, 1.25, 1.25), 0.6)
		pulse.tween_property(badge, "modulate", Color.WHITE, 0.6)
	return b


func _build_taskbar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.12, 0.88)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.border_width_top = 1
	sb.content_margin_left = 10.0
	sb.content_margin_right = 14.0
	bar.add_theme_stylebox_override(&"panel", sb)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -44.0
	_desktop.add_child(bar)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 12)
	bar.add_child(hb)
	var start: Button = ComputerWindow.make_button(" " + tr(os_name), Color(ACCENT, 0.0), ACCENT, 28)
	start.icon = icon_os
	start.expand_icon = false
	start.add_theme_constant_override(&"icon_max_width", 26)
	start.tooltip_text = tr("PC_SHUTDOWN")
	start.pressed.connect(close)
	hb.add_child(start)
	var sep: ColorRect = ColorRect.new()
	sep.color = Color(1, 1, 1, 0.15)
	sep.custom_minimum_size = Vector2(2.0, 28.0)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(sep)
	_taskbar_apps = HBoxContainer.new()
	_taskbar_apps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_taskbar_apps.add_theme_constant_override(&"separation", 6)
	hb.add_child(_taskbar_apps)
	var wifi: Label = Label.new()
	wifi.text = "wifi ●"
	wifi.add_theme_font_size_override(&"font_size", 22)
	wifi.add_theme_color_override(&"font_color", Color(CREAM, 0.6))
	hb.add_child(wifi)
	_clock = Label.new()
	_clock.text = _clock_now() + "   " + tr(_date_now())
	_clock.add_theme_font_size_override(&"font_size", 26)
	_clock.add_theme_color_override(&"font_color", CREAM)
	hb.add_child(_clock)
	var off: Button = ComputerWindow.make_button(tr("PC_SHUTDOWN"), Color("e85d5d"), Color.WHITE, 24)
	off.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	off.pressed.connect(close)
	hb.add_child(off)


func _rebuild_taskbar() -> void:
	for c: Node in _taskbar_apps.get_children():
		c.queue_free()
	for id: StringName in _windows:
		var w: ComputerWindow = _windows[id]
		if not is_instance_valid(w):
			continue
		var name_map: Dictionary[StringName, String] = {
			&"mail": tr("PC_ICON_MAIL"), &"tictactoe": tr("PC_WIN_TTT"), &"document": tr("PC_ICON_DOC"), &"trash": tr("PC_WIN_TRASH"),
		}
		var b: Button = ComputerWindow.make_button(name_map.get(id, String(id)), Color(1, 1, 1, 0.1), CREAM, 22)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_focus_window.bind(w))
		_taskbar_apps.add_child(b)


func _build_boot() -> void:
	_boot = ColorRect.new()
	(_boot as ColorRect).color = Color("0d0d14")
	_boot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boot.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.add_child(_boot)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override(&"separation", 10)
	_boot.add_child(vb)
	var logo: TextureRect = TextureRect.new()
	logo.texture = icon_os
	logo.custom_minimum_size = Vector2(96.0, 96.0)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vb.add_child(logo)
	var title: Label = Label.new()
	title.text = tr(os_name)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 56)
	title.add_theme_color_override(&"font_color", ACCENT)
	vb.add_child(title)
	var bar_back: ColorRect = ColorRect.new()
	bar_back.color = Color(1, 1, 1, 0.12)
	bar_back.custom_minimum_size = Vector2(200.0, 6.0)
	vb.add_child(bar_back)
	var bar: ColorRect = ColorRect.new()
	bar.color = ACCENT
	bar.size = Vector2(0.0, 6.0)
	bar_back.add_child(bar)
	_boot.visibility_changed.connect(func() -> void:
		if _boot.visible:
			bar.size.x = 0.0
			create_tween().tween_property(bar, "size:x", 200.0, boot_time + 0.2).set_trans(Tween.TRANS_QUAD))
	vb.reset_size()
	vb.position = (monitor_size - vb.size) * 0.5


func _is_evening() -> bool:
	return not evening_flag.is_empty() and SaveManager.get_flag(evening_flag, false) == true


func _is_morning() -> bool:
	return not morning_flag.is_empty() and SaveManager.get_flag(morning_flag, false) == true


func _clock_now() -> String:
	var base: String = evening_clock_text if _is_evening() else (morning_clock_text if _is_morning() else clock_text)
	if not clock_runs:
		return base
	var parts: PackedStringArray = base.split(":")
	if parts.size() != 2:
		return base
	var minutes: int = int(parts[0]) * 60 + int(parts[1]) + int(Time.get_ticks_msec() / 60000.0 - _start_minute)
	minutes = posmod(minutes, 24 * 60)
	return "%02d:%02d" % [floori(minutes / 60.0), minutes % 60]


## Siempre el mismo viernes, vuelta tras vuelta.
func _date_now() -> String:
	return morning_date_text if _is_morning() else date_text
