class_name CreditsPanel
extends VBoxContainer
## Página de créditos que vive dentro de la hoja de Ajustes: mini logo animado, secciones que se
## escriben a «boli» una tras otra y una despedida. Se monta en código; el texto sale de textos.csv.

const SECTIONS: Array[Array] = [
	["CREDITS_ROLE_DESIGN", "CREDITS_NAME_DESIGN"],
	["CREDITS_ROLE_ART", "CREDITS_NAME_ART"],
	["CREDITS_ROLE_SOUND", "CREDITS_NAME_SOUND"],
	["CREDITS_ROLE_ENGINE", "CREDITS_NAME_ENGINE"],
]

@export var header_color: Color = PaperSheet.RED_INK
@export var ink_color: Color = PaperSheet.INK
@export var write_time: float = 2.2

var _logo: TitleLogo
var _cards: Array[RichTextLabel] = []
var _thanks: Label
var _tween: Tween


func _ready() -> void:
	add_theme_constant_override(&"separation", 12)
	var logo_row: CenterContainer = CenterContainer.new()
	_logo = TitleLogo.new()
	_logo.pixel_scale = 2
	_logo.backdrop = false
	logo_row.add_child(_logo)
	add_child(logo_row)
	# Secciones en dos columnas para que la hoja quepa entera en pantalla.
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 24)
	grid.add_theme_constant_override(&"v_separation", 14)
	add_child(grid)
	for section: Array in SECTIONS:
		var card: RichTextLabel = RichTextLabel.new()
		card.bbcode_enabled = true
		card.fit_content = true
		card.scroll_active = false
		card.autowrap_mode = TextServer.AUTOWRAP_OFF
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.x = 270.0
		card.add_theme_color_override(&"default_color", ink_color)
		card.add_theme_font_size_override(&"normal_font_size", 26)
		var names: String = tr(section[1]).replace("|", "\n")
		card.text = "[center][color=#%s]%s[/color]\n%s[/center]" % [header_color.to_html(false), tr(section[0]), names]
		grid.add_child(card)
		_cards.append(card)
	_thanks = Label.new()
	_thanks.text = tr("CREDITS_THANKS")
	_thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_thanks.add_theme_color_override(&"font_color", header_color)
	_thanks.add_theme_font_size_override(&"font_size", 28)
	add_child(_thanks)
	visibility_changed.connect(_on_visibility_changed)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		if _tween != null and _tween.is_valid():
			_tween.kill()
		return
	_play()


## Mini logo que se monta, créditos que se escriben por orden y despedida que aparece al final.
func _play() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_logo.reset()
	_logo.play_intro()
	_write(0.0)
	_thanks.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_interval(0.5)
	_tween.tween_method(_write, 0.0, 1.0, write_time)
	_tween.tween_property(_thanks, "modulate:a", 1.0, 0.5)


## Las tarjetas se escriben una detrás de otra (p: 0..1 sobre el conjunto).
func _write(p: float) -> void:
	for i: int in _cards.size():
		_cards[i].visible_ratio = clampf(p * float(_cards.size()) - float(i), 0.0, 1.0)
