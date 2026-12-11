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
const IDLE_BREATH: float = 0.012
const IDLE_SWAY_DEGREES: float = 0.9
const FLAG_EXAM_DONE: String = "math_exam_done"
const GRADE_FLAG: String = "math_exam_grade"
const FLAG_FRIEND_MET: String = "school_friend_met"
## Separación de Daniel respecto al punto de Brock (lateral y hacia la cámara), en metros.
## Huida de Brock y Toby: separación lateral respecto al profesor y distancia que recorren hacia la cámara (m).
## Metros antes de su punto (hacia la cámara) donde se para Mr. Harris.
const HARRIS_STOP_SHORT: float = 1.0
## Evan se acerca a Daniel hasta quedar a esta distancia (m) y a esta velocidad (m/s).
const EVAN_GAP_TO_DANIEL: float = 0.65
const EVAN_STEP_SPEED: float = 2.0
const FLEE_SIDE_OFFSET: float = 1.0
const FLEE_DEPTH: float = 9.0
const DANIEL_SIDE_OFFSET: float = 0.0
const DANIEL_FRONT_OFFSET: float = 1.2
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
@export var door_delay: float = 0.3
## Brock y Toby caminan despacio al salir del aula (m/s).
@export var walk_speed: float = 1.25
@export var toby_delay: float = 0.4
## Brock y Toby aparecen ya a esta parte de la escalera (0 = arriba, 1 = al pie) para que lleguen antes.
@export_range(0.0, 1.0) var stairs_start: float = 0.7
@export var harris_speed: float = 1.5
@export var run_speed: float = 3.8

@export_group("Audio")
## Golpe final cuando Brock y Toby se plantan delante de Daniel.
@export var ambush_sfx: AudioStream = preload("res://assets/audio/sfx/bully_stop.ogg")
## Tensión en bucle mientras bajan la escalera (dura hasta que se paran).
@export var approach_loop: AudioStream = preload("res://assets/audio/ambience/bully_approach_loop.ogg")
@export var approach_db: float = -9.0
## Pasos de los personajes de la escena (más bajos que los de Evan).
@export var actor_footstep_db: float = -8.0
@export var flee_sfx: AudioStream = preload("res://assets/audio/sfx/flee_run.ogg")
@export var harris_sfx: AudioStream = preload("res://assets/audio/sfx/teacher_steps.ogg")
## Susto de Brock al ver llegar a Mr. Harris (mismo efecto que Evan en la panadería).
@export var surprise_sfx: AudioStream = preload("res://assets/audio/sfx/surprise.ogg")
@export var surprise_jump: float = 0.2
@export var surprise_color: Color = Color("ffe08a")

var _busy: bool = false
var _battle_done: bool = false
var _player_won: bool = false
var _anims: Dictionary = {}
## Altura base de cada sprite (para la respiración en reposo).
var _anim_base_y: Dictionary = {}
var _idle_clock: float = 0.0


func _enter_tree() -> void:
	# Daniel acompaña a Evan al salir del examen aunque no se haya visto el banco de la calle.
	if _flag(FLAG_EXAM_DONE) and not _flag(FLAG_FRIEND_MET):
		SaveManager.set_flag(FLAG_FRIEND_MET, true)


func _ready() -> void:
	bully_battle_ended.connect(_on_battle_ended)
	if battle_source != null and battle_source.has_signal(&"bully_battle_ended"):
		battle_source.connect(&"bully_battle_ended", _on_battle_ended)
	_prepare_actor(brock, "brock")
	_prepare_actor(toby, "toby")
	_prepare_actor(harris, "harris")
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
		# Quieto desde el primer fotograma y sin alumnos que salgan de las aulas durante toda la escena.
		process_physics_priority = -100
		_freeze()
		_set_walkers_active(false)
		_start.call_deferred()


## Mientras dura la secuencia Evan no se puede mover, pase lo que pase (cierre de diálogo, combate...).
func _physics_process(_delta: float) -> void:
	if _busy:
		_freeze()


## Nada más salir del aula: Daniel habla (solo la primera vez) y salen los matones.
func _start() -> void:
	_freeze()
	_frame(daniel)
	await _wait(intro_delay)
	# Antes de hablar con Evan, Daniel se pone en su sitio (delante de donde saldrá Brock).
	_place_daniel_facing_brock()
	while not _daniel_arrived:
		await get_tree().process_frame
	# Evan se gira hacia la derecha (hacia Daniel) justo antes de que le hable.
	var evan: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if evan != null:
		evan.face(&"side")
	await _wait(0.2)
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
	# Las líneas se asignan aquí (después del _ready del objeto): hay que recalcular «Hablar» / «Examinar».
	item.refresh_prompt()


func _run_ambush() -> void:
	_battle_done = false
	_freeze()
	var tension: AudioStreamPlayer = _start_tension()
	_set_present(brock, true)
	_set_present(toby, true)
	_place(brock, brock_from)
	_place(toby, toby_from)
	if stairs_foot != null:
		brock.global_position = brock.global_position.lerp(stairs_foot.global_position, stairs_start)
		toby.global_position = toby.global_position.lerp(stairs_foot.global_position, stairs_start)
	# Los matones bajan por la escalera, uno tras otro, y Evan y Daniel se giran hacia ellos.
	var player_node: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player_node != null:
		player_node.face(&"side")
	_frame(daniel)
	_walk(brock, [stairs_foot, brock_spot], walk_speed)
	await _wait(toby_delay)
	_walk(toby, [stairs_foot, toby_spot], walk_speed)
	await _walk_done()
	while not _daniel_arrived:
		await get_tree().process_frame
	_stop_tension(tension)
	# Brock ya está detrás de Daniel: Daniel se da la vuelta y le mira.
	(daniel as NPCWalker).face(NPCWalker.FACING_UP)
	# Brock se gira de frente para hablarle a Daniel; Toby se queda mirando a la izquierda.
	_face_actor(brock, &"down")
	await _wait(0.4)
	# Plano de grupo (Brock, Toby, Daniel y Evan) en vez de quedarse solo en Brock toda la escena.
	var group_focus: Node3D = _group_focus([brock, toby, daniel, player_node])
	await _say(_collect("AMBUSH"), group_focus)
	await _say(_format(_collect("SUMMON")), group_focus)

	await _run_battle()
	_freeze()

	# Mr. Harris llega por el pasillo, de espaldas a la cámara.
	_place(harris, harris_from)
	_set_present(harris, true)
	AudioManager.play_sfx(harris_sfx)
	_frame(harris)
	# Se para un poco antes de su punto para no pegarse a Daniel.
	await _walk(harris, [harris_spot.global_position + Vector3(0.0, 0.0, HARRIS_STOP_SHORT)], harris_speed)
	# Brock le ve y se lleva un susto: saltito con «!» sobre la cabeza.
	await SurpriseEffect.play(brock, _head_of(brock), surprise_color, surprise_jump, surprise_sfx)
	await _say(_collect_result("HARRIS_ARRIVES"), harris)
	AudioManager.play_sfx(flee_sfx)
	# Salen corriendo hacia abajo (hacia la cámara), uno a cada lado del profesor.
	var run_y: float = brock.global_position.y
	var run_z: float = harris_spot.global_position.z + FLEE_DEPTH
	var left_x: float = harris_spot.global_position.x - FLEE_SIDE_OFFSET
	var right_x: float = harris_spot.global_position.x + FLEE_SIDE_OFFSET
	var brock_z: float = brock.global_position.z
	_walk(brock, [Vector3(left_x, run_y, brock_z), Vector3(left_x - 0.3, run_y, run_z)], run_speed)
	await _wait(0.35)
	_walk(toby, [Vector3(right_x, run_y, toby.global_position.z), Vector3(right_x + 0.3, run_y, run_z)], run_speed)
	await _walk_done()
	_set_present(brock, false)
	_set_present(toby, false)
	# Con los matones fuera, Evan se gira a la derecha, se pega a Daniel y luego mira de frente al profesor.
	await _evan_closes_in_on_daniel()
	_frame(harris)
	await _say(_collect_result("HARRIS_AFTER"), harris)
	await _walk(harris, [_below(harris_spot)], harris_speed)
	_set_present(harris, false)

	SaveManager.set_flag(FLAG_AMBUSH_DONE, true)
	SaveManager.set_flag(FLAG_BULLY_DEFEATED, true)
	SaveManager.set_flag("classroom_tidy_pending", true) # Daniel avisa de que hay que recoger la clase.
	(daniel as NPCWalker).set_physics_process(false)
	_set_daniel_following(true)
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
			"enemy_texture": load("res://assets/sprites/battle/rival_full_native.png") as Texture2D,
			"player_name": "Evan",
			"enemy_name": "Brock",
			"support_name": support_name,
			# A partir de la 2ª vuelta Evan conoce los movimientos de Brock.
			"foresight": SaveManager.get_loop_count() >= 2,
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
## una vez). Los sprites están en assets/sprites/post_exam (tools/build_post_exam_walkers.py, a partir de vídeos).
func _start_tension() -> AudioStreamPlayer:
	if approach_loop == null:
		return null
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = &"SFX"
	player.stream = approach_loop
	player.volume_db = -40.0
	add_child(player)
	player.play()
	create_tween().tween_property(player, "volume_db", approach_db, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return player


## Corta la tensión justo cuando se paran, con un golpe seco.
func _stop_tension(player: AudioStreamPlayer) -> void:
	if ambush_sfx != null:
		AudioManager.play_sfx(ambush_sfx, -4.0)
	if player == null or not is_instance_valid(player):
		return
	var tw: Tween = create_tween()
	tw.tween_property(player, "volume_db", -40.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(player.queue_free)


func _prepare_actor(actor: Node3D, key: String) -> void:
	if actor == null:
		return
	if key != "harris": # Harris ya suena con su propio taconeo (harris_sfx).
		Footsteps.attach_to(actor, actor_footstep_db).stride = 0.42
	var old: Sprite3D = actor.get_node_or_null("Sprite") as Sprite3D
	var anim: AnimatedSprite3D = AnimatedSprite3D.new()
	anim.name = "Anim"
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	# Hay un ciclo por cada dirección que tenga sprites (los laterales miran a la derecha y se voltean).
	for direction: String in ["down", "side", "up"]:
		if not ResourceLoader.exists(ART + key + "_idle_" + direction + ".png"):
			continue
		_add_clip(frames, StringName("idle_" + direction), [ART + key + "_idle_" + direction + ".png"], 1.0)
		_add_clip(frames, StringName("walk_" + direction), _numbered(ART + key + "_walk_" + direction + "_%d.png", 4), WALK_FPS)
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
	_anim_base_y[anim] = anim.position.y


## Brock, Toby y Harris respiran y se balancean un poco cuando están quietos (cada uno a su ritmo).
func _process(delta: float) -> void:
	_idle_clock += delta
	var phase: float = 0.0
	for actor: Node3D in _anims:
		var anim: AnimatedSprite3D = _anims[actor] as AnimatedSprite3D
		phase += 1.9
		if anim == null or not anim.visible:
			continue
		var still: bool = String(anim.animation).begins_with("idle")
		var breath: float = sin(_idle_clock * 1.7 + phase) * IDLE_BREATH if still else 0.0
		anim.scale = Vector3(1.0 - breath * 0.35, 1.0 + breath, 1.0)
		anim.position.y = float(_anim_base_y.get(anim, anim.position.y)) * (1.0 + breath)
		anim.rotation.z = deg_to_rad(sin(_idle_clock * 0.7 + phase) * IDLE_SWAY_DEGREES) if still else 0.0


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
		var delta: Vector3 = target - here
		var direction: StringName = &"side"
		if absf(delta.x) < absf(delta.z):
			direction = &"up" if delta.z < 0.0 else &"down"
		if anim != null and not anim.sprite_frames.has_animation(&"walk_" + direction):
			direction = &"side"
		# El lateral mira a la derecha: hacia la izquierda se voltea.
		var flip: bool = delta.x < 0.0 if direction == &"side" else false
		tween.tween_callback(_play.bind(anim, &"walk_" + direction, speed, flip))
		tween.tween_property(actor, "global_position", target, distance / speed)
		here = target
		_last_direction[actor] = direction
		_last_flip[actor] = flip
	tween.tween_callback(_play.bind(anim, &"idle_" + String(_last_direction.get(actor, &"down")), 1.0, _last_flip.get(actor, false)))
	await tween.finished
	_walking -= 1


## Espera a que acaben todos los que están caminando.
func _walk_done() -> void:
	while _walking > 0:
		await get_tree().process_frame


var _last_direction: Dictionary = {}
var _last_flip: Dictionary = {}
var _walking: int = 0


func _play(anim: AnimatedSprite3D, clip: StringName, speed: float, flip: bool = false) -> void:
	if anim == null or not anim.sprite_frames.has_animation(clip):
		return
	anim.flip_h = flip
	anim.speed_scale = maxf(speed / REFERENCE_SPEED, 0.5) if clip.begins_with("walk") else 1.0
	anim.play(clip)


## Deja al actor quieto mirando hacia `direction` (down / up / side).
## Evan mira a la derecha, da unos pasos hacia Daniel y los dos se giran de frente (hacia el profesor).
func _evan_closes_in_on_daniel() -> void:
	var evan: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	var friend: NPCWalker = daniel as NPCWalker
	if evan != null and friend != null:
		evan.face(&"side")
		await _wait(0.3)
		var target: Vector3 = Vector3(friend.global_position.x - EVAN_GAP_TO_DANIEL, evan.global_position.y, evan.global_position.z)
		var distance: float = absf(target.x - evan.global_position.x)
		if distance > 0.05:
			evan.scripted_velocity = Vector3(EVAN_STEP_SPEED, 0.0, 0.0)
			var tween: Tween = create_tween()
			tween.tween_property(evan, "global_position", target, distance / EVAN_STEP_SPEED)
			await tween.finished
			evan.scripted_velocity = Vector3.ZERO
		evan.face(&"side")
		await _wait(0.25)
		evan.face(&"down")
	if friend != null:
		friend.face(NPCWalker.FACING_DOWN)
	await _wait(0.3)


func _face_actor(actor: Node3D, direction: StringName, flip: bool = false) -> void:
	var anim: AnimatedSprite3D = _anims.get(actor) as AnimatedSprite3D
	_last_direction[actor] = direction
	_last_flip[actor] = flip
	_play(anim, &"idle_" + direction, 1.0, flip)


## Altura del «!» sobre lo alto visible de la cabeza (igual que el de Evan en la panadería).
const HEAD_MARK_GAP: float = 0.24


## Punto global justo encima de la cabeza del actor (según su sprite animado).
func _head_of(actor: Node3D) -> Vector3:
	var anim: AnimatedSprite3D = _anims.get(actor) as AnimatedSprite3D
	if anim == null:
		return actor.global_position + Vector3(0.0, 1.95, 0.05)
	# Borde de arriba visible del fotograma (sin el margen transparente) + el mismo hueco que usa Evan.
	var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	var top_px: float = 0.0
	if tex != null:
		top_px = tex.get_height() * 0.5 - float(tex.get_image().get_used_rect().position.y)
	return anim.to_global(Vector3(0.0, top_px * anim.pixel_size + HEAD_MARK_GAP, 0.05))


func _place(actor: Node3D, marker: Marker3D) -> void:
	if actor != null and marker != null:
		actor.global_position = Vector3(marker.global_position.x, marker.global_position.y, marker.global_position.z)
		_last_direction.erase(actor)
		_last_flip.erase(actor)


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


## Daniel se coloca justo delante del sitio de Brock, a la altura de Evan y mirándole; se gira hacia Brock cuando llega.
func _place_daniel_facing_brock() -> void:
	var friend: NPCWalker = daniel as NPCWalker
	if friend == null or brock_spot == null:
		return
	_set_daniel_following(false)
	# Misma altura (z) que Evan y justo delante del sitio de Brock: va andando hasta allí.
	var player: Node3D = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	var z: float = player.global_position.z if player != null else brock_spot.global_position.z + DANIEL_FRONT_OFFSET
	_daniel_target = Vector3(brock_spot.global_position.x - DANIEL_SIDE_OFFSET, friend.global_position.y, z)
	_daniel_arrived = false
	friend.set_physics_process(true)
	if not friend.arrived.is_connected(_on_daniel_arrived):
		friend.arrived.connect(_on_daniel_arrived, CONNECT_ONE_SHOT)
	friend.walk_to(_daniel_target, 0.05)


var _daniel_target: Vector3 = Vector3.ZERO
var _daniel_arrived: bool = true


## Daniel ya está en su sitio: se queda quieto mirando hacia Evan.
func _on_daniel_arrived() -> void:
	_daniel_arrived = true
	var friend: NPCWalker = daniel as NPCWalker
	var player: Node3D = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if friend != null:
		friend.face(NPCWalker.FACING_SIDE, player != null and player.global_position.x < friend.global_position.x)


## Daniel suele seguir a Evan; durante la emboscada solo lo mueve esta secuencia.
func _set_daniel_following(active: bool) -> void:
	var follow: Node = get_parent().get_node_or_null("DanielFollow")
	if follow != null:
		follow.set_physics_process(active)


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
## Punto medio de varios personajes (para encuadrar conversaciones de grupo).
func _group_focus(actors: Array) -> Node3D:
	var marker: Node3D = get_node_or_null("GroupFocus") as Node3D
	if marker == null:
		marker = Node3D.new()
		marker.name = "GroupFocus"
		add_child(marker)
	var sum: Vector3 = Vector3.ZERO
	var count: int = 0
	for actor: Variant in actors:
		if actor is Node3D and is_instance_valid(actor):
			sum += (actor as Node3D).global_position
			count += 1
	if count > 0:
		marker.global_position = sum / float(count)
	return marker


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
	var lines: PackedStringArray = _collect("DANIEL_T%d" % tier, true)
	return lines if not lines.is_empty() else _collect("DANIEL")


## A partir de la 2ª vuelta el combate se puede ganar: PREFIJO_WIN / PREFIJO_LOSE si existen.
func _collect_result(prefix: String) -> PackedStringArray:
	if _text_loop() >= 2:
		var lines: PackedStringArray = _collect("%s_%s" % [prefix, "WIN" if _player_won else "LOSE"], true)
		if not lines.is_empty():
			return lines
	return _collect(prefix)


## Líneas PX_<prefijo>_L<vuelta>_01, _02... hasta que falta una (formato «Hablante::Texto»).
func _collect(prefix: String, optional: bool = false) -> PackedStringArray:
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
	if lines.is_empty() and not optional:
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
	_set_walkers_active(true)
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player != null:
		player.set_can_move(true)


## Pausa o reanuda a los alumnos que van y vienen por el pasillo (SpriteWalker).
func _set_walkers_active(active: bool) -> void:
	for walker: Node in get_tree().get_nodes_in_group(SpriteWalker.WALKERS_GROUP):
		if walker is SpriteWalker:
			if active:
				(walker as SpriteWalker).resume_walking()
			else:
				(walker as SpriteWalker).stop_walking()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
