class_name MainMenu
extends Control
## Menú principal: Continuar (si hay partida), Jugar/Nueva partida, Ajustes, Créditos y Salir.
## Continuar: con una sola partida guardada la carga directamente; con varias abre la lista
## (SaveSlotsMenu) para elegir o borrar.

@export_file("*.tscn") var new_game_scene: String = "res://scenes/levels/bedroom.tscn"
## AudioManager la reproduce automáticamente al entrar en esta escena.
@export var scene_music: AudioStream

@export_group("Logo del estudio")
## Sale solo al arrancar el juego, no al volver al menú. Vacío = sin logo.
@export var studio_logo: Texture2D = preload("res://assets/ui/studio_logo.png")
@export var studio_jingle: AudioStream

@export_group("Intro")
## Espera antes de que aparezca el título (el flexo se enciende primero).
@export var title_delay: float = 0.7
## Primera hoja que cae y separación entre hojas.
@export var papers_delay: float = 1.0
@export var papers_stagger: float = 0.12
## Balanceo suave del título (radianes) y su periodo.
@export var title_sway: float = 0.018
@export var title_sway_period: float = 6.0

@export_group("Columna de botones")
## Tamaño de las hojas y hueco entre ellas (diseño a 720 de alto).
@export var paper_scale: float = 0.82
@export var button_height: float = 108.0
@export var button_separation: int = 20

@onready var _menu: Control = %Menu
@onready var _continue_button: Button = %ContinueButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _settings_button: Button = %SettingsButton
@onready var _credits_button: Button = %CreditsButton
@onready var _quit_button: Button = %QuitButton
@onready var _settings_menu: SettingsMenu = %SettingsMenu
@onready var _credits_screen: CreditsScreen = %CreditsScreen
@onready var _load_menu: SaveSlotsMenu = %LoadMenu
@onready var _title_box: Control = %TitleBox
@onready var _title: Label = %Title
@onready var _version: Label = %Version

static var _splash_shown: bool = false

var _t: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	_update_continue_button()

	_bind_action(_continue_button, _on_continue_pressed)
	_bind_action(_new_game_button, _on_new_game_pressed)
	_bind_action(_settings_button, _open_submenu.bind(_settings_menu))
	_bind_action(_credits_button, _open_submenu.bind(_credits_screen))
	_bind_action(_quit_button, _on_quit_pressed)
	_settings_menu.closed.connect(_on_submenu_closed.bind(_settings_button))
	_credits_screen.closed.connect(_on_submenu_closed.bind(_credits_button))
	_load_menu.slot_selected.connect(_on_load_slot_selected)
	_load_menu.closed.connect(_on_load_menu_closed)
	SaveManager.load_failed.connect(_on_load_failed)

	UIFocus.link_vertical(_buttons())
	_space_buttons()
	_play_intro()
	_focus_first_button()
	_show_studio_splash()


func _show_studio_splash() -> void:
	if _splash_shown or studio_logo == null:
		return
	_splash_shown = true
	var splash: StudioSplash = StudioSplash.new()
	splash.logo = studio_logo
	splash.jingle = studio_jingle
	add_child(splash)


func _process(delta: float) -> void:
	_t += delta
	var w: float = _t * TAU / title_sway_period
	_title.pivot_offset = _title.size * 0.5
	_title.rotation = sin(w) * title_sway
	_title.scale = Vector2.ONE * (1.0 + sin(w * 1.7) * 0.012)


## Hojas algo más pequeñas y separadas para que la columna respire.
func _space_buttons() -> void:
	(_new_game_button.get_parent() as VBoxContainer).add_theme_constant_override(&"separation", button_separation)
	for c: Control in _buttons():
		var paper: PaperButton = c as PaperButton
		if paper != null:
			paper.custom_minimum_size.y = button_height
			paper.paper_scale = paper_scale


## Título que aparece, hojas que caen una a una sobre la mesa y versión.
func _play_intro() -> void:
	_title_box.modulate.a = 0.0
	_version.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_interval(title_delay)
	tween.tween_property(_title_box, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_version, "modulate:a", 1.0, 0.8)
	var i: int = 0
	for c: Control in _buttons():
		var paper: PaperButton = c as PaperButton
		if paper != null and paper.visible:
			paper.drop_in(papers_delay + papers_stagger * float(i))
			i += 1


func _unhandled_input(event: InputEvent) -> void:
	if not _menu.visible:
		return # Los submenús gestionan su propio foco y Esc.
	UIFocus.ensure_focus(event, get_viewport(), _first_button())


## Botones de papel: la acción se lanza al terminar de arrugarse (y se bloquea el resto).
func _bind_action(button: Button, action: Callable) -> void:
	var paper: PaperButton = button as PaperButton
	if paper != null:
		paper.crumple_started.connect(_set_buttons_disabled.bind(true))
		paper.activated.connect(action)
	else:
		button.pressed.connect(action)


## Lanza la bola de papel y espera a que salga de pantalla.
func _toss(button: Button) -> void:
	var paper: PaperButton = button as PaperButton
	if paper != null:
		await paper.toss().finished


func _on_continue_pressed() -> void:
	var slots: PackedStringArray = SaveManager.get_saved_slots()
	if slots.is_empty():
		_restore_buttons()
		_update_continue_button()
		_focus_first_button()
		return
	if slots.size() > 1:
		_menu.hide()
		_load_menu.open(SaveSlotsMenu.Mode.LOAD)
		return
	_set_buttons_disabled(true)
	_toss(_continue_button)
	SaveManager.load_game(slots[0]) # Fundido + cambio de escena; si falla emite load_failed.


func _on_load_slot_selected(slot: String) -> void:
	_load_menu.hide()
	_set_buttons_disabled(true)
	SaveManager.load_game(slot)


func _on_load_menu_closed() -> void:
	_update_continue_button()
	_on_submenu_closed(_continue_button if _continue_button.visible else _new_game_button)


## «Continuar» (1 partida), «Cargar partida» (varias) u oculto (ninguna).
func _update_continue_button() -> void:
	var count: int = SaveManager.get_saved_slots().size()
	_continue_button.visible = count > 0
	_continue_button.text = "Cargar partida" if count > 1 else "Continuar"
	_new_game_button.text = "Nueva partida" if count > 0 else "Jugar"
	UIFocus.link_vertical(_buttons())


func _on_new_game_pressed() -> void:
	_set_buttons_disabled(true)
	SaveManager.reset_state()
	_toss(_new_game_button)
	FadeOverlay.change_scene(new_game_scene)


func _on_quit_pressed() -> void:
	_set_buttons_disabled(true)
	await _toss(_quit_button)
	get_tree().quit()


func _open_submenu(submenu: Control) -> void:
	_menu.hide()
	submenu.call(&"open")


func _on_submenu_closed(focus_button: Button) -> void:
	_menu.show()
	_restore_buttons()
	focus_button.grab_focus()


func _on_load_failed(_slot: String, message: String) -> void:
	push_warning("MainMenu: no se pudo continuar (%s)." % message)
	_menu.show()
	_restore_buttons()
	_update_continue_button()
	_focus_first_button()


func _buttons() -> Array[Control]:
	return [_continue_button, _new_game_button, _settings_button, _credits_button, _quit_button]


func _first_button() -> Button:
	return _continue_button if _continue_button.visible else _new_game_button


func _set_buttons_disabled(value: bool) -> void:
	for c: Control in _buttons():
		(c as Button).disabled = value


func _focus_first_button() -> void:
	_first_button().grab_focus()


## Desarruga los papeles y vuelve a habilitar los botones.
func _restore_buttons() -> void:
	_set_buttons_disabled(false)
	for c: Control in _buttons():
		var paper: PaperButton = c as PaperButton
		if paper != null:
			paper.restore()
