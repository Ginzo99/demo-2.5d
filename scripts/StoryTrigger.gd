class_name StoryTrigger
extends Area3D
## Zona que, al entrar el Player, lanza un diálogo y/o activa una flag de historia.
## Con one_shot el estado se guarda en SaveManager (no se repite al cargar partida).

signal triggered(trigger_id: String)

const PLAYER_GROUP: StringName = &"player"
const DONE_FLAG_PREFIX: String = "trigger_done:"
const RETRY_INTERVAL: float = 0.5

@export var trigger_id: String = "trigger_01"
@export var enabled: bool = true
@export var one_shot: bool = true
## Segundos que el Player debe permanecer dentro antes de dispararse.
@export var delay: float = 0.0
@export_flags_3d_physics var player_layers: int = 1
## Si el Player sale de la zona antes de que se pueda disparar (otro diálogo, llegada por una puerta...),
## sigue pendiente y se dispara en cuanto sea posible. Útil en zonas de llegada que dan paso a la historia.
@export var keep_pending_on_exit: bool = false

@export_group("Diálogo")
## Vacío = sin nombre (narración / pensamiento).
@export var speaker_name: String = ""
## "Texto" o "Hablante::Texto". Vacío = solo activa la flag.
@export var lines: PackedStringArray = PackedStringArray()
## Si se deja vacío se busca el DialogueBox de la escena.
@export var dialogue_box: DialogueBox
## Nodo que encuadra la cámara durante el diálogo (opcional).
@export var focus_target: Node3D

@export_group("Historia")
## Flag que se pone a true al dispararse.
@export var set_flag: String = ""
## Solo se dispara si esta flag es true (vacío = sin condición).
@export var required_flag: String = ""
## No se dispara si esta flag es true (vacío = sin condición).
@export var blocked_by_flag: String = ""
## Más flags que también lo bloquean (basta con que una sea true).
@export var extra_blocked_flags: PackedStringArray = PackedStringArray()

var _player: PlayerController = null
var _delay_done: bool = false
var _timer: Timer


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = player_layers
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_check_initial_overlap.call_deferred()


func is_consumed() -> bool:
	return one_shot and SaveManager.get_flag(DONE_FLAG_PREFIX + trigger_id, false) == true


func can_fire() -> bool:
	if not enabled or is_consumed():
		return false
	if not required_flag.is_empty() and SaveManager.get_flag(required_flag, false) != true:
		return false
	if not blocked_by_flag.is_empty() and SaveManager.get_flag(blocked_by_flag, false) == true:
		return false
	for flag: String in extra_blocked_flags:
		if SaveManager.get_flag(flag, false) == true:
			return false
	return true


## Dispara el trigger ignorando la zona (útil desde otros scripts).
func fire() -> bool:
	if not can_fire():
		return false
	if lines.is_empty():
		_complete()
		return true
	var box: DialogueBox = _resolve_dialogue_box()
	if box == null:
		push_error("StoryTrigger '%s': no se encontró ningún DialogueBox." % trigger_id)
		return false
	if box.is_active() or DialogueBox.is_in_cooldown():
		return false
	if _player != null and not _player.can_move:
		return false
	if not box.start_dialogue(DialogueBox.build_lines(lines, speaker_name), focus_target):
		return false
	_complete()
	return true


func _try_fire() -> void:
	if _player == null or not can_fire():
		return
	if delay > 0.0 and not _delay_done:
		_timer.start(delay)
		return
	if not fire():
		_timer.start(RETRY_INTERVAL) # Hay otro diálogo en curso: reintenta mientras siga dentro.


func _complete() -> void:
	if one_shot:
		SaveManager.set_flag(DONE_FLAG_PREFIX + trigger_id, true)
	if not set_flag.is_empty():
		SaveManager.set_flag(set_flag, true)
	triggered.emit(trigger_id)


func _resolve_dialogue_box() -> DialogueBox:
	if dialogue_box == null or not is_instance_valid(dialogue_box):
		dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	return dialogue_box


func _on_timer_timeout() -> void:
	if delay > 0.0 and not _delay_done:
		_delay_done = true
	_try_fire()


func _check_initial_overlap() -> void:
	await get_tree().physics_frame
	for body: Node3D in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node3D) -> void:
	if _player == null and body is PlayerController and body.is_in_group(PLAYER_GROUP):
		_player = body as PlayerController
		_delay_done = false
		_try_fire()


func _on_body_exited(body: Node3D) -> void:
	if body == _player and keep_pending_on_exit and can_fire():
		if _timer.is_stopped():
			_timer.start(RETRY_INTERVAL)
		return
	if body == _player:
		_player = null
		_delay_done = false
		_timer.stop()
