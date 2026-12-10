class_name WakeUpSequence
extends Node
## Cinemáticas de la cama, animadas con una marioneta articulada en la cadera (BedPuppet):
## · Noche (sin `woke_up_flag`): negro + pensamientos → [E] Levantarse → se despereza, aparta la manta,
##   se incorpora, se sienta en el borde balanceando los pies, salta al suelo → monólogo → guía WASD.
## · Ir a dormir (`sleep_action`, disponible con `sleep_ready_flag`): sube a la cama, se tumba, se tapa,
##   cierra los ojos → `sleep_delay` s → fundido a negro → «CAPÍTULO 1» / «Viernes otra vez» (`slept_flag`).
## · Mañana (`slept_flag` sin `morning_flag`): fundido → [E] Levantarse → misma animación → monólogo.

signal wake_prompt_shown
signal wake_started
signal woke_up
signal fell_asleep
signal chapter_started
signal sequence_finished

enum State { INACTIVE, THOUGHTS, SLEEPING, WAITING_INPUT, WAKING, MONOLOGUE, GOING_TO_BED, DONE }
enum Mode { NIGHT, MORNING }

## Tumbado: torso con la cabeza hacia -X (algo levantada por la almohada), piernas hacia +X.
const LYING_TORSO: float = PI * 0.5 - 0.07
const LYING_LEGS: float = PI * 0.5
## Piernas algo encogidas (escorzo) al tumbarse: así los pies no sobresalen por los pies de la cama.
const LYING_LEGS_LENGTH: float = 0.76
## Piernas a medio bajar (mientras se arrastra hasta el borde).
const LEGS_HALF: float = 0.55
## Sentado: un pelín inclinado hacia delante.
const SIT_TORSO: float = -0.06
## Piernas colgando del borde (escorzo de las rodillas dobladas).
const EDGE_LEGS_LENGTH: float = 0.6
const CINEMATIC_FACING: StringName = &"down"

@export_group("Flags")
@export var woke_up_flag: String = "woke_up"
## Habilita «Dormir» (p. ej. tras lavarse los dientes).
@export var sleep_ready_flag: String = "teeth_brushed"
## Se pone al dormirse (empieza el capítulo 1).
@export var slept_flag: String = "chapter1_started"
## Se pone al levantarse por la mañana.
@export var morning_flag: String = "chapter1_woke_up"

@export_group("Nodos")
@export var player: PlayerController
@export var camera: Camera25D
## Si se deja vacío se busca el DialogueBox de la escena.
@export var dialogue_box: DialogueBox
## Pies del Player tumbado (la cadera queda hacia -X y la cabeza en la almohada).
@export var sleep_point: Marker3D
## X/Z de la cadera sentado en el borde de la cama.
@export var sit_point: Marker3D
## Posición de pie junto a la cama (fuera de su colisión).
@export var wake_point: Marker3D
## Control raíz del aviso «[E] Levantarse».
@export var prompt: Control
## Pensamientos sobre negro antes del primer despertar (opcional).
@export var thoughts: BlackScreenThoughts
## Manta: se dobla hacia los pies (escala x) al levantarse y se despliega al acostarse.
@export var blanket: Node3D
## Lo que mira al levantarse (la ventana): encuadre del monólogo (opcional).
@export var look_target: Node3D
## Guía de movimiento tras el primer despertar (opcional).
@export var tutorial: MovementTutorial
## Interacción «Dormir» de la cama (opcional).
@export var sleep_action: Interactable
## Interactuables de la cama que se apagan mientras «Dormir» está disponible.
@export var sleep_blocked: Array[Interactable] = []
## Flecha guía de la cama: se apaga en cuanto se va a dormir (opcional).
@export var sleep_arrow: GuideArrow

@export_group("Postura")
## Tumbado (de perfil, boca arriba): altura de la cadera sobre sleep_point, para que la espalda
## quede apoyada en el colchón y solo asomen cabeza y pecho sobre la manta.
@export var lie_lift: float = -0.03
## Desplaza el cuerpo tumbado hacia la almohada (-X) para que los pies no atraviesen el piecero.
@export var lie_shift: float = 0.05
## Adelanta el cuerpo tumbado hacia la cámara (+Z), al centro de la almohada.
@export var lie_forward: float = 0.1
## Duración del giro perfil ↔ frente.
@export var turn_duration: float = 0.22
## Cuánto se adelanta la cadera (hacia cámara) respecto a sit_point al sentarse en el borde.
@export var edge_forward: float = 0.14
## La cadera baja un poco al sentarse en el borde (el colchón se hunde).
@export var edge_sink: float = 0.03

@export_group("Tiempos")
@export var black_hold: float = 0.8
@export var fade_in_duration: float = 3.2
@export var prompt_delay: float = 1.6
@export var prompt_fade: float = 0.5
@export var stir_count: int = 2
@export var stir_duration: float = 1.6
@export var pause_after_stir: float = 0.5
@export var blanket_duration: float = 1.1
@export var sit_up_duration: float = 1.6
@export var stretch_duration: float = 1.3
@export var scoot_duration: float = 0.9
@export var swing_duration: float = 0.7
## Sentado en el borde, balanceando los pies.
@export var sit_hold: float = 1.6
@export var step_down_duration: float = 0.55
@export var pause_before_monologue: float = 0.5
## Velocidad al caminar hasta la cama (m/s).
@export var walk_speed: float = 1.6
@export var climb_duration: float = 0.6
@export var lie_down_duration: float = 1.5
## Segundos tumbado antes del fundido a negro.
@export var sleep_delay: float = 5.0
@export var sleep_fade: float = 2.2
## Negro tras el rótulo, antes de abrir los ojos.
@export var morning_black: float = 0.8

@export_group("Manta")
@export_range(0.1, 1.0) var blanket_folded_scale: float = 0.3

@export_group("Textos")
@export var black_thoughts: PackedStringArray = PackedStringArray([
	"...",
	"Mmm... ¿Qué hora es?",
	"Todo está en silencio...",
	"¿Cuánto tiempo llevo durmiendo?",
])
@export var monologue_speaker: String = "Evan"
@export var monologue_lines: PackedStringArray = PackedStringArray([
	"(Por la rendija de las cortinas no entra nada de luz...)",
	"(Un momento... ¿Ya es de noche?)",
	"(Me eché un rato después de comer... y he dormido todo el día.)",
	"(Genial. Y mañana tengo clase a primera hora.)",
	"(Bueno... Primero, a ver qué me he perdido.)",
])
@export var sleep_lines: PackedStringArray = PackedStringArray([
	"(A la cama... aunque después de dormir todo el día no tengo ni pizca de sueño.)",
	"(Bueno. Cierro los ojos y ya está.)",
])
@export var chapter_title: String = "CHAPTER_1_TITLE"
@export var chapter_time: String = "CHAPTER_1_TIME"
@export var morning_lines: PackedStringArray = PackedStringArray([
	"(Mmm... ¿Ya es de día?)",
	"(Las siete y media... Al final sí que me he dormido.)",
	"(Hoy hay clase. Venga, Evan... arriba.)",
])
## Autoguarda al terminar cada cinemática y al empezar el capítulo.
@export var autosave_on_finish: bool = true

var _state: State = State.INACTIVE
var _mode: Mode = Mode.NIGHT
var _tween: Tween
var _prompt_tween: Tween
var _breath_tween: Tween
var _puppet: BedPuppet


func _ready() -> void:
	Interactable.ensure_interact_action()
	if prompt != null:
		prompt.hide()
	if not _has_required_nodes():
		return
	if sleep_action != null:
		sleep_action.interacted.connect(_on_sleep_action)
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)

	if not _flag(woke_up_flag):
		_mode = Mode.NIGHT
		_state = State.THOUGHTS
		FadeOverlay.hold_black(self)
		_put_to_sleep()
		_tween = create_tween()
		_tween.tween_interval(black_hold)
		_tween.tween_callback(_play_thoughts)
	elif _flag(slept_flag) and not _flag(morning_flag):
		# Partida guardada durante la noche: se despierta ya de mañana.
		_mode = Mode.MORNING
		_state = State.THOUGHTS
		FadeOverlay.hold_black(self)
		_put_to_sleep()
		_tween = create_tween()
		_tween.tween_interval(morning_black)
		_tween.tween_callback(_begin_fade_in)
	else:
		_state = State.DONE
		_set_blanket_fold(1.0)
	_refresh_sleep_action()


func _unhandled_input(event: InputEvent) -> void:
	if _state != State.WAITING_INPUT:
		return
	if event.is_action_pressed(Interactable.INTERACT_ACTION) and not event.is_echo():
		get_viewport().set_input_as_handled()
		_start_wake_up()


func is_playing() -> bool:
	return _state != State.INACTIVE and _state != State.DONE


func _flag(key: String) -> bool:
	return not key.is_empty() and SaveManager.get_flag(key, false) == true


func _has_required_nodes() -> bool:
	if player == null or sleep_point == null or sit_point == null or wake_point == null:
		push_error("WakeUpSequence: asigna player, sleep_point, sit_point y wake_point.")
		return false
	if player.visual == null:
		push_error("WakeUpSequence: el Player no tiene nodo 'visual' asignado.")
		return false
	return true


# ------------------------------------------------------------- Marioneta y posturas

func _ensure_puppet() -> BedPuppet:
	if _puppet == null or not is_instance_valid(_puppet):
		_puppet = BedPuppet.create(player.sprite)
		# Hijo de este Node (no 3D): su transform es global y no depende del Player.
		add_child(_puppet)
	_puppet.blanket_top_y = _blanket_top_y()
	return _puppet


## Altura mundial de la cara superior de la manta (las piernas se recortan por encima de ella).
func _blanket_top_y() -> float:
	if blanket == null:
		return 1.0e6
	var top: float = -1.0e6
	var nodes: Array[Node] = blanket.find_children("*", "MeshInstance3D", true, false)
	nodes.append(blanket)
	for node: Node in nodes:
		if not node is MeshInstance3D:
			continue
		var mesh: MeshInstance3D = node as MeshInstance3D
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		top = maxf(top, box.end.y)
	return top if top > -1.0e5 else 1.0e6


func _show_puppet(on: bool) -> void:
	if on:
		_ensure_puppet().show()
	elif _puppet != null:
		_puppet.hide()
	player.visual.visible = not on


func _hip_height() -> float:
	return _ensure_puppet().get_hip_height()


func _lie_hip() -> Vector3:
	return sleep_point.global_position + Vector3(-_hip_height() - lie_shift, lie_lift, lie_forward)


## Sentado en la cama con las piernas estiradas.
func _bed_sit_hip() -> Vector3:
	return _lie_hip() + Vector3(0.0, 0.08 - lie_lift, 0.0)


## Sentado en el borde con las piernas aún sobre el colchón.
func _edge_up_hip() -> Vector3:
	var p: Vector3 = sit_point.global_position
	return Vector3(p.x, _bed_sit_hip().y, p.z + edge_forward)


## Sentado en el borde con las piernas colgando.
func _edge_hip() -> Vector3:
	return _edge_up_hip() - Vector3(0.0, 0.05 + edge_sink, 0.0)


func _stand_hip() -> Vector3:
	return wake_point.global_position + Vector3(0.0, _hip_height(), 0.0)


## Coloca la cadera; el Player (oculto) la sigue para que la cámara acompañe.
func _set_hip(pos: Vector3) -> void:
	_ensure_puppet().global_position = pos
	player.global_position = Vector3(pos.x, maxf(pos.y - _hip_height(), 0.0), pos.z)


func _pose(torso: float, legs: float, legs_len: float) -> void:
	var p: BedPuppet = _ensure_puppet()
	p.torso_angle = torso
	p.legs_angle = legs
	p.legs_length = legs_len
	p.torso_stretch = 1.0


func _put_to_sleep() -> void:
	_lock_player()
	_show_puppet(true)
	_pose(LYING_TORSO, LYING_LEGS, LYING_LEGS_LENGTH)
	_puppet.side_view = true
	_puppet.turn_scale = 1.0
	_puppet.eyes_closed = true
	_set_hip(_lie_hip())
	_set_blanket_fold(0.0)
	_puppet.legs_covered = true
	_start_breathing()
	if camera != null:
		camera.set_dialogue_framing(true, null) # Encuadre cercano sobre la cama.
		camera.snap_to_target()


func _lock_player() -> void:
	player.set_can_move(false)
	player.set_physics_process(false) # Sin gravedad ni colisiones durante la cinemática.
	player.velocity = Vector3.ZERO


func _start_breathing() -> void:
	_kill(_breath_tween)
	_breath_tween = create_tween().set_loops()
	_breath_tween.tween_property(_ensure_puppet(), "breath", 0.03, 1.5).set_trans(Tween.TRANS_SINE)
	_breath_tween.tween_property(_puppet, "breath", 0.0, 1.7).set_trans(Tween.TRANS_SINE)


## Se gira entre perfil y frente aplastándose como una carta (cambia de vista a mitad).
func _turn(t: float, to_side: bool) -> void:
	var p: BedPuppet = _ensure_puppet()
	if t >= 0.5 and p.side_view != to_side:
		p.side_view = to_side
	p.turn_scale = absf(cos(t * PI)) * 0.85 + 0.15 if t < 1.0 else 1.0


func _stop_breathing() -> void:
	_kill(_breath_tween)
	if _puppet != null:
		_puppet.breath = 0.0


# ------------------------------------------------------------- Despertar

func _play_thoughts() -> void:
	if thoughts != null and not black_thoughts.is_empty():
		thoughts.finished.connect(_begin_fade_in, CONNECT_ONE_SHOT)
		thoughts.play(black_thoughts)
	else:
		_begin_fade_in()


func _begin_fade_in() -> void:
	_state = State.SLEEPING
	FadeOverlay.release_hold(fade_in_duration)
	_kill(_tween)
	_tween = create_tween()
	_tween.tween_interval(fade_in_duration * 0.6 + prompt_delay)
	_tween.tween_callback(_show_prompt)


func _show_prompt() -> void:
	_state = State.WAITING_INPUT
	if prompt != null:
		_kill(_prompt_tween)
		prompt.modulate.a = 0.0
		prompt.show()
		_prompt_tween = create_tween()
		_prompt_tween.tween_property(prompt, "modulate:a", 1.0, prompt_fade)
		_prompt_tween.tween_callback(_pulse_prompt)
	wake_prompt_shown.emit()


func _pulse_prompt() -> void:
	_prompt_tween = create_tween().set_loops()
	_prompt_tween.tween_property(prompt, "modulate:a", 0.55, 0.8).set_trans(Tween.TRANS_SINE)
	_prompt_tween.tween_property(prompt, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)


func _hide_prompt() -> void:
	if prompt == null:
		return
	_kill(_prompt_tween)
	_prompt_tween = create_tween()
	_prompt_tween.tween_property(prompt, "modulate:a", 0.0, prompt_fade * 0.5)
	_prompt_tween.tween_callback(prompt.hide)


func _start_wake_up() -> void:
	_state = State.WAKING
	_hide_prompt()
	wake_started.emit()
	var p: BedPuppet = _ensure_puppet()
	_kill(_tween)
	_tween = create_tween()
	# 1. Se remueve bajo la manta y abre los ojos (parpadeo).
	_tween.tween_method(_stir, 0.0, 1.0, stir_duration)
	_tween.tween_callback(_set_eyes.bind(false))
	_tween.tween_interval(0.25)
	_tween.tween_callback(_set_eyes.bind(true))
	_tween.tween_interval(0.14)
	_tween.tween_callback(_set_eyes.bind(false))
	_tween.tween_interval(pause_after_stir)
	# 2. Aparta la manta hacia los pies.
	# Las piernas siguen recortadas hasta que la manta se ha apartado del todo (así la rodilla no asoma).
	_tween.tween_method(_set_blanket_fold, 0.0, 1.0, blanket_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void: p.legs_covered = false)
	_tween.tween_callback(_stop_breathing)
	# 3. Se incorpora (la cadera es el eje: las piernas se quedan estiradas en la cama).
	_tween.tween_property(p, "torso_angle", SIT_TORSO, sit_up_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(_set_hip, _lie_hip(), _bed_sit_hip(), sit_up_duration).set_trans(Tween.TRANS_SINE)
	# 4. Bosteza y se despereza.
	_tween.tween_method(_stretch, 0.0, 1.0, stretch_duration)
	# 5. Se arrastra hasta el borde y deja caer las piernas.
	# (se gira hacia la cámara y las piernas van bajando mientras se arrastra).
	_tween.tween_method(_turn.bind(false), 0.0, 1.0, turn_duration)
	_tween.tween_method(_scoot.bind(_bed_sit_hip(), _edge_up_hip()), 0.0, 1.0, scoot_duration)
	_tween.parallel().tween_property(p, "legs_angle", LEGS_HALF, scoot_duration).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(p, "legs_length", 0.8, scoot_duration).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(p, "legs_angle", 0.0, swing_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(p, "legs_length", EDGE_LEGS_LENGTH, swing_duration).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_method(_set_hip, _edge_up_hip(), _edge_hip(), swing_duration).set_trans(Tween.TRANS_SINE)
	# 6. Sentado en el borde, aún medio dormido, balanceando los pies.
	_tween.tween_method(_dangle, 0.0, 1.0, sit_hold)
	# 7. Salta al suelo con un pequeño amortiguado.
	_tween.tween_method(_hop.bind(_edge_hip(), _stand_hip(), EDGE_LEGS_LENGTH, 1.0), 0.0, 1.0, step_down_duration)
	_tween.tween_method(_land.bind(_stand_hip()), 0.0, 1.0, 0.3)
	_tween.tween_callback(_swap_to_player)
	_tween.tween_callback(_look_outside)
	_tween.tween_interval(pause_before_monologue)
	_tween.tween_callback(_on_wake_animation_finished)


func _set_eyes(closed: bool) -> void:
	_ensure_puppet().eyes_closed = closed


## Se remueve bajo la manta (cuerpo tumbado).
func _stir(t: float) -> void:
	var wave: float = sin(t * PI * float(stir_count) * 2.0) * sin(t * PI)
	var p: BedPuppet = _ensure_puppet()
	p.torso_angle = LYING_TORSO + wave * 0.05
	p.legs_angle = LYING_LEGS - wave * 0.04
	_set_hip(_lie_hip() + Vector3(0.0, absf(wave) * 0.02, 0.0))


## Bostezo: estira la espalda echándose un poco atrás y vuelve.
func _stretch(t: float) -> void:
	var k: float = sin(t * PI)
	var p: BedPuppet = _ensure_puppet()
	p.torso_stretch = 1.0 + 0.07 * k
	p.torso_angle = SIT_TORSO + 0.12 * k
	p.breath = 0.04 * k


## Se desplaza sentado en dos «saltitos» de culo.
func _scoot(t: float, from: Vector3, to: Vector3) -> void:
	var eased: float = smoothstep(0.0, 1.0, t)
	var bump: float = absf(sin(t * TAU)) * 0.025
	_set_hip(from.lerp(to, eased) + Vector3(0.0, bump, 0.0))
	_ensure_puppet().torso_angle = SIT_TORSO - 0.06 * sin(t * PI)


## Sentado en el borde: los pies se balancean y el cuerpo respira.
func _dangle(t: float) -> void:
	var p: BedPuppet = _ensure_puppet()
	var fade: float = 1.0 - smoothstep(0.7, 1.0, t)
	p.legs_angle = sin(t * TAU * 2.0) * 0.09 * fade
	p.breath = (0.5 - 0.5 * cos(t * TAU)) * 0.03
	p.torso_angle = SIT_TORSO + sin(t * TAU) * 0.02


## Salto entre dos alturas de cadera con arco; el torso se inclina hacia delante a mitad.
func _hop(t: float, from: Vector3, to: Vector3, len_from: float, len_to: float) -> void:
	var eased: float = smoothstep(0.0, 1.0, t)
	var arc: float = sin(t * PI) * 0.06
	_set_hip(from.lerp(to, eased) + Vector3(0.0, arc, 0.0))
	var p: BedPuppet = _ensure_puppet()
	p.legs_length = lerpf(len_from, len_to, eased)
	p.legs_angle = 0.0
	p.torso_angle = SIT_TORSO * (1.0 - eased) - 0.14 * sin(t * PI)


## Amortigua la caída: la cadera baja y las piernas se doblan (los pies no se mueven).
func _land(t: float, hip: Vector3) -> void:
	var dip: float = sin(t * PI) * 0.045
	_set_hip(hip - Vector3(0.0, dip, 0.0))
	var p: BedPuppet = _ensure_puppet()
	p.legs_length = 1.0 - dip / _hip_height()
	p.torso_angle = -0.1 * sin(t * PI)


func _swap_to_player() -> void:
	_stop_breathing()
	_show_puppet(false)
	player.global_position = wake_point.global_position
	player.face(CINEMATIC_FACING)


func _set_blanket_fold(fold: float) -> void:
	if blanket != null:
		blanket.scale = Vector3(lerpf(1.0, blanket_folded_scale, fold), 1.0, 1.0)


func _look_outside() -> void:
	player.face(PlayerController.FACING_UP)
	if camera != null and look_target != null:
		camera.set_dialogue_framing(true, look_target)


func _on_wake_animation_finished() -> void:
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	SaveManager.set_flag(morning_flag if _mode == Mode.MORNING else woke_up_flag, true)
	woke_up.emit()

	_state = State.MONOLOGUE
	var box: DialogueBox = _resolve_dialogue_box()
	var source: PackedStringArray = morning_lines if _mode == Mode.MORNING else monologue_lines
	var lines: Array[Dictionary] = DialogueBox.build_lines(source, monologue_speaker)
	if box != null and not lines.is_empty() and box.start_dialogue(lines, look_target):
		box.dialogue_finished.connect(_finish, CONNECT_ONE_SHOT)
	else:
		_finish()


func _finish() -> void:
	_state = State.DONE
	FadeOverlay.ensure_visible() # Red de seguridad: nunca terminar con la pantalla cubierta.
	_show_puppet(false)
	player.set_physics_process(true)
	player.set_can_move(true)
	if camera != null:
		camera.set_dialogue_framing(false)
	if autosave_on_finish:
		SaveManager.autosave()
	if tutorial != null and _mode == Mode.NIGHT:
		tutorial.start()
	_refresh_sleep_action()
	sequence_finished.emit()


# ------------------------------------------------------------- Ir a dormir

func _refresh_sleep_action() -> void:
	var available: bool = _state == State.DONE and _flag(sleep_ready_flag) and not _flag(slept_flag)
	if sleep_action != null:
		sleep_action.enabled = available
	for it: Interactable in sleep_blocked:
		if it != null:
			it.enabled = not available


func _on_sleep_action(_p: PlayerController) -> void:
	if _state != State.DONE:
		return
	_state = State.GOING_TO_BED
	_refresh_sleep_action()
	if sleep_arrow != null:
		sleep_arrow.suppress(true)
	player.set_can_move(false)
	player.velocity = Vector3.ZERO
	await _say(sleep_lines)
	_lock_player()
	if camera != null:
		camera.set_dialogue_framing(true, null)
	await _walk_to(wake_point.global_position)
	player.face(CINEMATIC_FACING)

	# De pie junto a la cama → marioneta.
	_show_puppet(true)
	_pose(0.0, 0.0, 1.0)
	_puppet.side_view = false
	_puppet.turn_scale = 1.0
	_puppet.eyes_closed = false
	_set_hip(_stand_hip())
	var p: BedPuppet = _puppet
	_kill(_tween)
	_tween = create_tween()
	# 1. Coge impulso y se sube al borde.
	_tween.tween_method(_land.bind(_stand_hip()), 0.0, 1.0, 0.25)
	_tween.tween_method(_hop.bind(_stand_hip(), _edge_hip(), 1.0, EDGE_LEGS_LENGTH), 0.0, 1.0, climb_duration)
	_tween.tween_method(_dangle, 0.4, 1.0, 0.7)
	# 2. Bostezo.
	_tween.tween_method(_stretch, 0.0, 1.0, stretch_duration)
	# 3. Sube las piernas a la cama y se echa hacia atrás.
	_tween.tween_property(p, "legs_angle", LEGS_HALF, swing_duration).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(p, "legs_length", 0.8, swing_duration).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_method(_set_hip, _edge_hip(), _edge_up_hip(), swing_duration).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_turn.bind(true), 0.0, 1.0, turn_duration)
	_tween.tween_method(_scoot.bind(_edge_up_hip(), _bed_sit_hip()), 0.0, 1.0, scoot_duration)
	_tween.parallel().tween_property(p, "legs_angle", LYING_LEGS, scoot_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(p, "legs_length", LYING_LEGS_LENGTH, scoot_duration).set_trans(Tween.TRANS_SINE)
	# 4. Se tumba despacio.
	_tween.tween_property(p, "torso_angle", LYING_TORSO, lie_down_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_method(_set_hip, _bed_sit_hip(), _lie_hip(), lie_down_duration).set_trans(Tween.TRANS_SINE)
	# 5. Se tapa con la manta, se acomoda y cierra los ojos.
	_tween.tween_method(_set_blanket_fold, 1.0, 0.0, blanket_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void: p.legs_covered = true)
	_tween.tween_method(_stir, 0.0, 0.5, 0.8)
	_tween.tween_callback(_set_eyes.bind(true))
	_tween.tween_interval(0.5)
	_tween.tween_callback(_set_eyes.bind(false))
	_tween.tween_interval(0.35)
	_tween.tween_callback(_set_eyes.bind(true))
	_tween.tween_callback(_start_breathing)
	_tween.tween_callback(fell_asleep.emit)
	# 6. Unos segundos dormido... y fundido a negro.
	_tween.tween_interval(sleep_delay)
	_tween.tween_callback(_start_chapter)


func _walk_to(target: Vector3) -> void:
	var from: Vector3 = player.global_position
	var flat: Vector3 = Vector3(target.x - from.x, 0.0, target.z - from.z)
	var distance: float = flat.length()
	if distance < 0.05:
		return
	player.animate_walk(flat.normalized() * player.move_speed)
	var walk: Tween = create_tween()
	walk.tween_property(player, "global_position", Vector3(target.x, from.y, target.z), distance / walk_speed)
	await walk.finished


func _start_chapter() -> void:
	_state = State.THOUGHTS
	await FadeOverlay.fade_out(sleep_fade)
	FadeOverlay.hold_black(self)
	_mode = Mode.MORNING
	SaveManager.set_flag(slept_flag, true)
	await get_tree().create_timer(0.8).timeout
	var card: ChapterCard = ChapterCard.show_card(get_tree(), tr(chapter_title), tr(chapter_time))
	chapter_started.emit()
	await card.finished
	if autosave_on_finish:
		SaveManager.autosave()
	_kill(_tween)
	_tween = create_tween()
	_tween.tween_interval(morning_black)
	_tween.tween_callback(_begin_fade_in)


func _say(lines: PackedStringArray) -> void:
	var box: DialogueBox = _resolve_dialogue_box()
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, monologue_speaker), null):
		await box.dialogue_finished


# ------------------------------------------------------------- Estado

func _on_flag_changed(_key: String, _value: Variant) -> void:
	_refresh_sleep_action()


## Partida cargada en mitad de la cinemática: SaveManager recoloca al Player tras _ready(); se vuelve a acostar.
func _on_game_loaded(_slot: String) -> void:
	if _state == State.SLEEPING or _state == State.WAITING_INPUT or _state == State.THOUGHTS:
		_put_to_sleep()
	elif _state == State.DONE:
		_set_blanket_fold(1.0)
	_refresh_sleep_action()


func _resolve_dialogue_box() -> DialogueBox:
	if dialogue_box == null or not is_instance_valid(dialogue_box):
		dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	return dialogue_box


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
