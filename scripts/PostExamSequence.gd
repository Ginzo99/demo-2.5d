class_name PostExamSequence
extends Node
## Pasillo del instituto justo después del examen de mates (Acto 1 y Acto 2 del capítulo 1).
## Salta sola nada más salir del aula: Evan y Daniel no tienen que moverse.
##  1. Daniel comenta las respuestas distintas del examen.
##  2. Brock y Toby salen del aula (uno detrás del otro), caminan hacia ellos y los acorralan.
##  3. Combate por turnos estilo Pokémon (BattleScreen): Calculadora Científica contra Bocadillo
##     Robado. Si algo escucha `start_bully_battle` también puede llevarlo por su cuenta.
##  4. Mr. Harris llega por el pasillo (de espaldas), los matones huyen y, tras hablar con él, se
##     pone `bully_defeated`. Chloe y Marcus son opcionales (Inspectables del pasillo).
## Todos los textos están en docs/textos.csv: claves PX_<TRAMO>_L<vuelta>_<NN> (vueltas >= 2 usan L2).

## Lleva los datos de ambos bandos por si otro sistema de combate quiere encargarse.
signal start_bully_battle(player_creature: BattleCreature, enemy_creature: BattleCreature, support_name: String)
## El combate (BattleScreen u otro vía `battle_source`) la emite al terminar.
signal bully_battle_ended(player_won: bool)
signal sequence_finished

const PLAYER_GROUP: StringName = &"player"
const FLAG_EXAM_DONE: String = "math_exam_done"
const GRADE_FLAG: String = "math_exam_grade"
const FLAG_FRIEND_MET: String = "school_friend_met"
const FLAG_DANIEL_TALKED: String = "post_exam_daniel_done"
const FLAG_AMBUSH_DONE: String = "post_exam_ambush_done"
const FLAG_BULLY_DEFEATED: String = "bully_defeated"
const LAST_TEXT_LOOP: int = 2
const SAVED_LAYER_META: StringName = &"px_saved_layer"
const ART: String = "res://assets/sprites/post_exam/"
const TEACHER_ART: String = "res://assets/sprites/classroom/"
const PLAYER_BACK_ART: String = "res://assets/sprites/player/idle_up.png"
const WALK_FPS: float = 7.0
const REFERENCE_SPEED: float = 1.4

@export_group("Personajes")
@export var daniel: Node3D
@export var chloe: Node3D
@export var chloe_talk: InspectableItem
@export var marcus_talk: InspectableItem
## Nodos Node3D con un hijo «Sprite» (Sprite3D): se sustituye por un AnimatedSprite3D con andar.
@export var brock: Node3D
@export var toby: Node3D
@export var harris: Node3D

@export_group("Escena")
## Puerta del aula de mates (de aquí salen Brock y Toby).
@export var brock_from: Marker3D
@export var brock_spot: Marker3D
@export var brock_exit: Marker3D
@export var toby_from: Marker3D
@export var toby_spot: Marker3D
@export var toby_exit: Marker3D
@export var stairs_foot: Marker3D
@export var harris_from: Marker3D
@export var harris_spot: Marker3D

@export_group("Combate")
@export var player_creature: BattleCreature = preload("res://assets/data/battle/calculadora_cientifica.tres")
@export var enemy_creature: BattleCreature = preload("res://assets/data/battle/bocadillo_robado.tres")
@export var support_name: String = "Daniel"
## Muestra la pantalla de combate estilo Pokémon (BattleScreen).
@export var use_battle_screen: bool = true
## Nodo con una señal `bully_battle_ended(player_won)` (opcional: un combate externo).
@export var battle_source: Node
## Sin pantalla de combate ni nadie conectado, juega el combate resumido en diálogo.
@export var fallback_battle: bool = true

@export_group("Ritmo")
@export var intro_delay: float = 1.2
## Pausa tras hablar Daniel, antes de que se abra la puerta.
@export var door_delay: float = 1.0
## Brock y Toby caminan despacio al salir del aula (m/s).
@export var walk_speed: float = 1.25
@export var toby_delay: float = 0.8
@export var harris_speed: float = 1.5
@export var run_speed: float = 3.2

@export_group("Audio")
@export var ambush_sfx: AudioStream
@export var flee_sfx: AudioStream
@export var harris_sfx: AudioStream

var _busy: bool = false
var _battle_done: bool = false
var _player_won: bool = false
var _anims: Dictionary = {}


func _enter_tree() -> void:
	# Daniel acompaña a Evan al salir del examen aunque no se haya visto el banco de la calle.
	if _flag(FLAG_EXAM_DONE) and not _flag(FLAG_FRIEND_MET):
		SaveManager.set_flag(FLAG_FRIEND_MET, true)


func _ready() -> void:
	bully_battle_ended.connect(_on_battle_ended)
	if battle_source != null and battle_source.has_signal(&"bully_battle_ended"):
		battle_source.connect(&"bully_battle_ended", _on_battle_ended)
	_prepare_actor(brock, "brock", false)
	_prepare_actor(toby, "toby", false)
	_prepare_actor(harris, "harris", true)
	for actor: Node3D in [brock, toby, harris]:
		_set_present(actor, false)
	# Chloe solo está en el pasillo después del examen.
	_set_present(chloe, _flag(FLAG_EXAM_DONE))
	if chloe_talk != null:
		chloe_talk.enabled = _flag(FLAG_EXAM_DONE)
	# Lily, la chica que espera junto a la puerta del aula, ya no está al salir del examen.
	var exam_done: bool = _flag(FLAG_EXAM_DONE)
	for node_path: String in ["Students/Lily", "Students/LilyBody"]:
		_set_present(get_parent().get_node_or_null(node_path) as Node3D, not exam_done)
	if not exam_done:
		return
	_apply_talk_lines()
	if not _flag(FLAG_BULLY_DEFEATED) and not _flag(FLAG_AMBUSH_DONE):
		_busy = true
		_start.call_deferred()


## Nada más salir del aula: Daniel habla (solo la primera vez) y salen los matones.
func _start() -> void:
	_freeze()
	_frame(daniel)
	await _wait(intro_delay)
	if not _flag(FLAG_DANIEL_TALKED):
		await _say(_collect_daniel(), daniel)
		SaveManager.set_flag(FLAG_DANIEL_TALKED, true)
		await _wait(door_delay)
	_run_ambush()


func _apply_talk_lines() -> void:
	var loop: int = _text_loop()
	_set_talk(chloe_talk, "CHLOE", loop)
	_set_talk(marcus_talk, "MARCUS", loop)


func _set_talk(item: InspectableItem, prefix: String, loop: int) -> void:
	if item == null:
		return
	item.lines = _collect(prefix)
	item.repeat_lines = _collect(prefix + "_REPEAT")
	# Id nuevo para que no arrastre lo ya visto antes del examen o en otra vuelta.
	item.item_id = "%s_post_exam_%d" % [item.item_id.trim_suffix("_post_exam_%d" % loop), loop]


func _run_ambush() -> void:
	_battle_done = false
	_freeze()
	AudioManager.play_sfx(ambush_sfx)
	_set_present(brock, true)
	_set_present(toby, true)
	_place(brock, brock_from)
	_place(toby, toby_from)
	# Los matones bajan por la escalera, uno tras otro, y Evan y Daniel se giran hacia ellos.
	_turn_heroes_side()
	_frame(daniel)
	_walk(brock, [stairs_foot, brock_spot], walk_speed)
	await _wait(toby_delay)
	_walk(toby, [stairs_foot, toby_spot], walk_speed)
	await _walk_done()
	await _wait(0.4)
	await _say(_collect("AMBUSH"), brock)
	await _say(_format(_collect("SUMMON")), brock)

	await _run_battle()
	_freeze()

	# Mr. Harris llega por el pasillo, de espaldas a la cámara.
	_place(harris, harris_from)
	_set_present(harris, true)
	AudioManager.play_sfx(harris_sfx)
	_frame(harris)
	await _walk(harris, [harris_spot], harris_speed)
	await _say(_collect("HARRIS_ARRIVES"), harris)
	AudioManager.play_sfx(flee_sfx)
	_walk(brock, [stairs_foot, brock_exit], run_speed)
	await _wait(0.35)
	_walk(toby, [stairs_foot, toby_exit], run_speed)
	await _walk_done()
	_set_present(brock, false)
	_set_present(toby, false)
	_frame(harris)
	await _say(_collect("HARRIS_AFTER"), harris)
	await _walk(harris, [_below(harris_spot)], harris_speed)
	_set_present(harris, false)

	SaveManager.set_flag(FLAG_AMBUSH_DONE, true)
	SaveManager.set_flag(FLAG_BULLY_DEFEATED, true)
	SaveManager.autosave()
	_unframe()
	_release()
	sequence_finished.emit()


func _on_battle_ended(player_won: bool) -> void:
	_player_won = player_won
	_battle_done = true


## Pantalla de combate (o combate externo / resumido) y espera a que acabe.
func _run_battle() -> void:
	start_bully_battle.emit(player_creature, enemy_creature, support_name)
	if use_battle_screen:
		var screen: BattleScreen = BattleScreen.new()
		screen.setup(player_creature, enemy_creature, {
			"player_texture": load(PLAYER_BACK_ART) as Texture2D,
			"player_front_texture": load("res://assets/sprites/player/idle_down.png") as Texture2D,
			"support_portrait": load("res://assets/sprites/classroom/portrait_daniel.png") as Texture2D,
			"enemy_texture": load("res://assets/sprites/battle/rival_full.png") as Texture2D,
			"player_name": "Evan",
			"enemy_name": "Brock",
			"support_name": support_name,
		})
		screen.battle_finished.connect(bully_battle_ended.emit)
		get_tree().current_scene.add_child(screen)
	elif fallback_battle and get_signal_connection_list(&"start_bully_battle").is_empty():
		await _say(_format(_collect("BATTLE")), brock, "")
		bully_battle_ended.emit(true)
	while not _battle_done:
		await get_tree().process_frame
	# Tras el combate la cámara vuelve a la escena.
	_frame(brock)


# --------------------------------------------------------------- Movimiento y animación

## Sustituye el Sprite3D del actor por un AnimatedSprite3D con ciclo de andar (hay que cargarlo
## una vez). Los sprites generados están en assets/sprites/post_exam (tools/build_post_exam_sprites.py).
func _prepare_actor(actor: Node3D, key: String, teacher: bool) -> void:
	if actor == null:
		return
	var old: Sprite3D = actor.get_node_or_null("Sprite") as Sprite3D
	var anim: AnimatedSprite3D = AnimatedSprite3D.new()
	anim.name = "Anim"
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_clip(frames, &"idle_down", [ART + key + "_idle_down.png"], 1.0)
	_add_clip(frames, &"walk_down", _numbered(ART + key + "_walk_down_%d.png", 4), WALK_FPS)
	if teacher:
		_add_clip(frames, &"idle_up", [ART + "harris_idle_up.png"], 1.0)
		_add_clip(frames, &"walk_up", _numbered(ART + "harris_walk_up_%d.png", 4), WALK_FPS)
	anim.sprite_frames = frames
	anim.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	anim.shaded = true
	anim.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	if old != null:
		anim.pixel_size = old.pixel_size
		anim.position = old.position
		anim.cast_shadow = old.cast_shadow
		old.visible = false
	actor.add_child(anim)
	anim.play(&"idle_down")
	_anims[actor] = anim


func _numbered(pattern: String, count: int) -> Array[String]:
	var paths: Array[String] = []
	for i: int in count:
		paths.append(pattern % i)
	return paths


func _add_clip(frames: SpriteFrames, clip: StringName, paths: Array, fps: float) -> void:
	frames.add_animation(clip)
	frames.set_animation_speed(clip, fps)
	frames.set_animation_loop(clip, true)
	for path: String in paths:
		var texture: Texture2D = load(path) as Texture2D
		if texture != null:
			frames.add_frame(clip, texture)


## Camina por los puntos (Marker3D o Vector3) a velocidad constante con ciclo de andar.
## Se puede esperar con await o lanzar sin await para que varios caminen a la vez (y luego `_walk_done`).
func _walk(actor: Node3D, points: Array, speed: float) -> void:
	_walking += 1
	var anim: AnimatedSprite3D = _anims.get(actor) as AnimatedSprite3D
	var tween: Tween = create_tween()
	var here: Vector3 = actor.global_position
	for point: Variant in points:
		var target: Vector3 = point.global_position if point is Node3D else point as Vector3
		if not point is Node3D:
			target.y = actor.global_position.y
		var distance: float = here.distance_to(target)
		if distance < 0.01:
			continue
		var direction: StringName = &"up" if target.z < here.z - 0.01 else &"down"
		tween.tween_callback(_play.bind(anim, &"walk_" + direction, speed))
		tween.tween_property(actor, "global_position", target, distance / speed)
		here = target
		_last_direction[actor] = direction
	tween.tween_callback(_play.bind(anim, &"idle_" + String(_last_direction.get(actor, &"down")), 1.0))
	await tween.finished
	_walking -= 1


## Espera a que acaben todos los que están caminando.
func _walk_done() -> void:
	while _walking > 0:
		await get_tree().process_frame


var _last_direction: Dictionary = {}
var _walking: int = 0


func _play(anim: AnimatedSprite3D, clip: StringName, speed: float) -> void:
	if anim == null or not anim.sprite_frames.has_animation(clip):
		return
	anim.speed_scale = maxf(speed / REFERENCE_SPEED, 0.5) if clip.begins_with("walk") else 1.0
	anim.play(clip)


func _place(actor: Node3D, marker: Marker3D) -> void:
	if actor != null and marker != null:
		actor.global_position = Vector3(marker.global_position.x, marker.global_position.y, marker.global_position.z)
		_last_direction.erase(actor)


## Punto hacia el pasillo (más cerca de la cámara) para salir de plano andando.
func _below(marker: Marker3D) -> Vector3:
	return marker.global_position + Vector3(0.0, 0.0, 7.0)


func _turn_heroes_side() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player != null:
		player.face(&"side")
	var friend: NPCWalker = daniel as NPCWalker
	if friend != null:
		friend.face(NPCWalker.FACING_SIDE)


func _turn_heroes_up() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player != null:
		player.face(&"up")
	var friend: NPCWalker = daniel as NPCWalker
	if friend != null:
		friend.face(NPCWalker.FACING_UP)


## Visible y con colisión, u oculto y sin colisión (ocultar un nodo no apaga su física).
func _set_present(actor: Node3D, present: bool) -> void:
	if actor == null:
		return
	actor.visible = present
	for body: Node in actor.find_children("*", "CollisionObject3D", true, false):
		var object: CollisionObject3D = body as CollisionObject3D
		if not object.has_meta(SAVED_LAYER_META):
			object.set_meta(SAVED_LAYER_META, object.collision_layer)
		object.collision_layer = int(object.get_meta(SAVED_LAYER_META)) if present else 0


# --------------------------------------------------------------- Cámara

## Mantiene el encuadre «de conversación» durante toda la secuencia (así no se aleja y se
## acerca entre diálogos).
func _frame(subject: Node3D) -> void:
	var camera: Camera25D = get_viewport().get_camera_3d() as Camera25D
	if camera != null:
		camera.set_dialogue_framing(true, subject)


func _unframe() -> void:
	var camera: Camera25D = get_viewport().get_camera_3d() as Camera25D
	if camera != null:
		camera.set_dialogue_framing(false, null)


# --------------------------------------------------------------- Texto

func _text_loop() -> int:
	return clampi(SaveManager.get_loop_count(), 1, LAST_TEXT_LOOP)


## Charla de Daniel según la nota de Evan: sobresaliente (T0) y notable (T1) tienen la suya; con
## aprobado justo o suspenso se queda la de siempre («¿estamos suspendidos?»).
func _collect_daniel() -> PackedStringArray:
	var tier: int = ClassroomExamScene.grade_tier(int(SaveManager.get_flag(GRADE_FLAG, 5)))
	if tier <= 1:
		var lines: PackedStringArray = _collect("DANIEL_T%d" % tier)
		if not lines.is_empty():
			return lines
	return _collect("DANIEL")


## Líneas PX_<prefijo>_L<vuelta>_01, _02... hasta que falta una (formato «Hablante::Texto»).
func _collect(prefix: String) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var loop: int = _text_loop()
	var index: int = 1
	while true:
		var key: String = "PX_%s_L%d_%02d" % [prefix, loop, index]
		var text: String = tr(key)
		if text == key:
			break
		lines.append(text)
		index += 1
	if lines.is_empty():
		push_warning("PostExamSequence: faltan textos «%s» (docs/textos.csv)." % prefix)
	return lines


## Sustituye {player}, {enemy} y los nombres de ataque por los datos de las criaturas.
func _format(lines: PackedStringArray) -> PackedStringArray:
	var values: Dictionary = {
		"player": player_creature.get_display_name(),
		"enemy": enemy_creature.get_display_name(),
		"player_move_a": player_creature.get_move_name(0),
		"player_move_b": player_creature.get_move_name(1),
		"enemy_move_a": enemy_creature.get_move_name(0),
		"enemy_move_b": enemy_creature.get_move_name(1),
	}
	var result: PackedStringArray = PackedStringArray()
	for line: String in lines:
		result.append(line.format(values))
	return result


func _say(lines: PackedStringArray, focus: Node3D, default_speaker: String = "") -> void:
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, default_speaker), focus):
		await box.dialogue_finished
	# DialogueBox devuelve el control al cerrar y la cámara se aleja: durante la secuencia no.
	_freeze()
	_frame(focus)


# --------------------------------------------------------------- Utilidades

func _flag(key: String) -> bool:
	return SaveManager.get_flag(key, false) == true


func _freeze() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player != null:
		player.set_can_move(false)


func _release() -> void:
	_busy = false
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player != null:
		player.set_can_move(true)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
