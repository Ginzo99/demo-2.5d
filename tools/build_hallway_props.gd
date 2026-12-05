extends SceneTree
## Genera los muebles voxel del pasillo en res://assets/models/props/hallway/:
## aparador (con lámpara, foto, cuenco de llaves y maceta), perchero, zapatero, planta,
## cesto de la ropa y lámpara de cuadro. Las pantallas de lámpara usan voxel_lamp_shade (emisivo).
## Uso: godot --headless --path . -s res://tools/build_hallway_props.gd
## Vóxeles de 1/32 m. El frente de cada mueble mira a +z (hacia la cámara); origen en el suelo.

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const SHADE_MAT: String = "res://assets/materials/voxel/lamp_shade_outlined.tres"
const OUT_DIR: String = "res://assets/models/props/hallway/"

const WOOD: Color = Color("8a5a3c")
const WOOD_DARK: Color = Color("5c3a26")
const WOOD_LIGHT: Color = Color("a8744e")
const BRASS: Color = Color("d9b25c")
const CERAMIC: Color = Color("4f8f8a")
const CERAMIC_DARK: Color = Color("3b6d69")
const SHADE: Color = Color("f0b868")
const TERRACOTTA: Color = Color("c06a48")
const TERRACOTTA_DARK: Color = Color("9a5038")
const SOIL: Color = Color("3d2a1e")
const LEAF: Color = Color("4f9a5a")
const LEAF_DARK: Color = Color("3a7444")
const LEAF_LIGHT: Color = Color("6db872")
const PHOTO_SKY: Color = Color("7fb6e0")
const PHOTO_SAND: Color = Color("e8cf94")
const RAINCOAT: Color = Color("e8b43a")
const RAINCOAT_DARK: Color = Color("bf8f22")
const SCARF: Color = Color("c45c5c")
const SCARF_LIGHT: Color = Color("f0e6d6")
const CAP: Color = Color("35538f")
const SNEAKER_RED: Color = Color("c8423a")
const SOLE: Color = Color("ece8de")
const BOOT: Color = Color("2a2426")
const SLIPPER: Color = Color("6b7fc4")
const WICKER: Color = Color("c9a46a")
const WICKER_DARK: Color = Color("a5814c")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var voxel: Material = load(VOXEL_MAT)
	var shade: Material = load(SHADE_MAT)

	var side: VoxelBuilder = _sideboard()
	var side_mesh: ArrayMesh = side.build(voxel)
	_lamp_shade(Vector3i(-12, 40, -1), 5, 8).build_into(side_mesh, shade)
	_save(side_mesh, "sideboard.res")

	_save(_coat_rack().build(voxel), "coat_rack.res")
	_save(_shoe_rack().build(voxel), "shoe_rack.res")
	_save(_plant().build(voxel), "plant.res")
	_save(_basket().build(voxel), "basket.res")

	var lamp: VoxelBuilder = _picture_lamp()
	var lamp_mesh: ArrayMesh = lamp.build(voxel)
	_picture_lamp_glow().build_into(lamp_mesh, shade)
	_save(lamp_mesh, "picture_lamp.res")
	quit()


func _save(mesh: ArrayMesh, file: String) -> void:
	var err: Error = ResourceSaver.save(mesh, OUT_DIR + file)
	print(file, " -> ", error_string(err))


# --------------------------------------------------------------- Ayudas

func _ellipsoid(b: VoxelBuilder, c: Vector3i, r: Vector3, color: Color, jitter: float = 0.06) -> void:
	for x: int in range(c.x - ceili(r.x), c.x + ceili(r.x) + 1):
		for y: int in range(c.y - ceili(r.y), c.y + ceili(r.y) + 1):
			for z: int in range(c.z - ceili(r.z), c.z + ceili(r.z) + 1):
				var d: Vector3 = Vector3(x - c.x, y - c.y, z - c.z) / r
				if d.length_squared() <= 1.0:
					b.set_voxel(Vector3i(x, y, z), color, jitter)


func _line(b: VoxelBuilder, from: Vector3i, to: Vector3i, color: Color, jitter: float = 0.04) -> void:
	var steps: int = maxi(maxi(absi(to.x - from.x), absi(to.y - from.y)), absi(to.z - from.z))
	for i: int in steps + 1:
		var t: float = float(i) / float(maxi(steps, 1))
		var p: Vector3 = Vector3(from).lerp(Vector3(to), t)
		b.set_voxel(Vector3i(roundi(p.x), roundi(p.y), roundi(p.z)), color, jitter)


## Columna redondeada (cilindro aproximado) de radio r centrada en (cx, cz).
func _cylinder(b: VoxelBuilder, cx: int, cz: int, y0: int, y1: int, r: float, color: Color, jitter: float = 0.03) -> void:
	var ri: int = ceili(r)
	for x: int in range(cx - ri, cx + ri):
		for z: int in range(cz - ri, cz + ri):
			var dx: float = float(x - cx) + 0.5
			var dz: float = float(z - cz) + 0.5
			if dx * dx + dz * dz <= r * r:
				b.box(Vector3i(x, y0, z), Vector3i(x + 1, y1, z + 1), color, jitter)


# --------------------------------------------------------------- Aparador

## Huella x [-19, 19), z [-8, 7). Alto 0,84 m. Encima: lámpara, foto, cuenco con llaves y maceta.
func _sideboard() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 41
	# Patas.
	for px: int in [-18, 16]:
		for pz: int in [-7, 4]:
			b.wood_box(Vector3i(px, 0, pz), Vector3i(px + 2, 4, pz + 2), WOOD_DARK, 2)
	# Cuerpo.
	b.wood_box(Vector3i(-18, 4, -7), Vector3i(18, 25, 6), WOOD, 0)
	# Frentes: dos cajones arriba y dos puertas abajo (relieve en z = 6, ranuras entre piezas).
	var fronts: Array[Rect2i] = [
		Rect2i(-17, 19, 16, 5), Rect2i(1, 19, 16, 5), Rect2i(-17, 5, 16, 13), Rect2i(1, 5, 16, 13),
	]
	for r: Rect2i in fronts:
		b.wood_box(Vector3i(r.position.x, r.position.y, 6), Vector3i(r.end.x, r.end.y, 7), WOOD_LIGHT, 0, 0.06)
	# Tiradores de latón.
	for kx: int in [-9, 8]:
		b.set_voxel(Vector3i(kx, 21, 7), BRASS, 0.0)
		b.set_voxel(Vector3i(kx, 21, 8), BRASS, 0.0)
	for kx: int in [-3, 2]:
		b.box(Vector3i(kx, 10, 7), Vector3i(kx + 1, 13, 8), BRASS, 0.0)
	# Tapa con vuelo.
	b.wood_box(Vector3i(-19, 25, -8), Vector3i(19, 27, 7), WOOD_DARK, 0, 0.06)

	# Lámpara de mesa (base de cerámica + vástago; la pantalla es otra superficie).
	_cylinder(b, -12, -1, 27, 29, 3.5, CERAMIC_DARK)
	_cylinder(b, -12, -1, 29, 34, 3.0, CERAMIC)
	_cylinder(b, -12, -1, 34, 35, 2.0, CERAMIC_DARK)
	b.box(Vector3i(-13, 35, -2), Vector3i(-11, 41, 0), BRASS, 0.02)

	# Foto enmarcada de pie (playa).
	b.box(Vector3i(-3, 27, -4), Vector3i(5, 37, -3), WOOD_DARK, 0.02)
	for x: int in range(-2, 4):
		for y: int in range(28, 36):
			var c: Color = PHOTO_SKY if y > 31 else (Color("3f8fd8") if y > 30 else PHOTO_SAND)
			b.set_voxel(Vector3i(x, y, -3), c, 0.04)
	b.box(Vector3i(0, 29, -3), Vector3i(1, 32, -2), Color("c8423a"), 0.0) # Alguien en la foto.
	b.box(Vector3i(0, 27, -6), Vector3i(1, 32, -4), WOOD_DARK, 0.0) # Patita trasera.

	# Cuenco con llaves.
	for x: int in range(5, 12):
		for z: int in range(-2, 4):
			var edge: bool = x == 5 or x == 11 or z == -2 or z == 3
			b.set_voxel(Vector3i(x, 27, z), CERAMIC_DARK, 0.03)
			if edge:
				b.set_voxel(Vector3i(x, 28, z), CERAMIC, 0.03)
	b.box(Vector3i(7, 28, 0), Vector3i(9, 29, 1), BRASS, 0.0)
	b.set_voxel(Vector3i(9, 28, 1), Color("e8645a"), 0.0) # Llavero.

	# Maceta pequeña con suculenta.
	b.box(Vector3i(13, 27, -4), Vector3i(17, 31, 0), TERRACOTTA, 0.04)
	b.box(Vector3i(14, 31, -3), Vector3i(16, 32, -1), SOIL, 0.02)
	_ellipsoid(b, Vector3i(15, 33, -2), Vector3(2.2, 1.6, 2.2), LEAF, 0.08)
	return b


func _lamp_shade(center_bottom: Vector3i, r_bottom: int, height: int) -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 43
	for y: int in height:
		var r: float = lerpf(float(r_bottom), float(r_bottom) - 2.0, float(y) / float(height - 1))
		_cylinder(b, center_bottom.x, center_bottom.z, center_bottom.y + y, center_bottom.y + y + 1, r, SHADE, 0.02)
	return b


# --------------------------------------------------------------- Perchero

## Perchero de pie (1,8 m) con chubasquero, bufanda y gorra. Huella ~x [-8, 12), z [-8, 8).
func _coat_rack() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 51
	# Pie en cruz.
	b.wood_box(Vector3i(-8, 0, -1), Vector3i(8, 2, 1), WOOD_DARK, 0)
	b.wood_box(Vector3i(-1, 0, -8), Vector3i(1, 2, 8), WOOD_DARK, 2)
	# Mástil y remate.
	b.wood_box(Vector3i(-1, 2, -1), Vector3i(1, 56, 1), WOOD, 2)
	_ellipsoid(b, Vector3i(0, 57, 0), Vector3(1.6, 1.6, 1.6), WOOD_DARK, 0.03)
	# Ganchos de latón.
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		b.set_voxel(Vector3i(0, 52, 0) + d * 2, BRASS, 0.0)
		b.set_voxel(Vector3i(0, 53, 0) + d * 3, BRASS, 0.0)

	# Chubasquero amarillo colgado a la derecha.
	for y: int in range(24, 52):
		var t: float = float(52 - y) / 28.0
		var half: int = 3 + roundi(t * 3.0)
		for x: int in range(5 - half, 5 + half):
			for z: int in range(-3, 3):
				var col: Color = RAINCOAT
				if z == 2 and x == 5:
					col = RAINCOAT_DARK # Cremallera.
				elif x == 5 - half or x == 5 + half - 1:
					col = RAINCOAT_DARK
				b.set_voxel(Vector3i(x, y, z), col, 0.05)
	# Capucha.
	_ellipsoid(b, Vector3i(5, 51, -1), Vector3(2.5, 2.5, 2.5), RAINCOAT_DARK, 0.04)
	# Manga que cae por delante.
	b.box(Vector3i(9, 30, 1), Vector3i(11, 48, 3), RAINCOAT_DARK, 0.04)
	b.box(Vector3i(9, 30, 1), Vector3i(11, 31, 3), Color("8f6a18"), 0.0)

	# Bufanda roja a rayas a la izquierda (dos colas).
	for tail_x: int in [-5, -3]:
		for y: int in range(30 if tail_x == -5 else 34, 53):
			var stripe: bool = (y / 3) % 2 == 0
			b.set_voxel(Vector3i(tail_x, y, 1), SCARF_LIGHT if stripe else SCARF, 0.03)
	b.box(Vector3i(-5, 52, 0), Vector3i(-2, 54, 2), SCARF, 0.03)

	# Gorra en el gancho de delante.
	_ellipsoid(b, Vector3i(0, 51, 4), Vector3(2.6, 1.8, 2.2), CAP, 0.04)
	b.box(Vector3i(-2, 50, 6), Vector3i(3, 51, 8), CAP.darkened(0.25), 0.02) # Visera.
	return b


# --------------------------------------------------------------- Zapatero

## Zapatero bajo de dos baldas con zapatos. Huella x [-14, 14), z [-6, 6). Alto ~0,47 m.
func _shoe_rack() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 61
	b.wood_box(Vector3i(-14, 0, -6), Vector3i(-12, 15, 6), WOOD, 2)
	b.wood_box(Vector3i(12, 0, -6), Vector3i(14, 15, 6), WOOD, 2)
	b.wood_box(Vector3i(-12, 0, -6), Vector3i(12, 1, 6), WOOD_DARK, 0)
	b.wood_box(Vector3i(-12, 7, -6), Vector3i(12, 8, 6), WOOD_DARK, 0)
	b.wood_box(Vector3i(-15, 14, -7), Vector3i(15, 15, 7), WOOD_LIGHT, 0, 0.06)
	b.wood_box(Vector3i(-12, 1, -6), Vector3i(12, 7, -5), WOOD_DARK, 0) # Trasera baja.

	# Balda baja: botas negras + zapatillas blancas.
	_shoe(b, Vector3i(-11, 1, -4), BOOT, BOOT.lightened(0.2), 5)
	_shoe(b, Vector3i(-7, 1, -4), BOOT, BOOT.lightened(0.2), 5)
	_shoe(b, Vector3i(2, 1, -4), Color("e4e2dc"), Color("9aa0b0"), 2)
	_shoe(b, Vector3i(6, 1, -4), Color("e4e2dc"), Color("9aa0b0"), 2)
	# Balda alta: zapatillas rojas (las del Player) y zapatillas de estar por casa.
	_shoe(b, Vector3i(-10, 8, -4), SNEAKER_RED, SOLE, 2)
	_shoe(b, Vector3i(-6, 8, -3), SNEAKER_RED, SOLE, 2)
	_shoe(b, Vector3i(3, 8, -4), SLIPPER, SLIPPER.darkened(0.3), 1)
	_shoe(b, Vector3i(7, 8, -4), SLIPPER, SLIPPER.darkened(0.3), 1)
	# Una zapatilla tirada encima, de lado.
	b.box(Vector3i(-4, 15, -2), Vector3i(4, 17, 1), SNEAKER_RED, 0.04)
	b.box(Vector3i(-4, 15, 1), Vector3i(4, 17, 2), SOLE, 0.02)
	return b


## Zapato de 3 de ancho y 9 de largo (punta hacia +z) con caña de `height` vóxeles.
func _shoe(b: VoxelBuilder, at: Vector3i, upper: Color, sole: Color, height: int) -> void:
	b.box(at, at + Vector3i(3, 1, 9), sole, 0.02)
	b.box(at + Vector3i(0, 1, 0), at + Vector3i(3, 2, 8), upper, 0.04)
	b.box(at + Vector3i(0, 2, 0), at + Vector3i(3, 2 + height, 4), upper, 0.04)
	b.set_voxel(at + Vector3i(1, 2, 6), sole, 0.0) # Cordones / detalle.


# --------------------------------------------------------------- Planta

## Planta de interior grande (tipo costilla de Adán) en maceta de barro. Alto ~1,6 m.
func _plant() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 71
	_cylinder(b, 0, 0, 0, 11, 6.0, TERRACOTTA, 0.05)
	_cylinder(b, 0, 0, 11, 13, 7.0, TERRACOTTA_DARK, 0.04)
	_cylinder(b, 0, 0, 12, 13, 5.5, SOIL, 0.04)
	var leaves: Array[Vector3i] = [
		Vector3i(-8, 30, 2), Vector3i(7, 34, -1), Vector3i(-3, 44, 1), Vector3i(6, 22, 3),
		Vector3i(-9, 20, -2), Vector3i(2, 51, 0), Vector3i(9, 45, 2), Vector3i(-7, 39, -3),
		Vector3i(1, 27, 5),
	]
	for i: int in leaves.size():
		var c: Vector3i = leaves[i]
		_line(b, Vector3i(0, 13, 0), c, LEAF_DARK)
		var col: Color = [LEAF, LEAF_DARK, LEAF_LIGHT][i % 3]
		_ellipsoid(b, c, Vector3(4.5, 2.2, 3.5), col, 0.08)
	# Agujeros de las hojas (costillas).
	for p: Vector3i in b.voxels.keys():
		if p.y > 15 and b.hash01(p + Vector3i(7, 3, 11)) > 0.9:
			b.voxels.erase(p)
	return b


# --------------------------------------------------------------- Cesto

## Cesto de mimbre con ropa asomando. Huella x [-7, 7), z [-6, 6). Alto ~0,6 m.
func _basket() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 81
	for x: int in range(-7, 7):
		for z: int in range(-6, 6):
			var wall: bool = x == -7 or x == 6 or z == -6 or z == 5
			for y: int in range(0, 18):
				if not wall and y > 0:
					continue
				var weave: bool = (x + y + z) % 2 == 0
				b.set_voxel(Vector3i(x, y, z), WICKER if weave else WICKER_DARK, 0.05)
	# Borde reforzado.
	for x: int in range(-7, 7):
		for z: int in range(-6, 6):
			if x == -7 or x == 6 or z == -6 or z == 5:
				b.set_voxel(Vector3i(x, 18, z), WICKER_DARK, 0.03)
	# Ropa dentro (montón) y un calcetín colgando por delante.
	var clothes: Array[Color] = [Color("e4e2dc"), Color("3d5f86"), Color("c45c5c"), Color("8fb36a")]
	for x: int in range(-6, 6):
		for z: int in range(-5, 5):
			var h: int = 14 + roundi(b.hash01(Vector3i(x, 0, z)) * 6.0)
			for y: int in range(12, h):
				b.set_voxel(Vector3i(x, y, z), clothes[(x / 3 + z / 3 + 8) % clothes.size()], 0.06)
	b.box(Vector3i(1, 11, 6), Vector3i(3, 19, 7), Color("f0e6d6"), 0.03)
	b.box(Vector3i(1, 11, 6), Vector3i(3, 13, 8), Color("c45c5c"), 0.02)
	return b


# --------------------------------------------------------------- Lámpara de cuadro

## Aplique de latón que ilumina un cuadro. Origen en la pared (z = 0), sale hacia +z.
func _picture_lamp() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 91
	b.box(Vector3i(-2, -2, 0), Vector3i(2, 3, 1), BRASS, 0.03) # Placa.
	b.box(Vector3i(-1, 1, 1), Vector3i(1, 2, 5), BRASS, 0.03) # Brazo.
	b.box(Vector3i(-9, 1, 4), Vector3i(9, 4, 7), BRASS.darkened(0.15), 0.03) # Carcasa.
	b.box(Vector3i(-10, 1, 4), Vector3i(-9, 4, 7), BRASS, 0.0)
	b.box(Vector3i(9, 1, 4), Vector3i(10, 4, 7), BRASS, 0.0)
	return b


func _picture_lamp_glow() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 93
	b.box(Vector3i(-8, 0, 4), Vector3i(8, 1, 7), SHADE, 0.0)
	return b
