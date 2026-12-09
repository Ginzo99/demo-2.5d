class_name ClassroomExamScene
extends Node
## Escena del examen: Evan y Daniel entran, se sientan, llega Mr. Harris, explica el examen,
## se juega el minijuego de ritmo y, según la nota, hay una conversación u otra con Daniel.
## Mientras dura, el Player no se puede mover. Al terminar queda libre y Daniel le vuelve a seguir.

signal exam_scene_finished(grade: int)

@export_group("Personajes")
@export var daniel: NPCWalker
@export var daniel_talk: InspectableItem
@export var teacher: ClassroomTeacher
@export var teacher_talk: InspectableItem
@export var evan_seated: Node3D
@export var daniel_seated: Node3D

@export_group("Sentarse")
## De pie de espaldas -> sentado (el último es la pose final). Al levantarse se recorren al revés.
@export var evan_sit_frames: Array[Texture2D] = [
	preload("res://assets/sprites/classroom/sit_evan_0.png"),
	preload("res://assets/sprites/classroom/sit_evan_1.png"),
	preload("res://assets/sprites/classroom/sit_evan_2.png"),
	preload("res://assets/sprites/classroom/sit_evan.png"),
]
@export var daniel_sit_frames: Array[Texture2D] = [
	preload("res://assets/sprites/classroom/sit_daniel_0.png"),
	preload("res://assets/sprites/classroom/sit_daniel_1.png"),
	preload("res://assets/sprites/classroom/sit_daniel_2.png"),
	preload("res://assets/sprites/classroom/sit_daniel.png"),
]
@export var sit_frame_time: float = 0.14

@export_group("Recorridos")
## El primer punto es donde aparece; el último, su silla.
@export var evan_path: Array[Marker3D] = []
@export var daniel_path: Array[Marker3D] = []
## Dónde quedan de pie al levantarse.
@export var evan_stand: Marker3D
@export var daniel_stand: Marker3D
@export var teacher_door: Marker3D
@export var teacher_spot: Marker3D
@export var teacher_desk: Marker3D
@export var walk_speed: float = 2.0
## Pasillo entre filas (Z) por el que Daniel sale detrás de Evan.
@export var aisle_z: float = -0.45
@export var aisle_follow_distance: float = 1.9

@export_group("Cámara")
@export var camera: Camera25D
@export var camera_focus: Node3D
@export var shot_entrance: Marker3D
@export var shot_seats: Marker3D
@export var shot_teacher: Marker3D

@export_group("Examen")
@export var minigame: RhythmExamMinigame
@export var done_flag: String = "math_exam_done"
@export var grade_flag: String = "math_exam_grade"

@export_group("Audio")
@export var chair_sfx: AudioStream
@export var door_sfx: AudioStream
@export var bell_sfx: AudioStream

@export_group("Textos")
@export var entrance_lines: PackedStringArray = PackedStringArray([
	"Daniel::Uf. Justo a tiempo. Mira qué caras: parece un velatorio.",
	"Evan::Es un examen de mates. Es un velatorio.",
	"Daniel::Venga, siéntate en nuestro sitio antes de que llegue Harris. Los del medio, como siempre.",
])
@export var seated_lines: PackedStringArray = PackedStringArray([
	"Daniel::Oye. Si me quedo en blanco, tose dos veces.",
	"Evan::¿Y eso de qué te sirve?",
	"Daniel::De nada. Pero me sentiré acompañado.",
])
@export var teacher_lines: PackedStringArray = PackedStringArray([
	"Mr. Harris::Buenos días. Silencio. Más silencio. Ese silencio me vale.",
	"Mr. Harris::Hoy es el examen final. Y no, no se puede ir al baño. Ni «es una emergencia». Tampoco.",
	"Mr. Harris::La dirección quiere «aprendizaje dinámico». Así que este año se contesta a ritmo.",
	"Mr. Harris::Las respuestas bajan por la hoja. Cuando crucen la línea roja, pulsáis su flecha: ← ↓ ↑ → o A S W D.",
	"Mr. Harris::Justo a tiempo, puntúa entero. Tarde o temprano, puntúa menos. Aporrear teclas resta.",
	"Mr. Harris::Y las respuestas con cola se mantienen pulsadas hasta el final. Subrayen con ganas.",
	"Evan::(...¿Esto es legal?)",
	"Mr. Harris::Bolígrafos arriba. Móviles abajo. Podéis empezar.",
])
@export var grade_top_lines: PackedStringArray = PackedStringArray([
	"Mr. Harris::Evan... un {nota}. He repasado el examen tres veces buscando la trampa.",
	"Daniel::¡¿UN {nota}?! ¿Quién eres y qué has hecho con mi amigo?",
	"Evan::No lo sé. Las flechas me hablaban.",
	"Daniel::Vale, a partir de hoy toso yo y contestas tú.",
	"Daniel::Esto hay que celebrarlo. Invitas tú, genio.",
])
@export var grade_good_lines: PackedStringArray = PackedStringArray([
	"Mr. Harris::Un {nota}. Muy digno. No lo estropee celebrándolo.",
	"Daniel::¡Un {nota}! Mírate, casi pareces una persona responsable.",
	"Evan::No te acostumbres.",
	"Daniel::Tu madre va a llorar. De la buena manera, por una vez.",
])
@export var grade_pass_lines: PackedStringArray = PackedStringArray([
	"Mr. Harris::Un {nota}. Aprobado. La estadística le debe un favor.",
	"Daniel::Un {nota}. El número de los supervivientes.",
	"Evan::He sudado cada décima.",
	"Daniel::Un aprobado es un aprobado. Lo que sobra es esfuerzo desperdiciado.",
])
@export var grade_fail_lines: PackedStringArray = PackedStringArray([
	"Mr. Harris::Un {nota}, Evan. Venga a verme. Y traiga a alguien que sepa sumar.",
	"Daniel::...Un {nota}.",
	"Evan::No digas nada.",
	"Daniel::Iba a decir que, mirándolo bien, tiene una forma muy bonita.",
	"Evan::Mi madre me va a matar.",
	"Daniel::Tranquilo. Hay recuperación en junio. Estudiamos juntos... o algo parecido a estudiar.",
])
@export var farewell_lines: PackedStringArray = PackedStringArray([
	"Daniel::Anda, levanta. Que huele a examen y me agobio.",
])

var _running: bool = false
var _walkers: int = 0


func _ready() -> void:
	if evan_seated != null:
		evan_seated.hide()
	if daniel_seated != null:
		daniel_seated.hide()
	if daniel_talk != null:
		daniel_talk.enabled = false
	if teacher_talk != null:
		teacher_talk.enabled = false
		teacher_talk.interacted.connect(_on_teacher_talked_to)
	if SaveManager.get_flag(done_flag, false) == true:
		_setup_after_exam.call_deferred()
	else:
		_run.call_deferred()


func _on_teacher_talked_to(player: PlayerController) -> void:
	if teacher != null:
		teacher.face_towards(player.global_position)


func is_running() -> bool:
	return _running


## 0 = sobresaliente, 1 = notable, 2 = aprobado, 3 = suspenso.
static func grade_tier(grade: int) -> int:
	if grade >= 9:
		return 0
	if grade >= 7:
		return 1
	return 2 if grade >= 5 else 3


func _run() -> void:
	var player: PlayerController = _player()
	if player == null or daniel == null or teacher == null or minigame == null \
			or evan_path.is_empty() or daniel_path.is_empty():
		push_error("ClassroomExamScene: faltan referencias.")
		return
	_running = true
	_freeze(player)
	teacher.hide()
	minigame.prepare()
	# Un instante de margen: SaveManager / SceneDoor colocan al Player al llegar.
	await _wait(0.15)
	_freeze(player)
	player.global_position = evan_path[0].global_position
	daniel.global_position = daniel_path[0].global_position
	player.face(PlayerController.FACING_SIDE, true)
	daniel.face(NPCWalker.FACING_SIDE, true)
	_shot(shot_entrance, true)
	await _wait(1.4)

	daniel.face_towards(player.global_position)
	await _say(entrance_lines, daniel)

	_shot(shot_seats)
	_walkers = 2
	_walk_evan(player)
	_walk_daniel(player)
	while _walkers > 0:
		await get_tree().process_frame
	await _sit(player)
	await _wait(0.6)
	await _say(seated_lines, daniel_seated)

	await _teacher_enters()
	await _say(teacher_lines, teacher)
	AudioManager.play_sfx(bell_sfx)
	_shot(shot_seats)
	await _wait(0.4)
	minigame.start()
	var grade: int = await minigame.finished
	player.set_can_move(false)
	SaveManager.set_flag(grade_flag, grade)

	await _wait(0.6)
	_shot(shot_teacher)
	var lines: PackedStringArray = _lines_for(grade)
	await _say(lines.slice(0, 1), teacher)
	_shot(shot_seats)
	await _say(lines.slice(1), daniel_seated)
	await _say(farewell_lines, daniel_seated)

	await _stand_up(player)
	teacher.walk_to(teacher_desk.global_position)
	SaveManager.set_flag(done_flag, true)
	await _wait(0.5)
	_release(player, grade)
	SaveManager.autosave()
	exam_scene_finished.emit(grade)


## Al volver al aula con el examen hecho: profesor en su mesa y Daniel junto a su sitio, listo para seguirte.
func _setup_after_exam() -> void:
	var player: PlayerController = _player()
	if player == null:
		return
	if teacher != null and teacher_desk != null:
		teacher.global_position = Vector3(teacher_desk.global_position.x, teacher.global_position.y, teacher_desk.global_position.z)
	if daniel != null and daniel_stand != null:
		daniel.global_position = daniel_stand.global_position
		daniel.face(NPCWalker.FACING_DOWN)
	_release(player, int(SaveManager.get_flag(grade_flag, 5)))


func _release(player: PlayerController, grade: int) -> void:
	_running = false
	player.set_physics_process(true)
	player.set_can_move(true)
	if camera != null:
		camera.target = player
	_start_following()
	var tier: int = grade_tier(grade)
	if daniel_talk != null:
		var daniel_after: PackedStringArray = [
			"Daniel::Un {nota}. Te voy a pedir un autógrafo antes de que se te suba.",
			"Daniel::Un {nota}, ¿eh? Hoy te dejo presumir cinco minutos.",
			"Daniel::Aprobado. Salgamos antes de que lo recalcule.",
			"Daniel::Eh. Es solo un número. Un número muy bajito, pero solo uno.",
		]
		daniel_talk.lines = PackedStringArray([daniel_after[tier].replace("{nota}", str(grade))])
		daniel_talk.repeat_lines = PackedStringArray(["Daniel::¿Nos vamos? La puerta está justo ahí."])
		daniel_talk.item_id = "npc_daniel_class"
		daniel_talk.enabled = true
	if teacher_talk != null:
		var teacher_after: PackedStringArray = [
			"Mr. Harris::Sigo sin encontrar la trampa. La seguiré buscando.",
			"Mr. Harris::Un trabajo correcto. En mi idioma, eso es un abrazo.",
			"Mr. Harris::Un cinco es un cero con ambición. Piénselo.",
			"Mr. Harris::La recuperación es el 14 de junio. Apúnteselo. No en la mano.",
		]
		teacher_talk.lines = PackedStringArray([teacher_after[tier]])
		teacher_talk.global_position = Vector3(teacher.global_position.x if teacher_desk == null else teacher_desk.global_position.x, 0.0,
				teacher.global_position.z if teacher_desk == null else teacher_desk.global_position.z + 0.5)
		teacher_talk.enabled = true


func _start_following() -> void:
	if daniel == null:
		return
	var follower: FollowerNPC = FollowerNPC.new()
	follower.name = "DanielFollow"
	follower.walker = daniel
	follower.flag = done_flag
	follower.talk = daniel_talk
	follower.place_on_ready = false
	# En clase deja más hueco: los pasillos entre pupitres son estrechos.
	follower.follow_distance = aisle_follow_distance
	follower.personal_space = 0.9
	if daniel_stand != null and evan_stand != null:
		# De su sitio al de Evan rodeando el pupitre que hay en medio.
		follower.seed_trail([
			Vector3(daniel_stand.global_position.x, 0.0, aisle_z),
			Vector3(evan_stand.global_position.x, 0.0, aisle_z),
		] as Array[Vector3])
	add_child(follower)


func _lines_for(grade: int) -> PackedStringArray:
	var source: PackedStringArray = [grade_top_lines, grade_good_lines, grade_pass_lines, grade_fail_lines][grade_tier(grade)]
	var result: PackedStringArray = PackedStringArray()
	for line: String in source:
		result.append(line.replace("{nota}", str(grade)))
	return result


func _teacher_enters() -> void:
	AudioManager.play_sfx(door_sfx)
	_shot(shot_teacher)
	teacher.global_position = Vector3(teacher_door.global_position.x, teacher.global_position.y, teacher_door.global_position.z)
	teacher.modulate.a = 0.0
	teacher.show()
	create_tween().tween_property(teacher, "modulate:a", 1.0, 0.35)
	await teacher.walk_to(teacher_spot.global_position)
	await _wait(0.4)


func _walk_evan(player: PlayerController) -> void:
	for i: int in range(1, evan_path.size()):
		var target: Vector3 = evan_path[i].global_position
		var direction: Vector3 = _flat_direction(player.global_position, target)
		player.animate_walk(direction * walk_speed)
		await _move(player, target)
	player.animate_walk(Vector3.ZERO)
	_walkers -= 1


func _walk_daniel(player: PlayerController) -> void:
	await _wait(0.35)
	for i: int in range(1, daniel_path.size()):
		var target: Vector3 = daniel_path[i].global_position
		_animate_daniel(_flat_direction(daniel.global_position, target))
		await _move(daniel, target)
	daniel.face_towards(player.global_position)
	_walkers -= 1


func _animate_daniel(direction: Vector3) -> void:
	var sprite: AnimatedSprite3D = daniel.sprite
	if sprite == null:
		return
	var side: bool = absf(direction.x) >= absf(direction.z)
	sprite.flip_h = side and direction.x < 0.0
	var facing: String = "side" if side else ("down" if direction.z > 0.0 else "up")
	sprite.play(StringName("walk_" + facing))


func _move(body: Node3D, target: Vector3) -> void:
	var destination: Vector3 = Vector3(target.x, body.global_position.y, target.z)
	var tween: Tween = create_tween()
	tween.tween_property(body, "global_position", destination, maxf(body.global_position.distance_to(destination) / walk_speed, 0.05))
	await tween.finished


func _flat_direction(from: Vector3, to: Vector3) -> Vector3:
	var offset: Vector3 = to - from
	offset.y = 0.0
	return offset.normalized()


func _sit(player: PlayerController) -> void:
	# Se giran hacia la pizarra antes de sentarse.
	player.face(PlayerController.FACING_UP)
	daniel.face(NPCWalker.FACING_UP)
	await _wait(0.3)
	AudioManager.play_sfx(chair_sfx)
	_show_sit_frame(0)
	player.visual.hide()
	daniel.visible = false
	for seated: Node3D in [evan_seated, daniel_seated]:
		if seated != null:
			seated.show()
	for i: int in range(1, evan_sit_frames.size()):
		await _wait(sit_frame_time)
		_show_sit_frame(i)
	# Rebote al caer en la silla.
	for seated: Node3D in [evan_seated, daniel_seated]:
		var inner: Node3D = seated.get_node_or_null("Sprite") as Node3D if seated != null else null
		if inner == null:
			continue
		var tween: Tween = create_tween()
		tween.tween_property(inner, "position:y", -0.04, 0.09)
		tween.tween_property(inner, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Se levantan (fotogramas al revés) y salen de la silla andando hasta su marca.
func _stand_up(player: PlayerController) -> void:
	AudioManager.play_sfx(chair_sfx)
	for i: int in range(evan_sit_frames.size() - 2, -1, -1):
		_show_sit_frame(i)
		await _wait(sit_frame_time)
	for seated: Node3D in [evan_seated, daniel_seated]:
		if seated != null:
			seated.hide()
	player.visual.show()
	daniel.visible = true
	_walkers = 2
	_leave_seat(player, evan_stand)
	_leave_seat(daniel, daniel_stand)
	while _walkers > 0:
		await get_tree().process_frame


func _leave_seat(body: Node3D, marker: Marker3D) -> void:
	if marker != null:
		var direction: Vector3 = _flat_direction(body.global_position, marker.global_position)
		if body is PlayerController:
			(body as PlayerController).animate_walk(direction * walk_speed)
		else:
			_animate_daniel(direction)
		await _move(body, marker.global_position)
	if body is PlayerController:
		(body as PlayerController).face(PlayerController.FACING_DOWN)
	else:
		daniel.face(NPCWalker.FACING_DOWN)
	_walkers -= 1


func _show_sit_frame(index: int) -> void:
	_set_sit_texture(evan_seated, evan_sit_frames, index)
	_set_sit_texture(daniel_seated, daniel_sit_frames, index)


func _set_sit_texture(seated: Node3D, frames: Array[Texture2D], index: int) -> void:
	var image: Sprite3D = seated.get_node_or_null("Sprite/Image") as Sprite3D if seated != null else null
	if image != null and index >= 0 and index < frames.size():
		image.texture = frames[index]


func _freeze(player: PlayerController) -> void:
	player.set_can_move(false)
	player.set_physics_process(false)
	daniel.set_physics_process(false)


func _shot(marker: Marker3D, snap: bool = false) -> void:
	if camera == null or camera_focus == null or marker == null:
		return
	camera.target = camera_focus
	if snap:
		camera_focus.global_position = marker.global_position
		camera.snap_to_target()
		return
	create_tween().tween_property(camera_focus, "global_position", marker.global_position, 1.4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _say(lines: PackedStringArray, focus: Node3D) -> void:
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, "Daniel"), focus):
		await box.dialogue_finished
	# DialogueBox devuelve el control al cerrar: durante la escena se mantiene bloqueado.
	var player: PlayerController = _player()
	if player != null:
		player.set_can_move(false)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
