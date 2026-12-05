class_name MailApp
extends HBoxContainer
## Cliente de correo: bandeja de entrada a la izquierda y lector a la derecha.
## Los correos leídos se guardan en SaveManager (dialogue_state[STATE_ID]).

signal unread_changed(count: int)

const STATE_ID: String = "computer_mail"
const INK: Color = Color("2b2d42")
const INK_SOFT: Color = Color("6b6d85")
const LIST_BG: Color = Color("e6dfd0")
const ROW_SELECTED: Color = Color("ffd9a8")
const UNREAD_DOT: Color = Color("e85d5d")

## Cada correo: { id, from, address, subject, time, body }.
const DEFAULT_MAILS: Array[Dictionary] = [
	{
		"id": "mama", "character": "mama", "from": "Mamá", "address": "mama.lopez@correo.es",
		"subject": "¿Estás vivo?", "time": "21:14",
		"body": "Evan, cariño, te he llamado tres veces y no lo coges.\n\nTe he dejado la cena en la nevera, solo tienes que calentarla un par de minutos.\n\nNo te acuestes tarde, que mañana tienes clase a primera hora.\n\nUn beso,\nMamá\n\nP.D.: Y recoge esa habitación, por favor. Que hay hojas hasta en el suelo.",
	},
	{
		"id": "dani", "character": "daniel", "from": "Daniel", "address": "daniel.gamer04@correo.es",
		"subject": "mañana qué", "time": "19:52",
		"body": "tío, ¿mañana vienes o qué? te guardo sitio al fondo como siempre\n\nPOR CIERTO: la profe dijo que en el examen del viernes entra TODO el tema 5. todo. hasta lo de los sistemas de ecuaciones\n\nánimo jajaja\n\npd: me debes la revancha al tres en raya. el bot ese no cuenta",
	},
	{
		"id": "profe", "character": "profe", "from": "Prof. Martínez", "address": "c.martinez@instituto.edu",
		"subject": "Recordatorio: examen del viernes", "time": "12:30",
		"body": "Buenos días a todos:\n\nOs recuerdo que el examen del Tema 5 (ecuaciones de primer y segundo grado, y sistemas) será este viernes a segunda hora.\n\nTraed calculadora y bolígrafo azul o negro. No se podrá usar el móvil.\n\nMañana dedicaremos la clase a resolver dudas. Aprovechadla.\n\nUn saludo,\nCarmen Martínez\nDepartamento de Matemáticas",
	},
	{
		"id": "secretaria", "from": "Secretaría", "address": "secretaria@instituto.edu",
		"subject": "Horario de mañana", "time": "10:05",
		"body": "Estimadas familias y alumnado:\n\nOs recordamos que mañana las clases comienzan a las 8:15 con normalidad.\n\nLa biblioteca permanecerá abierta durante el recreo para quien quiera estudiar.\n\nAtentamente,\nSecretaría del centro",
	},
	{
		"id": "spam", "from": "PixelPlay Store", "address": "ofertas@pixelplay.shop",
		"subject": "¡OFERTAS DE OTOÑO! Hasta -80 %", "time": "08:00",
		"body": "¡Tu lista de deseados está de rebajas!\n\n> «Cozy Farm Days» ...... -60 %\n> «Neon Drift 2» .......... -75 %\n> «Dungeon of Doom IV» ... -80 %\n\nPorque te mereces un descanso. (Aunque tengas un examen el viernes.)\n\nPara darte de baja, pulsa aquí. O no.",
	},
]

var _mails: Array[Dictionary] = []
var _read: Dictionary = {}
var _rows: Array[Button] = []
var _dots: Array[Control] = []
var _selected: int = -1
var _subject: Label
var _meta: Label
var _body: RichTextLabel
var _empty: Label
var _reader: VBoxContainer
var _header: Label


func setup(mails: Array[Dictionary]) -> void:
	_mails = mails if not mails.is_empty() else DEFAULT_MAILS
	_read = SaveManager.get_dialogue_state(STATE_ID).get("read", {}) as Dictionary
	if _read == null:
		_read = {}
	_build()
	_refresh_rows()


func get_unread_count() -> int:
	return count_unread(_mails if not _mails.is_empty() else DEFAULT_MAILS)


static func count_unread(mails: Array[Dictionary]) -> int:
	var read: Variant = SaveManager.get_dialogue_state(STATE_ID).get("read", {})
	var n: int = 0
	for m: Dictionary in (mails if not mails.is_empty() else DEFAULT_MAILS):
		if not (read is Dictionary and (read as Dictionary).get(m["id"], false) == true):
			n += 1
	return n


func _build() -> void:
	add_theme_constant_override(&"separation", 0)
	# --- Lista.
	var list_panel: PanelContainer = PanelContainer.new()
	var lsb: StyleBoxFlat = StyleBoxFlat.new()
	lsb.bg_color = LIST_BG
	lsb.corner_radius_bottom_left = 6
	list_panel.add_theme_stylebox_override(&"panel", lsb)
	list_panel.custom_minimum_size = Vector2(300.0, 0.0)
	add_child(list_panel)
	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 0)
	list_panel.add_child(lvb)
	var hm: MarginContainer = _margin(14, 10, 14, 8)
	lvb.add_child(hm)
	_header = Label.new()
	_header.add_theme_font_size_override(&"font_size", 28)
	_header.add_theme_color_override(&"font_color", INK)
	hm.add_child(_header)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lvb.add_child(scroll)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override(&"separation", 2)
	scroll.add_child(rows)
	for i: int in _mails.size():
		var row: Button = _make_row(_mails[i])
		row.pressed.connect(_select.bind(i))
		rows.add_child(row)
		_rows.append(row)

	# --- Lector.
	var reader_margin: MarginContainer = _margin(24, 16, 22, 14)
	reader_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(reader_margin)
	var stack: Control = Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reader_margin.add_child(stack)
	_empty = Label.new()
	_empty.text = "Selecciona un correo para leerlo."
	_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.add_theme_font_size_override(&"font_size", 28)
	_empty.add_theme_color_override(&"font_color", INK_SOFT)
	stack.add_child(_empty)
	_reader = VBoxContainer.new()
	_reader.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reader.add_theme_constant_override(&"separation", 4)
	_reader.hide()
	stack.add_child(_reader)
	_subject = Label.new()
	_subject.add_theme_font_size_override(&"font_size", 36)
	_subject.add_theme_color_override(&"font_color", INK)
	_subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reader.add_child(_subject)
	_meta = Label.new()
	_meta.add_theme_font_size_override(&"font_size", 22)
	_meta.add_theme_color_override(&"font_color", INK_SOFT)
	_reader.add_child(_meta)
	var sep: ColorRect = ColorRect.new()
	sep.color = Color(INK, 0.18)
	sep.custom_minimum_size = Vector2(0.0, 2.0)
	_reader.add_child(sep)
	_body = RichTextLabel.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.scroll_active = true
	_body.add_theme_font_size_override(&"normal_font_size", 26)
	_body.add_theme_color_override(&"default_color", INK)
	_body.add_theme_constant_override(&"line_separation", 2)
	_reader.add_child(_body)


func _make_row(mail: Dictionary) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0.0, 62.0)
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	var m: MarginContainer = _margin(12, 6, 10, 6)
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", -2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(vb)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 8)
	vb.add_child(top)
	var dot: Panel = Panel.new()
	dot.custom_minimum_size = Vector2(10.0, 10.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dsb: StyleBoxFlat = StyleBoxFlat.new()
	dsb.bg_color = UNREAD_DOT
	dsb.set_corner_radius_all(5)
	dot.add_theme_stylebox_override(&"panel", dsb)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(dot)
	_dots.append(dot)
	var from: Label = Label.new()
	from.text = str(mail["from"])
	from.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	from.add_theme_font_size_override(&"font_size", 26)
	from.add_theme_color_override(&"font_color", INK)
	from.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(from)
	var time: Label = Label.new()
	time.text = str(mail["time"])
	time.add_theme_font_size_override(&"font_size", 20)
	time.add_theme_color_override(&"font_color", INK_SOFT)
	time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(time)
	var subj: Label = Label.new()
	subj.text = str(mail["subject"])
	subj.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subj.add_theme_font_size_override(&"font_size", 22)
	subj.add_theme_color_override(&"font_color", INK_SOFT)
	subj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subj.custom_minimum_size = Vector2(250.0, 0.0)
	vb.add_child(subj)
	return b


func _select(i: int) -> void:
	_selected = i
	var mail: Dictionary = _mails[i]
	_read[mail["id"]] = true
	SaveManager.set_dialogue_state(STATE_ID, {"read": _read})
	_empty.hide()
	_reader.show()
	_subject.text = str(mail["subject"])
	_meta.text = "De: %s  <%s>     Hoy, %s" % [mail["from"], mail["address"], mail["time"]]
	_body.text = str(mail["body"])
	_body.scroll_to_line(0)
	_reader.modulate.a = 0.0
	create_tween().tween_property(_reader, "modulate:a", 1.0, 0.18)
	_refresh_rows()


func _refresh_rows() -> void:
	var unread: int = 0
	for i: int in _rows.size():
		var is_read: bool = _read.get(_mails[i]["id"], false) == true
		if not is_read:
			unread += 1
		_dots[i].modulate.a = 0.0 if is_read else 1.0
		var bg: Color = ROW_SELECTED if i == _selected else (Color(1, 1, 1, 0.0) if is_read else Color(1, 1, 1, 0.45))
		for key: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
			var sb: StyleBoxFlat = StyleBoxFlat.new()
			sb.bg_color = bg if key != &"hover" else bg.lerp(ROW_SELECTED, 0.5)
			if key == &"hover" and i != _selected:
				sb.bg_color = Color(ROW_SELECTED, 0.55)
			_rows[i].add_theme_stylebox_override(key, sb)
	_header.text = "Bandeja de entrada (%d)" % unread if unread > 0 else "Bandeja de entrada"
	unread_changed.emit(unread)


func _margin(l: int, t: int, r: int, b: int) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override(&"margin_left", l)
	m.add_theme_constant_override(&"margin_top", t)
	m.add_theme_constant_override(&"margin_right", r)
	m.add_theme_constant_override(&"margin_bottom", b)
	return m
