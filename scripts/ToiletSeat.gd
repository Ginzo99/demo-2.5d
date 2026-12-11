class_name ToiletSeat
extends Interactable
## Váter: el Player camina hasta él, se da la vuelta, se sienta (pose `sit_animation` si existe en
## sus SpriteFrames; si no, se hunde en la taza), empieza PushBarMinigame y, al terminar, se levanta
## y comenta el resultado.
## Durante la secuencia el Player no tiene físicas (como en WakeUpSequence).

signal sat_down
signal minigame_finished(perfect: bool)
signal stood_up

enum State { IDLE, WALKING, SITTING, PLAYING, STANDING }

@export_group("Nodos")
@export var minigame: PushBarMinigame
## Punto delante del váter donde el Player se coloca antes de sentarse.
@export var stand_point: Marker3D
## Punto (en el suelo) bajo el centro del asiento: ahí queda el plano del sprite al sentarse.
@export var seat_point: Marker3D
## Nodo que encuadra la cámara mientras está sentado (normalmente el propio váter).
@export var focus_target: Node3D
## Si se deja vacío se usa la cámara activa (Camera25D).
@export var camera: Camera25D

@export_group("Animación")
@export var walk_speed: float = 1.6
## Animación sentado de frente (SpriteFrames del Player). Vacío o inexistente = modo «hundirse».
@export var sit_animation: StringName = &"sit_down"
## Con pose sentada: el plano del sprite se adelanta respecto a seat_point (hacia la cámara)
## para que las piernas queden delante de la taza.
@export var sit_forward: float = 0.32
## Con pose sentada: altura de los pies del sprite sobre el suelo.
@export var sit_lift: float = 0.0
## Sin pose sentada: cuánto baja el sprite (la cadera queda a la altura del asiento).
@export var sit_drop: float = 0.42
@export var sit_duration: float = 0.55
@export var stand_duration: float = 0.5
## Aplastamiento del sprite en cada acierto (esfuerzo).
@export var strain_squash: float = 0.05

@export_group("Textos")
@export var speaker_name: String = "Evan"
## Antes de sentarse (opcional).
@export var intro_lines: PackedStringArray = PackedStringArray()
@export var perfect_lines: PackedStringArray = PackedStringArray(["S_BATHROOM_TOILET_PERFECT_LINES_01"])
@export var fail_lines: PackedStringArray = PackedStringArray(["S_BATHROOM_TOILET_FAIL_LINES_01"])
## Flag que se activa la primera vez que se consigue un perfect.
@export var perfect_flag: String = "toilet_perfect"

@export_group("Audio")
@export var sit_sfx: AudioStream = preload("res://assets/audio/sfx/sit_cloth.ogg")
@export var flush_sfx: AudioStream = preload("res://assets/audio/sfx/toilet_flush.ogg")
var _state: State = State.IDLE
var _sitter: PlayerController = null
var _tween: Tween
var _strain_tween: Tween


func _init() -> void:
	prompt_text = "PROMPT_SIT"


func _ready() -> void:
	super._ready()
	interacted.connect(_on_interacted)
	if minigame != null:
		minigame.finished.connect(_on_minigame_finished)
		minigame.attempt_judged.connect(_on_attempt_judged)


func is_available() -> bool:
	return super.is_available() and _state == State.IDLE


func _on_interacted(player: PlayerController) -> void:
	if minigame == null or stand_point == null or seat_point == null or player.visual == null:
		push_error("ToiletSeat: asigna minigame, stand_point y seat_point (y el Player necesita 'visual').")
		return
	_sitter = player
	_state = State.WALKING
	player.set_can_move(false)
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if not intro_lines.is_empty() and box != null and box.start_dialogue(DialogueBox.build_lines(intro_lines, speaker_name), focus_target):
		box.dialogue_finished.connect(_walk_to_toilet, CONNECT_ONE_SHOT)
	else:
		_walk_to_toilet()


func _walk_to_toilet() -> void:
	_sitter.set_can_move(false) # El DialogueBox lo devuelve a true al cerrar.
	var from: Vector3 = _sitter.global_position
	var to: Vector3 = Vector3(stand_point.global_position.x, from.y, stand_point.global_position.z)
	var dist: float = from.distance_to(to)
	_play_walk(to - from)
	_kill(_tween)
	_tween = create_tween()
	if dist > 0.02:
		_tween.tween_property(_sitter, "global_position", to, dist / maxf(walk_speed, 0.1))
	_tween.tween_callback(_sitter.face.bind(PlayerController.FACING_UP))
	_tween.tween_interval(0.25)
	_tween.tween_callback(_sitter.face.bind(PlayerController.FACING_DOWN)) # Se da la vuelta.
	_tween.tween_interval(0.3)
	_tween.tween_callback(_sit_down)


func _sit_down() -> void:
	_state = State.SITTING
	AudioManager.play_sfx(sit_sfx)
	var seat: Vector3 = seat_point.global_position
	var visual: Node3D = _sitter.visual
	var posed: bool = _has_sit_pose()
	var forward: Vector3 = seat_point.global_basis.z.normalized() * (sit_forward if posed else 0.0)
	var target: Vector3 = Vector3(seat.x + forward.x, _sitter.global_position.y, seat.z + forward.z)
	_kill(_tween)
	_tween = create_tween()
	_tween.tween_property(_sitter, "global_position", target, sit_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if posed:
		# Baja un poco y, al tocar el asiento, cambia a la pose sentada.
		_tween.parallel().tween_property(visual, "position:y", -0.06, sit_duration * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_callback(_set_sit_pose.bind(true))
		_tween.tween_property(visual, "position:y", sit_lift, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_tween.parallel().tween_property(visual, "position:y", -sit_drop, sit_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Aterriza en el asiento: aplastamiento y rebote.
	_tween.tween_property(visual, "scale", Vector3(1.05, 0.93, 1.0), 0.08)
	_tween.tween_property(visual, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.35)
	_tween.tween_callback(_start_minigame)
	var cam: Camera25D = _get_camera()
	if cam != null:
		cam.set_dialogue_framing(true, focus_target if focus_target != null else self)


func _start_minigame() -> void:
	_state = State.PLAYING
	sat_down.emit()
	minigame.follow_target = _sitter
	minigame.start()


func _on_attempt_judged(hit: bool, _attempt: int) -> void:
	if _state != State.PLAYING or _sitter == null:
		return
	var visual: Node3D = _sitter.visual
	_kill(_strain_tween)
	_strain_tween = create_tween()
	if not hit:
		# Se encoge y tiembla un poco.
		_strain_tween.tween_property(visual, "position:x", 0.02, 0.04)
		_strain_tween.tween_property(visual, "position:x", -0.02, 0.06)
		_strain_tween.tween_property(visual, "position:x", 0.0, 0.04)
	else:
		_strain_tween.tween_property(visual, "scale", Vector3(1.0 + strain_squash * 0.6, 1.0 - strain_squash, 1.0), 0.05)
		_strain_tween.tween_property(visual, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_minigame_finished(perfect: bool) -> void:
	if _state != State.PLAYING:
		return
	_state = State.STANDING
	minigame_finished.emit(perfect)
	if perfect and not perfect_flag.is_empty():
		SaveManager.set_flag(perfect_flag, true)
	AudioManager.play_sfx(flush_sfx)
	var visual: Node3D = _sitter.visual
	var stand: Vector3 = Vector3(stand_point.global_position.x, _sitter.global_position.y, stand_point.global_position.z)
	_kill(_strain_tween)
	_kill(_tween)
	visual.scale = Vector3.ONE
	visual.position.x = 0.0
	_tween = create_tween()
	_tween.tween_interval(0.3)
	_tween.tween_property(visual, "scale", Vector3(1.04, 0.95, 1.0), 0.1)
	_tween.tween_property(visual, "scale", Vector3.ONE, 0.1)
	_tween.tween_callback(_set_sit_pose.bind(false))
	_tween.tween_property(visual, "position:y", 0.0, stand_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_sitter, "global_position", stand, stand_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_after_stand.bind(perfect))


func _after_stand(perfect: bool) -> void:
	_sitter.visual.position = Vector3.ZERO
	_sitter.visual.scale = Vector3.ONE
	_sitter.velocity = Vector3.ZERO
	_sitter.set_physics_process(true)
	var cam: Camera25D = _get_camera()
	if cam != null:
		cam.set_dialogue_framing(false)
	var lines: PackedStringArray = perfect_lines if perfect else fail_lines
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if not lines.is_empty() and box != null and box.start_dialogue(DialogueBox.build_lines(lines, speaker_name), focus_target):
		box.dialogue_finished.connect(_finish, CONNECT_ONE_SHOT)
	else:
		_finish()


func _finish() -> void:
	_state = State.IDLE
	_sitter.set_can_move(true)
	stood_up.emit()


func _has_sit_pose() -> bool:
	var sprite: AnimatedSprite3D = _sitter.sprite if _sitter != null else null
	return sprite != null and sprite.sprite_frames != null and not String(sit_animation).is_empty() 		and sprite.sprite_frames.has_animation(sit_animation)


## true: pose sentada de frente. false: vuelve al reposo de frente.
func _set_sit_pose(sitting: bool) -> void:
	var sprite: AnimatedSprite3D = _sitter.sprite if _sitter != null else null
	if sprite == null:
		return
	if sitting:
		if _has_sit_pose():
			sprite.flip_h = false
			sprite.play(sit_animation)
	else:
		_sitter.face(PlayerController.FACING_DOWN)


## Reproduce el ciclo de caminar en la dirección del movimiento (las físicas están apagadas).
func _play_walk(dir: Vector3) -> void:
	var sprite: AnimatedSprite3D = _sitter.sprite
	if sprite == null or dir.length() < 0.02:
		return
	var anim: StringName = &"walk_down"
	if absf(dir.x) >= absf(dir.z):
		anim = &"walk_side"
		sprite.flip_h = dir.x < 0.0
	else:
		anim = &"walk_down" if dir.z > 0.0 else &"walk_up"
		sprite.flip_h = false
	sprite.speed_scale = 1.0
	sprite.play(anim)


func _get_camera() -> Camera25D:
	if camera == null:
		camera = get_viewport().get_camera_3d() as Camera25D
	return camera


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
