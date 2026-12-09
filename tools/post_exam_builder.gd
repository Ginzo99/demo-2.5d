@tool
class_name PostExamBuilder
extends RefCounted
## Crea en el editor los nodos de PostExamSequence en la escena abierta (school.tscn).
## Uso: abre scenes/levels/school.tscn, abre este script en el editor de scripts y pulsa
## Archivo → Ejecutar (Ctrl+Mayús+X). Después guarda la escena (Ctrl+S). Es seguro repetirlo:
## si ya existe el nodo PostExam no hace nada.

const KIDS: String = "res://assets/sprites/kids/"
const SHAPE_KID_SIZE: Vector3 = Vector3(0.6, 1.8, 0.5)

var _root: Node


func build(root: Node) -> void:
	_root = root
	if _root == null or _root.scene_file_path != "res://scenes/levels/school.tscn":
		push_error("setup_post_exam: abre scenes/levels/school.tscn y vuelve a ejecutar.")
		return
	_ensure_door_spawn()
	var markers: Node3D = _root.get_node_or_null("PostExamMarkers") as Node3D
	if markers == null:
		markers = _add(_root, Node3D.new(), "PostExamMarkers")
	# Los matones bajan por la escalera (x 3.6 -> 8.8, sube hacia +X) y caminan hacia Evan, que aparece en -29.2.
	var points: Dictionary = {
		"StairFoot": Vector3(3.6, 0.0, -30.0),
		"BrockFrom": Vector3(8.5, 1.85, -30.1), "BrockSpot": Vector3(1.15, 0.0, -29.95), "BrockExit": Vector3(8.5, 1.85, -30.1),
		"TobyFrom": Vector3(8.9, 1.95, -29.8), "TobySpot": Vector3(2.1, 0.0, -29.65), "TobyExit": Vector3(8.9, 1.95, -29.8),
		"HarrisFrom": Vector3(1.3, 0.0, -23.0), "HarrisSpot": Vector3(1.3, 0.0, -28.7),
	}
	for point_name: String in points:
		var marker: Marker3D = markers.get_node_or_null(point_name) as Marker3D
		if marker == null:
			marker = _add(markers, Marker3D.new(), point_name)
		marker.position = points[point_name]
	var old_trigger: Node = _root.get_node_or_null("AmbushTrigger")
	if old_trigger != null:
		old_trigger.free()
	var existing: PostExamSequence = _root.get_node_or_null("PostExam") as PostExamSequence
	if existing != null:
		existing.stairs_foot = markers.get_node("StairFoot")
	if _root.has_node("PostExam"):
		print("setup_post_exam: PostExam ya existe; solo se han actualizado los puntos de paso.")
		return

	var cast: Node3D = _add(_root, Node3D.new(), "PostExamCast")
	var brock: Node3D = _actor(cast, "Brock", KIDS + "stand_hoodie.png", 0.00754, 0.935, Vector3(0.0, 0.0, -31.75))
	var toby: Node3D = _actor(cast, "Toby", KIDS + "stand_chris.png", 0.00683, 0.847, Vector3(0.0, 0.0, -31.75))
	var harris: Node3D = _actor(cast, "Harris", "res://assets/sprites/classroom/teacher_idle_down.png", 0.0073, 0.956, Vector3(1.3, 0.0, -23.0))
	for actor: Node3D in [brock, toby, harris]:
		actor.visible = false

	var students: Node = _root.get_node("Students")
	var chloe: Node3D = _actor(students, "Chloe", KIDS + "stand_chloe.png", 0.00703, 0.9263, Vector3(1.6, 0.0, -7.6))
	chloe.visible = false

	var talk: InspectableItem = _instance_inspectable("ChloeTalk", Vector3(1.6, 0.0, -7.6))
	talk.item_id = "school_hall_chloe"
	talk.enabled = false

	var sequence: PostExamSequence = _add(_root, PostExamSequence.new(), "PostExam")
	sequence.daniel = _root.get_node("Daniel")
	sequence.chloe = chloe
	sequence.chloe_talk = talk
	sequence.marcus_talk = _root.get_node("Inspectables/Marcus")
	sequence.brock = brock
	sequence.toby = toby
	sequence.harris = harris
	sequence.brock_from = markers.get_node("BrockFrom")
	sequence.brock_spot = markers.get_node("BrockSpot")
	sequence.brock_exit = markers.get_node("BrockExit")
	sequence.toby_from = markers.get_node("TobyFrom")
	sequence.toby_spot = markers.get_node("TobySpot")
	sequence.toby_exit = markers.get_node("TobyExit")
	sequence.stairs_foot = markers.get_node("StairFoot")
	sequence.harris_from = markers.get_node("HarrisFrom")
	sequence.harris_spot = markers.get_node("HarrisSpot")
	print("setup_post_exam: listo. Guarda la escena con Ctrl+S.")


## La puerta de mates deja a Evan un poco fuera del aula (no dentro del hueco de la puerta).
func _ensure_door_spawn() -> void:
	var door: Node = _root.get_node_or_null("Doors/MathDoor")
	if door == null or door.get_node_or_null("SpawnPoint") != null:
		return
	var spawn: Marker3D = _add(door, Marker3D.new(), "SpawnPoint")
	spawn.position = Vector3(-0.5, 0.0, 2.7)
	door.set("spawn_point", spawn)


func _add(parent: Node, node: Node, node_name: String) -> Variant:
	node.name = node_name
	parent.add_child(node)
	node.owner = _root
	return node


## Sprite de pie (como Pablo o Sara) con su cuerpo sólido para que corte el paso.
func _actor(parent: Node, node_name: String, texture_path: String, pixel: float, sprite_y: float, at: Vector3) -> Node3D:
	var holder: Node3D
	var sprite: Sprite3D = Sprite3D.new()
	if parent.name == "Students":
		holder = sprite
	else:
		holder = _add(parent, Node3D.new(), node_name)
		holder.position = at
		_add(holder, sprite, "Sprite")
	sprite.texture = load(texture_path)
	sprite.pixel_size = pixel
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.set_script(load("res://scripts/SpriteIdle.gd"))
	if holder == sprite:
		_add(parent, sprite, node_name)
		sprite.position = Vector3(at.x, sprite_y, at.z)
	else:
		sprite.position = Vector3(0.0, sprite_y, 0.0)
	var body: StaticBody3D = _add(holder, StaticBody3D.new(), "Body")
	body.position = Vector3(0.0, 0.9, 0.0) if holder != sprite else Vector3(0.0, 0.9 - sprite_y, 0.0)
	var shape: CollisionShape3D = _add(body, CollisionShape3D.new(), "CollisionShape3D")
	var box: BoxShape3D = BoxShape3D.new()
	box.size = SHAPE_KID_SIZE
	shape.shape = box
	return holder


func _instance_inspectable(node_name: String, at: Vector3) -> InspectableItem:
	var item: InspectableItem = (load("res://scenes/props/InspectableItem.tscn") as PackedScene).instantiate()
	item.name = node_name
	_root.get_node("Inspectables").add_child(item)
	item.owner = _root
	item.position = at
	item.prompt_text = "Hablar"
	var shape: CollisionShape3D = item.get_node("CollisionShape3D")
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.6, 1.8, 1.6)
	shape.shape = box
	return item
