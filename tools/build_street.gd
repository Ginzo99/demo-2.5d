extends SceneTree
## Genera la calle (mañana): mobiliario voxel en res://assets/models/props/street/ y texturas
## (fachadas, acera, asfalto) en res://assets/textures/street/.
## Uso: godot --headless --path . -s res://tools/build_street.gd
## Vóxeles de 1/32 m. Frente de cada objeto hacia +z; origen en el suelo.

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const SHADE_MAT: String = "res://assets/materials/voxel/lamp_shade_outlined.tres"
const MODEL_DIR: String = "res://assets/models/props/street/"
const TEX_DIR: String = "res://assets/textures/street/"

const METAL: Color = Color("5d6470")
const METAL_LIGHT: Color = Color("8d93a3")
const WOOD: Color = Color("a8744e")
const WOOD_DARK: Color = Color("7a4c32")
const LEAF: Color = Color("4f9a5a")
const LEAF_DARK: Color = Color("3a7a47")
const LEAF_LIGHT: Color = Color("7cc06a")
const BARK: Color = Color("6b4a32")
const BIN_GREEN: Color = Color("3f7f5a")
const GLASS: Color = Color("a9d3e6")
const BUS_BLUE: Color = Color("2f6fc4")
const CAR_BODY: Color = Color("3f9aa8")
const CAR_DARK: Color = Color("2c7380")
const TYRE: Color = Color("24262e")
const WHITE: Color = Color("eeece4")
const CAT: Color = Color("e8944a")
const CAT_DARK: Color = Color("b86a2e")
const INK: Color = Color("2b2d42")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MODEL_DIR)
	DirAccess.make_dir_recursive_absolute(TEX_DIR)
	var voxel: Material = load(VOXEL_MAT)
	var shade: Material = load(SHADE_MAT)

	var lamp: ArrayMesh = _lamp_post().build(voxel)
	_lamp_bulb().build_into(lamp, shade)
	_save(lamp, "lamp_post.res")
	_save(_tree().build(voxel), "tree.res")
	_save(_bench().build(voxel), "bench.res")
	_save(_bin().build(voxel), "bin.res")
	_save(_bus_stop().build(voxel), "bus_stop.res")
	_save(_car().build(voxel), "car.res")
	_save(_planter().build(voxel), "planter.res")
	_save(_hydrant().build(voxel), "hydrant.res")
	_save(_cat().build(voxel), "cat.res")
	_save(_doorstep().build(voxel), "doorstep.res")

	_save_png(_sidewalk(), "sidewalk.png")
	_save_png(_asphalt(), "asphalt.png")
	_save_png(_facade_home(), "facade_home.png")
	# facade_bakery.png y facade_kiosk.png los genera tools/build_shops.gd.
	_save_png(_facade_flats(Color("9cc3d8"), Color("6f9ab3"), 3), "facade_flats_blue.png")
	_save_png(_facade_flats(Color("e3c27a"), Color("b8954f"), 5), "facade_flats_ochre.png")
	_save_png(_facade_brick(), "facade_brick.png")
	quit()


func _save(mesh: ArrayMesh, file: String) -> void:
	print(file, " -> ", error_string(ResourceSaver.save(mesh, MODEL_DIR + file)))


func _save_png(img: Image, file: String) -> void:
	print(file, " -> ", error_string(img.save_png(TEX_DIR + file)))


# --------------------------------------------------------------- Ayudas voxel

func _ellipse(b: VoxelBuilder, cx: float, cz: float, rx: float, rz: float, y0: int, y1: int, color: Color, jitter: float = 0.02) -> void:
	for x: int in range(floori(cx - rx), ceili(cx + rx) + 1):
		for z: int in range(floori(cz - rz), ceili(cz + rz) + 1):
			var dx: float = (float(x) + 0.5 - cx) / rx
			var dz: float = (float(z) + 0.5 - cz) / rz
			if dx * dx + dz * dz <= 1.0:
				b.box(Vector3i(x, y0, z), Vector3i(x + 1, y1, z + 1), color, jitter)


func _ellipsoid(b: VoxelBuilder, c: Vector3, r: Vector3, color: Color, color_b: Color, jitter: float = 0.06) -> void:
	for x: int in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
		for y: int in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
			for z: int in range(floori(c.z - r.z), ceili(c.z + r.z) + 1):
				var d: Vector3 = (Vector3(x, y, z) + Vector3.ONE * 0.5 - c) / r
				if d.length_squared() <= 1.0:
					var p: Vector3i = Vector3i(x, y, z)
					var col: Color = color if b.hash01(p) > 0.35 else color_b
					if d.y > 0.45 and b.hash01(p + Vector3i(7, 3, 1)) > 0.5:
						col = LEAF_LIGHT
					b.set_voxel(p, col, jitter)


## Rueda: cilindro a lo largo de Z.
func _wheel(b: VoxelBuilder, cx: float, cy: float, z0: int, z1: int, r: float) -> void:
	for x: int in range(floori(cx - r), ceili(cx + r) + 1):
		for y: int in range(floori(cy - r), ceili(cy + r) + 1):
			var d: float = Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - cy).length()
			if d <= r:
				b.box(Vector3i(x, y, z0), Vector3i(x + 1, y + 1, z1), METAL_LIGHT if d < r * 0.45 else TYRE, 0.02)


# --------------------------------------------------------------- Mobiliario

## Farola de 3,8 m con brazo hacia +z (hacia la calzada). Bombilla aparte (material emisivo).
func _lamp_post() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 301
	b.box(Vector3i(-4, 0, -4), Vector3i(4, 6, 4), METAL, 0.02)
	b.box(Vector3i(-3, 6, -3), Vector3i(3, 10, 3), METAL_LIGHT, 0.02)
	b.box(Vector3i(-2, 10, -2), Vector3i(2, 118, 2), METAL, 0.01)
	b.box(Vector3i(-2, 116, 2), Vector3i(2, 119, 22), METAL, 0.01) # Brazo.
	b.box(Vector3i(-5, 112, 16), Vector3i(5, 116, 26), METAL, 0.02) # Cabeza.
	b.box(Vector3i(-6, 116, 15), Vector3i(6, 117, 27), METAL_LIGHT, 0.0)
	return b


func _lamp_bulb() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 303
	b.box(Vector3i(-4, 111, 17), Vector3i(4, 112, 25), Color("e8e2c8"), 0.0)
	return b


## Árbol con alcorque. Copa de ~1,8 m de ancho.
func _tree() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 311
	for x: int in range(-12, 12): # Alcorque (rejilla).
		for z: int in range(-12, 12):
			var edge: bool = x <= -11 or x >= 10 or z <= -11 or z >= 10
			b.set_voxel(Vector3i(x, 0, z), METAL if edge or (x + z) % 3 == 0 else Color("6b5a44"), 0.03)
	b.box(Vector3i(-3, 1, -3), Vector3i(3, 50, 3), BARK, 0.06)
	b.box(Vector3i(-4, 1, -4), Vector3i(4, 6, 4), BARK.darkened(0.15), 0.05)
	b.box(Vector3i(2, 38, -1), Vector3i(10, 41, 2), BARK, 0.05) # Rama.
	_ellipsoid(b, Vector3(0.0, 72.0, 0.0), Vector3(28.0, 26.0, 24.0), LEAF, LEAF_DARK)
	_ellipsoid(b, Vector3(14.0, 60.0, 4.0), Vector3(16.0, 14.0, 14.0), LEAF, LEAF_DARK)
	_ellipsoid(b, Vector3(-15.0, 62.0, -2.0), Vector3(15.0, 13.0, 13.0), LEAF, LEAF_DARK)
	return b


## Banco de listones con patas de hierro. Huella x [-24, 24), z [-8, 8).
func _bench() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 321
	for lx: int in [-20, 18]:
		b.box(Vector3i(lx, 0, -7), Vector3i(lx + 2, 14, 7), METAL, 0.02)
		b.box(Vector3i(lx, 14, -8), Vector3i(lx + 2, 30, -6), METAL, 0.02)
	for i: int in 3: # Asiento.
		b.wood_box(Vector3i(-24, 13, -6 + i * 4), Vector3i(24, 15, -3 + i * 4), WOOD, 0, 0.06)
	for i: int in 3: # Respaldo.
		b.wood_box(Vector3i(-24, 18 + i * 4, -8), Vector3i(24, 21 + i * 4, -6), WOOD, 0, 0.06)
	return b


## Papelera verde con tapa.
func _bin() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 331
	b.box(Vector3i(-1, 0, -1), Vector3i(1, 6, 1), METAL, 0.0)
	_ellipse(b, 0.0, 0.0, 7.0, 7.0, 6, 28, BIN_GREEN, 0.03)
	_ellipse(b, 0.0, 0.0, 7.5, 7.5, 28, 30, BIN_GREEN.darkened(0.2), 0.02)
	b.box(Vector3i(-3, 22, 6), Vector3i(3, 25, 8), WHITE, 0.0) # Pegatina.
	b.box(Vector3i(-4, 30, -1), Vector3i(4, 31, 1), METAL_LIGHT, 0.0)
	return b


## Marquesina de autobús con banco y poste con señal. Huella x [-40, 48), z [-14, 14).
func _bus_stop() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 341
	for px: int in [-40, 36]: # Postes.
		b.box(Vector3i(px, 0, -14), Vector3i(px + 3, 76, -11), METAL, 0.01)
		b.box(Vector3i(px, 0, 10), Vector3i(px + 3, 76, 13), METAL, 0.01)
	b.box(Vector3i(-42, 76, -15), Vector3i(41, 79, 15), METAL_LIGHT, 0.02) # Techo.
	b.box(Vector3i(-42, 79, -15), Vector3i(41, 80, 15), BUS_BLUE, 0.0)
	for x: int in range(-37, 36): # Cristal trasero.
		for y: int in range(8, 74):
			var c: Color = GLASS.lerp(Color("d8ecf4"), float(y) / 74.0)
			if (x + y) % 23 == 0 or (x + y) % 23 == 1:
				c = Color("e8f6fc")
			b.set_voxel(Vector3i(x, y, -13), c, 0.01)
	b.box(Vector3i(-37, 6, -13), Vector3i(36, 8, -12), METAL, 0.0)
	# Panel de horarios.
	b.box(Vector3i(-34, 30, -12), Vector3i(-16, 62, -11), WHITE, 0.0)
	for y: int in range(34, 58, 3):
		b.box(Vector3i(-32, y, -11), Vector3i(-18, y + 1, -10), Color("8a8a96"), 0.0)
	b.box(Vector3i(-34, 58, -11), Vector3i(-16, 62, -10), BUS_BLUE, 0.0)
	# Banco interior.
	b.box(Vector3i(-10, 0, -11), Vector3i(-8, 14, -6), METAL, 0.0)
	b.box(Vector3i(24, 0, -11), Vector3i(26, 14, -6), METAL, 0.0)
	b.box(Vector3i(-14, 14, -12), Vector3i(30, 16, -4), METAL_LIGHT, 0.02)
	# Poste con señal circular (bus).
	b.box(Vector3i(44, 0, 8), Vector3i(46, 92, 10), METAL, 0.0)
	for x: int in range(37, 54):
		for y: int in range(84, 101):
			var d: float = Vector2(float(x) - 45.0, float(y) - 92.0).length()
			if d <= 8.2:
				var col: Color = BUS_BLUE if d > 6.5 else WHITE
				# Pictograma de autobús.
				if d <= 6.5 and x >= 41 and x <= 49 and y >= 89 and y <= 95:
					col = BUS_BLUE
					if y == 93 and x >= 42 and x <= 48 and x % 2 == 0:
						col = WHITE
				if d <= 6.5 and y == 88 and (x == 42 or x == 48):
					col = INK
				b.set_voxel(Vector3i(x, y, 10), col, 0.0)
	return b


## Coche aparcado (utilitario retro bitono), a lo largo de X. Morro hacia +x. Huella x [-58, 58), z [-28, 28).
func _car() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 351
	var body: Color = CAR_BODY
	var light: Color = Color("5bb8c4")
	var dark: Color = CAR_DARK
	var roof: Color = Color("f0e8d4")
	var chrome: Color = Color("d8dde6")
	var ink: Color = Color("1d1f27")
	var glass: Color = Color("4f7f98")
	var glass_hi: Color = Color("8fc0d4")
	# Carrocería baja con perfil: capó que cae al morro, maletero alto, esquinas redondeadas.
	for x: int in range(-56, 56):
		var top: int = 27
		if x >= 36:
			top = 27 - int(float(x - 36) * 4.0 / 20.0)
		elif x <= -42:
			top = 28
		var w: int = 25 - maxi(0, int(float(absi(x) - 48) / 2.5))
		b.box(Vector3i(x, 9, -w), Vector3i(x + 1, top, w), body, 0.025)
		b.box(Vector3i(x, 9, -w), Vector3i(x + 1, 12, w), dark, 0.02) # Bajos.
		b.set_voxel(Vector3i(x, 23, -w), light, 0.0) # Línea de carácter.
		b.set_voxel(Vector3i(x, 23, w - 1), light, 0.0)
		b.set_voxel(Vector3i(x, 13, -w), chrome, 0.0) # Faldón cromado.
		b.set_voxel(Vector3i(x, 13, w - 1), chrome, 0.0)
		if x > 8 and absi(x) < 48: # Nervio del capó.
			for z: int in [-3, -2, 2, 3]:
				b.set_voxel(Vector3i(x, top - 1, z), light, 0.0)
	# Cabina: parabrisas inclinado, techo crema, luneta trasera.
	for x: int in range(-36, 29):
		var rt: int = 46
		if x > 12:
			rt = 27 + int(float(28 - x) * 19.0 / 16.0)
		elif x < -22:
			rt = 46 - int(float(-22 - x) * 16.0 / 14.0)
		for y: int in range(27, rt):
			var cz: int = 21 if y < 43 else 19
			var col: Color = body
			if y >= rt - 2 and x > -24 and x < 12:
				col = roof
			b.box(Vector3i(x, y, -cz), Vector3i(x + 1, y + 1, cz), col, 0.02)
		if x >= 13 and x <= 27: # Parabrisas (sobre la pendiente).
			for z: int in range(-18, 18):
				b.set_voxel(Vector3i(x, rt - 1, z), glass_hi if (x + z) % 7 == 0 else glass, 0.0)
		if x <= -24 and x >= -35: # Luneta.
			for z: int in range(-17, 17):
				b.set_voxel(Vector3i(x, rt - 1, z), glass_hi if (x + z) % 7 == 0 else glass, 0.0)
		# Ventanillas laterales (dos huecos separados por el pilar B).
		var in_front: bool = x >= 1 and x <= 23
		var in_rear: bool = x >= -31 and x <= -5
		if in_front or in_rear:
			for y: int in range(31, rt - 3):
				var c2: Color = glass_hi if (x + y) % 9 == 0 else glass
				var cz2: int = 21 if y < 43 else 19
				b.set_voxel(Vector3i(x, y, -cz2), c2, 0.0)
				b.set_voxel(Vector3i(x, y, cz2 - 1), c2, 0.0)
	# Barras de techo.
	for rz: int in [-17, 16]:
		b.box(Vector3i(-18, 46, rz), Vector3i(8, 47, rz + 1), ink, 0.0)
	for rx: int in [-17, -5, 7]:
		b.box(Vector3i(rx, 46, -17), Vector3i(rx + 1, 47, 17), ink, 0.0)
	# Puertas: juntas, manetas y retrovisores.
	for zz: int in [-25, 24]:
		for sx: int in [-4, 26, -34]:
			b.box(Vector3i(sx, 14, zz), Vector3i(sx + 1, 27, zz + 1), dark, 0.0)
		for hx: int in [6, -22]:
			b.box(Vector3i(hx, 24, zz), Vector3i(hx + 4, 25, zz + 1), chrome, 0.0)
	for mz: int in [-25, 21]:
		b.box(Vector3i(23, 33, mz), Vector3i(27, 36, mz + 4), body, 0.0)
		b.box(Vector3i(24, 34, mz + (0 if mz < 0 else 3)), Vector3i(26, 35, mz + (1 if mz < 0 else 4)), glass_hi, 0.0)
	# Pasos de rueda y ruedas con llanta de radios.
	for wx: float in [-36.0, 36.0]:
		for x: int in range(int(wx) - 12, int(wx) + 13):
			for y: int in range(9, 24):
				if Vector2(float(x) + 0.5 - wx, float(y) + 0.5 - 9.0).length() <= 11.5:
					b.erase_box(Vector3i(x, y, -25), Vector3i(x + 1, y + 1, -21))
					b.erase_box(Vector3i(x, y, 21), Vector3i(x + 1, y + 1, 25))
					b.set_voxel(Vector3i(x, y, -21), ink, 0.0)
					b.set_voxel(Vector3i(x, y, 20), ink, 0.0)
		_car_wheel(b, wx, -25, -20)
		_car_wheel(b, wx, 20, 25)
	# Morro: faros redondos, parrilla, paragolpes y matrícula.
	for hz: float in [-15.0, 15.0]:
		for y: int in 11:
			for z: int in 11:
				var dd: float = Vector2(float(y) - 5.0, float(z) - 5.0).length()
				var pos: Vector3i = Vector3i(55, 12 + y, int(hz) - 5 + z)
				if dd <= 4.6:
					var lc: Color = chrome if dd > 3.6 else (Color("fff7d6") if dd > 1.4 else Color("ffffff"))
					b.set_voxel(pos, lc, 0.0)
	b.box(Vector3i(55, 17, -7), Vector3i(56, 22, 7), ink, 0.0)
	for gy: int in [18, 20]:
		b.box(Vector3i(55, gy, -7), Vector3i(56, gy + 1, 7), chrome, 0.0)
	b.box(Vector3i(55, 10, -24), Vector3i(58, 14, 24), chrome, 0.01)
	b.box(Vector3i(58, 10, -7), Vector3i(59, 14, 7), Color("f4f1e6"), 0.0)
	b.box(Vector3i(58, 11, -5), Vector3i(59, 12, 5), Color("44495c"), 0.0)
	# Trasera: pilotos envolventes, paragolpes, matrícula y escape.
	for tz: int in [-1, 1]:
		var z0: int = 12 if tz > 0 else -24
		b.box(Vector3i(-57, 18, z0), Vector3i(-56, 25, z0 + 12), Color("e8453c"), 0.02)
		b.box(Vector3i(-57, 22, z0 + 1), Vector3i(-56, 24, z0 + 5), Color("ff8a6a"), 0.0)
	b.box(Vector3i(-58, 10, -24), Vector3i(-55, 14, 24), chrome, 0.01)
	b.box(Vector3i(-59, 10, -7), Vector3i(-58, 14, 7), Color("f4f1e6"), 0.0)
	b.box(Vector3i(-59, 11, -5), Vector3i(-58, 12, 5), Color("44495c"), 0.0)
	b.box(Vector3i(-60, 9, 17), Vector3i(-56, 11, 20), Color("8d93a3"), 0.0)
	return b


## Rueda de coche en el plano XY: neumático, llanta cromada con radios y tapacubos.
func _car_wheel(b: VoxelBuilder, cx: float, z0: int, z1: int) -> void:
	var r: float = 9.0
	for x: int in range(floori(cx - r), ceili(cx + r) + 1):
		for y: int in range(0, 19):
			var d: Vector2 = Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - 9.0)
			var dist: float = d.length()
			if dist > r:
				continue
			var col: Color = TYRE
			if dist <= 6.2:
				col = Color("d8dde6")
				if dist > 2.4 and sin(atan2(d.y, d.x) * 5.0) > 0.25:
					col = Color("4a4f5c")
				if dist <= 2.4:
					col = Color("f4f1e6")
			b.box(Vector3i(x, y, z0), Vector3i(x + 1, y + 1, z1), col, 0.02)


## Jardinera con flores (junto a la puerta de casa).
func _planter() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 361
	b.box(Vector3i(-10, 0, -6), Vector3i(10, 12, 6), Color("c06a48"), 0.04)
	b.box(Vector3i(-11, 12, -7), Vector3i(11, 13, 7), Color("a8573a"), 0.02)
	b.box(Vector3i(-9, 12, -5), Vector3i(9, 13, 5), Color("6b4a32"), 0.05)
	var flowers: Array[Color] = [Color("e8645a"), Color("ffcf3d"), Color("f2f1ec"), Color("e27a9a")]
	for i: int in 14:
		var x: int = -8 + (i * 7) % 17
		var z: int = -4 + (i * 5) % 9
		var h: int = 15 + (i * 3) % 7
		b.box(Vector3i(x, 13, z), Vector3i(x + 1, h, z + 1), LEAF_DARK, 0.04)
		b.box(Vector3i(x - 1, h, z - 1), Vector3i(x + 2, h + 2, z + 2), flowers[i % flowers.size()], 0.05)
	return b


func _hydrant() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 371
	_ellipse(b, 0.0, 0.0, 5.0, 5.0, 0, 3, Color("a8302b"), 0.02)
	_ellipse(b, 0.0, 0.0, 3.6, 3.6, 3, 20, Color("d8443a"), 0.03)
	_ellipse(b, 0.0, 0.0, 4.2, 4.2, 20, 23, Color("a8302b"), 0.02)
	b.box(Vector3i(-1, 23, -1), Vector3i(1, 25, 1), METAL_LIGHT, 0.0)
	b.box(Vector3i(-6, 12, -1), Vector3i(6, 15, 1), Color("d8443a"), 0.02)
	return b


## Gato naranja sentado mirando a cámara.
func _cat() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 381
	_ellipse(b, 0.0, 0.0, 4.5, 4.0, 0, 6, CAT, 0.04) # Cuerpo.
	_ellipse(b, 0.0, 0.5, 3.6, 3.0, 6, 10, CAT, 0.04)
	b.box(Vector3i(-3, 10, -2), Vector3i(3, 15, 3), CAT, 0.04) # Cabeza.
	b.box(Vector3i(-3, 15, -1), Vector3i(-1, 17, 1), CAT_DARK, 0.0) # Orejas.
	b.box(Vector3i(1, 15, -1), Vector3i(3, 17, 1), CAT_DARK, 0.0)
	b.set_voxel(Vector3i(-2, 13, 3), INK, 0.0) # Ojos.
	b.set_voxel(Vector3i(1, 13, 3), INK, 0.0)
	b.set_voxel(Vector3i(0, 12, 3), Color("e27a9a"), 0.0)
	b.box(Vector3i(-2, 0, 3), Vector3i(-1, 2, 5), WHITE, 0.0) # Patitas.
	b.box(Vector3i(1, 0, 3), Vector3i(2, 2, 5), WHITE, 0.0)
	for i: int in 7: # Cola enroscada.
		b.set_voxel(Vector3i(4 + mini(i, 2), 0 + i / 2, -2 + i), CAT_DARK, 0.03)
	for y: int in [3, 6]: # Rayas.
		b.box(Vector3i(-4, y, -1), Vector3i(-3, y + 1, 2), CAT_DARK, 0.0)
		b.box(Vector3i(3, y, -1), Vector3i(4, y + 1, 2), CAT_DARK, 0.0)
	return b


## Escalón de entrada con felpudo. Huella x [-24, 24), z [0, 20) desde la fachada.
func _doorstep() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 391
	b.box(Vector3i(-24, 0, 0), Vector3i(24, 5, 20), Color("c9c3b4"), 0.03)
	b.box(Vector3i(-24, 4, 18), Vector3i(24, 5, 20), Color("e2ddd0"), 0.02)
	for x: int in range(-12, 12):
		for z: int in range(4, 15):
			var border: bool = x <= -11 or x >= 10 or z <= 4 or z >= 14
			b.set_voxel(Vector3i(x, 5, z), Color("8a5a3c") if border else Color("b5822e"), 0.06)
	return b


# --------------------------------------------------------------- Texturas

func _noise(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFF) / 255.0


func _rect(img: Image, r: Rect2i, c: Color) -> void:
	img.fill_rect(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())), c)


func _frame(img: Image, r: Rect2i, c: Color, t: int = 1) -> void:
	_rect(img, Rect2i(r.position.x, r.position.y, r.size.x, t), c)
	_rect(img, Rect2i(r.position.x, r.end.y - t, r.size.x, t), c)
	_rect(img, Rect2i(r.position.x, r.position.y, t, r.size.y), c)
	_rect(img, Rect2i(r.end.x - t, r.position.y, t, r.size.y), c)


## Acera: losetas grises de 16 px con junta, bisel, desconchones y tono distinto por loseta (32 x 32).
func _sidewalk() -> Image:
	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 32:
			var tile: int = (x / 16) + (y / 16) * 2
			var base: Color = [Color("bdb8ae"), Color("b0aba1"), Color("b6b1a7"), Color("a9a49a")][tile]
			var lx: int = x % 16
			var ly: int = y % 16
			var c: Color = base
			if lx == 0 or ly == 0:
				c = Color("857f75") # Junta.
			elif lx == 1 or ly == 1:
				c = base.lightened(0.09) # Bisel iluminado.
			elif lx == 15 or ly == 15:
				c = base.darkened(0.07)
			elif lx % 4 == 2 and ly % 4 == 2 and (lx < 6 or lx > 10):
				c = base.darkened(0.08) # Botones antideslizantes.
			var n: float = _noise(x, y)
			if n > 0.965 and lx > 1 and ly > 1:
				c = base.darkened(0.16) # Desconchón.
			elif n < 0.03 and lx > 1 and ly > 1:
				c = base.lightened(0.1) # Grano claro.
			img.set_pixel(x, y, c.darkened((_noise(x + 9, y + 4) - 0.5) * 0.07))
	return img


## Asfalto: gris azulado con áridos de varios tamaños, manchas suaves y alguna piedra clara (32 x 32, repetible).
func _asphalt() -> Image:
	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 32:
			var blotch: float = sin(float(x) * TAU / 32.0 * 2.0 + 1.3) * sin(float(y) * TAU / 32.0 * 3.0) * 0.5 + 0.5
			var n: float = _noise(x * 3, y * 7)
			var c: Color = Color("6c7080").lightened((n - 0.5) * 0.16).darkened(blotch * 0.08)
			if n > 0.95:
				c = Color("9a9eab") # Árido claro.
			elif n < 0.04:
				c = Color("353841") # Hueco oscuro.
			elif _noise(x + 50, y + 21) > 0.985:
				c = Color("6d6254") # Piedrecita cálida.
			img.set_pixel(x, y, c)
	return img


## Base común de una fachada: pared con ruido, zócalo, cornisa y tejado.
func _facade_base(w: int, h: int, wall: Color, roof: Color) -> Image:
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			img.set_pixel(x, y, wall.darkened((_noise(x, y) - 0.5) * 0.07))
	# Tejado de tejas (arriba).
	for y: int in 12:
		for x: int in w:
			var c: Color = roof.darkened(0.12) if (x + (y / 3) * 3) % 6 == 0 else roof
			if y % 3 == 2:
				c = roof.darkened(0.25)
			img.set_pixel(x, y, c.darkened((_noise(x * 5, y) - 0.5) * 0.08))
	_rect(img, Rect2i(0, 12, w, 2), INK) # Sombra del alero.
	_rect(img, Rect2i(0, 14, w, 2), wall.lightened(0.18)) # Cornisa.
	_rect(img, Rect2i(0, h - 8, w, 8), Color("8f8a80")) # Zócalo de piedra.
	_rect(img, Rect2i(0, h - 8, w, 1), Color("b9b4aa"))
	_rect(img, Rect2i(0, 0, 1, h), wall.darkened(0.25)) # Juntas con las casas vecinas.
	_rect(img, Rect2i(w - 1, 0, 1, h), wall.darkened(0.25))
	return img


## Ventana con marco, cristal que refleja el cielo, cruceta y alféizar.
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
				c = Color("eaf7fd") # Reflejo.
			img.set_pixel(x, y, c)
	_rect(img, Rect2i(r.position.x + r.size.x / 2 - 1, r.position.y, 2, r.size.y), frame)
	_rect(img, Rect2i(r.position.x, r.position.y + r.size.y / 2 - 1, r.size.x, 2), frame)
	_rect(img, Rect2i(r.position.x - 2, r.end.y, r.size.x + 4, 2), Color("d8d2c4")) # Alféizar.
	_rect(img, Rect2i(r.position.x - 2, r.end.y + 2, r.size.x + 4, 1), INK)
	if flowers:
		_rect(img, Rect2i(r.position.x - 1, r.end.y - 4, r.size.x + 2, 4), Color("8a5a3c"))
		var cols: Array[Color] = [Color("e8645a"), Color("ffcf3d"), Color("e27a9a"), Color("f2f1ec")]
		for x: int in range(r.position.x, r.end.x, 2):
			img.set_pixel(x, r.end.y - 6, LEAF_DARK)
			img.set_pixel(x, r.end.y - 5, LEAF)
			img.set_pixel(x + 1, r.end.y - 6, cols[(x / 2) % cols.size()])


## Puerta con marco, cuarterones, pomo y montante de cristal.
func _door(img: Image, r: Rect2i, color: Color) -> void:
	_rect(img, r.grow(3), Color("e8e2d2"))
	_rect(img, r.grow(1), INK)
	_rect(img, r, color)
	for i: int in 2:
		var panel: Rect2i = Rect2i(r.position.x + 3, r.position.y + 12 + i * ((r.size.y - 16) / 2), r.size.x - 6, (r.size.y - 22) / 2)
		_frame(img, panel, color.darkened(0.22))
		_rect(img, Rect2i(panel.position.x + 1, panel.position.y + 1, panel.size.x - 2, 1), color.lightened(0.2))
	_rect(img, Rect2i(r.position.x + 2, r.position.y + 2, r.size.x - 4, 7), Color("bfe1f2")) # Montante.
	_rect(img, Rect2i(r.position.x + r.size.x / 2, r.position.y + 2, 1, 7), color.darkened(0.2))
	_rect(img, Rect2i(r.end.x - 5, r.position.y + r.size.y / 2, 2, 2), Color("d8b34a")) # Pomo.


## Casa de Evan: blanca, puerta amarilla en el centro, macetas, aplique y número.
func _facade_home() -> Image:
	var w: int = 162
	var h: int = 170
	var img: Image = _facade_base(w, h, Color("efe8da"), Color("c4573f"))
	var door: Rect2i = Rect2i(w / 2 - 12, h - 8 - 54, 24, 54)
	_door(img, door, Color("e8b830"))
	# Número 7 y aplique.
	_rect(img, Rect2i(door.end.x + 6, door.position.y + 6, 7, 9), Color("2f6fc4"))
	_rect(img, Rect2i(door.end.x + 8, door.position.y + 8, 3, 1), WHITE)
	_rect(img, Rect2i(door.end.x + 10, door.position.y + 9, 1, 4), WHITE)
	_rect(img, Rect2i(door.position.x - 10, door.position.y + 4, 4, 6), INK)
	_rect(img, Rect2i(door.position.x - 9, door.position.y + 5, 2, 4), Color("fff3c4"))
	# Buzón.
	_rect(img, Rect2i(door.end.x + 5, door.position.y + 24, 10, 7), Color("3a3d48"))
	_rect(img, Rect2i(door.end.x + 7, door.position.y + 26, 6, 1), Color("8d93a3"))
	# Planta baja: dos ventanas con flores. Planta alta: tres con contraventanas verdes.
	var shut: Color = Color("4f8a5a")
	_window(img, Rect2i(18, h - 8 - 46, 26, 28), WHITE, Color(0, 0, 0, 0), true)
	_window(img, Rect2i(w - 44, h - 8 - 46, 26, 28), WHITE, Color(0, 0, 0, 0), true)
	_rect(img, Rect2i(0, h / 2 - 4, w, 3), Color("d8cfbd")) # Imposta entre plantas.
	for i: int in 3:
		_window(img, Rect2i(24 + i * 46, 32, 22, 30), WHITE, shut)
	# Ropa tendida en la ventana central.
	_rect(img, Rect2i(68, 66, 28, 1), INK)
	for p: Vector2i in [Vector2i(70, 67), Vector2i(78, 67), Vector2i(87, 67)]:
		_rect(img, Rect2i(p.x, p.y, 6, 8), [Color("e8645a"), Color("3f6fc4"), Color("ffcf3d")][(p.x / 8) % 3])
	return img


## Panadería: ladrillo, toldo a rayas y escaparate con panes.
func _facade_bakery() -> Image:
	var w: int = 162
	var h: int = 170
	var img: Image = _facade_base(w, h, Color("e7d7c0"), Color("8a5a3c"))
	# Planta baja en madera con escaparate.
	_rect(img, Rect2i(8, h - 8 - 60, w - 16, 60), Color("7a4c32"))
	var shop: Rect2i = Rect2i(14, h - 8 - 44, 92, 38)
	_rect(img, shop.grow(1), INK)
	for y: int in range(shop.position.y, shop.end.y):
		for x: int in range(shop.position.x, shop.end.x):
			img.set_pixel(x, y, Color("f6e0b0").lerp(Color("d9a441"), float(y - shop.position.y) / 38.0))
	for i: int in 6: # Panes en el escaparate.
		var px: int = shop.position.x + 6 + i * 14
		_rect(img, Rect2i(px, shop.end.y - 10, 10, 5), Color("c4823a"))
		_rect(img, Rect2i(px + 1, shop.end.y - 11, 8, 1), Color("e0a85a"))
		_rect(img, Rect2i(px + 3, shop.end.y - 9, 1, 3), Color("8a5a2a"))
	_rect(img, Rect2i(shop.position.x, shop.end.y - 4, shop.size.x, 4), Color("8a5a3c")) # Mostrador.
	_door(img, Rect2i(118, h - 8 - 48, 22, 48), Color("4f7f8f"))
	# Toldo a rayas.
	for x: int in range(8, w - 8):
		for y: int in range(h - 8 - 72, h - 8 - 60):
			var stripe: bool = ((x - 8) / 8) % 2 == 0
			img.set_pixel(x, y, Color("e8453c") if stripe else Color("f6f2e6"))
		if ((x - 8) / 4) % 2 == 0:
			img.set_pixel(x, h - 8 - 60, Color("e8453c") if ((x - 8) / 8) % 2 == 0 else Color("f6f2e6"))
	_rect(img, Rect2i(8, h - 8 - 59, w - 16, 1), INK)
	# Cartel con una barra de pan.
	_rect(img, Rect2i(46, h - 8 - 86, 70, 12), Color("2b2d42"))
	_rect(img, Rect2i(62, h - 8 - 82, 38, 5), Color("e0a85a"))
	for x: int in range(66, 98, 6):
		_rect(img, Rect2i(x, h - 8 - 81, 2, 3), Color("b5822e"))
	_rect(img, Rect2i(0, h / 2 - 4, w, 3), Color("cbb79c"))
	for i: int in 3:
		_window(img, Rect2i(24 + i * 46, 32, 22, 30), Color("f6f2e6"), Color("8a5a3c"))
	return img


## Bloque de pisos con balcones (color de pared y de balcón configurables).
func _facade_flats(wall: Color, accent: Color, seed_shift: int) -> Image:
	var w: int = 162
	var h: int = 170
	var img: Image = _facade_base(w, h, wall, Color("6f6a64"))
	_rect(img, Rect2i(0, h / 2 - 4, w, 3), wall.lightened(0.15))
	for i: int in 3:
		var x: int = 18 + i * 48
		_window(img, Rect2i(x, 30, 24, 34), WHITE)
		# Balcón con barandilla.
		_rect(img, Rect2i(x - 4, 64, 32, 2), accent.darkened(0.3))
		for bx: int in range(x - 4, x + 28, 3):
			_rect(img, Rect2i(bx, 54, 1, 10), accent.darkened(0.3))
		_rect(img, Rect2i(x - 4, 53, 32, 1), accent.darkened(0.3))
		if (i + seed_shift) % 2 == 0: # Maceta en el balcón.
			_rect(img, Rect2i(x + 2, 58, 6, 5), Color("c06a48"))
			_rect(img, Rect2i(x + 1, 54, 8, 4), LEAF)
	# Portal y dos ventanas abajo.
	_door(img, Rect2i(w / 2 - 14, h - 8 - 56, 28, 56), Color("6b4a32"))
	_window(img, Rect2i(16, h - 8 - 46, 28, 28), WHITE)
	_window(img, Rect2i(w - 44, h - 8 - 46, 28, 28), WHITE)
	_rect(img, Rect2i(w / 2 + 18, h - 8 - 40, 8, 12), Color("8d93a3")) # Telefonillo / buzones.
	for y: int in range(h - 8 - 38, h - 8 - 30, 2):
		_rect(img, Rect2i(w / 2 + 19, y, 6, 1), INK)
	return img


## Fachada de ladrillo visto con persianas medio bajadas.
func _facade_brick() -> Image:
	var w: int = 162
	var h: int = 170
	var img: Image = _facade_base(w, h, Color("b5654a"), Color("5a4a44"))
	for y: int in range(16, h - 8):
		for x: int in w:
			var row: int = y / 4
			var off: int = 4 if row % 2 == 0 else 0
			if y % 4 == 0 or (x + off) % 8 == 0:
				img.set_pixel(x, y, Color("d8c8b0").darkened(_noise(x, y) * 0.1))
	for i: int in 3:
		var r: Rect2i = Rect2i(22 + i * 46, 32, 24, 30)
		_window(img, r, WHITE)
		_rect(img, Rect2i(r.position.x, r.position.y, r.size.x, 12 + i * 4), Color("d8d2c4")) # Persiana.
		for y: int in range(r.position.y + 1, r.position.y + 12 + i * 4, 2):
			_rect(img, Rect2i(r.position.x, y, r.size.x, 1), Color("b9b4aa"))
	_window(img, Rect2i(22, h - 8 - 46, 26, 28), WHITE)
	_window(img, Rect2i(w - 48, h - 8 - 46, 26, 28), WHITE)
	_door(img, Rect2i(w / 2 - 12, h - 8 - 52, 24, 52), Color("3a3d48"))
	return img
