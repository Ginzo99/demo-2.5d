extends SceneTree
## Tras la pelea del pasillo Daniel no deja salir (puerta de la calle ni escaleras) hasta recoger la clase.
## Uso: godot --headless --path . -s res://tools/apply_post_fight_blocks.gd
const SCENE: String = "res://scenes/levels/school.tscn"
const AMBUSH_DONE: String = "post_exam_ambush_done"
const TIDIED: String = "classroom_tidied"


func _initialize() -> void:
	var packed: PackedScene = load(SCENE) as PackedScene
	var root_node: Node = packed.instantiate()
	var door: Node = root_node.get_node("Doors/ExitDoor")
	door.set("blocked_after_flag", AMBUSH_DONE)
	door.set("blocked_until_flag", TIDIED)
	door.set("blocked_lines", PackedStringArray(["T_SCHOOL_EXITDOOR_BLOCK_L_01", "T_SCHOOL_EXITDOOR_BLOCK_L_02", "T_SCHOOL_EXITDOOR_BLOCK_L_03"]))
	var stairs: Node = root_node.get_node("StairBlocker")
	stairs.set("relock_flag", AMBUSH_DONE)
	stairs.set("final_flag", TIDIED)
	stairs.set("relock_lines", PackedStringArray(["T_SCHOOL_STAIRBLOCKER_AFTER_L_01", "T_SCHOOL_STAIRBLOCKER_AFTER_L_02", "T_SCHOOL_STAIRBLOCKER_AFTER_L_03"]))
	# Se reempaqueta el mismo recurso (conserva su uid y ruta) y se guarda.
	packed.pack(root_node)
	print("save: ", ResourceSaver.save(packed, SCENE))
	root_node.free()
	quit()
