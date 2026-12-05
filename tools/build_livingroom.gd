extends SceneTree
## Genera el salón-cocina: muebles voxel en res://assets/models/props/livingroom/ y texturas
## (suelo de baldosa de cocina, ventana nocturna, foto familiar, calendario) en
## res://assets/textures/livingroom/.
## Uso: godot --headless --path . -s res://tools/build_livingroom.gd
## Vóxeles de 1/32 m. Frente de cada mueble hacia +z; origen en el suelo (o en la pared).

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const SHADE_MAT: String = "res://assets/materials/voxel/lamp_shade_outlined.tres"
const SCREEN_MAT: String = "res://assets/materials/voxel/screen_tv.tres"
const MODEL_DIR: String = "res://assets/models/props/livingroom/"
const TEX_DIR: String = "res://assets/textures/livingroom/"

const WOOD: Color = Color("a8744e")
const WOOD_DARK: Color = Color("7a4c32")
const WOOD_LIGHT: Color = Color("c99a6a")
const SOFA: Color = Color("4f7f8f")
const SOFA_DARK: Color = Color("3b6473")
const BLANKET: Color = Color("d9a441")
const BLANKET_DARK: Color = Color("b5822e")
const ARMCHAIR: Color = Color("8a5a3c")
const ARMCHAIR_DARK: Color = Color("6b432c")
const DOILY: Color = Color("f2ead8")
const PLASTIC_DARK: Color = Color("24262e")
const PLASTIC: Color = Color("3a3d48")
const METAL: Color = Color("c9ccd6")
const METAL_DARK: Color = Color("8d93a3")
const WHITE: Color = Color("eeece4")
const WHITE_SHADE: Color = Color("d2d4d6")
const COUNTER_TOP: Color = Color("d8d2c4")
const CABINET: Color = Color("6f9a7c")
const CABINET_DARK: Color = Color("587d63")
const TILE: Color = Color("e9e4d6")
const POT: Color = Color("c4452f")
const LIGHT: Color = Color("f6e0b0")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MODEL_DIR)
	DirAccess.make_dir_recursive_absolute(TEX_DIR)
	var voxel: Material = load(VOXEL_MAT)
	var shade: Material = load(SHADE_MAT)
	var screen: Material = load(SCREEN_MAT)

	_save(_sofa().build(voxel), "sofa.res")
	_save(_coffee_table().build(voxel), "coffee_table.res")
	var tv: ArrayMesh = _tv_unit().build(voxel)
	_tv_screen().build_into(tv, screen)
	_save(tv, "tv_unit.res")
	_save(_armchair().build(voxel), "armchair.res")
	_save(_counter().build(voxel), "kitchen_counter.res")
	var upper: ArrayMesh = _upper_cabinets().build(voxel)
	_under_light().build_into(upper, shade)
	_save(upper, "kitchen_upper.res")
	_save(_fridge().build(voxel), "fridge.res")
	_save(_dining_table().build(voxel), "dining_table.res")
	var pendant: ArrayMesh = _pendant().build(voxel)
	_pendant_bulb().build_into(pendant, shade)
	_save(pendant, "pendant_lamp.res")

	_save_png(_kitchen_tiles(), "kitchen_tiles.png")
	_save_png(_night_window(), "night_window.png")
	_save_png(_family_photo(), "family_photo.png")
	_save_png(_calendar(), "calendar.png")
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


func _erase_ellipse(b: VoxelBuilder, cx: float, cz: float, rx: float, rz: float, y0: int, y1: int) -> void:
	for x: int in range(floori(cx - rx), ceili(cx + rx) + 1):
		for z: int in range(floori(cz - rz), ceili(cz + rz) + 1):
			var dx: float = (float(x) + 0.5 - cx) / rx
			var dz: float = (float(z) + 0.5 - cz) / rz
			if dx * dx + dz * dz <= 1.0:
				b.erase_box(Vector3i(x, y0, z), Vector3i(x + 1, y1, z + 1))


func _legs(b: VoxelBuilder, x0: int, x1: int, z0: int, z1: int, h: int, color: Color, t: int = 2) -> void:
	for p: Vector2i in [Vector2i(x0, z0), Vector2i(x1 - t, z0), Vector2i(x0, z1 - t), Vector2i(x1 - t, z1 - t)]:
		b.box(Vector3i(p.x, 0, p.y), Vector3i(p.x + t, h, p.y + t), color, 0.02)


# --------------------------------------------------------------- Salón

## Sofá de tres plazas con cojines y una manta hecha un nudo sobre el respaldo.
## Huella x [-32, 32), z [-14, 13). Asiento a 14 (0,44 m), respaldo hasta 26.
func _sofa() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 201
	_legs(b, -30, 30, -12, 11, 3, WOOD_DARK)
	b.box(Vector3i(-32, 3, -14), Vector3i(32, 10, 13), SOFA_DARK, 0.03) # Base.
	for i: int in 3: # Cojines de asiento.
		var x0: int = -26 + i * 18
		b.box(Vector3i(x0, 10, -8), Vector3i(x0 + 17, 14, 12), SOFA, 0.04)
		b.box(Vector3i(x0, 13, 11), Vector3i(x0 + 17, 14, 12), SOFA.lightened(0.08), 0.02)
	b.box(Vector3i(-32, 10, -14), Vector3i(32, 26, -8), SOFA_DARK, 0.03) # Respaldo.
	for i: int in 3:
		var x0: int = -26 + i * 18
		b.box(Vector3i(x0, 14, -8), Vector3i(x0 + 17, 25, -5), SOFA, 0.04) # Cojines de respaldo.
	for ax: int in [-32, 26]: # Brazos.
		b.box(Vector3i(ax, 10, -14), Vector3i(ax + 6, 19, 13), SOFA_DARK, 0.03)
		b.box(Vector3i(ax, 19, -13), Vector3i(ax + 6, 20, 12), SOFA, 0.02)
	# Cojín suelto (mostaza) en la esquina.
	b.box(Vector3i(-25, 14, -6), Vector3i(-16, 22, -3), BLANKET, 0.04)
	# Manta: cae por el respaldo (lado -z, el que se ve si el sofá mira hacia la tele) hecha un nudo.
	for x: int in range(-4, 18):
		var drop: int = 14 + int(absf(float(x - 7)) * 0.6) # Cae más por el centro.
		for y: int in range(drop, 27):
			var stripe: bool = (x + 40) % 5 == 0
			b.set_voxel(Vector3i(x, y, -15), BLANKET_DARK if stripe else BLANKET, 0.05)
		b.set_voxel(Vector3i(x, 26, -14), BLANKET, 0.04)
		b.set_voxel(Vector3i(x, 26, -13), BLANKET_DARK, 0.04)
	b.box(Vector3i(4, 25, -16), Vector3i(10, 29, -12), BLANKET.lightened(0.05), 0.06) # El nudo.
	return b


## Mesa baja con mando, taza y bol de palomitas. Huella x [-16, 16), z [-8, 8). Alto 13.
func _coffee_table() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 211
	_legs(b, -15, 15, -7, 7, 11, WOOD_DARK)
	b.box(Vector3i(-13, 3, -5), Vector3i(13, 4, 5), WOOD_DARK, 0.03) # Balda inferior.
	b.box(Vector3i(-10, 4, -4), Vector3i(-2, 6, 3), Color("c4452f"), 0.04) # Revistas.
	b.box(Vector3i(-9, 6, -4), Vector3i(-1, 7, 3), Color("3f6fc4"), 0.04)
	b.wood_box(Vector3i(-16, 11, -8), Vector3i(16, 13, 8), WOOD, 0)
	# Mando a distancia.
	b.box(Vector3i(-12, 13, 0), Vector3i(-10, 14, 6), PLASTIC_DARK, 0.0)
	b.set_voxel(Vector3i(-11, 14, 4), Color("e8645a"), 0.0)
	# Taza con asa.
	b.box(Vector3i(5, 13, -4), Vector3i(8, 17, -1), WHITE, 0.02)
	b.set_voxel(Vector3i(6, 16, -3), Color("6b4a32"), 0.0)
	b.box(Vector3i(8, 14, -3), Vector3i(9, 16, -2), WHITE, 0.0)
	# Bol de palomitas.
	_ellipse(b, 0.0, 1.0, 4.5, 4.0, 13, 16, Color("e8645a"))
	_erase_ellipse(b, 0.0, 1.0, 3.5, 3.0, 15, 16)
	for p: Vector3i in [Vector3i(-2, 16, 0), Vector3i(0, 16, 2), Vector3i(1, 16, -1), Vector3i(-1, 17, 1), Vector3i(2, 16, 1), Vector3i(0, 17, 0), Vector3i(-3, 16, 2)]:
		b.set_voxel(p, Color("fff3c4"), 0.08)
	b.set_voxel(Vector3i(9, 13, 4), Color("fff3c4"), 0.0) # Palomita caída.
	return b


const TV_X0: int = -20
const TV_X1: int = 20
const TV_Y0: int = 21
const TV_Y1: int = 43

## Mueble bajo de TV con tele grande encima (pantalla aparte). Origen en la pared; huella x [-26, 26), z [0, 16).
func _tv_unit() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 221
	b.box(Vector3i(-25, 0, 1), Vector3i(25, 2, 13), WOOD_DARK, 0.02) # Zócalo.
	b.wood_box(Vector3i(-26, 2, 0), Vector3i(26, 16, 14), WOOD, 0)
	# Huecos abiertos con un aparato y libros.
	b.erase_box(Vector3i(-23, 4, 4), Vector3i(-3, 14, 14))
	b.box(Vector3i(-23, 4, 3), Vector3i(-3, 14, 4), WOOD_DARK, 0.02)
	b.box(Vector3i(-21, 4, 5), Vector3i(-9, 7, 12), PLASTIC, 0.02) # Reproductor.
	b.set_voxel(Vector3i(-19, 5, 12), Color("7fe07f"), 0.0)
	b.set_voxel(Vector3i(-12, 5, 12), PLASTIC_DARK, 0.0)
	for i: int in 4:
		b.box(Vector3i(-8 + i * 1, 4, 6), Vector3i(-7 + i * 1, 11 - i % 2, 12), [Color("c4452f"), Color("3f6fc4"), Color("d9a441"), Color("4f9a5a")][i], 0.03)
	# Puertas a la derecha.
	for dx: int in [1, 13]:
		b.wood_box(Vector3i(dx, 4, 14), Vector3i(dx + 11, 14, 15), WOOD_LIGHT, 0, 0.05)
		b.box(Vector3i(dx + 5, 8, 15), Vector3i(dx + 6, 10, 16), METAL, 0.0)
	# Tele plana: pie y marco.
	b.box(Vector3i(-6, 16, 3), Vector3i(6, 17, 9), PLASTIC_DARK, 0.0)
	b.box(Vector3i(-2, 17, 4), Vector3i(2, 21, 6), PLASTIC_DARK, 0.0)
	b.box(Vector3i(TV_X0 - 1, TV_Y0 - 1, 4), Vector3i(TV_X1 + 1, TV_Y1 + 1, 6), PLASTIC_DARK, 0.01)
	b.set_voxel(Vector3i(TV_X1 - 2, TV_Y0 - 1, 6), Color("e8645a"), 0.0) # Piloto.
	# Planta pequeña y foto enmarcada encima del mueble.
	b.box(Vector3i(17, 16, 4), Vector3i(21, 20, 8), Color("c06a48"), 0.04)
	for p: Vector3i in [Vector3i(18, 21, 5), Vector3i(20, 22, 6), Vector3i(19, 23, 5), Vector3i(17, 22, 6), Vector3i(19, 24, 6)]:
		b.box(p, p + Vector3i(1, 2, 1), Color("4f9a5a"), 0.08)
	b.box(Vector3i(-25, 16, 5), Vector3i(-21, 21, 6), WOOD_DARK, 0.0)
	b.box(Vector3i(-24, 17, 6), Vector3i(-22, 20, 7), Color("e8c9a0"), 0.0)
	return b


## Pantalla: telediario (presentador, logo y rótulo rojo inferior).
func _tv_screen() -> VoxelBuilder:
	var s: VoxelBuilder = VoxelBuilder.new()
	s.seed_value = 223
	for x: int in range(TV_X0, TV_X1):
		for y: int in range(TV_Y0, TV_Y1):
			var u: int = x - TV_X0 # 0..39
			var v: int = TV_Y1 - 1 - y # 0..21 (arriba → abajo)
			var col: Color = Color("1d3f7a").lerp(Color("2a5aa8"), float(u) / 39.0)
			if (u + v) % 7 == 0 and v < 14:
				col = col.lightened(0.08) # Fondo de estudio.
			# Logo del canal arriba a la izquierda.
			if v >= 1 and v <= 3 and u >= 1 and u <= 5:
				col = Color("ffffff") if v == 2 else Color("e8645a")
			# Recuadro con imagen a la derecha.
			if u >= 25 and u <= 36 and v >= 3 and v <= 11:
				col = Color("9fc4d6") if v < 8 else Color("4f9a5a")
				if u >= 29 and u <= 32 and v >= 5 and v <= 8:
					col = Color("f2f1ec") # Edificio.
			# Presentador.
			if u >= 9 and u <= 17 and v >= 10 and v <= 17:
				col = Color("2b2d42") # Traje.
				if u == 13 and v >= 10 and v <= 13:
					col = Color("e8645a") # Corbata.
			if u >= 11 and u <= 15 and v >= 4 and v <= 9:
				col = Color("e8b58f") # Cara.
				if v <= 5:
					col = Color("4a3426") # Pelo.
			# Mesa del plató.
			if v >= 15 and v <= 17 and u >= 4 and u <= 22:
				col = Color("cfd8ff")
			# Rótulo inferior.
			if v >= 18:
				col = Color("c4302b") if v <= 19 else Color("f2f1ec")
				if v >= 20 and u % 3 == 1 and u > 2 and u < 36:
					col = Color("2b2d42")
				if v <= 19 and u >= 2 and u <= 10:
					col = Color("ffd166")
			s.set_voxel(Vector3i(x, y, 6), col, 0.0)
	return s


## Butaca vieja de orejas con tapete de ganchillo. Huella x [-14, 14), z [-13, 12).
func _armchair() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 231
	_legs(b, -13, 13, -12, 11, 4, WOOD_DARK)
	b.box(Vector3i(-14, 4, -13), Vector3i(14, 11, 12), ARMCHAIR_DARK, 0.03)
	b.box(Vector3i(-9, 11, -8), Vector3i(9, 14, 11), ARMCHAIR, 0.04) # Cojín.
	b.box(Vector3i(-14, 11, -13), Vector3i(14, 36, -8), ARMCHAIR_DARK, 0.03) # Respaldo.
	b.box(Vector3i(-9, 14, -8), Vector3i(9, 33, -6), ARMCHAIR, 0.04)
	for ax: int in [-14, 9]: # Brazos.
		b.box(Vector3i(ax, 11, -13), Vector3i(ax + 5, 20, 12), ARMCHAIR_DARK, 0.03)
		b.box(Vector3i(ax, 20, -12), Vector3i(ax + 5, 21, 11), ARMCHAIR, 0.02)
	for ox: int in [-14, 11]: # Orejas.
		b.box(Vector3i(ox, 28, -13), Vector3i(ox + 3, 36, -5), ARMCHAIR_DARK, 0.03)
	# Tapete de ganchillo sobre el respaldo.
	for x: int in range(-6, 6):
		for y: int in range(28, 37):
			if (x + y) % 3 != 0:
				b.set_voxel(Vector3i(x, y, -6 if y < 36 else -7), DOILY, 0.03)
	return b


# --------------------------------------------------------------- Cocina

## Encimera de 3,2 m pegada a la pared: fregadero (izquierda) y fogones (derecha), cajones,
## platos, cazuela y tetera. Origen en la pared; huella x [-51, 51), z [0, 19).
func _counter() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 241
	b.box(Vector3i(-51, 0, 1), Vector3i(51, 3, 17), PLASTIC_DARK, 0.02) # Zócalo.
	b.box(Vector3i(-51, 3, 0), Vector3i(51, 28, 18), CABINET_DARK, 0.02)
	# Frentes: cajones y puertas.
	var x: int = -50
	var widths: Array[int] = [16, 16, 18, 16, 16, 16]
	for i: int in widths.size():
		var w: int = widths[i]
		if i == 3: # Horno bajo los fogones.
			b.box(Vector3i(x, 5, 18), Vector3i(x + w - 1, 26, 19), PLASTIC_DARK, 0.01)
			b.box(Vector3i(x + 2, 8, 19), Vector3i(x + w - 3, 20, 19 + 1), Color("4a3c34"), 0.0)
			b.box(Vector3i(x + 2, 22, 19), Vector3i(x + w - 3, 23, 20), METAL, 0.0)
		else:
			b.box(Vector3i(x, 5, 18), Vector3i(x + w - 1, 20, 19), CABINET, 0.02)
			b.box(Vector3i(x, 21, 18), Vector3i(x + w - 1, 27, 19), CABINET, 0.02)
			b.box(Vector3i(x + w / 2 - 2, 24, 19), Vector3i(x + w / 2 + 2, 25, 20), METAL, 0.0)
			b.box(Vector3i(x + w - 4, 12, 19), Vector3i(x + w - 3, 16, 20), METAL, 0.0)
		x += w + 1
	# Encimera.
	b.box(Vector3i(-51, 28, 0), Vector3i(51, 29, 19), COUNTER_TOP, 0.02)
	# Fregadero con grifo y platos apilados.
	b.erase_box(Vector3i(-40, 27, 4), Vector3i(-22, 29, 15))
	b.box(Vector3i(-40, 26, 4), Vector3i(-22, 27, 15), METAL_DARK, 0.02)
	b.box(Vector3i(-32, 29, 1), Vector3i(-30, 36, 3), METAL, 0.0)
	b.box(Vector3i(-32, 34, 3), Vector3i(-30, 36, 8), METAL, 0.0)
	for i: int in 4:
		b.box(Vector3i(-38 + i, 27 + i, 6), Vector3i(-28 - i, 28 + i, 13), WHITE if i % 2 == 0 else WHITE_SHADE, 0.02)
	b.box(Vector3i(-26, 27, 7), Vector3i(-23, 31, 10), Color("9fc4d6"), 0.04) # Vaso.
	# Escurreplatos.
	b.box(Vector3i(-48, 29, 4), Vector3i(-42, 30, 14), METAL_DARK, 0.0)
	for i: int in 4:
		b.box(Vector3i(-47 + i, 30, 5), Vector3i(-46 + i, 37, 13), WHITE, 0.02)
	# Fogones con cazuela de lentejas y tetera.
	b.box(Vector3i(1, 29, 2), Vector3i(29, 30, 17), PLASTIC_DARK, 0.01)
	for c: Vector2i in [Vector2i(7, 6), Vector2i(22, 6), Vector2i(7, 13), Vector2i(22, 13)]:
		_ellipse(b, float(c.x), float(c.y), 3.0, 3.0, 30, 31, PLASTIC, 0.0)
	_ellipse(b, 7.0, 9.5, 6.0, 6.0, 30, 38, POT)
	_ellipse(b, 7.0, 9.5, 6.5, 6.5, 38, 39, POT.darkened(0.2))
	b.box(Vector3i(6, 39, 9), Vector3i(8, 40, 10), PLASTIC_DARK, 0.0)
	b.box(Vector3i(-1, 35, 8), Vector3i(1, 36, 11), PLASTIC_DARK, 0.0) # Asa.
	_ellipse(b, 22.0, 9.0, 4.0, 4.0, 30, 37, METAL)
	b.box(Vector3i(21, 37, 8), Vector3i(23, 38, 10), PLASTIC_DARK, 0.0)
	b.box(Vector3i(26, 33, 8), Vector3i(29, 34, 10), METAL, 0.0) # Pitorro.
	# Botes, tabla de cortar y paño.
	for i: int in 3:
		b.box(Vector3i(33 + i * 5, 29, 2), Vector3i(37 + i * 5, 36 - i, 6), [Color("f2f1ec"), Color("d9a441"), Color("c4452f")][i], 0.03)
		b.box(Vector3i(33 + i * 5, 36 - i, 2), Vector3i(37 + i * 5, 37 - i, 6), WOOD_DARK, 0.0)
	b.wood_box(Vector3i(34, 29, 9), Vector3i(48, 30, 16), WOOD_LIGHT, 0, 0.05)
	b.box(Vector3i(-14, 20, 19), Vector3i(-9, 27, 20), Color("e8645a"), 0.03) # Paño colgado.
	return b


## Armarios altos con campana sobre los fogones. Origen en la pared, a la altura del borde inferior.
func _upper_cabinets() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 251
	# Armarios: x [-51, -1) y [31, 51); la campana ocupa los fogones.
	for seg: Vector2i in [Vector2i(-51, -1), Vector2i(31, 51)]:
		b.box(Vector3i(seg.x, 0, 0), Vector3i(seg.y, 22, 11), CABINET_DARK, 0.02)
		var x: int = seg.x + 1
		while x + 9 <= seg.y:
			b.box(Vector3i(x, 1, 11), Vector3i(x + 9, 21, 12), CABINET, 0.02)
			b.box(Vector3i(x + 4, 2, 12), Vector3i(x + 5, 5, 13), METAL, 0.0)
			x += 10
	# Campana.
	b.box(Vector3i(1, 4, 0), Vector3i(29, 7, 15), METAL_DARK, 0.02)
	b.box(Vector3i(6, 7, 0), Vector3i(24, 12, 11), METAL, 0.02)
	b.box(Vector3i(10, 12, 0), Vector3i(20, 30, 7), METAL, 0.02)
	b.box(Vector3i(3, 4, 14), Vector3i(27, 5, 15), PLASTIC_DARK, 0.0)
	return b


## Tira de luz bajo los armarios.
func _under_light() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 253
	b.box(Vector3i(-49, -1, 6), Vector3i(-3, 0, 9), LIGHT, 0.0)
	b.box(Vector3i(33, -1, 6), Vector3i(49, 0, 9), LIGHT, 0.0)
	b.box(Vector3i(5, 3, 9), Vector3i(25, 4, 12), LIGHT, 0.0)
	return b


## Nevera alta con el dibujo infantil, imanes y una lista. Huella x [-11, 11), z [0, 21) desde la pared.
func _fridge() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 261
	b.box(Vector3i(-11, 0, 0), Vector3i(11, 58, 20), WHITE, 0.015)
	b.box(Vector3i(-11, 0, 19), Vector3i(11, 2, 20), PLASTIC, 0.0)
	b.box(Vector3i(-10, 37, 20), Vector3i(10, 38, 21), WHITE_SHADE, 0.0) # Separación congelador.
	b.box(Vector3i(7, 26, 20), Vector3i(8, 35, 22), METAL_DARK, 0.0) # Tiradores.
	b.box(Vector3i(7, 40, 20), Vector3i(8, 46, 22), METAL_DARK, 0.0)
	# Dibujo infantil sujeto con imán (casa y sol).
	for x: int in range(-8, 1):
		for y: int in range(22, 33):
			var col: Color = Color("fbf7ea")
			if y == 23 and x > -8:
				col = Color("4f9a5a")
			if x >= -6 and x <= -2 and y >= 24 and y <= 27:
				col = Color("e8645a")
			if y == 28 and x >= -6 and x <= -2 or y == 29 and x >= -5 and x <= -3:
				col = Color("8a5a3c")
			if (x == -1 or x == 0) and (y == 30 or y == 31):
				col = Color("ffcf3d")
			b.set_voxel(Vector3i(x, y, 20), col, 0.0)
	b.set_voxel(Vector3i(-4, 33, 21), Color("3f6fc4"), 0.0)
	# Imanes sueltos y lista de la compra.
	for p: Vector3i in [Vector3i(-7, 48, 20), Vector3i(3, 52, 20), Vector3i(-2, 44, 20), Vector3i(4, 18, 20)]:
		b.set_voxel(p, [Color("e8645a"), Color("d9a441"), Color("4f9a5a"), Color("3f6fc4")][absi(p.x) % 4], 0.0)
	for x: int in range(-8, -2):
		for y: int in range(40, 47):
			b.set_voxel(Vector3i(x, y, 20), Color("f4efc8") if y % 2 == 0 else Color("a7b4c9"), 0.0)
	b.set_voxel(Vector3i(-5, 47, 21), Color("e8645a"), 0.0)
	# Cosas encima.
	b.box(Vector3i(-8, 58, 4), Vector3i(0, 62, 14), Color("c06a48"), 0.04) # Caja de galletas.
	b.box(Vector3i(3, 58, 6), Vector3i(8, 60, 12), Color("d9a441"), 0.04)
	return b


## Mesa de comedor con tres sillas (dos detrás, una en la cabecera izquierda).
## Mesa x [-19, 19), z [-13, 13); alto 24.
func _dining_table() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 271
	_legs(b, -18, 18, -12, 12, 22, WOOD_DARK)
	b.wood_box(Vector3i(-19, 22, -13), Vector3i(19, 24, 13), WOOD, 0)
	# Mantel de cuadros en el centro.
	for x: int in range(-12, 12):
		for z: int in range(-8, 8):
			var check: bool = (x / 2 + z / 2) % 2 == 0
			b.set_voxel(Vector3i(x, 24, z), Color("c4452f") if check else Color("f2ead8"), 0.02)
	# Frutero con naranjas y servilletero.
	_ellipse(b, 3.0, 0.0, 4.0, 4.0, 25, 27, WOOD_LIGHT)
	for p: Vector3i in [Vector3i(2, 27, -1), Vector3i(4, 27, 1), Vector3i(3, 28, 0), Vector3i(1, 27, 1)]:
		b.box(p, p + Vector3i(2, 2, 2), Color("ef8a3c"), 0.06)
	b.box(Vector3i(-7, 25, -2), Vector3i(-4, 29, 2), WHITE, 0.02)
	# Dos manteles individuales (solo se usan dos sitios).
	for px: int in [-10, 8]:
		b.box(Vector3i(px, 24, -11), Vector3i(px + 8, 25, -6), Color("6f9a7c"), 0.02)
	# Sillas.
	_chair(b, Vector3i(-9, 0, -22), 0) # Detrás, mirando a +z.
	_chair(b, Vector3i(9, 0, -22), 0)
	_chair(b, Vector3i(-28, 0, 0), 1) # Cabecera izquierda, mirando a +x.
	return b


## Silla simple; `dir` 0 = mira a +z (respaldo en -z), 1 = mira a +x (respaldo en -x).
func _chair(b: VoxelBuilder, c: Vector3i, dir: int) -> void:
	var r: int = 6
	_legs_at(b, c.x - r, c.x + r, c.z - r, c.z + r, 14)
	b.wood_box(Vector3i(c.x - r, 14, c.z - r), Vector3i(c.x + r, 16, c.z + r), WOOD_LIGHT, 0, 0.05)
	if dir == 0:
		b.box(Vector3i(c.x - r, 16, c.z - r), Vector3i(c.x - r + 2, 30, c.z - r + 2), WOOD_DARK, 0.02)
		b.box(Vector3i(c.x + r - 2, 16, c.z - r), Vector3i(c.x + r, 30, c.z - r + 2), WOOD_DARK, 0.02)
		b.box(Vector3i(c.x - r, 24, c.z - r), Vector3i(c.x + r, 30, c.z - r + 2), WOOD_LIGHT, 0.03)
	else:
		b.box(Vector3i(c.x - r, 16, c.z - r), Vector3i(c.x - r + 2, 30, c.z - r + 2), WOOD_DARK, 0.02)
		b.box(Vector3i(c.x - r, 16, c.z + r - 2), Vector3i(c.x - r + 2, 30, c.z + r), WOOD_DARK, 0.02)
		b.box(Vector3i(c.x - r, 24, c.z - r), Vector3i(c.x - r + 2, 30, c.z + r), WOOD_LIGHT, 0.03)


func _legs_at(b: VoxelBuilder, x0: int, x1: int, z0: int, z1: int, h: int) -> void:
	_legs(b, x0, x1, z0, z1, h, WOOD_DARK)


## Lámpara colgante sobre la mesa: cable hasta el techo y pantalla. Origen bajo la pantalla.
func _pendant() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 281
	b.box(Vector3i(0, 6, 0), Vector3i(1, 40, 1), PLASTIC_DARK, 0.0)
	for y: int in range(1, 6):
		var r: float = 1.6 + float(5 - y) * 0.7
		_ellipse(b, 0.5, 0.5, r, r, y, y + 1, Color("d9a441"))
	_erase_ellipse(b, 0.5, 0.5, 3.0, 3.0, 1, 2)
	return b


func _pendant_bulb() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 283
	_ellipse(b, 0.5, 0.5, 2.4, 2.4, 1, 2, LIGHT, 0.0)
	return b


# --------------------------------------------------------------- Texturas

func _noise(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFF) / 255.0


## Baldosa de cocina: terracota de 16 px con junta (32 x 32).
func _kitchen_tiles() -> Image:
	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 32:
			var tile: int = (x / 16) + (y / 16) * 2
			var c: Color = [Color("c9714a"), Color("bd6744"), Color("c26c46"), Color("b8633f")][tile]
			if x % 16 == 0 or y % 16 == 0:
				c = Color("d8cbb4")
			elif x % 16 == 1 or y % 16 == 1:
				c = c.lightened(0.07)
			c = c.darkened((_noise(x, y) - 0.5) * 0.08)
			img.set_pixel(x, y, c)
	return img


## Ventana de noche con luna, edificios lejanos y ventanas encendidas (26 x 32).
func _night_window() -> Image:
	var img: Image = Image.create_empty(26, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 26:
			var c: Color = Color("16224d").lerp(Color("3a3f7a"), float(y) / 31.0)
			if _noise(x * 7, y * 3) > 0.985 and y < 18:
				c = Color("dfe8ff")
			img.set_pixel(x, y, c)
	# Luna.
	for y: int in 32:
		for x: int in 26:
			if Vector2(x - 18, y - 6).length() <= 3.2:
				img.set_pixel(x, y, Color("f4f0d6"))
	for p: Vector2i in [Vector2i(17, 5), Vector2i(19, 7)]:
		img.set_pixel(p.x, p.y, Color("d6d0b0"))
	# Edificios.
	var heights: Array[int] = [20, 23, 18, 25, 21, 19, 24]
	for x: int in 26:
		var h: int = heights[(x / 4) % heights.size()]
		for y: int in range(h, 32):
			var lit: bool = x % 4 != 0 and y % 3 == 1 and _noise(x, y) > 0.55
			img.set_pixel(x, y, Color("f2c76b") if lit else Color("0d1430"))
	# Marco interior en cruz.
	for y: int in 32:
		img.set_pixel(12, y, Color("e8e2d2"))
		img.set_pixel(13, y, Color("e8e2d2"))
	for x: int in 26:
		img.set_pixel(x, 15, Color("e8e2d2"))
	return img


## Foto familiar: padre e hijo en la playa (20 x 15).
func _family_photo() -> Image:
	var img: Image = Image.create_empty(20, 15, false, Image.FORMAT_RGBA8)
	for y: int in 15:
		for x: int in 20:
			var c: Color = Color("8fc6e8") if y < 7 else (Color("3f8fd8") if y < 9 else Color("e8d29a"))
			if y == 0 or y == 14 or x == 0 or x == 19:
				c = Color("f6f2e6") # Borde blanco de foto.
			img.set_pixel(x, y, c)
	img.set_pixel(15, 2, Color("ffe58a"))
	img.set_pixel(16, 2, Color("ffe58a"))
	img.set_pixel(15, 3, Color("ffe58a"))
	img.set_pixel(16, 3, Color("ffe58a"))
	# Padre (alto, camisa amarilla).
	_fill(img, Rect2i(5, 4, 3, 2), Color("e8b58f"))
	_fill(img, Rect2i(5, 3, 3, 1), Color("4a3426"))
	_fill(img, Rect2i(4, 6, 5, 4), Color("f2c03c"))
	_fill(img, Rect2i(5, 10, 3, 3), Color("3a4a6a"))
	# Hijo (bajito, camiseta roja), cogido de la mano.
	_fill(img, Rect2i(10, 7, 2, 2), Color("e8b58f"))
	_fill(img, Rect2i(10, 6, 2, 1), Color("2b2d42"))
	_fill(img, Rect2i(9, 9, 4, 2), Color("e8645a"))
	_fill(img, Rect2i(10, 11, 2, 2), Color("3a4a6a"))
	img.set_pixel(9, 9, Color("e8b58f"))
	img.set_pixel(8, 9, Color("e8b58f"))
	return img


## Calendario de pared con un día marcado (12 x 16).
func _calendar() -> Image:
	var img: Image = Image.create_empty(12, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color("f6f2e6"))
	_fill(img, Rect2i(0, 0, 12, 6), Color("6f9a7c")) # Foto del mes.
	_fill(img, Rect2i(2, 3, 3, 3), Color("4f7f8f"))
	_fill(img, Rect2i(6, 2, 4, 4), Color("4f7f8f"))
	_fill(img, Rect2i(0, 6, 12, 1), Color("c4452f"))
	for y: int in range(8, 15, 2):
		for x: int in range(1, 11, 2):
			img.set_pixel(x, y, Color("8a8a96"))
	img.set_pixel(7, 12, Color("e8645a"))
	img.set_pixel(6, 12, Color("e8645a"))
	img.set_pixel(7, 11, Color("e8645a"))
	img.set_pixel(5, 0, Color("2b2d42"))
	img.set_pixel(6, 0, Color("2b2d42"))
	return img


func _fill(img: Image, r: Rect2i, c: Color) -> void:
	img.fill_rect(r, c)
