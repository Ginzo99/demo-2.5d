class_name PauseMenu
extends CanvasLayer
## Menú de pausa (Esc / Start): Continuar, Guardar, Cargar, Ajustes y Volver al menú principal.
## Guardar/Cargar abren SaveSlotsMenu (5 ranuras, borrar partidas). Esc / B retrocede.

signal paused_changed(is_paused: bool)

const PAUSE_ACTION: StringName = &"pause"
const CANCEL_ACTION: StringName = &"ui_cancel"
## Nodos en este grupo (montaje, final del capítulo...) impiden abrir la pausa.
const LOCK_GROUP: StringName = &"pause_lock"

@export_file("*.tscn") var main_menu_scene: String = "res://scenes/ui/MainMenu.tscn"

@onready var _root: Control = %Root
@onready var _main_buttons: Control = %MainButtons
@onready var _resume_button: Button = %ResumeButton
@onready var _save_button: Button = %SaveButton
@onready var _load_button: Button = %LoadButton
@onready var _settings_button: Button = %SettingsButton
@onready var _main_menu_button: Button = %MainMenuButton
@onready var _feedback: Label = %Feedback
@onready var _settings_menu: SettingsMenu = %SettingsMenu
@onready var _slots_menu: SaveSlotsMenu = %SlotsMenu

## Botón que recupera el foco al cerrar el submenú de ranuras.
var _slots_return_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_pause_action()
	_root.hide()
	PaperSheet.apply(_root, _root.get_node("Center/Panel") as PanelContainer,
		_root.get_node("Dim") as ColorRect, _root.get_node("Center/Panel/VBox/Title") as Label)

	_resume_button.pressed.connect(set_paused.bind(false))
	_save_button.pressed.connect(_open_slots.bind(SaveSlotsMenu.Mode.SAVE, _save_button))
	_load_button.pressed.connect(_open_slots.bind(SaveSlotsMenu.Mode.LOAD, _load_button))
	_settings_button.pressed.connect(_on_settings_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	_settings_menu.closed.connect(_on_settings_closed)
	_slots_menu.closed.connect(_on_slots_closed)
	_slots_menu.slot_selected.connect(_on_load_slot_selected)
	_slots_menu.saved.connect(_on_saved)
	SaveManager.load_failed.connect(_on_load_failed)
	_link_buttons()


func _unhandled_input(event: InputEvent) -> void:
	if _settings_menu.visible or _slots_menu.visible or FadeOverlay.is_busy():
		return # Los submenús gestionan su propio Esc; no pausar durante transiciones.
	if not is_paused() and not can_pause():
		return
	var pause_pressed: bool = event.is_action_pressed(PAUSE_ACTION) and not event.is_echo()
	var cancel_pressed: bool = is_paused() and event.is_action_pressed(CANCEL_ACTION) and not event.is_echo()
	if pause_pressed or cancel_pressed:
		get_viewport().set_input_as_handled()
		set_paused(not is_paused())
		return
	if is_paused() and _root.visible:
		UIFocus.ensure_focus(event, get_viewport(), _resume_button)


## false durante fundidos/pantallas en negro y cinemáticas que bloquean la pausa.
func can_pause() -> bool:
	if FadeOverlay.is_covering() or FadeOverlay.is_held():
		return false
	return get_tree().get_first_node_in_group(LOCK_GROUP) == null


## Solo se guarda con el jugador libre (sin diálogos ni cinemáticas en curso).
func can_save() -> bool:
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	return player != null and player.can_move and get_tree().get_first_node_in_group(LOCK_GROUP) == null


func is_paused() -> bool:
	return get_tree().paused


func set_paused(value: bool) -> void:
	get_tree().paused = value
	_root.visible = value
	_settings_menu.hide()
	_slots_menu.hide()
	_feedback.text = ""
	if value:
		_link_buttons()
		if _save_button.disabled:
			_feedback.text = tr("UI_PAUSE_CANT_SAVE")
		_resume_button.grab_focus()
		PaperSheet.animate_in(_root.get_node("Center") as Control, _root.get_node("Dim") as CanvasItem)
	paused_changed.emit(value)


## Crea la acción `pause` (Esc, Start) si no existe en el Input Map.
static func ensure_pause_action() -> void:
	if InputMap.has_action(PAUSE_ACTION):
		return
	InputMap.add_action(PAUSE_ACTION)
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event(PAUSE_ACTION, ev)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_START
	InputMap.action_add_event(PAUSE_ACTION, pad)


## «Cargar partida» solo si hay alguna guardada.
func _link_buttons() -> void:
	_load_button.disabled = not SaveManager.has_any_save()
	_save_button.disabled = not can_save()
	var chain: Array[Control] = [_resume_button, _save_button, _load_button, _settings_button, _main_menu_button]
	UIFocus.link_vertical(chain)


func _open_slots(mode: SaveSlotsMenu.Mode, return_button: Button) -> void:
	_slots_return_button = return_button
	_feedback.text = ""
	_root.hide()
	_slots_menu.open(mode)


func _on_slots_closed() -> void:
	_root.show()
	_link_buttons()
	var target: Button = _slots_return_button if _slots_return_button != null and not _slots_return_button.disabled else _resume_button
	target.grab_focus()


func _on_saved(_slot: String) -> void:
	_feedback.text = tr("UI_PAUSE_SAVED")


func _on_load_slot_selected(slot: String) -> void:
	_slots_menu.hide()
	SaveManager.load_game(slot) # Fundido + cambio de escena (despausa al cargar).


func _on_load_failed(_slot: String, message: String) -> void:
	if not is_paused():
		return
	_root.show()
	_feedback.text = tr("UI_PAUSE_LOAD_FAILED") % message
	_link_buttons()
	_load_button.grab_focus()


func _on_settings_pressed() -> void:
	_root.hide()
	_settings_menu.open()


func _on_settings_closed() -> void:
	_root.show()
	_settings_button.grab_focus()


func _on_main_menu_pressed() -> void:
	_main_menu_button.disabled = true
	FadeOverlay.change_scene(main_menu_scene) # Despausa tras el fundido.
