class_name TimeLoop
extends RefCounted
## Bucle temporal: guarda el estado al empezar el día (al dormirse en el prólogo) y lo restaura
## en cada vuelta. Se conservan los coleccionables (inventario y flags «picked_<id>») y loop_count.

## Estado guardado al empezar el capítulo 1 (flags + inventario).
const DAY_START_FLAG: String = "day_start_state"
const LOOP_FLAG: String = "loop_count"
const PICKED_PREFIX: String = "picked_"
const BEDROOM_SCENE: String = "res://scenes/levels/bedroom.tscn"
## Vuelta en la que mamá recuerda el examen y empieza el montaje (bucle 3).
const MONTAGE_LOOP: int = 3
## Vuelta final del capítulo: Evan despierta y asume que está atrapado.
const TRAPPED_LOOP: int = 4
## Si no hay estado guardado (partidas antiguas), se conservan estas flags del prólogo.
const PROLOGUE_FLAGS: PackedStringArray = [
	"woke_up", "tutorial_move_done", "teeth_task", "teeth_brushed", "pizza_task", "pizza_taken",
	"pizza_in_microwave", "pizza_eaten", "chapter1_started", "used_computer", "saw_homework",
]


static func _node(node_name: String) -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(NodePath(node_name)) if tree != null else null


static func current_loop() -> int:
	return LoopText.loop_count()


## Foto del estado al empezar el día. Llamar justo después de poner `chapter1_started`.
static func snapshot_day_start() -> void:
	var save: Node = _node("SaveManager")
	var inventory: Node = _node("Inventory")
	if save == null or inventory == null:
		return
	var flags: Dictionary = (save.get(&"story_flags") as Dictionary).duplicate(true)
	flags.erase(DAY_START_FLAG)
	flags.erase(LOOP_FLAG)
	save.call(&"set_flag", DAY_START_FLAG, {"flags": flags, "inventory": inventory.call(&"get_state")})


## Pasa a la siguiente vuelta: restaura el día, conserva coleccionables y suma loop_count.
## Devuelve la nueva vuelta. No cambia de escena.
static func begin_next_loop() -> int:
	var save: Node = _node("SaveManager")
	var inventory: Node = _node("Inventory")
	if save == null or inventory == null:
		return 1
	var loop: int = int(save.call(&"get_loop_count")) + 1
	var old_flags: Dictionary = save.get(&"story_flags") as Dictionary
	var snapshot: Variant = old_flags.get(DAY_START_FLAG, null)

	var flags: Dictionary = {}
	if snapshot is Dictionary and (snapshot as Dictionary).get("flags", null) is Dictionary:
		flags = ((snapshot as Dictionary)["flags"] as Dictionary).duplicate(true)
	else:
		for key: String in PROLOGUE_FLAGS:
			if old_flags.has(key):
				flags[key] = old_flags[key]
		flags["chapter1_started"] = true
		flags["woke_up"] = true

	# Coleccionables: lo conseguido en cualquier vuelta se queda.
	var state: Dictionary = inventory.call(&"get_state") as Dictionary
	var collected: Array = (state.get("collectibles", []) as Array).duplicate()
	for key: Variant in old_flags.keys():
		var text: String = str(key)
		if text.begins_with(PICKED_PREFIX) and _is_collectible(inventory, text.trim_prefix(PICKED_PREFIX)):
			flags[text] = old_flags[key]

	var new_inventory: Dictionary = {"items": {}, "collectibles": collected}
	if snapshot is Dictionary and (snapshot as Dictionary).get("inventory", null) is Dictionary:
		var start_inv: Dictionary = (snapshot as Dictionary)["inventory"] as Dictionary
		new_inventory["items"] = (start_inv.get("items", {}) as Dictionary).duplicate(true)
		for item_id: Variant in start_inv.get("collectibles", []) as Array:
			if not collected.has(item_id):
				collected.append(item_id)

	if snapshot is Dictionary:
		flags[DAY_START_FLAG] = (snapshot as Dictionary).duplicate(true)
	else:
		flags[DAY_START_FLAG] = {"flags": flags.duplicate(true), "inventory": {"items": {}, "collectibles": []}}
	flags[LOOP_FLAG] = loop
	save.set(&"story_flags", flags)
	(save.get(&"dialogue_state") as Dictionary).clear()
	inventory.call(&"set_state", new_inventory)
	return loop


static func _is_collectible(inventory: Node, item_id: String) -> bool:
	var item: ItemData = inventory.call(&"get_item_data", item_id) as ItemData
	return item != null and item.is_collectible()
