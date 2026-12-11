class_name BakeryScene
extends Node
## La panadería del barrio (vuelta a casa, por la tarde):
## 1. Al entrar la primera vez, Evan saluda y la panadera le dice que coja una barra del cesto.
## 2. Evan coge una barra expuesta (PickupItem «Coger»): va al inventario y desaparece del cesto.
## 3. Al hablar con la panadera para pagar, Evan se da cuenta de que no lleva dinero (salto de sorpresa),
##    ella se ríe y se la fía porque son del barrio. Queda `bought_flag` y ya se puede salir.

signal bread_paid

@export var baker: Node3D
@export var baker_talk: Interactable
@export var bread_pickup: PickupItem
## Sitio junto al mostrador desde el que Evan paga (a un lado, para no tapar a la panadera).
@export var pay_spot: Marker3D
@export var walk_speed: float = 1.6
@export_group("Estado")
@export var greet_flag: String = "bakery_greeted"
@export var bought_flag: String = "bread_bought"
## La flag que deja PickupItem al coger la barra ("picked_" + id del objeto).
@export var taken_flag: String = "picked_bread"
@export_group("Diálogo")
@export var greet_delay: float = 0.7
@export var greet_lines: PackedStringArray = PackedStringArray()
## Hablar con ella antes de coger la barra.
@export var wait_lines: PackedStringArray = PackedStringArray()
## Pagar: hasta que Evan se busca la cartera.
@export var pay_lines: PackedStringArray = PackedStringArray()
## Tras el susto: cae en que no lleva dinero.
@export var no_money_lines: PackedStringArray = PackedStringArray()
## La panadera se ríe y se lo fía (la primera línea es la de la risa).
@export var laugh_lines: PackedStringArray = PackedStringArray()
## Hablar con ella cuando ya está todo hecho.
@export var after_lines: PackedStringArray = PackedStringArray()
@export_group("Efectos")
@export var surprise_sfx: AudioStream = preload("res://assets/audio/sfx/surprise.ogg")
@export var laugh_sfx: AudioStream
@export var jump_height: float = 0.2
@export var mark_color: Color = Color("ffe08a")

var _busy: bool = false


func _ready() -> void:
	if baker_talk != null:
		baker_talk.interacted.connect(_on_talk)
	if SaveManager.get_flag(greet_flag, false) != true:
		_greet.call_deferred()


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController


func _box() -> DialogueBox:
	return get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Muestra unas líneas centradas en la panadera y espera a que terminen.
func _say(lines: PackedStringArray, speaker: String = "SPK_BAKER") -> void:
	var box: DialogueBox = _box()
	if box == null or lines.is_empty():
		return
	if box.start_dialogue(DialogueBox.build_lines(lines, speaker), baker):
		await box.dialogue_finished


func _greet() -> void:
	var player: PlayerController = _player()
	if player == null:
		return
	_busy = true
	player.set_can_move(false)
	await _wait(greet_delay)
	await _say(greet_lines)
	SaveManager.set_flag(greet_flag, true)
	_busy = false


func _on_talk(_player_node: PlayerController) -> void:
	if _busy:
		return
	if SaveManager.get_flag(bought_flag, false) == true:
		await _say(after_lines)
	elif SaveManager.get_flag(taken_flag, false) == true:
		await _pay()
	else:
		await _say(wait_lines)


func _pay() -> void:
	var player: PlayerController = _player()
	if player == null:
		return
	_busy = true
	player.set_can_move(false)
	if pay_spot != null:
		await _walk_to(player, pay_spot.global_position)
	_face_baker(player)
	await _say(pay_lines)
	player.set_can_move(false)
	# Se palpa los bolsillos... y nada.
	await _search_pockets(player)
	await _surprise(player)
	await _wait(0.25)
	await _say(no_money_lines)
	player.set_can_move(false)
	_face_baker(player)
	_laugh()
	await _say(laugh_lines)
	SaveManager.set_flag(bought_flag, true)
	SaveManager.autosave()
	bread_paid.emit()
	_busy = false


func _face_baker(player: PlayerController) -> void:
	if baker != null:
		player.face(PlayerController.FACING_SIDE, baker.global_position.x < player.global_position.x)


## Camina (animado) hasta `target` sin control del jugador.
func _walk_to(player: PlayerController, target: Vector3) -> void:
	var from: Vector3 = player.global_position
	target.y = from.y
	var distance: float = from.distance_to(target)
	if distance < 0.05:
		return
	player.scripted_velocity = (target - from).normalized() * walk_speed
	var tw: Tween = create_tween()
	tw.tween_property(player, "global_position", target, distance / walk_speed)
	await tw.finished
	player.scripted_velocity = Vector3.ZERO


## Mira a un lado y a otro, como buscándose la cartera.
func _search_pockets(player: PlayerController) -> void:
	var visual: Node3D = player.visual if player.visual != null else player
	for i: int in 2:
		player.face(PlayerController.FACING_SIDE, i % 2 == 0)
		var tw: Tween = create_tween()
		tw.tween_property(visual, "rotation:z", deg_to_rad(4.0 if i % 2 == 0 else -4.0), 0.14)
		tw.tween_interval(0.3)
		await tw.finished
	var back: Tween = create_tween()
	back.tween_property(visual, "rotation:z", 0.0, 0.1)
	await back.finished
	player.face(PlayerController.FACING_DOWN)
	await _wait(0.15)


## Saltito de sorpresa con exclamación y rayitas alrededor de la cabeza (SurpriseEffect).
func _surprise(player: PlayerController) -> void:
	var visual: Node3D = player.visual if player.visual != null else player
	var head: Vector3 = player.global_position + Vector3(0.0, 1.95, 0.05)
	await SurpriseEffect.play(visual, head, mark_color, jump_height, surprise_sfx)
	await _wait(0.45)


## La panadera se ríe: botecitos rápidos de hombros mientras dice la primera línea.
func _laugh() -> void:
	if laugh_sfx != null:
		AudioManager.play_sfx(laugh_sfx)
	if baker == null:
		return
	var base_y: float = baker.position.y
	var tw: Tween = create_tween()
	for i: int in 7:
		tw.tween_property(baker, "position:y", base_y + 0.035, 0.07).set_trans(Tween.TRANS_SINE)
		tw.tween_property(baker, "position:y", base_y, 0.08).set_trans(Tween.TRANS_SINE)
	var lean: Tween = create_tween()
	lean.tween_property(baker, "rotation:z", deg_to_rad(-3.0), 0.25)
	lean.tween_interval(0.6)
	lean.tween_property(baker, "rotation:z", 0.0, 0.3)
