extends CanvasLayer
## Inventario (autoload «InventoryUI»). Se abre con I (o Y en mando) durante el juego.
## Hoja de cuaderno con dos pestañas:
## - Objetos: lo que llevas encima (con cantidad); se pueden examinar y tirar.
## - Coleccionables: álbum de 30 huecos (los que faltan salen con «?»); se pueden volver a ver
##   en primera persona, pero nunca tirar.
## También muestra avisos arriba a la derecha (notify_item), en cola.
## Pausa el juego mientras está abierto. Esc / I / B cierran.

signal opened
signal closed

enum Tab { ITEMS, COLLECTIBLES }

const INVENTORY_ACTION: StringName = &"inventory"
const LAYER: int = 105
const SLOT_SIZE: Vector2 = Vector2(64.0, 64.0)
const COLUMNS: int = 6
const ITEM_SLOTS: int = 18
const INK: Color = Color("2b2d42")
const RED_INK: Color = Color("b8432f")
const GOLD: Color = Color("c9a227")
const PAPER: Color = Color(0.976, 0.953, 0.894)
const CONFIRM_TIME_MS: int = 2500
## Medidas fijas de la columna de detalle: la hoja no cambia de tamaño al cambiar de hueco.
const DETAIL_WIDTH: float = 400.0
const NAME_FONT_SIZE: int = 40
const NAME_MIN_FONT_SIZE: int = 24
const DESC_LINES: int = 4
const ACTIONS_HEIGHT: float = 50.0

var _tab: Tab = Tab.COLLECTIBLES
var _is_open: bool = false
var _selected: ItemData = null
var _drop_confirm_until: int = 0

var _root: Control
var _dim: ColorRect
var _center: Control
var _panel: PanelContainer
var _title: Label
var _tab_items: Button
var _tab_collect: Button
var _body: Control
var _counter: Label
var _progress: ProgressBar
var _grid: GridContainer
var _detail_icon: TextureRect
var _detail_unknown: Label
var _detail_name: Label
var _detail_tag: Label
var _detail_desc: Label
var _view_button: Button
var _drop_button: Button
var _lock_label: Label
var _feedback: Label
var _anim: Tween

var _toast: PanelContainer
var _toast_icon: TextureRect
var _toast_title: Label
var _toast_sub: Label
var _toast_tween: Tween
## Avisos pendientes: [icono, título, subtítulo].
var _toast_queue: Array[Array] = []

var _style_slot: StyleBoxFlat
var _style_slot_found: StyleBoxFlat
var _style_slot_empty: StyleBoxFlat
var _style_slot_hover: StyleBoxFlat
var _style_focus: StyleBoxFlat


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_inventory_action()
	_make_styles()
	_build()
	_build_toast()
	_root.hide()
	Inventory.changed.connect(_on_inventory_changed)


## Crea la acción `inventory` (I, botón Y) si no existe.
static func ensure_inventory_action() -> void:
	if InputMap.has_action(INVENTORY_ACTION):
		return
	InputMap.add_action(INVENTORY_ACTION)
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = KEY_I
	InputMap.action_add_event(INVENTORY_ACTION, ev)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	InputMap.action_add_event(INVENTORY_ACTION, pad)


func is_open() -> bool:
	return _is_open


## Se puede abrir: hay Player libre (sin diálogo, sentado, ordenador...), sin pausa ni fundidos.
func can_open() -> bool:
	if _is_open or get_tree().paused or FadeOverlay.is_busy() or FadeOverlay.is_covering():
		return false
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	return player != null and player.can_move and not DialogueBox.is_in_cooldown()


func open(tab: Tab = _tab) -> void:
	if not can_open():
		return
	_is_open = true
	get_tree().paused = true
	_feedback.text = ""
	_hide_toast()
	_root.show()
	_set_tab(tab)
	_kill_anim()
	opened.emit()
	# Los textos con autowrap miden mal el primer frame y estirarían la hoja: se espera a que
	# se maquete, se recoloca y entonces se anima.
	_center.modulate.a = 0.0
	await get_tree().process_frame
	if not _is_open:
		return
	_recenter()
	_anim = PaperSheet.animate_in(_center, _dim)


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_drop_confirm_until = 0
	_kill_anim()
	_anim = PaperSheet.animate_out(_center, _dim)
	_anim.chain().tween_callback(_root.hide)
	get_tree().paused = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if not _is_open:
		if event.is_action_pressed(INVENTORY_ACTION) and can_open():
			get_viewport().set_input_as_handled()
			open(_tab)
		return
	if event.is_action_pressed(INVENTORY_ACTION) or event.is_action_pressed(&"ui_cancel") \
			or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()
		return
	var key: Key = (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	var step: int = 0
	if key == KEY_Q or event.is_action_pressed(&"ui_page_up"):
		step = -1
	elif key == KEY_R or event.is_action_pressed(&"ui_page_down"):
		step = 1
	if step != 0:
		get_viewport().set_input_as_handled()
		UISfx.play(&"tab")
		_set_tab(wrapi(_tab + step, 0, Tab.size()) as Tab)
		return
	if UIFocus.ensure_focus(event, get_viewport(), _first_slot()):
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _drop_confirm_until > 0 and Time.get_ticks_msec() > _drop_confirm_until:
		_drop_confirm_until = 0
		_reset_drop_button()


# ------------------------------------------------------------------ Aviso al recoger

## Aviso arriba a la derecha: icono + nombre + progreso del álbum.
func notify_item(item: ItemData) -> void:
	if item == null:
		return
	if item.is_collectible():
		_queue_toast(item.icon, "¡%s!" % tr(item.display_name), tr("INV_TOAST_COLLECTIBLE") % [
			Inventory.get_collectible_count(), Inventory.get_total_collectibles()])
	else:
		_queue_toast(item.icon, "+ %s" % tr(item.display_name), tr("INV_TOAST_ITEM"))


func _queue_toast(icon: Texture2D, title: String, sub: String) -> void:
	_toast_queue.append([icon, title, sub])
	if not _toast.visible:
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast.hide()
		return
	var entry: Array = _toast_queue.pop_front()
	_toast_icon.texture = entry[0] as Texture2D
	_toast_title.text = entry[1] as String
	_toast_sub.text = entry[2] as String
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.show()
	_toast.reset_size()
	var screen_width: float = get_viewport().get_visible_rect().size.x
	var shown_x: float = screen_width - _toast.size.x - 24.0
	_toast.position = Vector2(screen_width + 20.0, 24.0)
	_toast.rotation_degrees = 2.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "position:x", shown_x, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.parallel().tween_property(_toast, "rotation_degrees", -1.0, 0.45).set_trans(Tween.TRANS_BACK)
	_toast_tween.tween_interval(3.2)
	_toast_tween.tween_property(_toast, "position:x", screen_width + 20.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.tween_callback(_show_next_toast)


func _hide_toast() -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_queue.clear()
	_toast.hide()


# ------------------------------------------------------------------ Construcción

func _make_styles() -> void:
	_style_slot = _slot_style(Color(0.93, 0.895, 0.81), Color(INK, 0.35))
	_style_slot_found = _slot_style(Color(1.0, 0.94, 0.74), GOLD)
	_style_slot_empty = _slot_style(Color(0.93, 0.895, 0.81, 0.45), Color(INK, 0.15))
	_style_slot_hover = _slot_style(Color(1.0, 0.97, 0.88), Color(RED_INK, 0.6))
	_style_focus = StyleBoxFlat.new()
	_style_focus.draw_center = false
	_style_focus.set_border_width_all(3)
	_style_focus.border_color = RED_INK
	_style_focus.set_corner_radius_all(7)
	_style_focus.set_expand_margin_all(3.0)


func _slot_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(5.0)
	s.shadow_color = Color(0.1, 0.05, 0.0, 0.18)
	s.shadow_size = 1
	s.shadow_offset = Vector2(2.0, 2.0)
	return s


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_dim)
	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_center = center
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size = Vector2(1000.0, 0.0)
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 10)
	_panel.add_child(vbox)

	# Cabecera: título + pestañas.
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	vbox.add_child(header)
	_title = Label.new()
	_title.text = tr("INV_TITLE")
	_title.theme_type_variation = &"HeaderLabel"
	header.add_child(_title)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var group: ButtonGroup = ButtonGroup.new()
	_tab_items = _make_tab(tr("INV_TAB_ITEMS"), group)
	_tab_items.pressed.connect(_set_tab.bind(Tab.ITEMS))
	_tab_items.set_meta(&"ui_sfx", &"tab") # UISfx: pase de página en vez de «confirmar».
	header.add_child(_tab_items)
	_tab_collect = _make_tab(tr("INV_TAB_COLLECTIBLES"), group)
	_tab_collect.pressed.connect(_set_tab.bind(Tab.COLLECTIBLES))
	_tab_collect.set_meta(&"ui_sfx", &"tab")
	header.add_child(_tab_collect)

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 36)
	vbox.add_child(body)
	_body = body

	# Columna izquierda: contador + rejilla.
	var left: VBoxContainer = VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 10)
	body.add_child(left)
	var count_row: HBoxContainer = HBoxContainer.new()
	count_row.add_theme_constant_override(&"separation", 12)
	left.add_child(count_row)
	_counter = Label.new()
	_counter.add_theme_font_size_override(&"font_size", 28)
	count_row.add_child(_counter)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_progress.custom_minimum_size = Vector2(0.0, 12.0)
	var bar_bg: StyleBoxFlat = _slot_style(Color(INK, 0.1), Color(INK, 0.35))
	bar_bg.set_content_margin_all(0.0)
	bar_bg.set_corner_radius_all(4)
	var bar_fill: StyleBoxFlat = _slot_style(GOLD, Color(0.0, 0.0, 0.0, 0.0))
	bar_fill.set_border_width_all(0)
	bar_fill.set_content_margin_all(0.0)
	bar_fill.set_corner_radius_all(4)
	bar_fill.shadow_size = 0
	_progress.add_theme_stylebox_override(&"background", bar_bg)
	_progress.add_theme_stylebox_override(&"fill", bar_fill)
	count_row.add_child(_progress)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	# Mismo alto en las dos pestañas (el álbum tiene más filas que la mochila).
	var rows: int = ceili(float(maxi(ITEM_SLOTS, Inventory.get_total_collectibles())) / float(COLUMNS))
	_grid.custom_minimum_size = Vector2(
		COLUMNS * SLOT_SIZE.x + (COLUMNS - 1) * 8.0, rows * SLOT_SIZE.y + (rows - 1) * 8.0)
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	left.add_child(_grid)

	# Columna derecha: detalle del objeto seleccionado.
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size = Vector2(DETAIL_WIDTH, 0.0)
	right.size_flags_horizontal = Control.SIZE_FILL
	right.add_theme_constant_override(&"separation", 6)
	body.add_child(right)
	var icon_holder: CenterContainer = CenterContainer.new()
	right.add_child(icon_holder)
	var icon_frame: PanelContainer = PanelContainer.new()
	icon_frame.add_theme_stylebox_override(&"panel", _slot_style(Color(1.0, 0.985, 0.94), Color(INK, 0.25)))
	icon_holder.add_child(icon_frame)
	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(128.0, 128.0)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Iconos pixel-art (rejilla 2 px).
	icon_frame.add_child(_detail_icon)
	# «?» grande para los huecos vacíos (mismo tamaño que el icono).
	_detail_unknown = Label.new()
	_detail_unknown.text = "?"
	_detail_unknown.add_theme_font_size_override(&"font_size", 96)
	_detail_unknown.add_theme_color_override(&"font_color", Color(INK, 0.18))
	_detail_unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail_unknown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_icon.add_child(_detail_unknown)
	_detail_name = Label.new()
	_detail_name.add_theme_font_size_override(&"font_size", NAME_FONT_SIZE)
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_name.clip_text = true # Nunca ensancha la hoja; los nombres largos se encogen (_fit_name).
	_detail_name.custom_minimum_size = Vector2(DETAIL_WIDTH, 0.0)
	right.add_child(_detail_name)
	_detail_tag = Label.new()
	_detail_tag.add_theme_font_size_override(&"font_size", 24)
	_detail_tag.add_theme_color_override(&"font_color", RED_INK)
	_detail_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_detail_tag)
	_detail_desc = Label.new()
	_detail_desc.add_theme_font_size_override(&"font_size", 26)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_detail_desc.max_lines_visible = DESC_LINES
	_detail_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var line_h: float = _detail_desc.get_theme_font(&"font").get_height(26) + float(_detail_desc.get_theme_constant(&"line_spacing"))
	_detail_desc.custom_minimum_size = Vector2(DETAIL_WIDTH, ceilf(line_h * DESC_LINES))
	right.add_child(_detail_desc)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override(&"separation", 14)
	actions.custom_minimum_size = Vector2(DETAIL_WIDTH, ACTIONS_HEIGHT) # Reservado aunque no haya botones.
	right.add_child(actions)
	_view_button = Button.new()
	_view_button.text = tr("INV_VIEW")
	_view_button.pressed.connect(_on_view_pressed)
	actions.add_child(_view_button)
	_drop_button = Button.new()
	_drop_button.text = tr("INV_DROP")
	_drop_button.pressed.connect(_on_drop_pressed)
	actions.add_child(_drop_button)
	_lock_label = Label.new()
	_lock_label.theme_type_variation = &"HintLabel"
	_lock_label.text = tr("INV_KEEP")
	actions.add_child(_lock_label)
	_feedback = Label.new()
	_feedback.theme_type_variation = &"HintLabel"
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_feedback)

	var footer: Label = Label.new()
	footer.theme_type_variation = &"HintLabel"
	footer.text = tr("INV_FOOTER")
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(footer)

	PaperSheet.apply(_root, _panel, _dim, _title)


func _make_tab(text: String, group: ButtonGroup) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE # Q/R o el ratón: el foco queda en la rejilla.
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override(&"font_size", 26)
	return b


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.name = "Toast"
	var style: StyleBoxFlat = _slot_style(PAPER, Color(INK, 0.5))
	style.set_content_margin_all(10.0)
	style.content_margin_right = 18.0
	style.shadow_size = 4
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_offset = Vector2(4.0, 5.0)
	_toast.add_theme_stylebox_override(&"panel", style)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var toast_layer: CanvasLayer = CanvasLayer.new()
	toast_layer.name = "ToastLayer"
	toast_layer.layer = 108 # Encima del ordenador (105), debajo de la pausa (110).
	add_child(toast_layer)
	toast_layer.add_child(_toast)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	_toast.add_child(row)
	_toast_icon = TextureRect.new()
	_toast_icon.custom_minimum_size = Vector2(56.0, 56.0)
	_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toast_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_toast_icon)
	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 0)
	row.add_child(col)
	_toast_title = Label.new()
	_toast_title.add_theme_font_size_override(&"font_size", 32)
	_toast_title.add_theme_color_override(&"font_color", INK)
	col.add_child(_toast_title)
	_toast_sub = Label.new()
	_toast_sub.add_theme_font_size_override(&"font_size", 22)
	_toast_sub.add_theme_color_override(&"font_color", RED_INK)
	col.add_child(_toast_sub)
	_toast.hide()


# ------------------------------------------------------------------ Contenido

func _set_tab(tab: Tab) -> void:
	_tab = tab
	_tab_items.set_pressed_no_signal(tab == Tab.ITEMS)
	_tab_collect.set_pressed_no_signal(tab == Tab.COLLECTIBLES)
	_tab_collect.text = tr("INV_TAB_COLLECTIBLES_N") % [Inventory.get_collectible_count(), Inventory.get_total_collectibles()]
	_feedback.text = ""
	_refresh()
	_recenter_after_layout.call_deferred()


func _refresh() -> void:
	var keep_id: String = _selected.id if _selected != null else ""
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var total: int = Inventory.get_total_collectibles()
	var count: int = Inventory.get_collectible_count()
	_tab_collect.text = tr("INV_TAB_COLLECTIBLES_N") % [count, total]
	var first: Button = null
	var keep: Button = null
	if _tab == Tab.COLLECTIBLES:
		_counter.text = tr("INV_ALBUM") % [count, total]
		_progress.max_value = total
		_progress.value = count
		_progress.show()
		for n: int in range(1, total + 1):
			var data: ItemData = Inventory.database.get_collectible_by_number(n)
			var owned: bool = data != null and Inventory.has_item(data.id)
			var slot: Button = _make_slot(data if owned else null, n, 0)
			_grid.add_child(slot)
			first = slot if first == null else first
			if owned and data.id == keep_id:
				keep = slot
	else:
		var items: Array[ItemData] = Inventory.get_items()
		_counter.text = tr("INV_CARRYING") % [items.size(), tr("INV_ITEM_ONE") if items.size() == 1 else tr("INV_ITEM_MANY")]
		_progress.hide()
		for i: int in ITEM_SLOTS:
			var data: ItemData = items[i] if i < items.size() else null
			var slot: Button = _make_slot(data, 0, Inventory.get_amount(data.id) if data != null else 0)
			_grid.add_child(slot)
			if data != null:
				first = slot if first == null else first
				if data.id == keep_id:
					keep = slot
	var target: Button = keep if keep != null else first
	if target != null:
		target.grab_focus()
		_show_detail(target)
	else:
		_show_detail(null)


## Hueco de la rejilla. `number` > 0: hueco del álbum. `amount` > 1: insignia de cantidad.
func _make_slot(data: ItemData, number: int, amount: int) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = SLOT_SIZE
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var is_album: bool = number > 0
	var base: StyleBoxFlat = _style_slot_found if (data != null and is_album) else _style_slot
	if data == null and not is_album:
		base = _style_slot_empty
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override(&"normal", base)
	b.add_theme_stylebox_override(&"pressed", base)
	b.add_theme_stylebox_override(&"hover", _style_slot_hover if b.focus_mode != Control.FOCUS_NONE else base)
	b.add_theme_stylebox_override(&"hover_pressed", _style_slot_hover)
	b.add_theme_stylebox_override(&"focus", _style_focus)
	b.add_theme_stylebox_override(&"disabled", base)
	if data != null:
		b.icon = data.icon
		b.set_meta(&"item", data)
	elif is_album:
		b.text = "?"
		b.add_theme_font_size_override(&"font_size", 36)
		for c: StringName in [&"font_color", &"font_focus_color", &"font_pressed_color"]:
			b.add_theme_color_override(c, Color(INK, 0.25))
		b.add_theme_color_override(&"font_hover_color", Color(RED_INK, 0.6))
	if is_album:
		b.set_meta(&"number", number)
		b.add_child(_corner_label("%02d" % number, data != null))
	if amount > 1:
		var badge: Label = _corner_label("x%d" % amount, true)
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		b.add_child(badge)
	if b.focus_mode != Control.FOCUS_NONE:
		b.focus_entered.connect(_show_detail.bind(b))
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(_on_slot_pressed.bind(b))
	return b


func _corner_label(text: String, strong: bool) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", 18)
	l.add_theme_color_override(&"font_color", Color(INK, 0.85 if strong else 0.35))
	l.position = Vector2(4.0, 0.0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _show_detail(slot: Button) -> void:
	_drop_confirm_until = 0
	_reset_drop_button()
	_feedback.text = ""
	var data: ItemData = slot.get_meta(&"item") as ItemData if slot != null and slot.has_meta(&"item") else null
	_selected = data
	if data == null:
		_detail_icon.texture = null
		_detail_unknown.visible = slot != null and slot.has_meta(&"number")
		_view_button.hide()
		_drop_button.hide()
		_lock_label.hide()
		if slot != null and slot.has_meta(&"number"):
			_detail_name.text = "???"
			_detail_tag.text = tr("INV_COLLECTIBLE_N") % int(slot.get_meta(&"number"))
			_detail_desc.text = tr("INV_NOT_FOUND")
		elif _tab == Tab.ITEMS:
			_detail_name.text = tr("INV_EMPTY")
			_detail_tag.text = ""
			_detail_desc.text = tr("INV_EMPTY_DESC")
		_fit_name()
		return
	_detail_icon.texture = data.icon
	_detail_unknown.hide()
	_detail_name.text = tr(data.display_name)
	_fit_name()
	_detail_tag.text = (tr("INV_COLLECTIBLE_N") % data.number) if data.is_collectible() else tr("INV_ITEM_TAG")
	_detail_desc.text = tr(data.description)
	_view_button.visible = data.pov_image != null or not data.get_view_lines().is_empty()
	_drop_button.visible = data.is_droppable()
	_lock_label.visible = not data.is_droppable()
	_lock_label.text = tr("INV_KEEP") if data.is_collectible() else tr("INV_CANT_DROP")
	# Pequeño «salto» del icono al cambiar de objeto.
	_detail_icon.pivot_offset = _detail_icon.size * 0.5
	_detail_icon.scale = Vector2(0.85, 0.85)
	_detail_icon.rotation_degrees = -4.0
	var tw: Tween = _detail_icon.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_detail_icon, "scale", Vector2.ONE, 0.3)
	tw.tween_property(_detail_icon, "rotation_degrees", 0.0, 0.35)


## Encoge la fuente del nombre hasta que cabe en la columna (sin cambiar el tamaño de la hoja).
func _fit_name() -> void:
	var font: Font = _detail_name.get_theme_font(&"font")
	var fs: int = NAME_FONT_SIZE
	while fs > NAME_MIN_FONT_SIZE and font.get_string_size(_detail_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > DETAIL_WIDTH:
		fs -= 2
	_detail_name.add_theme_font_size_override(&"font_size", fs)
	# Alto fijo de una línea al tamaño máximo: el resto de la columna no se mueve.
	_detail_name.custom_minimum_size.y = font.get_height(NAME_FONT_SIZE)


func _on_slot_pressed(slot: Button) -> void:
	if slot.has_meta(&"item") and _view_button.visible:
		_on_view_pressed()


func _first_slot() -> Control:
	for c: Node in _grid.get_children():
		var b: Button = c as Button
		if b != null and b.focus_mode != Control.FOCUS_NONE:
			return b
	return null


# ------------------------------------------------------------------ Acciones

## Cierra el inventario y muestra el objeto en primera persona con sus líneas de «ver».
func _on_view_pressed() -> void:
	var data: ItemData = _selected
	if data == null:
		return
	close()
	await get_tree().process_frame
	var host: Node = get_tree().current_scene
	if host == null:
		return
	if data.pov_image != null:
		ItemViewer.present(host, data, data.get_view_lines(), false)
		return
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null:
		box.start_dialogue(DialogueBox.build_lines(data.get_view_lines(), data.speaker))


## Tirar (solo objetos normales): la primera pulsación pide confirmación.
func _on_drop_pressed() -> void:
	var data: ItemData = _selected
	if data == null or not Inventory.can_remove(data.id):
		_feedback.text = tr("INV_CANT_DROP_MSG")
		return
	if _drop_confirm_until == 0:
		_drop_confirm_until = Time.get_ticks_msec() + CONFIRM_TIME_MS
		_drop_button.text = tr("INV_DROP_CONFIRM")
		for c: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
			_drop_button.add_theme_color_override(c, RED_INK)
		return
	_drop_confirm_until = 0
	_reset_drop_button()
	if Inventory.remove_item(data.id):
		_feedback.text = tr("INV_DROPPED") % tr(data.display_name)


func _reset_drop_button() -> void:
	_drop_button.text = tr("INV_DROP")
	for c: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		_drop_button.remove_theme_color_override(c)


func _on_inventory_changed() -> void:
	if _is_open:
		_set_tab(_tab)


## Devuelve la hoja a pantalla completa centrada (el CenterContainer no encoge solo).
func _recenter() -> void:
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.rotation_degrees = 0.0


func _recenter_after_layout() -> void:
	await get_tree().process_frame
	if _is_open and (_anim == null or not _anim.is_valid() or not _anim.is_running()):
		_recenter()


func _kill_anim() -> void:
	if _anim != null and _anim.is_valid():
		_anim.kill()
