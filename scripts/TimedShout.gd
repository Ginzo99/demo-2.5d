class_name TimedShout
extends Node
## Frase "desde fuera de plano" (p. ej. Mamá gritando desde la cocina) que salta sola
## cuando `required_flag` es true y `blocked_by_flag` no, tras `delay` segundos.
## Con `repeat_interval` > 0 vuelve a sonar cada X segundos mientras siga la condición
## (usando `repeat_lines` en orden). No interrumpe otros diálogos: espera a que acaben.

signal shouted(shout_id: String)

const DONE_FLAG_PREFIX: String = "shout_done:"
const PLAYER_GROUP: StringName = &"player"
const RETRY_INTERVAL: float = 0.5

@export var shout_id: String = "shout_01"
@export_group("Condición")
@export var required_flag: String = ""
@export var blocked_by_flag: String = ""
@export var delay: float = 2.0
## Última vuelta del bucle en la que puede sonar (0 = todas).
@export var max_loop: int = 0
@export_group("Textos")
@export var speaker_name: String = "SPK_MOM"
## "Texto" o "Hablante::Texto".
@export var lines: PackedStringArray = PackedStringArray()
## 0 = solo una vez (se guarda en la partida).
@export var repeat_interval: float = 0.0
## Se van usando en orden en cada repetición (vacío = repite `lines`).
@export var repeat_lines: PackedStringArray = PackedStringArray()
@export_group("Audio")
@export var shout_sfx: AudioStream

var _timer: Timer
var _repeat_index: int = 0


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timeout)
	add_child(_timer)
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)
	_schedule(delay)


func can_shout() -> bool:
	if lines.is_empty():
		return false
	if max_loop > 0 and TimeLoop.current_loop() > max_loop:
		return false
	if repeat_interval <= 0.0 and SaveManager.get_flag(DONE_FLAG_PREFIX + shout_id, false) == true:
		return false
	if not required_flag.is_empty() and SaveManager.get_flag(required_flag, false) != true:
		return false
	if not blocked_by_flag.is_empty() and SaveManager.get_flag(blocked_by_flag, false) == true:
		return false
	return true


func _schedule(wait: float) -> void:
	if can_shout():
		_timer.start(maxf(wait, 0.05))
	else:
		_timer.stop()


func _on_timeout() -> void:
	if not can_shout():
		return
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	var busy: bool = box == null or box.is_active() or DialogueBox.is_in_cooldown() \
			or FadeOverlay.is_busy() or (player != null and not player.can_move)
	if busy or not box.start_dialogue(DialogueBox.build_lines(_next_lines(), speaker_name), null):
		_timer.start(RETRY_INTERVAL)
		return
	if shout_sfx != null:
		AudioManager.play_sfx(shout_sfx)
	SaveManager.set_flag(DONE_FLAG_PREFIX + shout_id, true)
	shouted.emit(shout_id)
	if repeat_interval > 0.0:
		box.dialogue_finished.connect(_schedule.bind(repeat_interval), CONNECT_ONE_SHOT)


func _next_lines() -> PackedStringArray:
	var done: bool = SaveManager.get_flag(DONE_FLAG_PREFIX + shout_id, false) == true
	if not done or repeat_lines.is_empty():
		return lines
	var line: String = repeat_lines[_repeat_index % repeat_lines.size()]
	_repeat_index += 1
	return PackedStringArray([line])


func _on_flag_changed(key: String, _value: Variant) -> void:
	if key == required_flag or key == blocked_by_flag:
		_schedule(delay)


func _on_game_loaded(_slot: String) -> void:
	_schedule(delay)
