class_name SchoolBusStop
extends Node
## Parada del instituto a la vuelta: el bordillo de la calle es una sola pieza, así que se parte en dos con un
## hueco frente a la puerta central del bus (`gate`, lo abre BusArrival al parar). Solo hace falta por la tarde.

@export var curb_edge: CollisionShape3D
@export var bus_arrival: BusArrival
@export var gate_x: float = -9.54
@export var gate_width: float = 1.2
@export var required_flag: String = "afternoon_bench_done"


var _split_done: bool = false


func _ready() -> void:
	if SaveManager.get_flag(required_flag, false) == true:
		_split()
	else:
		SaveManager.flag_changed.connect(_on_flag_changed)


func _on_flag_changed(key: String, value: Variant) -> void:
	if key == required_flag and value == true:
		_split()


func _split() -> void:
	if _split_done or curb_edge == null:
		return
	_split_done = true
	var box: BoxShape3D = curb_edge.shape as BoxShape3D
	if box == null:
		return
	var parent: Node = curb_edge.get_parent()
	var center: Vector3 = curb_edge.position
	var left_end: float = center.x - box.size.x * 0.5
	var right_end: float = center.x + box.size.x * 0.5
	var gate_left: float = gate_x - gate_width * 0.5
	var gate_right: float = gate_x + gate_width * 0.5
	_add_piece(parent, "CurbLeft", left_end, gate_left, box, center)
	_add_piece(parent, "CurbRight", gate_right, right_end, box, center)
	var gate: CollisionShape3D = _add_piece(parent, "CurbGate", gate_left, gate_right, box, center)
	curb_edge.set_deferred("disabled", true)
	if bus_arrival != null:
		bus_arrival.curb_gate = gate


func _add_piece(parent: Node, piece_name: String, from_x: float, to_x: float, template: BoxShape3D, center: Vector3) -> CollisionShape3D:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(maxf(to_x - from_x, 0.01), template.size.y, template.size.z)
	var piece: CollisionShape3D = CollisionShape3D.new()
	piece.name = piece_name
	piece.shape = shape
	piece.position = Vector3((from_x + to_x) * 0.5, center.y, center.z)
	parent.add_child.call_deferred(piece)
	return piece
