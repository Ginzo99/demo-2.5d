class_name Interactable
extends Area3D
## Área reutilizable: detecta al Player y emite `interacted` al pulsar E (o A en mando).
## Espacio/Enter NO interactúan: son para avanzar textos (ADVANCE_ACTION).
## Si varios están en rango, solo el más cercano muestra el prompt y responde.

signal interacted(player: PlayerController)

const DEFAULT_SFX_PATH: String = "res://assets/audio/sfx/interact.ogg"
static var _default_sfx: AudioStream = null
signal player_entered(player: PlayerController)
signal player_exited(player: PlayerController)

const INTERACT_ACTION: StringName = &"interact"
## Avanzar / saltar diálogos y cuadros de texto.
const ADVANCE_ACTION: StringName = &"advance_text"
const PLAYER_GROUP: StringName = &"player"

## Interactuables con el Player dentro de su área (compartido).
static var _in_range: Array[Interactable] = []

@export var prompt_text: String = "PROMPT_TALK"
@export var enabled: bool = true
## Se desactiva tras la primera interacción.
@export var one_shot: bool = false

@export_group("Audio")
## Sonido al interactuar; vacío = `interact.ogg` por defecto (si `use_default_sfx`).
@export var interact_sfx: AudioStream
## Desactívalo en lo que ya tiene su propio sonido (puertas, objetos que se recogen...).
@export var use_default_sfx: bool = true
@export var interact_volume_db: float = -6.0
## Capas físicas en las que está el Player (por defecto, capa 1).
@export_flags_3d_physics var player_layers: int = 1

@export_group("Prompt")
@export var show_prompt: bool = true
@export var prompt_offset: Vector3 = Vector3(0.0, 2.3, 0.0)
## Tamaño en píxeles a 720p (escala con la ventana).
@export var prompt_font_size: int = 28
## Capa de interfaz del aviso: por encima del mundo pixelado y por debajo de diálogos y menús.
@export var prompt_layer: int = 1

var _player: PlayerController = null
var _prompt_label: Label = null


func _ready() -> void:
	ensure_interact_action()
	process_priority = 900 # Después de la cámara: el aviso no va un fotograma por detrás.
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = player_layers
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if show_prompt:
		_create_prompt()
	_update_prompt()
	_check_initial_overlap.call_deferred()


func _exit_tree() -> void:
	_in_range.erase(self)
	_player = null


func _process(_delta: float) -> void:
	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(INTERACT_ACTION) and not event.is_echo():
		if interact():
			get_viewport().set_input_as_handled()


## Disponible y además el más cercano al Player.
func can_interact() -> bool:
	return is_available() and get_focused() == self


## En rango y utilizable, sin comprobar si hay otro más cercano.
func is_available() -> bool:
	return enabled and _player != null and is_instance_valid(_player) \
		and _player.can_move and not DialogueBox.is_in_cooldown()


## Devuelve true si se emitió `interacted`.
func interact() -> bool:
	if not can_interact():
		return false
	_play_interact_sfx()
	interacted.emit(_player)
	if one_shot:
		enabled = false
	return true


func _play_interact_sfx() -> void:
	var sfx: AudioStream = interact_sfx
	if sfx == null and use_default_sfx:
		if _default_sfx == null and ResourceLoader.exists(DEFAULT_SFX_PATH):
			_default_sfx = load(DEFAULT_SFX_PATH) as AudioStream
		sfx = _default_sfx
	if sfx != null:
		AudioManager.play_sfx(sfx, interact_volume_db, 1.0, 0.06)


func set_prompt_text(value: String) -> void:
	prompt_text = value
	if _prompt_label != null:
		_prompt_label.text = "[E]  " + tr(prompt_text)


## Interactuable disponible más cercano al Player, o null.
static func get_focused() -> Interactable:
	var best: Interactable = null
	var best_dist: float = INF
	for it: Interactable in _in_range:
		if not is_instance_valid(it) or not it.is_available():
			continue
		var d: float = it._distance_to_player()
		if d < best_dist:
			best_dist = d
			best = it
	return best


## Crea las acciones `interact` (E, botón A) y `advance_text` (Espacio, Enter, botón A) si no existen.
static func ensure_interact_action() -> void:
	_ensure_action(INTERACT_ACTION, [KEY_E])
	_ensure_action(ADVANCE_ACTION, [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER])


static func _ensure_action(action: StringName, keys: Array[Key]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key: Key in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	InputMap.action_add_event(action, pad)


func _distance_to_player() -> float:
	var a: Vector3 = global_position
	var b: Vector3 = _player.global_position
	return Vector2(a.x - b.x, a.z - b.z).length()


## En 2D y no en un Label3D: el mundo se dibuja a baja resolución y el texto no se leería.
func _create_prompt() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "PromptLayer"
	layer.layer = prompt_layer
	add_child(layer)
	_prompt_label = Label.new()
	_prompt_label.name = "Prompt"
	_prompt_label.text = "[E]  " + tr(prompt_text)
	_prompt_label.visible = false
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.add_theme_color_override(&"font_color", Color.WHITE)
	_prompt_label.add_theme_color_override(&"font_outline_color", Color(0.06, 0.04, 0.1))
	layer.add_child(_prompt_label)


## Coloca el aviso sobre el punto 3D `prompt_offset` de este nodo.
func _update_prompt() -> void:
	if _prompt_label == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var anchor: Vector3 = to_global(prompt_offset)
	var shown: bool = can_interact() and is_visible_in_tree() and camera != null 			and not camera.is_position_behind(anchor)
	_prompt_label.visible = shown
	if not shown:
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var ui_scale: float = screen.y / 720.0
	_prompt_label.add_theme_font_size_override(&"font_size", roundi(prompt_font_size * ui_scale))
	_prompt_label.add_theme_constant_override(&"outline_size", roundi(8.0 * ui_scale))
	_prompt_label.reset_size()
	var corner: Vector2 = camera.unproject_position(anchor) - _prompt_label.size * 0.5
	_prompt_label.position = corner.clamp(Vector2.ZERO, screen - _prompt_label.size).round()


func _check_initial_overlap() -> void:
	await get_tree().physics_frame
	for body: Node3D in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node3D) -> void:
	if _player != null:
		return
	if body is PlayerController and body.is_in_group(PLAYER_GROUP):
		_player = body as PlayerController
		if not _in_range.has(self):
			_in_range.append(self)
		player_entered.emit(_player)


func _on_body_exited(body: Node3D) -> void:
	if body == _player:
		_in_range.erase(self)
		player_exited.emit(_player)
		_player = null
