extends SceneTree
## Vuelca todos los textos de diálogo de las escenas a un JSON legible (clave = escena|ruta|propiedad).
## godot --headless --path . -s tools/dialogue/dump_texts.gd -- salida.json

const SCENES: Array[String] = [
	"levels/bedroom", "levels/bathroom", "levels/hallway", "levels/livingroom", "levels/street", "levels/bus",
	"levels/school_street", "levels/school", "levels/classroom", "characters/Daniel", "characters/Mama", "characters/Player",
]
const PROPS: Array[String] = ["lines", "repeat_lines", "flag_lines", "locked_lines", "locked_flag_lines", "enter_lines", "enter_repeat_lines",
	"black_thoughts", "monologue_lines", "sleep_lines", "morning_lines", "before_lines", "after_lines", "fridge_lines", "microwave_lines",
	"ding_lines", "eat_lines", "mom_lines", "intro_lines", "arrive_lines", "sit_lines", "perfect_lines", "fail_lines", "first_close_lines", "pre_lines", "pickup_lines"]


func _initialize() -> void:
	var out: Dictionary = {}
	for key: String in SCENES:
		var packed: PackedScene = load("res://scenes/%s.tscn" % key) as PackedScene
		var root: Node = packed.instantiate()
		_walk(root, root, key, out)
		root.free()
	var path: String = OS.get_cmdline_user_args()[0]
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "\t", false))
	file.close()
	print("textos: ", out.size())
	quit()


func _walk(node: Node, root: Node, scene: String, out: Dictionary) -> void:
	var script: Script = node.get_script() as Script
	if script != null:
		for prop: String in PROPS:
			var value: Variant = node.get(prop)
			if value is PackedStringArray and not (value as PackedStringArray).is_empty():
				out["%s|%s|%s" % [scene, root.get_path_to(node), prop]] = Array(value)
		var stages: Variant = node.get("stage_lines")
		if stages is Array and not (stages as Array).is_empty():
			var flags: Variant = node.get("stage_flags")
			out["%s|%s|stage_lines" % [scene, root.get_path_to(node)]] = {"flags": Array(flags), "stages": (stages as Array).map(func(s: Variant) -> Array: return Array(s))}
	for child: Node in node.get_children():
		_walk(child, root, scene, out)
