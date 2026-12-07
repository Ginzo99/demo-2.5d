extends SceneTree
## Escaparates detallados: panadería (facade_bakery.png) y papelería (facade_kiosk.png), 162 x 170 px
## (misma rejilla y escaparate que antes, para que cuadren las máscaras de luz de build_dawn.gd).
## Uso: godot --headless --path . -s res://tools/build_shops.gd   (y luego build_dawn.gd)

const TEX_DIR: String = "res://assets/textures/street/"
const INK: Color = Color("2b2d42")
const WHITE: Color = Color("f6f2e6")
const W: int = 162
const H: int = 170

## Fuente 3x5 (mayúsculas, cifras y algunos signos).
const FONT: Dictionary = {
	"K": ["101", "101", "110", "101", "101"],
	"A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
	"C": ["011", "100", "100", "100", "011"], "D": ["110", "101", "101", "101", "110"],
	"E": ["111", "100", "110", "100", "111"], "F": ["111", "100", "110", "100", "100"],
	"G": ["011", "100", "101", "101", "011"], "H": ["101", "101", "111", "101", "101"],
	"I": ["111", "010", "010", "010", "111"], "J": ["001", "001", "001", "101", "010"],
	"L": ["100", "100", "100", "100", "111"], "M": ["101", "111", "111", "101", "101"],
	"N": ["110", "101", "101", "101", "101"], "O": ["010", "101", "101", "101", "010"],
	"P": ["110", "101", "110", "100", "100"], "R": ["110", "101", "110", "101", "101"],
	"S": ["011", "100", "010", "001", "110"], "T": ["111", "010", "010", "010", "010"],
	"U": ["101", "101", "101", "101", "111"], "V": ["101", "101", "101", "101", "010"],
	"X": ["101", "101", "010", "101", "101"], "Y": ["101", "101", "010", "010", "010"],
	"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
	"2": ["110", "001", "010", "100", "111"], "3": ["110", "001", "010", "001", "110"],
	"5": ["111", "100", "110", "001", "110"], "7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "110"],
	".": ["000", "000", "000", "000", "010"], ",": ["000", "000", "000", "010", "100"],
	"-": ["000", "000", "111", "000", "000"], "%": ["101", "001", "010", "100", "101"],
	" ": ["000", "000", "000", "000", "000"],
}


func _initialize() -> void:
	print("facade_bakery.png -> ", error_string(_bakery().save_png(TEX_DIR + "facade_bakery.png")))
	print("facade_kiosk.png -> ", error_string(_stationery().save_png(TEX_DIR + "facade_kiosk.png")))
	quit()


# ------------------------------------------------------------------ Ayudas

func _noise(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFF) / 255.0


func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func _rect(img: Image, r: Rect2i, c: Color) -> void:
	img.fill_rect(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())), c)


func _frame(img: Image, r: Rect2i, c: Color, t: int = 1) -> void:
	_rect(img, Rect2i(r.position.x, r.position.y, r.size.x, t), c)
	_rect(img, Rect2i(r.position.x, r.end.y - t, r.size.x, t), c)
	_rect(img, Rect2i(r.position.x, r.position.y, t, r.size.y), c)
	_rect(img, Rect2i(r.end.x - t, r.position.y, t, r.size.y), c)


func _blob(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y: int in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x: int in range(floori(cx - rx), ceili(cx + rx) + 1):
			var dx: float = (float(x) + 0.5 - cx) / rx
			var dy: float = (float(y) + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				_px(img, x, y, c)


func _text(img: Image, text: String, at: Vector2i, c: Color, scale: int = 1) -> void:
	var x: int = at.x
	for ch: String in text:
		var glyph: Array = FONT.get(ch, FONT[" "])
		for gy: int in 5:
			var row: String = glyph[gy]
			for gx: int in 3:
				if row[gx] == "1":
					_rect(img, Rect2i(x + gx * scale, at.y + gy * scale, scale, scale), c)
		x += 4 * scale


func _text_width(text: String, scale: int) -> int:
	return text.length() * 4 * scale - scale


func _base(wall: Color, roof: Color) -> Image:
	var img: Image = Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y: int in H:
		for x: int in W:
			img.set_pixel(x, y, wall.darkened((_noise(x, y) - 0.5) * 0.07))
	for y: int in 12:
		for x: int in W:
			var c: Color = roof.darkened(0.12) if (x + (y / 3) * 3) % 6 == 0 else roof
			if y % 3 == 2:
				c = roof.darkened(0.25)
			img.set_pixel(x, y, c.darkened((_noise(x * 5, y) - 0.5) * 0.08))
	_rect(img, Rect2i(0, 12, W, 2), INK)
	_rect(img, Rect2i(0, 14, W, 2), wall.lightened(0.18))
	_rect(img, Rect2i(0, H - 8, W, 8), Color("8f8a80"))
	_rect(img, Rect2i(0, H - 8, W, 1), Color("b9b4aa"))
	for x: int in range(6, W, 17): # Junta de las losas del zócalo.
		_rect(img, Rect2i(x, H - 7, 1, 7), Color("77726a"))
	_rect(img, Rect2i(0, 0, 1, H), wall.darkened(0.25))
	_rect(img, Rect2i(W - 1, 0, 1, H), wall.darkened(0.25))
	return img


## Idéntica a build_street.gd::_window (el cristal debe conservar el degradado exacto).
func _window(img: Image, r: Rect2i, frame: Color, shutters: Color = Color(0, 0, 0, 0), flowers: bool = false) -> void:
	if shutters.a > 0.0:
		for sx: int in [r.position.x - 6, r.end.x + 1]:
			_rect(img, Rect2i(sx, r.position.y, 5, r.size.y), shutters)
			for y: int in range(r.position.y + 1, r.end.y - 1, 2):
				_rect(img, Rect2i(sx, y, 5, 1), shutters.darkened(0.2))
	_rect(img, r.grow(1), INK)
	_rect(img, r, frame)
	var glass: Rect2i = r.grow(-2)
	for y: int in range(glass.position.y, glass.end.y):
		for x: int in range(glass.position.x, glass.end.x):
			var t: float = float(y - glass.position.y) / float(maxi(glass.size.y - 1, 1))
			var c: Color = Color("bfe1f2").lerp(Color("6f9fc4"), t)
			if (x - glass.position.x) - (y - glass.position.y) / 2 == 2:
				c = Color("eaf7fd")
			img.set_pixel(x, y, c)
	_rect(img, Rect2i(r.position.x + r.size.x / 2 - 1, r.position.y, 2, r.size.y), frame)
	_rect(img, Rect2i(r.position.x, r.position.y + r.size.y / 2 - 1, r.size.x, 2), frame)
	_rect(img, Rect2i(r.position.x - 2, r.end.y, r.size.x + 4, 2), Color("d8d2c4"))
	_rect(img, Rect2i(r.position.x - 2, r.end.y + 2, r.size.x + 4, 1), INK)
	if flowers:
		_rect(img, Rect2i(r.position.x - 1, r.end.y - 4, r.size.x + 2, 4), Color("8a5a3c"))
		var cols: Array[Color] = [Color("e8645a"), Color("ffcf3d"), Color("e27a9a"), Color("f2f1ec")]
		for x: int in range(r.position.x, r.end.x, 2):
			img.set_pixel(x, r.end.y - 6, Color("3a7a47"))
			img.set_pixel(x, r.end.y - 5, Color("4f9a5a"))
			img.set_pixel(x + 1, r.end.y - 6, cols[(x / 2) % cols.size()])


## Brillo diagonal sobre un cristal (mezcla un poco de blanco).
func _glare(img: Image, r: Rect2i, strength: float = 0.22) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var d: int = (x - r.position.x) + (y - r.position.y) * 2
			if (d % 31) < 3 or (d + 14) % 47 < 2:
				var c: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, c.lerp(Color.WHITE, strength))


func _awning(img: Image, x0: int, x1: int, y0: int, y1: int, a: Color, b: Color, stripe: int) -> void:
	for x: int in range(x0, x1):
		var col: Color = a if ((x - x0) / stripe) % 2 == 0 else b
		for y: int in range(y0, y1):
			var shade: float = float(y - y0) / float(maxi(y1 - y0, 1))
			img.set_pixel(x, y, col.darkened(shade * 0.16))
		# Festón redondeado.
		var phase: int = (x - x0) % (stripe)
		var drop: int = 3 if phase > 0 and phase < stripe - 1 else 2
		for k: int in drop:
			_px(img, x, y1 + k, col.darkened(0.2 + float(k) * 0.05))
	_rect(img, Rect2i(x0, y0 - 1, x1 - x0, 1), INK)
	# Sombra bajo el toldo.
	for x: int in range(x0 + 2, x1 - 2):
		for k: int in 3:
			var c: Color = img.get_pixel(x, y1 + 4 + k)
			img.set_pixel(x, y1 + 4 + k, c.darkened(0.28 - float(k) * 0.08))


func _door(img: Image, r: Rect2i, color: Color) -> void:
	_rect(img, r.grow(3), Color("e8e2d2"))
	_rect(img, r.grow(1), INK)
	_rect(img, r, color)
	for i: int in 2:
		var panel: Rect2i = Rect2i(r.position.x + 3, r.position.y + 12 + i * ((r.size.y - 16) / 2), r.size.x - 6, (r.size.y - 22) / 2)
		_frame(img, panel, color.darkened(0.22))
		_rect(img, Rect2i(panel.position.x + 1, panel.position.y + 1, panel.size.x - 2, 1), color.lightened(0.2))
	_rect(img, Rect2i(r.position.x + 2, r.position.y + 2, r.size.x - 4, 7), Color("bfe1f2"))
	_rect(img, Rect2i(r.position.x + r.size.x / 2, r.position.y + 2, 1, 7), color.darkened(0.2))
	_rect(img, Rect2i(r.end.x - 5, r.position.y + r.size.y / 2, 2, 2), Color("d8b34a"))


# ------------------------------------------------------------------ Panadería

func _bakery() -> Image:
	var wall: Color = Color("e7d7c0")
	var img: Image = _base(wall, Color("8a5a3c"))
	var ground: int = H - 8
	_rect(img, Rect2i(0, H / 2 - 4, W, 3), Color("cbb79c")) # Imposta.
	# Planta alta: tres ventanas con contraventanas y flores; ropa en una.
	for i: int in 3:
		_window(img, Rect2i(24 + i * 46, 32, 22, 30), Color("f6f2e6"), Color("8a5a3c"), i != 1)
	_rect(img, Rect2i(70, 66, 24, 1), INK)
	for k: int in 3:
		_rect(img, Rect2i(72 + k * 8, 67, 5, 7), [Color("f6f2e6"), Color("e8a8a0"), Color("9cc3e6")][k])
	# Planta baja de madera, con tablones y zócalo de latón.
	_rect(img, Rect2i(8, 102, W - 16, 60), Color("7a4c32"))
	for x: int in range(12, W - 8, 7):
		_rect(img, Rect2i(x, 108, 1, 50), Color("6a4029"))
	_rect(img, Rect2i(8, 156, W - 16, 6), Color("4d2e1d"))
	_rect(img, Rect2i(8, 156, W - 16, 1), Color("d8b34a"))
	# Rótulo verde con letras doradas y espigas.
	var sign: Rect2i = Rect2i(28, 70, 106, 20)
	_rect(img, sign.grow(1), INK)
	_rect(img, sign, Color("2f4a3a"))
	_frame(img, sign.grow(-2), Color("c9a24a"))
	var tx: int = sign.position.x + (sign.size.x - _text_width("BAKERY", 2)) / 2
	_text(img, "BAKERY", Vector2i(tx, sign.position.y + 3), Color("f0c85a"), 2)
	var sub: String = "TRADITIONAL OVEN"
	_text(img, sub, Vector2i(sign.position.x + (sign.size.x - _text_width(sub, 1)) / 2, sign.position.y + 14), Color("e8dcb0"))
	for ex: int in [sign.position.x + 6, sign.end.x - 8]: # Espigas.
		_rect(img, Rect2i(ex, sign.position.y + 4, 1, 12), Color("c9a24a"))
		for g: int in 4:
			_px(img, ex - 1, sign.position.y + 5 + g * 3, Color("f0c85a"))
			_px(img, ex + 1, sign.position.y + 6 + g * 3, Color("f0c85a"))
	# Toldo a rayas con festón.
	_awning(img, 8, W - 8, 91, 102, Color("e8453c"), Color("f6f2e6"), 8)
	# Escaparate (mismo rectángulo que SHOPS en build_dawn.gd).
	var shop: Rect2i = Rect2i(14, 118, 92, 38)
	_rect(img, shop.grow(3), Color("4d2e1d"))
	_rect(img, shop.grow(2), Color("9a6a40"))
	_rect(img, shop.grow(1), INK)
	for y: int in range(shop.position.y, shop.end.y):
		for x: int in range(shop.position.x, shop.end.x):
			var t: float = float(y - shop.position.y) / float(shop.size.y)
			img.set_pixel(x, y, Color("fdeec8").lerp(Color("e2b062"), t))
	# Estantes.
	var shelf_a: int = shop.position.y + 15
	var shelf_b: int = shop.position.y + 28
	for sy: int in [shelf_a, shelf_b]:
		_rect(img, Rect2i(shop.position.x, sy, shop.size.x, 2), Color("a8774a"))
		_rect(img, Rect2i(shop.position.x, sy + 2, shop.size.x, 1), Color("6a4029"))
	# Estante alto: cesta de baguettes, hogazas, cartel de «pan fresco».
	var bx: int = shop.position.x + 4
	_rect(img, Rect2i(bx, shelf_a - 6, 22, 6), Color("8a5a2a"))
	for k: int in 22:
		if k % 3 == 0:
			_rect(img, Rect2i(bx + k, shelf_a - 5, 1, 4), Color("6a4020"))
	for k: int in 5:
		for s: int in 13:
			_px(img, bx + 2 + k * 4 + s / 6, shelf_a - 7 - s, Color("d89a45") if k % 2 == 0 else Color("e8b45a"))
			_px(img, bx + 3 + k * 4 + s / 6, shelf_a - 7 - s, Color("b97a2e"))
	for k: int in 3: # Hogazas redondas con cortes.
		var cx: float = float(shop.position.x + 36 + k * 15)
		_blob(img, cx, float(shelf_a) - 4.0, 7.0, 4.0, Color("c47e32"))
		_blob(img, cx, float(shelf_a) - 5.0, 6.0, 3.0, Color("dca056"))
		for c2: int in 3:
			_px(img, int(cx) - 3 + c2 * 3, shelf_a - 6, Color("f2d296"))
			_px(img, int(cx) - 2 + c2 * 3, shelf_a - 5, Color("a86a28"))
	var note: Rect2i = Rect2i(shop.end.x - 30, shop.position.y + 2, 27, 13)
	_rect(img, note, Color("f6f2e6"))
	_frame(img, note, Color("a8774a"))
	_text(img, "FRESH", Vector2i(note.position.x + 2, note.position.y + 2), Color("7a2f26"))
	_text(img, "BREAD", Vector2i(note.position.x + 2, note.position.y + 7), Color("d9483b"))
	# Estante medio: croissants, donuts y una tarta con cereza.
	for k: int in 3:
		var cx2: int = shop.position.x + 6 + k * 11
		_blob(img, float(cx2) + 4.0, float(shelf_b) - 3.0, 5.0, 3.0, Color("d8963e"))
		_blob(img, float(cx2) + 4.0, float(shelf_b) - 4.0, 4.0, 2.0, Color("ecb868"))
		_px(img, cx2 + 1, shelf_b - 4, Color("b97a2e"))
		_px(img, cx2 + 4, shelf_b - 5, Color("b97a2e"))
		_px(img, cx2 + 7, shelf_b - 4, Color("b97a2e"))
	for k: int in 3:
		var dx: float = float(shop.position.x + 42 + k * 9)
		var dc: Color = [Color("e27a9a"), Color("6a3a24"), Color("f6e6b0")][k]
		_blob(img, dx, float(shelf_b) - 3.0, 4.0, 3.0, dc)
		_blob(img, dx, float(shelf_b) - 3.0, 1.2, 1.0, Color("e2b062"))
		_px(img, int(dx) - 2, shelf_b - 5, Color("fdeec8"))
		_px(img, int(dx) + 2, shelf_b - 4, Color("fdeec8"))
	var cake: int = shop.position.x + 72
	_rect(img, Rect2i(cake - 1, shelf_b - 3, 17, 2), Color("d8d8e0")) # Peana.
	_rect(img, Rect2i(cake + 6, shelf_b - 1, 3, 1), Color("a0a0b0"))
	_rect(img, Rect2i(cake, shelf_b - 10, 15, 7), Color("f2c4d4"))
	_rect(img, Rect2i(cake, shelf_b - 7, 15, 1), Color("a8603e"))
	_rect(img, Rect2i(cake, shelf_b - 11, 15, 2), Color("fff6f0"))
	_rect(img, Rect2i(cake + 6, shelf_b - 13, 3, 3), Color("d8332f"))
	_px(img, cake + 7, shelf_b - 14, Color("3a7a47"))
	# Mostrador con frente de cristal y etiquetas de precio.
	_rect(img, Rect2i(shop.position.x, shop.end.y - 8, shop.size.x, 8), Color("7a4c32"))
	_rect(img, Rect2i(shop.position.x, shop.end.y - 8, shop.size.x, 1), Color("b98a5a"))
	for k: int in 7:
		var tg: Rect2i = Rect2i(shop.position.x + 5 + k * 13, shop.end.y - 6, 8, 4)
		_rect(img, tg, WHITE)
		_rect(img, Rect2i(tg.position.x + 1, tg.position.y + 1, 3 + k % 3, 1), Color("a02820"))
	_glare(img, shop)
	# Puerta con cartel de abierto, campanilla y aplique.
	var door: Rect2i = Rect2i(118, ground - 46, 22, 46)
	_door(img, door, Color("4f7f8f"))
	_rect(img, Rect2i(door.position.x + 5, door.position.y + 11, 12, 6), Color("e8453c"))
	_frame(img, Rect2i(door.position.x + 5, door.position.y + 11, 12, 6), INK)
	_rect(img, Rect2i(door.position.x + 7, door.position.y + 13, 8, 2), WHITE)
	_rect(img, Rect2i(door.position.x + 9, door.position.y - 3, 4, 3), Color("d8b34a"))
	_rect(img, Rect2i(146, 118, 4, 7), INK)
	_rect(img, Rect2i(147, 119, 2, 5), Color("fff3c4"))
	# Pizarra con el menú del día.
	var board: Rect2i = Rect2i(146, 130, 12, 18)
	_rect(img, board.grow(1), Color("a8774a"))
	_rect(img, board, Color("2f3a33"))
	for k: int in 4:
		_rect(img, Rect2i(board.position.x + 2, board.position.y + 3 + k * 4, 5 + (k * 3) % 4, 1), Color("e8e4d0"))
	_px(img, board.position.x + 9, board.position.y + 3, Color("e8645a"))
	# Cartel colgante (pan) en ménsula, a la derecha.
	_rect(img, Rect2i(150, 70, 8, 1), INK)
	_rect(img, Rect2i(151, 71, 1, 3), INK)
	_blob(img, 154.0, 80.0, 5.0, 5.0, Color("2f4a3a"))
	_blob(img, 154.0, 80.0, 4.0, 4.0, Color("e8b45a"))
	_blob(img, 154.0, 80.0, 3.0, 2.0, Color("c47e32"))
	return img


# ------------------------------------------------------------------ Papelería

func _pencil(img: Image, x: int, y: int, body: Color) -> void:
	_rect(img, Rect2i(x, y, 2, 3), Color("f08aa0")) # Goma.
	_rect(img, Rect2i(x + 2, y, 2, 3), Color("c8ccd6")) # Virola.
	_rect(img, Rect2i(x + 4, y, 8, 3), body)
	_rect(img, Rect2i(x + 4, y, 8, 1), body.lightened(0.25))
	_rect(img, Rect2i(x + 12, y, 2, 3), Color("e8c89a"))
	_px(img, x + 14, y + 1, INK)


func _stationery() -> Image:
	var wall: Color = Color("f2e6c8")
	var img: Image = _base(wall, Color("6f6a64"))
	var ground: int = H - 8
	_rect(img, Rect2i(0, 0, W, 12), Color("6f6a64"))
	for x: int in range(0, W, 9):
		_rect(img, Rect2i(x, 5, 1, 7), Color("5a5650"))
	_rect(img, Rect2i(0, 12, W, 2), INK)
	_rect(img, Rect2i(0, H / 2 - 4, W, 3), Color("d8cfbd"))
	# Planta alta: ventanas con persianas a medias, una maceta y un póster de examen.
	for i: int in 3:
		var r: Rect2i = Rect2i(24 + i * 46, 30, 22, 30)
		_window(img, r, WHITE)
		if i == 0:
			_rect(img, Rect2i(r.position.x, r.position.y, r.size.x, 13), Color("e4dcc8"))
			for y: int in range(r.position.y + 1, r.position.y + 13, 2):
				_rect(img, Rect2i(r.position.x, y, r.size.x, 1), Color("b8ae98"))
			_rect(img, Rect2i(r.position.x + 10, r.position.y + 13, 2, 3), Color("b8ae98"))
		elif i == 1:
			_rect(img, Rect2i(r.position.x + 7, r.end.y - 4, 8, 4), Color("b8643c"))
			_blob(img, float(r.position.x) + 11.0, float(r.end.y) - 7.0, 5.0, 3.5, Color("4f9a5a"))
			_px(img, r.position.x + 9, r.end.y - 9, Color("e8645a"))
		else:
			_rect(img, Rect2i(r.position.x + 5, r.position.y + 6, 9, 11), Color("fff8e0"))
			_rect(img, Rect2i(r.position.x + 6, r.position.y + 7, 7, 2), Color("d9483b"))
			_rect(img, Rect2i(r.position.x + 6, r.position.y + 11, 6, 1), Color("7a7a90"))
			_rect(img, Rect2i(r.position.x + 6, r.position.y + 13, 5, 1), Color("7a7a90"))
	# Banderín «vuelta al cole».
	_rect(img, Rect2i(18, 66, 126, 1), INK)
	for k: int in 14:
		var c: Color = [Color("d9483b"), Color("f0c23a"), Color("2f6fc4"), Color("4f9a5a")][k % 4]
		var bx: int = 20 + k * 9
		for r2: int in 6:
			_rect(img, Rect2i(bx + r2 / 2, 67 + r2, 7 - r2, 1), c)
	# Rótulo azul marino con lápices.
	var sign: Rect2i = Rect2i(24, 84, 114, 15)
	_rect(img, sign.grow(1), INK)
	_rect(img, sign, Color("1f3a5f"))
	_frame(img, sign.grow(-1), Color("c9a24a"))
	_text(img, "STATIONERY", Vector2i(sign.position.x + (sign.size.x - _text_width("STATIONERY", 2)) / 2, sign.position.y + 3), Color("f0c23a"), 2)
	_pencil(img, sign.position.x + 5, sign.position.y + 6, Color("f0c23a"))
	_pencil(img, sign.end.x - 20, sign.position.y + 6, Color("4f9ad8"))
	# Toldo verde y crema con festón.
	_awning(img, 8, W - 8, 100, 110, Color("3f7f5a"), Color("f6f2e6"), 8)
	# Escaparate (mismo rectángulo que SHOPS en build_dawn.gd): ventana + puerta.
	var shop: Rect2i = Rect2i(12, 112, 138, 50)
	_rect(img, shop.grow(2), Color("26324a"))
	_rect(img, shop.grow(1), INK)
	for y: int in range(shop.position.y, shop.end.y):
		for x: int in range(shop.position.x, shop.end.x):
			var t: float = float(y - shop.position.y) / float(shop.size.y)
			img.set_pixel(x, y, Color("fff7de").lerp(Color("f0dcae"), t))
	# Colgantes del techo del escaparate.
	for k: int in 9:
		var hx: int = 18 + k * 11
		_rect(img, Rect2i(hx, shop.position.y, 1, 4 + k % 3 * 2), Color("8a8aa0"))
		var c3: Color = [Color("d9483b"), Color("2f6fc4"), Color("f0c23a"), Color("4f9a5a")][k % 4]
		_rect(img, Rect2i(hx - 1, shop.position.y + 4 + k % 3 * 2, 3, 5), c3)
	# Tres estantes.
	var tiers: Array[int] = [shop.position.y + 17, shop.position.y + 30, shop.position.y + 42]
	for ty: int in tiers:
		_rect(img, Rect2i(shop.position.x, ty, 102, 2), Color("b98a5a"))
		_rect(img, Rect2i(shop.position.x, ty + 2, 102, 1), Color("7a5430"))
	# Estante alto: cuadernos de colores y botes de lápices.
	var spine: Array[Color] = [Color("d9483b"), Color("2f6fc4"), Color("4f9a5a"), Color("f0c23a"), Color("7b5bb5"), Color("e27a9a")]
	for k: int in 12:
		var nx: int = shop.position.x + 3 + k * 5
		var nh: int = 9 + (k * 5) % 3
		_rect(img, Rect2i(nx, tiers[0] - nh, 4, nh), spine[k % spine.size()])
		_rect(img, Rect2i(nx, tiers[0] - nh, 1, nh), spine[k % spine.size()].lightened(0.22))
		_rect(img, Rect2i(nx + 1, tiers[0] - nh + 2, 2, 2), WHITE)
	for k: int in 3:
		var px: int = shop.position.x + 66 + k * 11
		_rect(img, Rect2i(px, tiers[0] - 6, 7, 6), [Color("5a7fb8"), Color("c0504a"), Color("5a9a6a")][k])
		_rect(img, Rect2i(px, tiers[0] - 6, 7, 1), Color(1, 1, 1, 1).darkened(0.2))
		for s: int in 4:
			_rect(img, Rect2i(px + 1 + s * 2 - s / 2, tiers[0] - 11 - s % 2 * 2, 1, 5 + s % 2 * 2), spine[(k + s * 2) % spine.size()])
	# Estante medio: globo terráqueo, calculadora, carpetas, regla y flexo.
	var gx: float = float(shop.position.x) + 11.0
	var gy: float = float(tiers[1]) - 10.0
	_rect(img, Rect2i(int(gx) - 1, tiers[1] - 4, 3, 4), Color("3a3d48"))
	_rect(img, Rect2i(int(gx) - 5, tiers[1] - 2, 11, 2), Color("3a3d48"))
	_blob(img, gx, gy, 7.0, 7.0, Color("3d7fc4"))
	_blob(img, gx - 2.0, gy - 1.0, 3.0, 3.5, Color("5aa85f"))
	_blob(img, gx + 3.0, gy + 2.0, 2.0, 2.0, Color("5aa85f"))
	_rect(img, Rect2i(int(gx) - 7, int(gy) - 1, 14, 1), Color("c9a24a"))
	_blob(img, gx - 2.0, gy - 3.0, 1.5, 1.5, Color("9cc9f0"))
	var calc: Rect2i = Rect2i(shop.position.x + 24, tiers[1] - 12, 10, 12)
	_rect(img, calc, Color("5a5e6e"))
	_rect(img, Rect2i(calc.position.x + 1, calc.position.y + 1, 8, 3), Color("a8d8a0"))
	for k: int in 6:
		_rect(img, Rect2i(calc.position.x + 1 + (k % 3) * 3, calc.position.y + 5 + (k / 3) * 3, 2, 2), Color("d8dae4"))
	for k: int in 4: # Pila de carpetas.
		_rect(img, Rect2i(shop.position.x + 38, tiers[1] - 3 - k * 3, 20, 3), spine[(k + 1) % spine.size()])
		_rect(img, Rect2i(shop.position.x + 38, tiers[1] - 3 - k * 3, 20, 1), spine[(k + 1) % spine.size()].lightened(0.25))
	_rect(img, Rect2i(shop.position.x + 62, tiers[1] - 12, 4, 12), Color("f0c23a")) # Regla amarilla.
	for k: int in 6:
		_rect(img, Rect2i(shop.position.x + 62, tiers[1] - 11 + k * 2, 2, 1), INK)
	_rect(img, Rect2i(shop.position.x + 76, tiers[1] - 3, 10, 3), Color("3a3d48")) # Flexo.
	_rect(img, Rect2i(shop.position.x + 80, tiers[1] - 13, 1, 10), Color("3a3d48"))
	_rect(img, Rect2i(shop.position.x + 76, tiers[1] - 14, 7, 3), Color("e8453c"))
	_rect(img, Rect2i(shop.position.x + 77, tiers[1] - 11, 5, 2), Color("fff3c4"))
	# Estante bajo: mochilas.
	var bag_cols: Array[Color] = [Color("2f5fa8"), Color("c0504a"), Color("4f9a5a"), Color("e8a030")]
	for k: int in 4:
		var bx2: int = shop.position.x + 4 + k * 24
		var bc: Color = bag_cols[k]
		_blob(img, float(bx2) + 8.0, float(tiers[2]) - 8.0, 8.0, 8.0, bc)
		_rect(img, Rect2i(bx2 + 1, tiers[2] - 8, 14, 8), bc)
		_rect(img, Rect2i(bx2 + 4, tiers[2] - 17, 8, 2), bc.darkened(0.3))
		_rect(img, Rect2i(bx2 + 3, tiers[2] - 7, 10, 6), bc.lightened(0.18))
		_rect(img, Rect2i(bx2 + 3, tiers[2] - 7, 10, 1), bc.darkened(0.25))
		_px(img, bx2 + 8, tiers[2] - 4, Color("f0c23a"))
	# Pegatina «2x1» y precios.
	_blob(img, shop.position.x + 95.0, shop.position.y + 13.0, 7.0, 7.0, Color("f0c23a"))
	_blob(img, shop.position.x + 95.0, shop.position.y + 13.0, 5.5, 5.5, Color("e8453c"))
	_text(img, "2X1", Vector2i(shop.position.x + 91, shop.position.y + 11), WHITE)
	for k: int in 6:
		var tx2: int = shop.position.x + 8 + k * 16
		var ty2: int = tiers[1 + k % 2] + 3
		if k % 2 == 0:
			ty2 = tiers[2] + 3
		var tag: Rect2i = Rect2i(tx2, ty2, 8, 4)
		if ty2 + 4 < shop.end.y:
			_rect(img, tag, WHITE)
			_rect(img, Rect2i(tag.position.x + 1, tag.position.y + 1, 3 + k % 3, 1), Color("a02820"))
	# Divisoria y puerta de cristal con tirador y cartel de abierto.
	_rect(img, Rect2i(shop.position.x + 102, shop.position.y, 3, shop.size.y), Color("26324a"))
	var door: Rect2i = Rect2i(shop.position.x + 105, shop.position.y + 2, 31, shop.size.y - 2)
	for y: int in range(door.position.y, door.end.y):
		for x: int in range(door.position.x, door.end.x):
			var t2: float = float(y - door.position.y) / float(door.size.y)
			img.set_pixel(x, y, Color("e8f4fa").lerp(Color("b8d0dc"), t2))
	_frame(img, door, Color("26324a"), 2)
	_rect(img, Rect2i(door.position.x + 4, door.position.y + 18, 1, 14), Color("c8ccd6"))
	_rect(img, Rect2i(door.position.x + 4, door.position.y + 17, 3, 1), Color("c8ccd6"))
	_rect(img, Rect2i(door.position.x + 9, door.position.y + 8, 13, 6), Color("d9483b"))
	_frame(img, Rect2i(door.position.x + 9, door.position.y + 8, 13, 6), INK)
	_rect(img, Rect2i(door.position.x + 11, door.position.y + 10, 9, 2), WHITE)
	_text(img, "10%", Vector2i(door.position.x + 12, door.position.y + 24), Color("d9483b"))
	_glare(img, Rect2i(shop.position.x, shop.position.y, 102, shop.size.y), 0.2)
	_glare(img, door, 0.25)
	# Aplique con farol y casillero de revistas a la derecha.
	_rect(img, Rect2i(152, 124, 3, 8), INK)
	_rect(img, Rect2i(153, 125, 1, 6), Color("fff3c4"))
	return img
