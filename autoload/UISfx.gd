extends Node
## Sonidos de interfaz (autoload «UISfx»). Se engancha solo a todos los menús, sin tocar sus scripts:
## · Moverse entre opciones (teclado / mando / ratón) → `move_sfx`.
## · Pulsar un botón → `confirm_sfx` · Casillas (CheckButton/CheckBox) → `toggle_sfx`.
## · Deslizadores (volúmenes, subtítulos) → `slider_sfx`, con el tono según el valor.
## · Pausa (abrir/cerrar), submenús que se cierran (Ajustes, Partidas, Créditos) → open/close/back.
## · Inventario: abrir/cerrar (mochila) y cambiar de pestaña.
## Para que un botón use otro sonido: `button.set_meta(&"ui_sfx", &"tab")` (o &"none" para silenciarlo).

const NAV_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]
## Submenús cuyo `closed` suena a «atrás».
const BACK_MENU_CLASSES: Array[String] = ["SettingsMenu", "SaveSlotsMenu", "CreditsPanel", "CreditsScreen"]

@export var move_sfx: AudioStream = preload("res://assets/audio/sfx/ui_move.ogg")
@export var confirm_sfx: AudioStream = preload("res://assets/audio/sfx/ui_confirm.ogg")
@export var back_sfx: AudioStream = preload("res://assets/audio/sfx/ui_back.ogg")
@export var toggle_sfx: AudioStream = preload("res://assets/audio/sfx/ui_toggle.ogg")
@export var slider_sfx: AudioStream = preload("res://assets/audio/sfx/ui_slider.ogg")
@export var open_sfx: AudioStream = preload("res://assets/audio/sfx/ui_open.ogg")
@export var close_sfx: AudioStream = preload("res://assets/audio/sfx/ui_close.ogg")
@export var tab_sfx: AudioStream = preload("res://assets/audio/sfx/ui_tab.ogg")
@export var inventory_open_sfx: AudioStream = preload("res://assets/audio/sfx/inventory_open.ogg")
@export var inventory_close_sfx: AudioStream = preload("res://assets/audio/sfx/inventory_close.ogg")

@export_group("Volumen (dB)")
@export var move_db: float = -14.0
@export var confirm_db: float = -8.0
@export var back_db: float = -8.0
@export var toggle_db: float = -9.0
@export var slider_db: float = -16.0
@export var open_db: float = -9.0
@export var tab_db: float = -6.0
@export var inventory_db: float = -5.0
## Mínimo entre dos sonidos iguales (evita metralleta al mantener una flecha o arrastrar un deslizador).
@export var repeat_gap: float = 0.045

var _last_played: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_hook)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	_hook_tree.call_deferred(get_tree().root)


## Reproduce uno de los sonidos por nombre (&"move", &"confirm", &"back", &"tab"...).
func play(kind: StringName, pitch: float = 1.0) -> void:
	var stream: AudioStream = null
	var db: float = 0.0
	match kind:
		&"move": stream = move_sfx; db = move_db
		&"confirm": stream = confirm_sfx; db = confirm_db
		&"back": stream = back_sfx; db = back_db
		&"toggle": stream = toggle_sfx; db = toggle_db
		&"slider": stream = slider_sfx; db = slider_db
		&"open": stream = open_sfx; db = open_db
		&"close": stream = close_sfx; db = open_db
		&"tab": stream = tab_sfx; db = tab_db
		&"inventory_open": stream = inventory_open_sfx; db = inventory_db
		&"inventory_close": stream = inventory_close_sfx; db = inventory_db
	if stream == null:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(kind, -10.0)) < repeat_gap:
		return
	_last_played[kind] = now
	AudioManager.play_sfx(stream, db, pitch, 0.03 if kind == &"move" else 0.0)


# ------------------------------------------------------------- Enganches

func _hook_tree(node: Node) -> void:
	_hook(node)
	for child: Node in node.get_children():
		_hook_tree(child)


func _hook(node: Node) -> void:
	if node.has_meta(&"_ui_sfx_hooked"):
		return
	if node is BaseButton:
		node.set_meta(&"_ui_sfx_hooked", true)
		var button: BaseButton = node as BaseButton
		button.mouse_entered.connect(_on_button_hovered.bind(button))
		if _is_checkbox(button):
			button.toggled.connect(_on_checkbox_toggled.bind(button))
		else:
			button.pressed.connect(_on_button_pressed.bind(button))
	elif node is Range and node is Control and not node is ScrollBar and not node is ProgressBar:
		node.set_meta(&"_ui_sfx_hooked", true)
		(node as Range).value_changed.connect(_on_range_changed.bind(node as Range))
	elif node is PauseMenu:
		node.set_meta(&"_ui_sfx_hooked", true)
		(node as PauseMenu).paused_changed.connect(_on_pause_changed)
	elif node.name == &"InventoryUI" and node.has_signal(&"opened"):
		node.set_meta(&"_ui_sfx_hooked", true)
		node.connect(&"opened", play.bind(&"inventory_open", 1.0))
		node.connect(&"closed", play.bind(&"inventory_close", 1.0))
	elif node.has_signal(&"closed") and _is_back_menu(node):
		node.set_meta(&"_ui_sfx_hooked", true)
		node.connect(&"closed", play.bind(&"back", 1.0))


func _is_checkbox(button: BaseButton) -> bool:
	return button is CheckButton or button is CheckBox


func _is_back_menu(node: Node) -> bool:
	var script: Script = node.get_script() as Script
	return script != null and BACK_MENU_CLASSES.has(String(script.get_global_name()))


## Controles con sonido propio (p. ej. las hojas de papel del menú principal): `ui_sfx` = &"none".
func _is_silenced(control: Control) -> bool:
	return control.has_meta(&"ui_sfx") and control.get_meta(&"ui_sfx") == &"none"


func _sfx_kind(button: BaseButton, fallback: StringName) -> StringName:
	return button.get_meta(&"ui_sfx", fallback) as StringName if button.has_meta(&"ui_sfx") else fallback


# ------------------------------------------------------------- Reacciones

func _on_button_pressed(button: BaseButton) -> void:
	var kind: StringName = _sfx_kind(button, &"confirm")
	if kind != &"none":
		play(kind)


func _on_checkbox_toggled(_on: bool, button: BaseButton) -> void:
	if _sfx_kind(button, &"toggle") != &"none":
		play(&"toggle", 1.08 if _on else 0.92)


func _on_button_hovered(button: BaseButton) -> void:
	if _is_silenced(button) or button.disabled or button.focus_mode == Control.FOCUS_NONE or not button.is_visible_in_tree():
		return
	if button.has_focus():
		return # Ya sonó al recibir el foco.
	play(&"move")


## Solo cuando el foco cambia porque el jugador se ha movido (no al abrir un menú, que lo da por código).
func _on_focus_changed(control: Control) -> void:
	if control == null or not control.is_visible_in_tree() or _is_silenced(control):
		return
	for action: StringName in NAV_ACTIONS:
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			play(&"move")
			return
	if control.get_global_rect().has_point(control.get_global_mouse_position()) and Input.get_last_mouse_velocity().length() > 1.0:
		play(&"move")


func _on_range_changed(value: float, range_node: Range) -> void:
	var control: Control = range_node as Control
	var by_keys: bool = control.has_focus() and (Input.is_action_pressed(&"ui_left") or Input.is_action_pressed(&"ui_right"))
	if not by_keys and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return # Valor puesto por código (al abrir Ajustes, restablecer...).
	var span: float = maxf(range_node.max_value - range_node.min_value, 0.0001)
	var ratio: float = clampf((value - range_node.min_value) / span, 0.0, 1.0)
	play(&"slider", lerpf(0.85, 1.35, ratio))


func _on_pause_changed(is_paused: bool) -> void:
	play(&"open" if is_paused else &"close")
