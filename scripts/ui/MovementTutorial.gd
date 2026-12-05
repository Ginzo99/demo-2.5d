class_name MovementTutorial
extends CanvasLayer
## Guía en pantalla: teclas W A S D que se iluminan al pulsarlas y una barra de progreso
## que se llena al caminar. Al completarse muestra el aviso de interacción y se oculta.
## Llama a start() (p. ej. al terminar WakeUpSequence). Se guarda en `done_flag`.

signal completed

const KEY_ACTIONS: Dictionary[String, StringName] = {
	"W": &"move_up", "A": &"move_left", "S": &"move_down", "D": &"move_right",
}

@export var player: PlayerController
@export var done_flag: String = "tutorial_move_done"
## Metros que hay que caminar para completar la guía.
@export var required_distance: float = 3.0
@export var title_text: String = "Muévete"
@export var subtitle_text: String = "o usa las flechas"
@export var interact_hint_text: String = "Interactúa con lo que tengas cerca"
@export var interact_hint_time: float = 6.0

@export_group("Estilo")
@export var key_color: Color = Color(0.95, 0.92, 0.84)
@export var key_shadow: Color = Color(0.55, 0.47, 0.42)
@export var accent: Color = Color(1.0, 0.78, 0.42)
@export var text_color: Color = Color(0.95, 0.92, 0.84)

var _root: Control
var _card: PanelContainer
var _keys: Dictionary[String, Panel] = {}
var _key_labels: Dictionary[String, Label] = {}
var _key_used: Dictionary[String, bool] = {}
var _bar_fill: ColorRect
var _bar_back: ColorRect
var _title: Label
var _hint_card: PanelContainer
var _active: bool = false
var _distance: float = 0.0
var _last_pos: Vector3
var _t: float = 0.0
var _card_base_y: float = 0.0
var _card_holder: CenterContainer
var _hint_holder: CenterContainer


func _ready() -> void:
	layer = 95
	_build()
	_root.hide()
	set_process(false)


func start() -> void:
	if not done_flag.is_empty() and SaveManager.get_flag(done_flag, false) == true:
		return
	if player == null:
		player = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
	if player == null:
		return
	_active = true
	_distance = 0.0
	_last_pos = player.global_position
	_root.show()
	_hint_card.hide()
	_card.show()
	_card.modulate.a = 0.0
	_card_holder.position.y = _card_base_y + 30.0
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.5)
	tw.tween_property(_card_holder, "position:y", _card_base_y, 0.6)
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	if not _active:
		return
	# Flotación suave de la tarjeta.
	_card_holder.position.y = lerpf(_card_holder.position.y, _card_base_y + sin(_t * 2.0) * 3.0, 1.0 - exp(-8.0 * delta))
	for k: String in KEY_ACTIONS:
		var down: bool = Input.is_action_pressed(KEY_ACTIONS[k])
		_style_key(k, down)
		if down:
			_key_used[k] = true
	if player != null and is_instance_valid(player) and player.can_move:
		var p: Vector3 = player.global_position
		var step: float = Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length()
		if step < 1.0:
			_distance += step
		_last_pos = p
	var ratio: float = clampf(_distance / maxf(required_distance, 0.01), 0.0, 1.0)
	_bar_fill.size.x = lerpf(_bar_fill.size.x, _bar_back.size.x * ratio, 1.0 - exp(-10.0 * delta))
	if ratio >= 1.0:
		_complete()


func _complete() -> void:
	_active = false
	if not done_flag.is_empty():
		SaveManager.set_flag(done_flag, true)
	_title.text = "¡Bien!"
	for k: String in _keys:
		_style_key(k, true)
	var tw: Tween = create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(_card, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_card.hide)
	tw.tween_callback(_show_interact_hint)
	completed.emit()


func _show_interact_hint() -> void:
	_hint_card.show()
	_hint_card.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_hint_card, "modulate:a", 1.0, 0.4)
	tw.tween_interval(interact_hint_time)
	tw.tween_property(_hint_card, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		_root.hide()
		set_process(false))


func _style_key(k: String, down: bool) -> void:
	var key: Panel = _keys[k]
	var sb: StyleBoxFlat = key.get_theme_stylebox(&"panel") as StyleBoxFlat
	var used: bool = _key_used.get(k, false)
	sb.bg_color = accent if down else (key_color if not used else key_color.lerp(accent, 0.35))
	sb.border_width_bottom = 2 if down else 7
	_key_labels[k].position.y = 8.0 if down else 3.0


func _make_card_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.09, 0.78)
	sb.border_color = Color(1.0, 1.0, 1.0, 0.18)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 26.0
	sb.content_margin_right = 26.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 18.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 10
	return sb


func _make_key(letter: String) -> Panel:
	var key: Panel = Panel.new()
	key.custom_minimum_size = Vector2(58.0, 58.0)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = key_color
	sb.border_color = key_shadow
	sb.border_width_bottom = 7
	sb.set_corner_radius_all(8)
	key.add_theme_stylebox_override(&"panel", sb)
	var l: Label = Label.new()
	l.text = letter
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(58.0, 46.0)
	l.position = Vector2(0.0, 3.0)
	l.add_theme_font_size_override(&"font_size", 40)
	l.add_theme_color_override(&"font_color", Color(0.18, 0.14, 0.16))
	key.add_child(l)
	_keys[letter] = key
	_key_labels[letter] = l
	return key


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_card_holder = _make_holder()
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override(&"panel", _make_card_style())
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_holder.add_child(_card)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 26)
	_card.add_child(hb)

	var grid: VBoxContainer = VBoxContainer.new()
	grid.add_theme_constant_override(&"separation", 6)
	hb.add_child(grid)
	var top: HBoxContainer = HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(_make_key("W"))
	grid.add_child(top)
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override(&"separation", 6)
	for k: String in ["A", "S", "D"]:
		bottom.add_child(_make_key(k))
	grid.add_child(bottom)

	var info: VBoxContainer = VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override(&"separation", 2)
	hb.add_child(info)
	_title = Label.new()
	_title.text = title_text
	_title.add_theme_font_size_override(&"font_size", 48)
	_title.add_theme_color_override(&"font_color", accent)
	info.add_child(_title)
	var sub: Label = Label.new()
	sub.text = subtitle_text
	sub.add_theme_font_size_override(&"font_size", 26)
	sub.add_theme_color_override(&"font_color", Color(text_color, 0.7))
	info.add_child(sub)
	var bar_holder: Control = Control.new()
	bar_holder.custom_minimum_size = Vector2(190.0, 14.0)
	info.add_child(bar_holder)
	_bar_back = ColorRect.new()
	_bar_back.color = Color(1.0, 1.0, 1.0, 0.12)
	_bar_back.position = Vector2(0.0, 6.0)
	_bar_back.size = Vector2(190.0, 8.0)
	bar_holder.add_child(_bar_back)
	_bar_fill = ColorRect.new()
	_bar_fill.color = accent
	_bar_fill.position = Vector2(0.0, 6.0)
	_bar_fill.size = Vector2(0.0, 8.0)
	bar_holder.add_child(_bar_fill)

	_card_base_y = _card_holder.position.y

	_hint_holder = _make_holder()
	_hint_card = PanelContainer.new()
	_hint_card.add_theme_stylebox_override(&"panel", _make_card_style())
	_hint_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_holder.add_child(_hint_card)
	var hint_row: HBoxContainer = HBoxContainer.new()
	hint_row.add_theme_constant_override(&"separation", 14)
	_hint_card.add_child(hint_row)
	var e_key: Panel = _make_key("E")
	_keys.erase("E")
	_key_labels.erase("E")
	hint_row.add_child(e_key)
	var hint: Label = Label.new()
	hint.text = interact_hint_text
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override(&"font_size", 32)
	hint.add_theme_color_override(&"font_color", text_color)
	hint_row.add_child(hint)


## Franja inferior a todo el ancho que centra su contenido (la tarjeta).
func _make_holder() -> CenterContainer:
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	c.offset_top = -230.0
	c.offset_bottom = -50.0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)
	return c
