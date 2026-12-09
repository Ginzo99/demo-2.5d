@tool
class_name SchoolStreetBuilder
extends StreetBuilder
## Calle del instituto: edificio de ladrillo con entrada y rótulo, bloque de pisos y papelería.
## Usa las mismas piezas 3D que la calle de casa.

const STONE_TINT: Color = Color("d9cfc0")


func _build_layout() -> void:
	_end_house(-22.75, -16.25, "plaster_blue")
	_flats(-16.25, -9.75)
	_school(-9.75, 9.75)
	_stationery(9.75, 16.25)
	_end_house(16.25, 22.75, "plaster_cream")
	for x: float in [-16.25, -9.75, 9.75, 16.25]:
		_drainpipe(x)


func _flats(x0: float, x1: float) -> void:
	var cx: float = (x0 + x1) * 0.5
	var ground: Array[Rect2] = [_opening(cx - 2.0, 0.85, 1.1, 1.35), _opening(cx, 0.1, 1.25, 2.4), _opening(cx + 2.0, 0.85, 1.1, 1.35)]
	var upper: Array[Rect2] = [_opening(cx - 2.0, 3.2, 1.0, 1.75), _opening(cx, 3.2, 1.0, 1.75), _opening(cx + 2.0, 3.2, 1.0, 1.75)]
	_shell(x0, x1, _mat("plaster_ochre"), ground, upper)
	_window(ground[0], _lit("room_warm"), Color("9a4f3a"))
	_door(ground[1], Color("5a6a3a"))
	_window(ground[2], _mat("glass_sky", Color.WHITE, 0.15), Color("9a4f3a"))
	for i: int in upper.size():
		_window(upper[i], _mat("glass_sky", Color.WHITE, 0.15), Color.TRANSPARENT)
		_balcony(upper[i].get_center().x, 3.2, i != 1)
	_lantern(cx + 0.95, 2.1)


func _school(x0: float, x1: float) -> void:
	var entrance: Rect2 = _opening(0.0, 0.1, 3.0, 2.55)
	var ground: Array[Rect2] = [_opening(-8.2, 0.8, 1.2, 1.65), _opening(-5.9, 0.8, 1.2, 1.65), _opening(-3.4, 0.8, 1.2, 1.65),
			entrance, _opening(3.4, 0.8, 1.2, 1.65), _opening(5.9, 0.8, 1.2, 1.65), _opening(8.2, 0.8, 1.2, 1.65)]
	var upper: Array[Rect2] = []
	for x: float in [-8.2, -5.9, -3.4, -1.15, 1.15, 3.4, 5.9, 8.2]:
		upper.append(_opening(x, 3.75, 1.15, 1.45))
	_shell(x0, x1, _mat("brick"), ground, upper, 3.55)
	for i: int in ground.size():
		if ground[i] != entrance:
			_window(ground[i], _lit("room_warm") if i == 1 or i == 4 else _mat("glass_sky", Color.WHITE, 0.15), Color.TRANSPARENT)
	for i: int in upper.size():
		_window(upper[i], _lit("room_warm") if i % 3 == 1 else _mat("glass_sky", Color.WHITE, 0.15), Color.TRANSPARENT)
	_entrance(entrance)
	# Pilastras de piedra a ambos lados de la entrada y entre aulas.
	for x: float in [-7.05, -4.65, -2.15, 2.15, 4.65, 7.05]:
		var big: bool = absf(x) < 3.0
		_box(Vector3(0.4 if big else 0.22, 3.5, 0.2 if big else 0.1), Vector3(x, 1.75, wall_z + (0.07 if big else 0.02)), _mat("trim", STONE_TINT))
		_box(Vector3(0.52 if big else 0.32, 0.18, 0.28 if big else 0.16), Vector3(x, 3.45, wall_z + 0.08), _mat("stone"))
	_box(Vector3(4.3, 0.56, 0.14), Vector3(0.0, 3.1, wall_z + 0.08), _mat("trim"))
	_quad("sign_school", Vector2(3.9, 0.44), Vector3(0.0, 3.1, wall_z + 0.158))
	_lantern(-1.75, 2.15)
	_lantern(1.75, 2.15)
	_ivy(Vector3(-9.2, 0.9, wall_z), 8)


## Portal del instituto: dos hojas de doble puerta bajo un dintel de piedra, con escalinata.
func _entrance(r: Rect2) -> void:
	_door(_opening(-0.75, r.position.y, 1.36, r.size.y), Color("9a3f36"), true)
	_door(_opening(0.75, r.position.y, 1.36, r.size.y), Color("9a3f36"), true)
	_box(Vector3(3.6, 0.2, 0.3), Vector3(0.0, r.end.y + 0.18, wall_z + 0.1), _mat("trim"))
	_box(Vector3(3.5, 0.07, 0.62), Vector3(0.0, 0.035, wall_z + 0.28), _mat("stone", Color("e8e0d4")))


func _stationery(x0: float, x1: float) -> void:
	var shop: Rect2 = Rect2(10.35, 0.55, 3.6, 1.7)
	var door: Rect2 = _opening(14.9, 0.1, 1.15, 2.35)
	var upper: Array[Rect2] = [_opening(11.1, 3.65, 1.0, 1.3), _opening(13.0, 3.65, 1.0, 1.3), _opening(14.9, 3.65, 1.0, 1.3)]
	_shell(x0, x1, _mat("plaster_cream"), [shop, door], upper, 3.38)
	for r: Rect2 in upper:
		_window(r, _lit("room_pink"), Color("2f5f9e"))
	_magazine_window(shop)
	_door(door, Color("2f5f9e"), true)
	_awning(10.05, 14.25, 2.68, Color("2f6fc4"))
	_box(Vector3(2.9, 0.52, 0.1), Vector3(12.2, 3.06, wall_z + 0.05), _mat("wood", Color("2c4a6e")))
	_quad("sign_stationery", Vector2(2.7, 0.49), Vector3(12.2, 3.06, wall_z + 0.11))
	_lantern(15.85, 2.1)


## Escaparate de la papelería: baldas con libretas de seis colores.
func _magazine_window(r: Rect2) -> void:
	var cx: float = r.get_center().x
	var back: float = wall_z - recess
	_box(Vector3(r.size.x, r.size.y, 0.02), Vector3(cx, r.get_center().y, back), _glow(Color("d8c49a"), 0.5))
	for shelf: int in 3:
		var y: float = r.position.y + 0.1 + float(shelf) * 0.52
		_box(Vector3(r.size.x - 0.1, 0.05, 0.17), Vector3(cx, y, back + 0.09), _mat("wood", Color("a8683f")))
		for i: int in 11:
			var x: float = r.position.x + 0.22 + float(i) * 0.31
			_sprite("res://assets/sprites/decor/notebook_%d.png" % ((i + shelf * 2) % 6), Vector3(x, y + 0.025, back + 0.09), 0.0085)
	for x: float in [r.position.x + 0.04, cx, r.end.x - 0.04]:
		_box(Vector3(0.07, r.size.y, 0.1), Vector3(x, r.get_center().y, wall_z - 0.05), _mat("wood", Color("2c4a6e")))
	for y: float in [r.position.y + 0.03, r.end.y - 0.03]:
		_box(Vector3(r.size.x + 0.1, 0.09, 0.16), Vector3(cx, y, wall_z - 0.02), _mat("wood", Color("2c4a6e")))
