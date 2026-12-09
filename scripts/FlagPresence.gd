class_name FlagPresence
extends Node
## Muestra u oculta nodos (con su colisión) según una marca de SaveManager. Sirve para personajes
## que cambian de sitio con la historia: p. ej. Chloe está en la calle hasta que acaba el examen.

@export var flag: String = ""
## Con `true` los nodos solo están presentes mientras la marca esté activa; con `false`, mientras NO lo esté.
@export var present_when_flag: bool = false
@export var targets: Array[Node3D] = []

const SAVED_LAYER_META: StringName = &"fp_saved_layer"


func _ready() -> void:
	var present: bool = bool(SaveManager.get_flag(flag, false)) == present_when_flag
	for target: Node3D in targets:
		_set_present(target, present)


func _set_present(target: Node3D, present: bool) -> void:
	if target == null:
		return
	target.visible = present
	for body: Node in target.find_children("*", "CollisionObject3D", true, false):
		var object: CollisionObject3D = body as CollisionObject3D
		if not object.has_meta(SAVED_LAYER_META):
			object.set_meta(SAVED_LAYER_META, object.collision_layer)
		object.collision_layer = int(object.get_meta(SAVED_LAYER_META)) if present else 0
	var item: InspectableItem = target as InspectableItem
	if item != null:
		item.enabled = present
