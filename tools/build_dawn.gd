extends SceneTree
## Amanecer (7:00): máscaras emisivas de ventanas encendidas para las fachadas
## (res://assets/textures/street/<fachada>_lit.png) y la tira que se ve desde el autobús
## (res://assets/textures/bus/outside_strip_lit.png, más farolas pintadas en outside_strip.png).
## Ejecutar después de build_street.gd y build_bus.gd.
## Uso: godot --headless --path . -s res://tools/build_dawn.gd

const TEX: String = "res://assets/textures/street/"
const BUS_TEX: String = "res://assets/textures/bus/"
const WARM: Color = Color(1.0, 0.7, 0.36)
const WARM_2: Color = Color(1.0, 0.82, 0.5)
const TV: Color = Color(0.45, 0.6, 1.0)

## Fachada → probabilidad de que una ventana esté encendida.
const FACADES: Dictionary = {
	"facade_home": 0.45, "facade_bakery": 0.35, "facade_flats_blue": 0.5, "facade_flats_ochre": 0.45,
	"facade_brick": 0.4, "facade_school_left": 0.18, "facade_school_center": 0.22,
	"facade_school_right": 0.15, "facade_kiosk": 0.4,
}
## Rectángulos que se encienden enteros (escaparates).
const SHOPS: Dictionary = {
	"facade_bakery": Rect2i(14, 118, 92, 38),
	"facade_kiosk": Rect2i(12, 112, 138, 50),
	"facade_school_center": Rect2i(48, 130, 66, 30),
}


func _initialize() -> void:
	var masks: Dictionary = {}
	var seed_i: int = 1
	for name: String in FACADES.keys():
		var path: String = TEX + name + ".png"
		if not FileAccess.file_exists(path):
			continue
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		img.convert(Image.FORMAT_RGBA8)
		var mask: Image = _lit_mask(img, FACADES[name], seed_i, SHOPS.get(name, Rect2i()))
		masks[name] = mask
		print(name, "_lit.png -> ", error_string(mask.save_png(TEX + name + "_lit.png")))
		seed_i += 7
	_strip(masks)
	quit()


func _is_glass(c: Color) -> bool:
	if c.is_equal_approx(Color("eaf7fd")):
		return true
	# Cristal = degradado exacto bfe1f2 → 6f9fc4 (build_street.gd::_window).
	var a: Color = Color("bfe1f2")
	var b: Color = Color("6f9fc4")
	var t: float = clampf((a.g - c.g) / (a.g - b.g), 0.0, 1.0)
	var e: Color = a.lerp(b, t)
	return absf(e.r - c.r) < 0.012 and absf(e.g - c.g) < 0.012 and absf(e.b - c.b) < 0.012


## Ventanas = componentes conexas de píxeles de cristal (dilatadas 2 px para unir los cuarterones).
func _lit_mask(img: Image, chance: float, seed_i: int, shop: Rect2i) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var glass: PackedByteArray = PackedByteArray()
	glass.resize(w * h)
	for y: int in h:
		for x: int in w:
			glass[y * w + x] = 1 if _is_glass(img.get_pixel(x, y)) else 0
	var grown: PackedByteArray = glass.duplicate()
	for y: int in h:
		for x: int in w:
			if glass[y * w + x] == 0:
				continue
			for dy: int in range(-2, 3):
				for dx: int in range(-2, 3):
					var nx: int = x + dx
					var ny: int = y + dy
					if nx >= 0 and ny >= 0 and nx < w and ny < h:
						grown[ny * w + nx] = 1
	var label: PackedInt32Array = PackedInt32Array()
	label.resize(w * h)
	var next: int = 1
	for y: int in h:
		for x: int in w:
			var i: int = y * w + x
			if grown[i] == 0 or label[i] != 0:
				continue
			var stack: PackedInt32Array = PackedInt32Array([i])
			label[i] = next
			while not stack.is_empty():
				var j: int = stack[stack.size() - 1]
				stack.resize(stack.size() - 1)
				var jx: int = j % w
				var jy: int = j / w
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var kx: int = jx + d.x
					var ky: int = jy + d.y
					if kx < 0 or ky < 0 or kx >= w or ky >= h:
						continue
					var k: int = ky * w + kx
					if grown[k] == 1 and label[k] == 0:
						label[k] = next
						stack.append(k)
			next += 1
	var mask: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	mask.fill(Color.BLACK)
	for y: int in h:
		for x: int in w:
			var i: int = y * w + x
			if glass[i] == 0:
				continue
			var r: float = _hash(label[i] * 131 + seed_i)
			if r >= chance:
				continue
			var tone: float = _hash(label[i] * 17 + seed_i * 3)
			var c: Color = TV if tone < 0.1 else (WARM_2 if tone < 0.5 else WARM)
			# Un poco más oscuro arriba (cortina / lámpara de techo).
			var src: Color = img.get_pixel(x, y)
			mask.set_pixel(x, y, c * clampf(0.75 + (1.0 - src.b) * 0.6, 0.6, 1.0))
	if shop.size != Vector2i.ZERO:
		for y: int in range(shop.position.y, shop.end.y):
			for x: int in range(shop.position.x, shop.end.x):
				if x < w and y < h:
					var src: Color = img.get_pixel(x, y)
					var lum: float = src.get_luminance()
					mask.set_pixel(x, y, Color(1.0, 0.78, 0.48) * clampf(lum * 0.9, 0.25, 0.85))
	return mask


func _hash(n: int) -> float:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(n)
	return rng.randf()


## Misma composición que build_bus.gd::_outside_strip, más farolas encendidas en los huecos.
func _strip(masks: Dictionary) -> void:
	var names: PackedStringArray = ["facade_bakery", "facade_flats_blue", "facade_brick", "facade_home", "facade_flats_ochre"]
	var fw: int = 162
	var gap: int = 30
	var h: int = 220
	var strip_path: String = BUS_TEX + "outside_strip.png"
	var strip: Image = Image.load_from_file(ProjectSettings.globalize_path(strip_path))
	strip.convert(Image.FORMAT_RGBA8)
	var w: int = strip.get_width()
	var lit: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	lit.fill(Color.BLACK)
	for i: int in names.size():
		if not masks.has(names[i]):
			continue
		var m: Image = masks[names[i]]
		lit.blit_rect(m, Rect2i(Vector2i.ZERO, m.get_size()), Vector2i(i * (fw + gap) + gap, h - 18 - m.get_height()))
		# Farola en mitad de cada fachada, delante (poste oscuro + cabeza encendida con halo).
		var lx: int = i * (fw + gap) + gap + fw / 2 + 40
		strip.fill_rect(Rect2i(lx, h - 120, 3, 102), Color("3a3d48"))
		strip.fill_rect(Rect2i(lx - 8, h - 122, 12, 3), Color("3a3d48"))
		strip.fill_rect(Rect2i(lx - 9, h - 119, 8, 3), Color("fff1c8"))
		for yy: int in range(h - 145, h - 60):
			for xx: int in range(lx - 30, lx + 24):
				var d: float = Vector2(xx - (lx - 5), (yy - (h - 118)) * (0.6 if yy > h - 118 else 1.4)).length()
				if d < 26.0 and xx >= 0 and xx < w:
					var a: float = (1.0 - d / 26.0) * 0.35
					var c: Color = lit.get_pixel(xx, yy)
					lit.set_pixel(xx, yy, Color(c.r + a, c.g + a * 0.8, c.b + a * 0.45))
		for yy: int in range(h - 119, h - 116):
			for xx: int in range(lx - 9, lx - 1):
				lit.set_pixel(xx, yy, Color(1.0, 0.95, 0.8))
	# Cielo transparente (desde arriba hasta el primer píxel que no es cielo): el shader pinta el amanecer.
	for x: int in w:
		for y: int in h:
			var c: Color = strip.get_pixel(x, y)
			if c.a > 0.0 and (c.b < 0.85 or c.r < 0.55 or c.b < c.r):
				break
			strip.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
	print("outside_strip.png -> ", error_string(strip.save_png(strip_path)))
	print("outside_strip_lit.png -> ", error_string(lit.save_png(BUS_TEX + "outside_strip_lit.png")))
