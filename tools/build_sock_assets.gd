extends SceneTree
## Coleccionable "Calcetín tieso":
## - Icono (128×128, transparente): res://assets/ui/collectibles/icon_sock.png
## - Primer plano en POV (816×456): res://assets/ui/collectibles/pov_sock.png
## Se pinta a baja resolución y se escala ×N sin filtrar (pixel art).
## Uso: godot --headless --path . -s res://tools/build_sock_assets.gd

const OUT_DIR: String = "res://assets/ui/collectibles/"

const OUTLINE: Color = Color("1d1a22")
const WOOL: Color = Color("e6dfca")
const WOOL_SHADE: Color = Color("c9c0a6")
const DIRT: Color = Color("8f7b55")
const DIRT_DARK: Color = Color("6b5a3c")
const STRIPE_RED: Color = Color("c8453a")
const STRIPE_BLUE: Color = Color("3f6fb5")
const HANDS_SRC: String = "res://assets/ui/collectibles/pov_card.png"
const CARD_RECT: Rect2i = Rect2i(284, 62, 246, 322)
const CARD_INNER: Rect2i = Rect2i(306, 96, 198, 252)
const STINK: Color = Color("9fcf5e")


func _initialize() -> void:
	_save(_icon(), "icon_sock.png")
	_save(_pov(), "pov_sock.png")
	quit()


func _save(img: Image, file: String) -> void:
	print(file, " -> ", error_string(img.save_png(OUT_DIR + file)))


# --- Calcetín -----------------------------------------------------------------

## Eje del calcetín (coordenadas locales u → derecha, v → abajo): caña recta, talón curvo y pie.
const SPINE: PackedVector2Array = [Vector2(-14, -31), Vector2(-14, -2), Vector2(-12.5, 6), Vector2(-8, 11.5), Vector2(-1, 14.5), Vector2(25, 15)]
const RADIUS: float = 10.0
const WOOL_LIGHT: Color = Color("f5f0e1")
const GRIME: Color = Color("b8a67e")


## Devuelve (distancia al eje, posición a lo largo, desplazamiento lateral con signo) o null si queda fuera.
func _sock_sample(u: float, v: float) -> Vector3:
	var p: Vector2 = Vector2(u, v)
	var best: Vector3 = Vector3(INF, 0.0, 0.0)
	var acc: float = 0.0
	for i: int in SPINE.size() - 1:
		var a: Vector2 = SPINE[i]
		var b: Vector2 = SPINE[i + 1]
		var ab: Vector2 = b - a
		var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q: Vector2 = a + ab * t
		var d: float = p.distance_to(q)
		if d < best.x:
			var side: float = signf(ab.cross(p - a))
			best = Vector3(d, acc + ab.length() * t, d * side)
		acc += ab.length()
	return best


func _spine_length() -> float:
	var total: float = 0.0
	for i: int in SPINE.size() - 1:
		total += SPINE[i].distance_to(SPINE[i + 1])
	return total


## 0 = fuera, 1 = lana, 2 = puño, 3 = talón/punta (sucio)
func _sock_region(u: float, v: float) -> int:
	var smp: Vector3 = _sock_sample(u, v)
	var total: float = _spine_length()
	var radius: float = RADIUS - 1.5 * smoothstep(total - 14.0, total, smp.y)
	# Punta redondeada: el último tramo se cierra con un semicírculo.
	if smp.x > radius:
		return 0
	if smp.y < 0.01 and v < SPINE[0].y - 0.5:
		return 0
	if smp.y < 7.0:
		return 2
	if smp.y > total - 7.0 or Vector2(u, v).distance_to(Vector2(-21.0, 13.0)) < 7.5:
		return 3
	return 1


func _draw_sock(img: Image, cx: float, cy: float, s: float, angle: float, mirror: bool = false) -> void:
	var flip: float = -1.0 if mirror else 1.0
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ca: float = cos(angle)
	var sa: float = sin(angle)
	var mask: Array[PackedInt32Array] = []
	for y: int in h:
		var row: PackedInt32Array = PackedInt32Array()
		row.resize(w)
		for x: int in w:
			var dx: float = (x - cx) / s
			var dy: float = (y - cy) / s
			row[x] = _sock_region((dx * ca + dy * sa) * flip, -dx * sa + dy * ca)
		mask.append(row)
	for y: int in h:
		for x: int in w:
			var r: int = mask[y][x]
			if r == 0:
				continue
			var edge: bool = x == 0 or y == 0 or x == w - 1 or y == h - 1 \
					or mask[y][x - 1] == 0 or mask[y][x + 1] == 0 or mask[y - 1][x] == 0 or mask[y + 1][x] == 0
			if edge:
				img.set_pixel(x, y, OUTLINE)
				continue
			var dx: float = (x - cx) / s
			var dy: float = (y - cy) / s
			var u: float = (dx * ca + dy * sa) * flip
			var v: float = -dx * sa + dy * ca
			var smp: Vector3 = _sock_sample(u, v)
			var lat: float = smp.z / RADIUS # -1 … 1 de un borde al otro
			var blot: float = _noise(int(floor(u / 2.5)), int(floor(v / 2.5)))
			var grain: float = _noise(int(u * 2.0), int(v * 2.0))
			var c: Color = WOOL
			match r:
				2:
					var along: float = smp.y
					if along >= 2.0 and along < 3.5:
						c = STRIPE_RED
					elif along >= 4.5 and along < 6.0:
						c = STRIPE_BLUE
					else:
						c = WOOL_LIGHT if int(floor(smp.z + 20.0)) % 3 != 0 else WOOL
				3:
					c = DIRT_DARK if blot > 0.6 or grain > 0.9 else DIRT
				_:
					c = WOOL
					if blot > 0.86:
						c = GRIME
					if grain > 0.94:
						c = DIRT
			# Volumen: un lado iluminado y el otro en sombra.
			if lat < -0.55:
				c = c.lightened(0.18)
			elif lat > 0.5:
				c = c.darkened(0.16 if lat < 0.8 else 0.3)
			# Pliegues rígidos (está tieso de no lavarlo).
			if r == 1 and (absf(smp.y - 15.0) < 0.6 or absf(smp.y - 24.0) < 0.6) and absf(lat) < 0.7:
				c = c.darkened(0.25)
			img.set_pixel(x, y, c)


# --- Imágenes -------------------------------------------------------------------

func _icon() -> Image:
	var low: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	low.fill(Color(0, 0, 0, 0))
	_draw_sock(low, 33.0, 34.0, 0.85, deg_to_rad(-12.0))
	low.resize(128, 128, Image.INTERPOLATE_NEAREST)
	return low


## Reutiliza las manos del primer plano de la carta (mismo estilo que los demás
## coleccionables): se borra la carta, se pinta el calcetín y las manos vuelven delante.
func _pov() -> Image:
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path(HANDS_SRC))
	src.convert(Image.FORMAT_RGBA8)
	var w: int = src.get_width()
	var h: int = src.get_height()
	var bg: Color = Color("161616")
	var hand: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	hand.fill(Color(0, 0, 0, 0))
	var out: Image = src.duplicate() as Image
	for y: int in h:
		for x: int in w:
			var c: Color = src.get_pixel(x, y)
			var p: Vector2i = Vector2i(x, y)
			if _is_skin(c) and not CARD_INNER.has_point(p):
				hand.set_pixel(x, y, c)
			if CARD_RECT.has_point(p):
				out.set_pixel(x, y, bg)
	var low: Image = Image.create(w / 4, h / 4, false, Image.FORMAT_RGBA8)
	low.fill(Color(0, 0, 0, 0))
	_stink(low, 66.0, 22.0)
	_stink(low, 78.0, 12.0)
	_stink(low, 54.0, 34.0)
	_draw_sock(low, 101.0, 60.0, 1.2, deg_to_rad(-6.0), true)
	low.resize(w, h, Image.INTERPOLATE_NEAREST)
	out.blend_rect(low, Rect2i(0, 0, w, h), Vector2i.ZERO)
	out.blend_rect(hand, Rect2i(0, 0, w, h), Vector2i.ZERO)
	out.convert(Image.FORMAT_RGB8)
	return out


func _is_skin(c: Color) -> bool:
	return c.r > 0.3 and c.r > c.g + 0.08 and c.g > c.b + 0.03 and c.g < c.r * 0.8


func _stink(img: Image, x0: float, y0: float) -> void:
	for i: int in 26:
		var y: float = y0 + float(i)
		var x: float = x0 + sin(float(i) * 0.45) * 3.0
		var px: int = int(round(x))
		var py: int = int(round(y))
		if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height() and i % 7 != 6:
			img.set_pixel(px, py, Color(STINK, 1.0 - float(i) / 30.0))


func _noise(x: int, y: int) -> float:
	var n: int = x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
