class_name WakeUpSequence
extends Node
## Cinemáticas de la cama, animadas con una marioneta articulada en la cadera (BedPuppet):
## · Noche (sin `woke_up_flag`): negro + pensamientos → [E] Levantarse → se despereza, aparta la manta,
##   se incorpora, se sienta en el borde balanceando los pies, salta al suelo → monólogo → guía WASD.
## · Ir a dormir (`sleep_action`, disponible con `sleep_ready_flag`): sube a la cama, se tumba, se tapa,
##   cierra los ojos → `sleep_delay` s → fundido a negro → «CAPÍTULO 1» / «Viernes otra vez» (`slept_flag`).
## · Mañana (`slept_flag` sin `morning_flag`): fundido → [E] Levantarse → misma animación → monólogo.
## · Noche de vuelta a casa (`evening_ready_flag` sin `evening_slept_flag`): al entrar, Evan piensa
##   (`evening_lines`) y se acuesta solo con la misma animación → `evening_sleep_delay` s → glitch → negro →
##   siguiente vuelta del bucle (TimeLoop) → vuelve a despertar por la mañana en el mismo viernes.
## · Vuelta final (TimeLoop.TRAPPED_LOOP): despierta de golpe, se incorpora agitado, `trapped_lines` → fin.
## Todos los textos pasan por LoopText: cada vuelta usa sus variantes _LP2, _LP3... si existen.

signal wake_prompt_shown
signal wake_started
signal woke_up
signal fell_asleep
signal chapter_started
signal day_ended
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
## Noche de vuelta a casa: al entrar en el cuarto con esta flag, Evan se va a dormir solo.
@export var evening_ready_flag: String = "evening_mom_done"
## Se pone al dormirse esa noche.
@export var evening_slept_flag: String = "evening_slept"
## Si cualquiera de estas está activa, el prólogo y la mañana ya pasaron (partidas empezadas a mitad
## de día o guardados antiguos): se completan las flags de la noche y la mañana en lugar de repetirlas.
@export var day_progress_flags: PackedStringArray = PackedStringArray(["breakfast_done", "went_outside", "math_exam_done", "evening_mom_done"])
## Tareas de la mañana que se dan por hechas en ese caso (deberes guardados, mochila...: sin flechas guía).
@export var day_backfill_flags: PackedStringArray = PackedStringArray(["teeth_brushed", "homework_packed", "backpack_ready", "breakfast_done"])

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
## Manta: se aparta hacia los pies al levantarse y se despliega al acostarse. Si su malla tiene
## blend shapes (`blanket_fold_shape` / `blanket_lift_shape`) se pliega en acordeón; si no, escala x.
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
@export var blanket_duration: float = 1.35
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
## Sólo para mallas sin blend shapes: escala x de la manta apartada.
@export_range(0.1, 1.0) var blanket_folded_scale: float = 0.3
## Blend shape con la manta plegada a los pies (peso = cuánto está apartada).
@export var blanket_fold_shape: StringName = &"Apartada"
## Blend shape con el embozo despegado del cuerpo: sube y baja a mitad del gesto.
@export var blanket_lift_shape: StringName = &"Levantada"
@export_range(0.0, 1.0) var blanket_lift_amount: float = 0.85
## Momento (0-1) del gesto en que el embozo está más levantado.
@export_range(0.1, 0.9) var blanket_lift_peak: float = 0.32
## Holgura (m) hacia los pies entre el borde de la manta y el recorte de las piernas (grosor del embozo).
@export_range(0.0, 0.2) var blanket_edge_margin: float = 0.03

@export_group("Audio")
## Aparece el aviso para levantarse.
@export var prompt_sfx: AudioStream = preload("res://assets/audio/sfx/ui_open.ogg")
## Al pulsar el botón para levantarse.
@export var press_sfx: AudioStream = preload("res://assets/audio/sfx/ui_confirm.ogg")
## Se remueve bajo la manta.
@export var stir_sfx: AudioStream = preload("res://assets/audio/sfx/blanket_stir.ogg")
## Aparta la manta.
@export var blanket_sfx: AudioStream = preload("res://assets/audio/sfx/blanket_pull.ogg")
## Crujido de la cama al incorporarse y al bajar.
@export var creak_sfx: AudioStream = preload("res://assets/audio/sfx/bed_creak.ogg")
## Pies en el suelo.
@export var sit_cloth_sfx: AudioStream = preload("res://assets/audio/sfx/sit_cloth.ogg")
@export var land_sfx: AudioStream = preload("res://assets/audio/sfx/footstep_wood_1.ogg")

@export_group("Textos")
@export var black_thoughts: PackedStringArray = PackedStringArray()
@export var monologue_speaker: String = "Evan"
@export var monologue_lines: PackedStringArray = PackedStringArray()
@export var sleep_lines: PackedStringArray = PackedStringArray()
@export var chapter_title: String = "CHAPTER_1_TITLE"
## Pensamientos al entrar en el cuarto la noche de vuelta a casa (claves de textos.csv).
@export var evening_lines: PackedStringArray = PackedStringArray()
## Pausa tras entrar antes de pensar (deja terminar el fundido de la puerta).
@export var evening_delay: float = 0.6

@export_group("Bucle temporal")
## Segundos tumbado la noche de vuelta a casa antes de que empiece el glitch.
@export var evening_sleep_delay: float = 3.0
## Duración del glitch creciente antes del corte a negro.
@export var loop_glitch_duration: float = 2.8
## Silencio en negro antes de volver a despertar.
@export var loop_black_hold: float = 1.6
## Glitch residual que se disipa al abrir los ojos en una vuelta repetida.
@export var wake_glitch_level: float = 0.75
## Vuelta final: lo que piensa (y oye) al despertar sentado en la cama.
@export var trapped_lines: PackedStringArray = PackedStringArray()
@export var trapped_card_title: String = ""
@export var trapped_card_subtitle: String = ""
@export_file("*.tscn") var trapped_after_scene: String = "res://scenes/ui/MainMenu.tscn"
## Se pone al terminar el capítulo.
@export var chapter_complete_flag: String = "chapter1_complete"
@export var chapter_time: String = "CHAPTER_1_TIME"
@export var morning_lines: PackedStringArray = PackedStringArray()
## Autoguarda al terminar cada cinemática y al empezar el capítulo.
@export var autosave_on_finish: bool = true

var _state: State = State.INACTIVE
var _mode: Mode = Mode.NIGHT
var _tween: Tween
var _prompt_tween: Tween
var _breath_tween: Tween
var _puppet: BedPuppet
## Altura mundial de la manta tapada (caché para mallas con blend shapes).
var _blanket_rest_top: float = NAN
## X local del borde de la manta (cabecera) tapada y plegada (caché de los blend shapes).
var _blanket_edge_range: Vector2 = Vector2(NAN, NAN)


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
	_backfill_day_flags()

	if not chapter_complete_flag.is_empty() and _flag(chapter_complete_flag):
		# Partida guardada tras el final: solo el cartel de fin, sin repetir la escena.
		_state = State.THOUGHTS
		FadeOverlay.hold_black(self)
		_put_to_sleep()
		_show_chapter_end.call_deferred()
	elif not _flag(woke_up_flag):
		_mode = Mode.NIGHT
		_state = State.THOUGHTS
		FadeOverlay.hold_black(self)
		_put_to_sleep()
		_tween = create_tween()
		_tween.tween_interval(black_hold)
		_tween.tween_callback(_play_thoughts)
	elif _flag(slept_flag) and not _flag(morning_flag):
		# Partida guardada durante la noche (o nueva vuelta del bucle): se despierta ya de mañana.
		_mode = Mode.MORNING
		_state = State.THOUGHTS
		FadeOverlay.hold_black(self)
		_put_to_sleep()
		if TimeLoop.current_loop() >= TimeLoop.TRAPPED_LOOP:
			_play_trapped.call_deferred()
		else:
			_tween = create_tween()
			_tween.tween_interval(morning_black)
			_tween.tween_callback(_begin_fade_in)
	else:
		_state = State.DONE
		_set_blanket_fold(1.0)
		if _flag(evening_ready_flag) and not _flag(evening_slept_flag):
			_start_evening.call_deferred()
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
	var shaped: MeshInstance3D = _blanket_shaped_mesh()
	if shaped != null:
		# La AABB incluye los blend shapes (embozo levantado): se usa la forma tapada (base).
		if is_nan(_blanket_rest_top):
			var top: float = -1.0e6
			var xf: Transform3D = shaped.global_transform
			for i: int in shaped.mesh.get_surface_count():
				var verts: PackedVector3Array = shaped.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for v: Vector3 in verts:
					top = maxf(top, (xf * v).y)
			_blanket_rest_top = top
		return _blanket_rest_top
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
	_puppet.legs_covered = true
	_set_blanket_fold(0.0)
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
	if _mode == Mode.MORNING and TimeLoop.current_loop() >= 2:
		# El día vuelve a empezar: la imagen llega rota y se recompone.
		GlitchFX.set_level(wake_glitch_level)
		GlitchFX.burst(0.9, 0.5)
		GlitchFX.ramp(0.0, fade_in_duration * 0.9)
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
		_sfx(prompt_sfx, -12.0)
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
	_sfx(press_sfx, -7.0)
	wake_started.emit()
	var p: BedPuppet = _ensure_puppet()
	_kill(_tween)
	_tween = create_tween()
	# 1. Se remueve bajo la manta y abre los ojos (parpadeo).
	_tween.tween_callback(_sfx.bind(stir_sfx, -9.0))
	_tween.tween_method(_stir, 0.0, 1.0, stir_duration)
	_tween.tween_callback(_set_eyes.bind(false))
	_tween.tween_interval(0.25)
	_tween.tween_callback(_set_eyes.bind(true))
	_tween.tween_interval(0.14)
	_tween.tween_callback(_set_eyes.bind(false))
	_tween.tween_interval(pause_after_stir)
	# 2. Aparta la manta hacia los pies.
	# Las piernas siguen recortadas hasta que la manta se ha apartado del todo (así la rodilla no asoma).
	_tween.tween_callback(_sfx.bind(blanket_sfx, -4.0))
	_tween.tween_method(_set_blanket_fold, 0.0, 1.0, blanket_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void: p.legs_covered = false)
	_tween.tween_callback(_stop_breathing)
	# 3. Se incorpora (la cadera es el eje: las piernas se quedan estiradas en la cama).
	_tween.tween_callback(_sfx.bind(creak_sfx, -10.0))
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
	_tween.tween_callback(_sfx.bind(creak_sfx, -12.0, 1.15))
	_tween.tween_method(_hop.bind(_edge_hip(), _stand_hip(), EDGE_LEGS_LENGTH, 1.0), 0.0, 1.0, step_down_duration)
	_tween.tween_callback(_sfx.bind(land_sfx, -6.0))
	_tween.tween_method(_land.bind(_stand_hip()), 0.0, 1.0, 0.3)
	_tween.tween_callback(_swap_to_player)
	_tween.tween_callback(_look_outside)
	_tween.tween_interval(pause_before_monologue)
	_tween.tween_callback(_on_wake_animation_finished)


func _sfx(stream: AudioStream, db: float = 0.0, pitch: float = 1.0) -> void:
	if stream != null:
		AudioManager.play_sfx(stream, db, pitch, 0.03)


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
	if blanket == null:
		return
	var shaped: MeshInstance3D = _blanket_shaped_mesh()
	if shaped == null:
		blanket.scale = Vector3(lerpf(1.0, blanket_folded_scale, fold), 1.0, 1.0)
		return
	var f: float = clampf(fold, 0.0, 1.0)
	shaped.set_blend_shape_value(shaped.find_blend_shape_by_name(blanket_fold_shape), f)
	var lift: int = shaped.find_blend_shape_by_name(blanket_lift_shape)
	if lift >= 0:
		# Campana asimétrica: el embozo se despega pronto y se posa suave al final (en ambos sentidos).
		var k: float = f / blanket_lift_peak if f < blanket_lift_peak else 1.0 - (f - blanket_lift_peak) / (1.0 - blanket_lift_peak)
		shaped.set_blend_shape_value(lift, sin(clampf(k, 0.0, 1.0) * PI * 0.5) * blanket_lift_amount)
	_update_blanket_edge(shaped, f)


## Pasa al muñeco el borde actual de la manta para recortar las piernas justo por debajo de ella.
func _update_blanket_edge(shaped: MeshInstance3D, fold: float) -> void:
	if _puppet == null or not is_instance_valid(_puppet):
		return
	if is_nan(_blanket_edge_range.x):
		var covered: float = INF
		var folded: float = INF
		var mesh: ArrayMesh = shaped.mesh as ArrayMesh
		var shape: int = shaped.find_blend_shape_by_name(blanket_fold_shape)
		for s: int in mesh.get_surface_count():
			for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				covered = minf(covered, v.x)
			var shapes: Array = mesh.surface_get_blend_shape_arrays(s)
			for v: Vector3 in shapes[shape][Mesh.ARRAY_VERTEX]:
				folded = minf(folded, v.x)
		_blanket_edge_range = Vector2(covered, folded)
	var local_x: float = lerpf(_blanket_edge_range.x, _blanket_edge_range.y, fold) + blanket_edge_margin
	_puppet.blanket_edge_x = shaped.to_global(Vector3(local_x, 0.0, 0.0)).x


## La manta como MeshInstance3D con el blend shape de plegado, o null (se usa la escala).
func _blanket_shaped_mesh() -> MeshInstance3D:
	var node: MeshInstance3D = blanket as MeshInstance3D
	if node == null or node.mesh == null or node.find_blend_shape_by_name(blanket_fold_shape) < 0:
		return null
	return node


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
	_go_to_bed(sleep_lines, _start_chapter)


## Noche de vuelta a casa: espera al fundido de la puerta, piensa y se acuesta él solo.
func _start_evening() -> void:
	if _state != State.DONE:
		return
	_state = State.GOING_TO_BED
	player.set_can_move(false)
	player.velocity = Vector3.ZERO
	while FadeOverlay.is_busy() or FadeOverlay.is_covering():
		await get_tree().process_frame
	await get_tree().create_timer(evening_delay).timeout
	_state = State.DONE
	_go_to_bed(evening_lines, _end_day, evening_sleep_delay)


## Sube a la cama, se tapa, se duerme y llama a `on_asleep` tras `delay` s (-1 = `sleep_delay`).
func _go_to_bed(lines: PackedStringArray, on_asleep: Callable, delay: float = -1.0) -> void:
	if _state != State.DONE:
		return
	_state = State.GOING_TO_BED
	_refresh_sleep_action()
	if sleep_arrow != null:
		sleep_arrow.suppress(true)
	player.set_can_move(false)
	player.velocity = Vector3.ZERO
	await _say(lines)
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
	# Al caer sentado en el borde: crujido del somier.
	_tween.tween_callback(_sfx.bind(creak_sfx, -9.0, 0.92))
	_tween.tween_method(_dangle, 0.4, 1.0, 0.7)
	# 2. Bostezo.
	_tween.tween_callback(_sfx.bind(stir_sfx, -14.0, 1.1))
	_tween.tween_method(_stretch, 0.0, 1.0, stretch_duration)
	# 3. Sube las piernas a la cama y se echa hacia atrás.
	_tween.tween_callback(_sfx.bind(sit_cloth_sfx, -11.0, 0.95))
	_tween.tween_property(p, "legs_angle", LEGS_HALF, swing_duration).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(p, "legs_length", 0.8, swing_duration).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_method(_set_hip, _edge_hip(), _edge_up_hip(), swing_duration).set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_turn.bind(true), 0.0, 1.0, turn_duration)
	_tween.tween_callback(_sfx.bind(creak_sfx, -13.0, 1.05))
	_tween.tween_method(_scoot.bind(_edge_up_hip(), _bed_sit_hip()), 0.0, 1.0, scoot_duration)
	_tween.parallel().tween_property(p, "legs_angle", LYING_LEGS, scoot_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(p, "legs_length", LYING_LEGS_LENGTH, scoot_duration).set_trans(Tween.TRANS_SINE)
	# 4. Se tumba despacio (la almohada amortigua el final).
	_tween.tween_callback(_sfx.bind(creak_sfx, -15.0, 0.85))
	_tween.tween_property(p, "torso_angle", LYING_TORSO, lie_down_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_callback(_sfx.bind(stir_sfx, -13.0, 0.9)).set_delay(lie_down_duration * 0.75)
	_tween.parallel().tween_method(_set_hip, _bed_sit_hip(), _lie_hip(), lie_down_duration).set_trans(Tween.TRANS_SINE)
	# 5. Se tapa con la manta, se acomoda y cierra los ojos.
	# Las piernas se ocultan a medida que el borde de la manta pasa por encima (ver _set_blanket_fold).
	_tween.tween_callback(func() -> void: p.legs_covered = true)
	_tween.tween_callback(_sfx.bind(blanket_sfx, -7.0, 0.92))
	_tween.tween_method(_set_blanket_fold, 1.0, 0.0, blanket_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_sfx.bind(stir_sfx, -12.0, 1.0))
	_tween.tween_method(_stir, 0.0, 0.5, 0.8)
	_tween.tween_callback(_set_eyes.bind(true))
	_tween.tween_interval(0.5)
	_tween.tween_callback(_set_eyes.bind(false))
	_tween.tween_interval(0.35)
	_tween.tween_callback(_set_eyes.bind(true))
	_tween.tween_callback(_start_breathing)
	_tween.tween_callback(fell_asleep.emit)
	# 6. Unos segundos dormido... y fundido a negro.
	_tween.tween_interval(sleep_delay if delay < 0.0 else delay)
	_tween.tween_callback(on_asleep)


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
	TimeLoop.snapshot_day_start() # Punto de partida de cada vuelta del bucle.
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


## Fin del día: glitch creciente → corte a negro → siguiente vuelta del bucle → despertar.
func _end_day() -> void:
	_state = State.THOUGHTS
	add_to_group(PauseMenu.LOCK_GROUP)
	GlitchFX.suppress_ambient(self, true)
	SaveManager.set_flag(evening_slept_flag, true)
	day_ended.emit()
	# La imagen se va rompiendo mientras duerme...
	GlitchFX.play_long_sound()
	GlitchFX.burst(0.4, 0.3, false)
	await GlitchFX.ramp(1.0, loop_glitch_duration)
	var black: Tween = create_tween()
	black.tween_method(GlitchFX.set_blackout, 0.0, 1.0, 0.35)
	await black.finished
	# ...hasta que se corta en seco.
	FadeOverlay.hold_black(self)
	GlitchFX.stop_sound()
	GlitchFX.clear()
	await get_tree().create_timer(loop_black_hold).timeout
	TimeLoop.begin_next_loop()
	if autosave_on_finish:
		SaveManager.autosave()
	FadeOverlay.change_scene(TimeLoop.BEDROOM_SCENE)


## El día ya está avanzado: da por hechos el prólogo y el despertar para no volver a reproducirlos.
func _backfill_day_flags() -> void:
	for key: String in day_progress_flags:
		if _flag(key):
			var implied: PackedStringArray = PackedStringArray([woke_up_flag, slept_flag, morning_flag])
			implied.append_array(day_backfill_flags)
			for done: String in implied:
				if not done.is_empty() and not _flag(done):
					SaveManager.set_flag(done, true)
			return


## Vuelta final: abre los ojos de golpe, se incorpora respirando agitado, piensa y fin del capítulo.
func _play_trapped() -> void:
	GlitchFX.suppress_ambient(self, true)
	add_to_group(PauseMenu.LOCK_GROUP)
	_state = State.THOUGHTS
	await get_tree().create_timer(1.4).timeout
	GlitchFX.set_level(0.9)
	GlitchFX.burst(1.0, 0.4)
	GlitchFX.ramp(0.0, 1.2)
	FadeOverlay.release_hold(0.25)
	await get_tree().create_timer(0.35).timeout
	_set_eyes(false)
	_stop_breathing()
	var p: BedPuppet = _ensure_puppet()
	_kill(_tween)
	_tween = create_tween()
	# Se incorpora de golpe: la manta sale despedida hacia los pies un instante antes que el tronco.
	_sfx(blanket_sfx, -3.0, 1.1)
	_sfx(creak_sfx, -8.0, 1.05)
	_tween.tween_method(_set_blanket_fold, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(p, "torso_angle", SIT_TORSO - 0.08, 0.42).set_delay(0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(_set_hip, _lie_hip(), _bed_sit_hip(), 0.42).set_delay(0.1).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: p.legs_covered = false)
	_tween.tween_property(p, "torso_angle", SIT_TORSO, 0.5).set_trans(Tween.TRANS_SINE)
	await _tween.finished
	# Respiración agitada.
	_kill(_breath_tween)
	_breath_tween = create_tween().set_loops()
	_breath_tween.tween_property(p, "breath", 0.05, 0.32).set_trans(Tween.TRANS_SINE)
	_breath_tween.tween_property(p, "breath", 0.0, 0.36).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.9).timeout
	await _say(trapped_lines)
	player.set_can_move(false)
	await get_tree().create_timer(0.6).timeout
	await FadeOverlay.fade_out(2.0)
	FadeOverlay.hold_black(self)
	_stop_breathing()
	if not chapter_complete_flag.is_empty():
		SaveManager.set_flag(chapter_complete_flag, true)
		if autosave_on_finish:
			SaveManager.autosave() # «Continuar» lleva al cartel de fin, no repite el final.
	await get_tree().create_timer(1.0).timeout
	await _show_chapter_end()


## Cartel de fin de capítulo y salida a `trapped_after_scene`.
func _show_chapter_end() -> void:
	add_to_group(PauseMenu.LOCK_GROUP)
	GlitchFX.suppress_ambient(self, true)
	if not trapped_card_title.is_empty():
		var card: ChapterCard = ChapterCard.show_card(get_tree(), tr(trapped_card_title), tr(trapped_card_subtitle))
		await card.finished
	if not trapped_after_scene.is_empty() and ResourceLoader.exists(trapped_after_scene):
		FadeOverlay.change_scene(trapped_after_scene)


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
