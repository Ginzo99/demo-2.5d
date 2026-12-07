extends SceneTree
## Modelos voxel del aula (1/32 m, material con contorno, como los de casa).
## Uso: godot --headless --path . -s res://tools/build_classroom_models.gd
## Frente de cada modelo hacia +z; origen en el suelo (o en el punto de anclaje a la pared).

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const GLOW_MAT: String = "res://assets/materials/voxel/lamp_shade_outlined.tres"
const OUT_DIR: String = "res://assets/models/props/classroom/"

const WOOD: Color = Color("8a5a3c")
const WOOD_DARK: Color = Color("5c3a26")
const WOOD_LIGHT: Color = Color("a8744e")
const DESK_TOP: Color = Color("d3a062")
const STEEL: Color = Color("4d5870")
const STEEL_DARK: Color = Color("353d52")
## Patas y estructura de pupitres y sillas.
const LEG: Color = Color("9c9484")
const LEG_DARK: Color = Color("726b5e")
const BRASS: Color = Color("d9b25c")
const WHITE: Color = Color("ede6d6")
const PAPER: Color = Color("f6f1de")
const TERRACOTTA: Color = Color("c06a48")
const TERRACOTTA_DARK: Color = Color("9a5038")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var graffiti: Array[Array] = [
		[Vector2i(-11, 3), Vector2i(-10, 4), Vector2i(-9, 3), Vector2i(-10, 2), Vector2i(-11, 5), Vector2i(-9, 5), Vector2i(-7, 4), Vector2i(-6, 4)],
		[Vector2i(7, -4), Vector2i(8, -5), Vector2i(9, -4), Vector2i(10, -5), Vector2i(11, -4), Vector2i(8, -2), Vector2i(10, -2)],
		[Vector2i(-11, -5), Vector2i(-10, -4), Vector2i(-9, -3), Vector2i(-9, -5), Vector2i(-11, -3), Vector2i(9, 5), Vector2i(10, 5)],
	]
	for i: int in graffiti.size():
		_save(_desk(i, graffiti[i]), "desk_%d.res" % i)
	_save(_chair(Color("d08440"), 3), "chair.res")
	_save(_chair(Color("46507a"), 9), "chair_teacher.res")
	var bags: Array[Color] = [Color("35538f"), Color("a8443c"), Color("46784a"), Color("6b4a8c"), Color("2f7072"), Color("c47a32")]
	for i: int in bags.size():
		_save(_backpack(bags[i], i), "backpack_%d.res" % i)
	_teacher_desk()
	_save(_window_frame(), "window_frame.res")
	_save(_curtain(), "curtain.res")
	_save(_radiator(), "radiator.res")
	_save(_pot(8, 11), "plant_pot.res")
	_save(_pot(3, 4), "sill_pot.res")
	_save(_door_frame(), "door_frame.res")
	_save(_board_frame(), "board_frame.res")
	_save(_bin(), "bin.res")
	_save(_paper_ball(), "paper_ball.res")
	_save(_projector_roll(), "projector_roll.res")
	_ceiling_lamp()
	_save(_fan_motor(), "fan_motor.res")
	_save(_fan_blades(), "fan_blades.res")
	quit()


func _builder(seed_value: int) -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = seed_value
	return b


func _save(b: VoxelBuilder, file: String) -> void:
	_save_mesh(b.build(load(VOXEL_MAT)), file)


func _save_mesh(mesh: ArrayMesh, file: String) -> void:
	var err: Error = ResourceSaver.save(mesh, OUT_DIR + file)
	print(file, " -> ", error_string(err))


func _cylinder(b: VoxelBuilder, cx: int, cz: int, y0: int, y1: int, r: float, color: Color, jitter: float = 0.03) -> void:
	var ri: int = ceili(r)
	for x: int in range(cx - ri, cx + ri):
		for z: int in range(cz - ri, cz + ri):
			var dx: float = float(x - cx) + 0.5
			var dz: float = float(z - cz) + 0.5
			if dx * dx + dz * dz <= r * r:
				b.box(Vector3i(x, y0, z), Vector3i(x + 1, y1, z + 1), color, jitter)


func _ellipsoid(b: VoxelBuilder, c: Vector3i, r: Vector3, color: Color, jitter: float = 0.06) -> void:
	for x: int in range(c.x - ceili(r.x), c.x + ceili(r.x) + 1):
		for y: int in range(c.y - ceili(r.y), c.y + ceili(r.y) + 1):
			for z: int in range(c.z - ceili(r.z), c.z + ceili(r.z) + 1):
				var d: Vector3 = Vector3(x - c.x, y - c.y, z - c.z) / r
				if d.length_squared() <= 1.0:
					b.set_voxel(Vector3i(x, y, z), color, jitter)


# --------------------------------------------------------------- Pupitre y silla

## 30 x 18 vóxeles; la tapa queda a 0,75 m.
func _desk(variant: int, scribbles: Array) -> VoxelBuilder:
	var b: VoxelBuilder = _builder(11 + variant)
	for lx: int in [-13, 11]:
		for lz: int in [-7, 5]:
			b.box(Vector3i(lx, 1, lz), Vector3i(lx + 2, 22, lz + 2), LEG)
			b.box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 1, lz + 2), Color("20242f"))
		b.box(Vector3i(lx, 4, -5), Vector3i(lx + 2, 6, 5), LEG_DARK)
	b.box(Vector3i(-11, 4, -1), Vector3i(11, 6, 1), LEG_DARK)
	# Cajonera abierta con libros.
	b.box(Vector3i(-12, 16, -8), Vector3i(12, 17, 5), LEG_DARK)
	b.box(Vector3i(-12, 17, -8), Vector3i(12, 22, -7), LEG)
	for side: int in [-12, 11]:
		b.box(Vector3i(side, 17, -7), Vector3i(side + 1, 22, 5), LEG)
	var books: Array[Color] = [Color("3a5a8a"), Color("b8433a"), Color("4a7a4a")]
	b.box(Vector3i(-9 + variant * 3, 17, -5), Vector3i(-2 + variant * 3, 19, 4), books[variant], 0.03)
	b.box(Vector3i(-9 + variant * 3, 19, -4), Vector3i(-3 + variant * 3, 20, 3), PAPER, 0.02)
	# Tapa: madera clara con canto oscuro y esquinas redondeadas.
	b.wood_box(Vector3i(-15, 22, -9), Vector3i(15, 23, 9), WOOD, 0)
	b.wood_box(Vector3i(-15, 23, -9), Vector3i(15, 24, 9), DESK_TOP, 0, 0.07)
	for x: int in range(-15, 15):
		for z: int in [-9, 8]:
			b.set_voxel(Vector3i(x, 23, z), WOOD_LIGHT, 0.03)
	for z: int in range(-9, 9):
		for x: int in [-15, 14]:
			b.set_voxel(Vector3i(x, 23, z), WOOD_LIGHT, 0.03)
	for x: int in [-15, 14]:
		for z: int in [-9, 8]:
			b.erase_box(Vector3i(x, 22, z), Vector3i(x + 1, 24, z + 1))
	for x: int in range(-5, 6):
		b.set_voxel(Vector3i(x, 23, -7), WOOD_DARK, 0.02) # Ranura para el lápiz.
	for p: Vector2i in scribbles:
		b.set_voxel(Vector3i(p.x, 23, p.y), Color("6a4a34"), 0.05)
	return b


## Silla escolar: asiento a 0,44 m y respaldo hacia +z.
func _chair(color: Color, seed_value: int) -> VoxelBuilder:
	var b: VoxelBuilder = _builder(seed_value)
	for lx: int in [-7, 5]:
		for lz: int in [-6, 4]:
			b.box(Vector3i(lx, 1, lz), Vector3i(lx + 2, 12, lz + 2), LEG)
			b.box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 1, lz + 2), Color("20242f"))
		b.box(Vector3i(lx, 3, -4), Vector3i(lx + 2, 4, 4), LEG_DARK)
		b.box(Vector3i(lx, 14, 5), Vector3i(lx + 2, 25, 7), LEG)
	b.box(Vector3i(-8, 12, -7), Vector3i(8, 14, 6), color.darkened(0.18), 0.03)
	b.box(Vector3i(-7, 13, -7), Vector3i(7, 14, 5), color, 0.045)
	b.box(Vector3i(-8, 20, 5), Vector3i(8, 28, 7), color, 0.045)
	b.box(Vector3i(-8, 27, 5), Vector3i(8, 28, 7), color.lightened(0.22), 0.03)
	b.box(Vector3i(-8, 20, 5), Vector3i(8, 21, 7), color.darkened(0.25), 0.03)
	b.box(Vector3i(-3, 24, 5), Vector3i(3, 25, 7), color.darkened(0.45), 0.02) # Asidero.
	for x: int in [-8, 7]:
		b.erase_box(Vector3i(x, 27, 5), Vector3i(x + 1, 28, 7))
	return b


## La mochila de Evan (misma forma que la de su silla), apoyada en el suelo y en otros colores.
func _backpack(bag: Color, variant: int) -> VoxelBuilder:
	var b: VoxelBuilder = _builder(13 + variant)
	var dark: Color = bag.darkened(0.3)
	var light: Color = bag.lightened(0.2)
	var zip: Color = Color("c9ccd6")
	var strap: Color = bag.darkened(0.55)
	for x: int in range(-7, 7):
		for y: int in range(0, 18):
			for z: int in range(-2, 2):
				var cx: int = mini(x + 7, 6 - x)
				var ty: int = 17 - y
				if (cx == 0 and (ty < 2 or y == 0)) or (cx == 1 and ty == 0):
					continue
				if z == 1 and (cx == 0 or ty == 0):
					continue
				var col: Color = bag
				if y <= 2:
					col = dark
				elif cx == 0:
					col = dark.lerp(bag, 0.5)
				b.set_voxel(Vector3i(x, y, z), col, 0.04)
	for x: int in range(-5, 5):
		b.set_voxel(Vector3i(x, 15, 1), zip, 0.02)
	b.set_voxel(Vector3i(-5, 14, 2), zip, 0.0)
	for x: int in range(-5, 5):
		for y: int in range(3, 11):
			if (x == -5 or x == 4) and (y == 3 or y == 10):
				continue
			b.set_voxel(Vector3i(x, y, 2), light if y < 10 else zip, 0.04)
	b.set_voxel(Vector3i(3, 9, 3), zip, 0.0)
	var patches: Array[Color] = [Color("e8645a"), Color("ffc94a"), Color("f0e6d6")]
	b.box(Vector3i(-3 + variant % 3, 5, 3), Vector3i(-1 + variant % 3, 7, 4), patches[variant % 3], 0.0)
	b.set_voxel(Vector3i(5, 8, 2), zip, 0.0)
	b.box(Vector3i(5, 5, 2), Vector3i(6, 7, 3), Color("ffc94a"), 0.02)
	b.box(Vector3i(-2, 18, -1), Vector3i(2, 19, 0), strap, 0.02)
	for sx: int in [-5, 3]:
		b.box(Vector3i(sx, 4, -3), Vector3i(sx + 2, 17, -2), strap, 0.02)
	return b


# --------------------------------------------------------------- Mesa del profesor

## 56 x 28 vóxeles, tapa a 0,84 m, con libros, manzana, taza, exámenes, lápices y flexo.
func _teacher_desk() -> void:
	var b: VoxelBuilder = _builder(23)
	for side: int in [-27, 23]:
		b.wood_box(Vector3i(side, 0, -12), Vector3i(side + 4, 25, 12), WOOD, 2)
		b.wood_box(Vector3i(side + 1, 4, 12), Vector3i(side + 3, 21, 13), WOOD_LIGHT, 0, 0.05)
	b.wood_box(Vector3i(-23, 4, 9), Vector3i(23, 25, 11), WOOD, 0)
	for x0: int in [-21, 1]:
		b.wood_box(Vector3i(x0, 7, 11), Vector3i(x0 + 20, 22, 12), WOOD_LIGHT, 0, 0.06)
		b.box(Vector3i(x0 + 2, 9, 12), Vector3i(x0 + 18, 10, 13), WOOD_DARK)
		b.box(Vector3i(x0 + 2, 19, 12), Vector3i(x0 + 18, 20, 13), WOOD_DARK)
	b.wood_box(Vector3i(-29, 25, -14), Vector3i(29, 27, 14), WOOD_DARK, 0, 0.07)
	b.wood_box(Vector3i(-28, 26, -13), Vector3i(28, 27, 13), WOOD_LIGHT, 0, 0.05)
	# Libros apilados y manzana.
	var colors: Array[Color] = [Color("3a5a8a"), Color("b8433a"), Color("4a7a4a")]
	for i: int in 3:
		var y: int = 27 + i * 3
		b.box(Vector3i(-24 + i, y, -5), Vector3i(-12 - i, y + 3, 4), colors[i], 0.03)
		b.box(Vector3i(-23 + i, y + 1, 3), Vector3i(-13 - i, y + 2, 4), PAPER, 0.02)
	_ellipsoid(b, Vector3i(-18, 38, -1), Vector3(2.4, 2.2, 2.4), Color("c8352c"), 0.05)
	b.box(Vector3i(-18, 40, -1), Vector3i(-17, 42, 0), WOOD_DARK)
	b.box(Vector3i(-17, 41, -1), Vector3i(-15, 42, 0), Color("4f9a5a"))
	# Pila de exámenes.
	b.box(Vector3i(-8, 27, -4), Vector3i(2, 29, 8), PAPER, 0.03)
	for z: int in [-1, 1, 3, 5]:
		b.box(Vector3i(-6, 28, z), Vector3i(0, 29, z + 1), Color("8aa0c8"), 0.02)
	b.box(Vector3i(-2, 28, -3), Vector3i(1, 29, -2), Color("c0392b"), 0.0)
	# Taza de café.
	_cylinder(b, 7, 6, 27, 32, 2.6, WHITE)
	_cylinder(b, 7, 6, 31, 32, 1.7, Color("4a2a18"))
	b.box(Vector3i(10, 28, 5), Vector3i(11, 31, 6), WHITE)
	# Portalápices.
	_cylinder(b, 12, -6, 27, 32, 2.6, Color("3a79b8"))
	var pens: Array[Color] = [Color("f4c23a"), Color("d03a3a"), Color("2a2f3a")]
	for i: int in 3:
		b.box(Vector3i(10 + i * 2, 32, -6), Vector3i(11 + i * 2, 36 + i % 2 * 2, -5), pens[i])
	# Flexo verde.
	var iron: Color = Color("3a6a5a")
	_cylinder(b, 21, -4, 27, 29, 4.0, iron)
	b.box(Vector3i(21, 29, -5), Vector3i(23, 39, -4), iron)
	b.box(Vector3i(17, 39, -5), Vector3i(23, 41, -4), iron)
	_cylinder(b, 16, -4, 37, 39, 4.0, iron)
	_cylinder(b, 16, -4, 39, 40, 2.5, iron)
	var mesh: ArrayMesh = b.build(load(VOXEL_MAT))
	var glow: VoxelBuilder = _builder(2)
	glow.box(Vector3i(14, 36, -6), Vector3i(18, 37, -2), Color("ffe2a8"), 0.0)
	glow.build_into(mesh, load(GLOW_MAT))
	_save_mesh(mesh, "teacher_desk.res")


# --------------------------------------------------------------- Ventanas

## Hueco de 1,8 x 1,9 m: marco, parteluz, travesaño y alféizar. Origen en el centro del antepecho.
func _window_frame() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(31)
	b.box(Vector3i(-29, 0, -2), Vector3i(-26, 61, 1), WHITE, 0.025)
	b.box(Vector3i(26, 0, -2), Vector3i(29, 61, 1), WHITE, 0.025)
	b.box(Vector3i(-26, 58, -2), Vector3i(26, 61, 1), WHITE, 0.025)
	b.box(Vector3i(-1, 0, -2), Vector3i(1, 58, 0), WHITE, 0.025)
	b.box(Vector3i(-26, 42, -2), Vector3i(26, 44, 0), WHITE, 0.025)
	for x: int in [-14, 13]:
		b.box(Vector3i(x, 44, -2), Vector3i(x + 1, 58, -1), WHITE, 0.025)
	b.box(Vector3i(-31, -2, -3), Vector3i(31, 1, 6), WHITE, 0.025)
	b.box(Vector3i(-31, -3, 4), Vector3i(31, -2, 6), Color("b8ae98"), 0.02)
	for x: int in [-4, 2]:
		b.box(Vector3i(x, 20, 0), Vector3i(x + 2, 23, 1), BRASS, 0.0)
	return b


## Cortina recogida con pliegues. Origen en la parte baja (a 0,95 m del suelo).
func _curtain() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(41)
	var cloth: Color = Color("cc8838")
	for y: int in range(0, 66):
		var pinch: int = maxi(0, 3 - absi(y - 20) / 4)
		var flare: int = 1 if y < 6 else 0
		for x: int in range(-6 + pinch - flare, 6 - pinch + flare):
			var wave: int = (x + 40) % 4
			var shade: Color = cloth.lightened(0.12) if wave == 0 else (cloth.darkened(0.22) if wave == 3 else cloth)
			b.box(Vector3i(x, y, 0), Vector3i(x + 1, y + 1, 2), shade, 0.03) # Pliegues solo de color: sin rayas de contorno.
	b.box(Vector3i(-4, 19, -1), Vector3i(4, 22, 3), Color("7a3a2a"), 0.03)
	b.box(Vector3i(-6, 0, 0), Vector3i(6, 2, 3), Color("9a5a28"), 0.03)
	for x: int in [-5, -1, 3]:
		b.box(Vector3i(x, 65, 0), Vector3i(x + 2, 68, 2), BRASS, 0.02)
	return b


func _radiator() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(43)
	for x: int in range(-24, 24):
		var rib: Color = Color("a8a294") if posmod(x, 4) == 3 else (WHITE if posmod(x, 4) == 1 else WHITE.darkened(0.08))
		b.box(Vector3i(x, 4, 0), Vector3i(x + 1, 21, 3), rib, 0.02)
	for y: int in [4, 20]:
		b.box(Vector3i(-25, y, 0), Vector3i(25, y + 2, 3), Color("c8c2b2"), 0.02)
	for x: int in [-22, 20]:
		b.box(Vector3i(x, 0, 1), Vector3i(x + 2, 4, 2), STEEL)
	b.box(Vector3i(25, 6, 0), Vector3i(27, 8, 3), BRASS, 0.0)
	return b


## Maceta de barro de planta cuadrada que se ensancha hacia arriba, con borde y tierra.
func _pot(half: int, tall: int) -> VoxelBuilder:
	var b: VoxelBuilder = _builder(47 + half)
	for y: int in tall:
		var r: int = half - 2 + (y * 3) / tall
		b.box(Vector3i(-r, y, -r), Vector3i(r, y + 1, r), TERRACOTTA, 0.05)
	b.box(Vector3i(-half - 1, tall, -half - 1), Vector3i(half + 1, tall + 2, half + 1), TERRACOTTA_DARK, 0.04)
	b.erase_box(Vector3i(-half + 1, tall + 1, -half + 1), Vector3i(half - 1, tall + 2, half - 1))
	b.box(Vector3i(-half + 1, tall, -half + 1), Vector3i(half - 1, tall + 1, half - 1), Color("3d2a1e"), 0.08)
	return b


# --------------------------------------------------------------- Paredes

## Marco de la puerta (hueco 1 x 2,2 m) con pomo y placa.
func _door_frame() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(53)
	for x: int in [-19, 16]:
		b.wood_box(Vector3i(x, 0, 0), Vector3i(x + 3, 71, 4), WOOD_DARK, 2)
	b.wood_box(Vector3i(-19, 71, 0), Vector3i(19, 75, 4), WOOD_DARK, 0)
	b.wood_box(Vector3i(-21, 75, 0), Vector3i(21, 77, 5), WOOD, 0)
	b.box(Vector3i(8, 33, 1), Vector3i(11, 36, 4), BRASS, 0.02)
	return b


## Marco de la pizarra (4,9 x 1,9 m) con repisa, tizas y borrador. Origen en el centro.
func _board_frame() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(59)
	b.wood_box(Vector3i(-82, 30, 0), Vector3i(82, 34, 3), WOOD, 0)
	b.wood_box(Vector3i(-82, -34, 0), Vector3i(82, -30, 3), WOOD, 0)
	for x: int in [-82, 78]:
		b.wood_box(Vector3i(x, -30, 0), Vector3i(x + 4, 30, 3), WOOD, 2)
	for x: int in [-82, 78]:
		for y: int in [-34, 30]:
			b.box(Vector3i(x, y, 3), Vector3i(x + 4, y + 4, 4), BRASS, 0.04)
	b.wood_box(Vector3i(-80, -36, 0), Vector3i(80, -34, 7), WOOD_DARK, 0)
	var chalks: Array[Color] = [Color("f4f4ee"), Color("f4dc6a"), Color("f2a0b4"), Color("9ad4f0"), Color("f4f4ee")]
	for i: int in chalks.size():
		b.box(Vector3i(-52 + i * 7, -34, 3), Vector3i(-48 + i * 7, -33, 5), chalks[i], 0.02)
	b.box(Vector3i(40, -34, 2), Vector3i(50, -32, 6), Color("c9a46a"), 0.03)
	b.box(Vector3i(40, -32, 2), Vector3i(50, -30, 6), Color("3a4a7a"), 0.03)
	return b


func _bin() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(67)
	var steel: Color = Color("4a7080")
	_cylinder(b, 0, 0, 0, 12, 5.5, steel)
	_cylinder(b, 0, 0, 12, 14, 6.2, steel.lightened(0.2))
	b.erase_box(Vector3i(-4, 11, -4), Vector3i(4, 14, 4))
	_ellipsoid(b, Vector3i(-1, 11, 0), Vector3(2.2, 1.8, 2.2), PAPER, 0.07)
	_ellipsoid(b, Vector3i(2, 11, 1), Vector3(1.8, 1.5, 1.8), PAPER.darkened(0.12), 0.07)
	return b


func _paper_ball() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(79)
	_ellipsoid(b, Vector3i(0, 1, 0), Vector3(1.7, 1.5, 1.7), PAPER, 0.1)
	return b


func _projector_roll() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(83)
	b.box(Vector3i(-54, 0, 0), Vector3i(54, 4, 4), WHITE, 0.02)
	for x: int in [-56, 54]:
		b.box(Vector3i(x, -1, 0), Vector3i(x + 2, 5, 5), STEEL)
	b.box(Vector3i(0, -5, 3), Vector3i(1, 0, 4), STEEL_DARK)
	return b


# --------------------------------------------------------------- Techo

## Fluorescente colgado del techo (origen en el techo).
func _ceiling_lamp() -> void:
	var b: VoxelBuilder = _builder(89)
	b.box(Vector3i(-9, -2, -26), Vector3i(9, 0, 26), STEEL, 0.02)
	for z: int in [-26, 25]:
		b.box(Vector3i(-9, -4, z), Vector3i(9, -2, z + 1), STEEL_DARK, 0.02)
	var mesh: ArrayMesh = b.build(load(VOXEL_MAT))
	var glow: VoxelBuilder = _builder(3)
	for x: int in [-6, 2]:
		glow.box(Vector3i(x, -3, -25), Vector3i(x + 4, -2, 25), Color("eef4ff"), 0.0)
	glow.build_into(mesh, load(GLOW_MAT))
	_save_mesh(mesh, "ceiling_lamp.res")


func _fan_motor() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(97)
	b.box(Vector3i(-1, 0, -1), Vector3i(1, 9, 1), STEEL)
	_cylinder(b, 0, 0, -3, 0, 4.5, WHITE)
	_cylinder(b, 0, 0, 7, 9, 3.0, STEEL_DARK)
	return b


func _fan_blades() -> VoxelBuilder:
	var b: VoxelBuilder = _builder(101)
	b.wood_box(Vector3i(4, -2, -3), Vector3i(26, -1, 2), WOOD, 0)
	b.wood_box(Vector3i(-26, -2, -2), Vector3i(-4, -1, 3), WOOD, 0)
	b.wood_box(Vector3i(-2, -2, 4), Vector3i(3, -1, 26), WOOD, 2)
	b.wood_box(Vector3i(-3, -2, -26), Vector3i(2, -1, -4), WOOD, 2)
	return b
