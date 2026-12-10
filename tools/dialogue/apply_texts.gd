extends SceneTree
## Aplica tools/dialogue/apply.json a las escenas (claves de localización en lines/repeat_lines/...) y las guarda.
## godot --headless --path . -s tools/dialogue/apply_texts.gd

const STAGE_PROP: String = "stage_lines"


func _initialize() -> void:
	var data: Array = []
	for file_name: String in ["apply.json", "apply_b.json"]:
		data.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://tools/dialogue/" + file_name)))
	var by_scene: Dictionary = {}
	for entry: Dictionary in data:
		(by_scene.get_or_add(entry["scene"], []) as Array).append(entry)
	var failed: int = 0
	for scene: String in by_scene:
		var path: String = "res://scenes/%s.tscn" % scene
		var packed: PackedScene = load(path) as PackedScene
		var root: Node = packed.instantiate()
		for entry: Dictionary in by_scene[scene]:
			var node: Node = root.get_node_or_null(NodePath(entry["path"]))
			if node == null:
				printerr("NO NODE ", scene, " ", entry["path"])
				failed += 1
				continue
			if entry["prop"] == STAGE_PROP:
				var stages: Array[PackedStringArray] = []
				for stage: Array in entry["stages"]:
					stages.append(PackedStringArray(stage))
				node.set(STAGE_PROP, stages)
			else:
				node.set(entry["prop"], PackedStringArray(entry["keys"]))
			if entry.has("loop_lines"):
				node.set("loop_lines", PackedStringArray(entry["loop_lines"]))
			if entry.has("loop_repeat_lines"):
				node.set("loop_repeat_lines", PackedStringArray(entry["loop_repeat_lines"]))
		var out: PackedScene = PackedScene.new()
		var pack_error: int = out.pack(root)
		var save_error: int = ResourceSaver.save(out, path)
		print(scene, " pack ", pack_error, " save ", save_error)
		root.free()
	print("fallos: ", failed)
	quit()
