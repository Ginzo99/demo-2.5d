class_name FollowerNPC
extends Node
## Hace que un NPCWalker siga al Player a distancia (compañero). Si `flag` está activa aparece
## junto al Player al cargar la escena; si no, se oculta y se desactiva.

@export var walker: NPCWalker
@export var flag: String = "school_friend_met"
@export var follow_distance: float = 1.7
@export var follow_stop: float = 1.2
@export var spawn_offset: Vector3 = Vector3(0.9, 0.0, 0.5)
@export var talk: Interactable


func _ready() -> void:
	if walker == null:
		return
	var active: bool = bool(SaveManager.get_flag(flag, false))
	walker.visible = active
	walker.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if talk != null:
		talk.enabled = active
	set_process(active)
	if active:
		_place.call_deferred()


func _place() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
	if player != null:
		walker.global_position = player.global_position + spawn_offset


func _process(_delta: float) -> void:
	if walker == null or walker.is_walking_to_goal():
		return
	var player: PlayerController = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
	if player == null:
		return
	var flat: Vector3 = walker.global_position - player.global_position
	flat.y = 0.0
	if flat.length() > follow_distance:
		walker.approach(player, follow_stop)
