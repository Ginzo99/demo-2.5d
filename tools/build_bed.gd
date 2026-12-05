extends SceneTree
## Genera la cama voxel (bed.res) y su manta animable (bed_blanket.res).
## Uso: godot --headless --path . -s res://tools/build_bed.gd
## Unidades en vóxeles de 1/32 m. Huella: x [-33, 33), z [-21, 21) (igual que la colisión).

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"

const WOOD: Color = Color("7a4c32")
const WOOD_DARK: Color = Color("5a3624")
const WOOD_LIGHT: Color = Color("94603f")
const SHEET: Color = Color("e4e2dc")
const SHEET_SHADE: Color = Color("c9cbd2")
const MATTRESS_SIDE: Color = Color("d6d3ca")
const PILLOW: Color = Color("f1ece1")
const PILLOW_SHADE: Color = Color("d8d0c0")
const BLANKET: Color = Color("3d5f86")
const BLANKET_STRIPE: Color = Color("e0b25a")
const BLANKET_DARK: Color = Color("2e4a6d")
const FOLD: Color = Color("ece8de")


func _initialize() -> void:
	var mat: Material = load(VOXEL_MAT)
	var bed: VoxelBuilder = _build_bed()
	var blanket: VoxelBuilder = _build_blanket()
	_save(bed.build(mat), "res://assets/models/props/bed.res")
	_save(blanket.build(mat), "res://assets/models/props/bed_blanket.res")
	quit()


func _save(mesh: ArrayMesh, path: String) -> void:
	var err: Error = ResourceSaver.save(mesh, path)
	print("%s -> %s" % [path, error_string(err)])


func _build_bed() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 7
	# Patas.
	for px: int in [-33, 29]:
		for pz: int in [-21, 18]:
			b.wood_box(Vector3i(px, 0, pz), Vector3i(px + 4, 6, pz + 3), WOOD_DARK, 2)
	# Cabecero: postes, panel con marco y remate.
	b.wood_box(Vector3i(-33, 6, -21), Vector3i(-29, 40, -18), WOOD, 2)
	b.wood_box(Vector3i(-33, 6, 18), Vector3i(-29, 40, 21), WOOD, 2)
	b.wood_box(Vector3i(-32, 8, -18), Vector3i(-30, 36, 18), WOOD_DARK, 2)
	b.wood_box(Vector3i(-30, 10, -16), Vector3i(-29, 34, 16), WOOD_LIGHT, 2, 0.05)
	b.wood_box(Vector3i(-34, 40, -22), Vector3i(-28, 42, 22), WOOD, 2)
	b.wood_box(Vector3i(-33, 36, -18), Vector3i(-29, 38, 18), WOOD, 2)
	# Piecero (más bajo).
	b.wood_box(Vector3i(29, 6, -21), Vector3i(33, 26, -18), WOOD, 2)
	b.wood_box(Vector3i(29, 6, 18), Vector3i(33, 26, 21), WOOD, 2)
	b.wood_box(Vector3i(30, 8, -18), Vector3i(32, 22, 18), WOOD_DARK, 2)
	b.wood_box(Vector3i(29, 10, -16), Vector3i(30, 20, 16), WOOD_LIGHT, 2, 0.05)
	b.wood_box(Vector3i(28, 26, -22), Vector3i(34, 28, 22), WOOD, 2)
	b.wood_box(Vector3i(29, 22, -18), Vector3i(33, 24, 18), WOOD, 2)
	# Largueros laterales y base.
	b.wood_box(Vector3i(-29, 6, -21), Vector3i(29, 13, -19), WOOD, 0)
	b.wood_box(Vector3i(-29, 6, 19), Vector3i(29, 13, 21), WOOD, 0)
	b.wood_box(Vector3i(-29, 11, -19), Vector3i(29, 12, 19), WOOD_DARK, 0)
	# Colchón: lateral acolchado con costura y sábana encima.
	b.box(Vector3i(-29, 12, -19), Vector3i(29, 19, 19), MATTRESS_SIDE, 0.02)
	for x: int in range(-29, 29):
		b.set_voxel(Vector3i(x, 15, 18), SHEET_SHADE, 0.02)
		b.set_voxel(Vector3i(x, 15, -19), SHEET_SHADE, 0.02)
	b.box(Vector3i(-29, 19, -19), Vector3i(29, 20, 19), SHEET, 0.03)
	b.box(Vector3i(-29, 17, 19), Vector3i(29, 20, 20), SHEET, 0.03) # Borde de la sábana colgando.
	b.box(Vector3i(-29, 17, -20), Vector3i(29, 20, -19), SHEET, 0.03)
	# Almohada mullida (esquinas redondeadas) con sombra en la base.
	for x: int in range(-28, -14):
		for z: int in range(-15, 15):
			var edge_x: int = mini(x - (-28), (-15) - x)
			var edge_z: int = mini(z - (-15), 14 - z)
			var top: int = 20 + clampi(mini(edge_x, edge_z) + 1, 1, 5)
			for y: int in range(20, top):
				var col: Color = PILLOW_SHADE if y == 20 else PILLOW
				if y == top - 1 and edge_x > 2 and edge_z > 3 and (x + z) % 7 == 0:
					col = PILLOW_SHADE.lerp(PILLOW, 0.5)
				b.set_voxel(Vector3i(x, y, z), col, 0.02)
	return b


## Manta: origen en el extremo de los pies (x local de la cama = +29 vóxeles).
## Escalar el nodo en x hacia 0 la «dobla» hacia los pies.
func _build_blanket() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 21
	const X0: int = -13
	const X1: int = 29
	for x: int in range(X0, X1):
		for z: int in range(-21, 21):
			var az: float = absf(float(z) + 0.5)
			# Bulto del cuerpo en el centro (más alto hacia el torso, más bajo hacia los pies).
			var along: float = float(x - X0) / float(X1 - X0)
			var body: float = 8.0 - 4.0 * along
			var h: float = 20.0 + 3.0 + body * clampf(1.0 - pow(az / 15.0, 2.0), 0.0, 1.0)
			var top: int = roundi(h)
			var bottom: int = 20
			if az > 19.0:
				bottom = 11 # Cae por los laterales del colchón.
			for y: int in range(bottom, top):
				var col: Color = BLANKET
				var stripe: int = (x - X0) % 12
				if stripe == 8 or stripe == 9:
					col = BLANKET_STRIPE
				elif stripe == 10:
					col = BLANKET_DARK
				if x - X0 < 4:
					col = FOLD # Embozo de la sábana doblado sobre la manta.
				elif y == bottom and az > 19.0:
					col = BLANKET_DARK
				b.set_voxel(Vector3i(x, y, z), col, 0.035)
	b.origin_offset = Vector3(-float(X1) * VoxelBuilder.VOXEL_SIZE, 0.0, 0.0)
	return b
