extends SceneTree
## Genera los cuadros y carteles pixel art del pasillo en res://assets/textures/hallway/.
## Uso: godot --headless --path . -s res://tools/build_hallway_art.gd

const OUT_DIR: String = "res://assets/textures/hallway/"
const CLEAR: Color = Color(0, 0, 0, 0)
const INK: Color = Color("2b2d42")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_save(_mountains(), "painting_mountains.png")
	_save(_sea(), "painting_sea.png")
	_save(_cat(), "painting_cat.png")
	_save(_kid_drawing(), "kid_drawing.png")
	_save(_bathroom_sign(), "sign_bathroom.png")
	quit()


func _save(img: Image, file: String) -> void:
	var err: Error = img.save_png(OUT_DIR + file)
	print(file, " -> ", error_string(err))


# --------------------------------------------------------------- Ayudas

func _new(w: int, h: int, fill: Color) -> Image:
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	return img


func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y: int in range(y0, y1):
		for x: int in range(x0, x1):
			_px(img, x, y, c)


func _line(img: Image, a: Vector2i, b: Vector2i, c: Color) -> void:
	var steps: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i: int in steps + 1:
		var t: float = float(i) / float(maxi(steps, 1))
		_px(img, roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)), c)


func _disc(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y: int in range(floori(cy - r), ceili(cy + r) + 1):
		for x: int in range(floori(cx - r), ceili(cx + r) + 1):
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				_px(img, x, y, c)


func _ring(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y: int in range(floori(cy - r) - 1, ceili(cy + r) + 2):
		for x: int in range(floori(cx - r) - 1, ceili(cx + r) + 2):
			var d: float = Vector2(x + 0.5 - cx, y + 0.5 - cy).length()
			if absf(d - r) < 0.55:
				_px(img, x, y, c)


func _points(img: Image, pts: Array[Vector2i], c: Color) -> void:
	for p: Vector2i in pts:
		_px(img, p.x, p.y, c)


## Paleta escalonada (aspecto pixel art) entre varios colores.
func _ramp(colors: Array[Color], t: float) -> Color:
	var n: int = colors.size() - 1
	var i: int = clampi(floori(t * float(n + 1)), 0, n)
	return colors[i]


# --------------------------------------------------------------- Cuadros

## Atardecer en las montañas con lago (48 x 32).
func _mountains() -> Image:
	var img: Image = _new(48, 32, Color.BLACK)
	var sky: Array[Color] = [Color("2e2350"), Color("4a2f66"), Color("7a3f72"), Color("b8576c"), Color("e57f5c"), Color("f2a65e")]
	for y: int in 22:
		_rect(img, 0, y, 48, y + 1, _ramp(sky, float(y) / 22.0))
	_disc(img, 34.0, 16.0, 4.2, Color("ffd27a"))
	_disc(img, 34.0, 16.0, 3.0, Color("ffe7a8"))
	for x: int in 48:
		var back: int = 12 + roundi(3.5 * sin(x * 0.23) + 2.0 * sin(x * 0.61 + 1.3))
		var front: int = 17 + roundi(2.5 * sin(x * 0.31 + 2.0) + 1.5 * sin(x * 0.9))
		_rect(img, x, back, x + 1, 22, Color("6a4a7a"))
		_px(img, x, back, Color("9a6a8a")) # Cresta iluminada.
		_rect(img, x, front, x + 1, 22, Color("3e2f55"))
	# Lago con reflejo del sol.
	var water: Array[Color] = [Color("5a3f6e"), Color("3e3566"), Color("2a2f58")]
	for y: int in range(22, 32):
		_rect(img, 0, y, 48, y + 1, _ramp(water, float(y - 22) / 10.0))
		if y % 2 == 0:
			var half: int = maxi(1, 4 - (y - 22) / 3)
			_rect(img, 34 - half, y, 34 + half, y + 1, Color("f2a65e"))
	_rect(img, 0, 22, 48, 23, Color("1e1a36"))
	# Pinos en la orilla.
	for tx: int in [4, 8, 11, 40, 44]:
		for k: int in 5:
			_rect(img, tx - k / 2, 17 + k, tx + 1 + k / 2, 18 + k, Color("1e1a36"))
	return img


## Velero en el mar de día (36 x 26).
func _sea() -> Image:
	var img: Image = _new(36, 26, Color.BLACK)
	var sky: Array[Color] = [Color("5d8fc9"), Color("7fb0de"), Color("a9cfee")]
	for y: int in 14:
		_rect(img, 0, y, 36, y + 1, _ramp(sky, float(y) / 14.0))
	_disc(img, 29.0, 4.0, 2.6, Color("fff1b8"))
	for c: Vector2 in [Vector2(7, 4), Vector2(10, 3), Vector2(12, 5), Vector2(20, 8), Vector2(22, 7)]:
		_disc(img, c.x, c.y, 2.0, Color("f4f7fb"))
	var sea: Array[Color] = [Color("2f6fb0"), Color("27609e"), Color("1f4f86"), Color("1a426f")]
	for y: int in range(14, 26):
		_rect(img, 0, y, 36, y + 1, _ramp(sea, float(y - 14) / 12.0))
	for i: int in 26:
		var wx: int = (i * 7) % 36
		var wy: int = 15 + (i * 5) % 11
		_rect(img, wx, wy, wx + 2, wy + 1, Color("7fb6e0"))
	_rect(img, 0, 14, 36, 15, Color("cfe6f7")) # Horizonte.
	# Velero.
	_rect(img, 10, 17, 21, 18, Color("8a5a3c"))
	_rect(img, 11, 18, 20, 19, Color("5c3a26"))
	_line(img, Vector2i(15, 6), Vector2i(15, 16), Color("5c3a26"))
	for y: int in range(7, 16):
		_rect(img, 16, y, 16 + (y - 6) / 2 + 1, y + 1, Color("f4f1e8"))
		_rect(img, 15 - (y - 6) / 3, y, 15, y + 1, Color("e8645a"))
	return img


## Retrato del gato de la familia (22 x 26).
func _cat() -> Image:
	var img: Image = _new(22, 26, Color("3f7f7a"))
	for y: int in 26:
		for x: int in 22:
			var d: float = Vector2(x - 10.5, y - 12.0).length()
			if d > 12.0:
				_px(img, x, y, Color("2f625e"))
	var fur: Color = Color("e8954a")
	var fur_dark: Color = Color("b86a2e")
	# Cuerpo y cabeza.
	_disc(img, 11.0, 26.0, 9.0, fur)
	_disc(img, 11.0, 13.0, 6.5, fur)
	# Orejas.
	for k: int in 4:
		_rect(img, 5 + k / 2, 5 + k, 8 - k / 2 + 1, 6 + k, fur)
		_rect(img, 14 + k / 2, 5 + k, 17 - k / 2 + 1, 6 + k, fur)
	_points(img, [Vector2i(6, 7), Vector2i(16, 7)], Color("f2a7a0"))
	# Rayas.
	for sx: int in [9, 11, 13]:
		_rect(img, sx, 7, sx + 1, 10, fur_dark)
	_rect(img, 4, 13, 6, 14, fur_dark)
	_rect(img, 16, 13, 18, 14, fur_dark)
	# Ojos verdes, hocico, nariz y bigotes.
	for ex: int in [8, 13]:
		_rect(img, ex, 12, ex + 2, 14, Color("9fd36a"))
		_px(img, ex + 1, 12, INK)
		_px(img, ex + 1, 13, INK)
	_rect(img, 9, 15, 14, 18, Color("f6e3c8"))
	_rect(img, 10, 15, 13, 16, Color("e27a8a"))
	_points(img, [Vector2i(11, 16), Vector2i(10, 17), Vector2i(12, 17)], INK)
	for wy: int in [15, 17]:
		_line(img, Vector2i(2, wy - 1), Vector2i(7, wy), Color("f4f1e8"))
		_line(img, Vector2i(15, wy), Vector2i(20, wy - 1), Color("f4f1e8"))
	# Pechera blanca.
	_disc(img, 11.0, 24.0, 3.5, Color("f6e3c8"))
	return img


## Dibujo infantil con ceras: casa, sol y la familia (40 x 30).
func _kid_drawing() -> Image:
	var img: Image = _new(40, 30, Color("f6f3ea"))
	# Cielo a rayones y hierba.
	for x: int in range(0, 40, 2):
		_line(img, Vector2i(x, 0), Vector2i(x + 1, 2), Color("8fc1ea"))
	for x: int in 40:
		var h: int = 25 + (x * 7) % 3
		_rect(img, x, h, x + 1, 30, Color("6db872"))
		if x % 3 == 0:
			_px(img, x, h - 1, Color("4f9a5a"))
	# Sol con rayos.
	_disc(img, 34.0, 6.0, 3.2, Color("ffcc3d"))
	for d: Vector2i in [Vector2i(0, -6), Vector2i(5, -4), Vector2i(-5, -4), Vector2i(6, 1), Vector2i(-6, 1), Vector2i(4, 5), Vector2i(-4, 5)]:
		_line(img, Vector2i(34, 6) + d * 6 / 10, Vector2i(34, 6) + d, Color("ffb020"))
	# Casa torcida.
	var red: Color = Color("e04a3a")
	_line(img, Vector2i(3, 14), Vector2i(3, 25), red)
	_line(img, Vector2i(15, 14), Vector2i(16, 25), red)
	_line(img, Vector2i(3, 25), Vector2i(16, 25), red)
	_line(img, Vector2i(3, 14), Vector2i(15, 14), red)
	_line(img, Vector2i(2, 14), Vector2i(9, 7), Color("8a5a3c"))
	_line(img, Vector2i(9, 7), Vector2i(16, 14), Color("8a5a3c"))
	_rect(img, 8, 19, 11, 25, Color("8a5a3c")) # Puerta.
	_rect(img, 5, 16, 7, 18, Color("ffcc3d")) # Ventanas.
	_rect(img, 12, 16, 14, 18, Color("ffcc3d"))
	_line(img, Vector2i(13, 9), Vector2i(13, 5), INK) # Chimenea con humo.
	_points(img, [Vector2i(14, 3), Vector2i(15, 2), Vector2i(14, 1)], Color("9aa0b0"))
	# Familia: monigotes de colores (papá, mamá, yo y el gato).
	var people: Array[Array] = [[20, 13, Color("3f6fc4")], [25, 14, Color("c4508a")], [30, 17, Color("e8645a")]]
	for p: Array in people:
		var x: int = p[0]
		var top: int = p[1]
		var c: Color = p[2]
		_disc(img, float(x) + 0.5, float(top) + 1.5, 2.0, Color("f2c9a0"))
		_rect(img, x - 1, top - 1, x + 2, top, Color("5c3a26")) # Pelo.
		_line(img, Vector2i(x, top + 3), Vector2i(x, top + 8), c)
		_line(img, Vector2i(x - 2, top + 5), Vector2i(x + 2, top + 5), c)
		_line(img, Vector2i(x, top + 8), Vector2i(x - 2, 25), c)
		_line(img, Vector2i(x, top + 8), Vector2i(x + 2, 25), c)
	# Gato.
	_rect(img, 34, 22, 38, 25, Color("e8954a"))
	_rect(img, 34, 20, 36, 22, Color("e8954a"))
	_points(img, [Vector2i(34, 19), Vector2i(35, 19), Vector2i(38, 21)], Color("e8954a"))
	return img


# --------------------------------------------------------------- Carteles

## Cartel del baño: monigote meando en el váter + «WC» (24 x 30). Esquinas redondeadas.
func _bathroom_sign() -> Image:
	var w: int = 24
	var h: int = 30
	var img: Image = _new(w, h, Color("f4efe2"))
	var border: Color = Color("3f6fc4")
	_rect(img, 0, 0, w, 1, border)
	_rect(img, 0, h - 1, w, h, border)
	_rect(img, 0, 0, 1, h, border)
	_rect(img, w - 1, 0, w, h, border)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		_px(img, c.x, c.y, CLEAR)
	# «WC» en rojo arriba a la derecha.
	var red: Color = Color("c8423a")
	_points(img, [
		Vector2i(13, 2), Vector2i(13, 3), Vector2i(13, 4), Vector2i(13, 5), Vector2i(14, 6),
		Vector2i(15, 4), Vector2i(15, 5), Vector2i(16, 6),
		Vector2i(17, 2), Vector2i(17, 3), Vector2i(17, 4), Vector2i(17, 5),
		Vector2i(19, 2), Vector2i(20, 2), Vector2i(21, 2), Vector2i(19, 3), Vector2i(19, 4),
		Vector2i(19, 5), Vector2i(19, 6), Vector2i(20, 6), Vector2i(21, 6),
	], red)
	# Váter: cisterna, taza y pie.
	var porcelain: Color = Color("ffffff")
	var shade: Color = Color("aab4c8")
	_rect(img, 19, 10, 22, 18, porcelain)
	_rect(img, 21, 10, 22, 18, shade)
	_rect(img, 19, 10, 22, 11, shade)
	_rect(img, 20, 11, 21, 12, Color("9aa0b0")) # Pulsador.
	_rect(img, 13, 19, 22, 20, shade) # Borde de la taza.
	_rect(img, 14, 20, 22, 22, porcelain)
	_rect(img, 15, 22, 21, 23, porcelain)
	_rect(img, 16, 23, 20, 26, porcelain)
	_rect(img, 19, 20, 21, 26, shade)
	_rect(img, 20, 18, 21, 19, shade) # Unión cisterna-taza.
	_rect(img, 12, 26, 23, 27, Color("c9cbd2")) # Suelo.
	_outline(img, Rect2i(13, 10, 10, 17), Color("ffffff"), Color("6b7590"))
	# Monigote de perfil mirando al váter.
	_disc(img, 8.0, 5.0, 3.0, INK) # Cabeza redonda.
	_rect(img, 7, 8, 9, 9, INK) # Cuello.
	_px(img, 9, 4, Color("f4efe2")) # Ojo.
	_rect(img, 7, 9, 9, 18, INK) # Cuerpo.
	_points(img, [Vector2i(6, 10), Vector2i(5, 11), Vector2i(5, 12), Vector2i(5, 13), Vector2i(5, 14)], INK) # Brazo atrás.
	_points(img, [Vector2i(9, 10), Vector2i(10, 11), Vector2i(10, 12), Vector2i(10, 13), Vector2i(10, 14), Vector2i(10, 15), Vector2i(9, 16)], INK) # Brazo delante.
	_points(img, [Vector2i(7, 18), Vector2i(6, 19), Vector2i(6, 20), Vector2i(5, 21), Vector2i(5, 22), Vector2i(4, 23), Vector2i(4, 24), Vector2i(3, 25), Vector2i(4, 25)], INK)
	_points(img, [Vector2i(8, 18), Vector2i(9, 19), Vector2i(9, 20), Vector2i(10, 21), Vector2i(10, 22), Vector2i(11, 23), Vector2i(11, 24), Vector2i(11, 25), Vector2i(12, 25)], INK)
	# Chorrito en arco hasta la taza.
	var pee: Color = Color("f2c12e")
	_points(img, [
		Vector2i(10, 17), Vector2i(11, 16), Vector2i(12, 16), Vector2i(13, 16),
		Vector2i(14, 17), Vector2i(15, 17), Vector2i(16, 18), Vector2i(16, 19),
	], pee)
	_points(img, [Vector2i(17, 20), Vector2i(15, 20)], Color("ffe27a")) # Salpicaduras.
	return img


## Contorno exterior de los píxeles `fill` dentro de `area` (para que el váter destaque sobre el fondo).
func _outline(img: Image, area: Rect2i, fill: Color, edge: Color) -> void:
	var src: Image = img.duplicate() as Image
	for y: int in range(area.position.y - 1, area.end.y + 1):
		for x: int in range(area.position.x - 1, area.end.x + 1):
			if x < 1 or y < 1 or x >= img.get_width() - 1 or y >= img.get_height() - 1:
				continue
			if src.get_pixel(x, y).is_equal_approx(fill):
				continue
			var touches: bool = false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if area.has_point(q) and src.get_pixel(q.x, q.y).is_equal_approx(fill):
					touches = true
			if touches and src.get_pixel(x, y).is_equal_approx(Color("f4efe2")):
				img.set_pixel(x, y, edge)
