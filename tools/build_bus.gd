extends SceneTree
## Genera todo lo del autobús y la calle del instituto:
## - Modelos voxel (res://assets/models/props/bus/):
##     (El autobús en sí lo genera build_bus_vehicle.gd; después ejecutar build_dawn.gd para el amanecer.)
##     school_gate.res   (verja corredera del instituto, 3 m)
## - Texturas: res://assets/textures/bus/outside_strip.png (paisaje que pasa por las ventanas),
##             res://assets/textures/street/facade_school_*.png, facade_kiosk.png
## - Sprites de compañeros (res://assets/sprites/kids/): kid_N_sit.png y kid_N_idle.png
##   (mismo modelo que Evan recoloreado: camiseta, pantalón, pelo y tono de piel).
## Uso: godot --headless --path . -s res://tools/build_bus.gd

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const MODEL_DIR: String = "res://assets/models/props/bus/"
const BUS_TEX_DIR: String = "res://assets/textures/bus/"
const STREET_TEX_DIR: String = "res://assets/textures/street/"
const KIDS_DIR: String = "res://assets/sprites/kids/"

const BUS_BLUE: Color = Color("2f6fc4")
const BUS_BLUE_DARK: Color = Color("24569a")
const BUS_WHITE: Color = Color("eeece4")
const GLASS_DARK: Color = Color("3a4a5c")
const GLASS: Color = Color("a9d3e6")
const TYRE: Color = Color("24262e")
const RIM: Color = Color("8d93a3")
const METAL: Color = Color("5d6470")
const POLE: Color = Color("e8b830")
const FLOOR: Color = Color("6b6f78")
const FLOOR_DARK: Color = Color("575a62")
const WALL_IN: Color = Color("d9d6cc")
const WALL_IN_DARK: Color = Color("b9b5aa")
const SEAT: Color = Color("2f5fa8")
const SEAT_DARK: Color = Color("244a85")
const SEAT_DOT: Color = Color("e8b830")
const LED: Color = Color("ffb030")
const INK: Color = Color("2b2d42")
const WHITE: Color = Color("eeece4")
const SKIN: Color = Color("c98a5e")
const LEAF: Color = Color("4f9a5a")
const LEAF_DARK: Color = Color("3a7a47")

## Variantes de compañeros: camiseta, pantalón, pelo, multiplicador de piel, zapatillas.
const KIDS: Array[Dictionary] = [
	{"shirt": Color("d9483b"), "pants": Color("6b6f78"), "hair": Color("2a2422"), "skin": Color(1.0, 1.0, 1.0), "shoes": Color("eeece4")},
	{"shirt": Color("4f9a5a"), "pants": Color("b89a6e"), "hair": Color("e0b860"), "skin": Color(1.12, 1.08, 1.05), "shoes": Color("3a3d48")},
	{"shirt": Color("f0c23a"), "pants": Color("2b2d42"), "hair": Color("b5532e"), "skin": Color(1.15, 1.1, 1.08), "shoes": Color("d9483b")},
	{"shirt": Color("7b5bb5"), "pants": Color("2f2f36"), "hair": Color("1c1a1a"), "skin": Color(0.78, 0.76, 0.76), "shoes": Color("eeece4")},
	{"shirt": Color("3fa3b5"), "pants": Color("4a5a78"), "hair": Color("6b4a32"), "skin": Color(1.05, 1.02, 1.0), "shoes": Color("f0c23a")},
	{"shirt": Color("e27a9a"), "pants": Color("3a4a5c"), "hair": Color("2a2422"), "skin": Color(0.9, 0.88, 0.86), "shoes": Color("eeece4")},
]


func _initialize() -> void:
	for d: String in [MODEL_DIR, BUS_TEX_DIR, KIDS_DIR]:
		DirAccess.make_dir_recursive_absolute(d)
	var voxel: Material = load(VOXEL_MAT)
	_save(_school_gate().build(voxel), "school_gate.res")
	_save_png(_outside_strip(), BUS_TEX_DIR + "outside_strip.png")
	_save_png(_facade_school(0), STREET_TEX_DIR + "facade_school_left.png")
	_save_png(_facade_school(1), STREET_TEX_DIR + "facade_school_center.png")
	_save_png(_facade_school(2), STREET_TEX_DIR + "facade_school_right.png")
	var sit: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/player/sit_down.png"))
	var idle: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/player/idle_down.png"))
	for i: int in KIDS.size():
		_save_png(_recolor(sit, KIDS[i]), KIDS_DIR + "kid_%d_sit.png" % i)
		_save_png(_recolor(idle, KIDS[i]), KIDS_DIR + "kid_%d_idle.png" % i)
	quit()


func _save(mesh: ArrayMesh, file: String) -> void:
	print(file, " -> ", error_string(ResourceSaver.save(mesh, MODEL_DIR + file)))


func _save_png(img: Image, path: String) -> void:
	print(path.get_file(), " -> ", error_string(img.save_png(path)))


# ------------------------------------------------------------------ Autobús por fuera

## 9 m (288 vóxeles) a lo largo de X, 2,5 m de ancho, 3 m de alto. Solo la carcasa.
func _bus_exterior() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 701
	var x0: int = -144
	var x1: int = 144
	var zw: int = 40
	var y0: int = 10
	var y1: int = 96
	# Laterales (z = ±zw) y extremos.
	for z: int in [-zw, zw - 2]:
		b.box(Vector3i(x0, y0, z), Vector3i(x1, y1, z + 2), BUS_BLUE, 0.015)
		b.box(Vector3i(x0, y0, z), Vector3i(x1, y0 + 6, z + 2), BUS_BLUE_DARK, 0.01) # Faldón.
		b.box(Vector3i(x0, 40, z), Vector3i(x1, 43, z + 2), BUS_WHITE, 0.01) # Franja blanca.
		# Ventanillas oscuras con montantes.
		for wx: int in range(x0 + 34, x1 - 16, 34):
			b.box(Vector3i(wx, 48, z), Vector3i(wx + 30, 82, z + 2), GLASS_DARK, 0.03)
			b.box(Vector3i(wx + 2, 76, z), Vector3i(wx + 10, 80, z + 2), Color("5a6c80"), 0.0) # Reflejo.
	for x: int in [x0, x1 - 2]:
		b.box(Vector3i(x, y0, -zw), Vector3i(x + 2, y1, zw), BUS_BLUE, 0.015)
	# Frente (+x): parabrisas, letrero LED con la línea, faros y parachoques.
	b.box(Vector3i(x1 - 2, 44, -zw + 4), Vector3i(x1, 84, zw - 4), GLASS_DARK, 0.03)
	b.box(Vector3i(x1 - 2, 86, -zw + 8), Vector3i(x1, 94, zw - 8), INK, 0.0)
	for z: int in range(-zw + 12, zw - 12):
		if (z / 3) % 3 != 2:
			b.box(Vector3i(x1 - 1, 88, z), Vector3i(x1, 92, z + 1), LED, 0.0)
	b.box(Vector3i(x1 - 1, 18, -zw + 4), Vector3i(x1 + 1, 26, -zw + 12), Color("fff3c4"), 0.0)
	b.box(Vector3i(x1 - 1, 18, zw - 12), Vector3i(x1 + 1, 26, zw - 4), Color("fff3c4"), 0.0)
	b.box(Vector3i(x1, 8, -zw), Vector3i(x1 + 3, 14, zw), METAL, 0.0)
	# Trasera (-x): luces rojas y luna trasera.
	b.box(Vector3i(x0, 56, -zw + 6), Vector3i(x0 + 2, 82, zw - 6), GLASS_DARK, 0.03)
	b.box(Vector3i(x0 - 1, 18, -zw + 4), Vector3i(x0, 30, -zw + 10), Color("e8453c"), 0.0)
	b.box(Vector3i(x0 - 1, 18, zw - 10), Vector3i(x0, 30, zw - 4), Color("e8453c"), 0.0)
	b.box(Vector3i(x0 - 3, 8, -zw), Vector3i(x0, 14, zw), METAL, 0.0)
	# Techo blanco con climatizador.
	b.box(Vector3i(x0, y1, -zw), Vector3i(x1, y1 + 2, zw), BUS_WHITE, 0.015)
	b.box(Vector3i(-40, y1 + 2, -24), Vector3i(30, y1 + 8, 24), Color("c9c6bd"), 0.02)
	# Puertas en el lado -z (el de la acera cuando circula hacia -x... y +z al girarlo 180°).
	for dx: int in [x1 - 30, -10]:
		b.box(Vector3i(dx, y0 + 2, zw - 1), Vector3i(dx + 22, 84, zw + 1), GLASS_DARK, 0.02)
		b.box(Vector3i(dx + 10, y0 + 2, zw - 1), Vector3i(dx + 12, 84, zw + 1), METAL, 0.0)
		b.box(Vector3i(dx, y0 + 2, -zw - 1), Vector3i(dx + 22, 84, -zw + 1), GLASS_DARK, 0.02)
		b.box(Vector3i(dx + 10, y0 + 2, -zw - 1), Vector3i(dx + 12, 84, -zw + 1), METAL, 0.0)
	# Bajos y ruedas.
	b.box(Vector3i(x0 + 2, 6, -zw + 2), Vector3i(x1 - 2, y0, zw - 2), Color("2f3138"), 0.02)
	for wx: float in [-96.0, 92.0]:
		_wheel(b, wx, 11.0, -zw - 1, -zw + 6, 11.0)
		_wheel(b, wx, 11.0, zw - 6, zw + 1, 11.0)
	return b


func _wheel(b: VoxelBuilder, cx: float, cy: float, z0: int, z1: int, r: float) -> void:
	for x: int in range(int(cx - r) - 1, int(cx + r) + 1):
		for y: int in range(int(cy - r) - 1, int(cy + r) + 1):
			var d: float = Vector2(x + 0.5 - cx, y + 0.5 - cy).length()
			if d > r or y < 0:
				continue
			var col: Color = RIM if d < r * 0.45 else TYRE
			for z: int in range(z0, z1):
				b.set_voxel(Vector3i(x, y, z), col, 0.03)


# ------------------------------------------------------------------ Autobús por dentro

## Habitáculo en corte (como las habitaciones): suelo, pared del fondo con ventanas (huecos),
## asientos corridos contra el fondo, cabina del conductor en +x y barras amarillas.
func _bus_interior() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 702
	var x0: int = -160
	var x1: int = 160
	var zb: int = -40 # Pared del fondo.
	var zf: int = 40 # Lado de cámara (abierto).
	var top: int = 76
	# Suelo de goma con estrías y franja amarilla junto a las puertas.
	for x: int in range(x0, x1):
		for z: int in range(zb, zf):
			var c: Color = FLOOR_DARK if x % 6 == 0 else FLOOR
			if z >= zf - 3 and ((x > 96 and x < 128) or (x > -24 and x < 8)):
				c = POLE if (x / 3) % 2 == 0 else INK
			b.set_voxel(Vector3i(x, -2, z), c, 0.02)
			b.set_voxel(Vector3i(x, -1, z), c, 0.02)
	# Pared del fondo: zócalo, franja, ventanas (huecos) separadas por pilares.
	for x: int in range(x0, x1):
		for y: int in range(0, top):
			var window: bool = y >= 36 and y < 68 and x > x0 + 6 and x < 118 and ((x - x0 - 6) % 44) >= 6
			if window:
				continue
			var c: Color = WALL_IN
			if y < 10:
				c = WALL_IN_DARK
			elif y >= 30 and y < 33:
				c = BUS_BLUE
			elif y >= 68 and y < 71:
				c = WALL_IN_DARK
			b.set_voxel(Vector3i(x, y, zb), c, 0.02)
			b.set_voxel(Vector3i(x, y, zb - 1), c.darkened(0.2), 0.02)
	# Marcos de las ventanas (goma negra) y barra para agarrarse por encima.
	for x: int in range(x0 + 6, 118):
		if ((x - x0 - 6) % 44) < 6:
			continue
		b.set_voxel(Vector3i(x, 35, zb + 1), INK, 0.0)
		b.set_voxel(Vector3i(x, 68, zb + 1), INK, 0.0)
	b.box(Vector3i(x0, 72, zb + 4), Vector3i(118, 74, zb + 6), POLE, 0.0)
	# Extremos: pared trasera y frontal (con parabrisas hueco).
	for z: int in range(zb, zf):
		for y: int in range(0, top):
			b.set_voxel(Vector3i(x0, y, z), WALL_IN if y > 10 else WALL_IN_DARK, 0.02)
			var glass: bool = y >= 30 and y < 66 and z > zb + 4 and z < zf - 4
			if not glass:
				b.set_voxel(Vector3i(x1 - 1, y, z), WALL_IN_DARK, 0.02)
	# Asientos corridos contra el fondo (de x0 a la cabina), tapizado azul con motas amarillas.
	for x: int in range(x0 + 4, 112):
		var gap: bool = ((x - x0 - 4) % 44) >= 42
		for z: int in range(zb + 1, zb + 16):
			for y: int in range(10, 15):
				if gap:
					continue
				var c: Color = SEAT if (x + z) % 7 != 0 else SEAT_DOT
				b.set_voxel(Vector3i(x, y, z), c if y == 14 else SEAT_DARK, 0.03)
		for y: int in range(15, 32):
			if gap:
				continue
			for z: int in range(zb + 1, zb + 4):
				var c: Color = SEAT if (x + y) % 9 != 0 else SEAT_DOT
				b.set_voxel(Vector3i(x, y, z), c, 0.03)
		if not gap and x % 44 == 0:
			pass
		# Patas metálicas.
		if ((x - x0 - 4) % 44) == 2 or ((x - x0 - 4) % 44) == 39:
			b.box(Vector3i(x, 0, zb + 10), Vector3i(x + 1, 10, zb + 12), METAL, 0.0)
	# Asiento trasero corrido a lo ancho (en x0).
	b.box(Vector3i(x0 + 1, 10, zb + 16), Vector3i(x0 + 16, 15, zf - 10), SEAT_DARK, 0.03)
	b.box(Vector3i(x0 + 1, 15, zb + 16), Vector3i(x0 + 4, 32, zf - 10), SEAT, 0.03)
	# Barras verticales amarillas en el pasillo.
	for px: int in [-120, -64, -12, 44, 96]:
		b.box(Vector3i(px, 0, 18), Vector3i(px + 2, top + 10, 20), POLE, 0.0)
	# Cabina del conductor (+x, lado del fondo): mampara, asiento, volante y salpicadero.
	b.box(Vector3i(118, 0, zb), Vector3i(120, 46, -2), WALL_IN_DARK, 0.02)
	b.box(Vector3i(118, 46, zb), Vector3i(120, 66, -2), GLASS, 0.03)
	b.box(Vector3i(126, 12, -32), Vector3i(140, 16, -14), Color("3a3d48"), 0.02) # Asiento.
	b.box(Vector3i(126, 16, -32), Vector3i(129, 40, -14), Color("3a3d48"), 0.02)
	b.box(Vector3i(150, 0, zb), Vector3i(x1 - 1, 30, zf - 4), Color("3a3d48"), 0.02) # Salpicadero.
	for a: int in 24:
		var ang: float = TAU * float(a) / 24.0
		var p: Vector3i = Vector3i(146, 34 + int(round(sin(ang) * 6.0)), -23 + int(round(cos(ang) * 6.0)))
		b.set_voxel(p, INK, 0.0)
	b.box(Vector3i(146, 26, -24), Vector3i(150, 30, -22), INK, 0.0)
	# Conductor sentado de perfil: pantalón, camisa azul celeste, cabeza y gorra.
	b.box(Vector3i(128, 16, -30), Vector3i(146, 22, -16), Color("2f3a52"), 0.02) # Piernas.
	b.box(Vector3i(144, 0, -28), Vector3i(148, 18, -18), Color("2f3a52"), 0.02)
	b.box(Vector3i(129, 22, -30), Vector3i(139, 44, -16), Color("9cc3e6"), 0.02) # Torso.
	b.box(Vector3i(138, 30, -29), Vector3i(146, 34, -26), Color("9cc3e6"), 0.02) # Brazos al volante.
	b.box(Vector3i(138, 30, -20), Vector3i(146, 34, -17), Color("9cc3e6"), 0.02)
	b.box(Vector3i(130, 44, -27), Vector3i(140, 54, -19), SKIN, 0.02) # Cabeza.
	b.box(Vector3i(129, 54, -28), Vector3i(141, 57, -18), Color("24569a"), 0.01) # Gorra.
	b.box(Vector3i(140, 54, -27), Vector3i(144, 55, -19), Color("24569a"), 0.0) # Visera.
	b.box(Vector3i(129, 46, -28), Vector3i(131, 52, -18), Color("6b6f78"), 0.0) # Pelo canoso.
	# Máquina de billetes y validadora.
	b.box(Vector3i(122, 0, 22), Vector3i(126, 34, 26), METAL, 0.02)
	b.box(Vector3i(120, 34, 20), Vector3i(128, 42, 28), Color("3a3d48"), 0.02)
	b.box(Vector3i(119, 37, 22), Vector3i(120, 40, 26), Color("6fe08a"), 0.0)
	return b


## Verja corredera del instituto: barrotes verdes entre dos pilares de ladrillo. Ancho 3 m.
func _school_gate() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 703
	for px: int in [-56, 48]:
		for y: int in range(0, 72):
			for x: int in range(px, px + 8):
				for z: int in range(-4, 4):
					var brick: bool = y % 4 == 0 or (x + (4 if (y / 4) % 2 == 0 else 0)) % 8 == 0
					b.set_voxel(Vector3i(x, y, z), Color("d8c8b0") if brick else Color("b5654a"), 0.04)
		b.box(Vector3i(px - 1, 72, -5), Vector3i(px + 9, 75, 5), Color("d8d2c4"), 0.02)
	for x: int in range(-48, 48):
		if x % 5 == 0:
			b.box(Vector3i(x, 2, -1), Vector3i(x + 1, 58, 1), Color("3f7f5a"), 0.0)
			b.box(Vector3i(x, 58, -1), Vector3i(x + 1, 61, 1), Color("2f6f4a"), 0.0)
	b.box(Vector3i(-48, 8, -1), Vector3i(48, 10, 1), Color("3f7f5a"), 0.0)
	b.box(Vector3i(-48, 48, -1), Vector3i(48, 50, 1), Color("3f7f5a"), 0.0)
	# Candado.
	b.box(Vector3i(-2, 26, 1), Vector3i(3, 32, 2), Color("d8b34a"), 0.0)
	return b


# ------------------------------------------------------------------ Texturas

func _noise(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFF) / 255.0


func _rect(img: Image, r: Rect2i, c: Color) -> void:
	img.fill_rect(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())), c)


## Tira horizontal de fachadas + árboles + cielo para las ventanas del autobús (se repite en X).
func _outside_strip() -> Image:
	var names: PackedStringArray = ["facade_bakery", "facade_flats_blue", "facade_brick", "facade_home", "facade_flats_ochre"]
	var fw: int = 162
	var gap: int = 30
	var h: int = 220
	var w: int = (fw + gap) * names.size()
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		_rect(img, Rect2i(0, y, w, 1), Color("bfe1f2").lerp(Color("eaf4fb"), float(y) / float(h)))
	_rect(img, Rect2i(0, h - 18, w, 18), Color("b9b4aa")) # Acera.
	_rect(img, Rect2i(0, h - 18, w, 2), Color("8f8a80"))
	for i: int in names.size():
		var f: Image = Image.load_from_file(ProjectSettings.globalize_path(STREET_TEX_DIR + names[i] + ".png"))
		f.convert(Image.FORMAT_RGBA8)
		img.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i(i * (fw + gap) + gap, h - 18 - f.get_height()))
		# Árbol en el hueco entre edificios.
		var tx: int = i * (fw + gap) + gap / 2
		_rect(img, Rect2i(tx - 2, h - 70, 4, 52), Color("6b4a32"))
		for yy: int in range(h - 110, h - 60):
			for xx: int in range(tx - 18, tx + 18):
				var d: float = Vector2(xx - tx, (yy - (h - 86)) * 1.2).length()
				if d < 22.0 - _noise(xx, yy) * 4.0:
					img.set_pixel(xx, yy, LEAF if _noise(xx * 3, yy) > 0.4 else LEAF_DARK)
	return img


func _window(img: Image, r: Rect2i, frame: Color) -> void:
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
	_rect(img, Rect2i(r.position.x - 2, r.end.y, r.size.x + 4, 2), Color("d8d2c4"))


## Instituto: edificio largo de ladrillo claro en tres tramos (izquierda, centro con rótulo, derecha).
func _facade_school(part: int) -> Image:
	var w: int = 162
	var h: int = 170
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var wall: Color = Color("e3c9a8")
	for y: int in h:
		for x: int in w:
			var row: int = y / 4
			var off: int = 4 if row % 2 == 0 else 0
			var c: Color = wall.darkened((_noise(x, y) - 0.5) * 0.08)
			if y % 4 == 0 or (x + off) % 8 == 0:
				c = Color("cdb08c")
			img.set_pixel(x, y, c)
	# Cornisa plana de hormigón y zócalo.
	_rect(img, Rect2i(0, 0, w, 10), Color("b9b4aa"))
	_rect(img, Rect2i(0, 10, w, 2), INK)
	_rect(img, Rect2i(0, h - 10, w, 10), Color("8f8a80"))
	_rect(img, Rect2i(0, h - 10, w, 1), Color("b9b4aa"))
	# Tres plantas de ventanas alargadas con persiana verde.
	for floor_i: int in 3:
		var y: int = 20 + floor_i * 44
		if part == 1 and floor_i == 2:
			continue # Hueco para la entrada en el tramo central.
		for i: int in 4:
			var r: Rect2i = Rect2i(10 + i * 38, y, 28, 26)
			_window(img, r, WHITE)
			_rect(img, Rect2i(r.position.x, r.position.y, r.size.x, 6 + ((i + floor_i + part) % 3) * 3), Color("4f8a5a"))
	if part == 1:
		# Rótulo y entrada con marquesina.
		_rect(img, Rect2i(16, 108, 130, 16), Color("2f5fa8"))
		_rect(img, Rect2i(16, 108, 130, 2), Color("9cc3e6"))
		_text(img, "LOS ALAMOS HIGH", Vector2i(23, 112), WHITE)
		_rect(img, Rect2i(46, 128, 70, 32), Color("5a6c80"))
		_rect(img, Rect2i(48, 130, 32, 30), Color("9cc3e6"))
		_rect(img, Rect2i(82, 130, 32, 30), Color("9cc3e6"))
		_rect(img, Rect2i(80, 130, 2, 30), INK)
		_rect(img, Rect2i(40, 124, 82, 4), Color("6b6f78"))
	else:
		# Planta baja: más ventanas y un tablón / pintadas.
		for i: int in 4:
			_window(img, Rect2i(10 + i * 38, 112, 28, 26), WHITE)
		if part == 0:
			_rect(img, Rect2i(8, 146, 40, 12), Color("3a7a47"))
			_text(img, "CLASSES", Vector2i(12, 149), WHITE)
		else:
			# Banderas sobre la puerta lateral.
			for i: int in 3:
				var fx: int = 104 + i * 14
				_rect(img, Rect2i(fx, 142, 1, 18), INK)
				_rect(img, Rect2i(fx + 1, 142, 9, 6), [Color("d9483b"), Color("f0c23a"), Color("2f5fa8")][i])
	_rect(img, Rect2i(0, 0, 1, h), wall.darkened(0.2))
	_rect(img, Rect2i(w - 1, 0, 1, h), wall.darkened(0.2))
	return img


## Papelería-quiosco con toldo verde y revistas.
func _facade_kiosk() -> Image:
	var w: int = 162
	var h: int = 170
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var wall: Color = Color("f2e6c8")
	for y: int in h:
		for x: int in w:
			img.set_pixel(x, y, wall.darkened((_noise(x, y) - 0.5) * 0.07))
	_rect(img, Rect2i(0, 0, w, 12), Color("6f6a64"))
	_rect(img, Rect2i(0, 12, w, 2), INK)
	_rect(img, Rect2i(0, h - 8, w, 8), Color("8f8a80"))
	for i: int in 3:
		_window(img, Rect2i(24 + i * 46, 30, 22, 30), WHITE)
	_rect(img, Rect2i(0, h / 2 - 4, w, 3), Color("d8cfbd"))
	var shop: Rect2i = Rect2i(12, h - 8 - 50, 138, 50)
	_rect(img, shop.grow(1), INK)
	_rect(img, shop, Color("f6f2e6"))
	var cols: Array[Color] = [Color("d9483b"), Color("2f6fc4"), Color("f0c23a"), Color("4f9a5a"), Color("e27a9a"), Color("7b5bb5")]
	for row: int in 3:
		for i: int in 11:
			var c: Color = cols[(i * 3 + row) % cols.size()]
			_rect(img, Rect2i(shop.position.x + 4 + i * 12, shop.position.y + 6 + row * 14, 9, 11), c)
			_rect(img, Rect2i(shop.position.x + 5 + i * 12, shop.position.y + 8 + row * 14, 7, 2), WHITE)
	for x: int in range(8, w - 8):
		for y: int in range(h - 8 - 64, h - 8 - 52):
			img.set_pixel(x, y, Color("3f7f5a") if ((x - 8) / 8) % 2 == 0 else Color("f6f2e6"))
	_rect(img, Rect2i(8, h - 8 - 52, w - 16, 1), INK)
	_rect(img, Rect2i(40, h - 8 - 80, 82, 12), INK)
	_text(img, "STATIONERY", Vector2i(46, h - 8 - 77), Color("f0c23a"))
	return img


## Fuente de 3x5 píxeles (solo mayúsculas que se usan).
const FONT: Dictionary = {
	"G": ["011", "100", "101", "101", "011"],
	"H": ["101", "101", "111", "101", "101"],
	"N": ["110", "101", "101", "101", "101"],
	"T": ["111", "010", "010", "010", "010"],
	"Y": ["101", "101", "010", "010", "010"],
	"A": ["010", "101", "111", "101", "101"], "C": ["011", "100", "100", "100", "011"],
	"E": ["111", "100", "110", "100", "111"], "I": ["111", "010", "010", "010", "111"],
	"L": ["100", "100", "100", "100", "111"], "M": ["101", "111", "111", "101", "101"],
	"O": ["010", "101", "101", "101", "010"], "P": ["110", "101", "110", "100", "100"],
	"R": ["110", "101", "110", "101", "101"], "S": ["011", "100", "010", "001", "110"],
	"U": ["101", "101", "101", "101", "111"], " ": ["000", "000", "000", "000", "000"],
}


func _text(img: Image, text: String, at: Vector2i, c: Color) -> void:
	var x: int = at.x
	for ch: String in text:
		var glyph: Array = FONT.get(ch, FONT[" "])
		for gy: int in 5:
			var row: String = glyph[gy]
			for gx: int in 3:
				if row[gx] == "1":
					_rect(img, Rect2i(x + gx * 2, at.y + gy * 2, 2, 2), c)
		x += 8


# ------------------------------------------------------------------ Compañeros

## Recolorea el sprite de Evan: camiseta blanca, vaqueros azules, pelo castaño, piel y zapatillas.
func _recolor(src: Image, v: Dictionary) -> Image:
	var img: Image = src.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var head_end: int = int(h * 0.29)
	for y: int in h:
		for x: int in w:
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			var lum: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var sat: float = c.s
			if y < head_end:
				# Pelo: tonos oscuros y poco luminosos en la parte alta.
				if sat < 0.16 and lum > 0.55 and y > int(h * 0.25):
					img.set_pixel(x, y, _tone(v["shirt"], lum / 0.9, c.a)) # Cuello de la camiseta.
				elif lum < 0.32 and c.r >= c.b:
					img.set_pixel(x, y, _tone(v["hair"], lum / 0.2, c.a))
				elif c.r > c.b + 0.08 and c.r > 0.35:
					img.set_pixel(x, y, _skin(c, v["skin"]))
				continue
			if sat < 0.16 and lum > 0.55:
				img.set_pixel(x, y, _tone(v["shirt"], lum / 0.9, c.a)) # Camiseta.
			elif c.b > c.r + 0.04 and c.b >= c.g:
				img.set_pixel(x, y, _tone(v["pants"], lum / 0.22, c.a)) # Vaqueros.
			elif c.r > c.g + 0.2 and c.r > 0.45 and c.g < 0.35 and y > int(h * 0.85):
				img.set_pixel(x, y, _tone(v["shoes"], lum / 0.3, c.a)) # Zapatillas rojas.
			elif c.r > c.b + 0.08 and c.r > 0.35:
				img.set_pixel(x, y, _skin(c, v["skin"]))
	return img


func _tone(target: Color, k: float, a: float) -> Color:
	var f: float = clampf(k, 0.35, 1.35)
	return Color(clampf(target.r * f, 0.0, 1.0), clampf(target.g * f, 0.0, 1.0), clampf(target.b * f, 0.0, 1.0), a)


func _skin(c: Color, m: Color) -> Color:
	return Color(clampf(c.r * m.r, 0.0, 1.0), clampf(c.g * m.g, 0.0, 1.0), clampf(c.b * m.b, 0.0, 1.0), c.a)
