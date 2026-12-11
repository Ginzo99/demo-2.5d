class_name EveningHomeSequence
extends Node
## Vuelta a casa con el pan (salón, de noche):
## 1. Al entrar con `active_flag` (pan comprado), mamá llama a Evan y le espera en la cocina (flecha encima).
## 2. [E] Hablar: Evan le da el pan (sale del inventario), confiesa que no lo ha pagado, mamá pregunta
##    por el examen y reacciona según la nota (`grade_flag`, 4 tramos), Evan dice que no quiere cenar
##    y se despiden. Queda `done_flag`: se abre el paso al pasillo (flecha) y mamá pasa a su charla normal.

signal bread_delivered
signal sequence_finished

const TIER_COUNT: int = 4

@export_group("Flags")
@export var active_flag: String = "bread_bought"
@export var greet_flag: String = "evening_home_greeted"
@export var done_flag: String = "evening_mom_done"
@export var grade_flag: String = "math_exam_grade"
## Nota si por lo que sea no hay examen guardado.
@export var default_grade: int = 5
@export var bread_item: String = "bread"

@export_group("Nodos")
@export var mama: NPCWalker
## Donde espera mamá mientras dura la escena.
@export var mama_spot: Marker3D
## «[E] Hablar» de esta escena (se apaga al terminar).
@export var talk_action: Interactable
## Charla normal de mamá: se apaga mientras esta escena está pendiente.
@export var mama_default_talk: Interactable
## Flecha sobre mamá: se oculta mientras hablan.
@export var mama_arrow: GuideArrow
## Si se deja vacío se busca el DialogueBox de la escena.
@export var dialogue_box: DialogueBox

@export_group("Textos")
@export var greet_delay: float = 0.8
@export var greet_lines: PackedStringArray = PackedStringArray()
@export var give_lines: PackedStringArray = PackedStringArray()
@export var unpaid_lines: PackedStringArray = PackedStringArray()
## La última línea es la de Evan diciendo la nota ({grade}).
@export var exam_lines: PackedStringArray = PackedStringArray()
## Prefijo de las reacciones por tramo: <prefijo>T0_01... (T0 = 9-10, T1 = 7-8, T2 = 5-6, T3 = suspenso).
@export var tier_prefix: String = "EVE_MAMA_"
@export var dinner_lines: PackedStringArray = PackedStringArray()

@export_group("Efectos")
@export var give_sfx: AudioStream = preload("res://assets/audio/sfx/give_item.ogg")
## Tamaño en el mundo del pan que pasa de Evan a mamá.
@export var handoff_size: float = 0.32

var _busy: bool = false


func _ready() -> void:
	if talk_action != null:
		talk_action.interacted.connect(_on_talk)
	if not _flag(active_flag) or _flag(done_flag):
		if talk_action != null:
			talk_action.enabled = false
		return
	if mama_default_talk != null:
		mama_default_talk.enabled = false
	if talk_action != null:
		talk_action.enabled = true
	if mama != null:
		mama.set_active(false)
		if mama_spot != null:
			mama.global_position = mama_spot.global_position
	if not _flag(greet_flag):
		_greet.call_deferred()


func _flag(key: String) -> bool:
	return not key.is_empty() and SaveManager.get_flag(key, false) == true


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController


func _box() -> DialogueBox:
	if dialogue_box == null or not is_instance_valid(dialogue_box):
		dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	return dialogue_box


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Líneas ya traducidas ({grade} sustituido) centradas en mamá.
func _say(keys: PackedStringArray, grade: int = 0) -> void:
	var box: DialogueBox = _box()
	if box == null or keys.is_empty():
		return
	var texts: PackedStringArray = PackedStringArray()
	for key: String in LoopText.resolve(keys):
		texts.append(tr(key).replace("{grade}", str(grade)))
	if box.start_dialogue(DialogueBox.build_lines(texts, "SPK_MOM"), mama):
		await box.dialogue_finished


func _face_each_other(player: PlayerController) -> void:
	if mama == null or player == null:
		return
	mama.face_towards(player.global_position)
	var dx: float = mama.global_position.x - player.global_position.x
	player.face(PlayerController.FACING_SIDE, dx < 0.0)


func _greet() -> void:
	_busy = true
	var player: PlayerController = _player()
	while FadeOverlay.is_busy() or FadeOverlay.is_covering():
		await get_tree().process_frame
	if player != null:
		player.set_can_move(false)
		player.velocity = Vector3.ZERO
	await _wait(greet_delay)
	_face_each_other(player)
	await _say(greet_lines)
	SaveManager.set_flag(greet_flag, true)
	if player != null:
		player.set_can_move(true)
	_busy = false


func _on_talk(player: PlayerController) -> void:
	if _busy or _flag(done_flag):
		return
	_busy = true
	if mama_arrow != null:
		mama_arrow.suppress(true)
	if player != null:
		player.set_can_move(false)
		player.velocity = Vector3.ZERO
	_face_each_other(player)
	await _say(give_lines)
	await _hand_over_bread(player)
	await _say(unpaid_lines)
	var grade: int = int(SaveManager.get_flag(grade_flag, default_grade))
	await _say(exam_lines, grade)
	await _say(_tier_lines(ClassroomExamScene.grade_tier(grade)), grade)
	await _say(dinner_lines)
	SaveManager.set_flag(done_flag, true)
	if talk_action != null:
		talk_action.enabled = false
	if mama_default_talk != null:
		mama_default_talk.enabled = true
	if player != null:
		player.set_can_move(true)
	_busy = false
	SaveManager.autosave()
	sequence_finished.emit()


## <prefijo>T<tramo>_01, _02... hasta que falta una clave.
func _tier_lines(tier: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var t: int = clampi(tier, 0, TIER_COUNT - 1)
	var index: int = 1
	while true:
		var key: String = "%sT%d_%02d" % [tier_prefix, t, index]
		if tr(key) == key:
			break
		lines.append(key)
		index += 1
	return lines


## El pan sale del inventario y «vuela» de las manos de Evan a las de mamá.
func _hand_over_bread(player: PlayerController) -> void:
	var item: ItemData = Inventory.get_item_data(bread_item)
	Inventory.remove_item(bread_item)
	if give_sfx != null:
		AudioManager.play_sfx(give_sfx)
	bread_delivered.emit()
	if item == null or item.icon == null or player == null or mama == null:
		return
	var bread: Sprite3D = Sprite3D.new()
	bread.texture = item.icon
	bread.pixel_size = handoff_size / float(item.icon.get_width())
	bread.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bread.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bread.no_depth_test = true
	bread.render_priority = 5
	get_tree().current_scene.add_child(bread)
	var from: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.1)
	var to: Vector3 = mama.global_position + Vector3(0.0, 1.0, 0.1)
	bread.global_position = from
	bread.scale = Vector3.ONE * 0.2
	var tw: Tween = bread.create_tween()
	tw.tween_property(bread, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(bread, "global_position", (from + to) * 0.5 + Vector3(0.0, 0.3, 0.0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(bread, "global_position", to, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(bread, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(bread.queue_free)
	await tw.finished
	await _wait(0.15)
