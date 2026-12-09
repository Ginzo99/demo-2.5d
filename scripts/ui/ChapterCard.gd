class_name ChapterCard
extends CanvasLayer
## Rótulo de capítulo sobre negro (por encima de FadeOverlay): «CAPÍTULO 1» y debajo el título del capítulo.
## Se crea por código: `ChapterCard.show_card(get_tree(), "CAPÍTULO 1", "Viernes otra vez")` y se espera `finished`.

signal finished

const LAYER: int = 215
const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0)
const SOFT_COLOR: Color = Color(0.82, 0.82, 0.86)

@export var title_size: int = 72
@export var subtitle_size: int = 40
@export var title_fade: float = 1.4
@export var title_hold: float = 1.6
@export var line_time: float = 0.7
## Segundos por carácter de la hora (como un reloj encendiéndose).
@export var char_time: float = 0.12
@export var subtitle_hold: float = 2.2
@export var fade_out_time: float = 1.0

var _title: Label
var _line: ColorRect
var _subtitle: Label
var _box: VBoxContainer
var _tween: Tween


## Crea el rótulo en la raíz del árbol (sobrevive a cambios de escena) y lo reproduce.
static func show_card(tree: SceneTree, title: String, subtitle: String) -> ChapterCard:
	var card: ChapterCard = ChapterCard.new()
	tree.root.add_child(card)
	card.play(title, subtitle)
	return card


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _box == null:
		_build()


func play(title: String, subtitle: String) -> void:
	if _box == null:
		_build()
	_title.text = title
	_subtitle.text = subtitle
	_subtitle.visible_characters = 0
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 1.0
	_line.custom_minimum_size.x = 0.0
	_box.modulate.a = 1.0

	_tween = create_tween()
	# 1. El título aparece despacio, asentándose (de un poco más grande a su tamaño).
	_tween.tween_property(_title, "modulate:a", 1.0, title_fade).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_method(_set_title_scale, 1.12, 1.0, title_fade).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 2. Una línea fina se abre bajo él.
	_tween.tween_property(_line, "custom_minimum_size:x", 280.0, line_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(title_hold * 0.5)
	# 3. La hora se «enciende» carácter a carácter.
	_tween.tween_property(_subtitle, "visible_characters", subtitle.length(), char_time * float(subtitle.length()))
	_tween.tween_callback(_blink_colon)
	_tween.tween_interval(subtitle_hold)
	# 4. Todo se apaga.
	_tween.tween_property(_box, "modulate:a", 0.0, fade_out_time).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_done)


func _set_title_scale(value: float) -> void:
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2(value, value)


func _blink_colon() -> void:
	var blink: Tween = create_tween().set_loops(3)
	blink.tween_property(_subtitle, "modulate:a", 0.45, 0.18)
	blink.tween_property(_subtitle, "modulate:a", 1.0, 0.18)


func _done() -> void:
	finished.emit()
	queue_free()


func _build() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override(&"separation", 18)
	center.add_child(_box)

	_title = _make_label(title_size, TEXT_COLOR)
	_box.add_child(_title)

	var line_row: CenterContainer = CenterContainer.new()
	_box.add_child(line_row)
	_line = ColorRect.new()
	_line.color = Color(1.0, 1.0, 1.0, 0.7)
	_line.custom_minimum_size = Vector2(0.0, 2.0)
	line_row.add_child(_line)

	_subtitle = _make_label(subtitle_size, SOFT_COLOR)
	_box.add_child(_subtitle)


func _make_label(size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_constant_override(&"outline_size", 0)
	return label
