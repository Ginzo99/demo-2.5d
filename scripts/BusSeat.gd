class_name BusSeat
extends Interactable
## Asiento libre: el Player se sienta (pose `sit_animation`) y se queda sentado hasta el final
## del trayecto. Emite `sat_down` para que BusRide acorte el viaje.

signal sat_down

@export var seat_point: Marker3D
@export var sit_animation: StringName = &"sit_down"
@export var sit_duration: float = 0.45
@export var speaker_name: String = "Evan"
## Líneas al sentarse (opcional).
@export var sit_lines: PackedStringArray = PackedStringArray()
@export var sit_sfx: AudioStream = preload("res://assets/audio/sfx/sit_cloth.ogg")
@export var sit_db: float = -4.0
## Flag que se pone a true al sentarse (p. ej. para ocultar la flecha guía).
@export var set_flag_on_sit: String = ""

var _sitter: PlayerController = null


func _init() -> void:
	prompt_text = "PROMPT_SIT"


func _ready() -> void:
	super._ready()
	interacted.connect(_on_interacted)


func is_seated() -> bool:
	return _sitter != null


func _on_interacted(player: PlayerController) -> void:
	if _sitter != null or seat_point == null:
		return
	_sitter = player
	enabled = false
	player.set_can_move(false)
	player.set_physics_process(false) # Mantiene la pose: sin físicas ni animación automática.
	var target: Vector3 = Vector3(seat_point.global_position.x, player.global_position.y, seat_point.global_position.z)
	var tw: Tween = create_tween()
	tw.tween_property(player, "global_position", target, sit_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_pose)
	tw.tween_property(player.visual, "scale", Vector3(1.05, 0.93, 1.0), 0.08)
	tw.tween_property(player.visual, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_after_sit)


func _pose() -> void:
	if sit_sfx != null:
		AudioManager.play_sfx(sit_sfx, sit_db, 1.0, 0.03)
	var sprite: AnimatedSprite3D = _sitter.sprite
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(sit_animation):
		sprite.flip_h = false
		sprite.play(sit_animation)


func _after_sit() -> void:
	if not set_flag_on_sit.is_empty():
		SaveManager.set_flag(set_flag_on_sit, true)
	sat_down.emit()
	if sit_lines.is_empty():
		return
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null:
		box.start_dialogue(DialogueBox.build_lines(sit_lines, speaker_name), self)
