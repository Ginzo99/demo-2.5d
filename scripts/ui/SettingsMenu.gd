class_name SettingsMenu
extends Control
## Panel de ajustes reutilizable (menú principal y pausa). Conectado a SettingsManager.

signal closed

const CANCEL_ACTION: StringName = &"ui_cancel"

@onready var _master_slider: HSlider = %MasterSlider
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _master_value: Label = %MasterValue
@onready var _music_value: Label = %MusicValue
@onready var _sfx_value: Label = %SfxValue
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _subtitle_slider: HSlider = %SubtitleSizeSlider
@onready var _subtitle_value: Label = %SubtitleSizeValue
@onready var _subtitle_preview: Label = %SubtitlePreview
@onready var _reset_button: Button = %ResetButton
@onready var _back_button: Button = %BackButton
@onready var _dim: ColorRect = $Dim
@onready var _center: Control = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _title: Label = $Center/Panel/VBox/Title

var _anim: Tween
var _closing: bool = false
var _credits_page: CreditsPanel
var _credits_button: Button
var _settings_title: String = ""
var _settings_nodes: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	PaperSheet.apply(self, _panel, _dim, _title)
	_subtitle_preview.add_theme_color_override(&"font_color", Color(PaperSheet.INK, 0.8))
	visibility_changed.connect(_on_visibility_changed)
	_master_slider.value_changed.connect(_on_volume_changed.bind("Master", _master_value))
	_music_slider.value_changed.connect(_on_volume_changed.bind("Music", _music_value))
	_sfx_slider.value_changed.connect(_on_volume_changed.bind("SFX", _sfx_value))
	_fullscreen_check.toggled.connect(SettingsManager.set_fullscreen)
	SettingsManager.setting_changed.connect(_on_setting_changed)
	_subtitle_slider.value_changed.connect(_on_subtitle_size_changed)
	_reset_button.pressed.connect(_on_reset_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	_build_credits()
	var chain: Array[Control] = [_master_slider, _music_slider, _sfx_slider, _fullscreen_check,
		_subtitle_slider, _back_button]
	UIFocus.link_vertical(chain)
	_reset_button.focus_neighbor_top = _reset_button.get_path_to(_subtitle_slider)
	_reset_button.focus_neighbor_bottom = _reset_button.get_path_to(_master_slider)
	if not _reset_button.mouse_entered.is_connected(_reset_button.grab_focus):
		_reset_button.mouse_entered.connect(_reset_button.grab_focus)


func open() -> void:
	_sync_from_settings()
	_closing = false
	_kill_anim()
	_show_credits(false)
	show()
	_anim = PaperSheet.animate_in(_center, _dim)
	_master_slider.grab_focus()


func close() -> void:
	if not visible or _closing:
		return
	SettingsManager.save_settings()
	_closing = true
	_kill_anim()
	_anim = PaperSheet.animate_out(_center, _dim)
	_anim.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_closing = false
	hide()
	closed.emit()


## Ocultado desde fuera (p. ej. al despausar): cancela la animación sin emitir `closed`.
func _on_visibility_changed() -> void:
	if not visible and _closing:
		_closing = false
		_kill_anim()


func _kill_anim() -> void:
	if _anim != null and _anim.is_valid():
		_anim.kill()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed(CANCEL_ACTION):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
		return
	UIFocus.ensure_focus(event, get_viewport(), _master_slider)


func _sync_from_settings() -> void:
	_set_slider(_master_slider, _master_value, SettingsManager.get_bus_volume_linear("Master"))
	_set_slider(_music_slider, _music_value, SettingsManager.get_bus_volume_linear("Music"))
	_set_slider(_sfx_slider, _sfx_value, SettingsManager.get_bus_volume_linear("SFX"))
	_fullscreen_check.set_pressed_no_signal(SettingsManager.fullscreen)
	_subtitle_slider.set_value_no_signal(SettingsManager.subtitle_font_size)
	_update_subtitle_preview(SettingsManager.subtitle_font_size)


func _set_slider(slider: HSlider, label: Label, value: float) -> void:
	slider.set_value_no_signal(value)
	label.text = _percent(value)


func _on_volume_changed(value: float, bus_name: String, label: Label) -> void:
	SettingsManager.set_bus_volume_linear(bus_name, value)
	label.text = _percent(value)


func _on_subtitle_size_changed(value: float) -> void:
	SettingsManager.set_subtitle_font_size(int(value))
	_update_subtitle_preview(SettingsManager.subtitle_font_size)


func _update_subtitle_preview(font_size: int) -> void:
	_subtitle_value.text = str(font_size)
	_subtitle_preview.add_theme_font_size_override("font_size", font_size)


func _on_reset_pressed() -> void:
	SettingsManager.reset_to_defaults()
	_sync_from_settings()


func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


## Créditos dentro de Ajustes: un botón junto a «Restablecer» cambia el contenido de la hoja.
func _build_credits() -> void:
	var box: VBoxContainer = $Center/Panel/VBox
	_settings_title = _title.text
	_credits_page = CreditsPanel.new()
	_credits_page.visible = false
	box.add_child(_credits_page)
	box.move_child(_credits_page, _title.get_index() + 1)
	_credits_button = Button.new()
	_credits_button.text = tr("UI_CREDITS_BUTTON")
	_credits_button.pressed.connect(_show_credits.bind(true))
	_reset_button.get_parent().add_child(_credits_button)
	_reset_button.get_parent().move_child(_credits_button, 0)
	_settings_nodes = [$Center/Panel/VBox/Grid, _subtitle_preview, _reset_button, _credits_button]


func _show_credits(value: bool) -> void:
	if _credits_page == null:
		return
	for node: Control in _settings_nodes:
		node.visible = not value
	_credits_page.visible = value
	_title.text = tr("UI_CREDITS_BUTTON") if value else _settings_title
	if not visible:
		return
	if value:
		_back_button.grab_focus()
	else:
		_credits_button.grab_focus()


func _on_back_pressed() -> void:
	if _credits_page != null and _credits_page.visible:
		_show_credits(false)
		return
	close()


## El botón sigue al ajuste real (F11, Alt+Intro o cambios del sistema).
func _on_setting_changed(section: String, key: String, value: Variant) -> void:
	if section == "graphics" and key == "fullscreen":
		_fullscreen_check.set_pressed_no_signal(bool(value))
