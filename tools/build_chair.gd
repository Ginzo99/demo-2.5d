extends SceneTree
## Genera la silla con la mochila colgada del respaldo y una sudadera doblada (chair.res).
## Uso: godot --headless --path . -s res://tools/build_chair.gd
## Vóxeles de 1/32 m. El respaldo mira a +z (hacia la cámara); la mochila cuelga por fuera.

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"

const WOOD: Color = Color("8c5f3f")
const WOOD_DARK: Color = Color("65412b")
const CUSHION: Color = Color("d1a145")
const BAG: Color = Color("35538f")
const BAG_DARK: Color = Color("253b66")
const BAG_LIGHT: Color = Color("4a6db0")
const ZIP: Color = Color("c9ccd6")
const STRAP: Color = Color("1f2a44")
const KEYCHAIN: Color = Color("ffc94a")
const SWEATER: Color = Color("c45c5c")
const SWEATER_DARK: Color = Color("9e4444")


func _initialize() -> void:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 13
	_chair(b)
	_sweater(b)
	var err: Error = ResourceSaver.save(b.build(load(VOXEL_MAT)), "res://assets/models/props/chair.res")
	print("chair.res -> ", error_string(err))
	# La mochila es un modelo aparte para poder cogerla (desaparece de la silla).
	var bag: VoxelBuilder = VoxelBuilder.new()
	bag.seed_value = 13
	_backpack(bag)
	err = ResourceSaver.save(bag.build(load(VOXEL_MAT)), "res://assets/models/props/chair_backpack.res")
	print("chair_backpack.res -> ", error_string(err))
	quit()


func _chair(b: VoxelBuilder) -> void:
	for lx: int in [-9, 7]:
		for lz: int in [-10, 6]:
			b.wood_box(Vector3i(lx, 0, lz), Vector3i(lx + 2, 13, lz + 2), WOOD_DARK, 2)
	# Travesaños bajos.
	b.wood_box(Vector3i(-7, 4, -10), Vector3i(7, 5, -9), WOOD_DARK, 0)
	b.wood_box(Vector3i(-9, 4, -8), Vector3i(-8, 5, 6), WOOD_DARK, 2)
	b.wood_box(Vector3i(8, 4, -8), Vector3i(9, 5, 6), WOOD_DARK, 2)
	# Asiento con cojín.
	b.wood_box(Vector3i(-10, 13, -11), Vector3i(10, 15, 8), WOOD, 0)
	for x: int in range(-9, 9):
		for z: int in range(-10, 6):
			var edge: bool = x == -9 or x == 8 or z == -10 or z == 5
			b.set_voxel(Vector3i(x, 15, z), CUSHION.darkened(0.15) if edge else CUSHION, 0.04)
	# Respaldo: postes, travesaño central y remate.
	for px: int in [-9, 7]:
		b.wood_box(Vector3i(px, 15, 6), Vector3i(px + 2, 30, 8), WOOD, 2)
	b.wood_box(Vector3i(-7, 21, 6), Vector3i(7, 23, 8), WOOD, 0)
	b.wood_box(Vector3i(-10, 28, 5), Vector3i(10, 31, 8), WOOD, 0)


func _sweater(b: VoxelBuilder) -> void:
	for x: int in range(-7, 5):
		for z: int in range(-8, 2):
			b.set_voxel(Vector3i(x, 16, z), SWEATER, 0.05)
			if z > -7 and x > -6 and x < 3:
				var stripe: bool = x == -2 or x == -1
				b.set_voxel(Vector3i(x, 17, z), Color("f0e6d6") if stripe else SWEATER, 0.05)
	# Manga que cuelga por el lateral del asiento.
	b.box(Vector3i(-11, 9, -6), Vector3i(-10, 16, -3), SWEATER_DARK, 0.05)
	b.box(Vector3i(-11, 9, -6), Vector3i(-10, 10, -3), Color("f0e6d6"), 0.02)


func _backpack(b: VoxelBuilder) -> void:
	# Cuerpo con esquinas redondeadas (cuelga del respaldo, por fuera).
	for x: int in range(-7, 7):
		for y: int in range(9, 27):
			for z: int in range(8, 12):
				var cx: int = mini(x - (-7), 6 - x)
				var ty: int = 26 - y
				var by: int = y - 9
				if (cx == 0 and (ty < 2 or by == 0)) or (cx == 1 and ty == 0):
					continue # Redondeo de esquinas.
				if z == 11 and (cx == 0 or ty == 0):
					continue # Frente abombado.
				var col: Color = BAG
				if y <= 11:
					col = BAG_DARK # Base reforzada.
				elif cx == 0:
					col = BAG_DARK.lerp(BAG, 0.5)
				b.set_voxel(Vector3i(x, y, z), col, 0.04)
	# Cremallera superior en arco.
	for x: int in range(-5, 5):
		b.set_voxel(Vector3i(x, 24, 11), ZIP, 0.02)
	b.set_voxel(Vector3i(-5, 23, 12), ZIP, 0.0)
	# Bolsillo frontal con su cremallera.
	for x: int in range(-5, 5):
		for y: int in range(12, 20):
			var edge_x: bool = x == -5 or x == 4
			if edge_x and (y == 12 or y == 19):
				continue
			b.set_voxel(Vector3i(x, y, 12), BAG_LIGHT if y < 19 else ZIP, 0.04)
	b.set_voxel(Vector3i(3, 18, 13), ZIP, 0.0)
	# Parche y llavero.
	b.box(Vector3i(-3, 14, 13), Vector3i(-1, 16, 14), Color("e8645a"), 0.0)
	b.set_voxel(Vector3i(5, 17, 12), ZIP, 0.0)
	b.box(Vector3i(5, 14, 12), Vector3i(6, 16, 13), KEYCHAIN, 0.02)
	# Asa y tirantes que pasan por encima del respaldo.
	b.box(Vector3i(-2, 27, 9), Vector3i(2, 28, 10), STRAP, 0.02)
	for sx: int in [-6, 4]:
		b.box(Vector3i(sx, 26, 8), Vector3i(sx + 2, 32, 9), STRAP, 0.02)
		b.box(Vector3i(sx, 31, 4), Vector3i(sx + 2, 32, 8), STRAP, 0.02)
		b.box(Vector3i(sx, 24, 4), Vector3i(sx + 2, 31, 5), STRAP, 0.02)
