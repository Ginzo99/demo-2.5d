class_name SaveSlotsMenu
extends Control
## Lista de partidas guardadas (hoja de cuaderno). Se construye sola: basta un nodo Control
## a pantalla completa con este script.
## - Modo SAVE: las 5 ranuras manuales; guardar en una ocupada pide confirmación (pulsar dos veces).
## - Modo LOAD: solo las partidas existentes (de la más reciente a la más antigua);
##   elegir una emite `slot_selected` (quien abre el menú decide cómo cargar).
## Cada partida tiene «Borrar», que también pide confirmación.

signal slot_selected(slot: String)
signal saved(slot: String)
signal deleted(slot: String)
signal closed

enum Mode { SAVE, LOAD }

const CANCEL_ACTION: StringName = &"ui_cancel"
const CONFIRM_TIME: float = 2.5
const DANGER_COLOR: Color = Color("b8432f")

@export var panel_min_width: float = 760.0

var mode: Mode = Mode.LOAD

var _dim: ColorRect
var _center: CenterContainer
var _panel: PanelContainer
var _title: Label
var _hint: Label
var _list: VBoxContainer
var _feedback: Label
var _back_button: Button
var _anim: Tween
var _closing: bool = false
## Botón pendiente de confirmar → instante (ms) en que caduca la confirmación.
var _pending: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	PaperSheet.apply(self, _panel, _dim, _title)
	hide()
	visibility_changed.connect(_on_visibility_changed)


func _process(_delta: float) -> void:
	if _pending.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	for b: Button in _pending.keys():
		if not is_instance_valid(b) or now >= int(_pending[b]):
			_pending.erase(b)
			_refresh_keep_focus()
			return


func open(open_mode: Mode) -> void:
	mode = open_mode
	_closing = false
	_kill_anim()
	_feedback.text = ""
	_title.text = "Guardar partida" if mode == Mode.SAVE else "Cargar partida"
	_hint.text = "Elige una ranura. Si ya tiene partida, pulsa dos veces para sobrescribir." \
		if mode == Mode.SAVE else "Elige la partida que quieres continuar."
	_refresh()
	show()
	_focus_first()
	# Espera a que se maqueten las filas nuevas (los textos con autowrap miden mal el primer
	# frame y estirarían la hoja) y recoloca antes de animar.
	_center.modulate.a = 0.0
	await get_tree().process_frame
	if not visible or _closing:
		return
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.rotation_degrees = 0.0
	_anim = PaperSheet.animate_in(_center, _dim)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	_pending.clear()
	_kill_anim()
	_anim = PaperSheet.animate_out(_center, _dim)
	_anim.chain().tween_callback(_finish_close)


## Número de filas con partida (en modo LOAD).
func get_slot_count() -> int:
	return SaveManager.get_saved_slots().size()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed(CANCEL_ACTION):
		get_viewport().set_input_as_handled()
		close()
		return
	UIFocus.ensure_focus(event, get_viewport(), _first_focusable())


# ------------------------------------------------------------------ Construcción

func _build() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_center = CenterContainer.new()
	_center.name = "Center"
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size = Vector2(panel_min_width, 0.0)
	_center.add_child(_panel)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 14)
	_panel.add_child(vbox)
	_title = Label.new()
	_title.theme_type_variation = &"HeaderLabel"
	vbox.add_child(_title)
	_hint = Label.new()
	_hint.theme_type_variation = &"HintLabel"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(panel_min_width - 160.0, 0.0)
	vbox.add_child(_hint)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 10)
	vbox.add_child(_list)
	_feedback = Label.new()
	_feedback.theme_type_variation = &"HintLabel"
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_feedback)
	_back_button = Button.new()
	_back_button.text = "Volver"
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_back_button.pressed.connect(close)
	vbox.add_child(_back_button)


func _refresh() -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var slots: PackedStringArray = SaveManager.MANUAL_SLOTS if mode == Mode.SAVE else SaveManager.get_saved_slots()
	var chain: Array[Control] = []
	if slots.is_empty():
		var empty: Label = Label.new()
		empty.text = "No hay partidas guardadas."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(empty)
	for slot: String in slots:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		_list.add_child(row)
		var info: Dictionary = SaveManager.get_slot_info(slot)
		var main: Button = Button.new()
		main.name = "Slot_" + slot
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main.alignment = HORIZONTAL_ALIGNMENT_LEFT
		main.text = _row_text(slot, info)
		main.set_meta(&"slot", slot)
		main.pressed.connect(_on_slot_pressed.bind(main))
		row.add_child(main)
		chain.append(main)
		var del: Button = Button.new()
		del.name = "Delete_" + slot
		del.text = "Borrar"
		del.set_meta(&"slot", slot)
		del.pressed.connect(_on_delete_pressed.bind(del))
		del.visible = info["exists"]
		row.add_child(del)
	chain.append(_back_button)
	UIFocus.link_vertical(chain)


## Rehace la lista intentando conservar el foco en la misma ranura.
func _refresh_keep_focus() -> void:
	var owner_ctrl: Control = get_viewport().gui_get_focus_owner()
	var focus_name: String = String(owner_ctrl.name) if owner_ctrl != null and is_ancestor_of(owner_ctrl) else ""
	_pending.clear()
	_refresh()
	await get_tree().process_frame
	var target: Control = _list.find_child(focus_name, true, false) as Control if not focus_name.is_empty() else null
	if target != null:
		target.grab_focus()
	else:
		_focus_first()


func _row_text(slot: String, info: Dictionary) -> String:
	var title: String = SaveManager.get_slot_title(slot)
	if not info["exists"]:
		return "%s  ·  Vacía" % title
	return "%s  ·  %s  ·  %s" % [title, SaveManager.get_scene_display_name(info["scene"] as String),
		_format_date(info["date"] as String)]


## "2026-12-05 21:30:12" → "05/12/2026 21:30".
func _format_date(raw: String) -> String:
	var parts: PackedStringArray = raw.split(" ")
	if parts.size() < 2:
		return raw
	var d: PackedStringArray = parts[0].split("-")
	if d.size() != 3:
		return raw
	return "%s/%s/%s %s" % [d[2], d[1], d[0], parts[1].substr(0, 5)]


# ------------------------------------------------------------------ Acciones

func _on_slot_pressed(button: Button) -> void:
	var slot: String = button.get_meta(&"slot") as String
	if mode == Mode.LOAD:
		slot_selected.emit(slot)
		return
	if SaveManager.has_save(slot) and not _pending.has(button):
		_ask_confirm(button, "¿Sobrescribir %s? Pulsa otra vez" % SaveManager.get_slot_title(slot))
		return
	_pending.erase(button)
	if SaveManager.save_game(slot):
		_feedback.text = "Partida guardada en %s." % SaveManager.get_slot_title(slot)
		saved.emit(slot)
	else:
		_feedback.text = "No se pudo guardar."
	_refresh_keep_focus()


func _on_delete_pressed(button: Button) -> void:
	var slot: String = button.get_meta(&"slot") as String
	if not _pending.has(button):
		_ask_confirm(button, "¿Seguro?")
		return
	_pending.erase(button)
	if SaveManager.delete_save(slot):
		_feedback.text = "%s borrada." % SaveManager.get_slot_title(slot)
		deleted.emit(slot)
	else:
		_feedback.text = "No se pudo borrar."
	_refresh_keep_focus()


## Primera pulsación: el botón cambia de texto y color; la segunda confirma.
func _ask_confirm(button: Button, text: String) -> void:
	_pending[button] = Time.get_ticks_msec() + int(CONFIRM_TIME * 1000.0)
	button.text = text
	for c: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		button.add_theme_color_override(c, DANGER_COLOR)


# ------------------------------------------------------------------ Interno

func _first_focusable() -> Control:
	for row: Node in _list.get_children():
		if row is HBoxContainer and row.get_child_count() > 0:
			return row.get_child(0) as Control
	return _back_button


func _focus_first() -> void:
	_first_focusable().grab_focus()


func _finish_close() -> void:
	_closing = false
	hide()
	closed.emit()


func _on_visibility_changed() -> void:
	if not visible and _closing:
		_closing = false
		_kill_anim()


func _kill_anim() -> void:
	if _anim != null and _anim.is_valid():
		_anim.kill()
