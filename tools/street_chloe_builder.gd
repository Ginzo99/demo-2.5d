class_name StreetChloeBuilder
extends RefCounted
## Añade a school_street un FlagPresence que retira a Chloe (sprite e inspectable) cuando el examen
## ya está hecho: en ese momento está dentro, en el pasillo. Idempotente.

func build(root: Node) -> void:
	var node: FlagPresence = root.get_node_or_null("ChloePresence") as FlagPresence
	if node == null:
		node = FlagPresence.new()
		node.name = "ChloePresence"
		root.add_child(node)
		node.owner = root
	node.flag = "math_exam_done"
	node.present_when_flag = false
	node.targets = [root.get_node("Students/Chloe") as Node3D, root.get_node("Inspectables/Chloe") as Node3D]
