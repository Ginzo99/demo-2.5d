class_name SceneDoor
extends Interactable
## Puerta que lleva a otra escena: fundido → cambio de escena → el Player aparece en la
## puerta de destino cuyo `door_id` coincide con `target_door_id`.
## Necesita un CollisionShape3D hijo (zona de interacción) y un Marker3D de aparición.

signal door_opened(target_scene: String)
signal door_locked

## Puerta de destino pendiente (sobrevive al cambio de escena).
static var _pending_door_id: String = ""

@export_group("Destino")
## Identificador de ESTA puerta (otras puertas lo usan como destino).
@export var door_id: String = "door_01"
@export_file("*.tscn") var target_scene: String = ""
## `door_id` de la puerta en la escena de destino donde aparecerá el Player.
@export var target_door_id: String = ""

@export_group("Paso libre")
## Hueco sin puerta: se cruza al entrar en el área, sin pulsar E ni mostrar prompt.
## El SpawnPoint debe quedar FUERA del área para no volver a cruzar al llegar.
@export var walk_through: bool = false

@export_group("Llegada")
## Punto donde aparece el Player al llegar por esta puerta. Vacío = posición de la puerta.
@export var spawn_point: Marker3D
## Orientación del sprite al llegar (&"down", &"up" o &"side").
@export var arrive_facing: StringName = &"down"
@export var arrive_flip_left: bool = false
@export var autosave_on_arrive: bool = true

@export_group("Bloqueo")
## Si no está vacío, la puerta solo se abre con esta flag a true.
@export var required_flag: String = ""
## Si alguna de estas flags es true, `required_flag` deja de hacer falta (otra forma de abrirla).
@export var unlock_flags: PackedStringArray = PackedStringArray()
@export var locked_speaker: String = "Evan"
@export var locked_lines: PackedStringArray = PackedStringArray(["DOOR_LOCKED_DEFAULT"])
## Si esta flag es true (y la puerta sigue cerrada) se usan locked_flag_lines en lugar de locked_lines.
@export var locked_flag_condition: String = ""
@export var locked_flag_lines: PackedStringArray = PackedStringArray()

## Segundo bloqueo: la puerta se cierra cuando `blocked_after_flag` es true y hasta que `blocked_until_flag` lo sea
## (p. ej. tras la pelea del pasillo, Daniel no deja salir hasta recoger la clase).
@export var blocked_after_flag: String = ""
@export var blocked_until_flag: String = ""
@export var blocked_speaker: String = "Daniel"
@export var blocked_lines: PackedStringArray = PackedStringArray()

@export_group("Texto al entrar")
## Se muestran antes de cruzar la puerta; al terminar el diálogo se cambia de escena.
## Formato "Texto" o "Hablante::Texto". Vacío = se cruza directamente.
@export var enter_speaker: String = "Evan"
@export var enter_lines: PackedStringArray = PackedStringArray()
## Se usan a partir de la segunda vez (si no está vacío). Vacío = solo la primera vez hay texto.
@export var enter_repeat_lines: PackedStringArray = PackedStringArray()
## Si esta flag es true la puerta se cruza sin texto de entrada (p. ej. el examen ya está hecho).
@export var enter_skip_flag: String = ""

@export_group("Audio")
@export var open_sfx: AudioStream
@export var locked_sfx: AudioStream
## Suena al aparecer el Player por esta puerta (llegada desde otra escena).
@export var close_sfx: AudioStream
## Volumen de los sonidos de puerta (dB). Las puertas sonaban demasiado fuertes a 0 dB.
@export var door_volume_db: float = -8.0
@export var close_delay: float = 0.25

var _is_leaving: bool = false


func _init() -> void:
	prompt_text = "PROMPT_ENTER"
	use_default_sfx = false # Las puertas usan open_sfx / close_sfx.


func _ready() -> void:
	if walk_through:
		show_prompt = false
	super._ready()
	interacted.connect(_on_interacted)
	player_entered.connect(_on_player_walked_in)
	if not _pending_door_id.is_empty() and _pending_door_id == door_id:
		_pending_door_id = ""
		_place_arriving_player.call_deferred()


func is_available() -> bool:
	# Un paso libre nunca compite por la tecla E con otros interactuables.
	return not walk_through and _can_cross()


func _can_cross() -> bool:
	return super.is_available() and not _is_leaving and not FadeOverlay.is_busy()


func _on_player_walked_in(player: PlayerController) -> void:
	if walk_through and _can_cross():
		_on_interacted(player)


func is_locked() -> bool:
	return _missing_required() or _is_blocked()


func _missing_required() -> bool:
	if required_flag.is_empty() or SaveManager.get_flag(required_flag, false) == true:
		return false
	for flag: String in unlock_flags:
		if SaveManager.get_flag(flag, false) == true:
			return false
	return true


func _is_blocked() -> bool:
	return not blocked_after_flag.is_empty() and SaveManager.get_flag(blocked_after_flag, false) == true 			and (blocked_until_flag.is_empty() or SaveManager.get_flag(blocked_until_flag, false) != true)


func _on_interacted(player: PlayerController) -> void:
	if is_locked():
		_show_locked()
		return
	if target_scene.is_empty() or not ResourceLoader.exists(target_scene):
		push_error("SceneDoor '%s': target_scene no válida ('%s')." % [door_id, target_scene])
		return
	var lines: PackedStringArray = _get_enter_lines()
	if not lines.is_empty():
		var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
		if box != null and box.start_dialogue(DialogueBox.build_lines(lines, enter_speaker), self):
			SaveManager.set_dialogue_state(door_id, {"seen": true})
			box.dialogue_finished.connect(_go_through.bind(player), CONNECT_ONE_SHOT)
			return
	_go_through(player)


func _get_enter_lines() -> PackedStringArray:
	if not enter_skip_flag.is_empty() and SaveManager.get_flag(enter_skip_flag, false) == true:
		return PackedStringArray()
	if SaveManager.get_dialogue_state(door_id).get("seen", false) == true:
		return enter_repeat_lines
	return enter_lines


func _go_through(player: PlayerController) -> void:
	if _is_leaving or not is_instance_valid(player):
		return
	_is_leaving = true
	player.set_can_move(false)
	if open_sfx != null:
		AudioManager.play_sfx(open_sfx, door_volume_db, 1.0, 0.04)
	_pending_door_id = target_door_id
	door_opened.emit(target_scene)
	# Sin await: esta puerta se libera al cambiar de escena.
	FadeOverlay.change_scene(target_scene)


func _show_locked() -> void:
	door_locked.emit()
	if locked_sfx != null:
		AudioManager.play_sfx(locked_sfx, door_volume_db)
	if _is_blocked() and not blocked_lines.is_empty():
		var talk: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
		if talk != null:
			talk.start_dialogue(DialogueBox.build_lines(blocked_lines, blocked_speaker), self)
		return
	var lines: PackedStringArray = locked_lines
	if not locked_flag_condition.is_empty() and not locked_flag_lines.is_empty() \
			and SaveManager.get_flag(locked_flag_condition, false) == true:
		lines = locked_flag_lines
	if lines.is_empty():
		return
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null:
		box.start_dialogue(DialogueBox.build_lines(lines, locked_speaker), self)


func _place_arriving_player() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player == null:
		return
	var anchor: Node3D = spawn_point if spawn_point != null else self
	var pos: Vector3 = anchor.global_position
	player.global_position = Vector3(pos.x, player.global_position.y if spawn_point == null else pos.y, pos.z)
	player.velocity = Vector3.ZERO
	player.face(arrive_facing, arrive_flip_left)
	var cam: Camera25D = get_viewport().get_camera_3d() as Camera25D
	if cam != null:
		cam.snap_to_target()
	if close_sfx != null:
		get_tree().create_timer(close_delay).timeout.connect(AudioManager.play_sfx.bind(close_sfx, door_volume_db - 1.0, 1.0, 0.04))
	if autosave_on_arrive:
		SaveManager.autosave()
